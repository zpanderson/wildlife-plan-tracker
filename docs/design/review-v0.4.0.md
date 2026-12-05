# Architecture review of v0.4.0

Written by the architect on 2026-12-05, at `sprint-04` commit `9868a3a`,
while the owner is away. It reviews what v0.4.0 added or changed since
v0.3.1 (`55d4513`, the release notes' commit; there is no `v0.3.1` tag in
this clone): 125 files under `app/lib/`, about 9,600 lines added, built over
two days by several developers in parallel through 31 QA rounds. It looks
for what has drifted from [the decisions](decisions.md) or grown in a way
that will be expensive to change after Sprint 5 (schema v5, the map by
year) and Drive sync.

References name a file and a search term, never a line number. Paths are
under `app/lib/` unless they start with `test/`, `docs/` or `.github/`.
Counts are from `9868a3a` unless they say otherwise. D04-19's fix was
merged while this was written (`a716789`, merged as `bd3845c`); R2 and
S05-19 were revised for it, and nothing else here is affected.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked, and what wasn't](#2-what-was-checked-and-what-wasnt)
3. [What is sound and should stay](#3-what-is-sound-and-should-stay)
4. [Findings, ranked by the cost of fixing them later](#4-findings-ranked-by-the-cost-of-fixing-them-later)
5. [Proposed decisions](#5-proposed-decisions)
6. [Proposed stories](#6-proposed-stories)
7. [For the owner](#7-for-the-owner)
8. [Smaller notes, and what is not recommended](#8-smaller-notes-and-what-is-not-recommended)

## 1. Verdict

**The foundations held. What drifted is the screens' handling of things
that take time, and the test suite's shape.** The data model, the write
path, the layers, the pure domain and the map seam are as the decisions
say: v0.4.0 changed no table, no stored name and no layer rule, and D21,
D25, D28, D29, D33 and D39 are all true of the code. None of the findings
below needs a schema change or loses data on one phone.

The drift is in one family of problems: a save in flight, a dialog open, a
position being found, a reminder tapped meanwhile. v0.4.0 met each case as
QA found it, with a flag, a callback or a hand-written check, and each fix
is correct and tested. Together they are no longer one mechanism:

- a form's life is split between the guard and the form, in five copies
  (R2; D04-19 and its fix are this split showing);
- the registry asks about a navigation when the map's work is lost by a
  change of property, so a drawing is dropped unasked and a shape edit is
  asked needlessly (R3);
- "only while current" has seven spellings in the map's screens (R4);
- a refused write is three error classes that also mean "bug", and five
  places have a rule of their own (R5).

Sprint 5 adds about a dozen new boxes and waits to exactly these places, so
each is cheapest to put right before those stories, and I propose four
small stories for that (S05-18 to S05-21).

One finding is about sync, not v0.4.0, and is the most expensive to leave:
**a form's Save compares with the stored row, not with what the form opened
with** (R1). On one phone they are the same. Once changes can arrive under
an open form, Save would write back every field the user never touched and
undo another phone's edit. It is a rule for the sync design pass to confirm
and one story before sync; nothing in Sprint 5 makes it worse.

The test suite works but is growing faster than the app (R6): 8,269 tests
in 661 files, eight lines of test for each line of app code added in
v0.4.0, and 61 minutes of CI for every push, planning documents included.
Half of CI's test time is spent loading files, not running tests. A CI
change brings a push to about 12 minutes, and three filing rules stop the
growth in files without deleting a test.

## 2. What was checked, and what wasn't

Read in full: `core/app/form_guards.dart`, `core/widgets/discard_guard.dart`,
`core/widgets/saving_notice.dart`, `core/widgets/failed_write.dart`,
`core/domain/write_refusal.dart`, `core/domain/form_changes.dart`,
`core/app/current_property.dart`, `core/app/map_overview.dart`,
`core/map/map_surface.dart`, `features/map/overview_map.dart`, the camera
and layer parts of `core/map/surface/flutter_map_surface.dart`, and
`features/map/map_screen.dart` except its overlay widgets. Read in part:
the five guarded forms' save and guard wiring, `feature_sheet.dart`,
`core/app/notifications.dart` (`openNotificationRoute`),
`core/data/write/row_writer.dart` and four repositories' `update`.
Also the Sprint 4 backlog's triage, QA rounds 25 to 31, the Sprint 5 draft
and [map-history.md](map-history.md) 6.10 and 13.

Run, in a scratch copy outside the repository:

- `test/core/layers_test.dart`: 9 passed.
- A throwaway widget test with three probes for R3 (results there), since
  deleted.
- A sample of 35 test files with the JSON reporter, for timings.
- Greps for the layer rules the tests don't cover (below).

Measured from CI's own log: the run of `8af46de` on 2026-12-05 (the last
finished run when this was written), read per test from its "Test" step.

**Not done.** The full suite and `flutter analyze` were not rerun (QA round
31 has both clean on `f4e6bd4`). NFR-15 was sampled, not audited. Not
reviewed beyond their interfaces: photo intake and the form's photo list
(S04-26, S04-36, S04-39), saving imagery (S04-23, S04-24, S04-42), the last
notification (S04-20, S04-41, S04-48) and the address form (S04-27, S04-40,
S04-44). A fourth probe (another property chosen from Home's picker while a
drawing is open) hung in my own test harness and was dropped, so that one
path in R3 is from reading the code, not from a run.

## 3. What is sound and should stay

| Area | What was checked | Result |
| --- | --- | --- |
| Layers (D10) | `layers_test.dart`; greps for a feature importing a feature, `core/` importing a feature, a screen reaching the database, a plugin imported outside `core/platform` | Clean. Screens write only through repositories and services. The one plugin import outside `core/platform` is `path_provider` in `core/app/backup.dart`, from Sprint 3 |
| `core/domain` purity (D2, D10) | Imports, `DateTime.now`, `toLocal`, `dart:io` under `core/domain/` | Clean: only `intl`, `characters` and `uuid` besides itself; no clock or zone read |
| Map package containment (D21) | `flutter_map` and `latlong2` outside `core/map/surface/` | None. `MapScene` and `map_surface.dart`'s camera types are plain Dart |
| Renderers never place (D29, D33) | `_referenceLabelLayer`, `_referenceLabelMarker`, `_propertyMarker` in the surface | They draw what the scene carries. A name's box comes from the one function the rule uses (`countyNameBoxSize`) |
| Stored names (D6) and the schema | `git diff` of `core/data/tables/`, `database.dart`, `drift_schemas/` | Formatting only; no schema change. One new stored name, the local setting `map.countyLines` (D34) |
| Data terms (D39) | `assets/map/reference_lines.json`'s `source`; uses of the counties | The terms travel with the file; nothing works out a county from the lines |
| One current property (D25, D28) | Callers of `selectCurrentProperty` | Seven callers and the router, all through `CurrentPropertySelector.select` |
| The write path (D5) | `RowWriter.update`, `changedColumns` | One path; "changed" means the same for validating and for stamping. See R1 for what it compares with |
| The start camera (D04-15, D04-18) | `_startFor` in the surface | Sound: the fit is worked out before the first frame from the map's size, so the first frame asks only for tiles it shows. The 0 dp fallback (observation 128) is unreachable in the app |

The form guard's behavior is also right in every case QA tried; R2 is about
where its state lives, not what it does.

## 4. Findings, ranked by the cost of fixing them later

| # | Finding | Cost now | Cost later |
| --- | --- | --- | --- |
| R1 | A Save compares with the stored row, not with what the form opened with, and lists are saved as replacements | A decision, then one story before sync: 8 write methods and 5 forms | After sync is in use, edits have already been undone on real data, and the same 8 methods and every form built since change |
| R2 | A form's life is split between the guard and the form, in five copies | One story: the guard, 5 forms; form-level tests unchanged | Each new form copies about 45 lines of protocol, and each new case (Sprint 5's boxes) is patched in up to 5 places. D04-19 is the first defect of this kind |
| R3 | The registry asks about a navigation; the map's tools are lost by a change of property | One story after the owner's answer | Sprint 5's criteria for boxes and past-year tools are written on today's behavior; each one then changes with its tests |
| R4 | "Only while current" has seven spellings and nothing that fails when one is forgotten | One story: about 50 waits in 3 files, existing tests as the net | Three defects so far (D04-13, D04-14, D04-17). Sprint 5 adds a wait to every tool |
| R5 | A refused write is `ArgumentError`, `StateError` or `Exception`, which also mean "bug"; five places have their own rule | One small story for the type and the screens; S05-9 throws it from the start | About 90 throw sites and 287 test expectations name the two classes today; every sprint adds more, and sync needs the reasons |
| R6 | The test suite: 61 minutes of CI per push, files by QA round, 391 imports between test files | One CI story, one scan, three filing rules | +38% tests and +37% files in one sprint. The next sprint is mostly map, already the slowest folder |
| R7 | The overview's camera logic is seven fields and decisions made in `build`, because the seam can't say who moved the camera | Nothing now | A second screen that fits around an overlay (S05-17 is the first candidate) copies the pattern |

### R1 A Save compares with the stored row, not with what the form opened with

**What it is.** Every edit form builds a whole `…Fields` object from its
inputs and hands it to the repository, which writes the columns that differ
from the row *as stored at that moment*
(`core/data/write/row_writer.dart`, `_differing(stored, requested)`;
`changedColumns`; `LogEntryRepository.update`, "Replaces the fields of
entry"). The same shape is in `PropertyRepository.update`,
`MapFeatureRepository.update`, `ReminderRepository.update` and
`PlanRepository.updatePractice` (a draft's practice). Three more replace a
whole list: `PropertyOwnerRepository.setOwners`,
`AppraisalAccountRepository.setAccounts` and
`EntryFeatureRepository.setFeatures` each make the live rows "exactly" the
list given and soft-delete the rest.

One write already does it the other way: saving a plan edit names the
version it started from and is refused when that is "no longer the active
plan" (`PlanRepository`, search for that text).

**Why it matters.** On one phone the stored row is what the form opened
with, so "differs from stored" is "what the user changed". With sync
(SYN-4, SYN-5) a merge can land while a form is open:

- Phone B changes an entry's notes. Phone A has that entry's form open
  with the old notes, changes only the amount and saves. A's old notes
  differ from the stored row, so A writes them back as its own, newer
  change. B's edit is undone, though the two phones changed different
  fields, which SYN-4 says must both survive.
- Phone B adds a co-owner. Phone A, with Edit property open, saves a new
  phone number. A's list doesn't have B's owner, so `setOwners`
  soft-deletes it.

The earlier value is kept in history, so nothing is unrecoverable, but the
user sees their edit vanish with no conflict to explain it. The foundations
review didn't cover this; it reviewed the merge, not what a form sends.

**Recommendation.** D41: a Save names what it started from. The write path
takes the values the form opened with beside the values now and writes a
field only when the user changed it; a list is saved as what was added,
changed and removed. D40 already says this for placements, with a refusal
instead of a merge, so the two rules are one idea. Forms already hold their
starting row (`widget.initial`), and D31's snapshot already proves each
form knows what it opened with.

**When.** Not in Sprint 5: it adds no edit form of this kind (the feature
form's new dates are placements, under D40), so the cost doesn't grow
there. The sync design pass confirms D41 and its story is built before
sync's first story (L1 in section 6). The one thing to do now is record
the rule, so no new write method is built as "replace the whole record".

### R2 A form's life is split between the guard and the form

**What it is.** D31 says one guard widget asks. Since S04-25, S04-34 and
S04-47 the guard also needs to know whether Save runs, whether the form is
closing and whether it is discarding, and that state lives in two places
that tell each other through two flags (`leaving`, `busy`) and six
callbacks (`inputs`, `onBusy`, `ask`, `discard`, `close` and, since D04-19's
fix, `onKept`).

| Where | State | Search for |
| --- | --- | --- |
| `core/widgets/discard_guard.dart` | Six fields: `_changed`, `_discarding`, `_discardingToBeReplaced`, `_left`, `_asking`, `_replacing` | `class _DiscardGuardState` |
| Each of the five forms | `_saving`, `_closing`, a `SavingNotice`, a `_save` that wraps the real save in `try`/`finally`, a `catch` with `isWriteRefusal`, an `_inputs` list, and the same text controllers listed again as `listenable` | `Future<void> _save()` in `chore_editor.dart`, `feature_form_screen.dart`, `property_form_screen.dart`, `practice_editor_screen.dart` |
| The entry form | The same, plus `_discarding`, `_locked`, `_waitingForPhotos`, and its own copy of the notice written before `SavingNotice` existed | `_savingNoticeShown`, `void _savingNotice()` in `entry_form_screen.dart` |
| The map's shape edit | A second implementation of "share one question": `_askingShape`, `_askDiscardShape`, `_checkShapeGuard` | `map_screen.dart` |

Four things follow from the split.

1. **A flag on one side that the other can't clear.** D04-19: the registry
   tells the guard it was kept, the guard clears its `_discarding`, and the
   entry form's own `_discarding` stays set, so the form can't be saved or
   left. Observation 129 is the same for the property form's suggesters.
   The fix merged today is correct, and shows what the split costs: a
   sixth callback (`onKept`), an undo of the discard in two list classes
   (`keptAfterDiscard` in `core/widgets/photo_list.dart` and
   `document_list.dart`), `reopen` on the address suggester, one more
   frame's wait in the guard's `_back`, and six new test files of about
   1,300 lines. All of it serves a case QA's report says no user can reach,
   because no form's `discard` can throw today. A later form whose
   `discard` sets anything must know to pass `onKept`.
2. **Queries with side effects** (observation 111). `FormGuards.refusesPush`
   calls each form's `busy`, which is `_busyToBePushedOver`, which calls
   `onBusy` and shows "Saving…". `_askToBeReplaced` does the same before it
   answers false. Whoever asks is assumed to be about to drop a
   navigation. Sync, a link from outside or a test can't ask "is a Save
   running?" without showing a message.
3. **Registration is a side effect of `build`.** `_check()` in the guard's
   `build`, and `_checkShapeGuard()` in the map's `build`, register and
   unregister. The registry's order ("the last registered first") is
   therefore the order in which forms last became changed, not their order
   on screen: a form under another that changes later (photos arriving for
   the entry form under a pushed "Log work") is asked first.
4. **Rules each form must remember**, with no test that fails when a new
   form forgets one: set `_saving` before validating and clear it in
   `finally`; hide the notice there; set `_closing` before popping; pass
   `busy`, `leaving` and `onBusy`; list every input in `_inputs` and every
   controller in `listenable`; call `setState` for any other input;
   catch refusals. A forgotten input is a change Back drops with no
   question.

**Why it matters for Sprint 5 and sync.** [map-history.md](map-history.md)
6.10 already asks for a new step: the feature form's "Add to the 2023
map?" must come after the fields are checked and before the form is busy.
With `_saving` set at the top of `_save` in each form, that is another
hand-made phase in one form's copy. S05-5, S05-7 and S05-11 all change a
guarded form. Later forms (census, report settings, members, plan
versions) each copy the protocol again.

**Recommendation.** D42: a form's life is one state, owned by one object
the form holds and the guard reads. In code, a `FormSession`:

- it takes the form's inputs once (a controller given to it is both
  snapshotted and listened to), its question and its discard;
- `save` runs the form's save as phases: checking, an optional question,
  writing. Only writing (and the entry form's wait for photos and the
  position) is busy. It catches refusals by the one rule and shows
  "Saving…" itself;
- "kept" resets the session, so there is no second flag to clear;
- a form's `discard` is cleanup and can't stop a navigation. If one
  throws, the error is reported and the navigation goes on; a file it
  left is taken by the sweep (D3). Then no form is ever "kept" after its
  discard ran, and `onKept`, the two `keptAfterDiscard` and `reopen` have
  nothing to do. This reverses S04-35 AC13, which drops the navigation
  and makes every form usable again. The user had answered "Discard" for
  every form; going on is what they asked for, and it is the simpler
  rule. Nothing a user can reach today changes either way;
- the registry's API stays (`register`, `mayReplaceStack`, `hasChanges`,
  `count`), so its 38 and 42 uses in tests stand. `busy` becomes a pure
  query and saying why becomes a separate call;
- registration follows the session's notifications, not `build`.

Behavior doesn't change, so the forms' own widget tests are the safety net
and should pass unchanged. S05-19 in section 6 says what its criteria pin.

**Cost now and later.** Now: the guard, the registry, `notifications.dart`
and the five forms, which lose about 45 lines each; the tests that build a
`DiscardGuard` or call `refusesPush` directly change (4 and 2 files); and
if AC13 is reversed, its tests and D04-19's are replaced by one. Later:
the same, plus every form added meanwhile and every case patched into
five copies.

### R3 The registry asks about a navigation; the map's tools are lost by a change of property

**What it is.** D31 has navigation that replaces the stack ask the open
guards. That is right for a form, which is a route on the stack being
replaced. The Map tab is a branch the shell keeps (`StatefulShellRoute.
indexedStack` in `app.dart`), so going Home loses nothing on it. What ends
a map tool is another property becoming current (D25; `didUpdateWidget` in
`map_screen.dart`, "every tool belonged to the last one"). The registry
doesn't know the difference, and only one of the three tools is in it
(S04-33's shape edit).

A throwaway widget test in a scratch copy, on the app as built:

| Probe | Result |
| --- | --- |
| An area being drawn, 3 points placed; a Home reminder for **another** property is tapped | No question. Home opens for the other property; back on the Map tab the drawing is gone. The registry held no guard while drawing |
| The same drawing; a Home reminder for the **same** property | No question, and the drawing is still there with its 3 points: the tab kept it |
| A shape edit with one point moved; a Home reminder for the **same** property | "Discard changes to this shape?" is asked, though going Home would have kept the edit as it kept the drawing. "Discard" ends it |

By reading, the first row is not only reminders. The Map tab's own title
is disabled while a tool runs (`_canSwitchProperty`), but Home's title
opens the same picker, and "Log work" opened from a reminder for another
property makes that property current when it saves (`_close` in
`entry_form_screen.dart`). Either ends a drawing of any length, or a
"Move", with no question. A boundary traced point by point in the field is
the most work a user can lose in this app without being asked.

**Why it matters.** Sprint 5 adds tools and states that a change of
property ends: fixes on a past year's map, a visit to a date, boxes over a
tool. Its design builds on the shape edit's behavior (6.10: "a reminder's
'Discard' ends the edit and closes the box"). Later selectors (an invite,
a link, sync removing a property) will end tools the same silent way.

**Recommendation.** D43: what ends work asks first, at the place that ends
it.

- Replacing the stack asks the forms on the stack, as today.
- Making another property current asks the map's tools that hold unsaved
  work, through D25's one function, so every picker, reminder, save and
  later selector is covered by one check. All three tools register: a
  drawing with a point, a "Move" with the point moved, a changed shape
  edit.
- Leaving the tab asks nothing, and a reminder for the same property asks
  nothing about a tool.

This changes what users see in two cases (a question where there was none;
no question where there was one), so it is the owner's call: Q213.

**Cost now and later.** Now: one story (S05-20) in `form_guards.dart`,
`current_property.dart`, `notifications.dart` and the map's three tools.
After Sprint 5: the same, plus S05-10's, S05-11's and S05-14's criteria and
tests for boxes over tools, written on the behavior that changes.

### R4 "Only while current" has seven spellings

**What it is.** After a wait, the map's screens go on only while what they
waited for is still what the user is looking at. Each site says it its own
way:

| Spelling | Where (search in `features/map/`) | Count |
| --- | --- | --- |
| `_isCurrent(propertyId)` | `_saveBoundary`, `_offerBoundaryAcres`, `_openBoundary`, `_saveEdit` | 7 |
| `identical(_drawing, drawing)` | `_cancelDrawing`, `_changeTool`, `_finishDrawing`, `_saveBoundary` | 4 |
| `identical(_edit?.original, edit.original)` | `_cancelEdit` | 1 |
| `_moving?.id != feature.id`, with `widget.property.id != propertyId` | `_confirmMove` | 3 |
| `!_showing \|\| …` | `_addMyPosition`, `_moveToMyLocation`, `_addPointAtMyLocation` | 4 |
| `ModalRoute.of(context)?.isCurrent == true` | `_close` and `_delete` in `feature_sheet.dart`; `boundary_sheet.dart` | 4 |
| `!mounted` alone | everywhere else | 29 |

`map_screen.dart` has 36 `await`s, `feature_sheet.dart` 9 and
`boundary_sheet.dart` 7. D04-13, D04-14 and D04-17 were each one missing
check. Two more are still loose: `_confirmMove` ends with
`if (mounted) _cancelMove()` after its write, whatever is being moved by
then, and `_goToMyLocation` checks only `mounted` (S05-16 covers its
messages). Neither is reachable in a way that harms data today.

**Why it matters.** [map-history.md](map-history.md) 6.10 lists the waits
Sprint 5 adds: a box and often a date picker between every tool's intent
and its write, on three kinds of view instead of one. The rule is written
into each story's criteria (S05-4 AC6, S05-10 AC9, S05-14, S05-8), which
is right, but each criterion is met by hand and proved by a test someone
has to think of.

**Recommendation.** D44: one token, taken before the first wait and asked
after every wait, and a source scan that fails when a wait has no check.

- The token says what the answer is for: this screen (mounted), this
  property, this view (today; from S05-3 a year, from S05-12 a date), and
  when it is taken for a tool, this run of that tool. A sheet's token is
  its route being current. One getter answers, for example `asked.still`.
- A tool's run is an identity that begins when the tool starts and ends
  when it ends, not the tool's value: a point added to a drawing while a
  position is being found must not make the fix stale.
- The scan uses the `analyzer` package as `test/support/surface_scan.dart`
  does. In the Map tab's State classes and its sheets, the statement after
  one that awaits must be the check, unless the await ends the method or
  its line carries a comment saying why none is needed. The test lists the
  exemptions so a reviewer sees them. The exact syntax rule is the
  developer's; the criteria pin what it must catch.

Routed forms are out of the scan: their life is R2's session.

**Cost now and later.** Now: mechanical, in three files, with D04-13's,
D04-14's, D04-17's, S04-5 AC4's and S04-30's tests as the net. Later: the
same, with Sprint 5's waits written in the seven spellings first.

### R5 A refused write has no type of its own

**What it is.** S04-34 put the rule in one function: `isWriteRefusal` is
true for any `Exception`, `ArgumentError` or `StateError`
(`core/domain/write_refusal.dart`). Twelve sites use it or
`writeSucceeded` or `saveOrSay`. Three problems remain.

1. **The same classes mean "bug".** `RowWriter.update` throws `StateError`
   for "is set once" and `ArgumentError` for "is set by RowWriter"; both
   are a caller's mistake, not something to tell a user. `RangeError` and a
   collection's "No element" are subtypes too (observation 100). Inside a
   write, such a bug now shows "couldn't be saved" and no test sees it.
2. **Screens read the reason from the class.** `feature_sheet.dart`
   (`error is ArgumentError` in `onPrepared`) shows the over-limit message
   for any `ArgumentError`, and `PhotoRepository.add` throws one for a
   caption that is too long and for a wrong call as well as for the limit.
   `property_documents_section.dart` does the same with "too many
   documents".
3. **Five places have another rule.** `map_icons_screen.dart` (`_save`),
   `place_on_map_screen.dart` (`_save`) and `map_point_row.dart` (two)
   catch `on Object`, so a bug there is swallowed, the opposite of S04-34's
   "any other error surfaces". `property_documents_section.dart` leaves out
   `StateError` (observation 130).

**Why it matters.** Sync and roles add reasons a user must be able to tell
apart: not allowed (a Viewer, USR-4), changed on another phone (D40), gone.
Today about 90 throw sites under `core/data/` use the two classes, and 287
test expectations in about 100 files name them (`throwsArgumentError`,
`throwsStateError`). S05-9 is about to add the next batch.

**This revises [map-history.md](map-history.md) 6.10**, which said "No new
error type here" and left it to the sync design pass. Having now read the
write path's own throws, I recommend the type now and the conversion later.
What 6.10 says about messages stands: each tool still shows its one
message, whatever the reason.

**Recommendation.** D45: a refused write is one type, `WriteRefused`, an
`Exception` that carries a reason from a short list that can grow
(`invalid`, `gone`, `changed`, `limit`; later `notAllowed`). It is thrown,
never stored, so D6 doesn't apply. `ArgumentError` and `StateError` go back
to meaning a caller's mistake.

- Now (S05-21): the type; the two limit refusals throw it, and the two
  screens read the reason; the five places use the one rule. S05-9's new
  writes throw it from the start.
- Before sync (L2): the existing throw sites convert table by table, and
  `isWriteRefusal` narrows to `Exception`. Until then it stays as it is,
  so nothing that works today changes.

### R6 The test suite: time, shape and growth

**The numbers.** From CI's run of `8af46de` (2026-12-05), its "Test" step:

| Measure | Value |
| --- | --- |
| Tests and files | 8,179 passed in 646 files (8,269 in 661 by QA round 31) |
| One run of the suite | 27.6 minutes; the Central-time run after it, 26.5; the whole job, 61.5 |
| Files running tests at once | Never more than 2 (the `test` package's default is half the cores). For 26% of the step none was: both slots were loading |
| Load against run, per file | About 2.4 s to load and 2.7 s to run, on average. Nearly half of CI's test time is loading files |
| Slow tests | 2 over 5 s, 31 over 2 s, 226 over 1 s. No small set of slow tests explains the time |
| By folder | `features/map` 31% of run time (87 files), `features/properties` 17%, `features/log` 12%; all of `core/` 11% with 53% of the tests |
| QA's files | 262 of 661 files (40%), 36% of the tests, 44% of run time |
| Growth in v0.4.0 | 5,989 to 8,269 tests (+38%), 481 to 661 files (+37%); 59,000 lines of test for 7,300 lines of app code |

The slowest files are tables of whole-app widget tests:
`test/system_bar_guard_test.dart` (59 s, 240 tests),
`test/features/map/map_overlays_layout_test.dart` (40 s, 176),
`test/features/map/activity_field_closed_qa_test.dart` (26 s, 121),
`test/qa_s04_43_system_bar_test.dart` (25 s, 80). A whole-app widget test
costs about 0.4 s on CI and 0.5 to 1 s on the shared cloud machine.

**CI.** `.github/workflows/ci.yml` runs on every push to every branch, with
no `concurrency` group and no path filter, and runs the suite twice in a
row. 28 of the 96 first-parent commits since v0.3.1 changed only documents,
and each ran the full hour. When this was written, eight runs of
`sprint-04` were in progress at once. Minutes are free on a public
repository, so the cost is time: an hour before a merge is known good, and
an hour before the Release button's APK starts to build. One more sprint at
this rate is about 80 minutes.

`flutter test --total-shards` does not help much: the `test` package cuts
each file's tests into shards (`_shardSuite` in `test_core`'s
`runner.dart`), so every shard still loads every file, and loading is half
the time. Splitting **the list of files** does.

**Shape.** Three habits make the suite larger and harder to change than its
test count suggests.

- **Files by round.** 142 files are named for a QA round
  (`form_guards_round20_qa_test.dart`), 11 for a story. A rule's tests are
  then spread over the developer's file and several rounds': 33 test
  files touch the discard guard (39 after D04-19's fix). A developer
  changing a rule has to find them, and each file is another 2.4 s of
  loading.
- **Tests importing tests.** 187 test files import one of 87 other test
  files for their helpers, 391 imports in all
  (`add_point_test.dart` is imported by 38). Each import compiles the other
  file's tests into this one, and a change to a helper recompiles its
  importers.
- **"(as built)" tests.** 33 tests in 19 files carry it in their name (at
  `bd3845c`). Each pins a behavior QA questioned. Some are now simply the
  behavior (their observation was closed "No change") and keep a name that
  says otherwise; some wait for a fix. Nothing lists them, so nothing shows
  when one has outlived its reason. S04-35 deleted four when it fixed their
  defects, which is the right pattern.

Duplication between developer and QA tests is real but is the point of
independent QA, and I couldn't measure it reliably: for the registry,
2 of QA's 3 tests restate the developer's. A bulk dedupe isn't worth its
risk.

**Recommendation.** Delete nothing now. Four steps:

1. **CI (S05-22).** Run the tests as parallel jobs, both zones in full,
   each zone split into three shards by file list; build the debug APK
   beside them; cancel a branch's superseded runs; start no run for a push
   that changes only planning documents. By the numbers above a push takes
   about 12 minutes instead of 61 (an estimate; the first run measures it).
   Print the 20 slowest files in each run so growth is seen.
2. **The same split for agents.** A committed script takes every Nth file
   of the sorted list, so a full local run is six shards of about 110
   files, each well inside the 30-minute limit, complete and disjoint by
   construction. The ad hoc folder groups have already run one file twice
   (round 27) and left a tally 15 short (round 31).
3. **Filing rules** (T1 to T3 in section 5), for new tests from now on.
4. **Merge on touch.** When a story rewrites a unit, its developer merges
   that unit's round files into the unit's test file and removes a test
   only when another in the merged file has the same arrangement and
   asserts at least as much; QA confirms with a mutation probe that
   breaking the rule still fails a test. S05-19 and S05-18 are the first
   two chances (the guard's files; the map's current checks).

Tags are not recommended: the folders already separate fast from slow, and
tagging would touch 661 files to gain nothing the file split doesn't give.

### R7 The overview's camera is too stateful for one widget

**What it is.** `features/map/overview_map.dart` keeps seven fields to
decide when to fit (`_fittedPoints`, `_hasStatusCards`, `_bannerShown`,
`_lastFit`, `_fitsWaiting`, `_surfaceReady`, `_awaitingCards`), and
`_LastFit` has three more that change. Several are written in `build`,
which also schedules the fits (`_fitWhenPlacedChange`,
`_fitAgainBelowBanner`, `_awaitStatusCards`). Whether the user has moved
the camera since a fit is worked out by comparing camera positions
(`_noteCamera`).

The cause is in the seam, not the widget. `MapSurfaceController` lets a
screen say where the camera should go but not what covers the map, and
tells it that the camera moved but not who moved it
(`onPositionChanged: (_, _) => surface.controller.cameraChanged()` in the
surface drops flutter_map's "by a gesture" flag). So the screen measures
its cards after layout, converts them into `FitToBounds.topPadding`, moves
in a post-frame callback and infers the rest. D04-18 was the order of
three parties' post-frame callbacks (the overview's, the controller's
attach, flutter_map's own start fit).

Two smaller signs of the same gap: the fake surface doesn't model the
start, so a screen test can't prove start behavior (QA's "(fake vs real,
as built)" test in `overview_fit_banner_round30_qa_test.dart`); and the
surface resolves a `CameraMove` in two places that must agree (`_startFor`
and `_CameraView.apply`).

**Does it break D21 or D29?** No. `topPadding` is a plain number in a pure
type, `MapStatusCardsMeasure` lives in `features/map/`, and the renderer
places nothing.

**Why it matters.** It works, about 80 tests pin it, and no Sprint 5 story
changes the overview. The risk is the second copy: S05-17 (a feature
centered above its sheet) needs a bottom inset on a `CenterOn`, and the
property map has its own start logic in `build` (`_fitOnce`, `_fitTo`,
`_refitWithoutBoundary`). The report's map (RPT) will need the fit with no
flutter_map at all.

**Recommendation.** No story now. D46 as the rule for the next one: screens
say what (the bounds or point, and the insets of what covers the map), and
the seam decides when (at start, on attach, when the insets change and the
user hasn't moved the camera since the screen last asked). `topPadding`
becomes insets on both kinds of move. If S05-17 is built, it is built this
way (L3); otherwise the rule waits for the report's map.

## 5. Proposed decisions

All proposed, none accepted. D40 is still proposed too
([map-history.md](map-history.md) section 7); these follow it.

| # | Decision | Consequences |
| --- | --- | --- |
| D41 | *Accepted by the owner on 2026-12-05 (O56).* A Save changes only what the user changed. An edit form's Save gives the write path the values it opened with beside the values now, and a field is written only when they differ; a list (owners, accounts, an entry's features) is saved as what was added, changed and removed since it opened, never as a replacement. A write with nothing to start from (Move, a toggle, Remove) names only its own field. D40's check is this rule for placements, with a refusal where a merge would mislead. (R1; SYN-4, D5) | Two phones' edits to different fields of a row both survive, and a form left open while a sync lands can't undo it. No stored name changes. Every later edit form passes its starting values from the day it is built. |
| D42 | *Accepted by the owner on 2026-12-05 (O56).* A form's life is one state in one place: editing, asking, checking, writing, discarding, closed. The form holds one session object that owns it; the guard and the registry read it. The form gives its inputs once, and they are both snapshotted and listened to. Only writing (and a wait Save itself starts) is busy; a question asked before the write is not. What the registry answers is a pure query; telling the user why a navigation was dropped is a separate call. Registration follows the session, not `build`. A form's discard is cleanup: it never stops a navigation, an error in it is reported, and what it leaves is swept (D3); so a form is never kept after its discard ran. It adds to D31 and replaces none of it; it reverses S04-35 AC13. (R2; observations 77, 103, 111; D04-19) | A new form is a few lines and can't forget a rule; a box before a write is a phase, not a patch; sync and links can ask whether a Save runs without showing anything; and the code for a form half discarded and kept goes. |
| D43 | *Accepted by the owner on 2026-12-05 (O56).* What ends unsaved work asks first, at the place that ends it. Replacing the stack asks the forms on it (D31). Making another property current asks the map's tools that hold unsaved work, inside D25's one function, whatever called it. Leaving a tab asks nothing, since the tab keeps its tools. Every tool with unsaved work registers: a drawing, a move, a shape edit, and Sprint 5's. It amends D25's "a change of property ends any tool in progress" to "…after asking, when the tool holds unsaved work". (R3) | A drawing can't be dropped unasked by a picker, a reminder, a save or a later selector, and a tool the tab keeps isn't asked about. For the sync design pass: when the current property disappears, the fallback is selected through the same function, not silently. |
| D44 | *Accepted by the owner on 2026-12-05 (O56).* An answer that arrives after a wait is used only while what it was asked for is still current. A screen that waits takes one token before its first wait, which names its property, its view and, for a tool, that run of the tool (for a sheet, its route), and checks it after every wait in one spelling. A source scan fails a wait in the Map tab's screens and sheets that isn't followed by the check or marked with its reason. (R4; D04-13, D04-14, D04-17; map-history H10) | The rule is written once, a forgotten check fails a test instead of waiting for QA, and a new kind of view is added in one place. |
| D45 | *Accepted by the owner on 2026-12-05 (O56).* A refused write is one type, `WriteRefused`, an `Exception` with a reason from a list that can grow (invalid, gone, changed, limit; later not allowed). Screens show a message for it and for a failed write (`Exception`), and for nothing else; a reason is never read from an error's class. `ArgumentError` and `StateError` mean a caller's mistake and surface. It is never stored. New writes throw it from v0.5.0; existing ones convert before sync. (R5; observations 100, 130; S04-34) | A bug in a write path shows in tests again; sync's and roles' refusals get their words by adding a reason; the screens' rule is one function. |
| D46 | *Accepted by the owner on 2026-12-05 (O56).* Screens say what the camera should show: bounds or a point, and the insets of what covers the map. The seam decides when to apply it (at start, on attach, when the insets change) and knows whether the user has moved the camera since the screen last asked. Working out a fit for a size is one function, so the surface's start, its moves, the fake and a later renderer agree. No screen moves the camera from a post-frame callback or infers who moved it. (R7; D21; S04-46, S04-50, D04-18) | A second screen that fits around an overlay adds no state of its own, screen tests on the fake prove where a map starts, and the report can fit a map with no map package. |

**Team rules for the tests,** proposed for CLAUDE.md's "Team workflow" and
the agents' definitions (the owner's or the main session's edit; not
architecture decisions):

| # | Rule |
| --- | --- |
| T1 | A test is filed by what it tests. QA's tests for a unit go in that unit's one QA file (`<unit>_qa_test.dart`) or as a `group('QA …')` in its test file. No file is named for a round; the round goes in the test's name. Existing files move only under R6's merge on touch. |
| T2 | No test file imports another test file. Shared helpers live in `test/support/`. A scan pins it with an allow-list of today's imports that can only shrink (S05-23). |
| T3 | An "(as built)" test names its observation or defect. When the observation is closed "No change", the name loses "(as built)". When the behavior is fixed, the fixing story deletes it. Each QA report lists those that remain, with why. |
| T4 | A full local run is the committed file shards (S05-22), each named in the handoff with its count, never folder groups made up for the run. |

## 6. Proposed stories

For the analyst. Numbers continue from S05-17. Each says what its criteria
must pin; the wording is the analyst's.

### In v0.5.0, before or beside the map-by-year stories

| Story | Before | Files (no overlap between S05-18 and S05-19) |
| --- | --- | --- |
| S05-18 Late answers on the map: one check (D44) | S05-3, the first story to change `map_screen.dart`; at the latest S05-4 | `features/map/map_screen.dart`, `feature_sheet.dart`, `boundary_sheet.dart`, the other sheets; a helper in `core/widgets/`; a scan in `test/support/` |
| S05-19 One owner for a form's save and leave (D42) | S05-5 and S05-7 (steps 4 and 5); after QA's retest of D04-19 | `core/widgets/discard_guard.dart`, `saving_notice.dart`, `core/app/form_guards.dart`, `notifications.dart`, the five forms |
| S05-20 Map tools and a change of property (D43) | S05-10 (step 5); after S05-18, S05-19 and Q213 | `core/app/form_guards.dart`, `current_property.dart`, `notifications.dart`, `map_screen.dart` |
| S05-21 Write refusals: the type, and one rule in every screen (D45) | S05-9 (step 2) | `core/domain/write_refusal.dart`, the two limit throws, five places in four screens' files, `feature_sheet.dart`'s `onPrepared` |
| S05-22 CI and the test shards | Any time; sooner saves the most | `.github/workflows/ci.yml`, a script in `app/tool/`, `test/release_signing_qa_test.dart` |
| S05-23 No test imports a test: the scan | Any time | `test/support/`, one new test |

S05-18 and S05-19 touch different files and can run side by side as a
"step 0", while v0.4.0's last QA finishes. S05-21 and S05-22 are small and
fit beside step 1; S05-21's one change in `feature_sheet.dart` is in
`onPrepared`, so it merges after S05-18 or takes it.

**S05-18 Late answers on the map: one check.** Plumbing; nothing a user
sees changes. Criteria must pin:

1. One helper gives a token; it is still current only while the State is
   mounted, the same property is current, the same view shows and, for a
   tool's token, that run of the tool goes on. A sheet's token is current
   only while its route is. A point added to a drawing, or a drag, doesn't
   end the tool's run.
2. Every wait in the Map tab's State classes and sheets is followed by the
   check in that one spelling. `_isCurrent` and the six other spellings in
   R4's table are gone.
3. The scan passes on the code as built and fails when the check is
   removed after the write in `_saveEdit`, after the dialog in
   `_confirmMove`, after the read in `_openBoundary` and after the write in
   the feature sheet's `_delete` (four mutation cases). Each exemption
   carries its reason, and the test lists them.
4. D04-13's, D04-14's and D04-17's tests, S04-5 AC4's and S04-30's pass
   unchanged.
5. Given "Move" confirmed and its write in flight, when another property
   becomes current and a move of another point begins before the write
   lands, then the new move goes on untouched.
6. The view is part of the token from the start, with one value (today), so
   S05-3 and S05-12 add a year and a date in one place. S05-4 AC6,
   S05-10 AC9, S05-14 and S05-8 then name the helper.

**S05-19 One owner for a form's save and leave.** Nothing a user can reach
changes. Criteria must pin:

1. `DiscardGuard` takes a session; its `busy`, `leaving`, `onBusy` and
   `onKept` parameters are gone, and no form has a `_saving`, `_closing`
   or `_discarding` field or builds a `SavingNotice`. The entry form's own
   notice is gone; its words stay.
2. Every existing widget test of the five forms and of the shape edit
   passes unchanged, except those of criterion 3. The tests that build a
   `DiscardGuard` or call `refusesPush` directly
   (`discard_guard_test.dart`, `discard_throws_test.dart`,
   `discard_guard_round20_qa_test.dart`, `discard_guard_on_kept_test.dart`,
   `form_guards_busy_test.dart`,
   `s04_47_add_property_round27_qa_test.dart`) change with dated notes,
   and are merged by R6's rule.
3. Given every form answered "Discard" and one form's `discard` throws,
   then the other forms' discards still run, the navigation goes on, and
   the error is reported once. S04-35 AC13's tests and D04-19's
   (`*kept_after_discard*`, `discard_guard_on_kept_test.dart`,
   `address_suggester_reopen_test.dart`, QA's round 31 file) are replaced
   by this one, with a dated note in S04-35, and `keptAfterDiscard` and
   `reopen` are removed. **If the analyst or the owner keeps AC13
   instead,** this criterion becomes "D04-19's tests pass unchanged", the
   session tells the form it was kept, and the two undo methods stay;
   the rest of the story is the same.
4. Asking the registry whether a Save runs shows nothing, however often it
   is asked; a dropped navigation tells the busy form once; a busy form's
   question is never called.
5. A form whose input changes with no rebuild is registered; the guard's
   `build` makes no registry call.
6. A text controller is given once and is both in the snapshot and
   listened to; an input left out of the session is the only way to forget
   one.
7. A question between the check and the write is a phase: while its box
   shows, the form isn't busy, Back and a Home reminder ask "Discard
   changes?", a pushed reminder isn't dropped, and after "Discard" nothing
   is written. Tested on a generic form; S05-11 uses it.
8. S04-25's tests (the entry form locked while Save waits) pass unchanged.
9. A form that saved and then goes Home after a wait (Add property, and an
   entry saved for another property; observation 103) doesn't silently
   replace a screen pushed meanwhile.

**S05-20 Map tools and a change of property.** Waits for Q213. Criteria
must pin:

1. A drawing with at least one point, a "Move" whose point has moved and a
   changed shape edit are each asked about before another property becomes
   current, whichever caller chose it: Home's picker, the Properties list,
   a reminder's Home route, an entry or a property saved for another
   property. One dialog; the analyst words it with the tool and the
   property named.
2. "Keep" leaves the current property, the tool and the screen as they
   were. "Discard" ends the tool, writes nothing, and the property changes.
3. A Home reminder for the same property, and leaving the Map tab, ask
   nothing; all three tools are there on return. S04-33 AC4's tests change
   for this, with a dated note.
4. A tool with nothing unsaved (a drawing with no point, an unchanged edit)
   never asks.
5. The Map tab's own title stays disabled while a tool runs (S04-5 AC3).

**S05-21 Write refusals: the type, and one rule in every screen.** Criteria
must pin:

1. `WriteRefused` is an `Exception` with a reason; `isWriteRefusal` is
   unchanged, so nothing that shows a message today stops showing it.
2. The photo and document limits throw it with the limit reason, and the
   feature sheet and the property's documents choose their over-limit
   message from the reason. Given a refusal that isn't the limit (a caption
   too long), then the message is "couldn't be added", not the limit's.
3. `map_icons_screen.dart`, `place_on_map_screen.dart`, both writes in
   `map_point_row.dart` and `property_documents_section.dart` use the one
   rule: a refusal shows their message as today, and an `UnsupportedError`
   from the write surfaces, as S04-34 AC6 pins elsewhere.
4. No file under `features/` or `core/widgets/` tests an error's class to
   choose a message (a scan, or a line in the write-path scan).

With it, two edits to the Sprint 5 draft: S05-9's criteria say its writes
throw `WriteRefused` (gone, invalid, and changed for D40's check) where
they say `ArgumentError` and `StateError`; and its notes drop "No new
error type". S05-10 AC10's behavior and message don't change.

**S05-22 CI and the test shards.** Criteria must pin:

1. A script splits the sorted list of `test/**/*_test.dart` into N shards,
   every file in exactly one; a unit test proves the split for N from 1 to
   8. CI and agents use the same script.
2. CI runs both zones in full, each as three shards, as parallel jobs;
   analyze, the generated-code check and the debug APK run beside them;
   `release-build` waits for all of them. The Release button and a pushed
   tag behave as before. `test/release_signing_qa_test.dart` and the
   spelling scans of `ci.yml` change to match, with dated notes.
3. A newer push to a branch cancels that branch's run in progress. A run on
   `main`, a tag's and the Release button's are never canceled.
4. A push that changes only `docs/backlog/`, `docs/qa/` or
   `docs/design/*.md` starts no run. The story lists every file outside
   `app/` that a test reads (today under `docs/catalog/`,
   `docs/design/data/`, `docs/releases/`, `docs/release-signing.md` and
   `.github/`), and none of them is filtered.
5. Each run prints its 20 slowest files and keeps the JSON report as an
   artifact.
6. Recorded once in the handoff: the run's time before and after, and
   whether `-j 4` on the runner helps.

**S05-23 No test imports a test: the scan.** Criteria must pin: a test
fails when a file under `test/` imports another `_test.dart` file that
isn't on the allow-list; the allow-list is today's 391 imports, and the
test fails when an entry is no longer needed, so it only shrinks. No file
moves in this story.

### Later

| # | Story | When | What it must pin |
| --- | --- | --- | --- |
| L1 | A Save names what it started from (D41) | Before sync's first story; the sync design pass confirms the rule first | For each of the 5 record updates and 3 list writes: given a row changed underneath an open form in a field the user didn't touch (written directly in the test), when the form saves another field, then both values are stored and `changes` has one row for the form's field only. For a list: an item added underneath survives a Save that didn't remove it |
| L2 | The write path throws `WriteRefused` everywhere (D45) | Before sync, table by table | `isWriteRefusal` is true only for an `Exception`; a `StateError` thrown inside a write surfaces in a widget test; observation 100's "(as built)" test is deleted |
| L3 | Camera insets, and who moved the camera (D46) | With S05-17 if it is built; otherwise before the report's map | `FitToBounds.topPadding` becomes insets on both moves; the controller makes the last asked move again when the insets change and the user hasn't moved; the overview loses `_LastFit`, `_noteCamera`, `_fitsWaiting` and its post-frame moves; S04-46's and S04-50's tests pass unchanged; the fake starts where the real surface does |
| L4 | The fit as a pure function | The reports design (`docs/design/reports.md`, Q212) decides | A fit for a size gives the same center and zoom as flutter_map's, to a stated tolerance |

## 7. For the owner

Four questions. None changes what is stored.

| # | Question | Recommendation |
| --- | --- | --- |
| Q213 | Today a drawing in progress, or a "Move", is dropped with no question when another property becomes current (from Home's picker, a reminder, or an entry saved for another property), while a shape edit is asked about even when nothing would be lost. Should every map tool with unsaved work ask before another property becomes current, and none ask when only the tab is left (D43)? | **Yes.** It is one rule for all tools, and a traced boundary is the most work the app can lose unasked. The other choice is to leave it as built and write Sprint 5's boxes on it |
| Q214 | Accept D42, D44 and D45 (the form's one state, the one check after a wait, the refusal type) for v0.5.0, D43 with Q213, D41 as the rule the sync design must confirm, and D46 as the rule for the next camera story? | **Accept.** D42, D44 and D45 change nothing a user sees. D42 also reverses S04-35 AC13: a form's discard that throws would no longer stop the navigation. No form's discard can throw today, so no user can reach that case; S05-19's criterion 3 says what to do if AC13 is kept |
| Q215 | Build S05-18 to S05-21 before the map-by-year stories that touch the same files? It is four small stories, two of them as a "step 0" before S05-1 starts. | **Yes.** Each is cheaper before Sprint 5 adds its boxes than after. If time is short, keep S05-18 and S05-19 and move S05-20 behind S05-10 |
| Q216 | Change how the tests run (S05-22: parallel jobs, superseded runs canceled, no run for planning-only pushes) and add T1 to T4 to CLAUDE.md? Both zones still run in full. | **Yes.** A push is checked in about 12 minutes instead of 61, and nothing is deleted |

## 8. Smaller notes, and what is not recommended

Notes, none needing a story of its own:

- **The registry's order** is the order forms became changed, not their
  order on screen (R2, point 3). D42's registration by session fixes it as
  a side effect; S05-19 can pin "the top form is asked first".
- **The text scale is read twice** for the counties' names: by the overview
  for the rule, and by the surface for each box
  (`MediaQuery.textScalerOf` in `overview_map.dart` and in
  `_referenceLabelLayer`). They can't differ today. A second renderer
  should be given the scale with the scene; a line for L3 or the reports
  design.
- **flutter_map is pinned at 8.3.2**, and two workarounds depend on its
  internals (`_remount` for double-tap zoom; `_startFor` for the start
  fit). 8.4.0 is out. Upgrade it only as its own story, with the
  real-surface tests (`test/core/map/flutter_map_surface_start_test.dart`,
  `test/features/map/map_start_tiles_test.dart`).
- **`map_screen.dart` is 1,856 lines** with about 20 state fields, and 11
  of Sprint 5's 17 stories name it, one developer at a time. The build
  order already serializes them. I don't recommend restructuring its tools
  into classes before Sprint 5: no defect came from the tools' fields, and
  S05-18 touches every async method anyway. If merges start to conflict,
  split the file by moving code, not by redesigning it.
- **When the current property disappears** (sync, a removed member),
  `pickCurrentProperty` falls back to the first by name with no event.
  For the sync design pass: select the fallback through D25's function so
  D43's question and D28's end of the overview apply.

Not recommended:

- **Deleting duplicated tests in bulk.** The risk of losing a case nobody
  remembers is larger than the time saved; merge on touch does it safely.
- **Tagging tests** (R6).
- **Dropping the Central-time run,** or cutting it to a tagged subset. It
  exists to catch zone mistakes nobody predicted, and as a parallel job it
  costs no wall time.
- **A draft store for forms.** D31 says nothing is kept as a draft, and
  nothing found here argues otherwise.
- **Moving the overview's camera logic now** (R7): it works and is pinned;
  the gain comes with the second user.
