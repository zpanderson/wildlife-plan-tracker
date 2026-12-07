# Sprint 05 (v0.5.0) QA report

Sprint 5's stories (`docs/backlog/sprint-05.md`, approved by the owner on
2026-12-05). Defects are numbered from D05-1 and observations from 1. The
test rules T1 to T4 (O58, `CLAUDE.md`) apply from this report on.

## Round 1: S05-18 and S05-19

On 2026-12-05, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 9cdf400`
("Merge S05-18 into sprint-05"). S05-19 is `35d05ab` (merged as
`654db93`), S05-18 is `b7b2fc1` (merged as `9cdf400`), both built on
`2dbe6c6`; `9cdf400` also has main's app-version fix. QA touched no file
under `app/lib/`. QA's comparisons with the code before the two stories
ran on a `git archive` of `2dbe6c6`'s `app/` in the scratchpad (with this
tree's generated `database.g.dart`; no schema changed). A developer was
building S05-22 (CI and the test shards) in its own worktree at the same
time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-18 Late answers on the map: one check | 6 | 6 | 0 | 0 | Done |
| S05-19 One owner for a form's save and leave | 10 | 9 | 1 (AC9: D05-1) | 0 | Failed QA (D05-1 minor) |

One defect, D05-1 (minor): the Log work form that saved over another
screen leaves its session (no longer busy) one frame before it pops, so a
reminder pushed in that frame is popped in the form's place and the saved
form stays. Its Save case is a regression of S04-47 AC1 (it passes on
`2dbe6c6`); its Back-and-"Discard" case is older (it fails on `2dbe6c6`
too). Observations 1 to 7.

### Results of analyze and test (round 1)

Run from `app/` after `git reset --hard 9cdf400`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's three new test files and one changed one, and the two docs |
| `flutter analyze` | No issues found! (before QA's files, and again with them in place) |
| `flutter test` (UTC) | All tests passed: **8370 passed, 14 skipped, 0 failed**, in eight folder groups (T4: S05-22's shards don't exist yet), at most two at a time (4 cores; QA's single-file runs and probes overlapped some groups, load average up to 14): `test/core/domain` (20:06 to 20:08, 2:07; 1981 passed); `test/core/data` (20:06 to 20:10, 4:38; 1343 passed, 1 skipped); `test/features/map`'s first 46 files, sorted (20:08 to 20:15, 6:50; 734 passed); its other 45 and `drawing/` (20:10 to 20:19, 8:46; 924 passed, 1 skipped); `plan`, `properties`, `schedule` and `settings` (20:15 to 20:32, 17:25; 987 passed); `log`, `forms`, `home`, `import`, `links` and the two files directly in `test/features` (20:20 to 20:35, 15:24; 802 passed, 3 skipped, QA's D05-1 file included); `test/core`'s `app`, `catalog`, `platform`, `widgets` and `map` and its five files (the spelling tests, `app_version_test.dart`, `layers_test.dart`, `system_bar_scan_test.dart`) (20:32 to 20:37, 4:56; 1102 passed, 7 skipped); the 17 files directly in `test/`, `test/drift`, and QA's two map files written after the map groups had started (`late_answers_qa_test.dart`, whose 11 earlier tests the first map group had already run, and `late_answer_scan_qa_test.dart`) (20:35 to 20:39, 3:32; 508 passed, 2 skipped). From 20:06 to 20:39 UTC, 33 minutes on the clock (63:38 of group time). The sum is 8381; less the 11 tests run twice, 8370. Without QA's 22 run tests that is 8348 passed and 12 skipped; the 12 are the test host's (11 run only with `TZ=America/Chicago`, one only with `SEED_MAP_BACKUP`), and QA's 2 are D05-1's. `tile_store_round5_qa_test.dart` ran in the `test/core/map` group, which passed as a whole, its "(race, as built)" test included, and again alone (12 passed): no flake. `app_version_test.dart` passes (main's fix is in `9cdf400`) |

QA added 24 tests (22 run, 2 skipped for D05-1) in three new files and
one merged file, each formatted with `dart format` (the format check
passes with them). Every new file imports only `test/support/` (T2); the
one changed file gains no import of a test file. No production code was
changed; one fixture, `_HeldClear` in `late_answers_qa_test.dart`, can
now also hold or refuse `setBoundary` (its earlier tests don't set it).

- `app/test/features/map/late_answers_qa_test.dart` (5 widget tests added
  as the group "QA S05-18 (round 1): the races whose behavior changed lose
  nothing the user saved"; the file's 11 earlier tests are untouched):
  - Back during the boundary's shape Save ends the edit; when the write
    lands, the boundary is stored, nothing is offered and the camera isn't
    fitted (handoff, "behavior changes", first point);
  - the same with the write refused: "The shape couldn't be saved." still
    shows, and the stored boundary is as it was;
  - the feature sheet's "Delete Feeder 4?" confirmed after Creek Place
    became current: nothing is deleted, no exception (third point);
  - the same for "Delete boundary";
  - observation 3: the acreage offer answered "Use" after Creek Place
    became current writes nothing.
- `app/test/features/map/late_answer_scan_qa_test.dart` (10 unit tests,
  new; the scan's QA file, T1): the check taken away after the filter
  sheet's save (in a closure), the overview's marker sheet, both waits of
  the boundary sheet's `_delete` and "Use" in `useBoundaryAcres` fails the
  scan; R4's seventh spelling (`mounted`) put back after the move's write
  fails it; observation 1's four "(as built)" tests (what the rule lets
  through) and observation 2's one (the two files left out).
- `app/test/core/widgets/form_session_qa_test.dart` (5 widget tests, new;
  `FormSession`'s QA file, T1, on a generic form of QA's own under
  go_router with the app's `openNotificationRoute`):
  - the phases step by step (check, Save's own question, write, `done`
    until `leave()`): `phase`, `busy`, `canSave`, `mayPop`, and the
    registry's `isSaving`, `mayPush` and `count` in each, nothing shown
    while asked, "Saving…" once for two `tellSaving()` calls;
  - a check that fails: editing again, Save enabled, nothing written;
  - reading 2: while Back's "Discard" runs, a pushed reminder is dropped
    with no message, a Home reminder then goes on, the discard runs once
    and Home opens;
  - observation 4's two "(as built)" tests.
- `app/test/features/log/entry_form_screen_qa_test.dart` (4 widget tests,
  new; the entry form's QA file, T1): D05-1's two expected tests (skipped)
  and their two "(as built)" twins.

Run the skipped tests with
`flutter test --run-skipped test/features/log/entry_form_screen_qa_test.dart`:
both fail as reported below. On `2dbe6c6` (QA's scratch copy, the test
adapted only where `isSaving` and `mayPush` don't exist yet) the Save
case's expected test passes and its twin fails; the Back case's expected
test fails there too.

**Comparison runs on `2dbe6c6`** (QA's new S05-18 tests on the code before
the story): the two that the handoff's behavior changes predict fail there
as expected (Back during the boundary's Save offers the acreage; the offer
answered after the property change writes Hilltop Ranch's total acres,
396.4); the two delete tests pass there too (the sheet had unmounted by
the time the dialog was answered, so the old `mounted` check held).

### S05-18 Late answers on the map: one check

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `asked_test.dart` (12): a map's token by property (stale on Creek Place, current again on Hilltop Ranch: it names a property), unmount, a run (`end()`, a new run doesn't revive it), `withoutRun()` keeping the property and view, `onScreen`, the overview's (no property); a sheet's token current with its route, stale under a pushed route, stale once popped while still mounted for its exit animation, never current with no route. `late_answers_test.dart`: a point tapped into a drawing while "Add my position" waits (the run goes on, the fix is added after it); a drag while "Use my location" waits (the dialog still comes); a canceled move's fix dropped though a new move of the same point began. Read: `ToolRun` is begun in `_startDrawing`, `_startEdit` and the sheet's "Move", and ended only in `_endDrawing`, `_endEdit` and `_endMove` (which `didUpdateWidget`, Save, Cancel and the discards call); `_setDrawing`, a tool change, `_onVertexDrag` and a marker drag don't touch it. QA's phase of the token on the real map: the five new QA tests. | PASS |
| 2 | `late_answer_scan_test.dart`: the scan passes on `features/map/` (59 waits, 10 exempt; QA's probe counted the same), with a minimum per file for the seven files; the R4 spellings (`_isCurrent(`, `identical(_drawing, drawing)`, `identical(_edit?.original, …)`, `_moving?.id != feature.id`, `!_showing`, the two `ModalRoute…isCurrent` and `if (mounted) _cancelMove()`) are gone from the scanned files. Read: every `….still` in `lib/features/map/` either returns, ends its block with a return, or is the last statement; no wait is followed by a bare `mounted`. QA's mutation putting `mounted` back after the move's write fails the scan. | PASS |
| 3 | The developer's four mutations (made from the real source by `withoutCheckAfter`, which checks the awaited expression so a mutation can't drift to another wait) and the exemption taken away each fail; the rule's small-source tests. QA's five more mutations fail it too. The 10 exemptions are listed with their reasons; QA reviewed each (below). The scan's limits: observation 1. | PASS |
| 4 | `git diff 2dbe6c6 b7b2fc1 -- app/test`: none of `boundary_offer_d04_13_test.dart`, `shape_edit_round24_qa_test.dart`, `s04_34_map_round25_qa_test.dart`, `property_picker_test.dart`, `property_picker_qa_test.dart`, `property_marker_sheet_round24_qa_test.dart`, `map_position*_test.dart`, `draw_shapes_test.dart` or `shown_accuracy_test.dart` changed; all pass in the full run. The merge (below): all 11 tests of D04-14's and D04-17's two QA files are in `late_answers_qa_test.dart` with identical bodies, and pass. | PASS |
| 5 | `late_answers_test.dart`'s AC5 test: Feeder 1's move confirmed with its write held, Creek Place made current, a move of Creek feeder begun and dragged; when the write lands the new move goes on (its bar and its dragged point) and Feeder 1's move is stored. Read: `_confirmMove` ends with `_cancelMove()` only when its token (with `_moveRun`) is still current; a failed write is said in both branches. | PASS |
| 6 | `map_shown.dart` (pure, `core/domain/map/`, no Flutter import): `MapShown.today`, a `TodaysMap` with its own `==`; `MapAsking.shownView` defaults to it and `Asked.still` compares it. `asked_test.dart`'s AC6 tests (a test-only `_Year` view makes a token stale on the same property and current again with the view it named). The handoff names the helper for S05-4 AC6, S05-10 AC9, S05-14 AC6 and S05-8 AC7 (`asked.still`, `core/widgets/asked.dart`, with the tool's `ToolRun`). | PASS |

**The points asked about (S05-18).**

- **What "current" means.** Read against `asked.dart` and its uses, it is
  right for each kind:
  - *Property:* `shownPropertyId` is `widget.property.id`, which
    `didUpdateWidget` follows; a token names the property, so Hilltop,
    Creek, Hilltop again is current again, as `_isCurrent` was (the
    developer's reading). Tool tokens can't come back that way, since the
    change ended the run.
  - *View:* today's only; compared with `==` (AC6).
  - *Tool run:* the three runs begin and end exactly where the tools do
    (AC1 above). Points, tool changes and drags keep the run.
  - *`onScreen`:* only the three position fixes take it (S04-30's
    `_showing`, now `isOnScreen`, unchanged); the other waits don't need
    the map on screen, as before.
  - *Sheet route:* `ModalRoute.of(context)` read when the token is
    taken, and `isCurrent` read live at the check, so a dialog on the root
    navigator over a sheet in the tab's navigator doesn't make it stale
    (QA's delete tests and round 29's). A sheet's own dialog on the same
    navigator would make it stale while it shows, and current again once
    it is popped, which is when its answer arrives.
- **The scan.** It matches `.still` by name, so a wrong token passes (one
  taken after the wait, or another object's). So do a check that ends
  nothing (`if (!asked.still) log();`), a positive check with more after
  it, an answer used in a `return` or in the wait's own statement, and
  waits that aren't `await` expressions (`await for`, `.then`). None of
  these is in the code as built (read: every check returns or is last;
  no `await for` or `.then` in `features/map/`). A wait in a loop is read
  as unchecked unless the loop body's next statement is the check, which
  is right. Observation 1 (low): the widget tests are the net, as the
  handoff says; a stricter rule is cheap if wanted.
- **The 10 exemptions.** Each reason is right, and none should be a
  check: the phone's lookup and the network (2) are the same for every
  property; the map's `_showHidden` and `_saveFilter` say only a failure,
  through `_showMessage`, which checks `mounted` itself; the feature
  sheet's `_showHidden` and `useBoundaryAcres`'s write say only a failure
  in a messenger read before the wait; "Entry saved" and "Photo deleted"
  are S04-32 AC1's (said in the Map tab whatever shows); `onPrepared`
  stores the feature's photos whatever shows (S04-26 AC4).
- **The two files not scanned.** "Change icons" is right to leave out (a
  routed screen for the property in its route; its one wait checks
  `mounted`, which is its rule). The feature form's two waits already
  pass the scan as they are (observation 2, trivial): it could be scanned
  at no cost, or left to S05-19's session, as the notes say.
- **The behavior changes.** Each is what D44 says (an answer is used only
  while what it was asked for is current) and none loses what the user
  saved:
  - Cancel or Back during a shape's Save: the shape or boundary is stored,
    nothing is offered and the camera isn't fitted; a refusal is still
    said (QA's two tests; on `2dbe6c6` the acreage was offered).
  - A canceled move's fix dropped when a new move began: the developer's
    test.
  - The feature sheet's and the boundary sheet's "Delete" confirmed after
    the Map tab popped the sheet: nothing is deleted, nothing throws (QA's
    two tests). Before, only an answer within the sheet's exit animation
    deleted; now none does, consistently.
  - The filter sheet's refusal after it closed is said in the Map tab
    (S04-35 AC15's tests pass); the county-lines switch drops a refusal
    over a closing sheet (nothing to put back on a sheet that is going).
  - "Go to my location" after a property change: the developer's test.
  - The point form's announcement on another property's map: unreachable
    today, as the handoff says (a reminder over a saving form is refused).
  - **One the handoff doesn't list** (observation 3, trivial): the
    boundary's acreage offer answered "Use" after another property became
    current now writes nothing; before, it wrote the boundary's own
    property's total acres. The offer stays over Creek Place's map, on
    the root navigator, naming Hilltop Ranch (as before). It follows D44
    and loses no saved data (the boundary is stored; total acres are
    advice-driven and can be set in Edit property).
- **The `use_build_context_synchronously` workarounds.** Safe. The
  router (`GoRouter.of`) is app-wide and the navigator read in the two
  sheets' `_delete` is the sheet's own; each is used only after
  `asked.still`, which implies the State is mounted and (for a sheet) its
  route is the top of that navigator, so `navigator.pop()` pops the
  sheet. `_useBoundaryAcres` uses `context` only after its one caller's
  check passed in the same synchronous step. `useBoundaryAcres` now
  reads its messenger before its first wait, which is also safer.
- **The merge on touch (T1).** `late_answers_qa_test.dart` holds round
  27's 5 and round 29's 6 tests; QA compared each test's body with the
  two deleted files at `2dbe6c6` (whitespace aside): all 11 identical. The
  one shared `_HeldDelete` is round 27's (round 29's lacked only
  `holdDelete()`). Its test-file imports are 5 (the two files had 9).
- **A note for S05-3 and S05-12** (observation 5): the write sites' stale
  branches (`_saveEdit`, `_saveBoundary`, `_confirmMove`) rely on a stale
  token meaning the tool already ended (its `_end…` reset `_savingShape`
  and the bars). Today that holds (only unmount, a property change or the
  run's end make a token stale). Once a year or a date is a view, a view
  change must end the tools too, or a Save whose view changed leaves its
  bar saving.

### S05-19 One owner for a form's save and leave

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `form_session_test.dart`'s source checks of the five forms and the guard. QA's `grep` over `lib/`: no `_saving`, `_closing` or `_discarding` field in the five forms, no `SavingNotice` built by a form, no `_savingNoticeShown` or `_savingNotice`, no `refusesPush`, `onKept`, `keptAfterDiscard` or `_resumeLookups`; each form has one `late final _session = FormSession(…)` given to `DiscardGuard(session:)`; the entry form's words are `savingText: EntryTexts.savingWait`. | PASS |
| 2 | `git diff --name-status 2dbe6c6 35d05ab -- app/test`: 15 deleted, 7 changed, 1 added. QA compared every test of the merged files with the originals at `2dbe6c6`: `form_guards_test.dart` keeps its 8 earlier tests and round 20's two observation 70 tests unchanged (helper renamed), and the 5 busy tests change only `refusesPush()` to `mayPush`/`isSaving`/`tellSaving()`, with a dated note; `save_busy_test.dart` keeps its 13 tests and round 27's 3 with only helper renames, but for the one with the dated note (`refusesPush()` to `mayPush`); `shape_edit_discard_test.dart` keeps 18 and rewrites the AC13 one for AC3; `discard_guard_test.dart` changes 2 (dated notes); `shape_edit_round24_qa_test.dart` changes its two observation 77 tests (dated). The merged files add no import of a test file. Every widget test of the five forms and the shape edit passes in the full run. | PASS |
| 3 | `form_session_test.dart`: three forms, the middle discard throwing (the others' discards run, Home opens, one error reported); Back's own discard throwing (observation 136: the form closes, one error); a shared Back with a throwing discard; no "kept" after discards. `form_guards_test.dart`: the registry's per-discard `try`, observation 135's per-form `kept`. Read: `mayReplaceStack` runs each discard in its own `try` after every "Discard" and returns true, and `kept` is told only on "Keep editing" or a question that throws; `FormSession._runDiscard` runs once and reports. `sprint-04.md` S04-35 AC13 has the dated "Reversed" note. `AddressSuggester.reopen()` and its two test files stay. | PASS |
| 4 | `form_session_test.dart`'s AC4 test, and QA's phases test: `isSaving` and `mayPush` asked repeatedly show nothing; two `tellSaving()` calls show "Saving…" once; the busy form's question is never called (`mayReplaceStack` returns before asking). `notifications.dart` drops a pushed reminder on `!mayPush` and then calls `tellSaving()`. The out of scope row in `sprint-04.md` is marked done. | PASS |
| 5 | `form_session_test.dart`'s AC5 tests (a controller set in code registers the form; a counting registry sees no call from rebuilds; the lower of two forms changing after the upper, the top is asked first). Read: the session registers once in `attach` (open order) and the registry reads `holds` live; the guard's `build` makes no registry call. | PASS |
| 6 | `form_session_test.dart`'s two AC6 unit tests. Read: `_resolve` puts a controller's text in the snapshot and listens to it, and a `ValueListenable` or `FormInput` likewise. | PASS |
| 7 | `form_session_test.dart`'s four AC7 tests (an in-form box: Back and a Home reminder ask "Discard changes?", a pushed reminder isn't dropped, "Discard" writes nothing, "Not now" ends the save). QA's phases test: `asking` is not busy, `isSaving` false and `mayPush` true while it shows. For an unchanged form see observation 4. | PASS |
| 8 | `git diff 2dbe6c6 35d05ab`: `entry_form_save_waits_test.dart` only gains the observation 85 test; S04-25's other files are unchanged; all pass in the full run. | PASS |
| 9 | `save_busy_test.dart`'s "S05-19 AC9" group (Log work for another property, opened with `go`) and S04-47 AC2's Add property test pass. **But** Log work pushed over Home, saved after a wait, leaves its session one frame before it pops: a reminder whose route is pushed in that frame is popped in the form's place, with no question, and the saved form stays (D05-1). On `2dbe6c6` the same tap is dropped and the form closes. | FAIL (D05-1) |
| 10 | `form_session_test.dart`'s AC10 test (a second Back, before and after the drop, asks nothing; the first closes the form once). Observation 134's "(as built)" test is deleted with its file. | PASS |

**The points asked about (S05-19).**

- **`FormSession`'s phases.** Busy is checking and writing, and writing
  lasts through `done` until `leave()`; Save's own question (`asking`) is
  not busy; `discarding` is not busy but the registry's `closing` covers
  Back's discard (QA's phases test and reading 2 test). Every form: the
  entry form (check: the date and the reveal; write: the waits for photos
  and the position, then the write; done: `_closeSaved`), the feature
  form, Add and Edit property (Add stays busy through
  `selectCurrentProperty`), the chore editor and the practice editor
  (their "Delete" calls `leave()` before popping) each run their Save
  through `_session.save`. The shape edit's registration is unchanged: a
  `FormGuard(ask:, discard:)` registered only while changed, with no
  `holds` or `busy` (so it counts while registered, and is never busy,
  as before; S04-47's note test still pins a feature's write in flight).
- **Behavior pinned in Sprint 4.** "Discard changes?" only when changed
  (`discard_guard_test.dart`, unchanged tests); "Saving…" for Back and
  reminders while writing (S04-25's and S04-34 AC10's tests, unchanged);
  pushed reminders dropped while busy (S04-47 AC1's tests pass, but D05-1
  in the frame after the save); Add property busy until Home (S04-47 AC2,
  round 27's tests); D04-12's shared Back (`discard_guard_test.dart` and
  the new D04-12 test with a discard). S04-35 AC13 is reversed as
  decided.
- **The registry.** `isSaving` and `mayPush` read `busy`, `closing` and
  `holds` only; `holds` reads the inputs (it may attach listeners, but
  shows and notifies nothing). `tellSaving()` is separate. A discard that
  throws is reported and the navigation goes on; no form is told `kept`
  after its discard ran.
- **The developer's readings.**
  1. Observation 85's frame: confirmed. The "(as built)" test is deleted
     from `entry_form_save_waits_round22_qa_test.dart` with a dated note,
     and `entry_form_save_waits_test.dart`'s new test pins the busy form
     dropping the Home tap and the entry being saved. The other
     observation 85 test of that file ("text that reaches the focused
     field after the Save tap … is shown, though the entry is saved
     without it") stays, still true.
  2. Checking counts as busy: agreed (S04-34 AC10's reveal test needs it);
     only Save's own question is not.
  3. `FormGuard.closing`: agreed, and QA's reading 2 test shows it: a
     pushed reminder dropped silently while Back's discard runs, a Home
     reminder then going on with the discard run once. But it ends when
     the session is closed, a frame before the pop (D05-1's Back case,
     which is older than S05-19).
  4. `FormGuard.kept` stays for D04-12: agreed; it is now only the
     "navigation dropped" signal.
- **The deleted tests.** Each of the 15 deleted files was about S04-35
  AC13 or D04-19 (kept after a discard), or is merged. QA listed every
  deleted test name: the ones not about "kept" are D04-12 with a
  discard (now `form_session_test.dart`'s D04-12 test), a guard without
  `kept` skipped quietly (now trivial: `kept?.call()`), Back's own
  discard throwing (AC3's observation 136 test), and round 20's registry
  tests (merged). Nothing else Sprint 4 pinned lost its only test.
- **The session isn't disposed** (observation 6, trivial): no form
  disposes its `FormSession` (a `ChangeNotifier`); the guard detaches it,
  so it holds no listener on a controller and nothing leaks beyond the
  form, but `dispose()` would make it explicit.

### T1 to T3 for the new and merged files

- **T1.** New: `asked_test.dart` (the unit `asked.dart`),
  `late_answers_test.dart`, `late_answer_scan_test.dart`,
  `form_session_test.dart`, and QA's `form_session_qa_test.dart`,
  `late_answer_scan_qa_test.dart`, `entry_form_screen_qa_test.dart`: each
  named for its unit, none for a round; rounds are in test names only.
  Merged on touch: `late_answers_qa_test.dart`, `form_guards_test.dart`,
  `save_busy_test.dart` (group "QA S04-47 AC2 (round 27)"),
  `shape_edit_discard_test.dart`.
- **T2.** The new files import only `test/support/`. The merged files add
  no import of a test file; `late_answers_qa_test.dart` has 5 (the two
  old files had 9), `save_busy_test.dart` its earlier ones. S05-23's
  allow-list will find them.
- **T3.** The "(as built)" tests that remain are listed below, with why.

**The "(as built)" tests that remain** (42 in 22 files; names
shortened):

| File | Test | Why it stays |
| --- | --- | --- |
| `core/app/notification_popups_round16_qa_test.dart` | S04-19 AC6 (observation 61): Home's menu stays open over B's Home | Observation 61, no change decided |
| `core/domain/map/shape_edit_round24_qa_test.dart` | S04-33 AC1 (observation 92): the bar measures a squeezed shape while held | Observation 92 |
| `core/domain/reminders/schedule_ends_round18_qa_test.dart` (2) | S04-41 reading (observation 69): the last notification on Dec 31; a practice chore that no longer applies still counts | Observation 69 and S04-41's reading |
| `core/domain/reminders/schedule_ends_s04_48_round29_qa_test.dart` | S04-48 reading: "in the plan", not "in season" | S04-48's reading |
| `core/domain/write_refusal_round25_qa_test.dart` | S04-34 (observation 100): subtypes count as refusals | Observation 100; S05-21 (D45) changes it |
| `core/map/flutter_map_surface_start_round31_qa_test.dart` | D04-15's 0 dp fallback | Observation 128 |
| `core/map/imagery_stop_round5_qa_test.dart` | S04-24 AC2: a 503 stops with the connection reason | S04-24's reading (names no observation: observation 7) |
| `core/map/tile_store_round5_qa_test.dart` (2) | S04-23 AC2: a cut-short JPEG is stored; AC3 (race): a legacy non-image deleted over a new tile | S04-23's readings (no observation named: observation 7); the race test is the known flake |
| `core/widgets/form_session_qa_test.dart` (2) | S05-19: Save's own question on an unchanged form (Home reminder; Back) | Observation 4 (new) |
| `features/log/entry_form_discard_round16_qa_test.dart` | S04-19 AC3 (observation 60): a form opened with `go` | Observation 60 |
| `features/log/entry_form_save_waits_round22_qa_test.dart` (4) | S04-25: observations 84 (2), 86 and 85 (text after the Save tap) | Observations 84 to 86; S04-47 settled 84 and 86's behavior, which the names still describe |
| `features/log/entry_form_screen_qa_test.dart` (2) | S05-19 (D05-1): the Save case and the Back case | D05-1 (new); deleted when it is fixed |
| `features/log/s04_47_round27_qa_test.dart` | S04-47 reading 1: a pushed reminder dropped silently while "Discard" deletes the file | S04-47's reading 1; S05-19's reading 2 keeps it |
| `features/map/late_answer_scan_qa_test.dart` (5) | S05-18: what the rule lets through (4); the two files left out (1) | Observations 1 and 2 (new) |
| `features/map/late_answers_qa_test.dart` | D04-17 reading 5: the sheet stays open, empty, after "Add photos" | Observation 120 |
| `features/map/overview_fit_banner_round30_qa_test.dart` | S04-50 (fake vs real) | Observations 127 and 132 |
| `features/map/overview_map_round19_qa_test.dart` | S04-15 (observation 72): two choices before either is read back | Observation 72 |
| `features/map/property_marker_sheet_round24_qa_test.dart` (2) | S04-18: "Point at my location" and (observation 93) "Go to my location" while the sheet opens | Observation 93; the first names none (observation 7) |
| `features/map/s04_34_map_round25_qa_test.dart` | S04-34 AC7 (observation 98): the message covers "Delete boundary" | Observation 98 |
| `features/map/shape_edit_round24_qa_test.dart` (4) | S04-33 AC1 (observation 92), AC3 (observation 94), AC3 Cancel during the write, AC4 (S04-47's note) | Observations 92 and 94; the other two pin S04-33's and S04-47's notes (no observation named: observation 7) |
| `features/properties/owner_at_property_round23_qa_test.dart` (4) | S04-44 AC1 (observation 89), AC2, readings 4 and 5 | Observation 89 and S04-44's readings; AC2's names none (observation 7) |
| `features/properties/property_form_suggestions_round32_qa_test.dart` | Observation 137: no lookup after a refused Save | Observation 137; S05-24 (optional) fixes it |

(`owner_at_property_s04_49_test.dart`'s "the hint shows as built" is a
developer's test whose name uses the words, not an "(as built)" test.)

### S04-43's guard and scan, the layers test, the spelling tests and the format test

No page, sheet, dialog or route is added by either story (`map_shown.dart`
and `asked.dart` add none; `form_session.dart` shows a `SnackBar` and the
existing `askDiscardChanges` dialog, still in `discard_guard.dart`, where
S04-43's surface list names it). `system_bar_guard_test.dart`,
`system_bar_scan_test.dart`, QA's `qa_s04_43_system_bar_test.dart`,
`layers_test.dart` (`asked.dart` in `core/widgets/` imports only
`core/domain/`; `map_shown.dart` imports nothing), the two American
spelling tests and `formatting_test.dart` pass in the full run, the last
with QA's files in place.

### Defects (round 1)

#### D05-1 A saved Log work form leaves its session a frame before it pops, so a reminder pushed then is popped in its place

- **Story:** S05-19 AC9 ("a form that saved and then goes Home after a
  wait … when a screen was pushed meanwhile, then that screen isn't
  replaced with no question"), and S04-47 AC1, which S05-19 must keep.
- **Severity:** minor. The window is one frame (about 16 ms) after the
  write lands, and nothing saved is lost. A regression for the Save case:
  on `2dbe6c6` the form stayed busy through that frame (`_markClosing`
  kept `_saving`), and QA's expected test passes there.
- **Steps (failing tests, skipped with the ID):**
  `QA S05-19 (D05-1): Log work pushed over Home, saved after a wait for
  the position; an Agenda reminder tapped before the frame that pops the
  form is dropped, the form closes and Home shows`, and its Back twin
  `QA S05-19 (D05-1): Log work changed, Back and "Discard"; …`
  (`app/test/features/log/entry_form_screen_qa_test.dart`). Log work is
  pushed over Home Ranch's Home; Save waits for the position, which then
  comes; the write lands with no frame pumped; an Agenda reminder for
  Creek Place is tapped; then frames.
- **Expected:** the reminder is dropped (S04-47 AC1: the form closes by
  popping the top route), the form closes, Home Ranch's Home shows and
  stays current.
- **Actual:** `_closeSaved` calls `_session.leave()`, then waits for
  `endOfFrame`, then `router.pop(result)`. From `leave()` the session is
  `closed`: not busy, not `closing`, not counted, so `mayPush` is true.
  The Agenda is pushed, and the form's pop closes it instead; the saved
  form stays on screen (Save disabled; Back closes it at once), and Creek
  Place has become current through the Agenda's route, so Back lands on
  Creek Place's Home. Pinned by the two "(as built)" twins.
- **The Back case** (same file): after Back's "Discard",
  `FormSession._leaving` sets `closed` (so `closing` ends) and then waits
  for `endOfFrame` before `close()` pops the top route: the same
  sequence. That case fails on `2dbe6c6` too, so it isn't a regression,
  but it has the same cause and the same fix.
- **Where it could be fixed** (for the developer): keep the form counted
  as busy or closing until the pop itself (for example a phase or flag
  for "leaving, not yet popped", read by `busy`/`closing`, with the
  `PopScope` allowed to pop), or pop before the frame where that is
  safe.

### Observations (round 1; not defects)

1. **What the scan lets through** (S05-18 AC3; low). It reads names: any
   `….still` in the next statement's `if` passes, so a wrong token (one
   taken after the wait, `ask().still`, or another object's `still`),
   a check that ends nothing (`if (!asked.still) log();`, an empty
   branch, or `if (asked.still) a(); b();`), an answer used in a `return`
   or in the wait's own statement (`show(await g());`), and waits that
   aren't `await` expressions (`await for`, `.then`) pass. None is in the
   code as built. A stricter rule (a negated check must end, a positive
   one must be last; the token named as a local taken before the first
   wait) would close the first two cheaply. Pinned by QA's four "(as
   built)" tests.
2. **The feature form passes the scan already** (trivial). Its two waits
   end their function; it could be scanned at no cost. Leaving it to
   S05-19's session, as the notes say, is also fine. "Change icons" is
   rightly out (a routed screen for its route's property).
3. **An unlisted race change: the acreage offer's "Use" after a property
   change** (S05-18; trivial). The offer stays on the root navigator over
   Creek Place's map, naming Hilltop Ranch; "Use" now writes nothing
   (before, Hilltop Ranch's total acres). It follows D44 and loses no
   saved data; the handoff's list could name it. QA's test pins it.
4. **Save's own question on an unchanged form** (S05-19 AC7, D42; low,
   for the analyst before S05-11). While Save's question shows, an
   unchanged form is neither busy nor changed, so it isn't counted: a
   Home reminder replaces it and Back closes it, both with no question,
   and the save the user began writes nothing. AC7 speaks of a changed
   form; for S05-11's "Add" on a past year's map (a new form that may be
   unchanged when Save is tapped), counting `asking` in `holds` would make
   Back and a reminder ask "Discard changes?" instead. Pinned by QA's two
   "(as built)" tests.
5. **A token stale while its tool goes on** (S05-18; note for S05-3 and
   S05-12). Today a stale token means the tool ended, so the write sites'
   stale branches don't reset `_savingShape` or the bars. When a year or
   a date becomes a view, a view change should end the tools (or those
   branches reset their state).
6. **`FormSession` is never disposed** (S05-19; trivial). See above.
7. **"(as built)" names without an observation** (T3; trivial, for the
   next round that touches them). Seven older tests name no observation or
   defect: `imagery_stop_round5_qa_test.dart`'s, the two in
   `tile_store_round5_qa_test.dart`, the first of
   `property_marker_sheet_round24_qa_test.dart`, two of
   `shape_edit_round24_qa_test.dart` (Cancel during the write; S04-47's
   note) and AC2's in `owner_at_property_round23_qa_test.dart`. T3 asks
   each to name one; their files move only when their unit is rewritten,
   so they can be renamed then.

### The owner's phone steps (round 1)

None. Both stories are plumbing; their criteria are `[unit]` and
`[widget]`, and nothing a user can reach changes but in races a phone
can't stage on purpose.

### Review of the code against CLAUDE.md and the decisions (round 1)

| Rule | Finding |
| --- | --- |
| D44 | One token, one spelling, a scan; R4's seven spellings gone; the view in the token (AC6). |
| D42 | One session per form; phases as decided; pure queries; discards are cleanup; S04-35 AC13 reversed with a dated note. D05-1 in the frame after `leave()`. |
| D10, `core/domain/` purity | `map_shown.dart` is pure Dart in `core/domain/map/`; `asked.dart` and `form_session.dart` are in `core/widgets/`, importing only `core/domain/`, `core/app/` and their own folder (`form_session.dart` and `discard_guard.dart` import each other, which Dart allows); no feature imports another (`layers_test.dart`). |
| D21 | No flutter_map type outside `core/map/surface/`. |
| NFR-15 | No validation added or removed; refusals are still said. |
| D6, O15 | No schema, stored name, key, route or text change. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package added. |
| American spelling (O34) | New names, comments and tests are in American English; the spelling guards pass. |
| Dead code | None found: `refusesPush`, `onKept`, `keptAfterDiscard` and `_resumeLookups` are gone with their callers; `AddressSuggester.reopen()` stays on purpose for S05-24. |
| Generated code | `build_runner` leaves the tree clean. |
| Obvious bugs | D05-1 (minor). |
| Skipped tests | 14 skipped in the full run: the test host's 12 (none hiding a defect) and QA's two D05-1 tests. |

### Sprint 5 (v0.5.0) status after round 1

- S05-18: **Done**.
- S05-19: **Failed QA** (D05-1, minor; the Save case is a one-frame
  regression of S04-47 AC1, the Back case is older). Every other
  criterion passes.

**Open defects:** D05-1 (minor, S05-19).

## Round 2: D05-1, S05-22, S05-23 and S05-24

On 2026-12-05, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 2146642`
("Merge D05-1's fix and S05-24 into sprint-05"). S05-22 is `501ecc0`
(merged as `5bc44b9`), S05-23 is `d8a8915` (merged as `17dabb8`), and
D05-1's fix with S05-24 and observation 6 is `0611469` (merged as
`2146642`). QA touched no file under `app/lib/`, `app/tool/` or
`.github/`. QA's mutation probes ran on a `git archive` of `2146642`'s
`app/` in the scratchpad. The CI evidence was read with `gh api` (REST).
A developer was building S05-1 (schema v5) on this machine at the same
time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-19 One owner for a form's save and leave (D05-1 retest) | 10 | 10 | 0 | 0 | Done |
| S05-24 A refused property Save turns the address suggestions back on | 4 | 4 | 0 | 0 | Done |
| S05-22 CI and the test shards | 7 | 7 (AC3's `main`, tag and button half, AC4's real push and `-j 4` left to observe) | 0 | 0 | Done |
| S05-23 No test imports a test: the scan | 2 | 2 | 0 | 0 | Done |

No defects. D05-1 is fixed. Observations 8 to 11 (low or trivial).

### Results of analyze and test (round 2)

Run from `app/` after `git reset --hard 2146642`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's two new and two changed test files and the two docs |
| `flutter analyze` | No issues found! (before QA's files, and again with them in place) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time | All passed: **8,423 passed, 12 skipped, 0 failed**. Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 223 of 667 files, 2,915 passed, 3 skipped, 21:53:11 to 22:14:39 (21:28). Shard 2: 222 of 667 files, 2,595 passed, 7 skipped, 21:53:11 to 22:11:04 (17:53, beside shard 1). Shard 3: 222 of 667 files, 2,913 passed, 2 skipped, 22:29:59 to 22:47:22 (17:23, beside QA's own files). 56:44 of shard time. Shards 1 and 3 each include QA's 3 new tests in a changed file (`entry_form_screen_qa_test.dart` was loaded after QA changed it; `form_session_qa_test.dart`); without them the counts are CI's UTC shards at `2146642` exactly (2,912, 2,595, 2,910; 8,417 passed and 12 skipped of 8,429). The 12 skipped are the test host's (11 need `TZ=America/Chicago`, one `SEED_MAP_BACKUP`) |
| QA's four new and changed files, alone | 19 passed (QA's 12 new tests and the files' 7 earlier ones), 22:30 to 22:31 |
| A shard 3 started by mistake | At 22:11 QA started shard 3 with its two new files already in `test/`, so the split was of 669 files; its runner couldn't be stopped and ran to its end: 223 of 669 files, 2,917 passed, 2 skipped, 18:24, which is the committed shard 3 less `test_imports_test.dart` and plus `test_imports_qa_test.dart` and `test/tool/test_shards_test.dart`. It isn't counted above. For the committed shard 3, QA set its two new files aside until the shard had listed its files, then put them back |

Logs: `qa-s05-round2-shard-1.log` to `-3.log`,
`qa-s05-round2-shard-3-on-669-files.log`, `qa-s05-round2-qa-files.log`,
`qa-s05-round2-analyze.log` and the CI job logs in `qa-s05-round2-ci/`,
in the session's scratchpad.

QA added 12 tests (all run, none skipped) in two new files and two
changed ones, each formatted with `dart format` (the format check passes
with them). No new or changed file imports a test file (T2; the
allow-list stays at 383 entries).

- `app/test/features/log/entry_form_screen_qa_test.dart` (3 widget tests,
  group "QA S05-19 (round 2): D05-1 retested on the entry form"): Log
  work saved after a wait, a Home reminder for Creek Place tapped before
  the frame that pops the form: it goes on, Creek Place's Home shows, the
  form's pop closes nothing else, the entry is saved once, and afterwards
  `count` is 0 and `mayPush` true; the same after Back's "Discard"
  (nothing written); and once the frame has popped the saved form, an
  Agenda reminder is pushed and shows (the form no longer closes itself).
- `app/test/core/widgets/form_session_qa_test.dart` (3 widget tests, group
  "QA S05-19 (round 2): leaveAfterFrame (D05-1)"): the form closes itself
  from `leaveAfterFrame` until `go` has run, a second call meanwhile
  returns at once and `go` runs once, then pushes go on; a `go` that
  throws still ends the closing (the error reaches the caller, and Back
  then closes the form at once); the stack replaced before the frame:
  `go` doesn't run, nothing throws, nothing is left closing and a pushed
  reminder goes on.
- `app/test/tool/test_shards_qa_test.dart` (3 unit tests, new; the
  script's QA file, T1): `--run` run as a process from a small package of
  its own, with a stand-in `flutter` first on the `PATH`: an empty shard
  prints `Shard 3 of 3: 0 of 2 files.`, runs nothing and exits 0; a
  shard's run passes the arguments after `--` before its files and exits
  with flutter's code (3); `--run` outside a package is refused with 64.
- `app/test/test_imports_qa_test.dart` (3 unit tests, new; the scan's QA
  file, T1, beside the developer's `test_imports_test.dart`): the scan on
  a tree on disk (a support file that re-exports a test file is an
  importer; a `_test.dart` file in `test/support/` is a test file; a file
  imported twice counts once; `.g.dart` files, `lib/` and other files are
  left out); the scan script run alone prints the imports and, with
  `--write`, writes a list that then passes, and a re-export taken away
  makes its entry "no longer needed"; and the allow-list never holds more
  than its first 383 entries, so a regenerated list that grew fails (the
  number may be lowered, never raised).

**Mutation probes** (on the scratch copy, each alone, then restored):

| Probe | Caught by |
| --- | --- |
| `leaveAfterFrame` without the route check (`if (!_attached) return;`) | QA's three Home-reminder tests: the entry form's Save and Back cases (Creek Place's Home missing) and the generic form's |
| `_routeGoing` cleared only when `go` returns (no `finally`) | QA's "a go that throws" test only; `form_session_test.dart` passes |
| `tool/test_shards.dart` without `if (files.isEmpty) return;` | QA's empty-shard test only; `test_shards_test.dart` passes |

### D05-1 (retest) and S05-19

D05-1 is fixed, and S05-19's AC9 now passes. AC1 to AC8 and AC10 passed
in round 1; the fix changes none of them, and their tests pass in the
full run.

| AC | Evidence | Result |
| --- | --- | --- |
| 9 | QA's two round 1 tests run unskipped and pass (`entry_form_screen_qa_test.dart`, the Save case and the Back case: a pushed Agenda reminder in the frame before the pop is dropped, the form closes, Home Ranch stays current); their two "(as built)" twins are deleted, with a dated note (T3). `form_session_test.dart`'s group "D05-1" (5) and `form_guards_test.dart`'s (1). QA's six round 2 tests (above). `save_busy_test.dart`'s "S05-19 AC9" group and S04-47's tests pass in the full run. | PASS |

**The points asked about (D05-1).**

- **Busy or closing until the call that removes the route.** Read in
  `form_session.dart`: the registration's `closing` is `_routeGoing ||
  (_backDiscards && !_closed)`. `leaveAfterFrame(go)` sets `_routeGoing`
  before `leave()`, waits for `endOfFrame`, runs `go` only while the
  guard is attached and its route is active (`ModalRoute.isActiveOf`),
  and clears `_routeGoing` in a `finally`, so the closing ends after `go`
  (or its skip) and never before. The entry form's `_closeSaved` (pop
  case) and the session's `_leaving` (Back's "Discard", every form) use
  it; the Save of a form opened with `go` stays busy through
  `selectCurrentProperty` and calls `leave()` in the step that calls
  `router.go`. The D05-1 tests show `mayPush` false from the write's end
  to the pop, with nothing counted, nothing saving and no "Saving…".
- **A Home reminder in that frame goes on, and `go` is skipped.**
  `mayReplaceStack` asks nothing of a form that has left (`holds` is
  false once closed), so the reminder replaces the stack; after the frame
  the form's route is no longer active and `go` doesn't run. The
  developer's generic test, and QA's on the real entry form for both the
  Save and the Back case; with the route check taken away, all three
  fail (probes above).
- **`mayPush` reads `closing` for every registered form.** Read in
  `form_guards.dart`: `!isSaving && !_open.values.any(closing)` (before:
  only the counted forms). `FormGuard.closing`'s doc says so. The
  registry test: a form whose `holds` is false but that closes itself
  refuses a push and is neither counted, saving nor asked.
- **The source check.** `form_session_test.dart`'s "no form waits for a
  frame itself" passes: no `endOfFrame` in the five forms, and the
  statement after each `_session.leave();` isn't an `await`. QA read the
  five forms: every `leave()` is followed in the same step by its pop or
  `go` (the chore and practice editors' "Delete" pop before awaiting the
  delete; Add property awaits `selectCurrentProperty` before `leave()`).
  The check is narrow (observation 8).
- **Can a stale closing registration refuse pushes for good?** No.
  `_routeGoing` is cleared in a `finally` once `go` has run, thrown or
  been skipped (QA's throwing-`go` test; without the `finally` only that
  test fails); `_backDiscards && !_closed` is false from `leave()` on;
  and a disposed guard unregisters the session, so a form that is gone
  can't answer at all (QA's replaced-stack tests end with `count` 0 and a
  reminder pushed). The one wait is `endOfFrame`: while the app is in the
  background no frame is drawn, so a form that left in the very frame the
  app was hidden stays "closing" until the first frame after it returns.
  That is bounded and harmless (a reminder tapped then is dropped rather
  than popped in the form's place).
- **Observation 6 (round 1) is closed.** Each of the five forms calls
  `_session.dispose()` first in its `dispose` (the developer's source
  check; QA read the five changes). Flutter unmounts the guard, a child,
  before the form's state, so the guard has detached the session and
  removed its listener by then. `FormSession.dispose` sets `_closed` and
  drops its listeners; every later `_update` and `_inputsChanged` checks
  `_closed` before notifying, so a write that lands after the form has
  gone throws nothing (the developer's "Observation 6" widget test).
- **Back on a Log work form opened on its own:** observation 9 (reading
  only, older than the fix).

### S05-24 A refused property Save turns the address suggestions back on

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `property_form_screen_test.dart` (new, the form's unit file): Edit property, Save refused (`refuseWrites`): the next physical-address edit asks after the pause and the list shows, John's card (box checked) follows and asks nothing, Jane's card asks and its list shows, nothing more after; a box checked after the refusal asks nothing and one unchecked asks on its next edit (S04-44); Add property likewise. `property_form_suggestions_round32_qa_test.dart`'s observation 137 test is changed, not deleted: it expects 2 requests, the second for the new street, has a dated note and lost "(as built)" (T3). Read: `save(onRefused: _resumeLookups)`; `_resumeLookups` returns once unmounted, reopens the physical address's suggester and gives it the lookup, then for each owner card reopens its suggester and gives it the lookup and `held` from its box, in that order (both setters do nothing while closed). | PASS |
| 2 | `property_form_screen_test.dart`'s AC2 test: a lookup held through a successful Save, answered afterwards: asked once, no list, the property saved with no address point. Read: `FormSession.save` calls `onRefused` only in the refusal branch (`isWriteRefusal`), never after a write that returned; the form then leaves. | PASS |
| 3 | `property_form_screen_test.dart`'s AC3 test: a lookup held when Save closes the suggesters, the write refused, then released: its query is asked once more and that answer shows; a return to the field, pauses and the same text typed again ask nothing (2 requests in all). Read in `address_suggestions.dart`: `close()` forgets `_lastAsked` only while a request runs; `_ask` clears `_asking` even when closed and, once reopened, asks only when the current query isn't the last one asked; a timer or an answer never asks the last query again (only a user action after "unavailable" does, S04-27 AC2), so it can't loop. An answer that comes while closed asks nothing until the user's next pause (`address_suggester_reopen_test.dart`'s D04-19 test). | PASS |
| 4 | `git diff --name-status 55e9ded 2146642 -- app/test`: under `test/features/properties/` only the new `property_form_screen_test.dart` and the round 32 file changed; S04-3's, S04-27's and S04-44's suggestion tests (`address_suggestions*_test.dart`, `address_suggester*_test.dart`, `owner_at_property*_test.dart`, `address_form*_test.dart` and the `core/` lookup tests) are unchanged and pass in the full run. | PASS |

Not covered by a widget test, as the handoff says: `held` given again
after the reopen matters only if a box changes while the write runs; the
round 32 unit test pins the setters being ignored while closed and
taking effect after `reopen()`. A write that fails with an error that
isn't a refusal still leaves the suggesters closed; that isn't AC1's case
(only a refusal shows "The property couldn't be saved.").

### S05-22 CI and the test shards

The CI runs read:

| Run | Commit | Event | Result | Start to end (UTC) |
| --- | --- | --- | --- | --- |
| 47506000132 | `8af46de` (sprint-04) | push | success | 09:46:55 to 10:48:27, **61:32**; one job, its "Test" 27:38, then "Test in Central time" 26:33 |
| 47566851516 | `55e9ded` | push (the last unsharded run) | success | 20:41:11 to 21:35:41; UTC 8,370 passed and 14 skipped, Central 8,379 passed and 5 skipped |
| 47568628582 | `5bc44b9` (S05-22) | push | success | 21:00:10 to 21:14:01, **13:51** |
| 47572890801 | `17dabb8` (S05-23) | push | **canceled** (the API's `cancelled`) | 21:44:32 to 21:51:16 |
| 47573490012 | `2146642` (D05-1, S05-24) | push | success | 21:50:58 to 22:05:04, **14:06** |

Run 47568628582: "Analyze and build debug APK" 21:00:13 to 21:08:11
(7:58; analyze 0:28, the debug APK 5:46) and the six "Test in …, shard k
of 3" jobs from 21:00:13 or 21:00:14, side by side; their "Test" steps
took 8:09 (Central 1), 8:33 (Central 3), 8:44 (UTC 1), 8:51 (UTC 2),
10:20 (Central 2) and 12:46 (UTC 3); then "Slowest test files" 21:13:34
to 21:14:01; "Build release-signed APK" and "Publish GitHub Release"
skipped. Run 47573490012: the build job 7:15, the shard jobs 8:16 to
13:04.

| Run | Zone | Shard 1 | Shard 2 | Shard 3 | Total |
| --- | --- | --- | --- | --- | --- |
| `5bc44b9` | UTC | 222 of 665 files: 2,654 passed, 5 skipped | 222: 2,631, 7 | 221: 3,108, 2 | 8,393 passed, 14 skipped (8,407) |
| `5bc44b9` | Central | 222: 2,657, 2 | 222: 2,635, 3 | 221: 3,110, 0 | 8,402 passed, 5 skipped (8,407) |
| `2146642` | UTC | 223 of 667 files: 2,912, 3 | 222: 2,595, 7 | 222: 2,910, 2 | 8,417 passed, 12 skipped (8,429) |
| `2146642` | Central | 223: 2,915, 0 | 222: 2,599, 3 | 222: 2,912, 0 | 8,426 passed, 3 skipped (8,429) |

Each zone's three shards add up to the file count, and both zones run the
same tests: 8,407 at `5bc44b9`, which is `55e9ded`'s unsharded 8,384 plus
S05-22's 23 new tests, and 8,429 at `2146642`. No log of the 12 finished
shard jobs, the 6 canceled ones or the build jobs has a sqlite3 download
failure ("jwt" appears nowhere; the debug build's retry line appears only
as the script's own text).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `test_shards_test.dart` (12): the real list and lists of 0 to 20 files split for N from 1 to 8, every file in exactly one shard, sorted, sizes within one, file i in shard i mod N; the list on a temporary package; the command line and its refusals; the script run as a process. QA's `test_shards_qa_test.dart` (3): `--run` as a process, an empty shard running nothing (with the guard taken away, only this test fails), the arguments and exit code passed through. QA's local run used the same three commands (above), and CI's "Test" step runs the same script. | PASS |
| 2 | `ci_workflow_test.dart` (10) and `release_signing_qa_test.dart`'s three changed tests (dated notes). The two runs above: eight jobs (build, six shards, slowest files) and the two skipped release jobs; the shards start with the build job; each "Test" step's first line is `Shard k of 3: n of N files.`; both zones in full. **The Release button and a pushed tag** (read; no release has run since): S05-22's change to `ci.yml` moves the two test steps into the `test` matrix and adds the build job's new name, the two new jobs, `concurrency`, `paths-ignore` (push only) and `release-build`'s `needs: [build, test]`. The version check is still the build job's first step after checkout, with the same `if:`; `release-build`'s and `release`'s `if:`, steps, pins and secrets are unchanged, and `release` still needs `[build, release-build]`. The first real check is v0.5.0's release run. The spelling scans pass on the new workflow unchanged. | PASS |
| 3 | `ci_workflow_test.dart`'s AC3 test pins the group's expression. **Two pushes:** `17dabb8` at 21:44:32 and `2146642` at 21:50:58. Run 47572890801 shows `cancelled`: its six shards and the build job were canceled at 21:51:13 to 21:51:16, and "Slowest test files", "Build release-signed APK" and "Publish GitHub Release" before they started; 47573490012 ran to its end. Read: a push to a branch other than `main` gets `ci-refs/heads/<branch>`; a push to `main`, a tag (`refs/tags/…`), the button (`workflow_dispatch`) and a pull request get `ci-run-<run id>`, a group of their own, so `cancel-in-progress` can't touch them. No push to `main` and no tag has run since: to observe at the v0.5.0 merge and release. | PASS (`main`, tag and button to observe) |
| 4 | `ci_workflow_test.dart`'s two AC4 tests: the three patterns, under `push` only, against planning paths and paths that must run, and every `'../…'` path in `test/`, `tool/` and the workflow resolved outside `app/`, none filtered. QA searched `test/` and `tool/` for other ways out of `app/` (`'..'` joins, climbs from `Platform.resolvedExecutable`): the only ones climb to the Flutter SDK, not the repository. The interpolated `'../docs/design/data/texas-counties-census-…'` is read as its prefix under `docs/design/data/`, which isn't filtered. GitHub applies no path filter to a tag. No docs-only push has happened yet (`2146642` is the tip of `sprint-05`): to observe. | PASS (a real docs-only push to observe) |
| 5 | Both runs' "Slowest test files" logs: "### The 20 slowest test files (utc)" and "(central)", each a table of 20 rows (seconds, tests, file; `system_bar_guard_test.dart` first, at 66.7 s and 43.8 s, in run 47568628582); the step pipes it through `tee -a "$GITHUB_STEP_SUMMARY"` (the summary page itself can't be read over REST: the check run's output is empty). Both runs' artifacts: `test-report-utc-1..3` and `test-report-central-1..3` (200 to 223 KB each, kept to 2027-03-05) and `app-debug-apk`. | PASS |
| 6 | Before: 61:32 (run 47506000132 on `8af46de`). After: 13:51 and 14:06 (the two sharded runs; the slowest "Test" step 12:46). Recorded here, since the handoff was written before the first run. `-j 4` wasn't tried: to observe (checklist item 5). | PASS (`-j 4` to observe) |
| 7 | `formatting_test.dart`: the main check names the three `tool/` scripts, and the new probe (a badly formatted `tool/` script fails and is named, then passes). It passes in the full run with QA's files in place. | PASS |

**The points asked about (S05-22).**

- **The shard script.** Every file in exactly one shard (AC1's tests and
  both runs' counts). An empty shard with `--run` prints its line and
  runs nothing (QA's process test). Only `test/**/*_test.dart` files are
  listed, so helpers don't run on their own, as before.
- **The path filter.** `docs/design/*.md` is ignored; `docs/design/data/`,
  `docs/design/map-symbol-library.json` and the root's `tool/ecoregions/`
  are not (the tests' paths, and the scan of every `'../…'` path).
- **The concurrency groups.** As read above: `main`, tags, the button and
  pull requests each get the run's id.
- **`release-build` needs `[build, test]`**: the release APK is built
  only after the build job and all six shards pass.
- **`if: success() || failure()`** on "Slowest test files": it ran after
  the shards in both finished runs and was canceled with run
  47572890801.
- **The format check** covers `app/tool/` (AC7).
- **sqlite3's "618 jwt:expired"** (checklist item 9): not seen in 12
  finished shard jobs, 6 canceled ones and 3 build jobs. No retry is
  needed yet; keep watching, as the checklist says.
- **Branch protection** (checklist item 10): `main` has none (not
  protected, no required checks, no rulesets), so no required check's
  name needs changing.
- **A release with a bad version:** observation 10.

### S05-23 No test imports a test: the scan

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `test_imports_test.dart`'s AC1 tests: an import not on the list fails naming both files, and passes on the list; a climbing relative path, `./`, `package:wildlife_plan_tracker/../test/`, a configured import, an export, a part and a second prefixed import are each found (the last once); support files, app code, `dart:` and packages aren't; a `_test.dart` in `test/support/` is; a support file importing a test file is held to the list; every import in today's tree is on it. QA's on-disk test (above). Read: `testImportsIn` takes every `UriBasedDirective` and every configuration of a `NamespaceDirective` from the analyzer's parse, resolves relative and own-package URIs under `app/`, and `isTestFile` is the `_test.dart` ending alone. | PASS |
| 2 | `test_imports_test.dart`'s AC2 tests: an entry no longer needed fails, naming it; a list out of order or with an entry twice fails; the format round-trips; the file is exactly today's imports. QA ran the scan alone on a copy of `test/` at `2146642`: **383** imports, from 185 files (184 test files and `test/support/system_bar_checks.dart`) to 88 test files; `--write` on the copy wrote a file identical to the committed one; `dart run test/support/test_import_scan.dart` from `app/` printed "383 imports between test files.". The list is unchanged from `17dabb8` to `2146642`, so D05-1 and S05-24 changed no count: their new and changed tests import only `test/support/` (and the round 32 file's import, already allowed). QA's on-disk `--write` test and its cap at 383 (above). | PASS |

### Round 1's other observations

Observations 1 to 5 and 7 are unchanged by this round's code: the late
answer scan, the acreage offer and the map's tokens weren't touched (the
feature form only gained its `dispose` line), and observation 4's two
"(as built)" tests still pass (Save's own question on an unchanged form;
`holds` didn't change). Observation 6 is closed (above), and v0.4.0's
observations 137 and 139 are closed by S05-24.

### T1 to T3 for the new and changed test files

- **T1.** New: `test/tool/test_shards_test.dart` (the script),
  `test/ci_workflow_test.dart` (the workflow), `test/test_imports_test.dart`
  (the test tree's imports), `test/features/properties/property_form_screen_test.dart`
  (the form), and QA's `test/tool/test_shards_qa_test.dart` and
  `test/test_imports_qa_test.dart`: each named for its unit, none for a
  round. Changed: `form_session_test.dart`, `form_guards_test.dart`,
  `formatting_test.dart` and `release_signing_qa_test.dart` (dated
  notes), and QA's `form_session_qa_test.dart` and
  `entry_form_screen_qa_test.dart` (the round in the group and test names
  and the header). The round 32 file keeps its name: AC1 asked for its
  test to change in place, and S05-24 didn't rewrite its unit, so merge on
  touch doesn't move it yet.
- **T2.** No new or changed file adds an import of a test file (S05-23's
  scan passes with QA's files in place: 383 entries). The round 32 file's
  import of `property_form_discard_test.dart` is on the list.
- **T3.** QA's two D05-1 "(as built)" twins are deleted, and the round 32
  observation 137 test lost "(as built)" when it changed to expect the
  fix.

**The "(as built)" tests that remain** (37 in 20 files): round 1's table
less its rows for `entry_form_screen_qa_test.dart` (2, deleted with
D05-1's fix) and `property_form_suggestions_round32_qa_test.dart` (1,
fixed by S05-24). Every other row stands, for the reason given there.
(Round 1's text said 42; its table listed 40. QA counted the test names
again this round: 37, besides `owner_at_property_s04_49_test.dart`'s "the
hint shows as built", which isn't an "(as built)" test.)

### Defects (round 2)

None.

### Observations (round 2; not defects)

8. **The source check "no form waits after `leave()`" is narrow** (D05-1;
   low). It finds `endOfFrame` in the five forms and an `await` as the
   statement right after `_session.leave();`. It doesn't see a wait after
   another statement (`_session.leave(); x(); await y; pop();`), a
   post-frame callback, or the entry form's `leaving?.call()` in
   `_close`. As built, every `leave()` is followed in the same step by its
   pop or `go` (QA's reading), and the widget tests (the developer's five
   and QA's six) are the net.
9. **Back's "Discard" on a Log work form opened on its own** (D05-1;
   trivial; reading only, older than the fix). Such a form (opened with
   `go`, from a notification or a cold start) closes through `_close`,
   which awaits `selectCurrentProperty` before `router.go(home)`.
   `leaveAfterFrame` checks the route before calling it, not after that
   wait, so a Home reminder tapped during the property's write goes on
   and is then replaced by the form's `go(home)`: Home shows either way,
   for whichever property was selected last. The window is one settings
   write, and no test stages it. If it matters, `_close` could check
   `mounted` and the route again after the wait.
10. **A release with a bad version shows as failed only when the shards
    end** (S05-22; trivial). The build job still stops in under a minute
    and nothing is built or published, as `docs/releasing.md` says, but
    the run goes on until the six shards finish (about 13 minutes)
    before it shows as failed. The doc's "about 25 minutes" is for the
    main session to update after v0.5.0's release (the handoff says so).
    Also, "Print the 20 slowest test files" pipes into `tee` with no
    `pipefail`, so an error from the script wouldn't fail that step (it
    only informs).
11. **Still to observe on GitHub** (S05-22 AC3, AC4, AC6): a push to
    `main` while another `main` run goes on (both finish), a tag's and
    the button's runs (never canceled; release-build after all six
    shards), a docs-only push (no run) and one under `docs/design/data/`
    (a run), and `-j 4`. The v0.5.0 merge and release are the next
    chance.

### The owner's phone steps (round 2)

None: D05-1's window is one frame, S05-24 is covered by widget tests
through the whole form with the fake lookup, and S05-22 and S05-23 are CI
and test plumbing.

### Review of the code against CLAUDE.md and the decisions (round 2)

| Rule | Finding |
| --- | --- |
| D42 | The session still owns the form's life; `leaveAfterFrame` adds no phase, only how long its registration says "closing". |
| D10, layers | `form_session.dart` imports only `core/` (unchanged); `layers_test.dart` passes. |
| NFR-15 | No validation added or removed; a refused property Save is still said, and its suggestions are advice that never block. |
| D6, O15 | No schema, stored name, key, route or text change. |
| Offline, secrets, packages | Nothing new needs the network (the suggestions use the phone's lookup, as before); no secret; no package. The workflow adds `actions/download-artifact@v4` (official), and its new jobs read no secret and may only read. |
| American spelling (O34) | New names, comments, tests and workflow text are in American English; the spelling guards pass. |
| Dead code | None: `AddressSuggester.reopen()` is now used; the D05-1 twins are gone. |
| Generated code | `build_runner` leaves the tree clean. |
| Obvious bugs | None found. |
| Skipped tests | The test host's 12 (11 need `TZ=America/Chicago`, one `SEED_MAP_BACKUP`); none hides a defect. |

### Sprint 5 (v0.5.0) status after round 2

- S05-18: **Done** (round 1).
- S05-19: **Done** (D05-1 fixed).
- S05-22: **Done**, with observation 11's checks left to observe on
  GitHub.
- S05-23: **Done**.
- S05-24: **Done**.

**Open defects:** none.

## Round 3: S05-1

On 2026-12-05 (the last shard ended at 00:11 UTC on 12-06), in its own
git worktree, with Flutter 3.50.1 at `/opt/flutter` and no Android SDK,
after `git reset --hard fcbc308`
("Merge S05-1 into sprint-05"). S05-1 is `8925ad4` (built on `17dabb8`).
QA touched no file under `app/lib/`. QA's mutation probes ran on a `git
archive` of `fcbc308`'s `app/` in the scratchpad. A developer was building
S05-2 and S05-13 on this machine at the same time (load average up to
14).

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-1 Schema v5: where features and the boundary were | 9 | 9 | 0 | 0 | Done |

No defects. Observations 12 to 20 (low or trivial); none needs the owner.
One phone check for the release: upgrading v0.4.0's real database (below).

### Results of analyze and test (round 3)

Run from `app/` after `git reset --hard fcbc308`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's one new and three changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's files in place) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time | All passed: **8,510 passed, 12 skipped, 0 failed**. Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 225 of 674 files, 2,618 passed, 3 skipped, 23:31:40 to 23:54:34 (22:54). Shard 2: 225 of 674 files, 2,945 passed, 5 skipped, 23:31:40 to 23:57:44 (26:04, beside shard 1). Shard 3: 224 of 674 files, 2,947 passed, 4 skipped, 23:54:48 to 00:11:14 (16:26, beside shard 2 and then QA's files). 65:24 of shard time. QA's 17 tests are in them (`map_feature_repository_test.dart` and `entry_feature_repository_test.dart` in shard 1, `property_boundary_test.dart` in shard 2, `migration_v4_to_v5_qa_test.dart` in shard 3); without them, 8,493 passed. The 12 skipped are the test host's (11 need `TZ=America/Chicago`, one `SEED_MAP_BACKUP`) |
| QA's four new and changed files, alone | 77 passed (QA's 17 and the files' 60 earlier tests), 23:57:48 to 23:58:05, after QA put observation numbers into three test names (the files had already run in their shards with the same bodies) |

Logs: `qa-s05-round3-shard-1.log` to `-3.log`, `qa-s05-round3-analyze.log`,
`qa-s05-round3-setup.log` and `qa-s05-round3-probes.log` (with the probe
script `qa-s05-round3-probes.sh`), in the session's scratchpad.

QA added 17 tests (all run, none skipped) in one new file and three
changed ones, each formatted with `dart format`. No new or changed file
imports a test file (T2).

- `app/test/drift/app_database/migration_v4_to_v5_qa_test.dart` (6 unit
  tests, new; the 4 to 5 step's QA file, beside
  `migration_v3_to_v4_qa_test.dart`):
  - odd version 4 data: shapes this version can't read (JSON `null`,
    `[]`, a string, `{}`, a GeoJSON `Feature` wrapper with unicode and
    5,000 more characters) copied unread, as TEXT, byte for byte; a
    boundary that is the JSON text `null` (a row, since it isn't SQL
    NULL) and one that is a `Point`; a deleted property with a boundary
    and a live feature on it; ids with unicode. The ids are checked
    against UUID v5s worked out in the test from D1's namespace and the
    netstring name, not through `firstPlacementId`; every old table
    compared with `quote()`, so a value's type counts;
  - the repositories on that file hand out every odd row as stored, and
    running `deriveGeometry` on every feature and `deriveBoundary` on
    every live property changes nothing;
  - `deriveBoundary` on the deleted property (as built, observation 14);
  - an empty or blank boundary or shape can't exist at schema 4: both
    `json_valid` CHECKs refuse `""`, `" "` and `"\n"`, so the upgrade
    never meets one;
  - on an upgraded file, a move, an outline change, a clear, a redraw, a
    first outline on a property that had none, and a delete each use the
    rows the upgrade made (one placement, one boundary row), with the
    history on them;
  - 2,000 features (100 deleted) on 200 properties with boundaries, in a
    file: upgraded at the first query in 115 to 402 ms on this machine (402 under a load average of 14),
    each with one row (bound: 30 s). A scratch run of 20,000 features and
    2,000 boundaries took 737 ms (linear; not committed).
- `app/test/core/data/map_feature_repository_test.dart` (6 unit tests,
  group "QA S05-1 (round 3): placements"): the derive order and the read
  order are one ("from the beginning" first even when made last, then the
  date, then `created_at`, then id; the last placement handed out with a
  shape is `map_features.geometry`); features come out in their own order
  with only their own placements; reading 4 (observation 16); a move on a
  feature whose only live placement says nothing; the delete is one
  transaction (a placement's delete that fails leaves the feature live);
  `addPlaced` with only a "not there" date, today's date allowed.
- `app/test/core/data/property_boundary_test.dart` (4 unit tests, group
  "QA S05-1 (round 3): boundary rows"): draw, clear, draw again (reading
  2, observation 13); a dated "no boundary" row as the latest takes the
  outline and keeps its date; a deleted dated first row is restored with
  its date kept and a live row that says nothing is left alone;
  `clearBoundary` on a boundary written before its rows (as built,
  observation 15).
- `app/test/core/data/entry_feature_repository_test.dart` (1 unit test,
  group "QA S05-1 (round 3): watchFeaturesForEntry"): an entry's features
  come with their live placements in date order, a deleted feature with
  none, and the list is emitted again when a placement changes.

**Mutation probes** (on the scratch copy, each alone, then restored):

| Probe | Caught by |
| --- | --- |
| `deriveGeometry`'s order with NULLs last | 3 developer tests and QA's order test |
| The read order (`livePlacementsOrder`) without `created_at` | QA's order test and QA's `watchFeaturesForEntry` test only |
| `softDelete` without its transaction | QA's "one transaction" test only |
| `firstPlacementId`'s table name changed (`map_feature_placement`), so the step and the app agree with each other but not with D1 | The developer's AC4 add test and QA's odd-data migration test; none of the developer's migration tests |
| The step skips deleted features | The developer's AC2 and AC3 tests and QA's odd-data and large-file tests |
| The scan (AC5), 9 more ways to write the columns in its probe file | `customUpdate`, a batch's companion, `db.update(…).write`, `MapFeaturesCompanion.custom` and SQL in a trigger: caught. Interpolated table names, a `const` table name, `INSERT INTO map_features SELECT *`: not caught by this scan, but S03-21's write path scan refuses every `customStatement` and batch outside `database.dart`. A `RawValuesInsertable` keyed by `db.mapFeatures.geometry.name` through `RowWriter.update`: caught by neither (observation 19) |

The developer's seven probes (reading 7) were not repeated; QA's cover
the same ground from other sides.

### S05-1 Schema v5: where features and the boundary were

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `migration_v4_to_v5_test.dart`'s three AC1 tests on a fresh and an upgraded file: the columns and NOT NULLs (`PRAGMA table_info`), the foreign keys (`property_id` to `properties.id`, `map_feature_id` to `map_features.id`), the two CHECKs and only those (counted in the `CREATE TABLE` text: the date pattern is `log_entries`' GLOB, read in `log_entries.dart:76`; `json_valid`), no UNIQUE (in the SQL and in `index_list`), the three indexes on the right columns; what the CHECKs refuse (`2024/06/01`, `2024-6-1`, `not json`) and allow (a date alone, a shape alone, neither, `2024-02-30`); the upgraded schema equals a fresh one. Read: `map_feature_placements.dart` and `property_boundaries.dart` match. **The registry**: read against design 6.2's table: `property_id` and `map_feature_id` set once; `effective_from` and the shape shared, no group (each its own merge field), both in `historyColumns`; `map_features.geometry` and `properties.boundary` derived, their `historyColumns` gone; `rules` hold 6.2's three rules, the ids' rule, the placements' `deleted_at` rule and how each copy is worked out. `table_registry_test.dart`'s "S05-1 AC1" group (5), `registry_v3_test`, `wire_names_test` and `row_writer_test` pass in the full run. | PASS |
| 2 | `migration_v4_to_v5_test.dart`'s AC2 tests (the generated versions `[1, 2, 3, 4, 5]` and `drift_schema_v5.json`; every feature, deleted ones included, one placement, value by value, with drift's `migrateAndValidate` for 4 to 5; one boundary row for each property with a boundary, the deleted one included, none for the other; no old row changes; two copies give the same rows); `migration_test.dart`'s every-pair upgrades to 5 pass. QA's odd data, independent ids, the empty case and the large file (above). Read: `_from4To5` uses only `Schema5`'s objects and SQL, derives every id, copies the five stamps and `deleted_at` as stored and the shape unread, rebuilds nothing, and runs inside `_upgrade`'s one transaction before the foreign key check. | PASS |
| 3 | `migration_v4_to_v5_test.dart`'s AC3 test: a version 4 file, zipped with a schema 4 manifest, restored through `BackupService.restore` on a fresh phone: version 5, the same schema as a fresh file, every old row as it was, 4 placements and 2 boundary rows, and the repositories hand out the same live features with the same shapes (an unreadable one listed undrawn), each from the beginning, and the same boundary. Read: `backup_service.dart` is unchanged; a schema 4 backup opens through the same `stepByStep`. | PASS |
| 4 | `map_feature_repository_test.dart`'s AC4 groups (the add writes the feature and its first placement with the derived id; `addPlaced` with a first date and a "not there" date writes both, the second a UUID v4; one transaction, with a sink that fails on the placement; refusals write nothing; after each write the column is the latest live placement with a shape; two with one date: the later; written through `setDerived`, unstamped, no change, idempotent; no live shape keeps the last; an unreadable shape copied) and `property_boundary_test.dart`'s (the same for `deriveBoundary`, null included; a row that says nothing doesn't clear it). QA's order, transaction and "not there" tests. Read: `deriveGeometry` and `deriveBoundary` are the only writers (AC5), called last inside the transaction of every write that changes rows (`addPlaced`, `update`/`setGeometry`, `setBoundary`, `clearBoundary`); `softDelete` doesn't derive, which is right: a deleted feature keeps its last shape (NOT NULL) and its placements all go with it. Placement and boundary rows are written through `RowWriter` only (S03-21's scan, registry-driven, covers the new tables). | PASS |
| 5 | `derived_shapes_scan_test.dart` (2): on the analyzer's resolved code of `lib/`, the writes found are exactly `deriveGeometry` (through `setDerived`), `deriveBoundary` (through `setDerived`) and `addPlaced` (through `insert`), as a multiset, so a second insert in `addPlaced`, any other `RowWriter` method there, or `setDerived` from another function fails it; its probe file of 11 writes and 9 non-writes. QA's 9 more probes (above): the scan's limits are observation 19. | PASS |
| 6 | `feature_service_test.dart` (2): `FeatureService.softDelete` gives every live placement and every photo the feature's `deleted_at` (and stamp); another feature's placements untouched; a second delete changes nothing. `map_feature_repository_test.dart`'s AC6 group: a placement deleted earlier keeps its own `deleted_at`; the feature is then handed out with no placements. QA's "one transaction" test. | PASS |
| 7 | `property_boundary_test.dart`'s AC7 group: the first outline is the row with `firstBoundaryId`, from the beginning; after a clear, drawing restores that row with the new outline (one row); two phones make the same id; a boundary written before its rows gets the first row holding it first, so `changes` keeps it. QA's: a deleted dated first row restored with its date kept, a live row that says nothing left alone; QA's upgraded-file test (clear, redraw, one row). | PASS |
| 8 | `placement_test.dart` (11): `Placement.read` never throws (a date that isn't one kept as `unreadableDate`; an unreadable shape kept with its reason; "says nothing"); `readWorkDate`; `MapFeatureInfo`'s default placement. `map_feature_repository_test.dart`'s AC8 group (every reader: `getFeature`, `watchFeature`, `watchForProperty` with and without deleted; date order; deleted and empty rows left out; never rewritten by deriving or a rename; a feature written before its rows listed with none; streams emit again on a placement change) and `property_boundary_test.dart`'s (`getBoundaryRows`, `watchBoundaryRows`). QA's `watchFeaturesForEntry` test, and the odd-data file read through the repositories. | PASS |
| 9 | `map_feature_repository_test.dart`'s and `property_boundary_test.dart`'s AC9 groups, and QA's (a dated "no boundary" row as the latest; a placement that says nothing; draw, clear, draw again; the upgraded file). Every map, entry and photo test passes in the full run. **The changed existing tests**, each read in `git show 8925ad4` and each with a note dated 2026-12-05: the `changes` rows now on `map_feature_placements` and `property_boundaries` (`map_history_round7_qa_test` ×2, `map_feature_repository_test` S03-7 AC17, `property_boundary_test` S03-7 AC17, `entry_service_test` S03-10 AC5, `draw_shapes_test` S03-11 AC6, `draw_shapes_round12a_qa_test`, `feature_sheet_round11a_qa_test`): AC9's exception. The version pins (4 to 5, a "newer" backup 5 to 6, 19 tables, 16 registry tables, the statements drift ignores 9 to 10), registry roles and wire names: mechanical, as S04-2 did. The three stamp pins (`property_boundary_test` S03-7 AC6, and the two QA tests' feature `updatedAt` after "Move" and "Edit shape"): beyond AC9's literal exception, but a direct consequence of D7 and D36; each now checks that the placement or boundary row is stamped instead (observation 12). No test lost an assertion about what a user sees. | PASS |

**Readings 1 and 2 (the judgment asked for).**

- **Reading 1, stamps: no user-visible effect.** Every reader of
  `updated_at` in `lib/` was listed (`grep` for `updatedAt` and
  `updated_at`): the entry detail's "Last changed" (`entry_detail.dart`,
  `entry_providers.dart`) and `EntryService.update`'s "changed" flag read
  `log_entries` only; `map_symbol_choice_repository.dart` sorts its own
  rows; `plan_repository.dart` and `database.dart` copy or check stamps in
  steps. Nothing reads `map_features.updated_at` or
  `properties.updated_at`: features are listed by `created_at` then id,
  properties by name, and no screen shows a feature's or a property's
  "Last changed". **Sync:** SYN-4 merges field by field and D7 says a
  derived column is not merged but worked out again after a merge (design
  6.6's last row says so for these two); the move now travels on the row
  that holds it, stamped, and its `changes` row is on that row. **Backup:**
  the whole file. So the parent's stamp not moving loses nothing.
  Observation 12; no owner needed.
- **Reading 2, boundary history: nothing a user saw is missing.** The only
  reader of `changes` in `lib/` is `ChangeRecorder` itself (`_lastSeq`,
  and `changesFor`, which only tests call). No screen, report or backup
  reads it (a backup copies the file whole). Drawing the first outline is
  recorded by the row's `created_at`/`created_by` and outline; a clear by
  its `deleted_at` and the outline it keeps; a redraw after a clear writes
  one `changes` row holding the cleared outline (QA's test). One fact is
  no longer kept: when a cleared boundary is drawn again, restoring sets
  `deleted_at` back to null, so the clear's time and author are gone
  (before, a `changes` row held them). Features' deletes have never been
  kept in `changes` either. Observation 13; no owner needed now.

**Readings 3 to 7.**

- **3 (AC5's one other write).** Confirmed: `addPlaced`'s insert gives the
  NOT NULL column the first placement's shape, in the transaction that
  then runs `deriveGeometry`; the scan allows exactly that one insert.
- **4 (no live placement).** Confirmed, and pinned by QA's test: a live
  feature whose placements are all gone is handed out with
  `placements == []`, and `MapFeatureInfo`'s default applies only when no
  list is given. Observation 16 says what it means for S05-2 and S05-3.
- **5 (the order).** S05-2 AC1's text ("two with the same date are
  ordered by the one created later (then the higher id)") is the derive
  functions' order. Rows with a date that isn't one: observation 17.
- **6 (S05-9's writes and `addPlaced`'s checks).** The tables, registry,
  ids and both derive functions are public and in place. The placeholder
  checks: observation 18.
- **7 (the developer's probes).** Read, not repeated; QA's five code
  probes and nine scan probes (above) agree.

### T1 to T3 for the new and changed test files

- **T1.** New: `migration_v4_to_v5_test.dart` (the step),
  `derived_shapes_scan_test.dart` (the scan), `placement_test.dart`
  (`placement.dart`), `feature_service_test.dart` (`FeatureService`), and
  QA's `migration_v4_to_v5_qa_test.dart`: each named for its unit, none
  for a round. QA's other tests are `group('QA S05-1 (round 3): …')` in
  their unit's test file. `FeatureService.softDelete` is now tested in two
  files (observation 20). The developer's changed tests stay where they
  were (merge on touch: S05-1 rewrote none of their units' files).
- **T2.** No new or changed file imports a test file:
  `migration_v4_to_v5_test.dart` imports `backup_support.dart` and
  `feature_service_test.dart` `photo_test_helpers.dart`, both helpers
  already used that way; S05-23's scan passes in the full run.
- **T3.** S05-1 added and removed no "(as built)" test. QA's two (in
  `migration_v4_to_v5_qa_test.dart` and `property_boundary_test.dart`)
  name observations 14 and 15.

**The "(as built)" tests that remain** (39 in 22 files): round 2's 37 and
QA's two above, each for the reason its observation gives.

### Defects (round 3)

None.

### Observations (round 3; not defects)

12. **A shape change stamps the placement or boundary row, not the
    feature or the property** (S05-1, reading 1; trivial). As D7 and D36
    require. Nothing in `lib/` reads either parent's `updated_at`, and
    sync works on the row that changed (above). AC9's exception named only
    `changes` rows; the three changed stamp pins follow from the same
    decisions. If the analyst wants the record exact, AC9's text could
    name them too. No owner needed.
13. **Drawing the first boundary and clearing it write no `changes` row**
    (S05-1, reading 2; low). Nothing reads `changes` but tests, and nothing
    a user saw is lost (above). Only the time and author of a clear that
    is later drawn over are no longer kept anywhere. That is how features'
    deletes have always been, and design 6.2's table keeps history for the
    date and the shape only. If a later history view or the year-end
    report should list clears and deletes, adding `deleted_at` to the two
    tables' `historyColumns` records them; that belongs in the sync design
    pass, not to the owner now.
14. **`deriveBoundary` on a deleted property writes `boundary` NULL**
    (S05-1 AC2, AC4; low; for S05-9 and the sync design pass). The upgrade
    gives a deleted property's boundary row its `deleted_at` (AC2), so the
    property has no live row, and `deriveBoundary` writes null where the
    file had the outline; `deriveGeometry` on a deleted feature keeps the
    shape, since its column is NOT NULL. Nothing calls `deriveBoundary` on
    a deleted property today (`setBoundary` and `clearBoundary` refuse
    one, and the app can't delete a property), and the outline stays on
    the row. If a merge or S05-9's writes may re-derive a deleted
    property, the rule should say what its copy holds (skip a deleted
    parent, or read the rows deleted with it). Pinned by QA's "(as built,
    observation 14)" test.
15. **`clearBoundary` on a boundary written before its rows keeps the
    outline nowhere** (S05-1 AC9; low). `setBoundary` and `setGeometry`
    first make the first row hold such a parent's stored shape, so
    `changes` keeps it; `clearBoundary` finds no row, derives null, and
    the outline is gone (before S05-1, a `changes` row held it). Only raw
    SQL makes that state today: every boundary a v0.4.0 file or backup had
    gets its row in the upgrade. Making the row first, as `setBoundary`
    does, would close it. Pinned by QA's "(as built, observation 15)"
    test.
16. **A live feature with no live placement has an empty list** (S05-1,
    reading 4; for the analyst before S05-2 and S05-3). After the
    upgrade every live feature has exactly one live placement, so real
    data reaches this only through raw rows (many widget tests' helpers),
    a merge, or a removed last placement (S05-13 refuses that). If S05-2
    reads `[]` as "not there", such a feature drops off today's map while
    `map_features.geometry` still holds its shape; reading it as one
    placement from the beginning holding `geometry` (the
    `MapFeatureInfo` default) keeps D16's "a row can't blank the map" and
    keeps those tests' maps. S05-2 must handle `[]` itself: the default
    applies only when no list is given. A deleted feature (an entry's
    "Feeder 4 (deleted)") also comes with `[]`, which matters for S05-7
    (entries use the place on their date).
17. **A date that isn't a date sorts by its text** (S05-1, reading 5;
    note for S05-2). The derive functions order in SQL, so `2025-02-30`
    sits between Feb 28 and Mar 1 and `9999-99-99` (which passes the
    CHECK) sorts last and becomes the derived copy if it has a shape.
    S05-2 must order such rows the same way, or the derived copy and
    today's map can disagree.
18. **`addPlaced`'s placeholder date checks** (S05-1, reading 6; note for
    S05-13 and S05-21). They take any `DateTime` with no time of day: a
    local `DateTime(2026, 6, 1)` is today's date by its fields but an
    instant after today's UTC day, so it is refused as in the future when
    the zone is behind UTC (D2 wants UTC date-only values); a year before
    0 passes the checks and the CHECK then refuses it with a
    `SqliteException`, not an `ArgumentError`. The words ("A date can't be
    in the future", "Taken down on must be after On the property since",
    "must be a date with no time") are placeholders; nothing calls
    `addPlaced` with dates yet.
19. **What the derived-shapes scan lets through** (S05-1 AC5; trivial).
    It reads literal map keys only, so a `RawValuesInsertable` keyed by
    `db.mapFeatures.geometry.name`, passed to `RowWriter.update`, gets past
    it, and `RowWriter.update` writes a derived column without complaint
    (unstamped, D7). Raw SQL it misses is refused by S03-21's write path
    scan. As with observation 73's scans, honest mistakes are the target.
20. **`FeatureService.softDelete` is tested in two files** (T1; trivial).
    `feature_photos_deleted_with_test.dart` (S03-17 AC5) and the new
    `feature_service_test.dart` (S05-1 AC6). The new file has the right
    name; the older one can merge into it when a story next rewrites
    `FeatureService`.

### The owner's phone steps (round 3)

One, for the v0.5.0 release: **upgrading v0.4.0's real database.**

1. On the phone with v0.4.0 and its real data, before updating: open each
   property's map and note (or screenshot) the boundary and where a few
   features are, including a line and an area; open two feature sheets
   (name, type, activity, photos, linked entries). In Settings, "Backup
   and restore", tap "Export a backup" and keep the zip.
2. Install v0.5.0 over v0.4.0 (an update, not an uninstall).
3. Open the app: it starts with no error (the upgrade runs at this
   start), and Home shows the same property.
4. Open each property's map: the same boundary and the same features in
   the same places; the overview's points where they were.
5. Open the same two feature sheets: the same fields, photos and entries.
   Open a Log work entry linked to a feature: it still names it.
6. Move one feature a little and save; close and reopen the app: it is at
   the new place. Move it back.
7. In "Backup and restore", tap "Restore from a backup" and pick the zip
   from step 1: "Backup restored", and the map reads as in step 4.

If any step fails, keep the backup and report what the screen showed.

### Review of the code against CLAUDE.md and the decisions (round 3)

| Rule | Finding |
| --- | --- |
| D1, D9 | The first placement's and first boundary row's ids are `derivedId` of the table name and the parent id, in the step and in the app alike (checked independently); every later row is a UUID v4. The step uses only `Schema5`'s objects and SQL and derives every id. |
| D3 | A deleted feature's live placements get its stamp and `deleted_at` in one transaction; a restore of the first boundary row clears its `deleted_at`. |
| D5 | Placement and boundary rows go through `RowWriter` (S03-21's registry-driven scan covers both tables). |
| D6 | The two columns keep their names; the new tables' names and columns are in the wire names test. |
| D7, D36 | One function per derived column, through `setDerived`, called last in each write's transaction; the scan pins it (AC5). Observation 14 for a deleted parent. |
| D8 | Two CHECKs per table, none joining the date and the shape; no UNIQUE. |
| D16 | Shapes and dates are read tolerantly and never rewritten; unreadable rows are listed. |
| O15 | One make-migrations step in the one upgrade transaction with the foreign key check; no copy first and no stop-at-every-statement tests, as O15 allows before v1.0. |
| D10, `core/domain/` purity | `placement.dart` is pure Dart; `map_feature.dart` imports only `core/domain/` (`ids.dart`, which uses the approved `uuid` package as before). `layers_test.dart` passes. |
| NFR-15 | `addPlaced`'s refusals are data validations (dates); no rule blocks. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package added. |
| American spelling (O34) | New names, comments and tests are in American English; the spelling guards pass. |
| Dead code | None found. `add` stays as a one-line wrapper on purpose (five test fakes override it). |
| Generated code | `build_runner` leaves the tree clean; the v5 dump and generated helpers are committed. |
| Performance | 2,000 features upgrade in under 0.5 s and 20,000 in under 0.8 s on this machine; the step reads each table once and inserts row by row in the one transaction. |
| Obvious bugs | None found. |
| Skipped tests | The test host's 12 (11 need `TZ=America/Chicago`, one `SEED_MAP_BACKUP`); none hides a defect. |

### Sprint 5 (v0.5.0) status after round 3

- S05-18: **Done** (round 1).
- S05-19: **Done** (round 2).
- S05-22: **Done** (round 2), with observation 11's checks left to
  observe on GitHub.
- S05-23: **Done** (round 2).
- S05-24: **Done** (round 2).
- S05-1: **Done**, with one phone check for the release (above).

**Open defects:** none.

## Round 4: S05-2 and S05-13

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard d49734d`
("Merge QA Sprint 5 round 3 (S05-1) into sprint-05"). S05-2 and S05-13
are `9933845`, merged as `3d9cf32`. QA touched no file under `app/lib/`.
QA's mutation probes ran on a copy of the worktree's `app/` in the
scratchpad. A developer was building S05-21 on this machine at the same
time (load average up to 16 on four cores).

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-2 Places over time: reading the map for a date or a year | 10 | 10 | 0 | 0 | Done |
| S05-13 What a change may do: the answers, their dates, validations and advice | 9 | 9 | 0 | 0 | Done |

No defects. Observations 21 to 30, none for the owner:

- 21 to 23 are the three texts the developer added where the design gives
  none (readings 2, 4 and 5). They are for the analyst, and QA agrees
  with each.
- 24 is a design gap (reading 3).
- 25 to 30 are notes for S05-3, S05-6, S05-7, S05-9, S05-12, S05-14 and
  the sync design pass.

Observation 27 should be settled before S05-9 writes "It wasn't there
yet". With two rows on one date, that answer can leave the feature on
the year shown, which contradicts the dates its box names (D40).

### Results of analyze and test (round 4)

Run from `app/` after `git reset --hard d49734d`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's 4 new and 6 changed test files (one is the test fix below) and the two docs |
| `flutter analyze` | No issues found! (before QA's files and with them) |
| `dart format` | QA's files formatted; `dart format test/` changes nothing |
| `flutter test` (UTC), the committed shards (T4), two at a time | All passed: **8,740 passed, 12 skipped, 0 failed** (683 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 228 files, 2,687 passed, 3 skipped, 00:32:28 to 00:59:07 (26:39). Shard 2: 228 files, 3,062 passed, 5 skipped, 00:32:40 to 01:02:11 (29:31, beside shard 1 and QA's probes). Shard 3: 227 files, 2,991 passed, 4 skipped, 00:59:24 to 01:15:13 (15:49, beside shard 2). 71:59 of shard time. QA's 71 tests are in them: `map_feature_repository_test.dart` and `placements_qa_test.dart` in shard 1; `property_boundary_test.dart`, `map_filter_test.dart`, `map_shown_test.dart`, `placement_checks_qa_test.dart` and `placement_texts_qa_test.dart` in shard 2; `placement_changes_qa_test.dart` and `asked_test.dart` in shard 3. Without QA's tests, 8,669 passed. The 12 skipped are the test host's: 11 need `TZ=America/Chicago` and one needs `SEED_MAP_BACKUP` |
| QA's three renamed files, alone | 96 passed, 01:02:26 to 01:02:38. QA put observation numbers into six test names after those files had run in shards 1 and 2 with the same bodies: `map_feature_repository_test.dart`, `placement_checks_qa_test.dart` and `map_filter_test.dart` |
| The developer's seeded property test (S05-13 AC5) with five other seeds | A scratch copy of `placement_changes_test.dart` with `seed: 1`, `42`, `777`, `20261206` and `99991231`, each over 1,500 histories instead of 500 (7,500 histories, about 165,000 changes): all passed, 22 to 25 s each. The copy was deleted before the shards ran |

Logs are in the session's scratchpad: `qa-s05-round4-shard-1.log` to
`-3.log`, `qa-s05-round4-analyze.log` (with QA's files),
`qa-s05-round4-analyze-base.log` (before them),
`qa-s05-round4-setup.log`, `qa-s05-round4-seeds.log`,
`qa-s05-round4-renamed.log`, and `qa-s05-round4-probes.log` and
`qa-s05-round4-probes-p11.log`, with their script
`qa-s05-round4-probes.py`.

QA added 71 tests, all run and none skipped, in four new files and five
changed ones. Each file is formatted with `dart format`. They import
only `test/support/placement_helpers.dart` and files they already
imported (T2).

- `app/test/core/domain/map/placements_qa_test.dart` (20 tests, new; the
  QA file of `placements.dart`):
  - **The readers against the rows read literally.** 400 seeded
    histories with ties on the date, on `created_at` and on the id,
    "not there" rows, shapes this version can't read and "from the
    beginning" rows. On every day from 2019 to 2026 (over 1.1 million
    days), `onDate` equals a reading that doesn't use `PlaceHistory`:
    each date's row created last (then the higher id) counts, and the
    latest of those on or before the day holds.
  - For the same histories, `today` is the last row that counts, and
    `inYear` (2018 to 2027) is where the feature stood on its last day
    there in the year (O49). `shownIn` agrees with all three readers,
    and the rows that count plus those replaced are every row.
  - In 300 more histories, each place's `isFirst`, `hasNext`,
    `followedByNotThere`, `followedOnlyByNotThere` and `removedOn`
    match the rows.
  - **Year ends.** Dec 15 to Feb 10 across the year end. Moves on Feb
    29, 2024 and on Mar 1 in leap and other years. A move on Jan 1 and
    one on Dec 31. Taken down on Dec 31 and on Jan 1. Put in on Dec 31.
    Taken down and put back in one year. Years 1 and 9999.
  - **Stored dates that aren't real dates.** `2026-02-30` holds from Feb
    28, `2026-13-01` from Dec 31, `2024-02-30` from Feb 29, `2026-00-10`
    from Dec 31, 2025, and `2026-03-00` from Feb 28. A real Feb 28 next
    to `2026-02-30` holds no day, so the year's map and every date skip
    it. `9999-99-99` is today's place while every real day reads the row
    before it. `2026-02-29` (2026 isn't a leap year) sorts between Feb 28
    and Mar 1. Two rows with one unreadable text: the later one counts.
    300 seeded histories mixing 15 kinds of odd text (non-date text,
    blank, full-width digits, `0000-00-00`, a time) never make a reader
    throw.
  - **The empty list** (round 3's observation 16). Given
    `MapFeatureInfo`'s default, a feature with no rows is there on every
    date, in every year and today, as the first place with nothing after
    it. Rows that say nothing count as none. A lone dated "not there"
    row is history, so the default doesn't stand in. The boundary gives
    no default, so no rows means no boundary, and a default that says
    nothing is ignored. An unreadable default is listed and not drawn.
  - **`placesShown`** resolves one list differently for today, two years
    and two dates, keeping the order given.
- `app/test/core/domain/map/placement_changes_qa_test.dart` (11 tests,
  new):
  - **AC1, AC5, AC6 and D40, checked independently.** 300 seeded
    histories (seed 6122026; 1 to 5 places on distinct dates, often Jan
    1, Dec 31, Feb 28 and Mar 1; five todays including Feb 29 and Mar 1,
    2024). Each is asked on today's map, the current year, two past
    years and a date, sometimes with the feature added today.
  - Each of the six answers is checked against design 6.3's table and
    6.1, written out in the test: offered or not, the default and the
    limits. Each offered answer is applied at both limits, at its
    default and on a random day.
  - Each day from 2008 to today is then read before and after by a
    reading that doesn't use `PlaceHistory`. The days that differ are
    exactly `changedDates`' days, and on them the new place is the
    answer's. Today's map differs exactly when `maps.today` says so. A
    year's map differs exactly in `maps`' years, where the year's map is
    where the feature stood on its last day there.
  - One day before the first limit is refused with "Choose a date from
    … to …", both ends named. One day after the last is refused with
    "Date can't be in the future" when the limit is today, else with the
    same message.
  - Every answer is applied over 100 times. About 20 s.
  - **The plain case.** A place that began today, on today's map or the
    current year, is a fix and "It moved" isn't offered. A date view of
    today and a past year aren't the plain case. Local times keep their
    own calendar date (D2).
  - **A past year's "Add" (Q203).** On 2023: since Jan 1, 2023, any day
    up to today or blank; taken down after it, Jan 1, 2024 by default.
    With those dates the box reads "Maps that change: 2023 to 2026, and
    today's." or "Maps that change: 2023.", and neither gives the advice.
    Last year's "Add" on Jan 1 defaults to today, inside its limits. It
    isn't offered on today's map, the current year, a later year or a
    date.
  - **Readings 1 to 3** (below).
  - **Rows with one date** (observation 27): one "(as built)" test, and
    "It moved later" (which holds).
- `app/test/core/domain/map/placement_checks_qa_test.dart` (12 tests,
  new):
  - **Validations.** Written dates that aren't real or aren't a date's
    shape give "Choose a date"; today passes; tomorrow gives "Date can't
    be in the future". The limits' message carries today's date ("Choose
    a date from Mar 4, 2024 to Dec 6, 2026"). "No longer there" with no
    date gives "Choose the date it was taken down". "Taken down on" on
    or before the day it was put in gives "Choose a date after the day it
    was put in", and a future one gives the future message first. A
    shape of another kind gives "The shape doesn't match the feature".
    One "(as built)" test for observation 27.
  - **Advice.** The singular (reading 5) and the plural. An entry on the
    "No longer there" date counts as "after", and one on the "It wasn't
    there yet" date doesn't count. "1 entry from these dates will show
    North fence with this shape." The entry advice on the first day, the
    day before removal and the removal day. Reading 4 names the nearest
    place passed. A passed "not there" row (observation 22). A past
    year's "Add" kept off the year by either date.
- `app/test/core/domain/map/placement_texts_qa_test.dart` (13 tests,
  new). Each text is built end to end, from a real history through the
  offers, `changedDates` and the text functions, and compared word for
  word with "Texts and labels":
  - the not-offered lines on the 2023 map for a feature removed in 2023,
    each once and then the closing line once;
  - "changed" for an area in both lines that have it;
  - "somewhere else before";
  - reading 7 on a date and on the current year;
  - "It moved later" without and with a first day;
  - "Fix position" until today;
  - "It wasn't there yet" and "No longer there" on 2023;
  - "It's back" in 2026 after a 2025 removal (it changes 2026 and
    today's and leaves 2025, as design 6.1 says);
  - a 120-character name with quotes;
  - the boundary's "Add to the 2023 map?" in its three cases.
- `app/test/core/domain/map/map_filter_test.dart` (4 tests, group "QA
  S05-2 (round 4): onlyWithWork and "Show" over time"):
  - all 216 combinations of year (none, a year it was there, one it
    wasn't), switch, there that year, on today's map, last year (none,
    2022, 2023) and work years. The year, the switch and the other
    filters are as 6.3's table says, and the result shows the feature;
  - v0.4.0's default text, written as a literal, reads as the default
    filter, and today's default text less the switch is that literal;
  - the switch reads back beside an unknown key and in another key
    order;
  - observation 28.
- `app/test/core/domain/map/map_shown_test.dart` (3 tests, group "QA
  S05-2 (round 4): the view values"): one year made three ways is one
  value, and Jan 1 as a date isn't the year; dates keep their own
  calendar fields (a local 23:59 on Dec 31, and Feb 29); an unknown view
  makes `shownIn` throw an `ArgumentError`.
- `app/test/core/widgets/asked_test.dart` (2 widget tests, group "QA
  S05-2 (round 4): the token with a year and a date"). With S05-2's real
  `MapShown.year` and `MapShown.on` (S05-18's own tests use a private
  stand-in), a token stays current for an equal year or the same
  calendar date at another time of day. It goes stale on another year,
  on Jan 1 as a date, on the next day and on today's map.
- `app/test/core/data/map_feature_repository_test.dart` (5 tests, group
  "QA S05-2 (round 4): the pure reader and the derived shape"):
  - **The test asked for.** 60 seeded features with rows written as
    stored, through SQL. The dates are `2024-02-30`, `2025-13-01`,
    `2026-00-10`, `2026-02-30`, `9999-99-99`, real dates either side of
    them, and none. There are ties on the date, on `created_at` (one
    millisecond apart, and equal) and on the id (upper and lower case),
    plus "not there" rows. For each feature, after `deriveGeometry`:
    - the repository hands its placements out in exactly
      `comparePlacements`' order;
    - today's place in `PlaceHistory` (read with the feature's default)
      holds the stored `map_features.geometry`, text for text;
    - a feature not on today's map has its last stored shape there.
  - Non-date text can't reach the reader from the database: the CHECK
    refuses `not a date`, a blank, `2026-2-3` and full-width digits.
    `9999-99-99` gets in, and is handed out with its text.
  - Two "(as built)" tests: observations 25 and 26.
  - A deleted feature, as an entry names it, comes with no placements.
    With its default it was there on every date; without one it never
    was (observation 30).
- `app/test/core/data/property_boundary_test.dart` (1 test, group "QA
  S05-2 (round 4): the pure reader and the derived boundary"). The same
  check for boundary rows: 40 seeded sets with odd dates, ties, "no
  boundary" rows and a `Point` outline this version can't read. The
  rows come in `comparePlacements`' order, and `PlaceHistory(rows).today`
  holds exactly `properties.boundary`, null included.

**Test fix: round 3's flaky test** (reported by the S05-21 developer
during this round). `QA S05-1 AC8: an entry's features come with their
live placements …`, in `app/test/core/data/entry_feature_repository_test.dart`,
failed 3 of 4 runs on its own.

- **Why it was flaky.** It recorded each emitted list as counts in list
  order (`[2, 0]`). Both links get the same stamp, and
  `watchFeaturesForEntry` orders by `created_at` and then by the link's
  random id, so the order of the two features was random.
- **The fix.** The test now records counts by feature id (`{a: 2, b:
  0}`), with a dated note in the file (2026-12-06). No `lib/` change: the
  order of two features linked in one write isn't part of S05-1 AC8.
- **Checks.** Run alone 8 times: passed every time. The whole file (9
  tests) and `flutter analyze` pass. The file ran in shard 1 before the
  fix and passed there by chance; its count is unchanged.

**Mutation probes.** Each change was made alone in the scratch copy, the
13 test files of these stories were run, and the file was restored:

| Probe | QA tests that fail | Developer tests that fail |
| --- | --- | --- |
| `comparePlacements` compares `created_at` backward | 10: both database checks (features, boundary), the literal-rule check, the odd-date ties, the two rows with one date | 3: two order tests, the seeded test |
| A month past 12 reads as Jan 1 of the next year | 2 | 1 |
| The year's map takes the first place that held in the year, not the last | 7 | 8 |
| "No longer there"'s maps start in the year the place now ends in | 4: the independent check, readings 1 and 2, the "No longer there" maps line | 2 |
| The maps ignore a later shape beginning in the last year | 1: the independent check | 5 |
| "No longer there" on a past year isn't clamped to Jan 1 (reading 1 undone) | 2 | 1 |
| "It moved later" reaches today, past the place's last day | 1: the independent check | 6 |
| The plain case ignores the day the feature was added | 2 | 1 |
| "Show" keeps the switch on when the year becomes a last year with no work | 1: the 216-input sweep | 3 |
| An entry on the "No longer there" date isn't counted | 2 | 1 |
| The default for an empty list is never used | 5: the empty-list group and the deleted feature | 2 |
| "moved" for an area in the not-offered lines | 1 | 1 |
| A date view keeps its time of day | 2: the view values and the token | 1 |
| The current year isn't today's view for a change | 2 | 2 |
| A missing `onlyWithWork` reads as off | 1 | 3 |

Every probe was caught by both QA's tests and the developer's. The
first try at the empty-list probe didn't compile; it was rerun with a
mutation that compiles (`qa-s05-round4-probes-p11.log`).

### S05-2 Places over time: reading the map for a date or a year

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `placements_test.dart`'s AC1 groups: the order; a later-created row counts and the other is replaced; the higher id; each place's days; S05-1's order; today's place is the latest row; four tests on dates that aren't real dates; three on the empty list. QA's literal-rule check over 400 histories, its "stored dates that aren't real dates" group (6), the 60-feature database check against `map_features.geometry` and the order `getFeature` hands out, the 40-set boundary check against `properties.boundary`, and the empty-list group. Read: `comparePlacements` matches `livePlacementsOrder` term for term (date text with NULL first, then `created_at`, then id). Stamps are cut to whole milliseconds (`stampTime`), so their text and time orders agree, and ids are UUIDs, so UTF-16 and UTF-8 orders agree. Rows the app never writes can differ (observation 26). | PASS |
| 2 | `placements_test.dart`'s AC2 group (8). QA's literal-rule check on every day from 2019 to 2026, and the year-end group: Dec to Feb, Feb 29 and Mar 1, Jan 1 and Dec 31. | PASS |
| 3 | `placements_test.dart`'s AC3 group (3, with a row dated 2999). QA's check against the last row that counts, the database check (today's place is the derived shape), and `9999-99-99` as today's place. Read: `today` reads no date. | PASS |
| 4 | `placements_test.dart`'s AC4 group (9). QA's check of `inYear` against O49 read literally (where the feature stood on its last day there in the year) for 10 years × 400 histories. Moves and removals on Jan 1 and Dec 31; put back in the same year; years 1 and 9999; a real day that holds no day skipped. | PASS |
| 5 | `placements_test.dart`'s AC5 group (7) and `map_shown_test.dart` (3). QA's check of every place's flags against the rows (300 histories), `placesShown` per view, the view values, and the token with a real year and date. Read: `Place` gives the id, `firstDay`, `lastDay` (null until today), `isFirst`, `hasNext`, `followedByNotThere` and `removedOn`. | PASS |
| 6 | `placements_test.dart`'s AC6 group (2). QA's histories with shapes this version can't read (there, listed and not drawn), an unreadable default, and the boundary's `Point` outline. | PASS |
| 7 | `placements_test.dart`'s AC7 group (3). QA's boundary database check, and no rows meaning no boundary on every reader. | PASS |
| 8 | `map_filter_test.dart`'s AC8 group (11). QA's sweep of all 216 inputs. Read: `showingOverTime` takes plain values only, and `map_filter.dart` imports nothing about placements. | PASS |
| 9 | `map_filter_test.dart`'s AC9 group (7), with v0.4.0's text written as a literal (`{"hiddenActivities":["census"],"hideNoActivity":true,"hiddenTypes":["gate"],"year":2026}`). It reads as the same filter with the switch on, and the new text less `onlyWithWork` is the literal, key for key. QA's default-text literal and its unknown-key and key-order checks. **The changed filter-text tests**, each read in `git show 9933845` and each with the note "S05-2 AC9 (2026-12-05): the text gains `onlyWithWork` after the four keys, which keep their names and values (D6).": `map_filter_test.dart` (S03-6 AC12), `map_filter_show_year_round10_qa_test.dart`, `map_filter_store_test.dart` (S04-31 AC4), `map_filter_store_show_year_test.dart` (two S04-38 AC3 tests) and `show_hidden_feature_round6_qa_test.dart`. Each only appends `,"onlyWithWork":true`, and none lost an assertion. Every other filter test passes unchanged in the full run, including S04-38's "Show" tests, since `showing` is unchanged. | PASS |
| 10 | `placements_test.dart`'s AC10 group (3: `domainViolations` on `placements.dart`, `map_shown.dart` and `map_filter.dart`, and the scan failing on a clock read); `layers_test.dart` in the full run. Read: each file's imports are within `core/domain/map/`; no `DateTime.now`. | PASS |

### S05-13 What a change may do: the answers, their dates, validations and advice

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `placement_changes_test.dart`'s AC1 groups: a place that runs past the year, one that ends inside it and is followed by "not there", the only place, and a past year's "Add". They cover ending inside the year, running past it, running until today, the only place, the first place and a place followed by "not there", on today's map, a past year, the current year and a date. QA's independent check of every answer against 6.3's table in 300 histories × 5 views, and its Q203 group. Read: one function per question, and `offerFor`. | PASS |
| 2 | `placement_changes_test.dart`'s AC2 group (6). QA's three boundary "Add" cases end to end (dates and the maps line). Read: the boundary's answers are the same functions on its rows; `offerYearAdd` and `yearAddDates` give 6.5's three cases. | PASS |
| 3 | `placement_texts_test.dart`'s AC3 group (5). QA's four end-to-end tests: the five lines word for word, "changed" for an area, the closing line once, and reading 7. | PASS |
| 4 | `placement_changes_test.dart`'s AC4 group (4). QA's two plain-case tests (today's map and the current year; not a date view or a past year; local calendar dates, D2). | PASS |
| 5 | `placement_changes_test.dart`'s AC5 groups: the example (2022 and 2023, not 2024), each answer's dates, `applyAnswer`, and the seeded test over 500 histories. QA re-ran that test with five other seeds over 7,500 histories in all, and added an independent day-by-day and year-by-year check over 300 more histories that doesn't use the code's own reading. Rows with one date are outside AC5 ("no two places with one date"); observation 27. | PASS |
| 6 | `placement_checks_test.dart`'s AC6 groups (16). QA's validation group (5) and the generated check (every limit refused one day outside it, with its message). Read: each validation is a function with its message. `futureDateMessage` is reused from `entry_validation.dart`. The shape rules are the repository's `_checkShape` (`validateLine`, `areaPointCountProblem`, `areaProblem`). | PASS |
| 7 | `placement_checks_test.dart`'s AC7 group (9). QA's advice group (7). Read: each is an `Advice.note` with its count and blocks nothing. | PASS |
| 8 | `placement_texts_test.dart`'s AC8 groups (11): the four ⟨when⟩ cases for a point, a line, an area and the boundary; "Fixed …"; the maps line's six forms and reading 2's seventh. QA's end-to-end sentences and maps lines. | PASS |
| 9 | `placement_checks_test.dart`'s AC9 group (2: `domainViolations` on the three files; today as a parameter); `layers_test.dart` in the full run. Read: imports within `core/domain/`; no clock. | PASS |

### The developer's readings 1 to 8

1. **"No longer there"'s limits on a past year start at Jan 1 of the
   year.** Agreed: 6.1's rule. 6.3's table ("after the place's own
   date") would let a 2021 date be chosen on the 2023 map, and 6.1's
   "Earlier maps keep it" would then be false. QA's reading 1 test pins
   the limits and the message ("Choose a date from Jan 1, 2023 to Dec 6,
   2026"), and that the 2022 map doesn't change.
2. **"Maps that change: today's."** Observation 21.
3. **A move on Jan 1 after the year shown.** Confirmed: only "Fix
   position" is offered and no line is given (QA's reading 3 test).
   Observation 24.
4. **"That is after the place from …"** Observation 22.
5. **The singular advice.** Observation 23.
6. **"Delete" and "Remove it from every year" have no function.**
   Agreed: D38 gives them no dates. They are offered in every view, so
   there is nothing to work out.
7. **Not-offered lines on a date or today's map.** Confirmed by QA's
   reading 7 test: on a date and on the current year only "already
   marked removed" is given. A later move gives no line there.
8. **Each advice is `Advice.note`.** Agreed: these say what the app
   keeps. They aren't compliance rules with a source (NFR-15).

### T1 to T3 for the new and changed test files

- **T1.**
  - The developer's new files are each named for their unit, none for a
    round: `placements_test.dart`, `map_shown_test.dart`,
    `placement_changes_test.dart`, `placement_checks_test.dart` and
    `placement_texts_test.dart`. S05-1's `placement_test.dart` is
    unchanged.
  - QA's four new files are those units' QA files
    (`<unit>_qa_test.dart`). QA's other tests are `group('QA S05-2
    (round 4): …')` in the unit's own test file: `map_filter_test.dart`,
    `map_shown_test.dart`, `asked_test.dart` (the token's unit), and the
    two repository files. The two database checks test the pure reader
    against the repositories' derived columns, so they sit beside round
    3's order tests.
  - The developer's five changed filter-text pins stay where they were.
    S05-2 adds to `map_filter.dart` and rewrites none of those units, so
    the two round-named files aren't merged yet.
- **T2.** `test/support/placement_helpers.dart` is new and shared by nine
  files: the developer's four, QA's four new files and
  `map_shown_test.dart`. It imports only `lib/` (`geo_point.dart`,
  `geojson.dart`, `geometry.dart`, `placements.dart`). No new or changed
  file imports a test file. S05-23's scan passes in the full run.
- **T3.** S05-2 and S05-13 added and removed no "(as built)" test. QA's
  four name their observations: 25 and 26 in
  `map_feature_repository_test.dart`, and 27 in
  `placement_changes_qa_test.dart` and `placement_checks_qa_test.dart`.

**The "(as built)" tests that remain** (43 in 25 files): round 3's 39 and
QA's four above, each for the reason its observation gives.

### Defects (round 4)

None.

### Observations (round 4; not defects)

21. **"Maps that change: today's."** (S05-13, reading 2; for the analyst,
    Q206's table). A "No longer there" (or "No boundary from") dated
    after Jan 1 of this year keeps the feature on this year's map, marked
    "Removed", so only today's map changes. 6.11's six forms have none
    for that case. QA agrees with the developer's seventh form: it
    follows the ", and today's." pattern and is true. It reaches the
    screen through S05-5's "No longer there" box on today's map, the most
    common case. The analyst should add the row to "Texts and labels".
22. **"That is after the place from Mar 3, 2024, so the order of places
    changes."** (S05-13, reading 4; for the analyst). 6.11 gives only
    "before". QA agrees with the mirror image, and with naming the
    nearest place passed (the last one passed when moving later, the
    first when moving earlier; QA's test).
    - A passed "not there" row is also called "the place from Jun 2,
      2025" (pinned by QA's test, not as built). The analyst may prefer
      "the removal on Jun 2, 2025". It is trivial: S05-6 and S05-5 are
      where it shows.
23. **The singular advice** (S05-13, reading 5; for the analyst). "1
    entry after Jan 1, 2025 names Feeder 4. The entry keeps it." QA
    agrees: it matches the entry advice's "The entry keeps it." An entry
    on the "No longer there" date itself is counted as "after", since
    the feature is off the map that day. That is right, though the word
    reads "after" for the same day (trivial).
24. **No line when a place ends on Dec 31 before a move on Jan 1**
    (S05-13, reading 3; design gap, low; for the analyst and S05-10 and
    S05-14). On the 2023 map of a feeder that moved on Jan 1, 2024, the
    box offers only "Fix position" and says nothing about why "It moved
    later" and "No longer there" are missing. Each of 6.11's lines would
    be false there. A line such as "Feeder 4 moved on Jan 1, 2024, so
    2023 was its last year here." would explain it, with the closing
    line. The design's own check didn't generate this case.
25. **The derived copy keeps a replaced row's shape** (S05-2 AC1, as
    built; low; for S05-3 and S05-12). Suppose a feature's last row that
    counts is "not there", and a replaced row with a shape has the same
    date. `deriveGeometry` takes that replaced row's shape, the latest
    with one in SQL order. The last place that counts holds an earlier
    shape. Today's map agrees, since the feature isn't on it. But "where
    it last stood" (S05-12's link to a feature not there on the entry's
    date) should come from `PlaceHistory`, not `MapFeatureInfo.geometry`,
    or the two can disagree. Only two rows with one date make it (a
    merge, or S05-6's "Change date").
26. **Rows the app never writes can order differently in SQL and in
    Dart** (S05-2 AC1, as built; low; for the sync design pass).
    `livePlacementsOrder` compares `created_at` and the id as stored
    text (SQLite's BINARY, UTF-8 order). `comparePlacements` compares
    `created_at` as times and the id in UTF-16 order. They agree for
    everything the app writes: `stampTime` makes every stamp
    `…ss.mmmZ`, and ids are ASCII UUIDs. They disagree in two cases,
    and then today's place and the derived shape differ (QA's test):
    - a `created_at` stored without milliseconds (`…00Z` sorts after
      `…00.500Z` as text and before it as a time);
    - ids beyond ASCII (U+FF5E against U+1F600).
    If sync ever takes rows from another client, it should normalize
    stamps (and require UUID ids) on the way in, or the order should
    read the stored text.
27. **"It wasn't there yet" with two rows on one date** (S05-13 AC5, as
    built; medium; for the analyst before S05-9, S05-6 and S05-14).
    `applyAnswer` gives the place shown the new date, as 6.1's "What is
    stored" says. A row that place had replaced (same date, created
    earlier) then counts again. The feature stays on the year shown,
    and the rest of the box's dates, with the replaced row's shape. That
    contradicts the box's "It comes off the 2023 map and earlier ones"
    and D40 ("alters only the dates the user's answer and date say").
    - D40's check in S05-9 won't catch it: the stored dates of the place
      shown still match.
    - One phone can make the state. S05-6's "Change date" allows an
      equal date and only advises "One of the two will show as
      replaced."
    - `removePlacementProblem` counts a replaced row with a shape as
      "another place". Removing the last place that counts can then
      leave none (pinned too).
    - AC5 excludes these histories ("no two places with one date"), so
      S05-13 passes as written. "It moved later" is fine: its new row
      takes the date and is created last.
    - The analyst should decide in S05-9 what a write does with rows the
      place shown replaced: move them with it, refuse, or delete them.
      `PlaceHistory.replaced` gives them.
28. **"Any year" with the switch off isn't the default filter** (S05-2
    AC9; trivial; for S05-3). `MapFilter(onlyWithWork: false)` hides
    nothing more than `MapFilter.none()`, but `isDefault` is false.
    Nothing in `lib/` calls `isDefault` today. If S05-3 uses it for a
    "filters on" sign, the switch should count only with a year, or the
    sign shows for a switch that has no effect. 6.11 shows the switch
    disabled with "Any year", which suggests it shouldn't count.
29. **S05-14's fixed sentences can be false for some dates** (S05-13;
    low; for the analyst before S05-14). On a past year, "No longer
    there"'s line in 6.1 is fixed: "It comes off the 2023 map and every
    later one, today's included. Earlier maps keep it." That is true
    only for Jan 1 of the year. Any later date in the year keeps the
    feature on 2023 (design 6.1 says so). A place that began on Dec 31,
    2023 has Jan 1, 2024 as its first allowed day, and its default
    leaves 2023 untouched. S05-14 should build that line from
    `changedDates` (the maps line already does), or show it only when
    the date is Jan 1.
30. **The default for a feature with no rows** (S05-2; low; for S05-3
    and S05-7; round 3's observation 16, continued). `PlaceHistory(rows,
    whenEmpty:)` reads `[]` as the default given. The repositories hand
    out `[]` for a live feature that lost its rows and for every deleted
    feature, so `MapFeatureInfo.placements` gives `[]` too. No function
    in `lib/` builds the default from a `MapFeatureInfo` (one from the
    beginning, `firstPlacementId`, `geometry`). S05-3 and S05-7 must each
    build it, or an entry naming a deleted feature gets "Feeder 4 wasn't
    on the map on …" on every date (QA's test). A small helper beside
    `MapFeatureInfo` would keep the two callers alike.

### The owner's phone steps (round 4)

None. S05-2 and S05-13 are pure Dart with no screen. Their texts reach a
phone in S05-3 to S05-14.

### Review of the code against CLAUDE.md and the decisions (round 4)

| Rule | Finding |
| --- | --- |
| D2 | Every rule takes today, a date or a year; `calendarDate` reads a value's own fields. `MapOnDate` keeps the calendar date only. No clock in the five files (read, and AC10's and AC9's scans). |
| D6 | `onlyWithWork` is written after the four keys; their names, types and meaning are unchanged (v0.4.0's literals). |
| D7 | Nothing resolved is stored; the readers work from rows each time. |
| D16 | Unreadable dates and shapes are read, never rewritten, and never make a reader throw (QA's 300 odd histories). |
| D35 to D37 | One set of functions reads features and the boundary for today, a date and a year; `shownIn` names the view. |
| D38 | "Delete" has no dates and no function (reading 6). Placement dates are validations; entries against dates are advice. |
| D40 | `changedDates` names exactly the days and maps an answer changes, for histories with distinct dates (two independent checks). Rows with one date: observation 27. |
| NFR-15, O18 | Validations block with messages; advice is `Advice.note` and blocks nothing. |
| D10, `core/domain/` purity | The five files import only `core/domain/` files (`formatting.dart` for `formatDate`, as before). |
| O34 | New names, texts, comments and tests are in American English; the spelling guards pass. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package added. |
| Dead code | None found. `applyYearAdd`, `addedPlacements`, `offerPastYearAdd` and `yearAddDates` have no caller in `lib/` yet. They are for S05-8, S05-9 and S05-11 and are tested. |
| Obvious bugs | None found in what the criteria cover. Observations 25 to 27 are for rows with one date. |
| Performance | QA's 1.1 million day checks run in about 4 s; the independent change check in about 20 s; the developer's in about 8 s. |
| Skipped tests | The test host's 12 (11 need `TZ=America/Chicago`, one `SEED_MAP_BACKUP`); none hides a defect. |

### Sprint 5 (v0.5.0) status after round 4

- S05-18: **Done** (round 1).
- S05-19: **Done** (round 2).
- S05-22: **Done** (round 2), with observation 11's checks left to
  observe on GitHub.
- S05-23: **Done** (round 2).
- S05-24: **Done** (round 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2: **Done** (round 4).
- S05-13: **Done** (round 4).

**Open defects:** none.

## Round 5: S05-9

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 6ee1046`
("Merge S05-9 into sprint-05"). S05-9 is `9d21104`, built on `8273de7`.
The commit also holds the fix for round 4's observation 27. QA touched no
file under `app/lib/`. A developer was building S05-3 and S05-15 on this
machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-9 Changing a place: the writes | 6 | 5 | 1 | 0 | Failed QA (D05-3) |

Two minor defects:

- **D05-3 (S05-9 AC4).** `setDate` with no date on a "not there" row
  is written, though S05-13 AC6 says "No longer there" needs a date. The
  row then has no date and no shape, so it says nothing and is ignored.
  If that row had replaced rows with a shape on its date, they move with
  it and count again. That breaks observation 27's fix in this one
  corner. No screen sends it yet.
- **D05-2 (S05-13's `whenThereProblems`, found while reviewing the
  developer's reading 5).** The function reads "Taken down on" by its own
  fields but compares it with "since" as an instant. So in a time zone
  ahead of UTC, a local "since" lets "Taken down on" equal it. S05-9's
  `addPlaced` passes `calendarDate(since)` and is right. S05-11's form
  would hit it, and so would any phone east of UTC.

Observation 27 is **fixed** (retest below), except for D05-3's corner.
Observations 31 to 36 are for the analyst, the screen stories and the
sync design pass. None needs the owner.

### Results of analyze and test (round 5)

Run from `app/` after `git reset --hard 6ee1046`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's new `place_writes_qa_test.dart`, the changed `placement_checks_qa_test.dart`, and the two docs |
| `flutter analyze` | No issues found! Ran before QA's files and again with them |
| `dart format --output=none --set-exit-if-changed lib test` | 1,072 files, 0 changed |
| `flutter test` (UTC), the committed shards (T4), two at a time | All passed: **8,833 passed, 12 skipped, 0 failed** (687 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 229 files, 3,113 passed, 3 skipped, 02:35:32 to 02:52:19 (16:47). Shard 2: 229 files, 2,773 passed, 6 skipped, 02:35:32 to 02:51:10 (15:38, beside shard 1). Shard 3: 229 files, 2,947 passed, 3 skipped, 02:51:21 to 03:01:53 (10:32, beside the Central time run). 42:57 of shard time. QA's 18 tests are in shard 1 (`place_writes_qa_test.dart`, `placement_checks_qa_test.dart`). The developer's `place_writes_test.dart` is in shard 2. Without QA's tests, 8,815 passed, as the handoff says. The 12 skipped are the test host's: they need `TZ=America/Chicago` or `SEED_MAP_BACKUP` |
| `TZ=America/Chicago` | `place_writes_test.dart`, `place_writes_qa_test.dart`, `map_feature_repository_test.dart` and `test/core/domain/map/` together: **964 passed, none skipped, 0 failed**, 02:52:35 to 02:53:50. That includes observation 18's test of a local midnight today (9 am Central, 3 pm UTC) and a local "Taken down on" today |
| The developer's seeded tests with other seeds | Each was run in place, and `git checkout` restored the file after each run. S05-9 AC6 ran with features `seed: 1`, `2` and `3` (150 histories each) and the boundary with `101`, `102` and `103` (50 each). Every day-by-day, map and derived-column check passed for every seed. With seeds 1 and 3, the feature test then fails its count floor: "It wasn't there yet" was applied 48 times (floor 50) and "It's back" 18 times (floor 20). Those floors fit only seed `20261206`, and no property check failed. S05-13 AC5's two property tests passed with `seed: 101`/`1`, `102`/`2` and `103`/`3` |
| D05-2's test in three zones | `TZ=UTC` and `TZ=America/Chicago` pass. `TZ=Australia/Sydney` fails (offset 11:00): expected "Choose a date after the day it was put in", got null |

Logs are in the session's scratchpad:

- `qa-s05-round5-shard-1.log` to `-3.log`, and `-shard-k-files.txt` for
  each shard's file list;
- `qa-s05-round5-chicago.log`, `qa-s05-round5-analyze.log` (before QA's
  files) and `qa-s05-round5-analyze-qa.log` (with them);
- `qa-s05-round5-setup.log`;
- `qa-s05-round5-reseed-writes-1.log` to `-3.log` and
  `qa-s05-round5-reseed-changes-1.log` to `-3.log`, with their script
  `reseed.sh`;
- `qa-s05-round5-d05-2-zones.log`;
- `qa-s05-round5-qa-file-1.log` to `-3.log`, the runs of QA's file while
  it was being written.

QA added 18 tests, all run and none skipped. Both files are formatted
with `dart format`.

- `app/test/core/data/place_writes_qa_test.dart` (17 tests, new; the QA
  file of `place_writes.dart`, T1). It imports `test/support/`'s
  `placement_helpers.dart` and `write_refusal_matchers.dart`, plus
  `data_test_helpers.dart`, which is a helper, not a test file (T2).
  - **AC1, forced failures.** A `PlaceWrites` wrapper delegates to the
    real one and throws at one of two points. It runs ten calls on a
    feature whose middle place replaced two rows: `fix`; `moved`;
    `movedLater` with and without a view; `setDate` as "It wasn't there
    yet", as "Change date" with the two replaced rows, and on a replaced
    row; `notThereFrom`; `back`; and `remove`.
    - **After every write.** The derive runs, then the wrapper throws,
      so every row and the derived copy are already written.
    - **After the first row written.**
    - Each run throws, and the snapshot is unchanged. It covers both
      tables' rows with their stamps, `map_features`, each property's
      derived boundary and stamps, and `changes`.
    - Each call, run on its own and undone, does write, so each failure
      rolled back a real change.
    - For the boundary, the same with `fix`. `addToYear` is made to fail
      by a temporary SQLite trigger that aborts its insert.
  - **The refusal order.** Six functions are each called with dates that
    are stale and arguments that are invalid together. Each is refused
    as `changed`, and as `invalid` with the dates right. With the feature
    deleted, all six are refused as `gone`. A row that isn't live is
    `gone` before its stale dates are checked. Nothing is written in any
    case.
  - **A feature with no placement, refused as `changed`.** The row made
    first (`_holdStoredShape`) is rolled back, and a deleted raw feature
    is `gone` with nothing made.
  - **D40 with the rows changed underneath.** 300 seeded boxes (seed
    5091; 216 had a place in the view picked). Each picks a view, its
    place, an offered answer and a date. QA's test then records the days
    `changedDates` names, as the box shows them, and changes the stored
    rows in one of nine ways: the place's own date or another row's
    date; a row added after it, before it, or on its date (created later
    or earlier); another row deleted; the place's shape changed; or the
    place deleted. Each write was then called with the dates the box
    showed:
    - When `ShownDates.inHistory` of the stored rows differs from them,
      it was refused as `changed` (47 times). When the row is gone, it
      was refused as `gone` (26).
    - Otherwise it was written (121) or refused as `invalid` (22). Of
      those 22, 21 were where the place now counts as replaced, and 1
      where a new row meant the answer was no longer offered.
    - No refusal wrote anything.
    - **No successful write changed a day outside the ones the box
      named.** Each day from 2010 to today was compared with a reading
      of the stored rows that doesn't use `PlaceHistory`.
  - **AC5 and AC6, checked independently.** Over seeded histories
    (features: seeds 1, 2 and 3, 60 histories each; boundary: seed 4, 50
    histories), each offered answer on four views was run inside a
    transaction that was then undone. So were "Change date" and "Remove
    this change" on every row, including the replaced ones. Each was then
    checked against the rows as stored, without `changedDates` or
    `PlaceHistory`:
    - every day from 2010 to today against design 6.3's table, written
      out in the test. "Fix" changes the place's days. "It moved", "No
      longer there" and "It's back" change the days from their date on.
      "It moved later" changes the place's first day up to the day before
      its date. "It wasn't there yet" changes every day before its date.
      Remove changes only the removed place's own days, and a replaced
      row's removal changes no day. A removal is refused exactly when no
      row that counts would have a shape. "Change date" to a day between
      the neighbors moves the place's start, with its replaced rows.
      Moved on its own, a replaced row counts from its new date;
    - the derived column: the latest live shape, or the latest row for
      the boundary;
    - the stamps: new rows created at the stamp, changed or deleted rows
      updated at it, every other row unchanged;
    - `changes`: exactly one row per field changed, with the earlier and
      new values (M10), and none for an insert or a soft delete.
    - That is 2,718 changes for features and 785 for the boundary, all
      passing. Among them, 230 "Change date" calls and 230 removals of a
      replaced feature row, and 60 removals refused.
  - **AC5.** "Change date" to the same date and "Fix" with the same shape
    write nothing.
  - **D11.** `storeFromAnotherPhone` skips the validations (a 2027 date,
    a line on a point feature, the last shape removed), D40's check and
    the parent's deletion. It still stamps, keeps `changes` with the
    earlier values, soft-deletes the rows not given, and derives the
    copy.
  - **Observations as built**, each named in its test: 31 (two tests),
    32, 33 (two) and 34. **D05-3**: two tests.
- `app/test/core/domain/map/placement_checks_qa_test.dart` (1 test,
  added as `group('QA S05-13 (round 5): …')`). **D05-2**: a local
  "since" and "Taken down on" on the same day are refused, and the next
  day passes. It passes in UTC and in US Central time, and fails in
  Sydney until D05-2 is fixed.

### S05-9 Changing a place: the writes

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `place_writes_test.dart`'s AC1 group (8): each change on a feature, "Add an earlier place", the boundary's changes and `addToYear`, and one transaction with a sink that fails on the second write. QA's forced failures: ten calls (two points each), plus the boundary and `addToYear`; everything rolled back. Read: each public function is one `change()` call, which reads, refuses, works out the rows with S05-13's functions, writes the differences and derives the copy, all inside one `db.transaction`. The stamp and today are read before it, as `StampedRepository` requires. | PASS |
| 2 | `place_writes_test.dart`'s AC2 group (3): every function refused as `changed` after the rows changed; each of the two dates counts; the boundary and `addToYear`. QA's 300 boxes with the rows changed underneath in nine ways: refused as `changed` exactly when the stored dates differ, nothing written on any refusal, and no write changing a day the box didn't name. QA's order test: a call that is stale and invalid is `changed`. Observation 31: a row that flips between counting and replaced keeps its dates, so the check doesn't see it. | PASS |
| 3 | `place_writes_test.dart`'s AC3 group (3): a deleted feature, including a row another phone left under it; a row removed meanwhile or another feature's row; a deleted property; a boundary row removed meanwhile. QA's tests: gone before changed and invalid, and a deleted raw feature (nothing made). | PASS |
| 4 | `place_writes_test.dart`'s AC4 group (4: 20 refusals across the seven functions, each `invalid`, with `isWriteRefusal` and `refusalReason`; the plain case; a bow tie and a point for the boundary; a replaced row). QA's order test. **Fails for D05-3:** `setDate(…, null)` on a "not there" row skips S05-13 AC6's "No longer there needs a date" and is written. Observation 33 lists the answers the write accepts that no screen offers. | FAIL (D05-3) |
| 5 | `place_writes_test.dart`'s AC5 group (3): each change's derived column, stamps and `changes` rows; the boundary, null included; a feature with no rows. QA's check after each of 3,503 changes: derived column, stamps and one `changes` row per field with the earlier value. A change that changes nothing writes nothing. | PASS |
| 6 | `place_writes_test.dart`'s two seeded tests on stored rows (150 feature and 50 boundary histories). They pass with the developer's seeds, and every property check passes with three other seeds (only the count floors are tied to the seed). QA's independent check reads neither `changedDates` nor `PlaceHistory`. It compares every day from 2010 to today against design 6.3's table, over 3,503 changes, "Change date" and "Remove this change" among them. | PASS |

### Observation 27 (round 4): retest

**Fixed**, except D05-3's corner.

- **The rows a place replaced move with it.** `applyDate` gives the date
  to the place and to the rows it replaced, and they stay replaced. A
  replaced row moves alone.
  - "It wasn't there yet" uses it through `applyAnswer`.
  - Shown by the developer's examples and seeded tests (500 histories,
    half with shared dates).
  - Shown on stored rows by QA's check: 68 "It wasn't there yet" and 567
    "Change date" on a counted row, each with no day outside the
    expected ones, and 230 replaced rows moved alone, each counting from
    its new date.
  - "It moved later" was already right: its new row takes the date and
    is created last.
- **"It wasn't there yet" with rows on one date changes exactly the
  named dates.** Round 4's case is now the S05-13 test "… the replaced
  row takes the date with it, so the feature is off the year shown and
  the earlier years, as the box names" in `placement_changes_test.dart`.
  It asserts the opposite of QA's deleted "(as built)" test: off 2023
  and 2021, on at 2024, "older" still replaced.
- **`removePlacementProblem` counts only rows that count.** Round 4's
  case is now the S05-13 AC6 test "(QA observation 27, fixed in S05-9's
  batch)" in `placement_checks_test.dart`. It asserts the opposite of
  the deleted "(as built)" test: removing "a" is refused. It also adds
  the "not there" case. In QA's stored-row check, 60 removals were
  refused, each exactly when no row that counts would have a shape.
- **The two "(as built, observation 27)" tests** are deleted, as T3
  says. Each file's header records it with the date. The unused
  `placements.dart` import went with the second.
- **D05-3** is the one corner left. `setDate(null)` on a "not there" row
  that replaced rows with a shape makes those rows count again.

### The developer's readings and notes for later stories

1. **What to call (S05-4, S05-5, S05-6, S05-8, S05-10, S05-11, S05-14).**
   Agreed.
   - Build `ShownDates.of(place)` from the view each time a box opens.
     A `ShownDates` built from local `DateTime`s never equals the stored
     one, since `DateTime.==` compares `isUtc`, so screens must use
     `ShownDates.of`.
   - S05-10's answers map one to one onto the functions.
   - S05-4: `places.fix` and `places.moved` replace `setGeometry`. QA's
     test of a raw feature with no rows (the row made first, rolled back
     on a refusal) confirms the developer's.
2. **The plain case for the boundary (S05-8).** Observation 35.
3. **"Change date" and replaced rows (S05-6).** Agreed, and checked on
   stored rows by QA's test. "Remove this change" on the row that counts
   lets the row it replaced count again, as a merge reads it. S05-6's
   list must show that.
4. **`removePlacementProblem` is about places that count (S05-14).**
   Agreed, and checked independently.
5. **`whenThereProblems` and local dates (S05-11).** This is a defect in
   the domain function itself (D05-2), not only in its callers.
   - The function puts `takenDown` through `calendarDate`, but compares
     it with `since` as given.
   - Its doc doesn't ask callers for a calendar date. It treats its own
     two inputs differently, and `futureDateProblem(since)` in the same
     function reads `since` by its fields.
   - `addPlaced` is right because it passes `calendarDate(since)`.
   - The fix belongs in the function, so that every caller is right,
     S05-11's form included. A caller-side rule is easy to forget.
6. **A clock behind another phone's.** Agreed. It is in observation 34
   for the sync design pass.
7. **`storeFromAnotherPhone`.** Observation 34.
8. **No `changes` row for an insert or a soft delete.** Confirmed: QA's
   stored-row check expects none for either, over 3,503 changes.

### T1 to T3 for the new and changed test files

- **T1.**
  - The developer's new file is named for its unit:
    `place_writes_test.dart` (25 tests).
  - The `applyDate` example sits in `placement_changes_test.dart`, the
    unit that defines `applyDate`.
  - QA's file is `place_writes_qa_test.dart`. QA's D05-2 test is a
    round-5 group in `placement_checks_qa_test.dart`, the QA file of
    `whenThereProblems`'s unit.
  - No file is named for a round.
- **T2.**
  - Neither new file imports a test file. Both import
    `test/support/placement_helpers.dart` and
    `write_refusal_matchers.dart`, plus `data_test_helpers.dart` (a
    helper; the scan counts only `_test.dart` targets).
  - `test_imports_test.dart` passes in the full run.
- **Changed tests.**
  - `map_feature_repository_test.dart`'s S05-1 AC4 refusal test carries
    "Changed on 2026-12-06 by S05-9 (D45, S05-21)". Every case it had
    is still there. It adds a year before 0 for "since" and for
    "Taken down on", and year 10000.
  - `placement_changes_test.dart`'s helper class gained a `sameDates`
    option and one more assertion: no replaced row counts again. The
    first seeded test runs as before plus that check. The helper's doc
    names observation 27 but no date (trivial).
- **T3.**
  - The two "(as built, observation 27)" tests are deleted and replaced
    correctly (above).
  - QA added eight "(as built)" tests, each naming its observation or
    defect: 31 (two), 32, 33 (two), 34, and D05-3 (two).
  - **The "(as built)" tests that remain:** 49 in 24 files. Round 4's 43
    in 25 files, less the two for observation 27, which leaves
    `placement_changes_qa_test.dart` and `placement_checks_qa_test.dart`
    with none, plus QA's eight in one new file.
  - Each remains for the reason its observation or defect gives. D05-3's
    two go when it is fixed. 31 and 34 stay for the sync design pass, 32
    stays unless the order is changed, and 33 until the analyst decides.

### Defects (round 5)

**D05-3** (S05-9 AC4; minor). `PlaceWrites.setDate` writes a "not there"
row with no date.

- **Steps:** QA's two "(as built, D05-3)" tests in
  `place_writes_qa_test.dart`.
  1. A feature with "a" (from the beginning, a shape) and "down" ("not
     there" from 2020). Call `places.setDate(id,
     ShownDates.of(history.placeWithId('down')!), null)`.
  2. Rows "r0" (May 30, 2012, a shape, created first), "down" (May 30,
     2012, "not there", created later, so it counts) and "r1" (2016).
     Call the same on "down".
- **Expected:** refused as `WriteRefused(invalid)`, writing nothing.
  S05-13 AC6 says "No longer there" needs a date
  (`chooseTakenDownMessage`). A "not there" row that holds from the
  beginning says nothing (S05-2 AC6), so it is a removal in disguise,
  and S05-9 AC4 says each write runs S05-13's validations.
- **Actual:**
  1. The row is stored with no date and no shape, still live. It is
     ignored, so the feature is back on today's map.
  2. `applyDate` takes "r0" with "down" to "from the beginning". "down"
    then says nothing, so "r0" counts from the beginning. Every day up
    to 2016 changes from nothing to "r0"'s shape, and a replaced row
    counts again, which observation 27's fix is meant to prevent.
- **Reach:** no screen today. S05-6's "Change date" takes a day, and S05-5's
  "On the property since" (blank allowed) is asked of the first place,
  which has a shape. The write takes null for any row, so a screen bug
  would store a row that says nothing, with no refusal.
- **Fix:** refuse a null date for a row with no shape as `invalid`, in
  `setDate` or in a `placement_checks.dart` function. Then delete the
  two "(as built, D05-3)" tests and pin the refusal.

**D05-2** (S05-13 AC6, `whenThereProblems`; minor; found in S05-9's
review of reading 5). "Taken down on" is compared with "since" as an
instant.

- **Steps:** run QA's test "QA S05-13 AC6 (round 5, D05-2): local dates,
  as a form gives them …" in `placement_checks_qa_test.dart` with
  `TZ=Australia/Sydney`. It calls `whenThereProblems(since:
  DateTime(2024, 3, 1), stillThere: false, takenDown: DateTime(2024, 3,
  1), today: …)`.
- **Expected:** "Choose a date after the day it was put in", as in UTC
  and in US Central time. D2: a date is read by its own fields.
- **Actual:** null. `calendarDate(takenDown)` is Mar 1, 00:00 UTC, which
  is after the local "since" (Feb 29, 13:00 UTC). The test fails:
  `offset 11:00:00.000000`.
- **Reach:** nothing calls `whenThereProblems` with a local "since" today.
  `addPlaced` passes `calendarDate(since)`. S05-11's form will call it
  with the picker's values. In Texas (behind UTC) the comparison happens
  to be right. It is wrong on any phone east of UTC.
- **Fix:** compare with `calendarDate(since)` in the function. QA's test
  then passes in every zone, and `addPlaced`'s own `calendarDate` becomes
  redundant but harmless.
- **S05-13's status:** left at Done in the sprint file, since this
  round's verdict is S05-9's. The main session can send D05-2 with D05-3
  as one batch.

### Observations (round 5; not defects)

31. **D40's check compares dates, not whether the row counts** (S05-9
    AC2, as built; low; for the architect and the sync design pass).
    - `ShownDates.inHistory` gives a replaced row the dates of the row
      that replaces it. So a row that flips between counting and
      replaced keeps the same `ShownDates`, and the write goes ahead.
      QA's "(as built, observation 31)" tests show two cases:
      - A replaced row's box ("Replaced: another place has the same
        date.", where removing it changes no day). Underneath, the row
        that replaced it is removed, so it counts again with the same
        dates. "Remove this change" then removes a place: 2022 and 2023
        go from it to the place before.
      - A place's "Change date" box. Underneath, a later-created row on
        its date replaces it. "Change date" to 2023 then moves it alone,
        so 2023 becomes its own, where the user moved the place's start
        and expected 2022 to go to the place before.
    - The answers (`fix`, `moved` and so on) are safe: asked about a
      replaced row, they are refused as `invalid`. Only `setDate` and
      `remove`, which take a replaced row, can change days nobody was
      shown.
    - D40's mechanism is met: the stored dates match. Its rule ("alters
      only the dates the user's answer and date say") isn't, once rows
      can change under an open box. Per design 6.10 that can't happen on
      one phone before sync.
    - **Suggestion:** `ShownDates` also carries whether the row counted,
      and a change of that is refused as `changed`.
    - Also as built: "It's back" puts back the place's shape as stored,
      not as the box showed it, when only the shape changed underneath.
      D40 names dates only, and D41's "a write names only its own
      field" agrees.
32. **`addToYear` checks its shape and year before the dates shown**
    (S05-9 AC2 and AC4, as built; trivial). A stale "Add to the 2023
    map?" with a bow tie is refused as `invalid`, not `changed`. The
    library doc says gone, then changed, then invalid. Every other
    function follows that order, because `change()` checks the dates
    before `rowsAfter`. Each screen shows one message for any refusal,
    so nothing shows. Moving the `offerYearAdd` comparison first would
    make it uniform.
33. **The writes accept answers no screen offers** (S05-9 AC4, as built;
    low; for the analyst and S05-6).
    - "Fix position" on a "not there" row (S05-6 AC5: a "Removed" row has
      no "Fix position") turns it into a shape. `offerFix` is always
      offered, and the write doesn't check the place has a shape.
    - On today's map the write skips the check that the place is the one
      the view shows (`back` needs that, since its box is asked in any
      view). So "No longer there" and "It moved" can be asked about a
      "not there" last row. That writes a second "not there" row, or
      a new place from the date ("It's back" with a new shape).
    - "Change date" on a replaced row is written. The handoff cites S05-6
      AC6 for it, but S05-6 AC6 gives a replaced row "Remove this change"
      only.
    - None of these breaks a validation of 6.3. They are a caller's
      mistakes, which D45 would let surface. The analyst should say
      whether the writes refuse them as `invalid`, or S05-6 offers
      "Change date" on a replaced row after all.
34. **`storeFromAnotherPhone` is a first cut for the sync design pass**
    (S05-9, D11; the developer's readings 6 and 7).
    - It skips exactly what D11 and design 6.6 say: the validations,
      D40's check, and the parent's deletion. A row moved on another
      phone stays live under a deleted feature. It still writes through
      the write path, with this phone's stamp, `changes` and derive.
    - Not handled, as built:
      - A given row that is stored deleted (a restore by merge) fails on
        its id with a `SqliteException` (UNIQUE), and nothing is stored.
        QA's "(as built, observation 34)" test.
      - The other phone's stamps aren't kept.
      - A stored row that says nothing isn't among the live rows, so
        it's never soft-deleted.
    - **Reading 6, a clock behind.** "It moved later"'s new row is
      created at this phone's stamp. A row on the same date with a later
      `created_at` would still count over it, whether it came from
      another phone or from this one before its clock was set back. The
      change then doesn't show as its box said.
    - All of these are for the sync design pass. Nothing calls this
      function yet.
35. **The plain case for the boundary is the screen's only** (S05-9,
    reading 2; low; for the analyst before S05-8).
    - S05-13 gives the boundary no added date (`PlaceParent.addedOn` is
      null). So `boundaryPlaces.moved` ("The property changed") is
      written on the day the boundary was first drawn, as a new dated row
      beside the first row "from the beginning". S05-8 AC1 says that day
      is the plain case, a fix with no question.
    - For features the write refuses the plain case as `invalid`, so the
      two parents differ.
    - Either the boundary's `PlaceParent` gets the first row's local
      created date, so the write refuses as for features, or S05-8
      alone keeps the rule (then S05-8 needs a test that it never calls
      `moved` that day).
    - Related, as round 3's observation 15: a property whose `boundary`
      was written before its rows (raw SQL only) has no place to ask
      about, since the boundary has no `whenEmpty`. So `boundaryPlaces`
      can't change it, where a feature's writes first make the row.
36. **The developer's AC6 count floors fit one seed** (S05-9 AC6; trivial;
    for the developer when the file is next touched). With seeds 1 and
    3, `place_writes_test.dart`'s feature test fails its floors: 48
    "It wasn't there yet" against more than 50, and 18 "It's back"
    against more than 20. Every property check passed. Floors at about
    half the seeded counts, or more histories, would let a reseed run
    cleanly.

### The owner's phone steps (round 5)

None. S05-9 is `core/data/` only, with no screen.

### Review of the code against CLAUDE.md and the decisions (round 5)

| Rule | Finding |
| --- | --- |
| D2 | `checkedWorkDate` reads a date by its own fields, so a local midnight today is today: the developer's observation 18 test passes with `TZ=America/Chicago`. A time of day is refused. Years before 0 and after 9999 are refused as `invalid` (the pattern can't hold them). `PlaceParent.addedOn` is the feature's local created date. D05-2 is the one place a date is compared as an instant. |
| D5 | Every row write goes through `RowWriter` (insert, update of the changed fields only, soft delete) with one stamp per change; derives use `setDerived`. |
| D7, D36 | The copy is derived last in every change's transaction (QA's check after 3,503 changes). A deleted property's boundary copy is kept (round 3's observation 14 closed for these writes). |
| D11 | Validations run in every write before anything is written; `storeFromAnotherPhone` skips them, and D40's check, alone (observation 34). |
| D35, D38 | A move adds a row, a fix changes a row's shape, "No longer there" adds a "not there" row, "Remove this change" soft-deletes one row; a deleted feature's changes are refused (`gone`). |
| D40 | Checked by the developer and by QA's 300 boxes; no write changes a day outside the box's named days. Observation 31 for rows that flip between counting and replaced. |
| D45 | Every refusal is a `WriteRefused` with `gone`, `changed` or `invalid`; `ArgumentError` and `StateError` stay for a caller's mistake (`addPlaced`'s shape and field checks, review L2). The order holds except observation 32. |
| M10 | One `changes` row per field changed with the earlier value; none for an insert or a soft delete (reading 8). |
| D10, layers | `place_writes.dart` is in `core/data/` and imports `core/domain/` and drift only; the two domain files import only `core/domain/`. `layers_test.dart` passes. |
| O34 | New names, comments and tests are in American English; the spelling guards pass. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package added. |
| Dead code | `storeFromAnotherPhone` has no caller, by design (D11, sync). `converters.dart`'s import left `map_feature_repository.dart` with `_workDate`. None found otherwise. |
| Obvious bugs | D05-3. Observations 31 to 33 are inputs no screen sends today. |
| Skipped tests | The test host's 12 (`TZ=America/Chicago` and `SEED_MAP_BACKUP`). None hides a defect, and the Central time run of S05-9's files skips none |

### Sprint 5 (v0.5.0) status after round 5

- S05-18: **Done** (round 1).
- S05-19: **Done** (round 2).
- S05-22: **Done** (round 2), with observation 11's checks left to
  observe on GitHub.
- S05-23: **Done** (round 2).
- S05-24: **Done** (round 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2: **Done** (round 4).
- S05-13: **Done** (round 4), with D05-2 open against its
  `whenThereProblems`.
- S05-9: **Failed QA** (round 5), D05-3.

**Open defects:** D05-3 (S05-9, minor) and D05-2 (S05-13, minor).

## Round 6: S05-3, S05-15 and S05-12

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 31cab8d`
("Merge S05-12 into sprint-05"). S05-3 and S05-15 are `f4ced20` (merged
as `3ae5c55`), built on `8273de7`; S05-12 is `03c866a` (merged as
`31cab8d`), built on `3ae5c55`. QA touched no file under `app/lib/`. A
developer was fixing D05-2 and D05-3 on this machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-3 The year's map | 9 | 9 | 0 | 0 | Failed QA (D05-4 minor) |
| S05-15 The map's status cards show they scroll (optional) | 4 | 3 | 0 | 1 (AC4) | Done, AC4 a phone check |
| S05-12 The map on a date | 5 | 5 | 0 | 0 | Done |

One defect, D05-4 (minor), against S05-3's batch.

- With the current year chosen in "Filters" and a filter hiding
  something, the filter bar's "Clear" saves "Any year". That is a view
  change, so a running drawing ends with its points, or a changed shape
  ends with its changes, and nothing is asked.
- Before S05-3, "Clear" never ended a tool. S03-11 AC4 and AC5 ask
  "Discard this drawing?", and S04-33 AC3 asks "Discard changes to this
  shape?", before either is dropped by a tap.
- It is one tap on a card that stays while the tool runs. The
  developer's reading 3 says a view change can be reached only through
  "Filters".
- Every S05-3 criterion passes. The story fails on this regression,
  which its own change brought in.

Observations 37 to 40 are for the analyst and the architect. None needs
the owner.

S05-17 wasn't built. Its dated developer note (2026-12-06) is sound:

- D46 is accepted (O56), so L3 joins the story, which then means
  rewriting the camera seam and the overview's fit;
- nothing of it was started, and its status stays `Todo`;
- it moves to the next release with L3, as its notes allow.

### Results of analyze and test (round 6)

Run from `app/` after `git reset --hard 31cab8d`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's five changed test files and the two docs |
| `flutter analyze` | No issues found! Ran before QA's tests and again with them |
| `dart format --output=none --set-exit-if-changed lib test` | 1,080 files, 0 changed |
| `flutter test` (UTC), the committed shards (T4), at most two at a time | All passed: **8,977 passed, 12 skipped, 0 failed** (692 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 231 files, 3,026 passed, 7 skipped, 03:56:36 to 04:10:17 (13:41). Shard 2: 231 files, 2,847 passed, none skipped, 03:58:56 to 04:13:22 (14:26, beside shards 1 and 3). Shard 3: 230 files, 3,104 passed, 5 skipped, 04:10:33 to 04:21:23 (10:50). 38:57 of shard time. QA's 31 tests are in shard 1 (`map_links_test.dart`, `map_views_test.dart`) and shard 2 (`year_map_test.dart`, `map_on_date_test.dart`, `map_overlays_test.dart`). Without them, 8,946 passed: the S05-12 handoff's 8,928 (on `03c866a`, 691 files) plus round 5's 18 QA tests merged in `ead81dc` (`place_writes_qa_test.dart`, the 692nd file). The 12 skipped are the test host's: they need `TZ=America/Chicago` or `SEED_MAP_BACKUP` |

Logs are in the session's scratchpad:

- `qa-s05-round6-shard-1.log` to `-3.log`, with `-shard-k-files.txt`
  for each shard's file list and `.start` and `.end` for its times;
- `qa-s05-round6-analyze.log` (before QA's tests) and
  `qa-s05-round6-analyze-qa.log` (with them);
- `qa-s05-round6-setup.log`.

QA added 31 tests. All were run, none skipped, and all are formatted.
Each is a `group('QA …')` in its unit's test file (T1), with the round in
its name. No new file was added. The tests import only `lib/` and
`test/support/` (T2).

- `app/test/features/map/year_map_test.dart`, group `QA S05-3 (round 6)`
  (6):
  - a feature whose placement rows were deleted by raw SQL is drawn on
    2023, 2026 and today's map, with "Here in every year" on a year's
    map (observation 30);
  - the count matches what is drawn for every year with the switch on
    and off and an activity hidden (40 combinations);
  - the camera doesn't move as 2023, 2025, 2026 and "Any year" are
    chosen in turn;
  - what a view change loses with nothing asked: "Edit shape" with a
    moved vertex, "Move" before the point is let go, and the crosshair
    (reading 3);
  - the "(as built, D05-4)" test.
- `app/test/features/map/map_on_date_test.dart`, group `QA S05-12 (round
  6)` (6):
  - three visits in a row with no "Show today" between them, then the
    first one again, ended, and visited once more, each with its own
    features, points, card and sheet lines;
  - S05-18's token taken with `MapAsking.ask()`: stale once a visit
    begins, once another day replaces it, and once "Show today" ends
    it, and current again after;
  - "Filters" during a visit (reading 3);
  - Dec 31, 2023 against Jan 1, 2024 for the boundary;
  - case (c) with the current year saved;
  - the camera on the rows' place when the stored `geometry` disagrees
    (observation 25).
- `app/test/features/map/map_overlays_test.dart`, group `QA S05-15
  (round 6)` (10):
  - the 8 dp end exactly (0, 4 and 8 dp left: no chip; 8.5, 9 and 48
    dp: the chip);
  - the property map offline on the 2023 map at 320 x 568 and 360 x
    640 dp, at 1.0x, 1.3x and 2.0x (six tests). At the top, the middle
    and the end, the chip shows exactly while more than 8 dp is cut, on
    the column's bottom edge, at least 48 dp each way;
  - the app's light and dark themes (two tests): "More" on its pill
    above 4.5 to 1, the pill against a card and against the offline
    banner above 3 to 1, and the tap-target and contrast guidelines
    with the chip showing;
  - the "(as built, observation 37)" test.
- `app/test/core/domain/map/map_links_test.dart`, group `QA S05-12
  (round 6)` (6). `readMapLinkDate` with:
  - a local today at 23:59, Jan 1, and a leap day;
  - `9999-12-31`, `-001-01-01`, `+2023-02-03` and `0000-01-01`.

  `featureLinkOpens` with:
  - a feature taken down this year, with the current year or today's
    map saved, on the day it was taken down and the day before;
  - a move on Jan 1 with 2023 or 2024 saved;
  - a move inside the saved year (O49 question 3);
  - only "not there" rows (reading 8);
  - a last place this version can't read (D16).
- `app/test/core/domain/map/map_views_test.dart`, group `QA S05-3,
  S05-12 (round 6)` (3):
  - `isPastYear` and `toolsOnIn` on Jan 1 and Dec 31, and a local time
    late on Dec 31;
  - a feature with no row in five views, a date in 1990 included;
  - the place line on a date.

### S05-3 The year's map

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `year_map_test.dart` S05-3 AC1 (2): 2023, 2025 and 2024 draw each feeder where it last stood (Feeder 1 at its new place in 2024, moved in June), and leave out what wasn't there; "Any year" is today's map; 2026 adds Feeder 4, taken down this year. `map_views_test.dart` AC1 (unit). QA: a feature with no rows in every view (widget and unit). Read: `mapShownFeaturesProvider` is the one place that resolves (design 6.4). `buildMapScene`, `visibleFeatures`, `MapLegend.of` and `FeatureCounts.of` take the resolved features unchanged (D21) | PASS |
| 2 | `map_filters_test.dart` S05-3 AC2 (5): the helper, on by default, disabled with "Any year" showing and keeping its saved value, a tap on the disabled row saving nothing, a refused save (S04-34 AC6), and the guidelines. `map_filter_store_test.dart` S05-3 AC2 (3): saved with the filter, v0.4.0's text read as on, kept under "Any year". `year_map_test.dart` AC2: on hides, off shows every feature there that year. Read: `MapFilter.fromJson` reads `onlyWithWork` as `!= false` | PASS |
| 3 | `year_map_test.dart` AC3 (3): "Showing 1 of 3 features" in the year's card and the legend; a year that shows nothing starts where today's map would, with no "Put your property on the map" for a property with something in another year, and no camera move on a year change; the empty card on a year's map for a property with nothing. QA: the count against what is drawn (40 filters), and no camera move with features in both views | PASS |
| 4 | `year_map_test.dart` AC4 (2): 2023 draws the boundary before its change and 2024 today's (rows written directly); the boundary sheet on 2023 measures 2023's. `map_views_test.dart` AC4 (unit). QA: Dec 31 against Jan 1 on a visit | PASS |
| 5 | `year_map_test.dart` AC5 (5): one card, with the count and "Clear" folded in; "Show today" saves "Any year" and keeps the rest; a refused save says so and the map stays; no card for "Any year" or 2026; the card stays after a drawing ended by choosing 2023. Read: `_YearCard` and `_FilterBar` are exclusive in `statusCards`; the cards don't depend on a tool | PASS |
| 6 | `year_map_test.dart` AC6 (4): the line for every case on a year's map and "Here since …" on today's map, with none for one place and no date; the measurement from the view's shape; "Move" from the view's shape on 2026; neither tool starts after the view changed while the sheet was open. `map_views_test.dart` AC6 lines (unit) | PASS |
| 7 | `year_map_test.dart` AC7 (5): the sheet's "This map can't be changed yet." above the buttons, with "Move", "Edit shape" and "Delete" off and "Log work here" working; "Add" gone and a long-press opening nothing; the boundary sheet's line with its tools off and no "Use as total acres"; the tools on for 2026. Read: `_openAddSheet`, `_onLongPress`, `_openFeature` and the empty card's two buttons check `_toolsOff` or `changeable` | PASS |
| 8 | `year_map_test.dart` AC8 (3) for design 6.3's table: the switch off with the year kept; "Any year"; the last year it was there. `map_views_test.dart` AC8 row by row. The changed S04-31 and S04-38 tests (13 in five files) each carry a dated note. The two moved from adding under 2025 to 2026 still test what they did: the snack bar's "Show" with only a year set, and a refused "Show" that leaves the feeder hidden and the filter as stored | PASS |
| 9 | `year_map_test.dart` AC9: 2023's unreadable placement is listed and not drawn, and its sheet says "Shape can't be shown in this version" with no "Move". `map_views_test.dart` AC9 (unit) | PASS |

**D05-4** is outside the criteria (see "Defects").

### S05-15 The map's status cards show they scroll

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_overlays_test.dart` AC1 (5): the chip when cut, centered on the bottom edge, in `inverseSurface` and `onInverseSurface` in both themes, its target at least 48 dp each way; none when everything fits or at the end; with the center kept clear; the property map offline at 360 x 640 dp with the count and the crosshair. QA's tests: the 8 dp end exactly, the six phone sizes and text scales, and both app themes (above). Design 11's ratios hold in the app's themes | PASS |
| 2 | `map_overlays_test.dart` AC2 (4): a tap steps by the viewport less 48 dp, or to the end; dragging; one button read as "More messages", not "More"; the tap-target and contrast guidelines. QA ran the guidelines on the property map in both themes | PASS |
| 3 | `map_overlays_test.dart` AC3 (4): taps and order; the measured bottom edge; the overview offline at 2.0x shows the chip from `MapOverlays`; a scan that `_MoreChip(` is built only in `map_overlays.dart`. S04-46's and S04-50's tests pass unchanged in the shards. Observation 37: the chip sits over the cards, as design 11 places it, so it can lie over the middle of a "Clear" | PASS |
| 4 | Manual, on a phone at the largest text size, offline, on a past year | Needs device (steps below) |

### S05-12 The map on a date

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_links_test.dart` AC1 (4): the route carries `date=YYYY-MM-DD`; with none, the route as before; nine texts that aren't real dates; the future against today, and today at 23:00. `map_on_date_test.dart`: a future date, Feb 30 and "Feb 3" open as with no date. QA: a local today at 23:59, Jan 1, a leap day, and years out of range | PASS |
| 2 | `map_links_test.dart` AC2 (10) and `map_on_date_test.dart` AC2 (11): (a) to (d) with the June move, the 2023 filter's 2026 date, the boundary that day, S04-31's hidden line, case (c) as today and as a visit to the place's last day (Feb 29, 2024), and deleted or another property's features. Compared case by case with design 6.1's table and Q209's rule (design 13, finding 2): the comparison is with the saved view, and (c) goes to the latest place with a shape, in the saved view when it has that place, else on that place's last day (today for one that holds until today). QA: the current year saved, a move on Jan 1, a move inside the saved year, the day it was taken down, only "not there" rows, an unreadable last place, and the camera from the rows | PASS |
| 3 | `map_on_date_test.dart` AC3 (4): "Show today" ends the visit with nothing saved; "Show 2024" back to the saved year, which doesn't apply during the visit; the other filters apply, and the card counts what they hide with one button; "Show" shows the activity and keeps the year and switch. QA: "Filters" during a visit | PASS |
| 4 | `map_on_date_test.dart` AC4 (5): another property, the overview, a dated route ending the overview, an undated route ending the visit, a visit ending a drawing and "Move" with nothing saved. QA: visits one after another | PASS |
| 5 | `map_on_date_test.dart` AC5 (4): the sheet's line with "Move" and "Delete" off and "Log work here" and "Edit" on; "Edit shape" off; no "Add" and no long-press; the boundary sheet with that day's boundary and its tools off | PASS |

### The developers' readings

S05-3 (the handoff's numbering; the brief's "reading 2", "reading 3"
and "reading 4" are the handoff's 3, 2 and 1):

1. **The current year is a year's map.** Agreed. Its tools stay on, and
   its sheet's line follows the year's rules. QA's `toolsOnIn` checks on
   Jan 1 and Dec 31 pass.
2. **"Clear" on a past year's card keeps the year.** Agreed. The current
   year's filter bar still clears to `MapFilter.none()`, which is D05-4.
3. **A view change ends a running tool with no question.** Its reach is
   wider than the handoff says (D05-4). What is lost is observation 38.
4. **"Put your property on the map" by "nothing in any year" in every
   view.** Agreed. The old rule read only readable shapes, and so does
   the new one.
5. **`mapViewProvider`'s key.** Superseded by S05-12, which adds the
   visit to every resolving provider's key.
6. **The card stays while a tool runs.** Agreed. It holds by
   construction.
7. **"Edit" and photos stay on.** Agreed (AC7 doesn't list them).
8. **"Show" on a sheet opened from an entry.** Agreed until S05-7. Once
   links carry a date, see observation 40.
9. **The boundary on a past year.** Agreed. The boundary sheet reads
   `mapShownBoundaryProvider`.
10. **The switch's row.** Agreed. It passes the guidelines at the
    sheet's end.
11. **Observation 28** closes with no change. Nothing calls
    `MapFilter.isDefault`.

The handoff's "For S05-9 and the analyst" (`MapFilterStore.showFeature`)
is observation 39.

S05-12:

1. **The card is in `map_screen.dart`.** Agreed.
2. **The visit card counts with no "Clear".** Agreed. "Filters" stays
   reachable, and QA's test uses it.
3. **"Filters" during a visit.** Confirmed by QA's test. A year changes
   the button and keeps the visit, and the other filters apply at once.
4. **"Show" during a visit** keeps the year and the switch. Agreed.
5. **A route with no date opens the saved view and ends any visit.** The
   camera goes to the place from the rows, and QA's observation 25 test
   pins it. Observation 40 covers a feature that the saved view hasn't.
6. **A visit begun while a tool runs ends it.** It is reached only from
   another tab. Observation 38.
7. **Case (c) over the saved view.** Agreed, and pinned with the current
   year saved.
8. **A feature with no place with a shape.** Agreed, and pinned by QA's
   unit test.
9. **"Edit" and photos during a visit.** Agreed.
10. **S04-43.** Agreed. No dialog, sheet or screen is new, and the guard
    and the scan pass.

The notes from earlier rounds:

- **Observation 5** (a stale token while its tool goes on) is closed.
  `_viewChanged` and `_setVisit` end the tools, which resets
  `_savingShape` and the bars.
- **Observations 16 and 30** (a feature with no rows) are closed for the
  map. `defaultPlacementFor` and QA's tests cover it. S05-7 still has to
  handle an entry that names a deleted feature.
- **Observation 25** is closed for S05-12. `lastStood` reads the rows,
  as QA's test with a disagreeing `geometry` shows.
- **Observation 28** is closed with no change.

**The providers' keys (S05-12).** `MapShownKey` (`propertyId`, `visit`)
keys `mapShownInProvider`, `mapShownFeaturesProvider` and
`mapShownBoundaryProvider`. `MapViewKey` adds the visit. All are
`autoDispose` families.

- The screen reads with `_visit` and so do the sheets. The feature and
  boundary sheets are handed the visit as it was when they opened, and
  `_focusOnce` closes every sheet before it changes the visit.
- No view is cached across visits. QA's test goes A, B, A, ends the
  visit, then A again, and each shows its own features, points, card and
  lines.
- `shownView` is the visit, else the saved view, so S05-18's tokens go
  stale when a visit begins, changes or ends (QA's token test).

### T1 to T3 for the new and changed test files

- **T1.**
  - The developers' new files: `map_views_test.dart`,
    `map_links_test.dart`, `map_overlays_test.dart` (each for its
    unit), and `year_map_test.dart` and `map_on_date_test.dart` (the
    two views of `map_screen.dart`). Shared helpers are in
    `test/support/year_map_helpers.dart` and `feature_helpers.dart`.
  - QA's tests are `group('QA …')` blocks in those files. No file is
    named for a round.
- **T2.** No new or changed file imports a test file.
  `map_filters_test.dart` still imports `add_point_test.dart` and
  `feature_sheet_test.dart`, as before (on the allow-list).
  `test_imports_test.dart` passes in the shards.
- **Changed tests.** The 13 tests that S05-3 AC8 changed carry
  "S05-3 AC8 (2026-12-06)" notes. The two moved to 2026 say why.
  `map_filters_round13a_qa_test.dart`'s Q122 test reads its count from
  the year's card, with a dated note. The late-answer scan's one new
  exemption (`showHiddenFeature`) is dated and gives its reason.
- **T3.**
  - The three stories added or removed no "(as built)" test.
  - QA added two: "(as built, D05-4)" in `year_map_test.dart`, and
    "(as built, observation 37)" in `map_overlays_test.dart`.
  - That makes 51 in 26 files: round 5's 49 in 24, plus these two.
  - D05-4's test goes with its fix. Observation 37's stays until the
    architect decides.

### Defects (round 6)

**D05-4** (S05-3; minor; a regression of S03-11 AC4 and AC5's "Discard
this drawing?" and S04-33 AC3's "Discard changes to this shape?").
"Clear" on the current year's filter bar ends a running tool with
nothing asked.

- **Steps:** QA's test "QA S05-3 (round 6, as built, D05-4): …" in
  `year_map_test.dart`.
  1. Save `MapFilter(year: 2026, hiddenActivities: [census])` with a
     census route on the map, so the filter bar shows.
  2. Tap "Add", then "Line", and tap two points.
  3. Tap the bar's "Clear".
- **Expected:** the filters clear and the drawing goes on, as it does
  with "Any year" in the same test, and as it did in v0.4.0. A tap
  doesn't drop a drawing with points or a changed shape without "Discard
  this drawing?" or "Discard changes to this shape?".
- **Actual:**
  - "Clear" saves `MapFilter.none()`, so the view changes from 2026 to
    today's map.
  - `_viewChanged` ends the drawing with its two points and no question.
  - The same tap during "Edit shape" drops the moved vertices without
    "Discard changes to this shape?", since the guard is removed with
    the edit (QA's "Edit shape" test shows that through "Filters").
- **Reach:** any phone with the current year chosen in "Filters" (MAP-9's
  "this year" use) and a filter that hides something. The bar stays over
  the map while the tool runs, and "Clear" is one tap.
- **Fix:** the simplest fix makes "Clear" never change the view: on any
  year's map, the current year included, it keeps the year, as reading 2
  does on a past year. Another fix asks first when a view change would
  end a changed tool (the analyst's choice with D43 and S05-20;
  observation 38). Then delete the "(as built, D05-4)" test and pin the
  drawing going on.

### Observations (round 6; not defects)

37. **The "More" chip can lie over the middle of "Clear"** (S05-15 AC3,
    as built; low; for the architect and the analyst).
    - Design 11 puts the chip over the cards. So while more than 8 dp is
      cut, it covers the bottom 48 dp of the column's middle, whatever
      lies there.
    - QA measured the property map offline at 320 x 568 and 360 x 640
      dp, at 1.0x, 1.3x and 2.0x, on 2023's card and on today's filter
      bar. The chip covers the center of a whole "Clear" in two cases:
      - 320 x 568 at 1.3x, the 2023 card's "Clear" (28 to 141 dp wide,
        308 to 356 high; the chip 72 to 192 wide, 318 to 366 high);
      - 320 x 568 at 2.0x, today's filter bar offline (S03-13 AC2's
        size, but offline). "Clear" is 28 to 184.5 dp wide and 248 to
        296 high; the chip is 52.8 to 211.2 wide and 254 to 302 high.
    - A tap on that middle scrolls the cards instead. The scroll puts
      "Clear" near the top, where the next tap works (QA's "(as built,
      observation 37)" test). S03-13's own test (online, legend open)
      passes, because the 8 dp end keeps the chip off "Clear" there.
    - Nothing is lost, but the first tap on "Clear" doesn't clear.
    - **Suggestions:** pad the scroll view's end by the chip's 48 dp
      while it shows, so the last line can always be scrolled clear of
      it; or put the chip's target on the pill only (32 dp), with the
      48 dp target kept by the column's margin. Either keeps design 11's
      sign.
38. **What a view change loses** (S05-3 reading 3, S05-12 reading 6; for
    the analyst with D43 and S05-20).
    - **What ends, with no question and no message:**
      - a drawing with its points;
      - "Edit shape" with its moved vertices (the form guard is removed,
        so a later Home route doesn't ask either);
      - "Move" before the point is let go;
      - "Point at the center of the map".
    - Nothing is saved, and the stored shape and point stay as they
      were (QA's two tests).
    - **How it is reached:**
      - "Filters" and another year, or "Any year" from the current year,
        while a tool runs;
      - "Clear" on the current year's bar (D05-4);
      - a dated link opened from another tab while a tool runs on the
        Map tab (S05-12).
    - Once "Move" is let go, "Move Feeder 3 here?" covers "Filters", so
      the first way can't reach a let-go point.
    - With D05-4 fixed, the rest is a deliberate choice in "Filters" or
      a link from elsewhere. The analyst may want "Discard this
      drawing?" or "Discard changes to this shape?" first, as Cancel
      and a change of tool already ask. Alternatively, "Filters" could
      be off while a tool has changes.
39. **`MapFilterStore.showFeature` is stale** (S05-3, "For S05-9 and the
    analyst"; low; for the developer after D05-2 and D05-3).
    - Nothing in `lib/` calls it now: `showHiddenFeature` loads, applies
      `showingInView` (or `showingOnDate`) and saves.
    - It still applies S04-38's `MapFilter.showing`. So a caller would
      get "Any year" for a feature on the year's map with no work, where
      design 6.3's table now turns the switch off and keeps the year.
    - Three test files still pin that old rule through it:
      - `map_filter_store_test.dart` (S04-31 AC4);
      - `map_filter_store_show_year_test.dart` (S04-38 AC3);
      - `show_hidden_feature_round6_qa_test.dart` (one call).
    - It should be removed, with those tests moved to
      `showHiddenFeature`. Or it should take the plain values and apply
      `showingInView`.
    - `core/data/` was left alone this round because S05-9's fixes are
      in progress there.
40. **An undated link can open a sheet over a view without its feature**
    (S05-12 reading 5; low; for the analyst with S05-7).
    - With no date, or one that reads as none, the link opens the saved
      view. For a feature that view hasn't (taken down, or not there in
      the saved year), the camera goes to where it last stood, which
      the map doesn't draw. The sheet opens with no place line.
    - On today's map there is no "Show" either, since no filter hides
      it.
    - Design 6.1 says a sheet only ever opens over a view that has the
      feature. That holds for dated links.
    - Once S05-7 puts the date on every entry link, an undated route is
      reached only through a bad or future date. Opening it as case (c)
      (a visit to the place's last day, without the line) would keep the
      rule everywhere.

### The owner's phone steps (round 6)

S05-15 AC4 (the developer's steps, checked against the build):

1. Set Android's largest text size (Settings, Display, Font size, the
   largest step) and turn on airplane mode.
2. Open a property with features, tap "Filters", choose a past year (for
   example 2025) and close the sheet.
3. Check that one card reads "Showing the 2025 map" with "Show today",
   that the offline banner is under it, and that a "More" chip with a
   down arrow sits on the cards' bottom edge.
4. Tap "More" until it goes. Check that the end of the offline banner
   ("…Your map features and GPS still work.") is reached.
5. Drag the cards back up and check that the chip returns.
6. In the light and dark themes, check that the chip is readable against
   the card under it.
7. With TalkBack on, check that the chip reads "More messages".

S05-3 and S05-12 have no `[manual]` criteria. Entry links don't carry a
date until S05-7, so the map on a date has no phone path yet.

### Review of the code against CLAUDE.md and the decisions (round 6)

| Rule | Finding |
| --- | --- |
| D21, design 6.4 | One place resolves: `mapShownFeaturesProvider` and `mapShownBoundaryProvider`. The scene, the filter, the legend and the counts take resolved features and learn nothing about dates |
| D25, D28 | A visit ends in `didUpdateWidget` on another property, and with the state when the overview replaces it. A dated route ends the overview |
| D37, O49 (questions 3 and 4) | A year's map draws each feature where it last stood that year (`inYear`). The current year is today's map plus what was taken down this year, with its tools on |
| D44, S05-18 | `shownView` is the visit, else the saved view, so tokens go stale on every view change (QA's token test). The late-answer scan passes with one new, dated exemption |
| D46 | Not used yet: S05-17 moved to the next release with L3, and `_focusOnce` still moves through `_controller.move` |
| D2 | `readMapLinkDate` and `isPastYear` read dates by their fields. A local today late in the day reads as its own date |
| D16 | An unreadable place is listed and not drawn on every view. A link to one opens with no camera move |
| NFR-5, O34 | The chip and the switch row are 48 dp targets and pass both guidelines in both themes. New text and names are in American English, and the spelling tests pass |
| D10, layers | `map_links.dart` and `map_views.dart` are pure Dart in `core/domain/`. `layers_test.dart` passes |
| S04-43, S05-21, S05-23, format | S04-43's guard and scan, the refusal scan, the import scan and the format test pass in the shards. No surface is new |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | `MapFilterStore.showFeature` (observation 39). No other dead code found |
| Obvious bugs | D05-4 |
| Skipped tests | The test host's 12 (`TZ=America/Chicago` and `SEED_MAP_BACKUP`), as in round 5. None hides a defect |

### Sprint 5 (v0.5.0) status after round 6

- S05-18: **Done** (round 1).
- S05-19: **Done** (round 2).
- S05-22: **Done** (round 2), with observation 11's checks left to
  observe on GitHub.
- S05-23: **Done** (round 2).
- S05-24: **Done** (round 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2: **Done** (round 4).
- S05-13: **Done** (round 4), with D05-2 open against its
  `whenThereProblems`.
- S05-9: **Failed QA** (round 5), D05-3.
- S05-3: **Failed QA** (round 6), D05-4.
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-17: **Todo**, moved to the next release with L3 (its note).

**Open defects:** D05-2 (S05-13, minor), D05-3 (S05-9, minor) and D05-4
(S05-3, minor).

## Round 7: S05-9 retest and S05-7

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 5087479`
("Merge S05-7 into sprint-05"). The retest is `6de6ee4` (D05-2, D05-3,
observations 33 and 36; merged as `21831e3`), built on `ead81dc`. S05-7
is `12fe599` (merged as `5087479`), built on `4db0049`. QA touched no
file under `app/lib/`. A developer was building S05-4, S05-16 and
D05-4's fix on this machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-9 Changing a place: the writes | 6 | 6 | 0 | 0 | Done |
| S05-7 Entries and photos use the place on their date | 6 | 6 | 0 | 0 | Done |

- **D05-3 is fixed** (S05-9 AC4 now passes). **D05-2 is fixed** (S05-13's
  `whenThereProblems`). Observation 33's refused answer and observation
  36's floors hold.
- **S05-7** passes all six criteria. No defect was found, so D05-5 is
  unused.
- **Observations 41 and 42** are new, for the analyst and the architect.
  **Observation 40** (round 6) is confirmed as the developer describes
  it. None needs the owner.

### Results of analyze and test (round 7)

Run from `app/` after `git reset --hard 5087479`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's four changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,080 files, 0 changed |
| Other time zones (targeted runs) | D05-2's test passes in `TZ=Australia/Sydney`, `TZ=America/Chicago` and UTC. S05-7's seven test files (`map_location_test.dart`, `entry_photos_test.dart`, `feature_photos_test.dart`, `entry_service_test.dart`, `feature_details_test.dart`, `photo_location_test.dart`, `photo_item_test.dart`) pass in Chicago (149). In Sydney, three fail, each a fixture that assumes CI's zones (observation 41). QA's 13 tests pass in Sydney and Chicago, and the observation 40 test also in UTC, `Pacific/Kiritimati` (UTC+14) and `Pacific/Pago_Pago` (UTC−11) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time | All passed: **9,029 passed, 12 skipped, 0 failed** (692 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 231 files, 3,041 passed, 7 skipped, 05:39:50 to 05:59:39 (19:49). Shard 2: 231 files, 2,862 passed, none skipped, 05:39:50 to 06:01:07 (21:17, beside shard 1). Shard 3: 230 files, 3,126 passed, 5 skipped, 05:59:49 to 06:14:20 (14:31, beside shard 2). 55:37 of shard time. QA's 13 tests are in shard 1 (`place_writes_qa_test.dart`, `feature_details_test.dart`), shard 2 (`photo_location_test.dart`) and shard 3 (`map_location_test.dart`). Without them, 9,016 passed, as in S05-7's handoff (3,033, 2,860 and 3,123). The 12 skipped are the test host's: they need `TZ=America/Chicago` or `SEED_MAP_BACKUP` |

Logs are in the session's scratchpad:

- `qa-s05-round7-shard-1.log` to `-3.log`, with `-shard-k-files.txt` for
  each shard's file list and `.start` and `.end` for its times;
- `qa-s05-round7-analyze.log` and `qa-s05-round7-setup.log`;
- `qa-s05-round7-d05-2-<zone>.log` (D05-2 in three zones),
  `qa-s05-round7-sydney-writes-new.log` and `-old.log` (the four tests
  fixed at Dec 5, 15:00 UTC, on this code and on `ead81dc`),
  `qa-s05-round7-seeds.log` (observation 36),
  `qa-s05-round7-s05-7-<zone>.log` (S05-7's files in Sydney and Chicago)
  `qa-s05-round7-qa-<zone>.log` (QA's four files in Sydney and
  Chicago) and `qa-s05-round7-maploc-<zone>.log` (QA's widget tests in
  five zones).

QA added 13 tests and renamed one. All were run, none skipped, and all
are formatted. Each is in a `group('QA … (round 7)')` in its unit's test
file (T1), with the round in its name. No file was added. The tests
import only `lib/` and `test/support/`, plus the files' existing imports
(T2).

- `app/test/core/data/place_writes_qa_test.dart`, group `QA S05-9 (round
  7): D05-3 and observation 33, retest` (4):
  - the boundary's "No boundary from" row with no date: refused as
    `invalid`, nothing written; a date is taken; a row with an outline
    takes none;
  - the order with D05-3's check: stale dates are `changed`, then no date
    is `invalid`, and a deleted feature is `gone`; with a past year's view
    ("It wasn't there yet") no date is refused too;
  - on today's map, "It moved" and "No longer there" about an earlier
    place with a shape are refused as `invalid`, and "It's back" about the
    place on today's map is refused by its own offer; the place shown
    still takes "No longer there", then "It's back";
  - on a date, "No longer there" about a place the visit doesn't show is
    refused.
- `app/test/core/domain/map/feature_details_test.dart`, group `QA S05-7
  (round 7): the groups and the advice at the edges` (4): the year's ends
  (a put-in and a removal on Jan 1); a local date at midnight and 23:59;
  a move on Mar 1, 2024, never "not there", the leap day included; one
  order by name ignoring case for the group and the advice, a 190-character
  name kept whole, and every advice a note.
- `app/test/core/domain/photos/photo_location_test.dart`, group `QA S05-7
  AC4 (round 7): the photo's own date first` (2): a photo taken on a day
  its feature wasn't there, though the entry's date had it, falls back to
  "logged on site", else "No location" (logged outside the boundary), and
  the day added doesn't stand in for the date taken; with two features
  named, none on any date (O9).
- `app/test/features/log/map_location_test.dart`, group `QA S05-7 (round
  7)` (3, widget):
  - the picker's four groups top to bottom, with a named feature not there
    that day listed and checked, still listed when unchecked, and nothing
    written before Save;
  - the day before a move opens a visit at the old place, and the day of
    the move opens as today at the new place;
  - "(as built, observation 40)": an entry dated after this phone's today
    opens as an undated route (below), and the same entry dated Nov 28
    opens case (c). Its first draft dated the entry Nov 29 and failed in
    Sydney, where the test clock (Nov 28, 15:00 UTC) is already Nov 29.
    It now uses Nov 30, which is after today in every zone (observation
    41). It was edited at 06:02 UTC, before shard 3 reached the file
    (06:05), and passes in the five zones above.
- Renamed (T3, the analyst's triage): `place_writes_qa_test.dart`'s
  "QA S05-9 AC2 (as built, observation 31): "It's back" puts back the
  shape as stored …" is now "QA S05-9 AC2 (observation 31, no change by
  D41): …", with a dated comment. Its body is unchanged.

### S05-9 Changing a place: the writes (retest)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unchanged since round 5 (PASS). `place_writes_test.dart`'s AC1 group and QA's forced failures pass in the shards | PASS |
| 2 | Unchanged since round 5 (PASS). QA's 300 boxes with the rows changed underneath pass. QA's new order test: stale dates with no date on a "not there" row are `changed` before `invalid` | PASS |
| 3 | Unchanged since round 5 (PASS). QA's new order test: a deleted feature asked for no date is `gone` | PASS |
| 4 | **D05-3 retest: fixed.** `place_writes_test.dart` "S05-9 AC4 (D05-3): …" (round 5's two cases and a replaced "not there" row; nothing written; a date taken; a shaped place takes none) and `placement_checks_test.dart` "S05-13 AC6 (D05-3): …" pass. QA's two new D05-3 tests (the boundary's row, and the order) pass, and both fail on `ead81dc` (the code before the fix). Read: `placementDateProblem` (`placement_checks.dart`) returns `chooseTakenDownMessage` for no date on a row with no shape (`isNotThere` is `!hasShape`, so a row with an unreadable shape still takes none), and `setDate` without a view calls it through `refuseIfInvalid` before `checkedWorkDate`, inside `change()`, so after the gone and changed checks. With a view, "It wasn't there yet" needs a date by `checkAnswer`. The boundary shares the class. QA's two "(as built, D05-3)" tests are gone, and the file's header says why. **Observation 33's refused answer:** `checkAnswer` now checks the place against `history.shownIn(view)` on every view but for `PlaceAnswer.back`; `offerBack` checks "It's back"'s place. The developer's "S05-9 AC4 (QA observation 33): …" passes and fails on `ead81dc`. QA's new tests (an earlier place on today's map, a later place on a date) pass. They also pass on `ead81dc`, where `offerFor` already refused those, so the fix's own case is the "not there" last row. The other two answers of observation 33 are S05-25's (`Todo`), and QA's two "(as built, observation 33)" tests stay until it lands | PASS |
| 5 | Unchanged since round 5 (PASS). QA's check of 3,503 changes passes | PASS |
| 6 | **Observation 36: the floors hold.** The developer's two seeded tests and S05-13's two seeded tests were run from temporary copies with five other seeds each: 13, 77, 2025, 31,337 and 987,654 (the boundary and same-date tests with seed + 1). All 20 runs passed, and the copies were then deleted. QA's independent check passes | PASS |

**D05-2 retest: fixed.** `whenThereProblems` compares
`calendarDate(takenDown)` with `calendarDate(since)`. QA's round 5 test
"QA S05-13 AC6 (round 5, D05-2): …" passes in `TZ=Australia/Sydney`,
`TZ=America/Chicago` and UTC. On `ead81dc` it fails in Sydney
(`offset 11:00:00.000000`), as in round 5. `addPlaced`'s own
`calendarDate(since)` is now redundant, which does no harm.

**The four tests that fail in Sydney.** Confirmed, and they fail the same
way on the old code. With `TZ=Australia/Sydney`, these fail on
`5087479` and on `ead81dc`:

- `map_feature_repository_test.dart`: "S05-1 AC4, S05-9 AC4: a date after
  today, a date with a time of day, …";
- `place_writes_test.dart`: "S05-9 AC4: each change refuses what S05-13
  refuses …" ("moved: in the future");
- `place_writes_test.dart`: both AC6 seeded tests ("Choose a date from Jan
  1, 2025 to Jan 1, 2026").

Their clock is fixed at Dec 5, 2026, 15:00 UTC, which is Dec 6, 02:00 in
Sydney. The repository's today is that phone's local date, Dec 6, so the
test's "future" day isn't in the future and its limits are a day off.
The app is right, and the fixtures assume CI's two zones (observation
41). QA's `place_writes_qa_test.dart` uses the same clock and passes in
Sydney.

### S05-7 Entries and photos use the place on their date

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_location_test.dart` "S05-7 AC1" (4): before the move, a visit to Jul 1, 2023 at the old place with its sheet; after the move, as today; with 2023 saved, a feature the 2023 map hasn't opens a visit, not the 2023 map; "Places on the map" opens the one chosen on the entry's date. QA: the day before a move and the day of the move. Read: `lib/` has exactly two calls to `AppRoutes.mapFeature`, both in `entry_screen.dart` (`_openOnMap` and `_showPlaces`), both with `on: date`, and `_LocationOnMap` gets `entry.startDate`. `AppRoutes.mapFeature` writes it with `workDateText`, by its fields. What opens is S05-12's `featureLinkOpens`, unchanged | PASS |
| 2 | `feature_details_test.dart` "S05-7 AC2" (2 unit): groups, and regrouping on the day of a move, a removal and a put-in. `map_location_test.dart` "S05-7 AC2" (2 widget): there first, "Not there on that date" after "Other features", still choosable, regrouped by a new date with the chosen feature kept and checked; no group when all are there. QA: the four groups top to bottom with a deleted one last, a named feature listed when unchecked; the year's ends, local dates and a leap-day move (unit). Read: `pickerGroups` puts every live feature in exactly one of `under`, `other` and `notThere`, and the named deleted ones in `deleted`; the picker gets `_start` each time it opens | PASS |
| 3 | `feature_details_test.dart` "S05-7 AC3" (1 unit), `map_location_test.dart` "S05-7 AC3" (5 widget): the Entry screen's advice and its link with "It wasn't on the map on Jul 1, 2023." (as today, and as a visit to Feb 29, 2024); one line per feature not there, by name; the form's advice under the field, following the date, and Save with the feature; editing keeps the link. QA: one line per feature (one or several), by name ignoring case, a very long name whole, and every line `AdviceKind.note`. Read: both screens build the advice with `entryFeaturesAdvice` (S05-13's `entryNotThereAdvice`) and show it with `AdviceView`, outside the field's tap target; nothing on the Save path reads it (O18, NFR-15) | PASS |
| 4 | `photo_location_test.dart` "S05-7 AC4" (7 unit), `entry_photos_test.dart` "S05-7 AC4" (6 widget), `feature_photos_test.dart` "S05-7 AC4" (1 widget): taken, else the entry's start date, else the day added; in the entry's viewer, the form's viewer as its date changes, and a feature's viewer. QA: a photo taken on a day its feature wasn't there, while the entry's date had it, and two features named. Read: `photoDate` takes `takenOn ?? entryDate ?? addedOn` and reads it by its fields; the viewer passes `takenAt` and `addedAt` as local times. `PhotoItem.addedAt` is new and `photoItemOf` fills it from `created_at` (`photo_repository.dart`, outside the story's file list but needed, and read-only). It isn't stored or written anywhere. Reading 3 (no place from a feature that wasn't there; logged on site, else "No location") is what `photoLocation` does with a null shape, and QA agrees with it | PASS |
| 5 | `entry_service_test.dart` "S05-7 AC5" (4 unit): `entry_features`' columns; the same link row whether the feature was there or not; an entry's date moved across a move and a removal leaves its link rows equal; reading the groups, the advice, the photo fallback and `featureLinkOpens` leaves every row of every table as it was. Read: no new write in the diff; the providers only read (D7, D18) | PASS |
| 6 | `feature_details_test.dart` "S05-7 AC6" (4 unit), `map_location_test.dart` "S05-7 AC6" (2 widget), `entry_photos_test.dart` AC6 (2 widget). Read: `linkedFeatureHistory` returns `PlaceHistory(const [], whenEmpty: defaultPlacementFor(feature))` for a deleted feature, whatever rows it has, and `featureHistory` for a live one (which reads no rows as the default). The picker, the advice and the photo fallback all go through it | PASS |

**Readings 1 to 9 (S05-7's handoff).**

1. **The picker's order.** Agreed. QA's widget test pins the four groups.
2. **"A feature the entry already names always shows".** Agreed. It is
   pinned when checked and when unchecked.
3. **A photo whose feature wasn't there.** Agreed. It is AC4 read
   literally, and the Entry screen shows the advice.
4. **A photo with no date at all.** Agreed. No screen reaches it.
5. **A feature with nothing stored.** Agreed. It is unit-tested.
6. **The advice is a note.** Agreed. It is pinned in the unit test.
7. **Observation 40.** Confirmed (below).
8. **"Entry updated" not found in one test.** Not a criterion, so not
   investigated. The saved row is checked.
9. **S05-3 AC8's rows 5 and 6.** Observation 42.

### The two changed S05-3 tests (`year_map_test.dart`, "Show" rows 5 and 6)

The tests are "S05-3 AC8: a feature not there that year and on today's
map: "Show" sets "Any year"" and "… nor on today's map: "Show" sets the
last year it was there".

- **Do they still test S05-3 AC8?** Yes. AC8 asks that "Show" on the
  sheet's line follows design 6.3's table. The arrangement (the saved
  year, the feature not on it) and every assertion are unchanged. Only
  the way to the sheet changed: from the entry's link, which is now
  dated, to `goTo(AppRoutes.mapFeature(…))` with no date. Each has a
  dated note. `map_views_test.dart`'s AC8 row-by-row unit tests are
  unchanged.
- **Is the path legitimate?** As a harness, yes. As a screen path, only
  in the cases observation 40 lists.
  - Design 6.1 says a sheet only ever opens over a view that has its
    feature.
  - Design 6.3 says rows 5 and 6 are reached only from a past year's
    "Add" (S05-11, not built).
  - So in the app today, the only ways to rows 5 and 6 are observation
    40's: a future-dated entry and a hand-made route. QA's test shows
    the first opens the same way.
  - If the analyst closes observation 40 by opening an undated route as
    case (c), these two tests lose their path. They would then move to
    S05-11's "Add", as the developer's reading 9 says (observation 42).

### Observation 40 (round 6): confirmed

Both paths the developer names exist:

- **An entry dated after this phone's today.** `readMapLinkDate` returns
  null for a date after `calendarDate(today)`, and `_focusOnce` then
  opens the saved view. QA's test "QA S05-7 AC1 (round 7, as built,
  observation 40): …":
  - an entry naming Feeder 2 (taken down in 2024), dated Nov 30, 2026,
    on a phone whose today is Nov 28 (Nov 29 at UTC+9 and east of it);
  - its link opens Feeder 2's sheet over today's map, which doesn't draw
    Feeder 2: no visit card, no "It wasn't on the map" line, no "Show";
  - the same entry dated Nov 28 opens case (c), a visit to Feb 29, 2024
    with the line.

  The app's own forms refuse a future date, so such an entry comes from
  a restore or a sync from a phone ahead in time zone, or from this
  phone's clock moving back.
- **A hand-made route** (`/map?propertyId=…&featureId=…` with no date, or
  with a bad date). `year_map_test.dart`'s two S05-3 AC8 tests use it.
  Every `AppRoutes.mapFeature` call in `lib/` now passes a date, so the
  app makes no undated route itself.

For the analyst, with round 6's proposal: open an undated or dropped date
as case (c) without the line, or accept these two paths as they are.
QA's "(as built, observation 40)" test goes or loses "(as built)" with
that decision (T3).

### T1 to T3 for the new and changed test files

- **T1.**
  - S05-7's tests are each in their unit's file: `feature_details_test.dart`,
    `photo_location_test.dart`, `entry_service_test.dart`,
    `map_location_test.dart`, `entry_photos_test.dart`,
    `feature_photos_test.dart`.
  - The changed tests are `photo_item_test.dart`,
    `map_icons_screen_test.dart` and `year_map_test.dart`.
  - QA's tests are `group('QA …')` blocks in those units' files. No file
    is named for a round.
  - The D05-2 and D05-3 batch added no file.
- **T2.**
  - No new or changed file imports a test file. `map_location_test.dart`
    newly imports `test/support/year_map_helpers.dart`.
  - `place_writes_test.dart` and `place_writes_qa_test.dart` import
    `data_test_helpers.dart`, a non-test helper in `test/core/data/`, as
    before (`test_imports_test.dart` passes).
- **T3.**
  - The two "(as built, D05-3)" tests are deleted by the fixing batch, as
    T3 asks, and the header says so.
  - Observation 33's first "(as built)" test kept only its "Fix position"
    part. Its "It moved" and "No longer there" parts are now refused and
    pinned by the developer's test.
  - Observation 31's "It's back" test lost "(as built)" (closed "No
    change" in the triage).
  - QA added one: "(as built, observation 40)".
  - That makes 49 "(as built)" tests in 27 files: round 6's 51, less
    D05-3's two and observation 31's "It's back", plus observation 40's.
  - The triage's other renames (observation 1's four in
    `late_answer_scan_qa_test.dart`, 4's two in `form_session_qa_test.dart`
    and 25's one in `map_feature_repository_test.dart`) wait for a round
    that touches those files. This round didn't.
  - **Those that remain, and why:**
    - observations 14, 15, 26, 31 ("Remove this change" half) and 34:
      the sync design pass;
    - 32 and 33's two: S05-25 (`Todo`);
    - D05-4's: its fix is in progress;
    - 37's: the architect;
    - 40's: the analyst;
    - 1's, 4's and 25's: closed "No change", and they lose "(as built)"
      when their files are next touched;
    - the rest are from v0.4.0 rounds, as listed in round 6.

### Defects (round 7)

None. D05-5 is not used.

### Observations (round 7; not defects)

41. **Tests that assume CI's two time zones** (low; for the architect and
    the analyst).
    - With `TZ=Australia/Sydney`, these fail. The app is right in each:
      - the four tests in `place_writes_test.dart` and
        `map_feature_repository_test.dart` whose clock is Dec 5, 15:00
        UTC (Dec 6 in Sydney). They also fail on `ead81dc`;
      - S05-7's own "S05-7 AC4: when it was taken, else the day it was
        added" (`feature_photos_test.dart`). A photo taken Dec 31, 2025,
        18:00 UTC is taken Jan 1 in Sydney, after the move;
      - S05-7's "S05-7 AC3: the entry form shows the advice under
        'Location on map' …" (`map_location_test.dart`). A new entry's
        date there is Sydney's today, Nov 29, not Nov 28;
      - S03-16's "S03-16 AC14: each thumbnail's semantics label"
        (`entry_photos_test.dart`).
    - Every S05-7 file passes in `TZ=America/Chicago`, and QA's four
      changed files pass in Sydney and Chicago.
    - CI runs UTC and US Central, which covers Texas. But a zone east of
      UTC is what showed D05-2, and nothing runs one.
    - **Should they be zone-proof?** QA thinks new date tests should be,
      at low cost: derive a fixture's today from its clock
      (`calendarDate(now.toLocal())`), or use a clock time that is the
      same date in every zone. Existing ones can follow when their
      files are touched (T1's merge on touch). A third CI zone would
      catch more, but it would add a shard run's time.
42. **S05-3 AC8's rows 5 and 6 have no screen path of their own until
    S05-11** (low; for the analyst, with observation 40).
    - Their two widget tests now reach the sheet by an undated route,
      which design 6.1 says opens no sheet over a view without its
      feature.
    - If observation 40 is closed by opening such routes as case (c),
      the tests must move to S05-11's past-year "Add", or to a seam
      that opens the sheet over the saved year. S05-11's criteria could
      say so.

### The owner's phone steps (round 7)

S05-9 and S05-7 have no `[manual]` criteria. For the release (the
developer's step): move a feeder, or set "On the property since", then
open an older entry naming it and tap "Location on map". The map should
show the feeder where it stood on the entry's date, with "Showing the map
on …".

### Review of the code against CLAUDE.md and the decisions (round 7)

| Rule | Finding |
| --- | --- |
| D7, D18 | Links aren't rewritten and nothing resolved is stored. S05-7's diff adds no write; `addedAt` is read from `created_at` |
| D19, D37, design 6.3 and 6.4 | An entry's place uses its start date. The picker, the advice and the photo fallback each say for when, and one function (`linkedFeatureHistory`) reads a linked feature |
| D2 | `onDate`, `photoDate`, `workDateText` and `whenThereProblems` read dates by their fields. QA's local-date tests pass in Sydney and Chicago |
| O18, NFR-15 | The advice is `Advice.note`, outside the field's tap target and off the Save path. The entry saves (developer's tests) |
| D11, D40, D45 | The writes' refusal order (gone, changed, invalid) holds with D05-3's check. The view check covers every view but "It's back" |
| D10, layers | `feature_details.dart` and `photo_location.dart` stay pure Dart in `core/domain/`; `photo_providers.dart` imports only `linkedFeatureHistory`. `layers_test.dart` passes |
| S04-43, S05-18, S05-21, S05-23, format | The guard and scan, the late-answer scan, the refusal scan, the import scan and the format test pass in the shards. No surface is new |
| O34 | New text and names are in American English, and the spelling tests pass |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | None found. `entryPhotoFeature` became generic, and both callers use it |
| Obvious bugs | None found |
| Skipped tests | The test host's 12 (`TZ=America/Chicago` and `SEED_MAP_BACKUP`), as in round 6 |

### Sprint 5 (v0.5.0) status after round 7

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4). D05-2 against S05-13 is fixed
  (round 7).
- S05-9: **Done** (round 7). D05-3 is fixed.
- S05-3: **Failed QA** (round 6), D05-4 (its fix is in progress).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-7: **Done** (round 7).
- S05-21: **Ready for QA** in the sprint file, and not yet verified
  in any QA round (for the main session).
- S05-17: **Todo**, moved to the next release with L3.

**Open defects:** D05-4 (S05-3, minor).

## Round 8: S05-21, S05-4, S05-16 and D05-4

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 78791c1`
("Merge QA Sprint 5 round 7 (S05-9, S05-7) into sprint-05"). S05-21 is
`56364b9` (merged as `b5f681d`), built on `d49734d`, and was merged
without a QA round, so it is verified in full here. S05-4, S05-16 and
D05-4's fix are `2037fbe` (merged as `59d94e0`, with a conflict
resolved in `year_map_test.dart` and the sprint file). QA touched no
file under `app/lib/`. A developer was building S05-20 on this machine
at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-21 Write refusals: the type, and one rule in every screen | 4 | 4 | 0 | 0 | Done |
| S05-4 "It moved" or "Fix position" | 10 | 9 | 0 | 1 (AC10) | Done, AC10 a phone check |
| S05-16 "Go to my location"'s messages after the Map tab is left (optional) | 2 | 2 | 0 | 0 | Done |
| S05-3 The year's map (D05-4 retest) | 9 | 9 | 0 | 0 | Done |

- **D05-4 is fixed.** "Clear" keeps the year on any year's map, so a
  running drawing or "Edit shape" goes on. QA's "(as built, D05-4)" test
  is gone, and the merged `year_map_test.dart` keeps both S05-7's change
  and D05-4's group. S05-3 is `Done`.
- **No defect was found**, so D05-5 is unused.
- **Observations 43 to 46** are new: what the refusal scan can't see
  (43), a bug leaves the four screens busy (44), the import wizard's
  catch-all (45), and S05-4's own tests assume CI's zones (46, with
  observation 41). None needs the owner.

### Results of analyze and test (round 8)

Run from `app/` after `git reset --hard 78791c1`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's five changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,086 files, 0 changed |
| Other time zones (targeted runs) | QA's 14 new tests pass in UTC, `TZ=America/Chicago`, `TZ=Australia/Sydney`, `Pacific/Kiritimati` (UTC+14) and `Pacific/Pago_Pago` (UTC−11). `place_change_box_test.dart` passes in Chicago (40). In Sydney, six of the developer's S05-4 tests fail, each a fixture that expects Nov 28 where the test clock (Nov 28, 15:00 UTC) is already Nov 29 (observation 46) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time | All passed: **9,096 passed, 12 skipped, 0 failed** (694 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 232 files, 3,053 passed, 4 skipped, 17:49:33 to 18:12:12 (22:39). Shard 2: 231 files, 3,331 passed, 5 skipped, 17:49:33 to 18:12:38 (23:05, beside shard 1). Shard 3: 231 files, 2,712 passed, 3 skipped, 18:12:22 to 18:27:31 (15:09, beside the end of shard 2). 60:53 of shard time. QA's 14 new tests are in shard 1 (`map_position_test.dart`, `year_map_test.dart`: 4), shard 2 (`write_refusal_scan_test.dart`, `place_change_box_test.dart`: 8) and shard 3 (`map_point_test.dart`: 2); without them, 9,082 passed. The 12 skipped are the test host's: they need `TZ=America/Chicago` or `SEED_MAP_BACKUP` |

Logs are in the session's scratchpad:

- `qa-s05-round8-shard-1.log` to `-3.log`, with `-shard-k-files.txt`
  for each shard's file list and `.start` and `.end` for its times;
- `qa-s05-round8-analyze.log` and `qa-s05-round8-setup.log`;
- `qa-s05-round8-place-change-box-<zone>.log` (S05-4's file in Chicago
  and Sydney), `qa-s05-round8-qa-<zone>.log` and
  `qa-s05-round8-qa-only-<zone>.log` (QA's tests in five zones).

QA added 14 tests, all run, none skipped, all formatted. Each is in a
`group('QA … (round 8)')` in its unit's test file (T1), with the round
in its name. No file was added. The tests import only what their files
already import (T2).

- `app/test/core/write_refusal_scan_test.dart`, group `QA S05-21 AC4
  (round 8): what the name rule reaches` (2):
  - the scan also finds a class through an import prefix
    (`core.ArgumentError`), a nullable type, a closure's `is`, a switch
    statement's case with a guard, a `catch` on `Error` and on a prefixed
    `StateError`;
  - "(as built, observation 43)": it doesn't see a choice made by a
    `catch` on an `Exception` class, a type argument (`onError<…>`,
    `whereType<…>`), the error's text, a `typedef` alias, or a class not
    named for an error.
- `app/test/features/properties/map_point_test.dart`, group `QA S05-21
  (round 8): a bug in a write leaves the screen busy` (2, "(as built,
  observation 44)"): after an `UnsupportedError` in "Use my current
  location", the row stays on "Finding your position…" with its three
  buttons off, until Property details opens again; after one in "Place
  on map"'s Save, Save stays off, and "Cancel" still goes back with the
  point as stored.
- `app/test/features/map/place_change_box_test.dart`, group `QA S05-4
  (round 8)` (6):
  - a feature added at 23:30 local time, moved at 23:45: the plain
    dialog, a fix;
  - one added at 23:50 local time the day before, moved at 00:10: the
    box asks, and "It moved" is from the new day. The times are local,
    so in a zone behind or ahead of UTC a date read in UTC would fail
    one of the two;
  - AC8 for a shape: with 2026 chosen, a food plot taken down on Apr 1,
    2026 gets "Save the new shape of Food plot 9?" with "Fix the
    outline" alone, the maps line and no "Change date"; the fix keeps
    the removal row;
  - a tap outside the Move box is "Cancel": nothing is written, the point
    goes back and moving goes on;
  - reading 3: on a 360 x 640 dp phone at 2.0x text with a 100-character
    name, the box scrolls, nothing overflows, and "It moved" and "Fix
    position" are each reached and written (two tests). The expected
    date comes from the test clock in the local zone (observation 41).
- `app/test/features/map/map_position_test.dart`, group `QA S05-16
  (round 8)` (3): a position found after the tab is left still moves
  the camera and shows the dot, with no message; and reading 4: a
  failure (denied, timed out) while a feature's sheet covers the map
  shows no message, nor once the sheet closes, and the button asks
  again.
- `app/test/features/map/year_map_test.dart`, group `QA S05-3 (round 8):
  D05-4 retest` (1): with 2026 chosen and a filter hiding a census route,
  "Clear" during a changed "Edit shape" saves `MapFilter(year: 2026,
  onlyWithWork: false)`; the edit goes on with its moves, still
  registered as changed, no "Discard changes to this shape?" shows, and
  Save writes the moved vertex. Before the fix "Clear" saved "Any
  year", a view change, which ended the edit (round 6).

### S05-21 Write refusals: the type, and one rule in every screen

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `write_refusal_test.dart` S05-21 AC1 (8 unit): an `Exception` with its reason for each of `invalid`, `gone`, `changed` and `limit`; its text; `refusalReason` for a `WriteRefused` and null for an `Exception`, an `ArgumentError`, a `StateError` and other errors; `isWriteRefusal` and `writeSucceeded` as before. Read: `write_refusal.dart` is in `core/domain/`, pure Dart. `WriteRefusalReason` is an enum, so a reason is added by a value (D45's "list that can grow"). `refusalReason(error)` is `error is WriteRefused ? error.reason : null`. `isWriteRefusal`'s expression is byte for byte as before; only its doc comment changed, so everything that showed a message still does (QA's round 25 "(as built, observation 100)" test still passes) | PASS |
| 2 | `photo_repository_test.dart` and `entry_documents_test.dart` (unit): over the limit is `throwsRefused(limit)`, nothing written; a caption too long or another property's document is not `limit`. `failed_writes_map_test.dart` S05-21 AC2 (widget): the repository's own limit (the feature filled meanwhile) and a `WriteRefused(limit)` show the limit's message; `invalid` and an `ArgumentError` (a caption too long) show "The photos couldn't be added. Try again.". `property_documents_test.dart` S05-21 AC2: the property's own limit and `WriteRefused(limit)` show "A property can have up to 100 documents."; `invalid`, `ArgumentError`, `StateError`, `Exception` show "The document couldn't be saved.". Read: `PhotoRepository.addAll` and `DocumentRepository.addAttached` throw `WriteRefused(limit, detail)` before any write; `feature_sheet.dart`'s `onPrepared` and `property_documents_section.dart` choose by `refusalReason(error) == WriteRefusalReason.limit`. No other code caught the old `ArgumentError` to mean the limit: the `on ArgumentError` catches in `core/` are around building a `GeoPoint` or a `FileKey` and parsing, and the entry form's Save shows "The entry couldn't be saved." for any refusal, as before | PASS |
| 3 | `map_icons_screen_test.dart`, `map_point_test.dart` and `property_documents_test.dart` S05-21 AC3 (widget): each of the five places, refused with a `WriteRefused`, an `Exception`, an `ArgumentError` (and a `StateError` for the point and the documents), says its message as before and keeps what is stored; an `UnsupportedError` surfaces (caught with `runZonedGuarded`) with no message. Read: `map_icons_screen.dart` `_save`, `place_on_map_screen.dart` `_save`, and `map_point_row.dart` `_useMyLocation` and `_remove` each open `on Object catch (error)` with `if (!isWriteRefusal(error)) rethrow;`. `property_documents_section.dart` uses `isWriteRefusal`, so a `StateError` now shows "The document couldn't be saved." and the files are discarded (observation 130 closed). Concern 3 (a bug leaves `_saving`/`_locating` set) is observation 44: no screen is stuck | PASS |
| 4 | `write_refusal_scan_test.dart` S05-21 AC4 (6 unit): the analyzer's parser over every non-generated file in `lib/features/` and `lib/core/widgets/` finds nothing; it finds `is`, `is!`, `as`, object, variable and wildcard patterns, a `catch` on an `Error` class and `runtimeType`; `feature_sheet.dart` and `property_documents_section.dart` put back as built, and a `catch` on `StateError` in `map_icons_screen.dart`, each fail it. QA: the prefix, nullable, closure, guard and `on Error` forms are found. What it can't see is observation 43; none of it is in the scanned folders today but the `catch` clauses on `Exception` classes, which the story leaves to L2 | PASS |

**The developer's readings 1 to 3.**

1. **`property_step.dart`'s catch-all.** Agreed that it isn't one of
   AC3's places and tests no class, so the scan is right to pass it. It
   does matter a little: its `try` also wraps `widget.onNext()`, so a bug
   in the write or in the step change shows "couldn't be saved" instead
   of surfacing ("This step couldn't be saved. Try again.";
  observation 45).
2. **A bug leaves the screen busy.** Confirmed, and not stuck
   (observation 44).
3. **`error is WriteRefused` is flagged too.** Confirmed (the scan's
   sample has `error as WriteRefused`). `refusalReason` is the way.

### S05-4 "It moved" or "Fix position"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `place_change_box_test.dart` S05-4 AC1 (4): the drag ends and the box offers "It moved" and "Fix position", each at least 48 dp, with "From today. Earlier dates keep the old place.", "Change date", "It was always here." and "Cancel", and no "Move"; "It moved" adds a place from today and keeps the earlier one; "Fix position" changes the place shown; "Cancel" writes nothing and keeps moving. `change_box_test.dart` (unit) the texts. QA: a tap outside the box is "Cancel". Read: `MovePointDialog` shows `ChangeAnswers` unless `todaysChangeBox` is `plain`; the answers are 48 dp (`changeBoxButtonHeight`) with 24 dp between them; `_writePlace` calls `places.moved` or `places.fix` | PASS |
| 2 | `place_change_box_test.dart` S05-4 AC2 (2): the picker's first and last days, initial day and helper "Not sure of the day? Use Jan 1 of that year."; the line names the date chosen ("From Nov 20, 2026. …"); the advice counts the entries from it; "It moved" adds the place from it; the picker canceled keeps today. Read: the limits are `offerMoved`'s, from the day after the place shown began to today; `pickChangeDate` returns a date-only UTC value (D2) | PASS |
| 3 | `place_change_box_test.dart` S05-4 AC3 (4): "Save the new shape of Food plot 2?" with "It changed" and "Fix the outline" and their lines; each writes as named; an unchanged shape ends with no box and nothing written; a shape whose edges cross shows its message and no box. Read: in `_saveEdit` the box comes after `edit.save()` (the full check) and `edit.changed`, and before `_savingShape` and the write | PASS |
| 4 | `place_change_box_test.dart` S05-4 AC4 (3): a feature added today gets "Cancel" and "Move", a fix; on the day of its latest move, another move is the plain "Move"; a shape added today saves as a fix with no box. `change_box_test.dart` (unit). QA: the time zone (below). Read: `MapFeatureInfo.addedOn` is `dateOnly(createdAt.toLocal())`, the same as the write's `PlaceParent.addedOn` (`map_feature_repository.dart`), and `PlaceQuestion` reads both it and today with `calendarDate`; `changeIsPlainFix` compares them | PASS |
| 5 | `place_change_box_test.dart` S05-4 AC5 (1): after "It moved", today's map draws the new place, 2025's map the old one, and the map on Jun 1, 2026 (S05-12's route with that date) the old one | PASS |
| 6 | `place_change_box_test.dart` S05-4 AC6 (12): another property current under the open box, under the date picker and under Save's box: nothing written; a reminder closing the box (and the picker); "It moved" and "It changed" refused with an `Exception`, a `StateError` and a `WriteRefused`: "The point couldn't be moved." or "The shape couldn't be saved.", with the drag or the moves kept and Save on; D40: the dates changed under the open box, the write names the dates shown and is refused. `late_answer_scan_test.dart`'s two new probes. Read: `_questionFor` is read before the box; the token (`ask(run: …)`) is taken before the first wait and checked after the box, after the picker (`_ChangeAnswersState._changeDate`, a sheet token) and after the write | PASS |
| 7 | `place_change_box_test.dart` S05-4 AC7 (4): "Cancel" returns to the edit with its moves, still changed and guarded; a tapped reminder asks "Discard changes to this shape?", and "Discard" ends the edit, closes Save's box and writes nothing; "Keep editing" keeps both; Save is disabled only while a held write runs. Read: `_savingShape` is set after the box, so `_shapeChanged` and the guard hold while it shows; `_askingSave` allows one box | PASS |
| 8 | `place_change_box_test.dart` S05-4 AC8 (2): with 2026 chosen, Feeder 4 gets both answers; Feeder 9, taken down on Apr 1, 2026, gets "Fix position" alone with "This changes where Feeder 9 was from Mar 1, 2025 to Mar 31, 2026." and "Maps that change: 2025 to 2026.", and the fix keeps the removal. QA: the same for a food plot's Save box. Read: `todaysChangeBox` gives `fixOnly` when `offerMoved` isn't offered (`hasNext`) | PASS |
| 9 | `place_change_box_test.dart` S05-4 AC9 (2): the row `dialog features/map/map_screen.dart _PropertyMapState._saveEdit` is on S04-43's list, and the box's four buttons are at least 48 dp. S04-43's guard and scan pass in the shards with the row. `pickChangeDate`'s `showDatePicker` needs none (QA round 14; v0.4.0 observation 131) | PASS |
| 10 | Not done by the developer. The widget test covers the layout half of reading 3 (below); gloves, mis-taps and the real picker need the phone | Needs device |

**The time zone of "added today".** `addedOn` is the feature's
`created_at` on this phone's calendar. A feature added at 23:30 local
time counts as added that day until local midnight, and not after it,
in every zone QA tried. Both directions of a UTC slip are pinned by QA's
two tests: in Chicago a UTC date would make the first ask and the
second plain.

**The changed tests.**

- `test/support/place_write_fakes.dart` (new) holds `GatedPlaceWrites`
  and `GatedPlacesFeatures`. `late_answers_test.dart`,
  `shape_edit_round24_qa_test.dart` and `failed_writes_map_test.dart`
  now hold or refuse the place writes instead of `setGeometry`, each
  with a dated note, and still pin what they did (a held Move or Save,
  a refusal's message).
- The four tests on raw March rows (`draw_shapes_test.dart`'s O12,
  `draw_shapes_round12a_qa_test.dart`'s two D16 tests and
  `feature_sheet_round11a_qa_test.dart`'s D16 test) answer "Fix the
  outline" or "Fix position". A fix changes the place shown, which is
  what `setGeometry` did, so they still pin the same write.
- `late_answer_scan_test.dart`: `_saveEdit`'s write is now its second
  wait (index 1), with a dated note.

**The developer's readings 1 to 6.**

1. **"From today." when "Change date" picks today.** Agreed.
2. **The picker's first day, Jan 1, 1900, for a place from the
   beginning.** Agreed.
3. **Today in the box and in the write.** Agreed: one clock. A box left
   open across midnight writes "It moved" from the day it opened, which
   the write accepts (a date up to today).
4. **A box on the root navigator stays open after the property
   changes.** Confirmed. `showDialog` uses the root navigator, and
   `didUpdateWidget` pops only the tab's. On one phone only a reminder
   reaches it, and `closeRootPopups` closes it. Otherwise the token is
   the safeguard: the answer writes nothing (AC6's tests, under the box,
   the picker and Save's box). A stale box shows the last property's
   feature name until it is answered, which is harmless.
5. **The fix-only box shows the sentence and the maps line, not "It was
   always here."** Agreed: it is "Texts and labels"' one-answer form.
6. **No advice while the entries load.** Agreed.

**Reading 3 of the AC10 note (long names).** The layout is not only a
phone check. QA's two widget tests at 360 x 640 dp and 2.0x text with a
100-character name show the box scrolls, nothing overflows, and each
answer can be reached and tapped. What stays for the phone is whether a
gloved finger hits the right one.

### S05-16 "Go to my location"'s messages after the Map tab is left

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_position_test.dart` S05-16 AC1 (5): for each failure (denied, denied for good, off, timed out), the tab left before the answer: no message there or back on the Map tab, and the button asks again; left and come back before the answer: the message shows. QA: a failure while a feature's sheet covers the map (reading 4). Read: `_goToMyLocation` takes `ask()` and `ask(onScreen: true)` before its wait; a failure returns when the second isn't `still` (`isOnScreen`: the route is current and the shell's branch is the map's) | PASS |
| 2 | `map_position_test.dart` S05-16 AC2 (5): each failure with the tab showing says its message (S03-9 AC3); a position found moves the camera to it at `pointZoom` and shows the dot. QA: a position found after the tab is left still does both, with no message, as before S05-16 | PASS |

**Reading 4 (silent while a sheet covers the map).** Agreed and pinned.
It matches the three requests that show "Finding your position…"
(S04-30 AC1). The tap was the user's, and a failure is no loss: the dot
doesn't appear and the button works again.

### S05-3 The year's map (D05-4 retest)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 to 4, 6 to 9 | Unchanged since round 6 (PASS); their tests pass in the shards | PASS |
| 5 | Round 6's evidence, and **D05-4 fixed**: `year_map_test.dart` "D05-4: with the current year chosen …" (the drawing goes on with its points, the year kept; with "Any year" as before) and `map_views_test.dart`'s `clearedFilter` unit test pass. QA: "Edit shape" goes on through "Clear" with its moves, still guarded, and Save writes them. Read: `clearedFilter(view)` gives `MapFilter(year: year, onlyWithWork: false)` for any `YearMap` and `MapFilter.none()` elsewhere; `onClearFilters` calls it with `mapView.shown`, so "Clear" never changes the view | PASS |

**The merged `year_map_test.dart`.** Against both parents of `59d94e0`:

- S05-7's change is intact: AC8's rows 5 and 6 reach the sheet through
  `goTo(AppRoutes.mapFeature(…))` with no date, each with its dated note
  (as in round 7).
- D05-4's group is intact: QA's "(as built, D05-4)" test is gone (T3) and
  "D05-4: with the current year chosen …" is in a group of its own after
  `QA S05-3 (round 6)`, which closes before it.
- Nothing else differs from either side.

### T1 to T3 for the new and changed test files

- **T1.**
  - S05-21's tests are in their units' files, and `write_refusal_test.dart`
    and `write_refusal_scan_test.dart` are new files named for their units.
    QA's round 25 S04-34 tests stay in `write_refusal_round25_qa_test.dart`
    (the unit wasn't rewritten, so no merge on touch).
  - S05-4's are in `place_change_box_test.dart` and `change_box_test.dart`
    (new, named for their units), S05-16's in `map_position_test.dart`
    and D05-4's in `year_map_test.dart` and `map_views_test.dart`.
  - QA's are `group('QA …')` blocks in those units' files. No file is
    named for a round.
- **T2.**
  - The new shared helpers are in `test/support/`
    (`write_refusal_matchers.dart`, `place_write_fakes.dart`). No new or
    changed file imports a test file; `map_position_test.dart`'s imports
    of `add_point_test.dart` and `draw_shapes_test.dart` are on S05-23's
    allow-list from before and unchanged (`test_imports_test.dart`
    passes).
- **T3.**
  - D05-4's "(as built)" test is deleted by the fixing batch.
  - QA added three: observation 43's (the scan) and observation 44's two
    (the busy screens).
  - That makes 51 "(as built)" tests in 28 files: round 7's 49, less
    D05-4's, plus the three.
  - Observations 1's, 4's and 25's files weren't touched this round, so
    their renames still wait.
  - **Those that remain, and why:** as in round 7 (14, 15, 26, 31's half
    and 34 for the sync design pass; 32 and 33 for S05-25; 37 for the
    architect; 40 for the analyst; 1, 4 and 25 closed "No change"; the
    v0.4.0 rounds' as listed in round 6), plus 43 and 45's reach for the
    analyst with L2, and 44 for the analyst.

### Defects (round 8)

None. D05-5 is not used.

### Observations (round 8; not defects)

43. **What the refusal scan can't see** (S05-21 AC4; low, for the
    analyst with review L2).
    - It reads names. A screen can still choose a message by an error's
      class with:
      - a `catch` on an `Exception` class, which AC4's scan leaves out
        on purpose. Three screens do it today: `attach_step.dart` (`on
        PlanFileRefused` then `on Exception`), `review_step.dart` (`on
        PlanValidationException`, `on PlanEditException`) and
        `backup_screen.dart` (`on BackupException`);
      - a type argument (`onError<ArgumentError>`,
        `whereType<StateError>()`);
      - the error's text (`'$error'.contains(…)`, `toString()`);
      - a `typedef` alias, or a class not named `…Error`, `…Exception`
        or `…Refused`.
    - None but the first is in the scanned folders. QA's "(as built,
      observation 43)" test pins the list.
    - When L2 converts those throws, the scan could flag a `catch` on
      any class but `Object` and `Exception`, and a type argument that
      names an error's class.
44. **A bug in the four writes leaves the screen busy, not stuck**
    (S05-21 AC3, the developer's reading 2; trivial, for the analyst).
    - An `UnsupportedError` surfaces before `_saving` or `_locating` is
      reset.
    - Property details' map point row then stays on "Finding your
      position…" with "Place on map", "Use my current location" and
      "Remove" off, until Property details opens again.
    - "Place on map" keeps Save off, and its "Cancel" and Back still
      leave. The icon picker keeps its tiles off, and Back leaves.
    - Only a bug reaches it, and D45 wants a bug to show. QA suggests no
      change. A `finally` that resets the flag would be the fix if it
      ever matters. QA's two "(as built, observation 44)" tests pin it.
45. **The import wizard's property step catches everything** (the S05-21
    developer's reading 1; low, for the analyst with L2).
    - `property_step.dart`'s `_next` has `catch (_)` around the write
      and `widget.onNext()`. A bug in either shows "This step couldn't
      be saved. Try again." instead of surfacing, which D45's
      "for nothing else" doesn't allow.
    - S03-31 AC13 ("Next never stops with no message") holds with
      `isWriteRefusal` and the rethrow, and with `onNext()` moved after
      the `try`.
    - The scan passes it, since it tests no class.
46. **S05-4's own tests assume CI's zones** (trivial; with observation
    41).
    - Six of the developer's tests in `place_change_box_test.dart` fail
      in `TZ=Australia/Sydney`: AC1's "It moved", AC2's two, AC3's "It
      changed", AC4's "day of its latest move" and AC8's two answers.
    - Each expects `'2026-11-28'` (or `DateTime(2026, 11, 28)`) where
      the clock, Nov 28, 15:00 UTC, is Nov 29 in Sydney. The app is
      right.
    - The whole file passes in Chicago and UTC. QA's first draft had the
      same slip in its long-name test, and now derives the date from the
      clock.

### The owner's phone steps (round 8)

S05-4 AC10, for the release. On an Android phone, with gloves on:

1. A property with a feeder added on an earlier day (or a restore of
   one). Open its sheet, tap "Move", then "Use my location" outdoors,
   and let it place the point.
2. In "Move Feeder … here?", tap "It moved". Check the map shows it at
   the new place, and "Filters" with last year shows the old one.
3. Repeat with "Fix position" on another feeder, and once with "Change
   date" (pick a day, then "It moved").
4. Open the box for a feature with a long name with Android's font size
   at its largest. Check that the box scrolls and both answers can be
   reached without a mis-tap.
5. Record the phone, the Android version, the glove type, and whether
   either answer, "Change date" or "Cancel" was hit by mistake.

S05-21, S05-16 and S05-3's retest have no `[manual]` criteria.

### Review of the code against CLAUDE.md and the decisions (round 8)

| Rule | Finding |
| --- | --- |
| D45 (O56) | One type, `WriteRefused`, an `Exception` with a reason; screens read the reason through `refusalReason`; the limits throw it; the four writes rethrow anything that isn't a refusal. `isWriteRefusal` is unchanged until L2, as the story says (observation 100 stays) |
| D40, design 6.10 | The place shown is read once as the box opens (`_questionFor`), and the write names those dates (`ShownDates.of(question.shown)`); the developer's D40 test is refused when they change underneath |
| D44, S05-18 | Each new wait (Move's box, Save's box, "Change date"'s picker) is followed by the token's check; the late-answer scan has probes for the two new ones |
| D43, S05-20 | Save's box keeps the edit changed and registered, so a reminder asks; S05-20 will change AC7's reminder tests, as S05-4's notes say |
| D2 | `addedOn` and today are local calendar dates read by their fields; QA's midnight tests pass in five zones |
| O49, design 6.1 and 6.11 | The plain case on the day added or last moved; "Fix position" alone for a feature taken down this year on the current year's map; the texts are "Texts and labels"' |
| NFR-15, O18 | The advice under each answer is advice (`AdviceView`); nothing in the boxes blocks but the writes' own refusals |
| S04-43 | The new Save box has its row; the guard and scan pass |
| D10, layers | `change_box.dart` is pure Dart in `core/domain/map/`; `change_date.dart` is in `core/widgets/`; `place_change_box.dart` imports only core and its own feature (`feature_sheet.dart`). `layers_test.dart` passes |
| O34 | New text and names are in American English, and the spelling tests pass |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | None found. `MoveTexts.cancel` and `MoveTexts.move` stay for the plain case |
| Obvious bugs | None found. `_writePlace`'s `(PlaceAnswer.moved, null)` falls to a fix, but `ChangeAnswer.moved` always has a date, so it can't happen. An `UnsupportedError` in `property_documents_section.dart` rethrows before `discard`, leaving the picked file to the sweep, as before |
| Skipped tests | The test host's 12 (`TZ=America/Chicago` and `SEED_MAP_BACKUP`), as in round 7 |

### Sprint 5 (v0.5.0) status after round 8

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3: **Done** (round 8). D05-4 is fixed.
- S05-21: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-16: **Done** (round 8).
- S05-17: **Todo**, moved to the next release with L3.
- S05-25, S05-5, S05-20 (being built), S05-10, S05-11, S05-14, S05-8
  and S05-6: **Todo**.

**Open defects:** none.

## Round 9: S05-20

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard ee9ba0d`
("Point QA round 8's D05-4 test at the map's tool guards"). S05-20 is
`28864d2` (merged as `92c4d34`), built on `78791c1`; `ee9ba0d` changes
one test after the merge. QA touched no file under `app/lib/`. A
developer was building S05-25 on this machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-20 Map tools and a change of property | 10 | 8 | 2 (AC3, AC4: D05-5; AC4: D05-6) | 0 | Failed QA (D05-5 major, D05-6 minor) |

- **D05-5 (major).** Home's "Switch property" sheet pops itself after
  `selectCurrentProperty` returns, without checking that it is still
  open. While S05-20's question (asked from that sheet) shows, a tapped
  Home reminder closes the sheet with the root popups (D31). When the
  question then ends, the sheet's late `pop()` takes the app's last
  page off the stack. This happens with a reminder for the same property
  (the question closes as "Keep editing") or with "Discard" on a shared
  question for another property. Before S05-20 nothing could come
  between the tap and the pop.
- **D05-6 (minor).** A same-property Home reminder closes "Move Feeder 4
  here?" as "Cancel", so on return "Move" is there but its drag is gone,
  unasked. AC4 says the tools are there as left. This is the developer's
  reading 3.
- Everything else passes. Every caller handles the `bool` as the
  analyst's assumption says. The always-wrapped Map route breaks none of
  S03-10 AC9's, S05-12's or S04-5's tests. The changed tests still check
  their stories, adjusted only by D43.
- **Observations 47 to 49** are new. None needs the owner.

### Results of analyze and test (round 9)

Run from `app/` after `git reset --hard ee9ba0d`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's two changed test files and the two docs |
| `flutter analyze` | No issues found! (before QA's tests, and again with them) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,087 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time | All passed: **9,164 passed, 12 skipped, 0 failed** (695 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 232 files, 3,018 passed, 4 skipped, 19:39:04 to 20:03:54 (24:50). Shard 2: 232 files, 3,218 passed, 5 skipped, 19:45:10 to 20:10:35 (25:25, beside shard 1). Shard 3: 231 files, 2,928 passed, 3 skipped, 20:04:15 to 20:21:34 (17:19, beside the end of shard 2). 67:34 of shard time; no shard hung. Shard 1 ran `tool_discard_test.dart` as committed. QA added its 11 tests after that file had run, then ran them on their own (11 passed, also in `TZ=America/Chicago`) and the whole file once (62 passed). Shard 3 ran with QA's rename. With QA's tests, 9,175 pass. The 12 skipped are the test host's (`TZ=America/Chicago` or `SEED_MAP_BACKUP`) |

Logs are in the session's scratchpad:

- `qa-s05-round9-shard1.log` to `-shard3.log`, with `-shardk-files.txt`
  for each shard's file list and `.start` and `.end` for its times;
- `qa-s05-round9-analyze.log` and `qa-s05-round9-setup.log`;
- `qa-s05-round9-qa-tests.log` (QA's 11 tests on their own) and
  `qa-s05-round9-tool-discard-file.log` (the whole file, 62);
- `qa-s05-round9-d05-5-discard.log` and `qa-s05-round9-d05-5-same.log`
  (D05-5's two failing runs), with the two tests in
  `qa-s05-round9-d05-5-repro.dart.txt`.

QA added 11 tests, all run, none skipped, all formatted, in a
`group('QA S05-20 (round 9)')` at the end of `tool_discard_test.dart`,
S05-20's file (T1). They use `Ranch` and the file's other helpers, plus
`locationOf` from `test/support/schedule_helpers.dart`. No test file
imports another (T2). D05-5's two failing tests are not committed: each
leaves the binding broken, so the tests after it fail too. Their code is
in the scratchpad file above and in D05-5.

- AC2 by caller (5): "Keep editing" from the Properties list keeps the
  list on screen (`/properties`), Home Ranch current and the drawing.
  For each of the four tools, "Keep editing" on a reminder's Home route
  for Creek Place drops the tap: the Map tab stays on screen with the
  tool, and nothing is written.
- Sharing (1): Home's picker asks, a reminder for Creek Place that comes
  while the question shows shares it (one dialog), and "Keep editing"
  drops both. The picker closes, Home shows Home Ranch and the drawing
  is kept. The "Discard" half is D05-5.
- AC5 (2): the boundary's "Edit shape" whose Save writes (held
  `setBoundary`), and a boundary drawn and saved whose write runs
  (`_savingBoundary`). Each holds nothing: a reminder for Creek Place
  asks nothing and goes on, and the write lands on Home Ranch. While
  "Property boundary"'s finish sheet shows, the drawing still counts.
  The feature's shape edit is `shape_edit_round24_qa_test.dart`'s test,
  renamed (T3, below), and S05-20's "Move" test is the developer's.
- "(as built, D05-6)" (1): "Move Feeder 4 here?" open when a reminder
  for Home Ranch itself is tapped. Nothing is asked and Home shows; back
  on the Map tab "Move" is there with the point back where it was
  stored, and nothing is left to ask about.
- "(as built, observation 47)" (1): a link to Feeder 4 with no date,
  opened from another tab during a drawing with a point. Nothing is
  asked, the drawing goes on, the camera moves to the feeder, and no
  sheet opens.
- Long names (1): on a 360 x 640 dp phone at 2.0x text, with a
  100-character property name, the question scrolls and nothing
  overflows. "Keep editing" (48 dp) is reached and keeps the drawing.

QA also renamed one test (T3): `shape_edit_round24_qa_test.dart`'s "QA
S04-33 AC4 (as built, S04-47's note): a Home reminder while a feature's
write is in flight goes on at once with no question" is now "QA S04-33
AC4, S05-20 AC5: …", with a dated note. S05-20 AC5 asks for exactly
this, so it is no longer "as built". The body is unchanged.

### S05-20 Map tools and a change of property

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `tool_discard_test.dart` S05-20 AC1: each of the four tools, Creek Place chosen on Home, shows one dialog titled as "Texts and labels" says, with the forms' sentence, "Keep editing" and "Discard", and nothing changes under it. A drawing asks from Home's picker, the Properties list and a reminder's Home route; from a reminder's pushed route (the Agenda) before it opens; from a route pushed another way, and from the Map tab's own route, when it opens; and from Add property's save. The titles' unit test. `current_property_selector_test.dart` "S05-20" (5) and `form_guards_test.dart` "S05-20: the map's tools" (4). Read: `select` asks `askBefore(id)` before the write, so every caller is covered by one check (list below). An entry saved for another property can't reach the question (reading 1, confirmed) | PASS |
| 2 | `tool_discard_test.dart` S05-20 AC2 (4 tools, Home's picker): the property, the tool with its work and the Map tab as they were, nothing written. "Keep editing" over "Move Feeder 4 here?" goes back to the box. QA: by caller (the Properties list stays on screen; a reminder's Home route leaves the Map tab on screen) for all four tools, and with a reminder sharing the picker's question. Read: `select` returns false before `setValue` and `endOverview()`. Every caller that would move on checks the `bool` (below) | PASS |
| 3 | `tool_discard_test.dart` S05-20 AC3 (4 tools): "Discard" ends the tool, writes nothing, Creek Place is current, and back on Home Ranch nothing is left. The Map tab, offstage and paused, ends the tool itself. The changed S04-5 AC4, S04-19 AC6 and S05-4 AC6 tests. Read: `_askToDiscardTool` calls `setState(_endTools)` on "Discard" before `select` writes. **But** with Home's picker as the caller and a shared reminder answered "Discard", the app's last page is popped (D05-5) | FAIL (D05-5) |
| 4 | `tool_discard_test.dart` S05-20 AC4 (4 tools): Home, Entries and Properties and back, then a reminder for Home Ranch and Home Ranch chosen on Home: nothing asked, the tool as left, nothing written. The changed S04-33 AC4 and S05-4 AC7 groups (the same property asks nothing; Save's box closes and the edit keeps its moves). **But** "Move Feeder 4 here?" closed by that reminder loses the drag (D05-6), and Home's picker with its question open plus that reminder pops the app's last page (D05-5) | FAIL (D05-5, D05-6) |
| 5 | `tool_discard_test.dart` S05-20 AC5 (4 tools with nothing unsaved; moves that put every point back); a "Move" whose write is held asks nothing and the write lands. QA: the boundary's shape edit and a drawn boundary, each with its write held. `shape_edit_round24_qa_test.dart`'s renamed test (a feature's shape write). Read: `_unsavedToolTitle` is null for no point, `_movedTo == null`, `!_shapeChanged` (`_savingShape` included), `_savingBoundary` and `_savingMove`. Each flag is reset by its tool's end and after a failed write | PASS |
| 6 | `tool_discard_test.dart` S05-20 AC6 (4 tools): the title is disabled and a tap opens no sheet. `property_picker_test.dart` S04-5 AC3 as before. Read: `_canSwitchProperty` is unchanged | PASS |
| 7 | `tool_discard_test.dart` S05-20 AC7 (3): the form, then the tool, each once, then Home with Creek Place; "Keep editing" on the form asks no tool; "Discard" on the form then "Keep editing" on the tool keeps both (the form still changed, the drawing with two points). `form_guards_test.dart` "S05-20 AC7" (5, `then`'s order, its "Keep editing", a form's "Keep editing", no form, a Save running). The changed S04-33 AC4 / S05-19 AC3 tests (a form whose question or discard throws). Read: `mayReplaceStack(then:)` calls `then` after every form's "Discard" and before any form's discard; `tellKept` on its false | PASS |
| 8 | `tool_discard_test.dart` S05-20 AC8: the row `dialog features/map/map_screen.dart _PropertyMapState._askDiscardTool` is on S04-43's list; both buttons are at least 48 dp. S04-43's guard and scan pass in the shards. QA: at 2.0x text with a 100-character name | PASS |
| 9 | `tool_discard_test.dart` S05-20 AC9: for a drawing, a "Move" and a shape edit, another year in "Filters" asks; "Keep editing" keeps the chips, the saved filter, the view and the tool, and "Discard" chooses the year with nothing written. "Show everything" with the current year asks. An entry's "Location on map" with a date from another tab asks; "Keep editing" opens no visit and no sheet, and the camera stays. A tool with nothing unsaved and the crosshair end unasked. "Clear" asks nothing (D05-4). "Show"'s plumbing. The changed `year_map_test.dart` and `map_on_date_test.dart` tests. `late_answer_scan_qa_test.dart`'s probe of `_set`'s new wait. Read: `_askBeforeView` is the one function; "Clear", "Show today", the visit card, `_openLink`, the filter sheet's `askBefore` and `showHiddenFeature(askBefore:)` all go through it. Each caller takes its token before the wait and checks it after. The year card's and the visit card's buttons can't run with a tool until S05-10 (reading 7) | PASS |
| 10 | `tool_discard_test.dart` S05-20 AC10: an activity chip, a type chip and "Only features with work logged" during a drawing with a point ask nothing, the drawing goes on, and each filter is saved. Read: `_askBeforeView` is null when `mapShownBy` of the next filter is the view shown; only the year changes it | PASS |

**Every caller of a property change (AC1).** In `lib/`,
`selectCurrentProperty` and `CurrentPropertySelector.select` are called
from these places:

| Caller | Handles `false` | Finding |
| --- | --- | --- |
| Home's "Switch property" sheet (`property_switcher_sheet.dart`) | Pops the sheet either way | The sheet may already have been closed by a reminder's `closeRootPopups` while the question showed. Its `pop()` then removes the app's last page: **D05-5** |
| Properties list (`properties_screen.dart`) | Yes: stays on the list | QA's test |
| Add property's save (`property_form_screen.dart`) | Goes Home either way | The analyst's assumption: saved, form closed, Home shows the property that was current. The form is busy while it asks, so a reminder then says "Saving…" |
| An entry saved for another property (`entry_form_screen.dart` `_close`) | Goes Home either way | The analyst's assumption. Only reached when the form was opened with `go` (no shell, so no tool); a form for another property makes it current, and asks, when it opens (reading 1) |
| `OpensForProperty._select` (`property_route.dart`) | Yes: `leaveDroppedRoute` (pop, else Home), after a `mounted` check | The log form's, the Map route's (a link) and the other wrapped routes |
| The Agenda (`agenda_screen.dart`) | Yes, as `OpensForProperty` | — |
| The router's `/home?propertyId=` (`app.dart`) | Home opens either way, showing the current property | A link or a reminder's Home route (asked before it, so `select` then finds nothing to ask) |
| The overview's "Open map" (`overview_map.dart`) | Ignores it | It can't ask: while the overview shows, no property map is mounted, so no tool is registered. "All properties" is only on the Map tab's sheet, whose title is off while a tool runs |

`openNotificationRoute` asks through `askBeforeProperty` (the selector's
`askBefore`): Home's route as `mayReplaceStack`'s `then`, and a pushed
route that names another property before it is pushed. "Keep editing"
drops the tap. The D44 token: the map's own waits (`_askToDiscardTool`,
`_saveFilterAsking`, `_setVisitAsking`, `_openLink`, the filter sheet's
`_set`) each take `ask()` before the wait and check `still` after it, and
the late-answer scan passes. `select` itself isn't a screen. The one
caller that does something on screen after the new wait without checking
is the switcher sheet (D05-5). The scan covers only the Map tab's
screens and sheets.

**The always-wrapped Map route (change 4).** `/map` with and without
`propertyId` now builds the same widget, so a link opened over the
bare tab no longer remounts the map. Checked:

- S03-10 AC9 (a link opens the feature's sheet): `feature_sheet_test.dart`
  and the link tests in `year_map_test.dart` and `map_on_date_test.dart`
  pass. `_focusOnce` still goes to `mapOf(id)` afterward, so the same
  link can be followed again.
- S05-12's visits: `map_on_date_test.dart` passes. Its AC4 test changed
  only by the drawing's question.
- S04-5's picker: `property_picker_test.dart` and
  `property_picker_qa_test.dart` pass.
- `OpensForProperty` with a null id does nothing. A new id follows in
  `didUpdateWidget`; the same id doesn't make it current again (as R6.4
  says).
- One new effect, with a tool running: a link that changes no view now
  keeps the tool, moves the camera and opens no sheet (observation 47).
  Before, the remount dropped the tool unasked and the sheet opened.

**The changed tests.** Each has a dated note and still checks its
story, adjusted only by D43:

- S04-33 AC4 (`shape_edit_discard_test.dart`, `shape_edit_round24_qa_test.dart`):
  the edit is read from the tools' registry, and the question is
  S05-20's. "Keep editing" and "Discard" still pin what they did.
  - The same property asking nothing is new (AC4).
  - The tests with a form whose question or discard throws now ask the
    form first (AC7), as D31's stack order says.
  - Round 24's second QA test now pins "Keep editing" after a form's
    "Discard". The throwing discard it covered before is still covered by
    its first test and S05-19 AC3's.
- S05-4 AC6 (`place_change_box_test.dart`): another property's reminder
  asks first, and "Discard" closes the box and picker with nothing
  written.
- S05-4 AC7: split by D43. Another property asks S05-20's question over
  Save's box, the same property asks nothing and keeps the edit, and
  "Keep editing" goes back to the box.
- S05-3 AC5 (`year_map_test.dart`) and QA's reading-3 test: the year
  asks first, then the tool ends.
- S05-12 AC4 (`map_on_date_test.dart`): the visit asks about the
  drawing; "Move" with no drag still ends unasked (AC5).
- S04-5 AC4 (`property_picker_test.dart`): every tool still ends on a
  change of property, after the question for the three with unsaved
  work.
- S04-5 AC4's "Move Feeder 4 here?" and QA's `property_picker_qa_test.dart`
  pair: the question first. "Discard this drawing?" answers for it
  (D04-12).
- S04-19 AC6 (`notification_discard_test.dart`): the root dialogs still
  close before Home opens. The box closes after S05-20's "Discard"; the
  drawing's own question answers for the reminder.
- `late_answer_scan_qa_test.dart`: the save moved to `_apply`, and `_set`'s
  new wait has its probe.
- **`ee9ba0d`** (round 8's D05-4 test): `guards.hasChanges` on the forms'
  registry became `tools.asksFor('another property')` on the tools'
  registry, before and after "Clear". Both read "a change of property
  would ask about this edit", the guard the test meant. The rest of the
  test (the saved filter, no question, the edit with its moves, Save
  writing them) is unchanged. It keeps what it checked.

**The developer's readings 1 to 7.**

1. **An entry saved for another property.** Confirmed. The log form
   with `propertyId` is wrapped in `OpensForProperty`, which asks when
   it opens. `_close`'s `select` runs only when the form can't pop,
   that is, when it was opened with `go`, so the shell and any tool are
   already gone.
2. **"Clear" and "Show" can't change the view with a tool running.**
   Confirmed. `clearedFilter` keeps the year on a year's map. `showingInView`
   keeps a year that has the feature, and a new feature is in the
   current year.
3. **"Move Feeder 4 here?" closed by a same-property reminder.** QA
   counts it as a defect against AC4 (D05-6). AC1 names "a 'Move' whose
   point has moved" as unsaved work. AC4 says that after a same-property
   reminder all three tools are there "as left". The edit's Save box
   keeps the moves in the same case (S05-4 AC7's new test), and a drawing
   keeps its points under "Discard this drawing?". Only "Move" loses its
   work unasked. It is minor (one drag to redo, nothing written wrongly,
   and it is as before S05-20). If the analyst prefers to read a box
   closed by D31 as "Cancel", AC4 needs that exception written in.
4. **A question already showing answers for both.** Confirmed for the
   drawing's and the shape's questions (`property_picker_qa_test.dart`,
   `notification_discard_test.dart`, `shape_edit_discard_test.dart`) and
   for S05-20's own (QA's sharing test). Home's picker sharing with a
   reminder fails on "Discard", but that is the sheet's pop (D05-5), not
   the sharing.
5. **A tool with nothing unsaved survives A, B, A from Home.** Confirmed.
   Nothing is lost, and a later write still goes to A, which is current.
   As before.
6. **`go` to a route outside the shell drops the tools.** Not reachable
   by a user (observation 48).
7. **For S05-10.** Agreed. `_askBeforeView` already guards the year
   card's "Show today" and the visit card's button. Only the flags need
   extending for S05-10's writes.

### T1 to T3 for the new and changed test files (round 9)

- **T1.**
  - `tool_discard_test.dart` is new, named for the tools' question, as
    `shape_edit_discard_test.dart` is for the edit's. Its tests carry
    S05-20's AC numbers.
  - The unit changes are in `form_guards_test.dart` and
    `current_property_selector_test.dart`. The other changed files are
    the units whose tests D43 changed.
  - QA's tests are a `group('QA S05-20 (round 9)')` in
    `tool_discard_test.dart`. No file is named for a round.
  - `shape_edit_round24_qa_test.dart` is named for a round. S05-20
    rewrote the edit's registration, not the edit, so the file doesn't
    move (merge on touch).
- **T2.**
  - The new helpers are in `test/support/discard_helpers.dart`.
  - No new or changed file imports a test file.
  - `notification_discard_test.dart`'s import of
    `entry_documents_test.dart` is on S05-23's allow-list from before.
  - `test_imports_test.dart` passes in shard 3, with QA's changes.
- **T3.**
  - The developer added no "(as built)" test.
  - "S05-20 AC9 (S05-3, S05-12 as built)" names AC9's own words ("as
    S05-3 and S05-12 built them"), not an observation. Calling it "S05-20
    AC9 (S05-3, S05-12)" would read less like a T3 test (trivial).
  - QA renamed the S04-47 note test (above) and added two: D05-6's and
    observation 47's.
  - That makes 52 "(as built)" tests: round 8's 51, less one, plus two.
  - **Those that remain, and why:** as in round 8. D05-6's goes with
    its fix, and observation 47's goes with the analyst's answer.

### Defects (round 9)

**D05-5 (S05-20, major): Home's "Switch property" sheet pops the app's
last page when a reminder closed it while S05-20's question showed.**

- Steps:
  1. Home Ranch is current, and the Map tab has a drawing with a point.
  2. On Home, tap the title and choose Creek Place. "Discard your
     drawing on Home Ranch?" shows over the sheet.
  3. Without answering, tap a reminder whose route is Home (`/home?propertyId=…`),
     either for Home Ranch or for Creek Place.
  4. For Home Ranch: the reminder asks nothing (AC4), so `closeRootPopups`
     closes the question (as "Keep editing") and the sheet, and Home
     opens. For Creek Place: the question is shared; tap "Discard".
- Expected: Home shows (Home Ranch, or Creek Place after "Discard"),
  with the shell and its tabs, and nothing else is popped.
- Actual: `property_switcher_sheet.dart:99`'s `navigator.pop()` runs
  after `selectCurrentProperty` returns, though the sheet is gone. It
  pops the shell's page, the last one. In a debug build go_router
  asserts "You have popped the last page off of the stack, there are no
  pages left to show". In a release build the assertion is off and the
  router is left with an empty match list, so no screen is left to show.
  QA read this in go_router 18.1.4's `_completeRouteMatch` and didn't run
  a release build.
- Failing tests: the two in `qa-s05-round9-d05-5-repro.dart.txt` (the
  `Ranch` helpers of `tool_discard_test.dart`). Each fails with that
  assertion and leaves the binding broken for the tests after it. The
  same-property one, for `group('QA S05-20 (round 9)')`:

  ```dart
  testWidgets('QA S05-20 AC4 (round 9): a reminder for Home Ranch itself '
      'while the question for Creek Place shows closes it as "Keep '
      'editing": Home shows Home Ranch, and the drawing is kept', (
    tester,
  ) async {
    final r = await Ranch.make();
    await r.open(tester);
    await r.start(tester, Tool.drawing);
    await chooseOnHome(tester, 'Creek Place');
    expect(toolDiscardDialog, findsOneWidget);
    tapReminder(r, '/home?propertyId=${r.home.id}');
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(await r.current(), r.home.id);
    expect(appBarText('Home Ranch'), findsOneWidget);
    await openMapTab(tester);
    r.expectKept(Tool.drawing);
  });
  ```

  The other is QA's sharing test with `discard: true`, expecting Creek
  Place current, Home with its tabs and no tool.
- Why now: before S05-20, `select` waited only for its write, so nothing
  could come between the tap and the pop. The question makes that wait
  as long as the user takes. "Keep editing" on a shared question works:
  the reminder is dropped and the sheet is still there to pop (QA's
  test).
- Suggested fix, for the developer: pop only while the sheet is still
  open. For example, check `ModalRoute.of(context)`'s `isCurrent`, or
  close the sheet first and then select, as "Add property" does. Then
  commit the two tests. D44's "check after every wait" applies to
  this sheet too, but its scan covers only the Map tab's screens and
  sheets.

**D05-6 (S05-20, minor): a same-property reminder loses a "Move"'s drag
unasked.**

- Steps: "Move" on Feeder 4, drag it, let go: "Move Feeder 4 here?"
  shows. Tap a reminder whose route is Home for the same property.
- Expected (AC4): nothing is asked, and on return "Move" is there as
  left, with the point where it was dragged (the box may close).
- Actual: nothing is asked and Home shows. Back on the Map tab, "Move"
  is there, but the point is back where it was stored. `closeRootPopups`
  closes the box with null, which `_confirmMove` reads as "Cancel"
  (`_movedTo = null`). Save's box over a shape edit, in the same case,
  goes back to the edit with its moves.
- Test: "QA S05-20 AC4 (round 9, as built, D05-6)" in
  `tool_discard_test.dart` pins today's behavior; its fix deletes it.
- Before S05-20 it was the same, so this is not a regression. A fix
  could tell a box closed by the reminder from one the user canceled,
  for example by giving "Cancel" its own answer and keeping the drag on
  null. The other choice is for the analyst to write that exception into
  AC4.

### Observations (round 9; not defects)

47. **A link that changes no view, opened while a tool runs, moves the
    camera and opens no sheet** (S05-20 change 4, S03-10 AC9; low, for
    the analyst).
    - An entry's "Location on map" with no date (or whose date opens
      the view shown), tapped on another tab during a drawing with a
      point, asks nothing. The drawing goes on, the camera moves to the
      feature, and no sheet opens (`_openFeature` returns while a tool
      runs).
    - Before S05-20 the link remounted the map: the drawing was dropped
      unasked and the sheet opened. Now nothing is lost, but the link
      does only half of S03-10 AC9.
    - The choices are: ask AC1's question so the sheet can open, or leave
      the camera where it was. QA's "(as built, observation 47)" test
      pins it.
48. **`go` to a route outside the shell isn't reachable with a tool
    running** (the developer's reading 6; no change).
    - Every `go` in `lib/` to a route outside the shell is in a branch
      taken only when the screen can't pop, that is, when it was itself
      opened with `go`. These are the chore editor, the plan wizard's
      leave, the entry form's `_close`, and the feature form's `mapOf`
      (a shell route).
    - Only a cold start (a notification) or a test opens one that way,
      and then there is no shell and so no tool.
    - Reminders push their routes, and the Home route is in the shell.
      The other `go`s with the shell up (the entry screen's to Entries
      and a Map link, a restore's to Properties) are to shell routes,
      which keep the Map branch. A user can't lose a tool this way.
49. **"Keep editing" on a link for another property lands on Home**
    (S05-20 AC2; trivial).
    - A Map link for Creek Place opened from the Entries tab ends in
      `leaveDroppedRoute`, which can't pop the tab's route and goes Home.
    - Home Ranch, the drawing and the Map tab are as they were, so AC2
      holds. The user just doesn't land back on the Entries tab, where
      they tapped, or on the Map tab.

### The owner's phone steps (round 9)

S05-20 has no `[manual]` criteria. The developer's phone check (draw a
line with a point, then pick another property on Home: the question names
the drawing and the property) is covered by the widget tests. D05-5's
release behavior (no page left) is worth one look on a phone once fixed:
repeat its steps and check that Home shows with its tabs.

### Review of the code against CLAUDE.md and the decisions (round 9)

| Rule | Finding |
| --- | --- |
| D43 (O55) | One registry for the tools, asked inside D25's function (`select`), whoever calls. Leaving a tab asks nothing, and the same property asks nothing. "Discard" ends the tool itself, and the view's changes go through one function. Every tool with unsaved work registers, one `ToolGuard` per map `State` |
| D25 as amended | A change of property still ends every tool (`didUpdateWidget`); one with unsaved work was asked first |
| D31 | The forms are asked first and the tools are `then`. `closeRootPopups` still runs after both answers. D05-5 is the one place where a closed popup's owner acts after the wait |
| D44 | The map's new waits take and check their token. The late-answer scan passes with a probe for the filter sheet's new wait. The switcher sheet in `core/widgets` isn't scanned (D05-5) |
| S05-19 | Registration by `State` (`initState`/`dispose`), not `build`; `_checkShapeGuard` is gone |
| S04-43 | The new dialog has its row and the guard passes |
| D10, layers | `ToolDiscardTexts` is pure Dart in `core/domain/map/`. `form_guards.dart` and `current_property.dart` stay in `core/app/`, and `notifications.dart` imports the selector from `core/app`. `layers_test.dart` passes |
| O34 | The new texts and names are in American English, and the spelling tests pass |
| NFR-15 | The question is about losing work, not a rule; nothing blocks a save |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | None found. `FormGuards.register` and `unregister` now serve only forms, and their docs say so |
| Obvious bugs | D05-5. The listener `_follow` keeps when the Map route goes from an id to none is harmless: it only sends Home if that property is deleted, as before. In `_confirmMove`, `_savingMove` isn't reset on the `!asked.still` return, but that run has ended through `_endMove`, which resets it |

### Sprint 5 (v0.5.0) status after round 9

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-20: **Failed QA** (round 9), D05-5 (major) and D05-6 (minor).
- S05-17: **Todo**, moved to the next release with L3.
- S05-25 (being built), S05-5, S05-10, S05-11, S05-14, S05-8 and S05-6:
  **Todo**. S05-10 needs S05-20.

**Open defects:** D05-5 (S05-20, major), D05-6 (S05-20, minor).

## Round 10: S05-25

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard de432e1`
("Merge QA Sprint 5 round 9 (S05-20) into sprint-05"). S05-25 is
`a6595fa` (the second parent of `82f4ab1`), built on `87e4a00`. `de432e1`
also has S05-20 and QA round 9. QA touched no file under `app/lib/`. A
developer was building S05-10 and fixing D05-5 and D05-6 on this machine
at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-25 The writes refuse what no screen offers, and the filter store's old "Show" goes | 4 | 4 | 0 | 0 | Done |

- Every criterion passes, with no defect. The four refusals and the
  library's order hold for a feature and for the boundary. QA checked
  them again around each new refusal (gone, then changed, then invalid).
- `showFeature` is gone, and nothing calls it. Its seven tests were
  rewritten against `showHiddenFeature`. Each keeps its arrangement and
  assertions. The four whose feeder or gate is on the 2026 map with no
  work there now expect S05-3 AC8's rule. Nothing the deleted file
  pinned is lost.
- `offerYearAdd` returns exactly what it did. QA checked it against its
  own code from `87e4a00` over 300 generated histories. No screen calls
  `addToYear` yet, and the map screen's `fix` is only ever about a drawn
  place, so no screen behaves differently.
- The developer's reading on AC4 is agreed: a matching add for a year
  that isn't past is still `invalid` (below).
- The three deleted "(as built)" tests (observation 32's, and both of
  observation 33's) each have a test with the same arrangement that
  asserts the opposite.
- **Observations 50 to 52** are new, all for the analyst or the
  architect. None needs the owner.

### Results of analyze and test (round 10)

Run from `app/` after `git reset --hard de432e1`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's two changed test files and the two docs |
| `flutter analyze` | No issues found! (before QA's tests, and again with them) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,087 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,185 passed, 12 skipped, 0 failed** (694 files: round 9's 695 less the deleted file). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 232 files, 3,138 passed, 7 skipped, 20:31:11 to 20:58:16 (27:05). Shard 2: 231 files, 3,073 passed, 1 skipped, 20:31:11 to 20:57:36 (26:25, beside shard 1). Shard 3: 231 files, 2,974 passed, 4 skipped, 20:57:50 to 21:19:02 (21:12, alone). 74:42 of shard time, with the other developer's runs on the machine (load average near 12); no shard hung. Without QA's 6 tests that is 9,179: round 9's 9,175, plus S05-25's six new tests and the split test, less the three deleted. The 12 skipped are the test host's (`TZ=America/Chicago` or `SEED_MAP_BACKUP`). The AC1 files were also run alone with the expanded reporter (35 passed), and the rewritten round 6 test by name |

Logs are in the session's scratchpad:

- `qa-s05-round10-shard1.log` to `-shard3.log`, with `-shardk-files.txt`
  for each shard's file list and `.start` and `.end` for its times (Unix
  seconds);
- `qa-s05-round10-setup.log` and `qa-s05-round10-analyze.log`;
- `qa-s05-round10-ac1-files.log` (the AC1 files alone, 35 passed).

QA added 6 tests, all run, none skipped, all formatted, filed by unit
(T1):

- `test/core/data/place_writes_qa_test.dart`, the writes' QA file, in
  `group('QA S05-25 (round 10): the writes refuse what no screen
  offers')` (4):
  - **AC2:** "Fix position" on a "not there" row *between* two places
    (the developer's is the last row), for a feature and for the
    boundary, also with a shape of the wrong kind: `invalid`, nothing
    written. Stale dates are `changed`, an id with no live row is
    `gone`, and a deleted feature or property is `gone`. The places on
    either side are still fixed, and the gap stays.
  - **AC3:** "Change date" on a replaced row is `changed` with stale
    dates and `gone` for a deleted feature. It is `invalid`, writing
    nothing, for a replaced "not there" row (with a date and without),
    a future date, the row's own date, and "It wasn't there yet" (with
    a view). A *boundary* row that became replaced after its box opened
    is refused with 2023, 2021 and no date (the developer's case is a
    feature), and "Remove this change" on it still removes it.
  - **AC3 (observation 27):** "Change date" on the row that counts, with
    *two* rows it replaced, moves both for a feature and for the
    boundary. They stay replaced, and each is still refused a date.
  - **AC4:** on a property whose boundary was removed in 2020,
    `yearAddOn` gives "from Jan 1" for 2023 and 2026 alike. The add the
    rows give for 2026 or 2027 is `invalid` (not a past year). Any other
    add (no date, another year's Jan 1, Jan 2) is `changed`, on 2026 and
    on 2023. On a property whose 2026 has a boundary, any add for 2026
    is `changed`. A deleted property is `gone` even with a matching add,
    a past year and a good shape. Nothing is written.
- `test/core/domain/map/placement_changes_qa_test.dart`, the domain QA
  file, in `group('QA S05-25 (round 10): …')` (2):
  - **AC2:** over 300 generated histories with "not there" rows and
    shapes this version can't read, every place is offered "Fix
    position" on today's map, the current year, a past year and a date
    exactly when `isDrawn`. `offerFor` agrees, an offer has no limits,
    and a refusal has no `WhyNotOffered`. Over 500 drawn and over 200
    undrawn cases are checked.
  - **AC4:** over 300 generated boundary histories (one in ten empty),
    with today on Dec 5 or Dec 31, 2026, Jan 1, 2027 or local times
    either side of midnight, and views of today, a date and every year
    from 2007 to 2028, `offerYearAdd` equals a copy of its code from
    `87e4a00`. `yearAddOn` equals it on every past year.
  - The file's oracle for design 6.3's table (`_expectedOffer`) now
    offers a fix only for a place with a shape, with a dated note. Every
    place its generated views show has one, so the cases it checks are
    the same.

### S05-25 The writes refuse what no screen offers, and the filter store's old "Show" goes

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Read: `MapFilterStore.showFeature` is gone with its import. `grep` finds no call in `lib/` or `test/`, only comments in the past tense. `show_hidden_feature_test.dart` "S04-31 AC4, S04-38 AC3: showHiddenFeature saves the changed filter" (6) and `show_hidden_feature_round6_qa_test.dart` "QA S04-31 AC4 (D6)" (1), each compared with its old test (below). S05-3 AC2's group stays in `map_filter_store_test.dart`, and `map_filter_test.dart` (S05-2 AC9) is untouched. All pass in the shards | PASS |
| 2 | `placement_changes_test.dart` "S05-25 AC2" (2): a readable place is offered in four views; a "not there" row and an unreadable shape aren't, with no line. `place_writes_test.dart` "S05-25 AC2": `fix` is `invalid` for both kinds of row, for a feature and the boundary, `changed` when stale, and a readable place off today's map is fixed. QA: the gap row, the order, the generated histories (above). Read: `offerFix` is `q.shown.isDrawn ? Offered() : NotOffered()`. `fix` runs `c.offered(PlaceAnswer.fix, MapShown.today)` inside `change()`, after gone and changed. The boundary inherits `fix` (no override). `offerFix` reads no view, so the offer is the same in every view, as S05-13 AC1 says | PASS |
| 3 | `place_writes_test.dart` "S05-25 AC3": `setDate` with no view on a replaced row is `invalid` with 2023, 2025 and no date, for a feature and the boundary. It is also `invalid` for a row that became replaced after its box opened (its `ShownDates` still match), the row that counts takes its replaced row along, and `remove` on a replaced row works. The renamed "S05-9 AC4, S05-25 AC3" test. QA's split observation 31 test, rollback test and the two stored-row checks (below). QA: the order, a replaced "not there" row, the boundary's flip, two replaced rows. Read: the check is `c.shownPlace == null` inside `change()`'s `rowsAfter`, after gone and changed; `applyDate` is unchanged; `remove` is unchanged | PASS |
| 4 | `place_writes_test.dart` "S05-25 AC4": a stale add is `changed` with a bow tie, a year that isn't past, both or neither. A fresh add with a bow tie, or 2026 or 2027 on a property with no boundary, is `invalid`. A deleted property is `gone`, and the fresh add is written. `placement_changes_test.dart` "S05-25 AC4". QA: the removed boundary, the current year with a boundary, `gone` with a matching add, `offerYearAdd` against its old code. Read: `addToYear` compares `yearAddOn(c.history, year)` with `shown` first, then `checkShape`, then the year | PASS |

**AC1: the seven rewritten tests.** Each was compared with its old test
at `87e4a00`.

| Old test | New test | Same arrangement and assertions? | Expectation |
| --- | --- | --- | --- |
| `map_filter_store_test.dart` S04-31 AC4: year set, activity and type shown, rest kept; another property's own | "S04-31 AC4, S05-3 AC8: with a year set and no work in it, …" | Yes: the same filters, property B's filter, `load`, `watch().first` (now in `runAsync`), the stored text. `expect(shown, …)` became `isTrue` plus `load`, since `showHiddenFeature` returns a `bool` | 2026 kept, switch off (was "Any year") |
| S04-31 AC4: no year set | "S04-31 AC4: with no year set, …" | Yes | Unchanged |
| S04-31 AC4: starts from the filter saved now | "S04-31 AC4, S05-3 AC8: it starts from …" | Yes. The older copy has no gate hidden, so the result still tells the two apart | 2026 kept, switch off (was "Any year") |
| `map_filter_store_show_year_test.dart` S04-38 AC3: 2026 work given | "S04-38 AC3: with 2026 work given, …" | Yes, with `keyFor` and the stored text | Unchanged |
| S04-38 AC3: no work that year | "S04-38 AC3, S05-3 AC8: with no work that year given, …" | Yes (the stored text) | 2026 kept, switch off (was "Any year") |
| S04-38 AC3: the year saved at the tap, against the years at the tap | "S04-38 AC3: the year is the one saved at the tap, …" | Yes. Under S05-3's rule it still fails if either the older copy (2026, no work: the switch would go off) or no years (2025 with no work: the switch would go off) were used | Unchanged |
| `show_hidden_feature_round6_qa_test.dart` "QA S04-31 AC4 (D6)" | The same name, now a `testWidgets` | Yes: the key, the prefix, the stored text with "No activity" | 2026 kept, switch off (was "Any year") |

- What S04-31 AC4 protected (the filter saved now is read, the activity
  and type are shown again, the rest is kept, the property's own key)
  and what S04-38 AC3 protected (the years given at the tap, the key
  and JSON names, another property's filter) are all still asserted.
  Only the year rule changed, and only as S05-3 AC8 and design 6.3's
  table say.
- None of the seven had a twin: no `showHiddenFeature` or `showingInView`
  test saves another property's filter or checks the stored text. So
  rewriting rather than removing them was right.
- Nothing pinned by the deleted file is lost. All three of its tests are
  in the group, with `keyFor`, the stored text and property B.
- `MapFilter.showing` now has no caller in `lib/` (observation 50).

**AC4: the developer's reading.** Agreed.

- Comparing `offerYearAdd` itself first, as the AC words it, makes the
  year check dead. On a year that isn't past `offerYearAdd` gives null,
  which never equals a `YearAdd`, so every such call would be `changed`.
- Comparing its rows (`yearAddOn`) keeps the AC's intent: a stale box
  is `changed` whatever else is wrong. An add that matches but asks for
  a year that isn't past is a request no screen makes, which D45 calls
  `invalid`, as S05-9 does for an answer not offered.
- On every past year the two functions agree (QA's generated test), and
  every box is on a past year. So the reading changes nothing a screen
  sends. The AC's words could name `yearAddOn` (observation 51).

**The new helper, `test/support/widget_ref_scope.dart`.** Sound.

- `pumpRefScope` pumps a `ProviderScope` with a `Consumer`, keeps its
  `WidgetRef`, and runs `watch` in its build, so the `autoDispose`
  years provider stays alive and loaded, as on the map. A second
  `pump` lets `Stream.value` deliver. The group's `scope` checks the
  years have loaded before each test goes on.
- It does no `runAsync` itself. Only `store.watch(...).first` runs in
  `tester.runAsync`, because drift's query stream doesn't emit in fake
  time (the hang the developer hit). `load`, `save` and
  `showHiddenFeature` complete in fake time. The databases are
  `newTestDatabase()`'s, closed with a timeout in `addTearDown`.
- All 7 tests pass, with no hang: the group's 6 in shard 1 and the
  round 6 test in shard 3, and again alone. It imports only
  packages, no test file (T2).

### T1 to T3 for the new and changed test files (round 10)

- **T1.**
  - The rewritten "Show" tests are in `show_hidden_feature_test.dart`,
    the file of `showHiddenFeature` (`features/map/map_data.dart`). The
    round 6 QA file is named for a round, but S05-25 didn't rewrite
    `showHiddenFeature`, so it doesn't move (merge on touch).
  - The writes' tests are in `place_writes_test.dart` and
    `place_writes_qa_test.dart`, `addToYear`'s with them, as before.
    The domain tests are in `placement_changes_test.dart`.
  - QA's tests are groups in `place_writes_qa_test.dart` and
    `placement_changes_qa_test.dart`, with the round in their names. No
    new file.
  - `map_filter_store_show_year_test.dart` held only tests of the gone
    function, so deleting it follows T1.
- **T2.** The new helper is in `test/support/`. No new or changed file
  imports a test file. The round 6 file's imports of
  `feature_sheet_test.dart`, `map_filters_test.dart` and
  `show_hidden_feature_test.dart`, and `show_hidden_feature_test.dart`'s
  of `add_point_test.dart`, `feature_sheet_test.dart` and
  `map_filters_test.dart`, are on S05-23's allow-list from before.
  `test_imports_test.dart` passes in shard 2, and `layers_test.dart` in
  shard 3.
- **T3.**
  - Deleted, each replaced by a test of the opposite with the same
    arrangement:
    - observation 32's (a stale add with a bow tie, `invalid`) by
      `place_writes_test.dart` "S05-25 AC4"'s `stale('Stale')` with a
      bow tie (`changed`);
    - observation 33's "Fix position" on a "not there" row (`a`, then
      `down` from 2024) by "S05-25 AC2"'s `down` row (`invalid`,
      nothing written);
    - observation 33's "Change date" on a replaced row (`r` and `q` on
      2024, to 2023) by "S05-25 AC3"'s `older` and `newer` on 2024, to
      2023 (`invalid`).
  - Split: observation 31's first test. Its "Remove this change" half
    keeps "(as built, observation 31)" until the sync design pass. Its
    "Change date" half is "QA S05-9 AC2, S05-25 AC3 (observation 31)",
    without "(as built)", and expects the refusal, with nothing written
    and the rows as they were.
  - The stored-row checks: "setDate replaced" now expects a refusal for
    every case (`expected = null`). The floors count `setDate replaced
    refused` (over 5 for features, over 3 for the boundary) and pin
    `setDate replaced` at none. The rollback test pins the call refused,
    by the failing writes too.
  - The developer added no "(as built)" test, and neither did QA. That
    makes 49: round 9's 52 less these three.
  - **Those that remain, and why:** as in round 9. Observation 31's
    "Remove this change" half and observation 34's stay until the sync
    design pass. D05-6's goes with its fix, and observation 47's with
    the analyst's answer.

### Defects (round 10)

None.

### Observations (round 10; not defects)

50. **`MapFilter.showing` has no caller in `lib/`** (S05-25 AC1, the
    developer's note; low; for the analyst).
    - With `showFeature` gone, S04-38's `showing` is used only by tests.
      This is observation 39's staleness, one level down. `hidesByYear`
      is still used, by `visibleFeatures`.
    - Its tests are in four files, not the two the handoff names:
      `map_filter_show_test.dart` (S03-13 AC5, S04-31), `map_legend_test.dart`,
      `map_filter_show_year_test.dart` and
      `map_filter_show_year_round10_qa_test.dart`.
    - Removing it means moving any test with no twin onto
      `showingOverTime` or `showingInView`, as AC1 did one level up.
51. **AC4's words name `offerYearAdd`, but the comparison is its rows**
    (S05-25 AC4; trivial; for the analyst). The developer's reading is
    the only one that keeps the year check alive (above). The AC could
    read "the rows' add (`yearAddOn`) is compared first". No code change.
52. **"Fix position: always" in two places** (S05-25 AC2; trivial; for
    the architect and the next story that touches the file).
    - Design 6.3's table ("What a change may do") says "Fix position"
      is offered "Always". With S05-25 it is "for a place with a shape
      this version can read", which every place a view draws has (6.1's
      "Where it's been" table already gives no "Fix position" to a
      "not there" row or an unreadable one).
    - `placement_changes_test.dart`'s "S05-13 AC1: "Fix position" is
      always offered, with no date" is true of its place, which has a
      shape. The developer kept the name (the triage's reading 1).
      Adding "for a place with a shape" would match `offerFix`'s doc.

The developer also noted that `map_data.dart`'s comment and
`late_answer_scan_test.dart`'s reason still say "as
`MapFilterStore.showFeature` did". That is in the past tense and stays
true, so it is not an observation.

### The owner's phone steps (round 10)

None. S05-25 has no screen, no text and no `[manual]` criterion.

### Review of the code against CLAUDE.md and the decisions (round 10)

| Rule | Finding |
| --- | --- |
| D45 and the library's order | Each new refusal runs inside `change()`'s `rowsAfter`, after `gone` (parent, then row) and `changed` (D40). `addToYear` compares before it validates. Every refusal is `WriteRefused`, and nothing is written (the snapshots) |
| D40 | A fix never starts from a place the map doesn't draw. A replaced row, which shows no dates of its own, takes no date. "Change date" on the row that counts still names its replaced rows' days (observation 27) |
| D16 | A shape this version can't read is never fixed, and its stored text is left as it is |
| D11 | `storeFromAnotherPhone` is unchanged and skips the new checks, as before |
| Design 6.1 and 6.3 | The writes now refuse what 6.1's "Where it's been" gives no button. 6.3's "Always" is observation 52 |
| `core/domain/` purity | `yearAddOn` is pure, with no clock read. `offerYearAdd` still takes today |
| D10, layers | No new import across layers. `property_repository.dart` dropped its `map_shown.dart` import, and `map_filter_store.dart` its `map_feature.dart` import. `layers_test.dart` passes |
| O34 | Comments and test names are in American English, and the spelling tests pass |
| NFR-15 | These are validations of a write no screen sends, not rules shown to the user, and no save a screen offers is blocked |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | `MapFilter.showing` (observation 50). `PlaceChange.offered` is used by `fix` and `checkAnswer`. No other |
| Obvious bugs | None found. `fix` checks the shape before the offer, so a bad shape on a "not there" row is `invalid` either way. The map screen's `fix` is asked about `_questionFor`'s place, which a view draws (a "Move" needs a point and "Edit shape" a readable shape on today's map), so it can't reach the new refusal |

### Sprint 5 (v0.5.0) status after round 10

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Failed QA** (round 9), D05-5 (major) and D05-6 (minor),
  being fixed.
- S05-17: **Todo**, moved to the next release with L3.
- S05-5, S05-10 (being built), S05-11, S05-14, S05-8 and S05-6:
  **Todo**. S05-8 and S05-6 can now call S05-25's writes.

**Open defects:** D05-5 (S05-20, major), D05-6 (S05-20, minor).

## Round 11: S05-10 and the S05-20 retest

On 2026-12-06, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 2956973`
("Merge S05-10 and the D05-5, D05-6 fixes into sprint-05"). S05-10 and
the two fixes are `da03020`, built on `de432e1` (QA round 9's merge, with
round 10's work). QA touched no file under `app/lib/`. QA's run of the
D05-5 tests on the old code used a `git archive` of `de432e1`'s `app/` in
the scratchpad. The analyst was editing the sprint file through the main
session at the same time; no developer was running.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-10 Fixing a past year's map: "Move" and "Edit shape" | 12 | 11 | 0 | 1 (AC11) | Done (AC11 a phone check) |
| S05-20 Map tools and a change of property (retest) | 10 | 10 | 0 | 0 | Done |

- **S05-10 passes.** On a past year and on a date, "Move" and "Edit
  shape" are on. On a past year the box is "Change the 2023 map?", with
  "It moved later" first, then "Fix position", then the lines that say
  why. Its dates and maps come from S05-13's `changedDates` and
  `MapYears` for the place the view shows. The writes go through
  `places.movedLater(…, view:)` or `places.fix`. AC11 is left as a phone
  check, with QA's widget check at 2.0x text in support.
- **D05-5 is fixed.** QA's two round 9 tests fail on `de432e1` with
  go_router's "popped the last page" assertion and pass on `2956973`.
- **D05-6 is fixed.** "Move Feeder 4 here?" and the past year's box both
  keep the drag when a reminder closes them, and put the point back for
  "Cancel", Back and a tap outside. The "(as built, D05-6)" test is gone.
- **S05-20 is Done**: both of its defects are fixed, and its other
  criteria still pass.
- No defect. **Observations 53 and 54** are new, for the architect. None
  needs the owner.

### Results of analyze and test (round 11)

Run from `app/` after `git reset --hard 2956973`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's three changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,089 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,260 passed, 12 skipped, 0 failed** (696 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 232 files, 3,223 passed, 8 skipped, 21:50:02 to 22:09:09 (19:07). Shard 2: 232 files, 3,108 passed, 2 skipped, 21:50:02 to 22:07:37 (17:35, beside shard 1). Shard 3: 232 files, 2,929 passed, 2 skipped, 22:09:22 to 22:24:05 (14:43, alone). 51:25 of shard time; no shard hung. That is the handoff's 9,242, plus round 10's 6 QA tests (merged into `2956973`; the developer's tree was on `de432e1`), plus QA's 12. QA's 12 tests are in the counts (shard 1: 2, shard 2: 2, shard 3: 8). The 12 skipped are the test host's (`TZ=America/Chicago` or `SEED_MAP_BACKUP`). QA's 8 widget tests also passed in `TZ=America/Chicago`, and `map_fixes_test.dart` alone (53 passed). The shards' only warnings are drift's "database class created multiple times", from older files |

Logs are in the session's scratchpad:

- `qa-s05-round11-shard1.log` to `-shard3.log`, with `-shardk-files.txt`
  for each shard's file list and `.start` and `.end` for its times (Unix
  seconds);
- `qa-s05-round11-setup.log` and `qa-s05-round11-analyze.log`;
- `qa-s05-round11-d05-5-old.log` (the switcher's file on `de432e1`: all
  three fail, the third only because the first two leave the binding
  broken), `qa-s05-round11-d05-5-old-first.log` and `-old-second.log`
  (each repro alone, failing with the assertion) and
  `qa-s05-round11-d05-5-old-alone.log` (the third alone, passing);
- `qa-s05-round11-switcher.log` (the switcher's file on `2956973`, 5
  passed), `qa-s05-round11-fixes-file.log` (`map_fixes_test.dart`, 53
  passed) and `qa-s05-round11-fixes-qa-chicago.log` (QA's 8 in
  `TZ=America/Chicago`).

QA added 12 tests, all run, none skipped, all formatted, filed by unit
(T1):

- `test/features/map/map_fixes_test.dart`, S05-10's file, in
  `group('QA S05-10 (round 11)')` (8), with the file's `FixRanch` and
  helpers:
  - **D05-6 on the past year's box:** "Cancel", Back and a tap outside
    "Change the 2023 map?" put the point back and keep moving, with
    nothing left to ask. A reminder for Home Ranch itself closes it with
    nothing asked; back on the Map tab the 2023 map shows "Move" with the
    drag, still unsaved, and letting go asks the same box again, whose "It
    moved later" writes.
  - **The Save box and the same reminder:** the edit is there with its
    moves, and Save asks again (S05-4 AC7 for these boxes).
  - **The 2024 map** (a place from Mar 3, 2024 until today): "This
    changes where Feeder 4 was from Mar 3, 2024 until today. Today's map
    changes too.", "Maps that change: 2024 to 2026, and today's.", and "It
    moved later" from Jan 1, 2025 with "Maps that change: 2024." Written,
    it changes only 2024: 2025, today's map and the derived column keep
    the old place, and the message says "until Dec 31, 2024".
  - **The 2021 map** (the first place, from the beginning to Jun 13,
    2022): "up to Jun 13, 2022", "Maps that change: 2021 and earlier.",
    and "Change date" from Jan 1, 2022 to Jun 13, 2022.
  - **"Change date" on the place's last day** (Mar 2, 2024, typed in the
    picker): "It moved later" leaves the old place for that one day, the
    message says "until Mar 1, 2024", and 2024's map and today's are
    unchanged.
  - **The visit card's button during a dragged "Move"** asks first, and
    "Keep editing" keeps the visit and the drag (the developer's test
    covers "Edit shape").
  - **AC11's support:** on a 360 x 640 dp phone at 2.0x text, with a
    60-character name, the box scrolls with no overflow, and "Change
    date", "Fix position", "Cancel" and "It moved later" can each be
    scrolled to and hit at their center.
- `test/core/domain/map/placement_changes_qa_test.dart`, the domain QA
  file, in `group('QA S05-10 (round 11): AC12\'s line')` (2):
  - Over 400 generated histories with many Jan 1 dates, on every past
    year, today's map, the current year and a date: the three answers
    give AC12's reason exactly when the place shown is followed by a
    place (not "not there") from Jan 1 after the year shown; "It wasn't
    there yet" gives its own reason instead when the place isn't the
    first; the lines hold AC12's once, before the closing line. Over 50
    cases with the line and over 1,000 without are checked.
  - A feeder removed on Jan 1, 2024 keeps the removal's three lines on
    the 2023 map, not AC12's; one that moved on Jan 2, 2024 or on Jan 1,
    2025 is offered "It moved later" (to the day before the move) with
    no line.
- `test/core/widgets/property_switcher_sheet_test.dart`, the switcher's
  file, in `group('QA S05-20 (round 11): the D05-5 retest')` (2), with the
  file's `_Ranch`:
  - The picker chooses Creek Place and a reminder for a third property
    (Mesa Tract) shares the question. "Discard": nothing is popped, the
    reminder's property is current and Home shows it with its tabs, and
    the drawing has ended.
  - "Keep editing" on the picker's question alone closes the sheet once,
    keeps Home Ranch and the drawing, and pops nothing else.

### S05-10 Fixing a past year's map: "Move" and "Edit shape"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_fixes_test.dart` S05-10 AC1 (4): on the 2023 map the drag's box is titled "Change the 2023 map?", shows the coordinates, offers "Fix position" with the sentence and maps line for each of 6.11's four cases (Feeder 4: both dates; Feeder 5: a first day until today, with "Today's map changes too."; Feeder 6: up to a last day; Feeder 7: the only place), and has no "It moved". `change_box_test.dart` "S05-10" (the title, the box for each view). QA: the 2024 map's and the 2021 map's boxes. Read: `MovePointDialog` titles itself with `changeBoxTitle`, and `ChangeAnswers._fixLines` uses `changedDates(q, fix)` and `mapsThatChangeLine(dates.maps)` for the question `_questionFor` builds from the view's place. Reading 1 agreed: the title is what says the year is being changed | PASS |
| 2 | S05-10 AC2 (4): "It moved later" comes first, with its line, the sentence ending "From Jan 1, 2024 nothing changes.", its maps and "Change date". The picker runs from Jan 1, 2024 to the place's last day (or today), with the helper. The lines follow the date chosen, and the write takes it. For a place removed on Jun 2, 2023 there is no "It moved later", but the removal's line and then the closing line. QA: "Change date" on the place's last day; the 2021 map's limits. Read: `_datedOffer` is `offerMovedLater` on a past year, and `_date` starts at its default | PASS |
| 3 | S05-10 AC3: after "It moved later", the 2023 and 2022 maps show the new place. 2024, 2021, today's map and the derived column are unchanged. Dec 31, 2023 shows the new place and Jan 1, 2024 the old. QA: the same on the 2024 map (2025, today's and the derived column unchanged). Read: `_writePlace` calls `places.movedLater(featureId, shown, date:, shape:, view: question.view)` | PASS |
| 4 | S05-10 AC4: after "Fix position", checked day by day from 2020 to today, exactly the named dates show the new place, and the year maps follow. Read: `places.fix(featureId, shown, shape)` | PASS |
| 5 | S05-10 AC5: Feeder 9, moved on Jun 14, 2023. The 2023 box names "from Jun 14, 2023 until today", and the fix writes that later place | PASS |
| 6 | S05-10 AC6 (3): Save with a changed shape asks "Change the 2023 map?" with "It changed later" or "Fix the outline", with "the shape of Food plot 2" in each sentence, and nothing is written while it shows. "It changed later" writes up to Dec 31, 2023. An unchanged shape asks nothing. Read: `_saveEdit` asks when `changeBoxFor(question) != ChangeBox.plain`, which a past year never is | PASS |
| 7 | S05-10 AC7 (4): the four messages; the year card and the saved year kept; the camera's moves unchanged; today's map says nothing more. QA: "until Dec 31, 2024" and "until Mar 1, 2024". Read: `_announceChange` runs after the write and its token check, with the question taken before the box opened. `changeSavedMessage` is null on today's map | PASS |
| 8 | S05-10 AC8 (6): a visit's "Move" and "Edit shape" ask "Fix position" or "Fix the outline" alone, under the tool's own title, with the dates and maps. Once saved, the visit and the camera stay, and the message names the dates. Started for a fix ("Where it's been", pumped at the dialog level), on today's map, the 2023 map and a date. Read: `changeBoxFor` returns `fixOnly` for a date and for `fixOnly`, and the title is "Change the 2023 map?" only on a past year. S05-6 passes `fixOnly` (reading 5) | PASS |
| 9 | S05-10 AC9 (15): the four guard rows. Every button of both past-year boxes is at least 48 dp. Another property under the box, or under "Change date"'s picker, writes nothing; so does a view changed under the box. A reminder for Creek Place over each box asks S05-20's question, and "Discard" writes nothing. "Cancel" on the Save box goes back to the edit, and Save is off only while the write runs. While "It moved later" or "It changed later" writes, nothing is unsaved (S05-20 AC5). The year card's "Show today" with a dragged "Move" ("Keep editing" and "Discard") and with a changed edit; the visit card's button with an edit. QA: "Cancel", Back, a tap outside and a same-property reminder on the past year's boxes (D05-6); the visit card with a "Move". S04-43's scan and guard pass in the shards. Read: below | PASS |
| 10 | S05-10 AC10 (4): "It moved later" and "Fix the outline" are refused when the rows changed under the box ("The point couldn't be moved.", "The shape couldn't be saved."). Nothing changes, the tool goes on with its drag or moves, and the next box names the stored dates. A date's "Fix position" is refused with an `Exception` and with a `WriteRefused`. Read: the write names `ShownDates.of(question.shown)` from before the box | PASS |
| 11 | `[manual]`, on a phone. QA's widget check at 2.0x text on 360 x 640 dp (above) supports it but doesn't replace it. The developer's steps are sound (below) | Needs device |
| 12 | `placement_changes_test.dart` "S05-10 AC12" (5); `placement_texts_test.dart` (+3, and the changed S05-13 AC3 test); QA's changed reading-3 test in `placement_changes_qa_test.dart`; `map_fixes_test.dart` S05-10 AC12 (a point and an area: the line, then the closing line once). QA: the generated test, and the Jan 1 removal, Jan 2 and Jan 1, 2025 cases. Read: `_endsInTheYear` gives the line only when `nextDay` is Jan 1 after the year and the next row isn't "not there" | PASS |

**What the brief asked to check.**

- **"Move" and "Edit shape" on a past year and a date.** `_openFeature`
  no longer stops at `_toolsOff`, and the sheet's two buttons no longer
  take `changeable`. `_toolsOff` still gates "Add" (`_openAddSheet`,
  `_onLongPress`, and the "Add" button through `MapView.changeable`) and
  the boundary's tools. The sheet's "Delete" still takes `changeable`.
  S05-3 AC7's and S05-12 AC5's "Add" tests are unchanged and pass.
- **The box's order.** In `ChangeAnswers._pastYear`, "It moved later"
  (filled) comes first, with its line, sentence, maps, "Change date" and
  advice. After 24 dp comes "Fix position" (outlined) with its sentence
  and maps, then the fix's advice, then `_whyNotLines` (the reason, and
  the closing line once). When "It moved later" isn't offered, "Fix
  position" is filled and the lines follow it.
- **The dates and maps the box names.** The box calls S05-13's
  `changedDates` and `mapsThatChangeLine` directly, on the question
  `_questionFor` takes from `mapShownFeaturesProvider` for the view.
  - Round 4's generated test already checks `changedDates` and
    `MapYears` against a reading of the rows that doesn't use them, day
    by day and year by year, for every answer including "It moved
    later".
  - QA's 2021, 2023 and 2024 boxes and AC4's day-by-day test check that
    the place asked about is the view's.
- **The writes.** `_writePlace` sends `PlaceAnswer.movedLater` with a
  date to `places.movedLater(…, view: question.view)`, and the fix (and
  the plain case) to `places.fix`. With no question it throws a
  `StateError`, which `writeSucceeded` reads as a refusal.
- **A refusal** shows the tool's one message ("The point couldn't be
  moved." or "The shape couldn't be saved.") and keeps the drag or the
  moves: `_confirmMove` and `_saveEdit` return before `_cancelMove` or
  `_endEdit` (AC10's tests).
- **D40.** `_questionFor` runs before `showDialog` in both functions. The
  write and the message use that question, not one read again.
- **The token.** `ask(run:)` is taken before the box. `asked.still` is
  checked after the box and after the write in both functions, and the
  message comes after that. "Change date" in the box takes the sheet's
  token (its route). The late-answer scan passes with no new exemption.
- **`_savingMove` and `_savingShape`.** Each is set before the write and
  reset on a failed write and by `_endMove` or `_endEdit`.
  `_unsavedToolTitle` reads both (the edit's through `_shapeChanged`), so
  a reminder asks nothing while either write runs (S05-20 AC5; the
  developer's two tests).
- **AC12's line** shows only for a next place from exactly Jan 1 after
  the year (QA's generated test and its neighbors).
- **The year card's "Show today" and the visit card's button** go
  through `_saveFilterAsking` and `_setVisitAsking`, both through
  `_askBeforeView`. Tested for a "Move" and an edit on 2023, and on a
  visit for an edit (the developer's) and a "Move" (QA's).
- **"This map can't be changed yet."** shows when `!changeable &&
  !hasPlaceTools`: only for a feature with neither "Move" (a point) nor
  "Edit shape" (`canEditShape`). Tested with an area of two parts.
- **The four guard rows** name the past year's two boxes and the date's
  two. They share the keys of the `showDialog` calls in `_confirmMove`
  and `_saveEdit` (reading 7).
  - S04-43's scan checks only that every surface it finds has a key on
    the list, and that every key on the list is found. Shared keys are
    allowed.
  - The guard opens no row that has `clearBy: showDialogSafeArea` and no
    `open`.
  - The names are unique (QA's S04-43 test looks rows up by name).
  - `system_bar_scan_test.dart` and both guard files pass in the shards.
- **The changed tests.** Each has a dated note naming S05-10 and what the
  test was, and still checks its story:
  - `year_map_test.dart` S05-3 AC7: "Delete" is off and "Log work here"
    works, as before; now "Move" is on, with no "can't be changed" line.
    Its check that the line is above "Log work here" went with the line.
    The "Edit shape" test now expects it on.
  - `map_on_date_test.dart` S05-12 AC5: the same during a visit, now also
    checking "Delete" off for the second feeder.
  - `placement_texts_test.dart` S05-13 AC3 and QA's
    `placement_changes_qa_test.dart` reading-3 test: the Jan 1 move now
    gives AC12's line once, then the closing line (for an area too). The
    offers are still asserted as before.
  - `tool_discard_test.dart` (D05-6, below).
- **AC11's phone steps** are sound:
  - a small phone at the largest text size;
  - a feeder that moved later, and a food plot whose outline changed
    later;
  - an earlier year in "Filters", with each of "It moved later",
    "Change date", "Fix position" and "Cancel" reached once;
  - then "Edit shape" and Save, and "Move" on a visit.

  QA would add one thing: note whether the title and every line show in
  full, not cut off.

**The developer's readings 1 to 8.** Agreed.

- Reading 3 (no line for a place that ends in the year without a removal
  or a Jan 1 move) can only come from stored dates that aren't real
  dates (D16). QA's generated test finds no other case.
- Reading 6 (a write that ends under another property or view says
  nothing, except a failure) matches the token checks.

### S05-20 Map tools and a change of property (retest)

| AC | Evidence | Result |
| --- | --- | --- |
| 1, 2, 5 to 10 | As in round 9. The tests pass in the shards, and AC9 now also covers S05-10's tools through the year card and the visit card (above) | PASS |
| 3 | Round 9's tests, and D05-5's first repro: Home's picker and a reminder for Creek Place share the question; after "Discard", Creek Place is current, Home shows with its tabs, and there is no exception. QA: a reminder for a third property (after "Discard", the reminder's property is current and nothing is popped) | PASS |
| 4 | Round 9's tests. D05-5's second repro: a reminder for Home Ranch while the picker's question shows keeps Home Ranch and the drawing, with no exception. D05-6's two replacement tests. QA: the past year's boxes with a same-property reminder (the drag and the edit's moves kept) | PASS |

**D05-5: fixed.**

- `property_switcher_sheet.dart`: the row's `onTap` takes
  `ModalRoute.of(context)` before `await selectCurrentProperty(…)` and
  pops only when that route `isCurrent` (D44's check after the wait). A
  sheet closed meanwhile by `closeRootPopups` pops nothing.
- QA's two round 9 tests are committed in
  `test/core/widgets/property_switcher_sheet_test.dart`, the switcher's
  own file (T1), on a fixture of their own (`_Ranch`, T2), with QA's
  names kept: "QA S05-20 (round 9): Home's picker asks, …" and "QA S05-20
  AC4 (round 9): a reminder for Home Ranch itself …". Each now also checks
  that `takeException()` is null and that the `NavigationBar` shows.
- **On the old code.** QA copied this file into a `git archive` of
  `de432e1`'s `app/`.
  - Each repro, run alone, fails with go_router's "You have popped the
    last page off of the stack" assertion.
  - The developer's third test passes alone there, since it asks nothing.
  - On `2956973` all three pass, as do QA's two new ones.
- **Other late pops.** QA searched `lib/` for a pop or a `go` after an
  `await`, using a navigator or router taken before the wait or `context`
  after it:
  - The Map tab's are covered by the late-answer scan.
  - The Properties list goes Home (a `go`, not a pop) only when `select`
    returns true. QA's third-property test shows the reminder's route
    winning when both go on.
  - `OpensForProperty._select` leaves through `leaveDroppedRoute` after a
    `mounted` check. Read, not run: the Map route it wraps is a shell
    branch, so after a reminder's `go` to Home there is nothing to pop
    and it goes Home again, which is harmless.
  - Forms that pop after Save (`FormSession`) block a pushed reminder
    while they close (D05-1).
  - Two screens pop after a short local write with only a `mounted`
    check: Entry's "Delete" and the plan wizard's `_closeEdit`. No
    question sits between the wait and the pop (their confirmation is
    answered on top, before the write), so a person can't reach it. This
    is observation 54.
  - No other sheet or route pops after a user-length wait without the
    check.

**D05-6: fixed.**

- `move_point.dart`: `MovePointDialog` is wrapped in a `PopScope` with
  `canPop: false`, whose `onPopInvokedWithResult` pops with
  `MoveBoxClosed.canceled`.
  - Back and a tap outside (both `maybePop`) therefore close it as
    "Cancel" does.
  - "Cancel" itself (the plain box's, and
    `ChangeBoxCancel(result: MoveBoxClosed.canceled)`) gives the same.
  - `closeRootPopups` uses `popUntil`, whose `pop` ignores `PopScope`, so
    a reminder closes the box with null.
- `_confirmMove` puts the point back only for `MoveBoxClosed.canceled`.
  On null it keeps the drag. Save's box has no `PopScope`, so it closes
  with null either way and goes back to the edit with its moves, as
  before.
- The map's own `popUntil` (in `_openLink` and `didUpdateWidget`) also
  closes the box with null. After another property or a changed view the
  token is stale, so nothing is done. A link that changes no view can't
  be opened while the box shows, since the box is modal.
- `tool_discard_test.dart`: the "(as built, D05-6)" test is deleted (T3).
  - "S05-20 AC4 (D05-6): … the point where it was dragged, still unsaved"
    replaces it, with the same arrangement and the opposite expectation.
    It also lets go again and writes.
  - "S05-20 AC4 (D05-6): "Cancel", Back and a tap outside … still put the
    point back" pins the rest.
  - Both pass. QA's two past-year tests extend them to "Change the 2023
    map?".

### T1 to T3 for the new and changed test files (round 11)

- **T1.**
  - `map_fixes_test.dart` is new, named for what it tests (fixing a
    past year's or a date's map with "Move" and "Edit shape"), as
    `tool_discard_test.dart` is for the tools' question. Its tests carry
    S05-10's AC numbers.
  - `property_switcher_sheet_test.dart` is new: the switcher's own file.
  - The unit tests are in `change_box_test.dart`,
    `placement_changes_test.dart` and `placement_texts_test.dart`, the
    units' own files.
  - QA's tests are groups in `map_fixes_test.dart`,
    `placement_changes_qa_test.dart` and
    `property_switcher_sheet_test.dart`, with the round in their names. No
    file is named for a round.
- **T2.**
  - No new or changed file imports a test file:
    `map_fixes_test.dart` and `property_switcher_sheet_test.dart` import
    only from `test/support/`.
  - The switcher's fixture is its own because `tool_discard_test.dart`'s
    `Ranch` can't be imported.
  - `test_imports_test.dart` passes in shard 1.
- **T3.**
  - Neither the developer nor QA added an "(as built)" test.
  - D05-6's is deleted with its fix (above).
  - That makes 48: round 10's 49 less this one. QA's script, which reads
    each test's name, finds exactly one fewer than on `de432e1`: D05-6's.
  - **Those that remain, and why:** as in round 10. Observation 31's
    "Remove this change" half and observation 34's stay until the sync
    design pass. Observation 47's goes with the analyst's answer.

### Defects (round 11)

None.

### Observations (round 11; not defects)

53. **Design 6.11's "not offered" table misses AC12's row** (S05-10
    AC12; trivial; for the architect).
    - Its "It moved later" row says the place shown ends in the year
      "only … when the feature was removed that year".
    - S05-10 AC12 adds a move on Jan 1 after the year, with a line of its
      own. The sprint file's "Texts and labels" has that line
      (2026-12-06).
    - A removal on Jan 1 after the year is a third case. It keeps the
      removal's line.
    - 6.11 could add AC12's row and drop "only".
54. **Two screens outside the Map tab pop after a local write with only
    a `mounted` check** (D44, D05-5's pattern; low; for the architect).
    - Entry's "Delete" (`entry_screen.dart`, `_delete`) awaits
      `softDelete`, then calls `router.pop(deletion)`.
    - The plan wizard's `_closeEdit` awaits `discardEdit`, then calls
      `leaveToPlanScreen`, which pops.
    - If a reminder pushed a route during that write, the pop would take
      that route instead of the screen.
    - The write is local and short, and the confirmation before it is
      answered on top, so a person can't hit it. QA read this and didn't
      run it. D05-5 was the one place with a user-length wait.
    - D44's check and the late-answer scan cover only `features/map/`. A
      route check like D05-5's (`isCurrent`) would close the gap, if the
      architect wants D44 to hold app-wide.

### The owner's phone steps (round 11)

- **S05-10 AC11**, as the developer wrote it (S05-10's handoff), with
  one addition: note whether the box's title and every line show in
  full.
- **D05-5 on a phone** (round 9's step): with a drawing on the Map tab,
  choose another property on Home, then tap a reminder whose route is
  Home while the question shows. Home should show with its tabs.

### Review of the code against CLAUDE.md and the decisions (round 11)

| Rule | Finding |
| --- | --- |
| O50 | A past year's change always asks, in a box titled "Change the 2023 map?". No past-year change is the plain case |
| O54, Q201 | "It moved later" is offered first when the place runs past the year, with its date limits from `offerMovedLater` |
| D40 | The place and its dates are taken from the view before the box opens, and the write and the message name them. AC10's tests show a stale write refused |
| D43 | S05-10's tools register through the same `ToolGuard`. The year card and the visit card ask through `_askBeforeView` |
| D44 | Every new wait in the Map tab takes and checks its token, and the late-answer scan passes. The switcher sheet now checks its route after the wait (D05-5). The rest of the app is observation 54 |
| D31 | `closeRootPopups` closes the boxes with null. For a same-property reminder, the drag (D05-6) and the edit's moves are kept |
| Design 6.1, 6.11 | The texts match 6.1's table and 6.11, with AC12's line from the sprint file's "Texts and labels" (observation 53) |
| S04-43 | Four rows for the new boxes. The scan and the guard pass |
| `core/domain/` purity | `change_box.dart`, `placement_changes.dart` and `placement_texts.dart` read no clock and import nothing from outside `core/domain/`. `layers_test.dart` passes |
| D10, layers | `map_screen.dart` imports `FeatureSubject` from `core/domain`. No feature imports another |
| O34 | Texts, names and comments are in American English, and the spelling tests pass |
| NFR-15 | The boxes ask. Nothing blocks a save beyond the write's own refusals |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | `todaysChangeBox` is still used, by `changeBoxFor`. Nothing calls `changeSavedMessage` with `fixOnly: true` until S05-6 (reading 5). Nothing else |
| Obvious bugs | None found |

### Sprint 5 (v0.5.0) status after round 11

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-17: **Todo**, moved to the next release with L3.
- S05-5, S05-11, S05-14, S05-8 and S05-6: **Todo**.

**Open defects:** none.

## Round 12: S05-8

On 2026-12-06 and 2026-12-07, in its own git worktree, with Flutter
3.50.1 at `/opt/flutter` and no Android SDK, after `git reset --hard 991dfe6`
("Merge S05-8 (the boundary by date) into sprint-05"). S05-8 is
`ee1fc90`, built on `77f577b` (QA round 11's merge). QA touched no file
under `app/lib/`: QA's probe that took a token check out of the code was
refused by the session's permissions, so the checks were shown another
way (AC7, below). A developer building S05-5 was running tests on this
machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-8 The boundary by date | 9 | 6 | 3 (AC1, AC9: D05-7; AC2: D05-8) | 0 | Failed QA (D05-7, D05-8) |

- **Most of S05-8 is right.** The boxes ask what design 6.5's table asks,
  in the words of "Texts and labels". On a past year the boundary's tools
  are on, and on a date they stay off. "Logged on site" judges an entry
  against the boundary on its start date, on the Entry screen, in the
  form's photo fallback and in the viewer. The acreage is offered only
  for today's outline. Another property made current under a box writes
  nothing. The overview's point, "Place on map" and saved imagery still
  read today's boundary, and their files are unchanged.
- **D05-7 (minor).** A past year's "Add to the 2023 map?" on a property
  with no boundary row writes the boundary's first row with a new id,
  not the derived one (D36). The added date (AC9) then falls back to the
  day the property was added, so on the day the boundary was first drawn
  an edit on today's map asks, and "The property changed" is written.
- **D05-8 (major).** After "No boundary yet" or "It changed later" on a
  past year, "Remove it from every year" and a boundary drawn again on
  today's map restore the first row with the earlier date. The new
  outline is then off the earlier years' maps, and entries logged in
  those years lose "Logged on site". No answer stated that date (D40).
- **The developer's readings.** 1, 2, 3, 5 to 9 and 11 are agreed. 4 is a
  question for the analyst (observation 55). 10 is agreed for now, with
  a retest for S05-11 (observation 57).
- **Observations 55 to 59** are new: two questions for the analyst (55,
  56), a retest for S05-11 (57), a sprint-file heading QA restored (58),
  and texts and dead code (59). None needs the owner.

### Results of analyze and test (round 12)

Run from `app/` after `git reset --hard 991dfe6`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date (run after the shards). Afterward, only QA's two changed test files, its new one and the sprint file |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,095 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,333 passed, 12 skipped, 0 failed** (699 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 233 files, 2,956 passed, 2 skipped (20:22). Shard 2: 233 files, 3,354 passed, 8 skipped (19:23, beside shard 1). Shard 3: 233 files, 3,023 passed, 2 skipped (13:33, alone). That is the handoff's 9,321 plus QA's 12 (shard 1: 2; shard 3: 10). The 12 skipped are the test host's, as in round 11. No shard hung |

Logs are in the session's scratchpad:

- `qa-r12-shard1.log` to `qa-r12-shard3.log`;
- `qa-r12-focus.log`: before QA's tests, S05-8's files and the scans
  (the late-answer, write-refusal, system-bar, test-import, spelling and
  layers tests), 216 passed.

QA added 12 tests, all run, none skipped, all formatted, filed by unit
(T1):

- `test/core/data/place_writes_qa_test.dart`, the writes' QA file, in
  `group('QA S05-8 (round 12): the boundary\'s first row and its added
  date')` (6):
  - **D05-7 (as built):** "Add to the 2023 map?" on a property added in
    2009 with no boundary: the row written was created today but its id
    isn't `firstBoundaryId`; `boundaryAddedOn` gives Jan 1, 2009; "The
    property changed" from today is written the same day.
  - **D05-8 (as built), two ways:** the first row dated by "No boundary
    yet" (Jan 1, 2024 on the 2023 map), and by "It changed later" (the
    first row takes Jan 1, 2024, the new row the beginning). Each time,
    "Remove it from every year", then `setBoundary` on today's map: the
    first row comes back from Jan 1, 2024 and the 2023 map has no
    boundary.
  - **Reading 1 through the writes:** "No boundary from" Jun 1, 2026,
    then an outline drawn today: the old outline until May 31, none from
    Jun 1 to yesterday, the new one from today, and the derived copy is
    the new one. The same day, "The property changed" is refused as
    `invalid` and "Fix the outline" changes that row (the outline began
    today).
  - **Reading 1 at the year's start:** "No boundary from" Jan 1, 2026:
    2025's map keeps the old outline; 2026's map shows the new one.
  - **Observation 56 (as built):** on the day an outline began (drawn
    after "No boundary from"), `offerNoLongerThere` offers nothing on
    today's map, so the delete box has only "Remove it from every year",
    which takes Mar 2025's outline too.
- `test/core/domain/map/boundary_changes_test.dart`, the unit's file, in
  `group('QA S05-8 (round 12): "No boundary yet"\'s second line, by
  date')` (2):
  - **Reading 8:** on the 2023 map, Jan 1, 2024 and Jun 2, 2024 both
    name 2023 (2024's map keeps the outline from Jun 2); Jan 1, 2025
    names 2024; none changes today's map. The line reads "It comes off
    the 2023 map and earlier ones. From Jun 2, 2024 nothing changes."
  - "No boundary yet"'s date runs from Jan 1, 2024 to today, Jan 1, 2024
    by default, the same limits as "It changed later".
- `test/features/map/boundary_change_box_qa_test.dart` (new; the box's
  QA file) (4):
  - **Reading 7:** "Change the 2023 map?" for "Delete boundary" shows
    "Total acres stays as it is." under its answers; "Remove it from
    every year" from it keeps total acres.
  - **Reading 9:** a refused "No boundary yet" says "The boundary
    couldn't be deleted." over the sheet, which stays open; nothing is
    written.
  - **AC7:** with Creek Place made current, the delete box and the Save
    box stay open, so their answers are tapped (the developer's AC7
    tests tap only "if the box is still there"). "No boundary from" and
    "The property changed" then write nothing to either property, and
    nothing is offered.
  - **Observation 57 (as built):** on 2023, with the boundary removed
    from Jun 1, 2022 and nothing else, there is no "Draw boundary" card
    and "Add" opens nothing, so "Add to the 2023 map?" can't be reached.

### S05-8 The boundary by date

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `boundary_change_box_test.dart` S05-8 AC1 (9): a boundary first drawn on Mar 14 asks "Save the new property boundary?" with "The property changed" (its line, "Change date") and "Fix the outline" ("It was always this shape."); each answer's rows; "Change date" up to today with the helper; "Cancel" back to the edit, nothing written; the plain case for a first row made today, a boundary drawn on the map today and an outline that began today; a refusal. `boundary_changes_test.dart` (texts; `changeIsPlainFix`). Read: `_saveBoundaryEdit` reads `boundaryAddedOn`, checks the token, takes the question from `_boundaryInView()` and asks unless `ChangeBox.plain`. **Fails on D05-7's path:** a boundary first drawn today through a past year's "Add to the 2023 map?" asks on today's map the same day | FAIL (D05-7) |
| 2 | S05-8 AC2 (6): "Delete the property boundary?" with "No boundary from" (its line, "Change date") and "Remove it from every year" (its line), "Total acres stays as it is." under them, buttons at least 48 dp; each answer's rows, total acres kept; "Change date"; "Cancel"; both refusals over the sheet. Read: `_delete` asks about the outline the view shows as the box opens and writes `notThereFrom`, `setDate` or `clearBoundary`. **Fails (D05-8):** "Remove it from every year" leaves the first row's date to come back when a boundary is drawn again, though its line says "It goes from every year" | FAIL (D05-8) |
| 3 | `logged_site_test.dart` S05-8 AC3 (3): before the sale on site, after it outside; no date is today's; no rows is the stored boundary; before any boundary none; an unreadable outline on that date gives no status. `logged_position_test.dart` S05-8 AC3 (3): the Entry screen, the entry viewer's fallback and the form's (following the form's start date). Read: `watchLoggedSite`, `entryPhotoPlaceProvider` and the form's `_photoPlace` read `loggedSiteBoundaryProvider` with the entry's start date; `loggedSiteBoundary` is pure and reads no clock; `MapOnDate` reads the date's own fields (D2). No other reader of `propertyBoundaryProvider` judges "Logged on site" | PASS |
| 4 | S05-8 AC4 (6): a past year's acreage and no "Use as total acres"; today's acreage with it; a past year whose outline is today's offers it; "It changed later" offers nothing; "The property changed" and a past year's fix of an outline that holds until today offer "Use the boundary's acreage?". `boundary_changes_test.dart` `changesTodaysBoundary`. `year_map_test.dart`'s changed S05-3 AC7 test. Read: the sheet shows "Use as total acres" only with `showsTodays`; `_saveBoundaryEdit` and `_saveBoundary` offer only when today's boundary changes | PASS |
| 5 | S05-8 AC5 (7): "Change the 2023 map?" with "It changed later" (its two lines, the maps, "Change date") and "Fix the outline" (sentence and maps); its write; the delete box's "No boundary yet", "No boundary from" and "Remove it from every year" in that order with their lines and maps; "No boundary from" Jun 2, 2023 naming 2024; "No boundary yet" written; "Add to the 2023 map?" from the empty card with its line, "Add" and "Cancel". `boundary_changes_test.dart`: the texts, the four forms of "Add to the 2023 map?"'s line, "No boundary from"'s second line. QA: reading 7 (the past year's total acres line), reading 8 (the second line by date), reading 9. The two later forms of "Add to the 2023 map?" are tested only as functions until S05-11 (observation 57) | PASS |
| 6 | `place_writes_test.dart` "S05-8 AC6": after each answer `properties.boundary` is today's outline, the property's map point its inner point, and `readBoundary` (saved imagery, "Place on map") reads it; a past year's change leaves both. Read: `inner_point.dart`, `overview_data.dart`, `place_on_map_screen.dart` and `saved_imagery_section.dart` are not in the diff | PASS |
| 7 | S05-8 AC7 (4): Save's box, the delete box on today's map and on a past year, and "Add to the 2023 map?", each answered after Creek Place became current: nothing written to either property, no offer. `late_answer_scan_test.dart`'s new checks (the boundary's Save: added date, box, write; "Add to the 2023 map?" and its write; "Change date" in the box) and `late_answer_scan_qa_test.dart`'s changed one. QA: both boxes stay open after the change, so the answers are really tapped. Read: every new wait is followed by `asked.still` (or the box's route check in `_changeDate`) | PASS |
| 8 | `system_bar_surfaces.dart`: rows for `_BoundarySheetState._delete`, `_PropertyMapState._saveBoundaryEdit` and `_PropertyMapState._saveBoundary`; `confirmDeleteBoundary`'s went. `system_bar_scan_test.dart` and the guard pass in the shards. `expectTallButtons` on today's Save and delete boxes, the past year's Save and delete boxes and "Add to the 2023 map?". Read: `_primary`, `_secondary`, "Change date" and the year-add buttons use `changeBoxButtonHeight` | PASS |
| 9 | `place_writes_test.dart` "S05-8 AC9" (5): the plain day refused and fixed, the next day written; the outline's own first day; the added date's rules (first row deleted or not, the property's `created_at` with no first row); `parent` and `boundaryAddedOn` agree; a stored boundary with no row is fixed. The seeded AC6 tests' properties added on Jan 1, 2009. QA: reading 1 through the writes (the outline's first day). **Fails (D05-7):** a boundary first drawn through "Add to the 2023 map?" has no `firstBoundaryId` row, so its added date is the property's, not the day it was drawn | FAIL (D05-7) |

**What the brief asked to check.**

- **D35 to D40.**
  - The boxes ask S05-13's functions about the outline the view shows,
    taken as each box opens (`_boundaryInView()`, `BoundaryInView
    .question`), and the writes name it with `ShownDates.of(question
    .shown)` (D40).
  - "Edit shape" starts from the outline the view draws, so a past
    year's edit starts from 2023's outline.
  - "Logged on site" reads a date (D37) through one pure function.
  - Date limits and the plain case are validations in the writes (D38,
    NFR-15); nothing advises or blocks beyond them.
  - D36 holds for the boundary drawn on today's map, but not for a past
    year's add (D05-7).
  - D40 holds for every box, but not for a boundary drawn again after
    "Remove it from every year" (D05-8).
- **D41 to D46.**
  - Save's box is asked before `_savingShape` is set, so the edit is not
    busy while it shows (D42).
  - The boundary's edit and drawing are S05-20's registered tools (D43).
  - Every new wait takes and checks its token (D44); the scan has a
    check for each.
  - The writes throw `WriteRefused`, and `_writeBoundary` refuses with
    `gone` when the view draws no outline (D45).
  - The camera fits through `FitToBounds` (D46).
- **The scans.** The late-answer scan (with the new waits),
  `write_refusal_scan_test.dart`, `system_bar_scan_test.dart` and its
  guard, `test_imports_test.dart` (QA's new file imports only
  `test/support/`), the spelling tests and `layers_test.dart` pass in
  `qa-r12-focus.log` and in the shards.
- **O34.** The new texts, names and comments are American English.
- **The changed tests.** Each has a dated note naming S05-8 and still
  checks its story:
  - the box's "Delete" is now "Remove it from every year";
  - Save holds and refuses through `boundaryPlaces`;
  - QA round 3's S05-1 AC9 test now expects the new row (reading 1);
  - the S05-3 AC7 boundary test expects the tools on;
  - the seeded properties are added on Jan 1, 2009.

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. An outline drawn on today's map after "No boundary from" an earlier day is a new row from today | **Correct** (D40). Writing it into the "no boundary" row would have dated the new outline from that earlier day, changing days the user said had none. QA's two tests through the writes confirm it, and the day the outline began is then the plain case. The changed QA round 3 test has its dated note. One follow-on is observation 56 |
| 2. With no first row, the added date is the property's `created_at` | **Correct** for a stored boundary with no rows, as S05-1 AC2's upgrade would date that row; the sync pass owns the rest. The same fallback is wrong for a boundary whose first row exists with a new id (D05-7) |
| 3. A stored boundary with no row gets its first row before a change | **Correct**: as a feature's default placement does (`beforeChange`), and only when no live row exists |
| 4. After "Remove it from every year", drawing again restores the first row with its `created_at`, so an edit on the redraw day asks | **Question for the analyst** (observation 55). It is what AC9 says, but it is not what a feature does: a deleted feature never comes back, and one added again is the plain case that day. The same restore also brings back the first row's date, which is a defect (D05-8) |
| 5. No "why not offered" lines in the boundary's boxes | **Correct**: "Texts and labels" gives them for features only. Observation 59 lists the texts the analyst may want; observation 56 is the case where it matters most |
| 6. No message after a boundary change | **Correct** as written. A feature's change off today's map repeats its dates in a message (S05-10 AC7); the boundary's doesn't (observation 59) |
| 7. "Total acres stays as it is." under the past year's delete box too | **Correct**: it is true there, and "Remove it from every year" changes today's boundary from that box as well. QA's test |
| 8. "No boundary yet"'s second line takes its year from the dates | **Correct**. "2024 for a later date" means a date from Jan 1, 2025: Jun 2, 2024 still names 2023, since 2024's map keeps the outline from Jun 2. QA's test |
| 9. Every failed delete answer says "The boundary couldn't be deleted." | **Correct**. "Texts and labels" says "for its two delete answers" because today's box has two; a past year's has three (observation 59). QA's test of "No boundary yet" |
| 10. "Draw boundary" on a past year only from the empty card until S05-11 | **Correct for now.** Two of "Add to the 2023 map?"'s three lines can't be reached on a phone until S05-11 turns "Add" on. They are tested as functions (observation 57) |
| 11. No advice under the boundary's answers | **Correct**: no advice text exists for them |

### T1 to T3 for the new and changed test files (round 12)

- **T1.**
  - `boundary_change_box_test.dart` and `boundary_changes_test.dart` are
    new, each named for its unit.
  - The writes' tests are groups in `place_writes_test.dart`, and AC3's
    in `logged_site_test.dart` and `logged_position_test.dart`, the
    units' own files.
  - QA's tests are groups in `place_writes_qa_test.dart` and
    `boundary_changes_test.dart`, and the new
    `boundary_change_box_qa_test.dart` (the box's QA file), with the
    round in each name. No file is named for a round.
  - The changed tests in older round-named files
    (`boundary_round12a_qa_test.dart`, `map_messages_round5_qa_test.dart`,
    `s04_34_map_round25_qa_test.dart`, `shape_edit_round24_qa_test.dart`)
    stay where they are: S05-8 changed lines in them but didn't rewrite
    their units (merge on touch applies when a story rewrites the unit).
- **T2.** No new or changed file imports a test file. The new helpers are
  in `test/support/boundary_box_helpers.dart`, and QA's file has its own
  `_ranch` because the developer's `ranch` can't be imported.
  `test_imports_test.dart` passes.
- **T3.**
  - The developer added and removed no "(as built)" test.
  - QA added five, each naming its defect or observation:
    - D05-7's, in `place_writes_qa_test.dart`;
    - D05-8's two, in `place_writes_qa_test.dart`;
    - observation 56's, in `place_writes_qa_test.dart`;
    - observation 57's, in `boundary_change_box_qa_test.dart`.
  - That makes 53: round 11's 48 and these five.
  - **Those that remain, and why:**
    - D05-7's and D05-8's go with their fixes.
    - Observation 56's goes with the analyst's answer.
    - Observation 57's is replaced by S05-11's test of "Property
      boundary" from "Add" on a past year.
    - The rest are as in round 11: observation 31's "Remove this change"
      half and observation 34's stay until the sync design pass, and
      observation 47's goes with S05-27.

### Defects (round 12)

| ID | Story | Severity | Steps or failing test | Expected | Actual |
| --- | --- | --- | --- | --- | --- |
| D05-7 | S05-8 (AC1, AC9; D36) | minor | On a property added before today with nothing on its map (no boundary, feature or map point), choose 2023 in "Filters", tap "Draw boundary" on the empty card, draw and Save, "Add". Then choose "Any year", tap the boundary, "Edit shape", move a corner and Save. QA's test: "QA S05-8 AC9, AC5 (round 12, as built, D05-7)" in `place_writes_qa_test.dart` | The row "Add" writes is the boundary's first row, with `firstBoundaryId` (D36). Its `created_at` is the added date, so that day Save asks nothing and fixes the outline, and "The property changed" is refused as `invalid` (AC9) | `BoundaryPlaceWrites.addToYear` uses `applyYearAdd(…, newId: newId())`. `boundaryAddedOn` finds no `firstBoundaryId` row and reads the property's `created_at`. Save asks "Save the new property boundary?", and "The property changed" from today is written. Two phones that each draw a first boundary on a past year would make two first rows |
| D05-8 | S05-8 (AC2, AC5; D40) | major | Draw a boundary. On the 2023 map, "Edit shape", Save, "It changed later" (or "Delete boundary", "No boundary yet"). On today's map, "Delete boundary", "Remove it from every year". Then "Draw boundary", draw and Save. QA's tests: "QA S05-8 AC2, AC5 (round 12, as built, D05-8)" (two) in `place_writes_qa_test.dart` | "Remove it from every year" ("It was a mistake. It goes from every year.") leaves nothing to bring back. A boundary drawn again holds from the beginning, as one drawn for the first time does, so 2023's map and entries logged in 2023 have it | `setBoundary` finds no live row, so `_writeFirstBoundary` restores the deleted first row with its `effective_from` kept: Jan 1, 2024. The 2023 map and earlier have no boundary, and entries logged then lose "Logged on site". Recovering needs a past year's "Add", which can't be reached on a phone until S05-11. Fix: restore it from the beginning. QA round 3's "QA S05-1 AC7: a deleted first row with a date is restored with its date kept" then changes with a dated note |

### Observations (round 12; not defects)

55. **The boundary's added date after "Remove it from every year"**
    (reading 4; AC9; for the analyst).
    - The first row is restored, so the added date stays the day the
      boundary was first drawn. An edit on the day it is drawn again
      asks "Save the new property boundary?" (unless the outline began
      that day).
    - That is AC9's wording. But "Remove it from every year" says the
      boundary was a mistake, and a feature added again after "Delete"
      is the plain case that day.
    - If the analyst wants the plain case there, the added date could
      come from the restore (for example the first row's `updated_at`
      when it was restored with no other live row). The fix for D05-8
      touches the same code.
56. **Today's delete box on the day an outline began** (reading 5;
    S05-13's `offerNoLongerThere`; for the analyst).
    - "No boundary from" needs a date after the outline's first day, so
      on the day an outline began (after "The property changed" today,
      or a boundary drawn after "No boundary from"), the box offers only
      "Remove it from every year", with no line saying why.
    - That answer also takes every earlier outline. To end only today's,
      the user has no answer.
    - Features have the same rule, but "Where it's been" (S05-6) gives
      them "Remove this change"; the boundary has no such list.
    - Options: offer "No boundary from" today on that day (ending today's
      row), or add a line. QA's "(as built, observation 56)" test pins
      today's behavior.
57. **"Draw boundary" on a past year with none while another year has
    one** (reading 10; for S05-11's QA).
    - The empty card shows only for a property with nothing in any year.
      "Add" stays off on a past year until S05-11.
    - So "Add to the 2023 map?"'s "up to Dec 31, 2023" and "from Jan 1,
      2023 until today" lines can't be reached on a phone yet. Both are
      tested as functions, and `_saveBoundary` takes either.
    - S05-11's QA should draw "Property boundary" from "Add" on such a
      year and replace QA's "(as built, observation 57)" test.
58. **The sprint file's S05-27 heading** (trivial; fixed by QA).
    - S05-8's handoff was inserted in place of the line "### S05-27 What
      a Map link opens: with no date, and while a tool runs", so S05-27's
      status and criteria read as part of S05-8.
    - QA put the heading back, after S05-8's QA note.
59. **Texts and dead code** (readings 5, 6, 9, 11; trivial; for the
    analyst).
    - "Texts and labels"' row for failed changes says "for its two
      delete answers"; a past year's box has three, and all say "The
      boundary couldn't be deleted." It could say "its delete answers".
    - A boundary change off today's map shows no message, though a
      feature's repeats the dates (S05-10 AC7). "Fixed the property
      boundary from …" is the developer's offer.
    - No "why not offered" lines for the boundary (observation 56 is
      where one would help most), and no advice text.
    - `BoundaryTexts.deleteTitle` and `deleteMessage` are kept as
      aliases, but nothing reads them, and `PropertyRepository
      .getBoundary` has no caller in `lib/` since `_openBoundary` stopped
      reading it (tests still use it).

### The owner's phone steps (round 12)

S05-8 has no `[manual]` criterion. When it passes, the developer's
"How to verify" steps are a good phone check: draw a boundary, and the
next day "Edit shape" and Save (the box asks), "Delete boundary" ("No
boundary from" or "Remove it from every year"), and with 2023 chosen in
"Filters", "Edit shape" ("Change the 2023 map?" with "It changed
later"). QA would add D05-8's steps once it is fixed.

### Review of the code against CLAUDE.md and the decisions (round 12)

| Rule | Finding |
| --- | --- |
| D36 | The first row drawn on today's map has `firstBoundaryId`; a past year's add on a property with no row doesn't (D05-7) |
| D37 | "Logged on site" and a photo's fallback read the boundary on the entry's start date through `loggedSiteBoundary`, one pure function with no clock. Today's readers (the overview's point, "Place on map", saved imagery) are unchanged |
| D40 | Every box asks about the outline the view shows as it opens, and the write names it with the dates shown; reading 1 keeps a "no boundary" row's days. A redraw after "Remove it from every year" brings back a date no answer stated (D05-8) |
| D42, D43 | Save's box is asked before the write is busy. The boundary's edit and drawing are registered tools |
| D44 | Every new wait checks its token, and the late-answer scan has a check for each. QA's test shows the boxes stay open under another property, so the checks are reached |
| D45 | The boundary's writes throw `WriteRefused`. Every failure shows "The boundary couldn't be saved." or "The boundary couldn't be deleted." |
| O49, O50 | Today's plain case asks nothing (except D05-7's path). A past year asks under "Change the 2023 map?". On a date the boundary's tools are off with "The boundary can be changed on today's map." |
| Design 6.5, 6.11 | The boxes, their order and their lines match the table and "Texts and labels" |
| S04-43 | Three rows for the new boxes. The scan and the guard pass |
| `core/domain/` purity | `boundary_changes.dart`, `logged_site.dart`, `map_views.dart` and `placement_texts.dart` read no clock and import nothing from outside `core/domain/`; the added date's local conversion is in the repository (D2). `layers_test.dart` passes |
| D10, layers | `features/log/` reads the boundary through `core/data/photo_providers.dart`, not `features/map/`. No feature imports another |
| O34 | Texts, names and comments are in American English, and the spelling tests pass |
| NFR-15 | Dates and the plain case are validations in the writes. Nothing advises or blocks beyond them |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | `BoundaryTexts.deleteTitle` and `deleteMessage`, and `getBoundary` in `lib/` (observation 59). `confirmDeleteBoundary` and `deleteConfirm` are gone |
| Obvious bugs | D05-7 and D05-8 |

### Sprint 5 (v0.5.0) status after round 12

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-8: **Failed QA** (round 12): D05-7 and D05-8.
- S05-17: **Todo**, moved to the next release with L3.
- S05-5, S05-11, S05-14, S05-6, S05-26 to S05-29: **Todo**.

**Open defects:** D05-7 (minor) and D05-8 (major), both S05-8's.

## Round 13: S05-5 and the S05-8 retest

On 2026-12-07, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard 51eac7f`
("Merge the S05-8 fixes (D05-7, D05-8, AC11) and S05-5 AC10 into
sprint-05"). S05-5 is `0860019`, built on `4bb56af`. The fixes of D05-7
and D05-8, S05-8 AC10 and AC11, and S05-5 AC10 are `83155a5`, built on
`04ea35b` (the third triage). QA touched no file under `app/lib/`. A
developer building S05-11 was running tests on this machine at the same
time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-5 "No longer there", and "On the property since" | 10 | 10 | 0 | 0 | Done |
| S05-8 The boundary by date (retest) | 11 | 11 | 0 | 0 | Done |

- **S05-5 passes.** The sheet's "Remove" asks "Remove Feeder 4?" with
  "No longer there" (its line, "Change date" from the day after the place
  shown began to today, the advice) and "Delete", which opens today's
  dialog unchanged. "No longer there" keeps the feature, its entries and
  its photos, and takes it off today's map from its date. "It's back"
  puts it back from a date with the shape it last had. The form's "On the
  property since" dates the first place. With a changed name, both are
  written in one transaction, so a refused date writes neither. On the
  day the place shown began, the box says why "No longer there" waits a
  day (AC10).
- **D05-7 is fixed.** QA reran round 12's steps through the writes. "Add
  to the 2023 map?" on a property with no boundary row writes
  `firstBoundaryId` from the beginning, and its added date is today. That
  day "The property changed" is refused and "Fix the outline" is written.
  The developer's widget test runs the same steps through the screen.
- **D05-8 is fixed.** QA reran round 12's steps both ways ("No boundary
  yet" and "It changed later" on the 2023 map). After "Remove it from
  every year", a boundary drawn again is the first row from the
  beginning, on 2023's map and every earlier one, with no second row.
- **S05-8 AC10 and AC11 pass.** AC1, AC2, AC5 and AC9, which failed or
  depended on the defects, now pass. S05-8 is **Done**.
- No defect. **Observations 60 to 62** are new:
  - 60: a 4 dp overflow of the Map tab's overlays under a long message
    at 2.0x text;
  - 61: "Where it's been" is named by lines while S05-6 may slip;
  - 62: `insertRow`'s restore, for the sync design pass.
  None needs the owner.

### Results of analyze and test (round 13)

Run from `app/` after `git reset --hard 51eac7f`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's four changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,098 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,418 passed, 12 skipped, 0 failed** (701 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 234 files, 2,943 passed, 3 skipped (25:08). Shard 2: 234 files, 3,476 passed, 7 skipped (25:18, beside shard 1). Shard 3: 233 files, 2,999 passed, 2 skipped (19:19, started when shard 1 ended, beside the end of shard 2; the S05-11 developer's runs shared the machine). That is the handoff's 9,400 plus QA's 18 (shard 1: 11; shard 3: 7). The 12 skipped are the test host's, as in round 12. No shard hung. The shards' only warnings are drift's "database class created multiple times", from older files |

Logs are in the session's scratchpad:

- `qa-r13-shard1.log` to `qa-r13-shard3.log`, with
  `qa-r13-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds);
- `qa-r13-setup.log` and `qa-r13-analyze.log`;
- `qa-r13-overflow.log`: the overflow's details (observation 60).

QA added 18 tests, all run, none skipped, all formatted, filed by unit
(T1):

- `test/core/data/feature_service_test.dart`, the service's own file, in
  `group('QA S05-5 (round 13): update with "On the property since"')`
  (6):
  - The name and the first place's date are written together; null
    makes the place "from the beginning".
  - **D40:** the first place's date is changed by another write after the
    form opened. The update is refused as `changed`, and the name isn't
    written either.
  - A date in the future is refused and writes nothing, the name
    included.
  - Fields that fail their check (another kind's type) write no date; a
    deleted feature takes neither.
  - Without `firstPlace` it is the repository's update alone: the name is
    written and no place, even when the places changed meanwhile.
  - **No hang:** the one-transaction update, a watched query, another
    feature's `setDate`, a plain update and a read are started together
    on the real database. All finish within a 10-second limit, each with
    its result.
- `test/features/map/feature_form_since_test.dart`, the form's file, in
  `group('QA S05-5 (round 13): the form\'s one write')` (2):
  - **D40 through the form:** another write moves Feeder 4's first place
    to Jun 1, 2024 while the edit form is open. Save with "Feeder 5" and
    Jan 1, 2024 says "The feature couldn't be saved.", the form stays, and
    nothing is written, the name included. With the date set back to the
    one the form showed, Save writes the name alone.
  - Feeder 9 (taken down on Jun 2, 2026), "On the property since"
    cleared: the first place is from the beginning, and the "not there"
    row stays.
- `test/features/map/feature_sheet_remove_test.dart`, the story's sheet
  file, in `group('QA S05-5 (round 13)')` (5):
  - **D40 in the box:** another write moves Feeder 4 while "Remove
    Feeder 4?" is open. "No longer there" is refused (a real
    `WriteRefused`, not a fake's), "The change couldn't be saved." shows
    over the sheet, which stays, and nothing more is written.
  - **Reading 3's second case:** removed today with 2026 chosen. The
    sheet reads "Removed Dec 5, 2026" with no "It's back". "Remove" says
    "Feeder 4 is already marked removed from Dec 5, 2026." and offers
    "Delete". Today's map hasn't the feature.
  - **The year boundary:** with 2026 chosen, "No longer there" from Jan
    1, 2026. The line names the date, and the advice counts the two 2026
    entries. Once it is saved, Feeder 4 leaves 2026's map and stays on
    2025's, whose sheet reads "Removed Jan 1, 2026" with "It's back" off.
  - **Long names:** on a 360 x 640 dp phone at 2.0x text with a
    60-character name, "Remove …?" and "Put … back on the map?" scroll,
    nothing overflows, and every button can be scrolled to and hit.
  - **Observation 60 (as built):** on the same phone, "No longer there"
    with a 60-character name. The message lifts the Map tab's overlays
    until their column overflows by 4 dp. With 50 characters nothing
    overflows.
- `test/core/data/place_writes_qa_test.dart`, the writes' QA file, in
  `group('QA S05-8 (round 13): D05-7 and D05-8 retest, AC10')` (5):
  - **D05-7's steps:** the row is `firstBoundaryId`, from the beginning,
    created today. The outline is on 2009's, 2023's and today's maps, and
    `boundaryAddedOn` is today. That day "The property changed" is
    refused as `invalid`, writing nothing, and "Fix the outline" is
    written, with the derived copy. The next day "The property changed"
    is written.
  - **D05-8's steps, twice:** "No boundary yet" and "It changed later"
    on the 2023 map, each dating the first row Jan 1, 2024. After "Remove
    it from every year" and `setBoundary`, the only live row is the
    first, from the beginning, with the new outline and its first
    `created_at`. The other row stays deleted. The outline is on the maps
    of 2009, 2023, 2024 and 2026 and on Jun 1, 2023. Observation 55, as
    decided: the same day "The property changed" is written.
  - After "No boundary from" (a dated "no boundary" row) and "Remove it
    from every year", a past year's "Add to the 2023 map?" restores the
    first row from the beginning with its `created_at`. The "no
    boundary" row stays deleted.
  - **Reading 1:** `storeFromAnotherPhone` restores a deleted first row
    sent live, with the date and outline sent and its `created_at` kept.
    A deleted row that isn't the first still fails on its key and stores
    nothing (observation 34, as built).

### S05-5 "No longer there", and "On the property since"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `feature_sheet_remove_test.dart` S05-5 AC1 (3). The sheet's button reads "Remove" (48 dp), not "Delete". "Remove Feeder 4?" has "No longer there" with "From today. It stays on earlier years' maps with its entries and photos." and "Change date", then "Delete" with "It was a mistake. It goes from every year.", and "Cancel". "No longer there" is first, and each button is at least 48 dp. "Change date" runs from Mar 2, 2025 (the day after the place began) to today, today first, with the helper, and the line then names the date. "Cancel" writes nothing. `feature_details_test.dart`: the texts. QA: the box at 2.0x text with a 60-character name. Read: `RemoveFeatureDialog` takes `offerNoLongerThere`'s limits and default for the question the sheet built from the place the view shows | PASS |
| 2 | S05-5 AC2 (4). Once saved, the feature, its photo and its three entries' links are kept. It is off today's map, on 2025's and 2026's, and not on 2024's. "Feeder 4 is off the map from Dec 5, 2026." shows in the Map tab. The Entry screen still names it, without "(deleted)". The advice ("1 entry after Nov 1, 2026 names Feeder 4. The entry keeps it.", "2 entries after Jun 1, 2026 …") never blocks the save, which takes the date chosen. With 2026 chosen it stays on 2026's map. QA: Jan 1, 2026 with 2026 chosen (the year boundary), and removed today (reading 3) | PASS |
| 3 | S05-5 AC3 (2). "Delete" closes the box, and "Delete Feeder 4?" shows with its sentence and buttons unchanged; "Cancel" returns to the sheet. "Delete" there soft-deletes the feature, its placements and its photo with one `deleted_at`, and closes the sheet; the entry reads "Feeder 4 (deleted)". The older tests that tapped the sheet's "Delete" now tap "Remove", then "Delete", with the dialog's assertions unchanged (read in the diff). Read: `_remove` calls `_delete`, unchanged apart from its doc | PASS |
| 4 | `feature_form_since_test.dart` S05-5 AC4 (7). The field is blank by default, with "Leave blank if it has always been there."; left blank, the feature is there from the beginning. The picker runs to today, today first, and a date keeps the feature off earlier years' maps. It counts for "Discard changes?" (set, cleared, and an edited feature's date set back is no change). An edited feature shows its first place's date; a new date is written, and cleared it is "from the beginning". A name alone writes no place. Past a later place it shows S05-13's advice, which doesn't block. QA (unit): the service's one write, both paths, and no hang. QA (widget): a feature taken down, its date cleared. Read: `_since` is in `_inputs` (D31, D42), set in `initState` before the session snapshots it, so the edit form opens unchanged | PASS |
| 5 | S05-5 AC5 (5). With 2026 chosen, Feeder 9 (taken down on Jun 2, 2026) reads "Removed Jun 2, 2026" with "It's back" (48 dp). Its box has the title, "From today. Earlier dates don't change.", "Change date" (Jun 3, 2026 to today, today first, with the helper), "Maps that change: 2026, and today's.", "Put it back" and "Cancel". "Put it back" adds a row from today with the last shape, and "Feeder 9 is back from Dec 5, 2026." shows. "Change date" changes the line and the write; "Cancel" writes nothing. A feature not removed has no button. On 2025's map and on a date the button shows but is off. Read: `offersBack` is `offerBack(question).isOffered`, and `onBack` is null unless `toolsOnIn` | PASS |
| 6 | S05-5 AC6 (7). "No longer there" and "It's back", failed and refused, say "The change couldn't be saved." over the sheet, which stays and works, and nothing is written. "Delete" refused says "The feature couldn't be deleted." "No longer there" ending after Creek Place became current pops nothing and says nothing, and a refusal then still says so (D04-17). `feature_form_since_test.dart` S05-5 AC6 (2): the form's date failed or refused gives "The feature couldn't be saved.", and the name isn't written. QA: real `changed` refusals in the box and the form (D40) | PASS |
| 7 | S05-5 AC7 (2). `system_bar_surfaces.dart` has `_FeatureSheetState._remove` and `_back`. "Put Feeder 9 back on the map?"'s buttons are at least 48 dp (the Remove box's are in AC1). S04-43's scan and guard pass in the shards | PASS |
| 8 | S05-5 AC8 (2). "Add photos" tapped while "No longer there" writes opens nothing, and the sheet closes when the write ends; after a failure it opens again. `late_answers_qa_test.dart`'s observation 120 test (below) covers "Delete". Read: `_addPhotos` returns while `_closing`; `_noLongerThere` and `_back` set it during the write and clear it on failure | PASS |
| 9 | `placement_checks_test.dart` S05-5 AC9 (5): "after the removal on …" and "before the removal on …"; a place still reads "the place from …"; the row named is the one the date sits next to; and of two rows on one date, the one that counts. `feature_form_since_test.dart` S05-5 AC9: Feeder 9 on the form. QA round 4's test changed, with its dated note: "the removal on Jun 2, 2025" | PASS |
| 10 | `feature_sheet_remove_test.dart` S05-5 AC10 (4). Feeder 4 moved today, on today's map and with 2026 chosen: no "No longer there" or "Change date"; "Feeder 4 has been here since today, so "No longer there" can be chosen from tomorrow." then once "To change that, use "Where it's been".", above "Delete", which opens today's dialog. An area added with "On the property since" today reads "Food plot 2 has had this shape since today, …". A place from yesterday is offered, with no line. `placement_changes_test.dart` "S05-5 AC10, S05-8 AC11" (3) and `placement_texts_test.dart` (1). QA round 4's generated test, changed (below), checks the reason over hundreds of histories. Read: `offerNoLongerThere` returns `beganToday` only off a past year, after the "already removed" and "something follows" cases | PASS |

**What the brief asked to check.**

- **`FeatureService.update`, both paths.**
  - With the date changed, the fields (`MapFeatureRepository.update`)
    and S05-9's `setDate` run in one `db.transaction`. Each opens its
    own, which drift nests as savepoints. A `WriteRefused` from `setDate`
    (`changed`, `gone`, `invalid`) or an `ArgumentError` from the fields
    rolls both back. QA's unit tests show each case, and QA's form test
    shows a real `changed` refusal with the name left unwritten.
  - With the date unchanged (`firstPlace` null), it is the repository's
    update alone, as in v0.4.0. A name edit never waits on the places
    and is never refused by them.
  - **Hangs.** Inside the transaction, every read and write runs in
    drift's transaction zone. `stamp()` reads the user id in the
    caller's zone and caches only the value (`LocalSettingsRepository`),
    and nothing in either write awaits work started outside it. So on a
    phone the transaction can't wait on itself; other queries wait for
    it to end, as with every write.
  - The hang in `save_busy_test.dart` came from the test itself: its
    held `update` (a gate the test opens later) ran inside the
    transaction and held the database while the test pumped. Routing an
    unchanged date around the transaction is right on its own (D41: a
    Save writes only what changed), not only a workaround for the test.
    QA's no-hang test runs the transaction beside a watched query and
    three other calls on the real database.
  - The form decides "changed" by comparing UTC calendar dates
    (`pickChangeDate` and `Place.firstDay` both give them). So a date set
    back to the one shown is no change, for Save and for "Discard
    changes?" alike.
- **"On the property since" in the snapshot.** `_inputs` ends with
  `_since` (D31, D42). It is set in `initState` from the first place
  before the session takes its first snapshot, so an edit form opens
  unchanged. The developer's D31 test and the AC4 tests check that a date
  picked, cleared or set back changes `hasChanges` as it should.
- **Observation 120's test** (`late_answers_qa_test.dart`, "QA D04-17
  (reading 5), S05-5 AC8: the sheet's own "Delete" with "Add photos"
  tapped during its write …"). It lost "(as built)", and its dated note
  quotes the old name (T3). It now taps "Remove", then "Delete", holds
  the delete and taps "Add photos" (nothing opens). Then it lets the
  write end and checks that the feature is deleted, the sheet is closed,
  no "Add photos" sheet is left and the Map tab shows. That is what AC8
  asks.
- **D35 to D46.**
  - "No longer there" adds a "not there" row, and "It's back" a row with
    the last shape. "Delete" stays the soft delete (D35, D38).
  - The boxes and the form name the place with the dates shown, and a
    change underneath is refused (D40; QA's tests).
  - The form writes the date only when it changed (D41), and `_since` is
    one of the form's inputs (D42).
  - Every new wait takes and checks its token: `_remove`,
    `_noLongerThere`, `_back`, the boxes' "Change date" and `_pickSince`.
    The late-answer scan passes (D44).
  - The new writes throw `WriteRefused`, and the screens show their
    message for it and for an `Exception` (D45).
- **NFR-15.** The date limits are validations, in the picker and in the
  write. The advice under "No longer there" and under "On the property
  since" never blocks a save (tests in AC2 and AC4).
- **O34.** The new texts, names and comments are in American English,
  and the spelling tests pass.

**The developer's readings (S05-5).**

| Reading | Verdict |
| --- | --- |
| 1. After "No longer there" or "It's back" the sheet closes in every view, the current year's included | **Agreed** (triage: no change). The message goes to the Map tab, which the sheet covers, and "Delete" closes the sheet too. QA's tests with 2026 chosen see the sheet close and the feature stay on the map |
| 2. Today's "Remove" box has no maps line | **Agreed.** Design 6.11 lists none for it, and the triage changed the "Texts and labels" row to say so |
| 3. Two cases with no line: a place that began today, and "It's back" for a feature removed today | **First case:** built as S05-5 AC10, and it passes. **Second case: agreed** (triage: no change): no day after the "not there" date is left. QA's test pins it: the sheet reads "Removed Dec 5, 2026" with no "It's back", and "Remove" says it is already marked removed. Until S05-6 ships, such a removal can be undone only from the next day (observation 61) |
| 4. "Clear date", the clear button's tooltip, had no row | **Agreed.** The triage added the row, and the code reads `FeatureFormTexts.clearSince` = "Clear date" |
| 5. A sheet opened for a feature the view hasn't asks "Remove" about no place: "Delete" only | **Agreed.** There is no place in that view to end (D40). `offerNoLongerThere` isn't asked, so no line shows |
| AC10's handoff: reading 3's second case stays as decided | **Agreed**, as above |

### S05-8 The boundary by date (retest)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | As in round 12, now with D05-7's path too. `boundary_change_box_test.dart` "S05-8 AC10 (D05-7)" draws the first boundary through "Add to the 2023 map?", then "Show today", "Edit shape" and Save: no box, and a fix of the one row. QA: D05-7's steps through the writes | PASS |
| 2 | As in round 12, now with D05-8 fixed. After "Remove it from every year", a boundary drawn again holds in every year (`place_writes_test.dart` and `boundary_change_box_test.dart` "S05-8 AC10"; QA: D05-8's steps both ways). The changed QA round 3 test (below). AC11's line in today's box (below) | PASS |
| 3, 4, 6, 7, 8 | As in round 12. Their tests pass unchanged in the shards. The fix touched no reader of "Logged on site" and added no wait, write or surface; the late-answer, write-refusal and system-bar scans pass | PASS |
| 5 | As in round 12. "No boundary yet" and "It changed later" followed by "Remove it from every year" no longer leave a date to come back (D05-8; QA's tests). "Add to the 2023 map?" after a removal restores the first row from the beginning (the developer's test and QA's). The past year's boxes now give AC11's lines | PASS |
| 9 | `place_writes_test.dart` "S05-8 AC9" (5) and "S05-8 AC10" (5): the added date is the first row's `created_at` on every path, the past year's add included. QA: D05-7's steps (refused as `invalid` that day, written the next) | PASS |
| 10 | `place_writes_test.dart` "S05-8 AC10" (5). A past year's add on a property that never had a boundary writes `firstBoundaryId` from the beginning, created today: "The property changed" is refused and "Fix the outline" written. With a live row the add is a new id. After "No boundary yet" or "It changed later", "Remove it from every year" and `setBoundary` restore the first row from the beginning, with no second row and the other row deleted. Observation 55: the added date is kept. After a removal, the add restores the row with its `created_at`. `boundary_change_box_test.dart` "S05-8 AC10" (2): D05-7's and D05-8's steps through the screen. QA (5): round 12's steps rerun, the add after a dated "no boundary" row, and reading 1. Read: `_putFirstBoundary` is the one path that writes the first row; `addToYear` uses `firstBoundaryId` when `c.before` is empty; `insertRow` sends that id to `_putFirstBoundary` | PASS |
| 11 | `boundary_change_box_test.dart` "S05-8 AC11" (7). Today's delete box on the day the outline began shows "The property has had this boundary since today, so "No boundary from" can be chosen from tomorrow." in place of "No boundary from", above "Remove it from every year", with no "Where it's been" line and buttons of 48 dp. The next day there is no line. The past year's Save box (after "Fix the outline") and delete box have their lines. An outline that wasn't the first and changed later has two lines. The Dec 31 line shows once in each box. Today's Save box has no line. `boundary_changes_test.dart` "S05-8 AC11" (5): each kind's text, the lines for each box, the Dec 31 line once, the began-today line, and no line without a reason. QA round 12's observation 56 test, changed (below). Read: the boxes ask `offerMoved` and `offerMovedLater`, or `offerNotThereYet` and `offerNoLongerThere`, of the same question, and `boundaryWhyNotOfferedLines` drops repeats | PASS |

**D05-7: fixed.** QA's round 12 steps, rerun as a test against the fix
(above), pass. The row is `firstBoundaryId`, the added date is today, the
plain case holds, and the next day "The property changed" is written.

**D05-8: fixed.** QA's round 12 steps pass both ways. The first row is
restored from the beginning, so 2023's map and every earlier one have
the new outline, and entries logged then are judged against it.
`_writeFirstBoundary` and `addToYear` both go through `_putFirstBoundary`,
so no path restores the old date.

**The tests the fix changed.**

- **QA round 3's** "QA S05-1 AC7, S05-8 AC10: a deleted first row with a
  date is restored from the beginning; …" (`property_boundary_test.dart`)
  now expects no date. Still right: it is exactly decision 14, and the
  rest of the test (a live row that says nothing is left as it is, and
  the derived copy) is unchanged. Its dated note quotes the old name.
- **QA round 4's** generated test (`placement_changes_qa_test.dart`,
  `_expectedOffer`) now expects `beganToday` when the place shown began
  today, off a past year. Still right: the check sits after the past
  year's branch and after "something follows", as in the code, so the
  oracle still checks every other case independently. Its dated note
  says what changed.
- **QA round 12's** observation 56 test is now "QA S05-8 AC11 (round 12,
  observation 56)", without "(as built)". It checks the reason, the
  boundary's line, the write's refusal that day and the offer the next.
  Right.
- **QA round 12's** D05-7 and D05-8 "(as built)" tests were deleted. The
  file's header says so, and QA's round 13 group reruns their steps.

**The fix batch's readings.**

| Reading | Verdict |
| --- | --- |
| 1. `insertRow` restores the first row whenever it is stored, so `storeFromAnotherPhone` restores a deleted first row another phone sends live | **Safe for v0.5.0; a question for the sync design pass** (observation 62). Nothing calls `storeFromAnotherPhone` until sync, so no phone can reach it. It replaces a failure on the row's key (observation 34) with the only write D36 allows (one first row per property), and keeps the row's `created_at`, so the added date stays. Whether a live row from another phone should bring back a row this phone deleted ("Remove it from every year"), and whose stamps the merge keeps, are the sync pass's to decide, as observation 34 says for every other row. QA's test pins both halves |
| 2. The delete box's lines sit together above "Remove it from every year" | **Agreed.** The features' boxes also put their lines after the answers offered. Today's box has one dated answer, so its line is in that answer's place, as AC11 says. The one past-year case where a line follows an offered answer reads naturally |
| 3. `beganToday` in any view but a past year, a date of today included | **Agreed.** A date's tools are off, so no screen shows it there; on a past date the place shown can't have begun today |
| 4. "The property already has no boundary from Jun 2, 2023." in the present on a past year's box | **Agreed.** It is the row's text in "Texts and labels", and the features' "Feeder 4 is already marked removed from …" is in the present too |
| S05-5's AC10 handoff reading: a feature removed today shows no "It's back" | **Agreed** (above) |

### T1 to T3 for the new and changed test files (round 13)

- **T1.**
  - The developer's new files are named for their units:
    `feature_sheet_remove_test.dart` (the sheet's "Remove" and "It's
    back") and `feature_form_since_test.dart` (the form's date). The
    domain tests are groups in their units' files.
  - QA's tests are `group('QA …')`s in the units' files:
    `feature_service_test.dart` (the service),
    `feature_form_since_test.dart`, `feature_sheet_remove_test.dart` and
    the writes' QA file `place_writes_qa_test.dart`. The round is in each
    name; no file is named for a round.
  - The tests S05-5 changed in older round-named files stay where they
    are: S05-5 changed a tap in them but didn't rewrite their units.
- **T2.** No new or changed file imports a test file. QA used each file's
  own fixture (`RemoveRanch`, `SinceRanch`, and `PhotoData` through the
  file's existing import) and `test/support/`. `test_imports_test.dart`
  passes.
- **T3.**
  - Gone: QA's "(as built, D05-7)" test, the two "(as built, D05-8)"
    tests and the "(as built, observation 56)" test, each replaced by a
    test of the fixed behavior. Observation 120's test lost "(as built)".
  - Added by QA: observation 60's, in `feature_sheet_remove_test.dart`,
    and observation 34's second half, in the reading 1 test in
    `place_writes_qa_test.dart`.
  - That makes 50: round 12's 53, less the four the fixes closed and
    observation 120's, plus QA's two.
  - **Those that remain, and why:**
    - Observation 60's goes with a fix of `MapOverlays`' layout, or is
      renamed if the analyst closes it "No change".
    - Observation 57's is replaced by S05-11's test of "Property
      boundary" from "Add" on a past year.
    - Observation 31's "Remove this change" half and observation 34's
      (now two tests) stay until the sync design pass, and observation
      47's goes with S05-27.
    - The rest are as in rounds 11 and 12, with the v0.4.0 rounds' as
      listed in round 6.

### Defects (round 13)

None. D05-7 and D05-8 are fixed.

### Observations (round 13; not defects)

60. **A long message overflows the Map tab's overlays at 2.0x text**
    (S05-5 AC2, AC5; `map_overlays.dart`; minor, for the analyst).
    - *2026-12-07, main session, merging this round after S05-11:* fixed
      by S05-11's room check in `map_overlays.dart` (the Add button steps
      aside while a snack bar leaves it too little room), written for the
      same overflow on a past year (S05-11's handoff). QA's test lost
      "(as built)" and now checks that neither name overflows. S05-11's
      QA round confirms it.
    - On a 360 x 640 dp phone at 2.0x text, "… is off the map from Dec 5,
      2026." or "… is back from Dec 5, 2026." for a feature with a
      60-character name lifts the overlays (S03-32 AC6). While the
      message shows, `MapOverlays._layout`'s column, given 60 dp,
      overflows by 4 dp. Seen on today's map and with 2026 chosen.
    - Not seen at 2.0x with 20 to 55 characters or with 100 (the message
      wraps differently), nor with 60 or 100 characters at 1.3x, nor 100
      at 1.0x. The boxes themselves scroll and don't overflow (QA's
      test).
    - The cause is the overlays' layout under a tall snack bar, not
      S05-5's code (`map_overlays.dart` is unchanged since S05-3). An
      older Map tab message as tall, such as "Feeder 4 … added. Your
      filters hide it." with a long name, may do the same; QA didn't
      check them. A release build clips the 4 dp; a debug build shows
      the stripes.
    - QA's "(as built, observation 60)" test pins it. A small fix (clip
      the column, or let the action give way as the bottom card does)
      could join a map story.
61. **"Where it's been" is named before it exists** (S05-5 AC10, S05-13
    AC3; for the analyst and the release).
    - "To change that, use "Where it's been"." closes the Remove box's
      lines, and S05-10's and S05-13's. S05-6, which builds "Where it's
      been", is `Todo` and may slip by the owner's decision.
    - Until it ships, a feature removed today by mistake can be put back
      only from tomorrow ("It's back"), and one that moved today can't be
      ended today. If S05-6 slips, the closing line points to nothing.
    - Nothing to do while S05-6 is planned for v0.5.0. If it slips, the
      closing line should go with it.
62. **The first boundary row's restore in a merge** (the fix batch's
    reading 1; for the sync design pass, beside observation 34).
    - `BoundaryPlaceWrites.insertRow` now restores the first row when it
      is stored. So `storeFromAnotherPhone` brings back a first row this
      phone deleted when another phone sends it live, with the date and
      outline sent and this phone's stamp. Other deleted rows still fail
      on their key (observation 34).
    - Nothing calls it until sync. Delete against live, and whose stamps
      win, are the sync pass's to decide, for the first row as for the
      rest.

### The owner's phone steps (round 13)

S05-5 and S05-8 have no `[manual]` criterion. Good phone checks for the
release:

- **S05-5:** open a feeder's sheet, "Remove", "No longer there": it
  leaves today's map, and "Feeder 4 is off the map from …" shows. Choose
  this year in "Filters": the sheet reads "Removed …" (with "It's back"
  from the next day on); "Put it back". Edit a feature and set "On the
  property since", then choose an earlier year in "Filters" to see it
  gone. At the phone's largest text, with a long name, watch the Map
  tab's buttons while the message shows (observation 60).
- **S05-8:** D05-8's steps. Draw a boundary. On the 2023 map, "Edit
  shape", Save, "It changed later". On today's map, "Delete boundary",
  "Remove it from every year". Draw it again: 2023's map has it. After
  "The property changed" today, "Delete boundary" says "The property has
  had this boundary since today, …".

### Review of the code against CLAUDE.md and the decisions (round 13)

| Rule | Finding |
| --- | --- |
| D35, D38 | "No longer there" is a "not there" row, and "It's back" a row with the last shape. "Delete" stays the soft delete, with the placements and photos |
| D36 | Every path that writes the boundary's first row with no live row uses `firstBoundaryId`, through `_putFirstBoundary`; no second first row is made |
| D40 | The Remove and Back boxes and the form name the place with the dates shown, and a change underneath is refused, writing nothing (QA's real refusals). "Remove it from every year" leaves no date to come back |
| D41 | The form writes the first place's date only when it changed |
| D42, D31 | "On the property since" is one of the form's inputs, snapshotted when the form opens |
| D44 | Every new wait takes and checks its token; the late-answer scan passes |
| D45 | The new writes throw `WriteRefused`; the screens show their messages for it and for an `Exception` |
| S04-43 | Rows for `_remove` and `_back`; the scan and the guard pass |
| `core/domain/` purity | `feature_details.dart` imports only `formatting.dart` from the domain. `placement_changes.dart`, `placement_texts.dart`, `placement_checks.dart` and `boundary_changes.dart` read no clock. `layers_test.dart` passes |
| NFR-15, O18 | Date limits are validations; the advice never blocks |
| O34 | Texts, names and comments are in American English; the spelling tests pass |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | `BoundaryTexts.deleteTitle` and `deleteMessage` are gone (observation 59). None found in S05-5 |
| Obvious bugs | None. Observation 60 is a layout edge outside S05-5's files |

### Sprint 5 (v0.5.0) status after round 13

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-5: **Done** (round 13).
- S05-8: **Done** (round 13), with D05-7 and D05-8 fixed.
- S05-17: **Todo**, moved to the next release with L3.
- S05-11, S05-14, S05-6, S05-26 to S05-29: **Todo**.

**Open defects:** none.

## Round 14: S05-11 and S05-27

On 2026-12-07, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-05`
and `git reset --hard 4350814` ("Merge S05-27 (what a Map link opens)
into sprint-05"). S05-11 is `a6dc20c`, built on `eb0fcf3` and merged as
`42bc40a`. The main session then deleted QA's observation 57 "(as
built)" test (`9572213`) and turned QA's observation 60 test into a
no-overflow test (`8bfe2ac`). S05-27 is `3ed3691`, built on `42bc40a`
with `9572213`. QA touched no file under `app/lib/`. A developer building
S05-14 was running tests on this machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-11 A past year's map: "Add" | 10 | 10 | 0 | 0 | Done |
| S05-27 What a Map link opens: with no date, and while a tool runs | 4 | 4 | 0 | 0 | Done |

- **S05-11 passes.** On a past year, "Add" opens the form for that year.
  The form ends with "When was it there?": "On the property since" Jan 1
  of the year, "Still there today" on, and "Taken down on" Jan 1 of the
  next year once the switch is off. The line and the advice say which
  maps the feature will be on. The dates are validations, and the advice
  never blocks. "Add to the 2023 map?" is the form session's question
  phase, so the form isn't busy while it shows. "Add" writes the feature
  and its rows in one write, and the map stays on the year with its
  message or with 6.3's "Show". "Add" is off on a date. "Edit" from a
  past year says what isn't kept by year.
- **S05-27 passes.** With no date, a link opens the saved view when that
  view has the feature. Otherwise it opens case (c), a visit to the last
  day of the feature's last place, with no "It wasn't on the map" line.
  A link opened while a tool holds unsaved work asks S05-20's question
  first, whatever view it opens. The link's token is checked after the
  question.
- **Observation 57 is closed.** QA's two tests draw "Property boundary"
  from "Add" on 2023 with no boundary that year. Each reaches "Add to the
  2023 map?" with its dated line ("… up to Dec 31, 2023: the maps of 2023
  and earlier." and "… from Jan 1, 2023 until today: the maps of 2023 to
  2026, and today's."), and "Add" writes the row the line names.
- **Observation 60 is fixed** by S05-11's room check in
  `map_overlays.dart`. QA's tests on the Map tab and on `MapOverlays`
  alone show the following. While the tall message shows, "Add" steps
  aside and nothing overflows. Once the message goes, "Add" is back, and
  it and the map's buttons are where they were. With room, the layout is
  unchanged: everything at the bottom is lifted by the message together,
  as before.
- **Time zones.** In `TZ=Australia/Sydney`, the two tests the S05-27
  developer named fail for their fixtures only (below). The second,
  `map_on_date_test.dart`'s "S05-12 AC2 (c): it wasn't there yet and 2023
  is chosen …", should join S05-28's list, and so should eleven in S05-5's
  `feature_sheet_remove_test.dart` that fail the same way (observation
  66).
- No defect. **Observations 63 to 66** are new:
  - 63: while "Add" steps aside, the map's buttons take its row;
  - 64: four texts of a past year's "Add" have no row in "Texts and
    labels";
  - 65: two doc comments in `map_screen.dart` that S05-27 left inexact;
  - 66: twelve more tests that assume CI's zones, for S05-28.
  None needs the owner.

### Results of analyze and test (round 14)

Run from `app/` after `git reset --hard 4350814`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's six changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,101 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,497 passed, 12 skipped, 0 failed** (703 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 235 files, 3,079 passed, 0 skipped (29:04). Shard 2: 234 files, 3,008 passed, 2 skipped (29:44, beside shard 1). Shard 3: 234 files, 3,410 passed, 10 skipped (17:54, started when shard 1 ended, beside the end of shard 2 and QA's zone runs; the S05-14 developer's runs shared the machine). That is the S05-27 handoff's 9,464, QA round 13's 18 merged after it, and QA's 15 (shard 1: 6; shard 2: 1; shard 3: 8). The 12 skipped are the test host's, as in round 13. No shard hung. The shards' only warnings are drift's "database class created multiple times", from older files |
| `TZ=Australia/Sydney` and `TZ=America/Chicago`, targeted | 13 files (the stories' changed test files and QA's): Chicago, 371 passed, none failed. Sydney, 358 passed and 13 failed, every one a fixture written for CI's zones, with the app right (below and observation 66). QA's 15 pass in UTC, Chicago and Sydney |

Logs are in the session's scratchpad:

- `qa-r14-shard1.log` to `qa-r14-shard3.log`, with
  `qa-r14-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds);
- `qa-r14-setup.log` and `qa-r14-analyze.log`;
- `qa-r14-tz-sydney.log` and `qa-r14-tz-chicago.log`: the targeted runs.

QA added 15 tests, all run, none skipped, all formatted, filed by unit
(T1):

- `test/features/map/boundary_change_box_qa_test.dart`, the boundary
  box's QA file, in `group('QA S05-11 (round 14): "Property boundary"
  from "Add" on a past year (observation 57)')` (2). Each draws from
  "Add" on 2023 (the empty card's "Draw boundary" doesn't show there):
  - **A boundary from Jan 1, 2024.** The box reads "The boundary will be
    on the map up to Dec 31, 2023: the maps of 2023 and earlier." "Add"
    writes a new row from the beginning, and the first row
    (`firstBoundaryId`, from Jan 1, 2024) is unchanged. 2009's and 2023's
    maps have the new outline; 2024's and today's keep the old one.
    `properties.boundary` and total acres are unchanged, and no acreage
    is offered.
  - **A boundary off the map from Jun 1, 2022.** The box reads "The
    boundary will be on the map from Jan 1, 2023 until today: the maps of
    2023 to 2026, and today's." "Add" writes a row from Jan 1, 2023 after
    the others. 2021's map keeps the first outline, 2023's and today's
    have the new one, `properties.boundary` is the new one, and the
    acreage is offered.
- `test/features/map/feature_form_past_year_test.dart`, S05-11's form
  file, in `group('QA S05-11 (round 14)')` (4):
  - **The year's end.** On Jan 1, 2027, the 2026 map is a past year.
    Its form has "Taken down on" Jan 1, 2027 (today), valid, with "… from
    Jan 1, 2026 to Dec 31, 2026: the 2026 map only.". "Add to the 2026
    map?" writes the place and the "not there" row from Jan 1, 2027. On
    Dec 31, 2026, a route with `year=2026` opens today's form.
  - **Reading 4.** Put in today, "Taken down on" has no day left. A tap
    opens no picker and the field says "Choose a date after the day it
    was put in". Save is blocked, and with "Still there today" on again,
    Save asks.
  - **A double-tapped Save** opens one box, and "Add" writes one
    feature.
  - **A long name at 2.0x text** (360 x 640 dp, 60 characters): the
    section and the box overflow nothing, "Cancel" and "Add" are hit
    where they show, and the box names the feature in full.
- `test/features/map/map_overlays_test.dart`, `MapOverlays`' file, in
  `group('QA S05-11 (round 14): the action as a snack bar comes and
  goes')` (1). On one screen, the message's height goes 0, 120, too tall,
  then 0:
  - with room, the action, the buttons and the bottom card are lifted by
    the same amount, and the status card stays put;
  - too tall: the action steps aside, nothing overflows, and the buttons
    and the bottom card end 8 dp above the message (observation 63);
  - back at 0, every rectangle is what it was at the start.
- `test/features/map/feature_sheet_remove_test.dart`, where observation
  60's arrangement is, in `group('QA S05-11 (round 14): observation 60 on
  today\'s map')` (2):
  - **2.0x text, a 60-character name:** while "… is off the map from …"
    (today, read in the local zone) shows, "Add" is gone and nothing
    overflows. Once the
    message has gone, "Add" and "Go to my location" are where they were,
    and "Add" opens "Add to the map".
  - **1.0x text:** "Add" stays. It and "Go to my location" are lifted
    together and come back.
- `test/core/domain/map/map_links_test.dart`, `featureLinkOpens`' file,
  in `group('QA S05-27 (round 14)')` (4), each with no date:
  - **Taken down on Jan 1, 2026:** 2025's map has it, so case (a). Today's
    map and 2026's haven't, so a visit to Dec 31, 2025, with no line.
  - **Put in on Jan 1, 2026:** today's map and 2026's have it; 2025's
    hasn't, so a visit to today.
  - **Taken down on Apr 1, 2026:** the current year's map has it, so no
    visit; today's map hasn't, so a visit to Mar 31, 2026.
  - **Removed in 2025 and back in 2026 at another place:** today's map and
    2026's open at the new place, 2025's at the first, with no visit.
- `test/features/map/tool_discard_test.dart`, the tools' question file,
  in `group('QA S05-27 (round 14)')` (2):
  - **Case (c) during a drawing** (Hilltop Ranch, Feeder 2 taken down,
    no date). The question shows once. "Keep editing" keeps the drawing,
    today's map and the camera. "Discard" ends the drawing and opens the
    visit to Feb 29, 2024, with Feeder 2's sheet, the camera on it, and
    no second question.
  - **A link to a deleted feature** during a drawing opens nothing and
    asks nothing; the drawing goes on.

### S05-11 A past year's map: "Add"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `feature_form_past_year_test.dart` S05-11 AC1 (5). A long-press on the 2023 map opens "New point". The form ends with "When was it there?", after the location. "On the property since" reads "Jan 1, 2023", with the clear button and no "Leave blank…" helper. "Still there today" is on. The line reads "It will be on the map from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's.". Off, "Taken down on" reads "Jan 1, 2024" and the line "… to Dec 31, 2023: the 2023 map only."; on again, the field goes. Cleared: "in every year, today's included." and "up to Dec 31, 2023: the maps of 2023 and earlier.". Since Jan 1, 2025, or taken down on Jan 1, 2023 with no "since": "With these dates it won't be on the 2023 map.", and Save still asks. The pickers' limits: "since" from 1900 to today, opened on Jan 1, 2023; "Taken down on" from the day after "since" to today, opened on Jan 1, 2024. `placement_texts_test.dart` S05-11 (3): `yearAddLine`'s forms. QA: the year's end (Jan 1, 2027 on the 2026 map) and 2.0x text with a long name. Read: the defaults are set in `initState` from `PastYearAdd`, the line and advice show only for valid dates, and the advice is `addOffYearAdvice` (`maps.contains(year)`) | PASS |
| 2 | `feature_form_past_year_test.dart` S05-11 AC2 (5). "Since" and "Taken down on" a day after the clock is set back: "Date can't be in the future", no box, nothing written. "Taken down on" not after "since" (Mar 1, 2024 against Jan 1, 2024, and the same day): "Choose a date after the day it was put in" at once, the line hidden, Save blocked; with since Jun 1, 2023 the error goes. The write failing (`Exception`) or refused (`WriteRefused`): "The feature couldn't be saved.", the form stays with its dates, and Save works again. QA: reading 4 (put in today). Read: both fields are checked by `whenThereProblems`, as `addPlaced` checks them, and `_setSince` re-checks "Taken down on" | PASS |
| 3 | `feature_form_past_year_test.dart` S05-11 AC3 (6). "Add to the 2023 map?" with the line ("Feeder 5 will be on the map from Jan 1, 2023 until today: …" or "… to Dec 31, 2023: the 2023 map only."). Nothing is written while it shows. "Add" calls `addPlaced` once with the dates (`DateTime.utc(2023)`, and `takenDown` Jan 1, 2024), and the rows are `('2023-01-01', point)` and `('2024-01-01', null)`. "Cancel" returns to the changed form, and Save asks again. While it shows, `isSaving` is false, `mayPush` is true, and Save is off. Back closes the box with no "Saving…". A pushed reminder isn't dropped, and the box is there on return. A Home reminder asks "Discard changes?", and "Discard" writes nothing. QA: Save tapped twice opens one box and writes one feature. Read: `_save` passes `_askYearAdd` as `FormSession.save`'s `confirm`, so the phase is `asking`, not busy (D42). `canSave` is false while it shows, and `_askYearAdd` checks `asked.still` after the dialog | PASS |
| 4 | `feature_form_past_year_test.dart` S05-11 AC4 (2). Untouched, the form closes with no "Discard changes?". A changed "since" asks, and set back to Jan 1, 2023 it is no change. "Still there today" off is a change, and on again it isn't. A new "Taken down on" counts only while the switch is off. Read: `_inputs` ends with `_since`, `_stillThere` and `_takenDownSaved`. The defaults are set in `initState`, before the session's `start()` takes the snapshot when the guard is first built | PASS |
| 5 | `year_map_test.dart` S05-11 AC5 (3). Saved on 2023: "Feeder 5 added to the 2023 map.", the year card stays, the filter is unchanged and the feature is drawn. With "Only features with work logged" on: "Feeder 5 added. Your filters hide it.", and "Show" saves `MapFilter(year: 2023, onlyWithWork: false)`, the year kept. A line drawn on 2023 is added the same way, and the drawing ends. Read: `_announceAdded` uses `addedToYear` only when the view shows the new feature and `saved.year` is set | PASS |
| 6 | `feature_form_test.dart` S05-11 AC6 (3): `readFormYear` reads 2023, 2025 and 1000. It reads none for null, empty, 2026 (the current year), 2027, 9999, 0999, 999, 20233, signs, fractions, spaces, other scripts' digits and hex. On Jan 1, 2027, 2026 is past, and on Dec 31, 2026 it isn't. `app_routes_test.dart` (2): the routes carry `year` only when given. `feature_form_past_year_test.dart` S05-11 AC6 (5): hand-made routes with 2026, 2027, abc, -2023 and 20233 open today's form, which writes a place from the beginning. QA: the year's end on the screen. Read: `_pushForm` passes `offerPastYearAdd(shownView, today)?.year`, the year in view, read once in `initState` | PASS |
| 7 | `feature_form_past_year_test.dart` S05-11 AC7 (2). "Edit" on the 2023 map's sheet shows "Name, type, activity and notes are the same in every year." (above Type), and "On the property since" still writes the first place's date. On today's map and on 2026's there is no line. Read: `_edit` names the year only for `isPastYear` | PASS |
| 8 | `year_map_test.dart` S05-11 AC8 (1): on the map on Feb 3, 2025 there is no "Add", and a long-press opens nothing; on 2023 "Add" shows. `map_views_test.dart` (1): `addOnIn` is false only for a date. Read: `_openAddSheet`, `_onLongPress` and `MapView.changeable` read `addOnIn` | PASS |
| 9 | `feature_form_past_year_test.dart` S05-11 AC9 (2): `_FeatureFormState._askYearAdd` is on `barSurfaces`, and "Add" and "Cancel" are at least 48 dp. S04-43's scan and guard pass in the shards. QA: the box at 2.0x text | PASS |
| 10 | `year_map_test.dart` "S05-3 AC8, S05-11 AC10" (2). On 2023, added from Jan 1, 2025 (on today's map): "Feeder 5 added. Your filters hide it.", and "Show" saves `MapFilter(onlyWithWork: false)` ("Any year"), as the old test did. On 2025, from Jan 1, 2024 and taken down on Jan 1, 2025: "Show" saves `MapFilter(year: 2024, onlyWithWork: false)`, the last year it was there. The old assertion `MapFilter(year: 2024)` changed by reading 6. Each test has a dated note naming the route it no longer uses. Neither uses `AppRoutes.mapFeature` with no date | PASS |

**What the brief asked to check.**

- **AC3: the box is the session's question phase.** `_save` passes
  `confirm: _askYearAdd` to `FormSession.save`, which moves `_savePhase`
  to `asking` between `check` and `write`. `busy` is only `checking` or
  `writing`, so the guard's `busy` is false while the box shows (D42,
  S05-19 AC7). The developer's tests show what follows: `isSaving` false,
  `mayPush` true, Back closing the box, a pushed reminder kept and a Home
  reminder asking. Save is off (`canSave`) while the box shows, and
  QA's double tap opens one box.
- **AC4: the dates are in the snapshot.** `initState` sets `_since` and
  `_takenDown` from `PastYearAdd` before anything reads `_session`. The
  session takes its snapshot in `start()`, which the guard calls when it
  is first built. `_inputs` lists `_stillThere` and `_takenDownSaved` (the
  date only while the switch is off), so an untouched form is unchanged
  and the AC4 tests show both directions.
- **AC6: the route's year.** `readFormYear` takes four ASCII digits from
  1000 up to the year before today's, as `MapFilter.fromJson` keeps a
  saved year (1000 to 9999), so any year the Map tab can show is one the
  form takes (reading 1). The map passes the year only for a past year
  in view (`offerPastYearAdd`). Both read `todayProvider`, so they agree
  at the year's end (QA's test).
- **AC10: the two moved tests.** Each still asserts the saved filter
  after "Show". The first keeps its value. The second's is
  `MapFilter(year: 2024, onlyWithWork: false)`, because a new feature has
  no work in 2024 and design 6.3 (under the table) turns the switch off
  then (reading 6). The case it used to cover on the screen (the last
  year with work keeps the switch on) is still pinned in
  `map_filter_test.dart` ("… the switch staying on with …") and
  `map_views_test.dart`.
- **`map_overlays.dart`.** `_layout` works out the bottom inset as before
  and hides the action only when `room < 56 + 8`. With the action shown,
  `_laidOut` is the old layout with the same inset, so nothing else
  moves; QA's overlay test compares the rectangles. The property map's
  action is a `FloatingActionButton.extended`, which is 56 dp at any text
  size, and the overview passes no action, so the constant holds for
  both callers. What follows a step aside is observation 63.
- **Observation 57.** `_openAddSheet` reads the boundary the view draws
  (S05-8), so "Property boundary" offers drawing on 2023 when 2023 has
  none, and `_saveBoundary` asks "Add to the 2023 map?". QA's two tests
  (above) replace the deleted one (T3).
- **Decisions and rules.**
  - D35, S05-1 AC4: one `addPlaced` writes the feature, its first place
    and the "not there" row.
  - D40: a new feature has no stored dates to change underneath; the box
    names the dates before the write.
  - D42, D31: see AC3 and AC4.
  - D44: `_askYearAdd` and `_pickTakenDown` take `ask()` and check
    `asked.still` after their waits. The feature form's five waits pass
    the late-answer scan (`late_answer_scan_qa_test.dart`, with a dated
    note).
  - D45: a refusal and a failure show "The feature couldn't be saved.".
  - NFR-15: future dates and "Taken down on" not after "since" block;
    "With these dates it won't be on the 2023 map." is advice and never
    blocks.
  - O50: the box names the year; the card stays.
  - O34: American English in the new texts, names and comments.

**The developer's readings (S05-11).**

| Reading | Verdict |
| --- | --- |
| 1. "A past year the app offers" is any year the Map tab can show: four digits, before today's year, as a saved filter's year reads | **Agreed.** A year saved earlier that "Filters" no longer lists still shows with its card, so "Add" there must open its form. QA's year's-end test shows both sides of Jan 1 |
| 2. The box also shows the form's advice when the dates keep the feature off the year | **Agreed.** It adds 6.3's advice, with no new text, to a box that names the dates, and it never blocks. The row in "Texts and labels" lists the box's lines without it (observation 64) |
| 3. Texts the story doesn't give follow `boundaryYearAddLine`: "since" cleared ("up to Dec 31, 2022: the maps of 2022 and earlier.", "in every year, today's included.") and a date of the current year ("the 2026 map, and today's.") | **Agreed**, for the analyst to add as rows (observation 64). They follow the boundary's approved forms word for word. `yearAddLine` and `boundaryYearAddLine` share a pattern; merging them is a later tidy-up, not needed now |
| 4. "Taken down on" has no clear button; with no day left after "since" a tap shows the error instead of a picker; the date is kept while the switch goes on and off, and isn't in the snapshot or written while on | **Agreed.** QA's test shows the error and no picker; the developer's AC4 test shows the date kept and not counted |
| 5. AC7's line is the form's first; "Edit" from a date has no line | **Agreed.** AC7 and design 6.1 name a past year; a visit shows one feature's dates |
| 6. AC10's second test now expects `onlyWithWork: false` | **Agreed** (design 6.3, under the table; above) |
| 7. Observation 37: "Add" on a past year puts its button on the 2023 map, so QA's first measured case no longer has a whole "Clear" under the chip; the test moved to the second case | **Agreed.** The second case is unchanged by S05-11 and still shows what the observation says. The developer's measurements (the chip over a cut "Clear" at 1.15x) are for the architect, with observation 37. The test keeps "(as built, observation 37)" with a dated note (T3) |

### S05-27 What a Map link opens: with no date, and while a tool runs

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_links_test.dart` "S05-27 AC1: a link with no date" (6). (a): a feature the saved view has opens there at the place it has, with no visit and no line (today's map, a year, an earlier place, a feature with no row). (c): taken down, a visit to the last day of its latest place (Feb 29, 2024; Jun 1, 2025 after a move); not there in the saved year, a visit to today. A bad or future date opens as none. A feature with no place with a shape opens in the saved view at no place. A last place this version can't read: a visit to its last day with no camera move (D16). The S05-12 test changed with its dated note. `map_on_date_test.dart` "S05-27 AC1" (2 of 4): (a) in the saved view, and a deleted feature opening nothing. QA: the year's end (taken down or put in on Jan 1), the current year, and a feature removed and back. Read: `featureLinkOpens` returns `inSaved` for no date when it is set, else falls through to (c) with `notThereOn: day` (null) | PASS |
| 2 | `map_location_test.dart` "S05-27 AC2" (2). The replaced observation 40 test keeps its arrangement (an entry dated Nov 30, then Nov 28, naming Feeder 2). It now expects the visit to Feb 29, 2024, the card, the sheet, the camera on Feeder 2, no line and no "Show"; the Nov 28 half is unchanged. The same entry naming Feeder 1 opens today's map with no visit. `map_on_date_test.dart` "S05-27 AC1, AC2" (4) and the changed "S05-12 AC1, AC2, S05-27 AC2": hand-made routes with no date, or a bad or future one, open as AC1 says, and nothing is saved. Read in the diff: the old test is gone and its name is quoted in the dated note (T3) | PASS |
| 3 | `tool_discard_test.dart` "S05-27 AC3" (10). The replaced observation 47 test keeps its arrangement (a drawing with a point, the Entries tab, a link with no date). The question shows first and the camera hasn't moved. "Keep editing" keeps the drawing, with no sheet, the camera where it was, and nothing written. "Discard" ends it, writes nothing, moves the camera to Feeder 4 and opens its sheet. For each of the four tools with unsaved work and a dated link of case (a): the tool's title, "Keep editing" and "Discard" as above, with no visit card. Each tool with nothing unsaved, and the crosshair, ends with no question and the sheet opens. QA: case (c) during a drawing asks once and opens the visit; a link to a deleted feature asks nothing. Read: `_openLink` asks when `_unsavedToolTitle != null`, before `_setVisit` and the camera move, then `setState(_endTools)` | PASS |
| 4 | `tool_discard_test.dart` "S05-27 AC4" (2): Creek Place made current, and 2023 saved in "Filters", while the question shows. "Discard" opens no sheet, moves no camera and writes nothing. `late_answer_scan_test.dart` "S05-27 AC4" (1): with the check after `_askToDiscardTool` in `_openLink` removed, the scan names `_PropertyMapState._openLink`. The scan passes in the shards with no new exemption. Read: `ask()` is taken before the wait; `asked.still` (property and view), `discard` and `mounted` are checked after it | PASS |

**What the brief asked to check.**

- **`_openLink` asks whenever a tool holds unsaved work** (reading 1,
  decision 9). The condition is `_unsavedToolTitle != null`, not a change
  of view, so a link that keeps the view (AC3) and one that changes it
  (S05-20 AC9) ask in one place. After "Discard", or with nothing
  unsaved, `setState(_endTools)` ends what is left, the crosshair
  included, so `_openFeature` (which returns while a tool runs) opens the
  sheet. A link to a deleted feature returns in `_focusOnce` before
  `_openLink`, so it asks nothing (QA's test). The question is
  `_askToDiscardTool`, S05-20's, so it shares a question already showing
  and adds no dialog to S04-43's list.
- **The token checks.** `_openLink` takes its token before the question
  and checks `asked.still`, `discard` and `mounted` after it.
  `_askToDiscardTool` takes its own token and ends the tools only while
  it is current. The token names the property and the view, not a tool's
  run, so "Discard" ending the tool doesn't make the link's token stale.
  The developer's two AC4 tests change each of the two while the
  question shows. The scan probe fails without the check.
- **The replaced "(as built)" tests.**
  - Observation 40's (`map_location_test.dart`) is replaced by "S05-27
    AC2: an entry dated after this phone's today …", with the same
    entries and dates and the opposite outcome. Its dated note names the
    old test.
  - Observation 47's (`tool_discard_test.dart`) is replaced by the first
    "S05-27 AC3" test, with the same tool, tab and link and the opposite
    outcome. Its dated note names the old test.
  - "S05-20 AC9 (S05-3, S05-12 as built)" lost "as built" (round 9's T3
    note), with a dated note.
- **Decisions and rules.**
  - Design 6.1: a sheet only opens over a view that has its feature,
    except for a feature with no place with a shape (S05-12's reading 8)
    or one whose last place this version can't read (D16), as before.
  - D43: what ends unsaved work asks first.
  - D44: the token is taken before the wait and checked after it.
  - D7, D18: a link saves nothing; the filter stays (tests).
  - `core/domain/` purity: `map_links.dart` reads no clock (`today` is
    passed); `layers_test.dart` passes.
  - O34: American English.

**The developer's readings (S05-27).**

| Reading | Verdict |
| --- | --- |
| 1. `_openLink` asks whenever a tool holds unsaved work, whatever view it opens; `_askBeforeView` is no longer called by it, and its doc still calls itself the one function for every change of view | **Agreed.** This is decision 9. The two docs it leaves (`_askBeforeView`'s, and `_setVisit`'s "Its callers ask first ([_askBeforeView])") are now inexact (observation 65), for S05-6, which is next in `map_screen.dart` |
| 2. A tool whose write runs holds nothing unsaved, so a link asks nothing and ends it; the write finishes, and its token drops what follows | **Agreed**, as noted. It is what a view change already does (`_setVisit`). Read in `_saveBoundary`: a failed write still says "The boundary couldn't be saved." with the token stale, so no failure goes unsaid. A successful write would drop only today's acreage offer. It is reachable only by tapping a link elsewhere during a local write that takes milliseconds |
| 3. AC4's "another property made current" is tested by writing `lastPropertyId` directly | **Agreed.** D25's selector would share this question (`_askingTool`), so it can't make the property current before the link's check. A sync or a later selector would write the setting as the test does |
| 4. "The saved view has it" with no date is `shownIn(saved)`, as case (a) with a date | **Agreed.** One reading for both, and the year's last place on a past year (S05-2 AC4). QA's unit tests add the year's end and the current year |
| 5. No text is new | **Agreed.** The visit card, the sheet and the question are S05-12's and S05-20's; "Texts and labels" needs no row |

**Time zones** (the brief's question). In `TZ=Australia/Sydney`, 13 of the 371 tests in
the 13 files fail, all for the same reason. The test clock is Nov 28,
2026 (or Dec 5, 2026) at 15:00 UTC, which is the next day there, and the
app reads today in the local zone (D2), as it should. The tests expect
the UTC day.

- "S05-7 AC3: the entry form shows the advice …" in
  `map_location_test.dart` expects "Nov 28, 2026". It is one of S05-28's
  thirteen.
- "S05-12 AC2 (c): it wasn't there yet and 2023 is chosen: a visit to
  today …" in `map_on_date_test.dart` expects "Showing the map on Nov 28,
  2026". It isn't on S05-28's list. The S05-27 group in the same file
  derives today in the local zone and passes.
- Eleven in `feature_sheet_remove_test.dart` (S05-5's file, written after
  S05-28's list): nine of the developer's (AC1, AC2, AC5 twice, AC6, AC8,
  AC10 three times) and QA round 13's two (reading 3's second case and
  observation 60's). Each expects Dec 5, 2026 and sees Dec 6, or offers
  "No longer there" because the place shown began "yesterday" there.
  QA's two new tests in that file failed the same way on the first
  Sydney run, so QA made them read today in the local zone (`localToday`);
  they now pass in all three zones.

So S05-28's list should take the second test (the brief's question:
yes) and the eleven in `feature_sheet_remove_test.dart` (observation
66). S05-28 AC3's full Sydney run would find them all, since Sprint 5
stories changed both files. QA fixed none of the developers' or round
13's tests.

### T1 to T3 for the new and changed test files (round 14)

- **T1.**
  - The developers' new files are named for their units:
    `feature_form_past_year_test.dart` (the form opened from a past
    year) and `app_routes_test.dart` (`AppRoutes`). Their other tests are
    groups in their units' files.
  - QA's tests are `group('QA …')`s in their units' files:
    `boundary_change_box_qa_test.dart`, `feature_form_past_year_test.dart`,
    `map_overlays_test.dart`, `map_links_test.dart` and
    `tool_discard_test.dart`. Observation 60's screen tests are in
    `feature_sheet_remove_test.dart`, beside observation 60's own test,
    whose arrangement (`RemoveRanch`) T2 keeps in that file. The round is
    in each name; no file is named for a round.
- **T2.** No new or changed file imports a test file. The developers'
  helpers are in `test/support/` (`past_year_add_helpers.dart`,
  `enterPickerDate`, `YearRanch.open(features:)`). QA's helpers stay in
  their groups. `test_imports_test.dart` passes in the shards.
- **T3.**
  - Gone: observation 57's (deleted by the main session, replaced by
    QA's two tests), and observation 40's and observation 47's (replaced
    by S05-27's tests of the opposite). Observation 60's lost "(as
    built)" with the fix (main session, dated note).
  - "S05-20 AC9 (S05-3, S05-12 as built)" lost "as built"; it was never
    counted (round 9).
  - Neither the developers nor QA added an "(as built)" test.
  - That makes 46: round 13's 50, less 57's, 60's, 40's and 47's.
  - **Those that remain, and why:**
    - Observation 37's stays until the architect answers (S05-11 moved
      it to QA's second measured case, with a dated note).
    - Observation 31's "Remove this change" half and observation 34's
      two stay until the sync design pass.
    - The rest are as in rounds 11 to 13, with the v0.4.0 rounds' as
      listed in round 6.

### Defects (round 14)

None.

### Observations (round 14; not defects)

63. **While "Add" steps aside, the map's buttons take its row**
    (S05-11's `map_overlays.dart`; trivial; for the analyst).
    - This happens only while a message leaves less than 64 dp for
      "Add": at 2.0x text with a long name on a 360 x 640 dp phone
      (observation 60's case). "Add" goes, and the buttons' column and
      the bottom card move down into its row, ending 8 dp above the
      message, 64 dp lower than they sit with "Add" shown. Nothing
      overlaps or overflows. When the message goes, everything is back
      where it was (QA's tests).
    - "Add" can't be tapped while such a message shows, normally 4
      seconds. With TalkBack on, a message with an action ("Show") stays
      until it is dismissed, and "Add" stays hidden with it.
    - Nothing to do for v0.5.0. If the phone check finds the jump odd,
      the column could keep the row empty instead.
64. **Four texts of a past year's "Add" have no row in "Texts and
    labels"** (S05-11's readings 2 and 3; trivial; for the analyst).
    - `yearAddLine`'s forms with "On the property since" cleared ("… up
      to Dec 31, 2022: the maps of 2022 and earlier." and "… in every
      year, today's included.") and for a date of the current year ("…
      the 2026 map, and today's.").
    - The advice "With these dates it won't be on the 2023 map." under
      the box's line.
    - Each follows a row that is already there (the boundary's "Add to
      the 2023 map?" and the form's advice), as the triage's rows for
      S05-8 did. Nothing stored depends on them.
65. **Two doc comments S05-27 left inexact** (reading 1; trivial; for
    S05-6).
    - `_askBeforeView` calls itself "the one function every change of
      the view shown goes through", and `_setVisit` says "Its callers ask
      first ([_askBeforeView])". `_openLink` now asks through
      `_askToDiscardTool` directly.
    - The code is right. S05-6, next in `map_screen.dart`, can reword
      both.
66. **Twelve more tests assume CI's zones** (the S05-27 developer's
    Sydney run and QA's; trivial; for S05-28).
    - `map_on_date_test.dart`'s "S05-12 AC2 (c): it wasn't there yet and
      2023 is chosen: a visit to today …" expects "Nov 28, 2026", which
      is Nov 29 east of UTC+9.
    - Eleven in `feature_sheet_remove_test.dart` (S05-5 AC1, AC2, AC5
      twice, AC6, AC8, AC10 three times, and QA round 13's reading 3 and
      observation 60 tests) expect Dec 5, 2026, which is Dec 6 there.
    - In each the app is right (D2). S05-28 AC2 lists thirteen tests, and
      these aren't among them. Its AC3 run would find them. Adding them
      to AC2's list keeps one list.

### The owner's phone steps (round 14)

S05-11 and S05-27 have no `[manual]` criterion. Good phone checks for
the release:

- **S05-11:** choose 2023 in "Filters" and long-press the map. The form
  ends with "When was it there?". Turn "Still there today" off and Save:
  "Add to the 2023 map?" names Jan 1, 2023 to Dec 31, 2023. "Add": the
  map stays on 2023 with "Feeder 9 added to the 2023 map.". Then "Add",
  "Property boundary" on a year with no boundary. At the largest text,
  with a long name, watch "Add" while a message shows (observation 63).
- **S05-27:** start a line and tap a point, go to Entries, open an entry
  naming a feeder and tap "Location on map": "Discard your drawing on
  …?" asks first. "Keep editing" stays on the drawing; "Discard" opens
  the feeder's sheet.

### Review of the code against CLAUDE.md and the decisions (round 14)

| Rule | Finding |
| --- | --- |
| D31, D42 | The past year's dates are inputs, snapshotted when the form opens; the box is the session's question phase, not busy |
| D35, S05-1 AC4 | One `addPlaced` writes the feature, its first place and its "not there" row |
| D40, O50 | The box names the year and the dates before the write; the boundary's add names its dates too (observation 57's tests) |
| D43 | A link asks before it ends a tool's unsaved work, whatever view it opens |
| D44 | `_askYearAdd`, `_pickTakenDown` and `_openLink` take their token before the wait and check it after; the late-answer scan passes, with S05-27's probe |
| D45 | The form shows "The feature couldn't be saved." for a refusal and a failure |
| Design 6.1, 6.3, 6.10, 6.11 | "Add" is off on a date; "Show" follows 6.3's table; a sheet opens over a view that has its feature; the texts are 6.11's, with observation 64's four |
| S04-43 | A row for `_askYearAdd`; the scan and the guard pass |
| `core/domain/` purity | `feature_form.dart`, `map_views.dart`, `placement_texts.dart` and `map_links.dart` read no clock; `layers_test.dart` passes |
| NFR-15, O18 | Date limits and "Taken down on" after "since" are validations; the off-year advice never blocks |
| O34 | Texts, names and comments are in American English; the spelling tests pass |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | None. `toolsOnIn` now has one reader (the sheet's "Remove" and "It's back"), as its doc says |
| Obvious bugs | None. Observation 65 is two doc comments |

### Sprint 5 (v0.5.0) status after round 14

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-5 and S05-8: **Done** (round 13).
- S05-11 and S05-27: **Done** (round 14).
- S05-17: **Todo**, moved to the next release with L3.
- S05-14 (being built), S05-6, S05-26, S05-28, S05-29: **Todo**.

**Open defects:** none.

## Round 15: S05-14 and S05-6

On 2026-12-07, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-05`
and `git reset --hard 842b391` ("Merge S05-26 (Show property) into
sprint-05"). S05-14 is `d914674`, built on `8bfe2ac` and merged as
`b13db86`. QA round 14 is `e14ba5b`. S05-6 is `8798447`, built on
`b13db86` (before QA round 14 was merged) and merged as `e1a4e66`. S05-26
(`c98208f`, merged as `842b391`) is in the tree but is round 16's. QA
touched no file under `app/lib/`. The round 16 QA agent ran the suite on
this machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-14 A past year's map: "Remove", and "It's back" | 8 | 8 | 0 | 0 | Done |
| S05-6 "Where it's been" | 8 | 8 | 0 | 0 | Done |

- **S05-14 passes.** On a past year, "Remove" asks "Change the 2023
  map?" with "It wasn't there yet", "No longer there" and "Delete", in
  that order. Each dated answer has its two lines, the maps that change,
  "Change date" inside its limits and the advice. An answer not offered
  is replaced by its line, then "To change that, use "Where it's been"."
  once. On a date, "Remove Feeder 4?" offers what today's map would, with
  the maps line. "It's back" works in every view with S05-5's box, and
  the view stays after every save. Failures and refusals show over the
  sheet. The sheet's gate (`toolsOnIn`, `changeable`, `_CantBeChanged`)
  is gone, and nothing reads it.
- **S05-6 passes.** "Where it's been" lists a feature's places newest
  first, with design 6.1's dates and buttons. "Show" opens the view on
  screen, else the saved view, else a visit to the place's last day, and
  never changes the saved filter. "Fix position" and "Fix the outline"
  start the tool for a fix, and its box offers that one answer in every
  view. "Add an earlier place" asks the day, starts the tool from the
  earliest place and writes S05-9's `movedLater` with no view. "Change
  date" is free and shows the order advice. "Remove this change" follows
  the write's rule. The list's own failures show over the list.
- **The merge lost nothing.** `map_links_test.dart` has QA round 14's
  group (4 tests) and S05-6's group (7), each identical to its side.
  `feature_sheet_remove_test.dart` has every test of both sides (58);
  QA round 14's group is byte for byte its side's, and the S05-6 side
  differs only by the `formatDate` import that round 14's group needs.
- **Observation 61 is closed:** S05-6 builds the list the line names,
  and a removal or a move made today is undone with "Remove this change"
  (two tests). **Observation 65 is half closed:** `_askBeforeView`'s doc
  is now right; `_setVisit`'s still names only `_askBeforeView`
  (observation 70).
- **Time zones** (S05-14's reading 9): confirmed. With
  `TZ=Australia/Sydney`, 15 tests of `feature_sheet_remove_test.dart`
  fail, observation 66's 11 and S05-14's 4, each expecting Dec 5, 2026
  where the app rightly reads Dec 6. They belong on S05-28's list
  (observation 67).
- No defect. **Observations 67 to 70** are new. None needs the owner.

### Results of analyze and test (round 15)

Run from `app/` after `git reset --hard 842b391`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's two changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,109 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,655 passed, 12 skipped, 0 failed** (707 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 236 files, 2,882 passed, 0 skipped (24:49). Shard 2: 236 files, 3,293 passed, 9 skipped (29:29, beside shard 1). Shard 3: 235 files, 3,480 passed, 3 skipped (23:00, started when shard 1 ended, beside the end of shard 2 and QA's Sydney run; the round 16 QA agent's runs shared the machine). That is 9,644 on the merge and QA's 11 (shard 1: 8; shard 2: 3). The 12 skipped are the test host's, as in round 14. No shard hung. The shards' only warnings are drift's "database class created multiple times", from older files |
| `TZ=Australia/Sydney`, targeted | 8 files (the stories' test files): 298 passed, 15 failed, every one in `feature_sheet_remove_test.dart` and every one a fixture written for CI's zones (observation 67). QA's 11 pass in UTC and Sydney (`qa-r15-tz-sydney-qa.log`: 11 passed) |

Logs are in the session's scratchpad:

- `qa-r15-shard1.log` to `qa-r15-shard3.log`, with
  `qa-r15-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds);
- `qa-r15-setup.log` and `qa-r15-analyze.log`;
- `qa-r15-tz-sydney.log` (the stories' files) and
  `qa-r15-tz-sydney-qa.log` (QA's tests).

QA added 11 tests, all run, none skipped, all formatted, filed by unit
(T1):

- `test/features/map/feature_sheet_remove_test.dart`, the sheet's
  "Remove" unit, in `group('QA S05-14 (round 15)')` (3):
  - **The year's end.** On Jan 1, 2027 the 2026 map is a past year.
    "Change the 2026 map?" offers "It wasn't there yet" on Jan 1, 2027
    alone (the picker's only day), with "It comes off the 2026 map and
    earlier ones. From Jan 1, 2027 nothing changes." and the advice for
    the two earlier entries. "No longer there" runs from Jan 1, 2026,
    with "Maps that change: 2026 to 2027, and today's." Saved, Feeder 1
    is off 2026's map, on 2027's and today's, and the year stays.
  - **A place with a first day of its own** (Feeder 4, from Mar 1, 2025,
    on the 2025 map). "It wasn't there yet" changes "2025." only, from
    Jan 1, 2026 to today. "No longer there" defaults to Mar 2, 2025, the
    day after the place began, which keeps it on 2025's map, so its line
    names 2026 (AC8's second form by default). Saved, the place takes Jan
    1, 2026, and the entries and the photo are kept.
  - **An area.** One changed on Jan 1, 2024 gets "Food plot 1 changed on
    Jan 1, 2024, so 2023 was its last year with this shape."; one changed
    on Mar 3, 2024 gets "… so it was still there after 2023.", each with
    the closing line once. "It wasn't there yet" on the second dates its
    first shape and leaves the later one.
- `test/features/map/places_sheet_test.dart`, the list's unit, in
  `group('QA S05-6 (round 15)')` (8):
  - **Reading 1, a past year saved.** With 2023 saved, "Show" on Feeder
    2's current place (which 2023's map hasn't) visits today with "Show
    2023". The filter stays 2023, and "Show 2023" goes back to the 2023
    map at the first place.
  - **Reading 1, on a visit.** From an entry's link to May 1, 2023,
    "Show" on the place the visit has keeps the visit. "Show" on the
    current place ends it: today's map (the saved view), no card, the
    camera on the new place.
  - **The year boundary.** Feeder 3 moved on Jan 1, 2024. "Show" on its
    first place ("Until Dec 31, 2023") keeps 2023 when 2023 is saved and
    visits Dec 31, 2023 with "Show 2024" when 2024 is saved.
  - **A removed feature, at the last day allowed.** Feeder 6 (taken down
    on Jun 2, 2023) offers "Add an earlier place" up to Jun 1, 2023. On
    that day the box says "… up to May 31, 2023. From Jun 1, 2023 nothing
    changes." and "Maps that change: 2022 and earlier."; saved, the
    earliest place keeps one day and the removal stays.
  - **AC7 for an area:** "Add an earlier place" failed says "The shape
    couldn't be saved." in the Map tab, and "Edit shape" goes on.
  - **D44:** "Add an earlier place"'s day picked after another property
    became current starts nothing and writes nothing.
  - **"Change date" on a "Removed" row** moved before its place: "That
    is before the place from Mar 1, 2025, so the order of places
    changes.", saved, and Feeder 9 is on today's map again.
  - **2.0x text** on a 360 x 640 dp phone with a 60-character name: the
    list overflows nothing, names the feature in full, and each of its
    nine buttons can be scrolled to and hit.

### S05-14 A past year's map: "Remove", and "It's back"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `feature_sheet_remove_test.dart` S05-14 AC1 (9). On the 2023 map "Remove" opens "Change the 2023 map?", not "Remove Feeder 1?", with "It wasn't there yet" ("It was put in on Jan 1, 2024.", "It comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing changes.", "Maps that change: 2023 and earlier.", "Change date"), "No longer there" ("It was taken down on Jan 1, 2023.", AC8's line, "Maps that change: 2023 to 2026, and today's.", "Change date") and "Delete" ("It was a mistake. It goes from every year."), in that order. The advice counts the entries on each side. The limits: Jan 1, 2024 to today, and Jan 1, 2023 to today. Not offered, with their lines and the closing line once, above "Delete": a feeder that moved in 2024, one somewhere else before, one taken down in 2023 (two lines), one moved on Jan 1, 2024 (S05-10 AC12's line once). "Delete" opens "Delete Feeder 1?" as S05-5 AC3, and "Cancel" writes nothing. `placement_texts_test.dart` (4) and `feature_details_test.dart` (1): the texts and lines. QA: the year's end, a place with a first day of its own, and an area's "changed" lines. Read: `RemoveFeatureDialog` asks `offerNotThereYet` only on a past year and `whyNotOfferedLines` over both offers | PASS |
| 2 | S05-14 AC2 (2). Saved from Jan 1, 2024: the first place takes the date, Feeder 1 is off 2021's to 2023's maps and on 2024's to today's, "Feeder 1 is on the map from Jan 1, 2024." shows in the Map tab, the 2023 map stays, and both entries still name it. With Jul 1, 2025 chosen, the save and the message take it, and the advice ("2 entries before Jul 1, 2025 name Feeder 1. They keep it.") doesn't block. QA: on Jan 1, 2027 and on a place with its own date. Read: `_notThereYet` is `setDate(…, view: question.view)`, through `_saveChange` | PASS |
| 3 | S05-14 AC3 (2). From Jan 1, 2023: a "not there" row, the feature kept, off 2023's, 2024's, 2026's and today's maps and on 2022's, with "Feeder 1 is off the map from Jan 1, 2023.". From Jun 2, 2023: still on the 2023 map, its sheet "Removed Jun 2, 2023" with "It's back" on; off 2024's and today's | PASS |
| 4 | S05-14 AC4 (2). On the map on May 1, 2023, "Remove Feeder 5?" (no "Change the …") offers "No longer there" with today's line, "Maps that change: today's." and "Change date" from Jun 15, 2022 (the day after the place shown began) to today, and "Delete". With Jan 1, 2025 the maps line follows; saved, the visit stays. A place followed by a move offers "Delete" alone, with no line. `placement_changes_test.dart` (1): S05-5 AC10's reason on a visit to today. Read: `_offer` returns no reason for "It wasn't there yet" off a past year | PASS |
| 5 | S05-14 AC5 (2) and the changed S05-5 AC5 test. On the 2023 map, Feeder 6 "Removed Jun 2, 2023" has "It's back" on; its box is "Put Feeder 6 back on the map?", not "Change the 2023 map?", with "Maps that change: 2026, and today's.", "Change date" from Jun 3, 2023; from Jun 3, 2023 the maps line reads "2023 to 2026, and today's." and the row is written; the 2023 map stays. On the map on Mar 1, 2023 the same, and the visit stays | PASS |
| 6 | S05-14 AC6 (9). "It wasn't there yet", "No longer there" and "It's back" on 2023, failed and refused: "The change couldn't be saved." over the sheet, not in the Map tab; nothing written; the sheet works. D40: Feeder 1 moved by another write while the box is open is refused. D04-17: "It wasn't there yet" ending after Creek Place became current pops nothing and says nothing, the change stored; "It's back" refused then still says so. Read: `_saveChange` reads the messengers and the navigator before the wait, sets `_closing`, and pops only while `asked.still` | PASS |
| 7 | S05-14 AC7 (3). Three named rows on `_FeatureSheetState._remove` and `_back` (the boxes are shown by S05-5's two `showDialog` calls). Every button of "Change the 2023 map?" is at least 48 dp; at 2.0x text on a 360 x 640 dp phone it scrolls, overflows nothing, and each button is hit. S04-43's scan and guard pass in the shards | PASS |
| 8 | S05-14 AC1, AC8 (widget): Jan 1, 2023 gives "It comes off the 2023 map …", Jun 2, 2023 "It comes off the 2024 map …" with "Maps that change: 2024 to 2026, and today's.", and Mar 1, 2026 "It comes off today's map. Earlier maps keep it." with "Maps that change: today's.". `placement_texts_test.dart` S05-14 AC8 (2): the line by date, and the line and the maps line read the same years. QA: Feeder 4's default (Mar 2, 2025) names 2026. Read: `noLongerThereSecondLine` is the one function; the boundary's "No boundary from" calls it (`boundary_change_box.dart:368`) | PASS |

**What the brief asked to check (S05-14).**

- **"It wasn't there yet" and its second line** (reading 2). The answer
  writes `places.setDate(…, view: question.view)`. The write runs
  `checkAnswer(notThereYet, view, date)`: the place must be the one that
  view shows and the date inside `offerNotThereYet`'s limits, then
  `applyDate`. The developer's probe (today's view) fails three tests,
  and S05-9's write tests cover the limits. The second line takes the
  last year of `changedDates(…, notThereYet, date).maps`. For a date D
  the place is off every map up to D's year minus one, so the year named
  is the last map that loses it: 2023 for Jan 1, 2024, and 2024 for Mar
  3, 2025, whose 2024 map loses the feature too. The fallback to the year
  shown can't be reached: the limits start on Jan 1 after it. The
  boundary's "No boundary yet" now calls the same function.
- **The deleted gate** (reading 5). `toolsOnIn`, the sheet's `changeable`
  and `_CantBeChanged` (with `FeatureSheetTexts.cantBeChanged`) are gone,
  and nothing in `lib/` or `test/` uses them. "This map can't be changed
  yet." is now only a text that older tests check is absent. The
  boundary's own line ("The boundary can be changed on today's map.") is
  a different row and stays, for a date. The "Texts and labels" row for
  the features' line should go: no screen shows it, and its "before
  S05-10, S05-11 and S05-14 turn them on" has come true (observation 68).
- **AC6, `_saveChange`.** One helper serves "No longer there", "It wasn't
  there yet" and "It's back". It reads the failure messenger, the Map
  tab's messenger and the navigator before the wait, takes `ask()`, sets
  `_closing` (S05-5 AC8), and runs the write through `writeSucceeded`.
  If the route has gone, a failure is still said and nothing is popped
  (D04-17). A failure while the route is current clears `_closing` and
  shows over the sheet. A success pops and says the message in the Map
  tab. The view isn't touched, so a past year or a visit stays. "It's
  back" takes its token before its box and checks it after (D44).
- **Reading 9.** Confirmed: in Sydney the ranch's clock (Dec 5, 2026 at
  15:00 UTC) is Dec 6, and 15 tests of the file fail. They are the 11 of
  observation 66 and 4 of S05-14's: AC1/AC8 "Change date …" (expects
  `lastDate` Dec 5), AC4 "on the map on May 1, 2023 …" (Dec 5), and both
  AC5 tests (Dec 5). Every one expects the UTC day where the app rightly
  reads the local one (D2). The domain tests pass there. They belong on
  S05-28's list beside observation 66's (observation 67). QA's new tests
  read today in the local zone, or set a local noon, and pass in both
  zones. QA fixed none of the developer's tests.
- **Decisions and rules.**
  - D35, D38: "It wasn't there yet" is a date on the first place, "No
    longer there" a "not there" row; "Delete" stays the soft delete.
  - D40: each answer names the place shown with its dates; the box shows
    the dates and maps before the save; QA's and the developer's refusal
    tests.
  - D44: the box's "Change date"s and `_back` check after their waits;
    the late-answer scan passes with no new exemption.
  - D45: the writes throw `WriteRefused`, and the sheet shows its message
    for it and for an `Exception`.
  - O50: the past year's box is titled with the year; "It's back" keeps
    its own title and names the years in its maps line.
  - NFR-15: the limits are validations, in the picker and the write; the
    advice never blocks (AC2's test).
  - O34: American English in the new texts, names and comments; the
    spelling scan passes.

**The developer's readings (S05-14).**

| Reading | Verdict |
| --- | --- |
| 1. The maps line under "No longer there" on a date | **Agreed.** Design 6.11 and "Texts and labels" put the maps line under each answer on a date, and AC4's "what today's map would" reads as the answers and the title. Today's box keeps none (S05-5's reading 2) |
| 2. "It wasn't there yet"'s second line names the last year whose map loses the feature | **Agreed.** It is true for every date (above), it reads the same dates as the maps line (D40), and it is the boundary's "No boundary yet" rule. "Texts and labels" gives only the default's form (observation 68) |
| 3. The lines for an answer not offered sit in its place, above "Delete" | **Agreed.** As S05-5's box and the boundary's delete box; tested |
| 4. Layout: each dated answer is a filled button with its lines, the maps, "Change date" and the advice, 24 dp before the next; "Delete" outlined, with no maps line | **Agreed.** Its line already says "It goes from every year." Every button is at least 48 dp, and the box scrolls at 2.0x |
| 5. "This map can't be changed yet." shows nowhere; `cantBeChanged`, `_CantBeChanged` and `toolsOnIn` are deleted | **Agreed.** No reader is left. Its row in "Texts and labels" should go (observation 68) |
| 6. AC2's advice is the box's, under "It wasn't there yet" | **Agreed.** It is S05-13 AC7's advice, and S05-5 AC2 read its own the same way. Entries' forms show S05-7's advice once the date is saved (S05-7's tests) |
| 7. The sheet closes after a save in every view; the view stays and the camera doesn't move | **Agreed.** S05-5's reading 1, which the triage kept; the tests check the year card, the visit card and the stored year |
| 8. S05-5 AC10's line can't arise on a past year; on a date it holds as built | **Agreed.** A past year's map only draws places that held in that year, and a place that began today didn't. The unit test pins the visit to today |
| 9. Time zones: 11 + 4 tests of `feature_sheet_remove_test.dart` fail in Sydney | **Confirmed**, as above. The four join observation 66's eleven on S05-28's list (observation 67) |

### S05-6 "Where it's been"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `places_sheet_test.dart` S05-6 AC1 (5): Feeder 2's rows newest first ("Since Mar 3, 2024", "Until Mar 2, 2024"), each with "Show", "Fix position", "Change date" and "Remove this change", and "Add an earlier place"; "In every year"; "Removed Jun 2, 2026" over "Mar 1, 2025 to Jun 1, 2026". "Show" on the current place: the list and the sheet close, today's map with no card, the camera on it, the sheet open. On the earlier place: a visit to Mar 2, 2024, drawn there, the sheet's "Here until Mar 2, 2024", the filter unchanged. With 2023 chosen, the 2023 map stays. `place_list_test.dart` (6): every line and button. `map_links_test.dart` S05-6 AC1 (7): `placeShowOpens` in each case. QA (3): a past year saved with the current place, a visit kept and ended, the year boundary. Read: `_fromPlaces` reads the row as stored, and "Show" goes through `_openLink` | PASS |
| 2 | S05-6 AC2 (6): the picker runs to the earliest place's last day (Mar 2, 2024, the day before the next move) or today; the earliest place shows (a visit, the 2023 map, today's map) and "Move" runs from it; the box offers "It moved later" alone, with no "Change date" and no "Fix position", even in the plain case of a point added today; saved, the new row takes the earliest row's date (none) and the earliest takes the day, and "Feeder 2 was here until Jun 13, 2022." shows. An area: "It changed later" alone. "Cancel" on the picker keeps the list; the box's "Cancel" keeps "Move", writing nothing. `place_list_test.dart` S05-6 AC2 (6): the offer and its limits, as `movedLater`'s. QA: a removed feature at the last day allowed, and D44 for the picker. Read: `_writePlace` calls `movedLater` with no view for `earlierOn`, one `change` transaction | PASS |
| 3 | S05-6 AC3 (4) and the two observation 61 tests. "Change date" offers Jan 1, 1900 to today; past the removal it shows "That is after the removal on Jun 2, 2026, so the order of places changes.", saves, and the list shows the new order; a date equal to another's shows "Another place has the same date. …" and the replaced row; a date that keeps the order shows no advice. "Remove this change" soft-deletes the row, and the last place loses the button. No message after either. QA: a "Removed" row moved before its place. Read: `dateOrderAdvice` is computed on the rows before the save; `setDate` and `remove` have no view | PASS |
| 4 | S05-6 AC4 (4). On the current place: today's map, "Move Feeder 2 here?" with "Fix position" alone (not "It moved"), its sentence and maps, and "Fixed where Feeder 2 was from Mar 3, 2024 until today."; the row's shape only. On the earlier place: a visit to Mar 2, 2024, "… up to Mar 2, 2024.", "Maps that change: 2023 and earlier.", and the visit stays. On 2023: "Change the 2023 map?" with "Fix position" alone. An area added today (the plain case): "Fix the outline" alone, and "Fixed the shape of Food plot 1 from Mar 3, 2024 until today." Read: `_confirmMove` and `_saveEdit` ask whenever `from` is set and pass `fixOnly`; `_announceChange` passes it to `changeSavedMessage` | PASS |
| 5 | S05-6 AC5 (2) and the first observation 61 test. A "Removed" row has "Change date" and "Remove this change" only; removing it puts the feature on today's map at the place before. A shape this version can't read shows its dates and "Shape can't be shown in this version", with no "Show" or "Fix position". `place_list_test.dart` S05-6 AC5 (5): every history of up to four rows offers "Remove this change" exactly where `removePlacementProblem` allows it. Read: `_rowOf` sets `show` and `fix` only for a place that counts with a shape this version can read | PASS |
| 6 | S05-6 AC6 (1): the row that doesn't count reads "Replaced: another place has the same date." with "Remove this change" only; removed, no place changes. `place_list_test.dart` S05-6 AC6 (1) | PASS |
| 7 | S05-6 AC7 (8). "Change date" and "Remove this change", failed and refused: "The change couldn't be saved." over the list, which stays and works; nothing written. "Add an earlier place" refused: "The point couldn't be moved." and "Move" goes on. "Fix position" failed: "The point couldn't be moved."; "Fix the outline" failed: "The shape couldn't be saved.", each tool going on. D44: a day picked after another property became current is dropped. QA: an area's "Add an earlier place" failed says "The shape couldn't be saved.", and its picker's late day starts nothing. Reading 6 (below) | PASS |
| 8 | S05-6 AC8 (2): the list's real guard row (`showPlacesSheet`, opened with a move and a replaced row, scrolled to its end) and four named rows on `_confirmMove` and `_saveEdit`; the sheet's "Where it's been" and every button of the list are at least 48 dp. S04-43's scan and guard pass in the shards. QA: 2.0x text with a 60-character name | PASS |

**What the brief asked to check (S05-6).**

- **"Show" and the view** (reading 1). `placeShowOpens` takes the view on
  screen when it shows the feature at that place (a visit kept), else
  the saved view when it does (a visit ended), else a visit to the
  place's last day, or today for a place that holds until today. It
  never saves a filter: QA's test keeps 2023 saved while "Show" visits
  today with "Show 2023". Design 6.1 says "Otherwise the Map tab visits
  the place's last day", and "the same step as an entry's link"; the
  saved view in the middle is that link's rule (S05-12, S05-27). It is
  what Q211's "today's map, with no visit and no card" needs when "Show"
  is tapped during a visit.
- **"Add an earlier place"** (reading 2).
  - The day is asked in the list, with the limits of `movedLater`
    without a view: after the earliest place's first day, up to its last
    day or today. That is AC2's "up to today, and before the next move".
  - Then the earliest place shows as for "Show", and the tool starts from
    its shape.
  - The box is the tool's own title with "It moved later" ("It changed
    later") alone, S05-10's line, the sentence naming the dates the new
    place holds, the maps and the advice, and no "Change date".
  - The write is `movedLater` with no view, in one transaction: the new
    row takes the earliest row's date and that row takes the day.
  - **The words are right.** Design 6.1 (P3) calls "Add an earlier
    place" "the same write as" "It moved later", so its answer, lines
    and message are S05-10's, which "Texts and labels" and 6.11 already
    give. Each line is true here. "It was here until it moved on Jun 14,
    2022." ("here" is the place dragged); "This changes where Feeder 2
    was up to Jun 13, 2022. From Jun 14, 2022 nothing changes."; and
    "Feeder 2 was here until Jun 13, 2022.".
  - The tool's own title is right even on a past year. The day can fall
    before that year, and then its map doesn't change (QA's 2023 test
    shows "Maps that change: 2020 and earlier."), so "Change the 2023
    map?" would be untrue. The maps line names the years, as O50 asks.
  - No "Change date": the day was just picked, and a second picker in
    the box would be a second way to the same field.
  - "Texts and labels" names only S05-10 in those rows (observation 68).
- **"Remove this change" asks nothing** (reading 4). Design 6.1 and 6.11
  give it no question and no message ("the list shows the result"), and
  the write names only its row (D41). A "Removed" row or a date is
  undone in two taps. A row with a shape is soft-deleted, and nothing in
  the app brings back its exact point or outline. Observation 69 notes
  this for the phone check. It isn't a defect: the design is explicit,
  and nothing is lost from the database (D3).
- **AC7's "over the sheet"** (reading 6). "Change date" and "Remove this
  change" write from the list and say their failure over it (tested).
  "Fix" and "Add an earlier place" write from the map's tool after the
  list and the sheet have closed. Their messages are the tools' own, in
  the Map tab, and the tool goes on, which is what 6.11's failure row
  says ("and the tool goes on"). No sheet is open to show it over.
  Agreed; AC7's wording could say so (observation 68).
- **`FeatureSheetResult`, now sealed.** `.move` and `.editShape` stay as
  constants of `FeatureSheetMove` and `FeatureSheetEditShape`, so callers
  compile unchanged. `FeatureSheetPlaces(action)` is new.
  `_openFeature`'s switch names the three types, so a new result must be
  handled. `showFeatureSheet`'s doc still lists only the first two
  (observation 70).
- **`map_screen.dart`'s hunks.**
  - `_showOpening` is `_openLink`'s old tail, unchanged.
  - `_fromPlaces` reads the row's place as stored now and starts nothing
    for a place gone or without a shape. "Show" goes through `_openLink`.
    "Fix" and "Add an earlier place" call `_showOpening` and start the
    tool from `featureAt(stored, place)`.
  - `_startMove` replaces the inline start and sets `_moveFrom` in a new
    `ToolRun`. `_startEdit` sets `_editFrom`. `_endMove` and `_endEdit`
    clear both, so `_endTools`, a view change and a property change drop
    them.
  - `_saveEdit` and `_confirmMove` read `from` before their first wait
    and ask whenever it is set (the plain case included).
    `_writePlace(…, from:)` sends `movedLater` without a view only for
    `earlierOn`.
  - `_fromPlaces` runs after `_openFeature`'s `asked.still`, and while a
    sheet is open no tool runs (`_openFeature` returns while one does),
    so `_showOpening` ends nothing unsaved.
- **Observation 61: closed.** "To change that, use "Where it's been"."
  now names a list that exists. The two tests undo a removal made today
  ("Remove this change" on its "Removed" row: on today's map again) and
  a move made today (back at the place before). S05-5's reading 3's
  second case (no "It's back" on the day of a removal) is now answered
  by the list, as the triage said.
- **Observation 65: half closed, half kept.** `_askBeforeView`'s doc now
  says it is the filter's and the cards' question, that a link asks in
  `_openLink`, and that "Where it's been" opens only while no tool runs.
  That is right. `_setVisit`'s doc still says "Its callers ask first
  ([_askBeforeView])". Its callers are `_setVisitAsking` (which does)
  and `_showOpening`, reached from `_openLink` (which asks
  `_askToDiscardTool`) and from `_fromPlaces` (which asks nothing,
  rightly). The code is right; the doc is kept with observation 70.
- **The guard rows and the scans.** `system_bar_surfaces.dart` opens the
  list for real (a move and a replaced row, flung to its end) under
  `showPlacesSheet`. Four named rows cover the boxes a tool from the
  list shows, on `_confirmMove`'s and `_saveEdit`'s `showDialog` keys,
  cleared by `showDialogSafeArea` as S05-10's rows are. The list's date
  pickers are `pickChangeDate`'s, which needs no row (QA round 14).
  `places_sheet.dart` is scanned by the late-answer scan (only the
  feature form and "Change icons" are skipped), and each of its waits
  (`_changeDate`'s picker and write, `_removeChange`'s write,
  `_addEarlier`'s picker) is followed by `asked.still`, with no new
  exemption. `_openPlaces` checks after the list.
- **Decisions and rules.**
  - D35, D38: every change is a row's date, a row's shape, a new row or a
    soft-deleted row.
  - D40: each list write names its row with the dates as the button was
    tapped, and the tool's box names the place the view shows.
  - D41: "Remove this change" and "Change date" name only their row's
    field.
  - D43: nothing new ends unsaved work. A sheet only opens with no tool
    running, and "Show" still goes through `_openLink`'s question.
  - D44: as above. D45: `writeSucceeded` and the tools' `_written`.
  - D7, D18: no filter is saved by "Show" (QA's test).
  - NFR-15: "Change date" is free and its advice never blocks. "Add an
    earlier place"'s limits are validations, in the picker and the
    write.
  - Design 6.1's table: the buttons of each kind of row (tests).
  - `core/domain/` purity: `place_list.dart` and `map_links.dart` read no
    clock; `layers_test.dart` passes.
  - O34: American English; the spelling scan passes.

**The developer's readings (S05-6).**

| Reading | Verdict |
| --- | --- |
| 1. "Show" picks the view on screen, else the saved view, else a visit to the place's last day; with a past year saved, the current place opens a visit to today with "Show 2023", the filter never changed | **Agreed** (above). QA's tests show the visit to today with "Show 2023", the filter kept, a visit kept and a visit ended |
| 2. "Add an earlier place": the day first, then the tool, its box S05-10's "It moved later" alone under the tool's title, no "Change date"; S05-10's message; hidden when nothing can start | **Agreed**, and the words are right (above). The hidden cases follow `movedLater`'s limits and `canEditShape`. "Texts and labels" should name S05-6 in those rows (observation 68) |
| 3. The advice after "Change date" shows in the list until the next change | **Agreed.** There is no box between the picker and the save, the advice never blocks (NFR-15), and the list shows the result as 6.11 says |
| 4. "Remove this change" asks nothing | **Agreed for v0.5.0**, as the design gives it. A shape removed by mistake can't be brought back exactly from the app (observation 69, for the phone check) |
| 5. "Another row has a shape" counts rows that count, as the write does | **Agreed.** One rule (`removePlacementProblem`), and the list never offers what the write refuses (S05-25). QA round 5 agreed it for S05-9 |
| 6. "Fix" and "Add an earlier place" say a failure in the Map tab; the list's own writes over the list | **Agreed** (above). AC7's words could say so (observation 68) |
| 7. "Fix the outline" isn't offered for an area of several parts; "Show" is | **Agreed.** As the sheet's "Edit shape" (S03-11 AC6); `place_list_test.dart` checks it |
| 8. The list's subtitle is the feature's name | **Agreed.** It is no new text. QA's 2.0x test shows a 60-character name in full |
| 9. Observation 61 is now true | **Agreed; observation 61 is closed** |

### T1 to T3 for the new and changed test files (round 15)

- **T1.**
  - S05-6's new files are named for their units: `places_sheet_test.dart`
    (the list) and `place_list_test.dart` (`place_list.dart`). Its other
    tests are groups in their units' files (`map_links_test.dart`).
    S05-14's are in `feature_sheet_remove_test.dart` (the sheet's
    "Remove"), `placement_texts_test.dart`, `feature_details_test.dart`
    and `placement_changes_test.dart`.
  - QA's tests are `group('QA …')`s in their units' files:
    `feature_sheet_remove_test.dart` and `places_sheet_test.dart`. The
    round is in each name; no file is named for a round.
- **T2.**
  - `RemoveRanch` moved to `test/support/remove_ranch.dart` unchanged (its
    header says so), and both files import it, not each other.
  - QA's helpers stay in their groups; `places_sheet_test.dart` gained an
    import of `core/app/app_routes.dart`, from `lib/`.
  - `test_imports_test.dart` passes in the shards.
- **T3.**
  - Neither developer and not QA added or removed an "(as built)" test.
    S05-14's changed tests (S05-5 AC5's, QA round 13's year boundary, and
    the year map's, the date's, the fixes' and `map_views_test.dart`'s)
    each carry a dated note quoting the old name, and none was "(as
    built)".
  - That leaves round 14's 46. S05-26 adds two "(as built: S05-26's
    reading …)" tests, which round 16 counts.
  - **Those that remain, and why:** as in round 14. Observation 37's
    stays until the architect answers. Observation 31's "Remove this
    change" half and observation 34's two stay until the sync design
    pass: on one phone nothing changes a row under an open list, so S05-6
    doesn't reach them. The rest are as in rounds 11 to 14, with the
    v0.4.0 rounds' as listed in round 6.

### Defects (round 15)

None.

### Observations (round 15; not defects)

67. **Four more tests assume CI's zones** (S05-14's reading 9; trivial;
    for S05-28, with observation 66).
    - In `feature_sheet_remove_test.dart`: "S05-14 AC1, AC8: "Change date"
      under each answer offers its limits; …", "S05-14 AC4: on the map on
      May 1, 2023, "Remove" opens "Remove Feeder 5?" …", and both "S05-14
      AC5" tests ("on the 2023 map, Feeder 6 …" and "on the map on Mar 1,
      2023, …").
    - Each expects Dec 5, 2026 (a picker's last day, or a row dated
      today) from the ranch's clock, Dec 5 at 15:00 UTC, which is Dec 6
      east of UTC+9. The app is right (D2).
    - With observation 66's eleven, that is 15 in this file, every one
      failing in `TZ=Australia/Sydney` (`qa-r15-tz-sydney.log`). Adding
      them to S05-28 AC2's list keeps one list.
68. **"Texts and labels" after S05-14 and S05-6** (readings 2 and 5 of
    S05-14, 2 and 6 of S05-6; trivial; for the analyst).
    - The row "While a feature's tools are off on a past year or a date,
      before S05-10, S05-11 and S05-14 turn them on" ("This map can't be
      changed yet.") should go. No sheet shows it since S05-14, and the
      code and constant are deleted. The boundary's row ("The boundary
      can be changed on today's map.") stays: a date still shows it.
    - "It wasn't there yet"'s second line for a later date ("It comes off
      the 2024 map and earlier ones. From Mar 3, 2025 nothing changes.")
      has only its default form in the row, as AC8's "No longer there"
      had before the first triage.
    - The "It moved later" and "It changed later" rows, and their message
      under "After a change", name S05-10 only. S05-6's "Add an earlier
      place" uses them as they are, without "Change date", under the
      tool's own title.
    - S05-6 AC7 says every failure "shows over the sheet". For "Fix" and
      "Add an earlier place" the tool's message shows in the Map tab and
      the tool goes on, as 6.11's failure row says. A word in AC7 would
      match the code and the tests.
    - Nothing stored depends on these.
69. **"Remove this change" on a row with a shape can't be taken back
    exactly** (S05-6's reading 4; low; for the owner's phone check).
    - One tap soft-deletes the row, as design 6.1 and 6.11 give it (no
      question, no message). "Remove this change" sits beside "Change
      date" in each row's buttons, each 48 dp.
    - A "Removed" row removed by mistake is put back with "No longer
      there", and a date with "Change date". A move removed by mistake
      can only be recorded again ("Move", "It moved" with its date, or
      "It moved later" on its year), dragged to about the old place. An
      outline must be redrawn. The row stays in the database (D3), but
      no screen restores it.
    - Nothing for v0.5.0 unless the phone check finds it easy to hit. A
      question, or an "Undo" on the list, would be the analyst's.
70. **Doc comments after S05-6** (trivial; for the next story in these
    files).
    - `showFeatureSheet`'s doc still says it returns
      `FeatureSheetResult.move`, `.editShape` or null, not
      `FeatureSheetPlaces`.
    - `ShapeChangeDialog`'s doc has a 118-character line
      (`place_change_box.dart:436`), which `dart format` doesn't wrap.
    - Observation 65's other half: `_setVisit`'s "Its callers ask first
      ([_askBeforeView])". `_showOpening` calls it after `_openLink`'s
      question, or with no tool running.
    - The code is right in each.

### The owner's phone steps (round 15)

S05-14 and S05-6 have no `[manual]` criterion. Good phone checks for
the release:

- **S05-14:** choose 2023 in "Filters" and open a feeder put in later:
  "Remove" asks "Change the 2023 map?". Save "It wasn't there yet"
  ("Feeder 4 is on the map from Jan 1, 2024."), and the 2023 map stays.
  Open a feeder taken down earlier: "Removed …" and "It's back". Open an
  entry's "Location on map" for an older date and tap "Remove": "Remove
  Feeder 4?" with "Maps that change: …".
- **S05-6:** on a feeder that moved, "Where it's been": its places,
  newest first. "Show" on the older one visits its last day. "Fix
  position" there asks "Fix position" alone. "Add an earlier place":
  pick a day, drag, "It moved later". "Change date" past another place
  shows the advice. Watch how easy "Remove this change" is to tap by
  mistake beside "Change date" (observation 69).

### Review of the code against CLAUDE.md and the decisions (round 15)

| Rule | Finding |
| --- | --- |
| D35, D38 | "It wasn't there yet" dates the first place; "No longer there" adds a "not there" row; "Add an earlier place" is a new row and a date; "Remove this change" a soft-deleted row; "Delete" stays the soft delete |
| D40 | Every write names its place with the dates shown and is refused when they changed (S05-14 AC6's D40 test; S05-9's refusals). The boxes show the dates and maps before the save |
| D41 | The list's writes name only their row's field |
| D43, D44 | No new path ends unsaved work. Every new wait takes its token and checks it after; the late-answer scan passes with no new exemption |
| D45 | The writes throw `WriteRefused`; the screens show their messages for it and for an `Exception` |
| D7, D18 | "Show" saves no filter; a visit is never saved |
| Design 6.1, 6.3, 6.10, 6.11 | The boxes, the list's rows and buttons, "Show"'s view and the failures follow them, with readings agreed above |
| S04-43 | Rows for the past year's and the date's boxes, the list (opened for real) and the four tool boxes from the list; the scan and the guard pass |
| `core/domain/` purity | `place_list.dart`, `map_links.dart`, `placement_texts.dart`, `feature_details.dart` and `boundary_changes.dart` read no clock; `layers_test.dart` passes |
| NFR-15, O18 | Date limits are validations; the order advice and the entries' advice never block |
| O34 | Texts, names and comments are in American English; the spelling tests pass |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | `toolsOnIn`, `_CantBeChanged` and `cantBeChanged` are gone with no reader left. The features' "This map can't be changed yet." row in "Texts and labels" is now unused (observation 68) |
| Obvious bugs | None. Observation 70 is three doc comments |

### Sprint 5 (v0.5.0) status after round 15

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-5 and S05-8: **Done** (round 13).
- S05-11 and S05-27: **Done** (round 14).
- S05-14 and S05-6: **Done** (round 15).
- S05-26: in QA (round 16).
- S05-17: **Todo**, moved to the next release with L3.
- S05-28, S05-29: **Todo**.

**Open defects:** none.

## Round 16: S05-26

On 2026-12-07, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-05`
and `git reset --hard 842b391` ("Merge S05-26 (Show property) into
sprint-05"). S05-26 is `c98208f`, built on `e14ba5b`. `842b391` also holds
S05-6 (`8798447`, merged as `e1a4e66`), which round 15 verifies with
S05-14 at the same time; this round doesn't judge either. QA touched no
file under `app/lib/`. Round 15's QA agent was running the suite on this
machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-26 "Show property" (optional) | 7 | 7 | 0 | 0 | Done |

- **S05-26 passes.** A house under "Go to my location", styled like it,
  reads "Show property". One tap makes one camera move, on the tap: the
  boundary the view draws, else today's, fit as the start fits it; else
  the placed point, else the address's point, at zoom 15. Features never
  count, an unreadable boundary falls through (D16), and an unreadable
  placed point gives no button. It is hidden with none of the three, and
  off while a position is being found. On a past year or a date, and
  while any tool runs, only the camera moves: nothing is asked or
  written.
- **Reading 1 is confirmed, and it is not S05-26's** (D05-15). QA
  exported `e14ba5b` into the scratchpad (`git archive`, no button) and
  measured the same 2.4 dp overflow of the crosshair bar at 640 x 360 dp
  and 2.0x. It is wider than the handoff says: every text size from 1.0x,
  "Move"'s bar too (the same `CrosshairBar`), every 360 dp tall landscape
  phone, and 18.4 dp on a 320 dp tall one. The bar's fixed part is 92 dp
  and D03-140's cap is 40% of the body. The developer's two crosshair
  tests accept exactly that one overflow; they now name D05-15 (T3).
- **Reading 2 is confirmed, and it reaches further** (observation 80).
  The longest of S03-9 AC3's messages is "Location is off for …", not
  the timeout. With it, a 320 x 568 dp phone at 1.3x text, the largest
  Android 13 offers, is enough; with any of the three, 1.5x. 320 x 711
  and 340 x 640 dp phones reach it at 2.0x. Shape editing does too (no
  crosshair there, but "More" overflows). With three buttons none of
  these overflow. It is the story's "if AC6 can't hold" case: the button
  stays and the analyst decides.
- **One more pre-existing defect, D05-15's neighbor** (D05-16): with
  "Location is off for …" at 320 x 568 dp and 2.0x, S04-32 AC2's own
  case, the drawing and editing bars overflow by 20 dp, and "Cancel" and
  "Finish" sit 10.4 dp under the message, with or without the button.
  S04-32's tests used the shorter timeout message as "the longest".
- **Defects D05-15 and D05-16** (minor, both pre-existing, neither
  S05-26's) and **observations 80 and 81** are new. None needs the owner.

### Results of analyze and test (round 16)

Run from `app/` after `git reset --hard 842b391`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's three changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,109 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed but one timing check, which passed alone: **9,656 passed, 12 skipped, 1 failed under load** (707 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 236 files, 2,878 passed, 0 skipped, 1 failed (28:25). Shard 2: 236 files, 3,298 passed, 9 skipped (32:48, beside shard 1). Shard 3: 235 files, 3,480 passed, 3 skipped (18:50, started when shard 1 ended, beside the end of shard 2 and QA's zone runs; round 15's runs shared the machine). The failure is "QA S03-8 AC16: the full-size seeded property …" in `map_performance_seed_round9a_qa_test.dart`: `buildMapScene` took 618 ms against its 500 ms bound while three suites ran. Nothing in it changed since `e14ba5b`; run alone afterward it passed (`qa-r16-rerun-perf.log`). The total includes S05-6's tests, merged in `842b391`, and QA's 13 (shard 1: 5; shard 2: 8). No shard hung |
| `TZ=Australia/Sydney` and `TZ=America/Chicago`, targeted | The two `show_property_test.dart` files and the layout file's S05-26 tests (QA's included): Sydney, 49 and 9 passed; Chicago, 49 and 9 passed. None failed |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-r16-shard1.log` to `qa-r16-shard3.log`, with
  `qa-r16-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds);
- `qa-r16-setup.log` and `qa-r16-analyze.log`;
- `qa-r16-probe.log`, `qa-r16-probe2.log` to `qa-r16-probe5.log`: QA's
  layout measurements (a probe file, deleted before the shards);
- `qa-r16-e14-probe.log`: the same measurements on `e14ba5b`, exported
  to `qa-r16-e14/` (no button);
- `qa-r16-tz-sydney.log` and `qa-r16-tz-chicago.log`.

QA added 13 tests, all run, none skipped, all formatted, filed by unit
(T1), and renamed three of the developer's (T3):

- `test/core/domain/map/show_property_test.dart`, `showPropertyTarget`'s
  file, in `group('QA S05-26 (round 16): showPropertyTarget')` (4):
  - **Reading 4:** a point from the boundary with no boundary passed
    gives none.
  - **Reading 3:** a boundary whose points are all one point gets
    `mapStart`'s own target, `MapStartFeaturePoint`.
  - **A boundary in two parts** is fit to both parts' bounds.
  - **A readable placed point with an unreadable address's point** gets
    the placed point.
- `test/features/map/show_property_test.dart`, the button's file, in
  `group('QA S05-26 (round 16)')` (5), on the fake surface:
  - **A boundary that ended** ("No boundary from" Jan 1, 2024; nothing
    else): no button on today's map or on 2024's, though the map isn't
    empty; on 2023's, that year's outline. With a point placed, 2023
    keeps its outline and today's map centers on the point (observation
    81).
  - **The year of a change:** on 2024 (changed on Jan 1, 2024) the fit is
    that year's outline, on 2023 the one before.
  - **D16 on the screen:** an unreadable placed point with an address's
    point shows no button and no marker; an unreadable boundary with a
    placed point centers on the point.
  - **AC7:** after a change of property (the title's switcher) the
    button shows the new property's point; the overview ("All
    properties") has no "Show property" and keeps "Show all properties".
- `test/features/map/map_overlays_layout_test.dart`, the layout file, in
  `group('QA S05-26 (round 16)')` (4):
  - **D05-15, "(as built)"** (3): the bar of "Point at the center of the
    map" and "Move"'s bar at 640 x 360 dp, and the first at 568 x 320 dp,
    all at 1.0x on a property with no place (so no "Show property"):
    the bar's only overflow is its own, by exactly 2.4 dp or 18.4 dp, and
    the bar is 92 dp less that.
  - **Observation 80, "(as built)"** (1): drawing at 320 x 568 dp and
    1.3x with "Location is off for …": with the button, four in a row,
    "Zoom in" and "Zoom out" over the crosshair's square, and "More"
    overflows (its pill, alone); without it, three in a row, only "Zoom
    in" over the square, nothing overflows. When the message goes,
    nothing overflows either way.
  - The developer's three "(as built)" tests were renamed, each with a
    dated note: the two crosshair halves of "S05-26 AC6: offline on a 640
    x 360 dp phone …" now say "(as built, D05-15: S05-26's reading 1 …)",
    and reading 2's test "(as built, observation 80: S05-26's reading
    2)". Their bodies are unchanged.

### S05-26 "Show property" (optional)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `test/core/domain/map/show_property_test.dart` "S05-26 AC1" (16), read: the view's boundary first; a past year's differing boundary; a past year with none gets today's before either point; the placed point, the address's, placed over address; none; an unreadable boundary falls through, the view's to today's too; an unreadable placed point gives none, never the address's; an unreadable address's point gives none; on today's map the same as `mapStart` for a boundary and for a placed and an address's point; features and a placed point get the point, not the features' fit. QA (4): readings 3 and 4, two parts, an unreadable address beside a placed point. QA's screen tests: D16 for both, and a boundary that ended. Read: `showPropertyTarget` takes no features; it fits through `mapStart(boundary:, features: const [], visible: const [], mapPoint: null)`, so the fit can't differ from the start's; the switch accepts only `placed` and `address` sources with a point, so `propertyMapPoint`'s `unreadable` (which it gives for a bad placed point even with an address) yields none. `mapViewProvider` passes the view's `area` (null when unreadable, `boundaryIn`) and `todaysBoundary`'s `area`, read from the same column as `propertyMapPoint`'s | PASS |
| 2 | `test/features/map/show_property_test.dart` "S05-26 AC2" (8): the button right under "Go to my location" (same left, 8 dp below), 48 x 48 dp target and filled shape, the same fill color, an icon other than `my_location`, light and dark; "Show property" read by a screen reader with a tap action, and `androidTapTargetGuideline` and `labeledTapTargetGuideline` pass; after a pan and zoom, one move each: `FitToBounds` of the boundary, `CenterOn(placed, 15)` with the marker there, `CenterOn(address, 15)` with the approximate marker; each tap one move and none after; the move counted before any frame is pumped (D46). Read: `_showProperty` calls `_controller.move(startMove(target))` directly; `_fitTo` (the post-frame path) isn't used | PASS |
| 3 | `show_property_test.dart` "S05-26 AC3" (5): none of the three, with and without features: no button, the three others as before and "Go to my location" on; a point placed then removed; a boundary, then the boundary, the placed point and the address's point removed one at a time (the target following each); a boundary drawn with "Draw boundary". QA: a boundary that ended has no button on today's map. Read: the button is built only when `view.propertyTarget` isn't null, inside `more:` | PASS |
| 4 | `show_property_test.dart` "S05-26 AC4" (4) with `YearRanch`: 2023 with its own boundary (that year's fit; the card, the drawn features, the saved filter and every stored row unchanged); 2023 before the boundary was drawn (today's fit, rows unchanged); 2023 with no boundary in any year (the placed point); a visit to Feb 3, 2023 (that day's boundary; the card and its text, Feeder 1's old place, the filter and every row unchanged). QA: the year of a change (2024 and 2023), and a boundary that ended. Read: `_showProperty` writes nothing and calls no `_setVisit` or filter save; `storedRows` covers the properties, boundaries, features, placements, settings and change log | PASS |
| 5 | `show_property_test.dart` "S05-26 AC5" (7): for each of the five tools (a line with a point, the boundary's drawing with a point, "Move" dragged, a shape edit with a vertex moved, "Point at the center of the map"): one move to the placed point; the bar and the work kept; no S05-20 question and no dialog; no row written; the crosshair's point then placed. "Go to my location" and "Point at my location" waiting: the button's `onPressed` is null, a tap moves nothing, and it is on again after. Read: `withScene` copies `propertyTarget` (the developer's probe 4); `_showProperty` returns while `_busy` as well as the button being off | PASS |
| 6 | `map_overlays_layout_test.dart`: "S05-26 AC6: offline on a 640 x 360 dp phone at text scale 2.0" (4, light and dark, no tool and the crosshair): each of the four buttons whole on the map, at least 48 dp (target and shape), none over another, the status cards, the credit, "Add" or the crosshair's square; in D03-111's columns (no tool: map 224 dp, 2 columns of 2; crosshair: map 134.4 dp, 4 columns of 1). No tool: nothing overflows. With the crosshair the bar's own 2.4 dp overflow is accepted narrowly (one exception with that text, and exactly one overflowing flex, the bar's) and is D05-15, measured the same on `e14ba5b` without the button. The S03-8/S03-9 matrix, the drawing tools' matrix, S03-13's legend case and S03-32 AC6's snack bar and crosshair checks (320 x 568 and 360 x 740 dp, 1.0x to 2.0x, both themes) pass `place: true` and list "Show property" from `mapButtonTips`, each with a dated note; the matrix also checks it is absent with no place. QA's probe of these sizes and 360 x 640 and 393 x 851 dp found nothing else. Reading 2's case is outside the sizes and modes AC6 lists (observation 80) | PASS |
| 7 | The shards pass with `test/features/map/map_overlays_test.dart` (S05-15's tests, QA's "(as built, observation 37)" test among them), the overview's fit files (S04-46, S04-50) and the overview's button tests, none changed by `c98208f` (`git diff e14ba5b 842b391 --stat`: of the test files only `map_overlays_layout_test.dart` and the two new ones are S05-26's). `overview_map.dart` is unchanged; QA's test shows the overview has no "Show property". S04-43's guard and scan pass with no new row (`system_bar_surfaces.dart` changed only in S05-6's commit); the late-answer scan passes with no new exemption (`c98208f` touches no `test/support/` file; `_showProperty` is synchronous) | PASS |

**What the brief asked to check.**

- **AC6 and reading 1.** QA's export of `e14ba5b` (no button), offline at
  640 x 360 dp and 2.0x on a property with a boundary: no tool, nothing
  overflows; with "Point at the center of the map" the map is 134.4 dp,
  the bar 89.6 dp (190.4 to 280), and "A RenderFlex overflowed by 2.4
  pixels on the bottom", the bar's column. So it is not S05-26's. QA's
  probe then found it at every text size from 1.0x, for "Move"'s bar
  too, at 640, 740 and 800 x 360 dp alike, and by 18.4 dp at 568 x 320
  dp: the bar's fixed part (92 dp) is more than 40% of any landscape body
  under 230 dp. At 360 dp the buttons paint into the bar's 12 dp bottom
  padding and stay whole; at 320 dp they reach 6.4 dp past the bar. The
  app doesn't lock the orientation, so any phone turned sideways meets
  it. The developer's two crosshair tests accept exactly one exception
  whose text is the 2.4 dp one and exactly one overflowing flex, the
  bar's, then check every button; any other overflow fails them. They
  now name D05-15 (T3).
- **Reading 2.** Measured with the developer's case (320 x 568 dp, 2.0x,
  drawing an area, the timeout message): map 146.4 dp, the four buttons
  in one row, "Zoom in" and "Zoom out" over the crosshair's square, and
  the "More" pill overflowing by 31 dp; at `e14ba5b` the same screen has
  three in a row, only "Zoom in" over the square (QA round 5's "cramped
  case, today") and no overflow. QA's probe across sizes, text sizes and
  all three of S03-9 AC3's location messages (observation 80):
  - 360 dp wide phones (360 x 640, 360 x 740) and 393 x 851 dp: never.
  - 320 x 568 dp: with "Location is off for …" (the longest, 113
    characters) from 1.3x (8.7 dp); with the other two from 1.5x (15 dp),
    1.75x (23 dp), 2.0x (31 dp).
  - 320 x 600 and 320 x 640 dp from 1.75x; 320 x 690 and 320 x 711 dp at
    2.0x with "Location is off …"; 340 x 640 dp at 2.0x (11 dp).
  - Shape editing on the same phones: "More" overflows the same (no
    crosshair there).
  So a real phone reaches it: 320 dp wide is a 360 dp phone with its
  display size one step up, or an older 4.5-inch phone, and 1.3x is the
  largest font before Android 14. The messages are the app's own, shown
  when "Add my position" or "Go to my location" fails during a drawing
  or an edit. Each lasts about 4 seconds (none has an action), and
  everything is back once it goes.
- **AC1's order and fall-throughs.** See AC1. The screen agrees with the
  function: QA's test of an unreadable placed point with an address's
  point shows no button and no marker, as `propertyMapPoint` gives
  `unreadable`.
- **AC4.** A past year and a date keep the view, the card, the saved
  filter and the visit; `storedRows` is unchanged after the tap.
- **AC5.** Only the camera moves with each of the five tools; nothing is
  asked or written. The button is off while `busy`, and `_showProperty`
  returns while `_busy` too.
- **AC7.** As in the table. QA's "(as built, observation 37)" test is
  unchanged and passes in shard 1.
- **The `pumpMap` change.** `place` defaults to false and its only
  effect is a placed point in `Mode.showsProperty` modes. Eight other
  files call `pumpMap` (`map_messages_test.dart`,
  `map_messages_round5_qa_test.dart`, `add_point_round10b_qa_test.dart`,
  `empty_card_layout_test.dart`, `empty_card_layout_qa_test.dart`,
  `feature_sheet_round11a_qa_test.dart`,
  `legend_layout_round13a_qa_test.dart`,
  and `map_overlays_round10b_qa_test.dart`;
  `map_screen_round9a_qa_test.dart` has its own `pumpMap`), all without
  `place`, so they run as before.
  Each already imports `map_overlays_layout_test.dart` and is on
  `test/test_imports_allowed.txt` (lines 134 to 358); `c98208f` adds no
  test-to-test import, and the two new files import only `test/support/`
  (T2; `test_imports_test.dart` passes in the shards). As the handoff
  says, with `place` on by default S04-32 AC2's nine tests in the first
  two files would meet reading 2.
- **Decisions and rules.**
  - O59: the boundary, else the placed point, else the address; a camera
    move only, not directions.
  - D16: an unreadable boundary falls through; an unreadable placed point
    gives none.
  - D21: the button says what to show through `startMove`
    (`core/map/map_surface.dart`); no flutter_map type leaves
    `core/map/surface/`.
  - D37: the view's boundary on a past year or a date.
  - D46: the move is made on the tap, with no post-frame callback, and
    infers nothing about who moved the camera.
  - `core/domain/` purity: `show_property.dart` imports only
    `geometry.dart`, `inner_point.dart` and `map_filter.dart`;
    `layers_test.dart` passes.
  - NFR-5: 48 dp, the guidelines pass.
  - O34: American English in the new text, names, comments and tests.

**The developer's readings (S05-26).**

| Reading | Verdict |
| --- | --- |
| 1. With the crosshair's bar at 640 x 360 dp and 2.0x, the bar overflows by 2.4 dp; the same at `e14ba5b`; not S05-26's | **Confirmed independently, and wider** (above). It is D05-15, a pre-existing defect of D03-140's cap, outside the story's files. AC6's buttons hold, so AC6 passes for S05-26; the two tests accept exactly that overflow and now name D05-15 |
| 2. At 320 x 568 dp and 2.0x, drawing with the longest message, four buttons in one row: "Zoom in" and "Zoom out" over the crosshair, "More" overflows by 31 dp; both clear when the message goes | **Confirmed, and wider** (observation 80): from 1.3x with "Location is off for …", the longest message, and on 320 x 711 and 340 x 640 dp at 2.0x; in shape editing too. It is the case the story's notes foresaw: the button stays and the analyst decides. The test now names observation 80 |
| 3. A boundary whose points are all one point gets `MapStartFeaturePoint` (zoom 17), as `mapStart` gives | **Agreed.** "As `mapStart` fits a boundary" is the start's own result, so the two can't disagree; QA's unit test pins it. The app's drawing refuses an area with no size, and no import of boundaries exists yet |
| 4. A point from the boundary comes only with today's boundary; were the two to disagree it gives none | **Agreed.** Both are read from `properties.boundary`. QA's unit test pins none |
| 5. The fit's padding is the start's, so the status cards may cover the top of the boundary at large text | **Agreed.** As at the start; D46's insets (review L3, next release) would reach both |
| 6. "Point at the center of the map" goes on after the move, so its point lands where the property is | **Agreed.** The tool's work is the camera's center, which the user asked to move; nothing is placed until "Place point" |
| 7. With `place`, the layout fixtures draw a property marker and the legend has a "Property location" row; other files' three-button lists run with no place | **Agreed** (above). AC6 names only `map_overlays_layout_test.dart` |
| 8. The icon is `Icons.home`, the property marker's house | **Agreed.** The Home tab's `home_outlined` sits in the navigation bar, not beside it |
| 9. The two new files pass in Sydney and Chicago | **Confirmed**, with QA's tests (above) |

### T1 to T3 for the new and changed test files (round 16)

- **T1.** The developer's new files are named for their units
  (`show_property_test.dart` under `core/domain/map/` for
  `showPropertyTarget`, and under `features/map/` for the button). QA's
  tests are `group('QA …')`s in those two files and in the layout file.
  The round is in each name; no file is named for a round.
- **T2.** No new or changed file adds an import of a test file. QA's
  helpers stay in their groups; the widget group imports only `lib/`
  (`property_title.dart`, `overview_map.dart`, `overview_sheet.dart`).
- **T3.**
  - New "(as built)" tests: the developer's three (reading 1's two
    crosshair halves and reading 2's), now naming D05-15 and observation
    80, and QA's four (three for D05-15, one for observation 80). Each
    fix's story deletes its tests.
  - That makes 53 after round 14's 46, before what round 15 adds or
    removes for S05-14 and S05-6.
  - **Those that remain, and why:**
    - D05-15's five and observation 80's two stay until the analyst
      schedules their fixes.
    - Observation 37's stays until the architect answers.
    - Observation 31's "Remove this change" half and observation 34's
      two stay until the sync design pass.
    - The rest are as in rounds 11 to 14, with the v0.4.0 rounds' as
      listed in round 6.

### Defects (round 16)

| ID | Story | Severity | Steps or failing test | Expected | Actual |
| --- | --- | --- | --- | --- | --- |
| D05-15 | S03-32 / D03-140's cap (`_MapBody.maxBarHeight`), found under S05-26 AC6; not S05-26's | minor | Turn any phone 360 dp tall (or less) sideways, at any text size. Start "Point at the center of the map", or a feeder's "Move". QA's tests: "QA S05-26 AC6 (round 16, as built, D05-15)" (3) in `map_overlays_layout_test.dart`, and the crosshair halves of "S05-26 AC6: offline on a 640 x 360 dp phone …" | The bar fits its prompt's gap and its 56 dp buttons; nothing overflows (D03-140, S05-26 AC6) | The bar's fixed part is 92 dp (12 + 12 padding, the 12 dp gap, 56 dp buttons). The cap on a landscape body is 40% of it: 89.6 dp of 224 dp, so the bar's column overflows by 2.4 dp (the buttons paint into the bottom padding); at 320 dp tall, 73.6 dp of 184 dp, 18.4 dp, and the buttons reach 6.4 dp past the bar. The same at `e14ba5b`. Fix: a cap of at least the bar's fixed part (`max(40% of the body, 92 dp + the bottom inset)`), which leaves the map 132 dp at 360 dp tall; or 8 dp padding when capped |
| D05-16 | S04-32 AC2 (the tool bars lift over a message); not S05-26's | minor | On a 320 x 568 dp phone at 2.0x text, draw an area (or edit a shape) and tap "Add my position" with location permission denied, so "Location is off for Wildlife Plan Tracker. Allow it in Android Settings, or long-press the map to place the point." shows. Measured by QA's probe (`qa-r16-probe5.log`) | "Cancel" and "Finish" (or "Save") sit above the message, whole and tappable (S04-32 AC2) | The message is 268 dp tall; the bar, capped in the body less the message, is 65.6 dp, and its column overflows by 20 dp: "Cancel" and "Finish" run 10.4 dp under the message, 45.6 dp of them showing. The map is 98.4 dp. With the shorter "Turn on location …" it overflows by 4.1 dp and the buttons stay whole. The same with or without "Show property". S04-32's tests use the timeout message, which they call S03-9 AC3's longest; it isn't. Fix with D05-15's cap (the bar's fixed part wins over the map's least height), and the tests' "longest message" changed to the denied one |

### Observations (round 16; not defects)

80. **"Show property" crowds the map's buttons under a long message on a
    320 dp wide phone** (S05-26's reading 2; minor; for the analyst, as
    S05-26's notes say).
    - While drawing or editing with a location message showing, the map
      is too short for two rows, so the four buttons take one. "Zoom in"
      and "Zoom out" cover part of the crosshair's square (only "Zoom
      in" did with three, QA round 5), and the status cards keep 80 dp,
      so S05-15's "More" pill overflows by 8.7 to 31 dp.
    - Where: 320 x 568 dp from 1.3x with "Location is off for …" and
      from 1.5x with the other two messages; 320 x 600 to 640 dp from
      1.75x; 320 x 690 to 711 dp and 340 x 640 dp at 2.0x. Never on 360
      dp wide phones. Shape editing overflows the same, with no
      crosshair to cover.
    - It lasts while the message shows (about 4 seconds); nothing is
      lost, and everything is back when it goes.
    - Fixes, smallest first: "Show property" steps aside while a tool's
      bar is lifted over a message, as "Add" steps aside under a tall
      message (S05-11), which brings back round 5's three-button layout;
      or the "More" pill fits its column (a smaller label or `FittedBox`
      below about 111 dp at 2.0x). The second leaves "Zoom out" over the
      crosshair.
    - QA's "(as built, observation 80)" test pins the 1.3x case and that
      three buttons don't overflow; the developer's pins the 2.0x case.
81. **A property whose boundary ended has no "Show property" on today's
    map** (S05-26 AC1, AC3; trivial; no change).
    - With "No boundary from" a date and no point, today's map draws its
      features and no button, while a past year's map with the old
      outline has it. As AC1 says: today's map has no boundary, and the
      ended one isn't where the property is now.
    - Placing a point on the map gives today's map the button; the empty
      card isn't shown, so "Place on map" is reached from Property
      details only.
    - QA's test pins it. Worth a look on a phone; nothing to change for
      v0.5.0.

### The owner's phone steps (round 16)

S05-26 has no `[manual]` criterion. Good phone checks for the release:

- Open a property with a boundary on the Map tab, pan and zoom far away,
  and tap the house under "Go to my location": the map fits the
  boundary. On a property with only a placed point (or an address) it
  centers on the marker at about a mile across. On a new property there
  is no house.
- Choose 2023 in "Filters" on a property whose boundary changed, and tap
  the house: 2023's outline. Start a drawing, tap a point, pan away and
  tap the house: the drawing is still there and nothing asks.
- Turn the phone sideways and start "Point at the center of the map":
  look at the bar's buttons (D05-15).
- At the largest text on a small phone, draw an area and turn location
  off, then tap "Add my position" (observation 80, D05-16).

### Review of the code against CLAUDE.md and the decisions (round 16)

| Rule | Finding |
| --- | --- |
| O59 | The boundary, else the placed point, else the address; the camera only |
| D16 | Unreadable boundaries fall through; an unreadable placed point gives none (QA's screen tests) |
| D21 | `startMove` gives a `CameraMove`; no map-package type outside `core/map/surface/` |
| D37 | On a past year or a date, the boundary that view draws |
| D46 | One move on the tap, no post-frame callback, nothing inferred about who moved the camera |
| S04-43, S05-18 | No dialog, sheet or screen is new; no guard row; the late-answer scan has no new exemption |
| `core/domain/` purity | `show_property.dart` is pure Dart with no clock; `layers_test.dart` passes |
| NFR-5 | 48 dp each way; the tap-target and labeled-tap-target guidelines pass |
| O34 | American English in the new text, names, comments and tests |
| Offline, secrets, packages | Nothing needs the network, there are no secrets, and no package was added |
| Dead code | None. `onShowProperty` is nullable, but the one caller always passes it |
| Obvious bugs | None in S05-26's code. The layout test's `debugPrint` of the AC6 columns adds a line per run to the logs (harmless) |

### Sprint 5 (v0.5.0) status after round 16

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-5 and S05-8: **Done** (round 13).
- S05-11 and S05-27: **Done** (round 14).
- S05-26: **Done** (round 16).
- S05-14 and S05-6: **Done** (round 15).
- S05-17: **Todo**, moved to the next release with L3.
- S05-28, S05-29: **Todo**.

**Open defects:** D05-15 and D05-16 (minor, both pre-existing, for the
analyst to schedule). Round 15 found none.

*Main session, 2026-12-07, merging rounds 15 and 16 (both verified
`842b391`):* the two lines above are updated for round 15's result
(S05-14 and S05-6 **Done**, no defects). Round 15 added and removed no
"(as built)" test, so round 16's count of 53 stands.

## Round 17: S05-28

On 2026-12-07, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-05`
and `git reset --hard baa7ddb` ("Add S05-30 and S05-31 and record D47,
D48 (O60)"). S05-28 is `5b7c2fd`, built on `6ac5baf` and merged as
`242c142`; `baa7ddb` adds only docs after it. QA compared every changed
test file with `6ac5baf`, touched no file under `app/lib/`, and ran its
probes on a copy of `app/` in the scratchpad. A developer building S05-30
and S05-31 was running the suite on this machine at the same time.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-28 Date tests that pass in any time zone (optional) | 4 | 4 | 0 | 0 | Done |

- **S05-28 passes.** Test files only. `test/support/test_dates.dart`
  (new) reads a clock's date in the zone the test runs in, as the app
  reads today, and builds a clock as a local time. AC2's 29 tests and the
  13 more the Sydney run found now derive their dates from their clock
  or run on a local clock. Every changed file keeps its tests and its
  assertions (the same count of each as at `6ac5baf`), and each changed
  test or fixture has a dated note. `ci.yml` and `tool/test_shards.dart`
  are unchanged.
- **The 17 files pass in all five zones**, 537 tests in each, QA's four
  included: UTC, Chicago, Sydney, Kiritimati and Pago Pago.
- **Nothing that tests a stored UTC moment got weaker.** At 15:00 UTC,
  as before, and at 15:00 local time, as now, a clock's UTC and local
  dates are the same day in both of CI's zones. So no test told a
  `created_at` read in UTC from one read in local time there, before or
  after. QA's probe (an app whose added dates read UTC) is caught by 5
  of the changed tests in Sydney and 5 in Pago Pago, and in Chicago only
  by QA's 2 new tests (observation 85).
- **The helper's tests catch a helper that reads UTC** in every zone but
  UTC: 2 of 8 fail in Chicago, 4 in Sydney, Kiritimati and Pago Pago.
  They also catch one that builds its clock in UTC (2 or 3 of 8). In UTC
  no test can tell them apart; QA's 2 new tests fail in every other zone.
- **AC3's split holds.** Of the 43 Sydney failures, 13 are in Sprint 5
  files and fixed; 30 are in older files and listed for merge on touch.
  QA ran 6 of those 18 files in Sydney: the same 12 failures, and the
  app right in each (the clock's local date, as D2 says).
- **No defect.** Observations 82 to 85 are new: S05-29's heading, lost in
  the handoff (QA restored it); AC3's count and where the list of 30
  lives; `RemoveRanch`'s May 1 clock; and what a test of a stored
  moment's local date needs to catch a UTC read in CI.

### Results of analyze and test (round 17)

Run from `app/` after `git reset --hard baa7ddb`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's two changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,111 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,680 passed, 12 skipped, 0 failed** (708 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 236 files, 2,897 passed (25:44). Shard 2: 236 files, 3,299 passed, 9 skipped (31:57, beside shards 1 and 3). Shard 3: 236 files, 3,484 passed, 3 skipped (25:28, started when shard 1 ended). That is the developer's 9,676 and QA's 4 (shard 1: 2; shard 2: 2). No shard hung; the S05-30/S05-31 developer's runs shared the machine |
| The helper's test, `test_imports_test.dart`, AC2's eight files, `places_sheet_test.dart` and the six AC3 files (17 files), with QA's tests | `TZ=UTC`: 537 passed. `TZ=America/Chicago`: 537 passed. `TZ=Australia/Sydney`: 537 passed. `TZ=Pacific/Kiritimati` (UTC+14): 537 passed. `TZ=Pacific/Pago_Pago` (UTC−11): 537 passed. None failed. That is the developer's 361 and 172, and QA's 2 in each of `test_dates_test.dart` and `place_writes_qa_test.dart` |
| Six of the 18 listed files in `TZ=Australia/Sydney` (`entry_documents_test.dart`, `backup_screen_test.dart`, `plan_edit_followups_test.dart`, `log_work_test.dart`, `notification_taps_test.dart`, `end_to_end_qa_test.dart`) | 53 passed, 12 failed: the 12 the handoff lists for these files (1, 1, 5, 3, 1, 1). Each failure is an expected date or text: "Nov 28" for "Nov 29", "Dec 10" for "Dec 11", Mar 14 for Mar 15, "Receipt 2026-03-14 0742.jpg", and the new-version advice "… no plan from Nov 28" |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-r17-shard1.log` to `qa-r17-shard3.log`, with
  `qa-r17-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds);
- `qa-r17-setup.log` and `qa-r17-analyze.log`;
- `qa-r17-tz-UTC.log`, `qa-r17-tz-America-Chicago.log`,
  `qa-r17-tz-Australia-Sydney.log`, `qa-r17-tz-Pacific-Kiritimati.log`
  and `qa-r17-tz-Pacific-Pago_Pago.log` (from `qa-r17-zones.sh`), and
  `qa-r17-tz-mfr.log`: `map_feature_repository_test.dart` alone in the
  five zones, 44 passed in each (the expanded reporter printed none of
  its lines while 16 files ran at once; the totals include it);
- `qa-r17-spot-sydney.log`: the six listed files in Sydney;
- `qa-r17-probe1.log` to `qa-r17-probe5.log`: QA's probes, on a copy of
  `app/` in `qa-r17-probe/` (never the worktree):
  1. `localDate` without `toLocal()`;
  2. `localMoment` built with `DateTime.utc`;
  3. the app's two added dates (`boundaryAddedOn`, and a feature's
     `PlaceParent.addedOn`) read without `toLocal()`, with
     `place_writes_test.dart`, `place_writes_qa_test.dart` and
     `map_feature_repository_test.dart`;
  4. `RemoveRanch`'s May 1 clock built with `localMoment`;
  5. probe 3's app with the three test files as they were at `6ac5baf`
     (`app/lib/` is the same there): all 114 pass in UTC and in Chicago.

QA added 4 tests, all run, none skipped, all formatted, filed by unit
(T1):

- `test/test_dates_test.dart`, the helper's test file, in
  `group('QA S05-28 (round 17): the local date where the UTC date is
  another day')` (2). Each picks, in the zone it runs in, a moment whose
  UTC and local dates differ (Dec 5, 2026 at 23:59 UTC east of UTC, at
  00:01 UTC west of it):
  - `localDate`, `localDateAfter` and `localDateText` give the local
    date (Dec 6 east, Dec 4 west), agree with the app's `localToday` and
    with the date worked out from the offset, and differ from the UTC
    date wherever the offset isn't zero;
  - `localMoment(2026, 12, 5, 23, 59)` is that local time (the UTC time
    less the offset), and it and 00:01 read as Dec 5.
- `test/core/data/place_writes_qa_test.dart`, the place writes' QA file,
  in `group('QA S05-28 (round 17): an added date is its created_at's
  local date')` (2), with the same kind of moment on Mar 3, 2025:
  - a boundary first drawn then: its row's `created_at` is that moment,
    and `boundaryAddedOn` and the write's `parent(...).addedOn` are its
    local date, another day than its UTC date outside UTC;
  - a feature added then: the write's `parent(...).addedOn` is its local
    date.

### S05-28 Date tests that pass in any time zone (optional)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `test/support/test_dates.dart`, read: `localDate` is `calendarDate(moment.toLocal())`; `localDateAfter` is `addDays` of it; `localDateText` is `formatDate` of it; `localMoment` is `DateTime(y, m, d, h, min).toUtc()`, 15:00 by default. It imports only `core/domain/formatting.dart` and `core/domain/map/placements.dart` (T2); `test_imports_allowed.txt` is unchanged and `test_imports_test.dart` passes in all five zones and the shards. `test/test_dates_test.dart` (8) checks it against the app's `localToday` and against the date worked out from the offset, over six clocks including Dec 31 23:30 and Jan 1 00:30 UTC and a leap day; a date-only UTC value; Dec 5 at 15:00 UTC by zone; a day before and after across a month, a year and Feb 29; `localMoment` across both countries' daylight saving changes and the year's end. It passes in UTC, Chicago, Sydney, Kiritimati and Pago Pago (10 with QA's 2). Probe 1 (no `toLocal()`): 2 of the 8 fail in Chicago, 4 in Sydney, Kiritimati and Pago Pago, none in UTC; QA's 2 fail in each zone but UTC. Probe 2 (`localMoment` in UTC): 2 or 3 of the 8 fail outside UTC, and QA's second | PASS |
| 2 | Each of the 29, read against `6ac5baf`: only how the clock or the expected date is built changed, and each has a dated note ("Changed on 2026-12-07 by S05-28 AC2 (QA observation …)"), on the test or on its group or loop. The shared fixtures (`_now` in `place_writes_test.dart`, `_StoredProperty.run`, `Ranch`, `RemoveRanch`) carry their own. Per file, the counts of tests and of `expect` and `expectLater` calls are the same as at `6ac5baf` (14 files; for example 61 tests and 420 expects in `feature_sheet_remove_test.dart`), and no test was renamed. The fixes: a derived date (`map_feature_repository_test.dart`'s tomorrow, the "today" texts of `map_location_test.dart` and `map_on_date_test.dart`), a local photo time (18:00 in `feature_photos_test.dart` and `entry_photos_test.dart`), or a local clock (`place_writes_test.dart`'s `_now` and seeded clocks, `Ranch`, `RemoveRanch`'s Dec 5). The eight files pass in all five zones, with `places_sheet_test.dart`, which shares `RemoveRanch`. The developer's "before" logs show the 35 failing in Sydney and in Kiritimati and none in Pago Pago | PASS |
| 3 | The developer's three Sydney shard logs (`dev-s05-28-shard-Australia-Sydney-{1,2,3}.log`): 15 + 21 + 7 = 43 failed, 9,631 passed, 14 skipped (two more than UTC: tests gated to UTC or to Chicago). `dev-s05-28-sydney-failures-all.txt` lists the 43 by file and test. 13 are in Sprint 5 files (`feature_service_test.dart` 1, `place_writes_qa_test.dart` 5, `boundary_change_box_test.dart` 4, `feature_form_since_test.dart` 1, `feature_sheet_test.dart` 1, `map_fixes_test.dart` 1), each fixed as in AC2 with a dated note, and now passing in all five zones. The other 30 are in 18 files no Sprint 5 story changed, listed in the handoff by file and test ID (QA counted 30). From QA's spot check and the developer's failure details (`dev-s05-28-sydney-old-details.txt`), each expects the UTC date of a 15:00-or-later UTC clock, or a hard-coded date beside a local time (the receipt's name), and the app gives the local date, as D2 and those tests' own criteria say ("named for the local date", "today"). None shows the app wrong. Observation 83 on the count and where the list lives | PASS |
| 4 | `git diff --stat 6ac5baf baa7ddb -- .github/ app/tool/ app/lib/` is empty; the last commit to `ci.yml` or `tool/test_shards.dart` is `501ecc0` (S05-22). `ci.yml` still runs UTC and `America/Chicago`, three shards each, every shard to the end (O58) | PASS |

**What the brief asked to check.**

- **Every changed test keeps its assertions and what it tests.** Read
  hunk by hunk against `6ac5baf`, and counted (AC2). The only changes
  are a clock's construction, an expected date or text derived from the
  clock, the helper's import, and notes. Five keep their UTC clock on
  purpose and derive the date: `place_writes_test.dart`'s S05-8 AC9
  "the added date is the local date of the first row's created_at" and
  AC10's two, and `place_writes_qa_test.dart`'s D05-8 retest (two, in a
  loop). Their point
  is a stored moment's local date, and their `createdAt` assertions are
  unchanged. `feature_sheet_remove_test.dart`'s round 14 `localToday` now
  calls the helper, the same computation.
- **The fixtures made local.** `_now` (both files), `Ranch`, `ranch()`
  and `RemoveRanch`'s Dec 5 are the same moment as before in UTC. In
  Chicago the old clock (09:00 local) and the new one (21:00 UTC) each
  read one date in UTC and in local time, so no test on them told a UTC
  read from a local one in CI, before or after. What moved is where a
  15:00 clock tells them apart: it was Sydney and Kiritimati, where the
  old hard-coded dates failed on a correct app; now it is Pago Pago,
  where the tests pass. Probe 3 shows it on the two added dates: an app
  that reads them in UTC passes everything in UTC, and everything but
  QA's 2 new tests in Chicago; it fails 5 tests in Sydney (the derived
  ones) and 5 in Pago Pago (on the local clocks). With the tests as they
  were at `6ac5baf` it passes all 114 in UTC and in Chicago (probe 5). So
  none is weaker, and QA's tests add the CI case (observation 85).
  `boundary_change_box_test.dart`'s "first drawn today" passes the
  clock's own moment as `drawnOn`, the same text as before in UTC.
- **`RemoveRanch`'s May 1 clock stays UTC.** The handoff says
  `places_sheet_test.dart`'s raw rows are stamped relative to it. Probe
  4 built it with `localMoment(2026, 5, 1)`: `places_sheet_test.dart` and
  `feature_sheet_remove_test.dart` (110 tests) still pass in Sydney,
  Kiritimati, Pago Pago and Chicago. No assertion reads the features'
  added date, and the raw rows' order doesn't depend on it. Leaving it
  UTC is harmless and the smaller change, but the stated reason isn't
  needed (observation 84).
- **The helper.** T2 holds (AC1). Its tests check it against the app's
  own `localToday` and an offset computation, so a helper that read UTC
  fails in each of the four other zones (probe 1).
- **AC3's spot check.** See AC3 and the results table: the six files
  fail in Sydney only on expected dates and texts built from the UTC
  date.

**The developer's readings (S05-28).**

| Reading | Verdict |
| --- | --- |
| 1. A shared or file-wide clock is built as a local time; a test whose point is a stored UTC moment's local date keeps its UTC clock and derives the date; in UTC each changed clock is the same moment as before | **Agreed.** As AC2 allows and the story's notes ask. Probe 3 shows the derived ones are those that catch a UTC read east of UTC |
| 2. With the five fixtures local, every test using them runs on the local clock; only the listed tests carry a per-test note, each fixture its own | **Agreed.** None is weaker in CI's zones (above). QA's 2 tests in `place_writes_qa_test.dart` make the added dates' local read a check in Chicago too |
| 3. The eight files and the six AC3 files also pass in Kiritimati and Pago Pago | **Confirmed**, with QA's 4 (537 in each zone) |
| (Handoff) `RemoveRanch`'s May 1 clock stays UTC because `places_sheet_test.dart`'s raw rows are stamped relative to it | **Agreed to keep, not for that reason** (observation 84): both files pass with it local in four zones |
| (Handoff) None of the 43 Sydney failures shows the app wrong | **Agreed** after the spot check. Each expects a UTC date where the app rightly shows the local one (D2) |

### T1 to T3 for the new and changed test files (round 17)

- **T1.** The helper's test is `test/test_dates_test.dart`, beside
  `test_imports_test.dart`, the other test of a `test/support/` file;
  there is no `lib/` unit to mirror. QA's tests are `group('QA …')`s in
  the helper's test file and in `place_writes_qa_test.dart`, the place
  writes' QA file, which already tests `boundaryAddedOn`. The round is in
  each name; no file is named for a round.
- **T2.** `test_dates.dart` imports only `lib/`; the files that use it
  import it from `test/support/`, and no test-to-test import is new
  (`test_imports_allowed.txt` unchanged, `test_imports_test.dart`
  passes). QA's helpers stay in their groups.
- **T3.**
  - S05-28 and QA added and removed no "(as built)" test, and no changed
    test was one. That leaves round 16's 53.
  - **Those that remain, and why:**
    - D05-15's five and observation 80's two stay until S05-30 and
      S05-31 fix them; each story deletes its tests.
    - Observation 37's stays until the architect answers (S05-31 traces
      it for T3 only, Q218).
    - Observation 31's "Remove this change" half and observation 34's
      two stay until the sync design pass.
    - The rest are as in rounds 11 to 14, with the v0.4.0 rounds' as
      listed in round 6.

### Defects (round 17)

None.

### Observations (round 17; not defects)

82. **S05-28's handoff swallowed S05-29's heading** (trivial; docs; QA
    restored it).
    - In `5b7c2fd` the handoff's last line ran into the next story's
      heading ("… which no earlier run covered. `MapFilter.showing` goes
      (optional)"), and the `### S05-29` line was deleted, so S05-29's
      "Status: Todo" read as part of S05-28.
    - QA put the heading back as it was at `6ac5baf`, after a blank
      line. Nothing else in the sprint file changed but S05-28's status
      and QA note.
83. **AC3's count, and where the list of 30 lives** (trivial; for the
    analyst).
    - The handoff says the Sydney run found "13 more in Sprint 5 files",
      then lists 19 under that heading. The first six
      (`place_writes_test.dart`'s S05-8 AC9 and AC10) weren't in the
      shard run, as AC2's `_now` had already fixed them; the "before" run
      found them (35 = 29 + 6). The fixes are right; only the count under
      that heading is off.
    - The 30 for merge on touch are listed only in S05-28's handoff, by
      file and test ID; the full names are in the scratchpad, which a
      reboot can clear. "Dates in tests" under "Build order" says
      existing fixtures move under merge on touch but doesn't point to
      the list. A line there naming S05-28's handoff would let the next
      story that touches one of the 18 files find it.
84. **`RemoveRanch`'s May 1 clock** (trivial; no change).
    - The handoff keeps it UTC because `places_sheet_test.dart`'s raw
      rows are stamped relative to it. QA's probe built it as a local
      time, and both files that use it still pass in Sydney, Kiritimati,
      Pago Pago and Chicago. No assertion reads its features' added date
      (May 2 east of UTC+9).
    - Keeping it UTC is fine. The fixture's note could say so plainly
      the next time the file is touched.
85. **A test of a stored moment's local date catches a UTC read only
    where the moment's two dates differ** (low; for the analyst, with
    "Dates in tests").
    - At 15:00, UTC or local, the UTC and local dates agree in UTC and in
      Chicago, so no test of an added date caught a UTC read in CI,
      before S05-28 or after (probe 3). QA's two new tests choose a
      moment near midnight, on the side that differs in the zone they run
      in, so they catch it in Chicago and in every zone but UTC.
    - "Dates in tests" could add that a test about a stored moment's
      local date uses such a moment. Nothing in the app is wrong.

### The owner's phone steps (round 17)

None: S05-28 changes only tests.

### Review of the code against CLAUDE.md and the decisions (round 17)

| Rule | Finding |
| --- | --- |
| D2 | The helper reads a moment's date by its local fields, as `localToday` does; tests about stored moments keep them in UTC |
| O58 | CI's two zones and the shards are unchanged (AC4); no third zone and no T5 |
| T1, T2, T3 | As above: the helper is in `test/support/` and imports only `lib/`; no "(as built)" test added or removed |
| T4 | The full run is the committed shards, in UTC (above); the developer's Sydney run was the shards too |
| `app/lib/` | Unchanged since `6ac5baf` |
| O34 | American English in the notes, names and helper |
| Offline, secrets, packages | No package added, no secret, nothing needs the network |
| Dead code | None. `localDateAfter`'s negative days are used only by its own tests so far; AC1 asks for a day before or after |
| Obvious bugs | None |

### Sprint 5 (v0.5.0) status after round 17

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-5 and S05-8: **Done** (round 13).
- S05-11 and S05-27: **Done** (round 14).
- S05-14 and S05-6: **Done** (round 15).
- S05-26: **Done** (round 16).
- S05-28: **Done** (round 17).
- S05-17: **Todo**, moved to the next release with L3.
- S05-29, S05-30, S05-31: **Todo**.

**Open defects:** D05-15 and D05-16 (minor, both pre-existing), which
S05-30 fixes. Round 17 found none.

## Round 18: S05-30 and S05-31

On 2026-12-07, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-05`
and `git reset --hard 50f1b90` ("Merge S05-30 and S05-31 (map overlays
on small screens) into sprint-05"). Both stories are one commit,
`2f7f81e`, built on `baa7ddb` and merged as `50f1b90`, which also holds
round 17's QA (`c70cae0`; tests and docs only). `app/lib/` is the same at
`baa7ddb` and `c70cae0`, so QA's "before" is a `git archive` of
`c70cae0`'s `app/` in the scratchpad. QA touched no file under
`app/lib/`; its probes and mutants ran on scratchpad copies (`old/` at
`c70cae0`, `mut/` at `50f1b90`), never the worktree. The last round
before the v0.5.0 release (O61).

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S05-30 A tool's bar keeps its buttons whole | 7 | 6 | 0 | 1 (AC7) | Done |
| S05-31 The map's buttons and the "More" chip are whole or absent | 9 | 8 | 0 | 1 (AC9) | Done |

- **Both stories pass.** D47 is built as the design's section 5 says, in
  the five files it names: a bar is bounded by the body and its cap
  limits only its text (`ToolBarCap`, `ToolBarText`); the lift gives way
  after the bar; the map's buttons get a width limit and show as many as
  fit whole, in order (`mapButtonsThatFit`); the "More" chip shows only
  in a column at least 48 dp each way, and its pill shrinks in a
  narrower one.
- **D05-15 and D05-16 are fixed, and observation 80 (with v0.4.0's 21)
  is settled.** QA ran the developer's checker over the grid's 75 states
  and 30 more (below) on `c70cae0`, before the fix: it flags 48 of the
  105 states with 428 problems, covering every failure rounds 5 and 16
  reported (the bars' 2.4 dp and 18.4 dp overflows, "Cancel" and
  "Finish" 10.4 dp under "Location is off for …", "Zoom in" and "Zoom
  out" over the crosshair, the pill's 31.5 dp overflow, buttons squeezed
  to 12.4 dp, the chip cut). On `50f1b90` it flags none.
- **With no message, upright, nothing moved.** QA dumped every box on the
  Map tab (the map, the buttons, "Add", the credit, the bars and their
  buttons, the cards and their scroll views, the chip) in 300 states
  (five sizes, three text sizes, the six `Mode`s and four `DrawMode`s,
  with and without a placed point) on both builds. All 180 upright states
  (320 x 568, 360 x 740 and 360 x 640 dp) are identical. Sideways, the
  bars are now whole (the map 2.4 dp, or 14.4 to 18.4 dp, shorter), and
  the chip no longer hangs above a column under 48 dp.
- **No defect.** Observations 86 to 89 are new: QA tightened the
  checker's check 5 (it didn't check "starts at"); the chip also steps
  aside sideways with no tool; four test names still say "the longest
  message"; and the credit over the crosshair while a message shows
  reaches 1.0x sideways and covers the whole square on a 320 dp wide
  phone at 2.0x.

### Results of analyze and test (round 18)

Run from `app/` after `git reset --hard 50f1b90`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's five changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,113 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **9,869 passed, 12 skipped, 0 failed** (709 files). Shard 1 (`dart run tool/test_shards.dart --shard 1 --of 3 --run`): 237 files, 3,171 passed (14:59, beside QA's mutants). Shard 2: 236 files, 3,243 passed, 8 skipped (16:56). Shard 3: 236 files, 3,455 passed, 4 skipped (16:41, beside shard 2). That is the developer's 9,808, round 17's 4 (merged after the developer's run) and QA's 57 (shard 2: 20; shard 3: 37). No shard hung |
| The five changed map test files (`map_overlays_test.dart`, `map_buttons_test.dart`, `map_overlays_layout_test.dart`, `map_messages_test.dart`, `map_messages_round5_qa_test.dart`), with QA's tests | 418 passed. `map_buttons_test.dart` and `overview_map_test.dart` with QA's tests: 60 passed |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-r18-shard1.log` to `qa-r18-shard3.log`, with
  `qa-r18-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds);
- `qa-r18-setup.log` (codegen) and `qa-r18-analyze.log`;
- `qa-r18-files.log` and `qa-r18-files2.log`: the changed files above;
- `qa-r18-probe-old.log` and `qa-r18-probe-new.log` (sorted:
  `qa-r18-probe-old.txt`, `qa-r18-probe-new.txt`): the box dump of 300
  states on `c70cae0` and `50f1b90` (`probes/qa_probe_boxes_test.dart`,
  compared with `probes/cmp.py`);
- `qa-r18-grid-old.log` and `qa-r18-grid-new.log`: the checker over 105
  states on each build, listing problems instead of failing
  (`probes/qa_probe_grid_test.dart`);
- `qa-r18-mutant-M1.log` to `qa-r18-mutant-M5.log`: the mutants below
  (`probes/mutate.py`, `probes/mutants.sh`, on `mut/`, restored after);
- `qa-r18-probe-floor.log`: the rule's floor and the credit over the
  crosshair (`probes/qa_probe_floor_test.dart`, run in the worktree and
  deleted before the shards).

QA added 57 tests, all run, none skipped, all formatted, filed by unit
(T1), and changed the checker (T2: it still imports only `lib/` and
packages):

- `test/features/map/map_overlays_layout_test.dart`, the layout's file,
  in `group('QA S05-30, S05-31 (round 18)')` (37):
  - **S05-31 AC8** (6): with no message, at 320 x 568 and 360 x 740 dp,
    1.0x to 2.0x, with no tool and each of the four tools, the four
    buttons end 8 dp from the map's right edge and 8 dp above "Add", or,
    with a bar, 8 dp above the credit's band (`MapCredit.heightFor`), as
    `MapOverlays` put them before S05-31. `expectD03111Columns` pins
    their columns and right edge but not their height on the map (mutant
    M4).
  - **The grid's other no-tool screens** (30): the empty map's card (a
    new property, three buttons) and the filter bar with the legend open,
    at the grid's five sizes and three text sizes, offline: all seven
    checks before, while and after the longest message, and the map and
    its buttons back where they were.
  - **S05-31 AC5 with no tool** (1): the empty map's card on a 640 x 360
    dp phone leaves the cards' column 19 dp; no chip, and a drag still
    scrolls the cards.
- `test/features/map/map_overlays_test.dart`, `MapOverlays`' file, in
  `group('QA S05-31 (round 18): the "More" chip whole or absent')` (4):
  - **Reading 3** (3): cut cards in a column 40 and 47 dp wide show no
    chip and still scroll by dragging; at 48 dp the chip shows, its
    target 48 dp each way and wholly inside the column.
  - **The chip comes back** (1): a snack bar that leaves the column 30 dp
    takes the chip away; when it goes, the chip is back in the same
    place.
- `test/features/map/map_buttons_test.dart`, `MapButtons`' file, in
  `group('QA S05-31 (round 18): the count and the Wrap agree')` (1): in
  81 boxes from 47.5 to 216.25 dp each way, on and off the 56 dp steps,
  `MapButtons` builds `mapButtonsThatFit` of five and each is whole in the
  box.
- `test/features/map/overview_map_test.dart`, the overview's file, in
  `group("QA S05-31 (round 18): the overview's buttons under D47")` (15):
  at the grid's five sizes and three text sizes, offline, with no
  message, every button the overview gives `MapButtons` shows, whole, 48
  dp, on the map, clear of the others and right of the center square
  with 8 dp to spare.
- `test/support/map_body_checks.dart`, the checker (observation 86):
  - check 5 now fails a bar that doesn't start at the map's bottom edge
    (it failed only a bar over the map);
  - check 1 takes the test's exception only when it is run, so a caller
    that leaves check 1 out no longer drops an exception (no caller does
    today).

### S05-30 A tool's bar keeps its buttons whole

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_overlays_layout_test.dart`, the D47 grid's rows tagged "S05-30 AC1" (20): "Point at the center of the map", "Move", drawing an area and editing a shape at 640 x 360 and 568 x 320 dp, 1.0x and 2.0x, light, and dark at 568 x 320 dp 2.0x, on the real surface with Roboto. Each runs the checker before, while and after the longest message: check 1 (no exception, no overflowing `RenderFlex`) and check 5 (the bar starts at the map's bottom edge, which QA tightened, and ends above the navigation bar; "Cancel" and the main button at least 56 dp and inside the bar). The two crosshair halves of "S05-26 AC6: offline on a 640 x 360 dp phone …" now expect no overflow. On `c70cae0` the checker flags every one of these states (`qa-r18-grid-old.log`: 2.4 dp and 18.4 dp, 14 dp for the drawing bars at 568 x 320 dp, "Cancel" and "Place point" outside the bar) | PASS |
| 2 | `map_messages_test.dart`, "S04-32 AC2: …" (8): at 360 x 640 dp 1.0x and 320 x 568 dp 2.0x, drawing an area, an area with Finish's error, the boundary, and editing a shape, with `longestLocationMessage` (picked by length from the three texts, read): `expectBarAboveSnackBar` (each button ends above the message, whole, at least 48 dp, `hitTestable`), the bar between the map and the message, the map at least the least of 240 dp, 60% of what the message leaves and what the message and the bar's buttons leave; the bar, its buttons and the map back after. The grid's check 6 holds it at every size. On `c70cae0`, check 6 flags "Cancel" and "Finish" under the message at 320 x 568 dp 2.0x (D05-16) | PASS |
| 3 | `map_overlays_layout_test.dart`, "S05-30 AC3: …", read and run: at 568 x 320 dp 2.0x, drawing, the longest message: no exception, no overflowing flex; the message (92 to 240 dp) over the bar (56 to 144 dp, 88 dp), "Cancel" and "Finish" 56 dp inside it; after, the map, the bar, both buttons and `controller.center` are what they were (the map is 0 dp while the message shows) | PASS |
| 4 | "S05-30 AC4: …" (9), read and run: each bar alone, 320 dp wide, 2.0x bold, in a 432 dp box, with no cap and with `ToolBarCap(overCap: 1000)`: both buttons whole and at least 56 dp; capped, the text 0 dp and the bar its padding, gap and buttons (116 dp for the crosshair's and "Move"'s bars, whose "Place point" and "Use my location" are 2 lines and 80 dp; 88 dp for the drawing and shape-editing bars); and on the Map tab at 320 x 568 dp 2.0x bold, the two labels on 2 lines, 80 dp, and the checker passes. **`lib/`, read in review:** the diff's added numbers are the drawing bar's existing 8 dp gaps (re-indented), `mapButtonSize` and `mapButtonGap`, `_minCardsWidth`, the pill's padding, and `math.max(0.0, …)`: no height for a bar | PASS |
| 5 | `git diff c70cae0 50f1b90` of `map_overlays_layout_test.dart`: S03-32 AC6's, D03-111's and D03-140's matrices are unchanged but for one corrected comment ("longest" to "the shortest of the three"), and pass in the shards; S04-32 AC2's other tests in `map_messages_test.dart` and `map_messages_round5_qa_test.dart` are unchanged but for the T3 changes the story names. QA's box probe: every box in the 180 upright states, every mode, with and without a placed point, identical to `c70cae0` | PASS |
| 6 | `test/support/map_body_checks.dart`, read: `MapBodyCheck`'s seven checks are the design's section 6 table, each with the failure it names; it imports only `package:flutter`, `flutter_test`, `material_ui` and four `lib/` files (T2; `test_imports_test.dart` passes and `test_imports_allowed.txt` is unchanged). The grid (97 tests) runs all seven checks. QA's probes show each check fires on the failure it names: on `c70cae0`, checks 1 to 6 (98, 89, 8, 117, 88 and 28 problems); mutants M1 to M5 below for checks 2, 3, 5 and 7. One gap, closed by QA: check 5 didn't check that the bar starts at the map's bottom edge (observation 86) | PASS |
| 7 | `[manual]`, the owner's. QA read the handoff's steps against AC7 and the code: right and complete ("The owner's phone steps (round 18)") | Needs device |

### S05-31 The map's buttons and the "More" chip are whole or absent

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_buttons_test.dart`, "S05-31 AC1: …" (4), read: heights 47, 48, 103, 104, 159.9 and 160 dp (0, 1, 1, 2, 2, 3 a column), widths 47, 48, 103, 104, 120 and 216 dp (0, 1, 1, 2, 2, 4 columns); columns times rows, at most the count; none under 48 dp either way, with infinite and zero sides; all with no width limit, or no limit. QA's sweep: in 81 boxes off and on the 56 dp steps, the `Wrap` lays out exactly that many, whole. Read: `floor((side + 8) / 56)` per side, 0 under 48 dp | PASS |
| 2 | `map_overlays_test.dart`, "S05-31 AC2: …" (6): `MapOverlays` 120 dp tall with eight stand-in buttons at 320, 360 and 568 dp: with the center kept clear, 2, 2 and 4 columns, the first right of the square plus 8 dp; otherwise 3, 4 and 7, the cards at least 120 dp; only the first of the list are built, in order. `map_buttons_test.dart`, "S05-31 AC2: …" (7): in seven boxes the first `mapButtonsThatFit` of five show, 48 dp, inside the box, down a column then the next, and no other `IconButton`. Read: the limit is `W / 2 - 24 - 16` with `keepCenterClear` (the square's right edge plus 8 dp, with the 8 dp right margin) and `W - 24 - 120` otherwise. Mutant M2 (the last that fit, not the first) fails the grid's check 2 | PASS |
| 3 | `map_overlays_layout_test.dart`, "S05-31 AC3: …", read and run: no tool, 320 x 568 dp, 2.0x, offline, a placed point, the longest message: "Zoom in", "Zoom out" and "Go to my location" 48 dp in one row, 56 dp apart, "Show property" not built, no overflowing flex, the checker passes; all four where they were after | PASS |
| 4 | "S05-31 AC4: …" (6), read and run: drawing at 320 x 568 dp 1.3x and 2.0x and 360 x 640 dp 2.0x, with and without "Show property", the longest message: no button and no status card over the center square, each shown button 48 dp, no overflow, the checker passes, all back after. Shown: "Zoom in" and "Zoom out" (map 180 dp), none (map 76 dp), "Zoom in" and "Zoom out" (map 141.6 dp). They replace the two "(as built, observation 80)" tests with their opposites | PASS |
| 5 | `map_overlays_test.dart`, "S05-31 AC5: …" (4): a 45 dp column shows no chip and scrolls by dragging; a 48 dp one shows it wholly inside; a 60 dp wide column at 1.0x and 2.0x shrinks the pill and its label inside a 48 dp target, no overflow, a tap scrolls on. The layout file's two at 640 x 360 dp with "Point at the center of the map": the column under 48 dp, no chip, a drag scrolls. QA's 5 more: 40, 47 and 48 dp wide, the chip back after a snack bar, and no tool sideways (observation 87). On `c70cae0` check 4 flags the chip in 117 places | PASS |
| 6 | The D47 grid (97): 75 light rows (five sizes, three text sizes, five modes), 10 dark at 320 x 568 and 568 x 320 dp 2.0x, and 12 on the 2023 map with its count and "Clear": all seven checks at the three moments. All pass in the shards. QA's 30 rows add the empty map's card and the legend | PASS |
| 7 | `git diff --stat c70cae0 50f1b90`: no overview test file and none of S05-15's tests changed but observation 37's name (T3). `overview_map.dart` is unchanged; it gets the limit through `MapOverlays` (`keepCenterClear: true`). The overview's files (`overview_map_test.dart`, `overview_fit_*`, S04-46's and S04-50's) and S05-15 AC1 to AC3 pass in the shards. QA's 15 overview tests: no button steps aside with no message on any size of the grid | PASS |
| 8 | The grid, with no message, finds all four buttons on every size in D03-111's columns (`expectD03111Columns`, which the developer's probe 8 tested). QA's AC8 test (6) pins where they end. QA's box probe: all 180 upright states identical to `c70cae0`; sideways, the buttons move only with the map where S05-30's whole bar takes 2.4 to 18.4 dp more, and the chip's guard (observation 87) | PASS |
| 9 | `[manual]`, the owner's. QA read the handoff's steps against AC9 and the code: right and complete; QA adds two notes ("The owner's phone steps (round 18)") | Needs device |

**What the brief asked to check.**

- **The checker runs the design's seven checks, and catches what each
  names.** Read against section 6: 1 (exception, overflowing flex), 2
  (48 dp, whole on the map, not cut by a scroll view, the first of the
  list), 3 (no button over another, the cards, "Add", the credit's text,
  the message; with a bar none and no card over the center square), 4
  (the chip 48 dp and inside the cards' visible box), 5 (the bar from the
  map's bottom edge to above the navigation bar, its two buttons 56 dp
  inside it), 6 (with a lifting bar and a message, both buttons above it
  when the body less the message holds the bar), 7 ("Add" whole on the
  map, above the message). Probes:
  - On `c70cae0` (the grid's 75 states and the card and legend, 105):
    48 states with 428 problems, all six of checks 1 to 6. Check 7 can't
    fire there (S05-11's "Add" already steps aside).
  - Mutants on `mut/` (`50f1b90`'s `lib/` with one change each; the
    layout, overlays and messages files run; `lib/` restored):
    M1, a 6 dp gap between the map and every bar: the grid's 77 rows
    with a bar fail check 5 "doesn't start at the map's bottom edge",
    the only problem listed there (QA's tightening; the developer's check
    would pass them), and so do S03-11's and S03-13's matrices.
    M2, the last buttons that fit built instead of the first: check 2
    fails 8 grid rows ("shown …, not the first"), with S05-31 AC2 (6),
    AC3, AC4 (4) and QA's legend row.
    M3, "Add" kept whatever the room: check 7 ("Add" under the message)
    and check 1 fail 3 grid rows, with QA's 4 card and legend rows and
    S05-11's two tests.
    M4, the buttons centered in their row instead of at its bottom: the
    grid passes (D03-111's column check pins no height); QA's 6 AC8
    tests and one of QA's S05-11 tests fail.
    M5, the status cards not kept above the center square: check 3 fails
    73 grid rows (176 problems), with S03-11's and S03-13's matrices
    (D03-111, D03-140), S05-31 AC4 (6) and AC5 (4).
- **No number for a bar's height in `lib/`.** See S05-30 AC4.
- **AC8.** See S05-31 AC8: the probe compares every box, not only the
  buttons, so "where they are today" holds for the whole Map tab upright.
- **The "(as built)" tests (T3).** See "T1 to T3" below: each removed,
  renamed or rewritten test names what settles it, and every behavior
  they pinned is still pinned, the other way.
- **A normal phone at normal text, with no message, is as before.** 360
  x 740 and 360 x 640 dp at 1.0x, every mode: every box identical to
  `c70cae0`, and the grid's checker passes. What changed in behavior is
  only under pressure: a button steps aside under a long message, a bar
  keeps its buttons sideways, the chip steps aside in a column under 48
  dp.
- **The diff, otherwise.** `ToolBarCap` falls back to 0 with no ancestor
  (a bar laid out alone). `_StatusScrolling` decides the chip in a
  `LayoutBuilder` from the column's constraints, which are its size while
  more lies below; QA's test shows the chip comes back when a snack bar
  goes. `mapButtonsThatFit` has no tolerance where `Wrap` has 1e-10 dp;
  it can only show fewer than fit, never more, and QA's sweep finds them
  in agreement off the steps. Observation 70's first item: `_setVisit`'s
  doc comment now says how each caller ends a tool first, which matches
  `_setVisitAsking` and `_showOpening`. No dead code, no secret, nothing
  that needs the network, no package.

**The developer's readings (as numbered in the brief).**

| Reading | Verdict |
| --- | --- |
| 1. (S05-30's 1) Sideways at 2.0x with the longest message, the map is 0 dp and the message covers the drawing bar and its buttons for its seconds | **Confirmed, and agreed.** At 568 x 320 dp the message is 92 to 240 dp over a bar of 56 to 144 dp; "Cancel" and "Finish" (76 to 132 dp) are whole and 56 dp, 40 dp of them under the message. Design 5.1 accepts it: the body (184 dp) can't hold a 148 dp message and an 88 dp bar, and the message is the one that goes by itself. After it, every box and the camera are as before (AC3). `sprint-04.md`'s S04-32 AC2 note says so |
| 2. (S05-30's 2 and S05-31's 1) How few map buttons show while drawing on small phones with the longest message | **Confirmed** (AC4's prints): at 320 x 568 dp, "Zoom in" and "Zoom out" at 1.3x (map 180 dp) and none at 2.0x (76 dp); at 360 x 640 dp 2.0x, "Zoom in" and "Zoom out" (141.6 dp). **Agreed:** D47's consequence ("a button can be absent for the seconds a long message shows"). Pinching and dragging the map still work, and every button is back when the message goes |
| 3. (S05-31's 2) The chip also steps aside in a column under 48 dp wide | **Agreed.** Its target couldn't be whole there, which is AC5's own rule and D47's. With the buttons' limit the column is at least 120 dp, or at least half the map plus 16 dp with the center kept clear, so no phone reaches it. QA's tests pin 40 and 47 dp (none) and 48 dp (whole) |
| 4. (S05-30's comment change) Four test names in `map_messages_round5_qa_test.dart` still say "the longest message" | **Agreed, as the notes asked** (comments only). The header and `showLongMessage`'s doc now say it is the shortest. A rename is merge on touch (observation 88) |
| 5. (S05-30's 3 and S05-31's 4) The floor (a body shorter than a bar's buttons) and the credit over the crosshair under about 180 dp | **Agreed; both stay as the design's section 11 says.** The floor: QA's probe found no overflow in windows down to 640 x 250 dp at 2.0x and 640 x 240 dp at 1.0x (map 12 to 22 dp); below that at 2.0x "Add" steps aside before a tool can start, so it takes a window that shrinks while a tool runs (split screen). The credit: wider than "large text" (observation 89) |
| S05-31's 3: AC5's 60 dp test is on an 84 dp wide screen, where the stand-in buttons' limit is 0 dp | **Agreed.** The stand-in is a `SizedBox`, which the limit squeezes to 0 dp wide; the real `MapButtons` would build none there (AC1). It isolates the chip |
| S05-31's 5: on the overview the limit applies too | **Confirmed.** Its tests pass unchanged, and QA's 15 find no button stepping aside with no message at any size of the grid |

### T1 to T3 for the new and changed test files (round 18)

- **T1.** The developer's new files are named for their units:
  `map_buttons_test.dart` for `map_buttons.dart`, and the checker in
  `test/support/`. The grid is in the layout's file. The cramped case
  moved to the layout's file because S05-31 rewrote it (merge on touch);
  its twin at 360 x 640 dp stays. QA's tests are `group('QA …')`s in the
  four units' files; the round is in each name; no file is named for a
  round.
- **T2.** The checker imports only `lib/` and packages; the two new files
  import only `lib/`, packages and `test/support/`. No test-to-test import
  is new (`test_imports_allowed.txt` unchanged; `test_imports_test.dart`
  passes in the shards). QA's helpers stay in their groups.
- **T3.**
  - **Deleted (5):** QA's three "QA S05-26 AC6 (round 16, as built,
    D05-15): …" (D05-15 fixed; the grid's sideways rows check the same
    bars, every text size, with no overflow allowed); the developer's
    "S05-26 AC6 (as built, observation 80: S05-26's reading 2): …" and
    QA's "QA S05-26 AC6 (round 16, as built, observation 80): …"
    (observation 80 settled). S05-31 AC4's six tests are their opposites,
    same arrangement, and name both in their comment. QA's observation 80
    test also pinned the three-button case ("only 'Zoom in' over the
    square"); AC4's `place: false` rows now expect none.
  - **Renamed (2):** the two crosshair halves of "S05-26 AC6: offline on a
    640 x 360 dp phone …" lost "(as built, D05-15: …)" and their one
    accepted overflow, with a dated note naming D05-15.
  - **Un-tagged (1):** "QA S05-15 AC3 (round 6, observation 37): …"
    (observation 37 closed "No change" for v0.5.0, Q218, O60), with a
    dated note; it stays and pins what a tap on the chip does there.
  - **Rewritten (1, not "(as built)"):** "QA S04-32 AC2 (cramped case,
    today)" at 320 x 568 dp pinned v0.4.0's observation 21 ("Zoom in"
    over the crosshair), closed "No change" then; it now expects no
    button over the crosshair, with a dated note, as "QA S04-32 AC2
    (cramped case): …".
  - Nothing that pinned a still-open behavior was dropped: observation 37
    is still pinned, and S05-30 and S05-31 fixed everything else these
    tests pinned.
  - That leaves **45** "(as built)" tests: round 16's 53, less these 8.
    QA added none.
  - **Those that remain, and why:**
    - Observation 31's "Remove this change" half and observation 34's
      two stay until the sync design pass.
    - The rest are as in rounds 11 to 14, with the v0.4.0 rounds' as
      listed in round 6.

### Defects (round 18)

None. D05-15 and D05-16 are fixed (S05-30 AC1, AC2, AC6).

### Observations (round 18; not defects)

86. **The checker's check 5 didn't check that a bar starts at the map's
    bottom edge** (trivial; test code; QA fixed it).
    - The design's check 5 says "it starts at the map's bottom edge"; the
      checker failed only a bar over the map, so a gap between the map
      and the bar passed. QA made it fail either. The grid passes with
      it, and mutant M1 (a 6 dp gap) fails all 77 rows with a bar on it.
    - Check 1 took the test's pending exception even when the caller left
      check 1 out, which would drop an exception silently. It now takes
      it only when it runs. No caller leaves it out today.
87. **Sideways with no tool, the "More" chip steps aside too** (low; no
    change).
    - On a 640 x 360 dp phone the empty map's card or the legend leaves
      the status cards' column 19 dp at 1.0x and 14 dp at 1.3x and 2.0x.
      Before S05-31 the chip hung 29 to 34 dp above that column, its
      touch target cut to the column; now none shows, and the cards still
      scroll by dragging. AC5 names only the case with a tool's bar; this
      is the same rule (D47, design 5.3).
    - On a 568 x 320 dp phone the column is 0 dp there, as at `c70cae0`
      (the card or the legend takes the column's room first), so the
      offline banner can't be seen or dragged into view until the card is
      gone or the legend closed. That is older than these stories and not
      something D47 changes.
    - QA's tests pin the 640 x 360 dp case, and the checker holds both
      screens at every size of the grid. With no sideways layout planned
      (Q219), nothing changes now; a sideways layout, if one is ever
      planned, would start here.
88. **Four test names still say "the longest message"** (trivial; tests).
    - In `map_messages_round5_qa_test.dart`, "QA S04-32 AC2: at 320 x 568
      and 2.0x text, with the longest …" (two), "… with the longest
      message showing (…)" and "QA S04-32 AC2 (cramped case, today): …
      while the longest message shows, …" use the timeout message, the
      shortest of the three. The file's header now says so, as S05-30's
      notes asked.
    - The next story that changes that file renames them (merge on
      touch), or moves them to `longestLocationMessage`.
89. **The credit over the crosshair while a long message shows is wider
    than "under about 180 dp at large text"** (low; no change for v0.5.0;
    the design's section 11).
    - QA's probe, drawing with "Location is off for …" showing: at 320 x
      568 dp 1.3x the credit's text covers 2 dp of the 48 dp square; at
      2.0x (map 76 dp) all of it; at 640 x 360 dp 1.0x (map 68 dp) 9 dp;
      at 568 x 320 dp 1.0x (map 28 dp) 17 dp. 360 x 640 dp 2.0x: none.
    - It lasts while the message shows. The credit must stay (S03-8
      AC2), and nothing taps the crosshair (it marks the center). S05-31
      AC9 says "the crosshair is clear"; its notes and the handoff's
      steps mean clear of every button and card, which holds. On a 320 dp
      wide phone at the largest text, the owner will see the credit's
      text over the crosshair for the message's seconds.

### The owner's phone steps (round 18)

S05-30 AC7 and S05-31 AC9 are the owner's, with the handoffs' steps,
which QA found right and complete. Two notes:

- To be the smallest phone at hand, set Android's Display size to its
  largest (a 360 dp wide phone becomes about 320 dp) and Font size to its
  largest (2.0x from Android 14; 1.3x before). With the app's location
  permission at "Don't allow", Android may ask again on the first tap;
  choose "Don't allow" again, and "Location is off for Wildlife Plan
  Tracker. …" shows.
- While that message shows on a 320 dp wide phone at the largest text,
  the map is about 76 dp high, no map button shows and the credit
  ("USGS …") lies over the crosshair (observation 89); all of it is back
  when the message goes. Sideways at the largest text the map has no
  height while the message shows, and the message covers the drawing
  bar's buttons; they are whole again when it goes (reading 1).

Also for the release: S05-15 AC4's chip check, where the owner judges the
chip over "Clear" (Q218); turned sideways, the chip doesn't show
(observation 87).

### Review of the code against CLAUDE.md and the decisions (round 18)

| Rule | Finding |
| --- | --- |
| D47 | The body is shared in order: the message, the bar's buttons (measured, `ToolBarText`), the bar's text, the map; what lies over the map is whole or absent (buttons, chip, "Add"), in `_MapBody` and `MapOverlays`, for both maps; one checker holds the grid to it |
| D03-111, D03-140 | The bar stays under the map; the center square stays clear of the buttons (now also while a message shows) and the cards |
| D21 | No map-package type outside `core/map/surface/`; the new code is in `features/map/` and uses only widgets |
| D46 | No camera move added; the camera's center is unchanged after the message (S05-30 AC3) |
| S04-43, S05-18 | No dialog, sheet or screen is new; no guard row; the late-answer scan has no new exemption (nothing new waits) |
| NFR-5 | Every shown map button and the chip's target 48 dp each way; the bars' buttons 56 dp |
| O34 | American English in the code, comments, tests and notes |
| Offline, secrets, packages | Nothing needs the network, no secret, no package added |
| Dead code | None. `ToolBarCap.of`'s 0 is used by a bar laid out alone (the AC4 tests) |
| Obvious bugs | None. `mapButtonsThatFit` has no float tolerance; it errs toward fewer, never a cut button |

### Sprint 5 (v0.5.0) status after round 18

- S05-18, S05-19, S05-22, S05-23, S05-24: **Done** (rounds 1 and 2).
- S05-1: **Done** (round 3), with one phone check for the release.
- S05-2 and S05-13: **Done** (round 4).
- S05-15: **Done** (round 6), with AC4 a phone check.
- S05-12: **Done** (round 6).
- S05-9 and S05-7: **Done** (round 7).
- S05-3, S05-21, S05-16: **Done** (round 8).
- S05-4: **Done** (round 8), with AC10 a phone check.
- S05-25: **Done** (round 10).
- S05-20: **Done** (round 11), with D05-5 and D05-6 fixed.
- S05-10: **Done** (round 11), with AC11 a phone check.
- S05-5 and S05-8: **Done** (round 13).
- S05-11 and S05-27: **Done** (round 14).
- S05-14 and S05-6: **Done** (round 15).
- S05-26: **Done** (round 16).
- S05-28: **Done** (round 17).
- S05-30 and S05-31: **Done** (round 18), with S05-30 AC7 and S05-31
  AC9 phone checks.
- S05-17: **Todo**, moved to the next release with L3.
- S05-29 (optional): **Todo**; by O61 it moves to the next release if
  not `Done` when the rest is.

**Open defects:** none. D05-15 and D05-16 are fixed (round 18); every
earlier defect was fixed in its round.

**Phone checks left for the owner** (they don't hold the release,
"Release conditions"): S05-1's upgrade of v0.4.0's real database; S05-4
AC10; S05-10 AC11; S05-15 AC4 (with Q218, the chip over "Clear"); S05-30
AC7; S05-31 AC9; and the fourth triage's two looks (observations 69 and
81). S05-22's checks on GitHub are the main session's, at the merge and
the release.
