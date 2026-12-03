# Sprint 04 backlog

Started by the analyst on 2026-11-30 from the owner's decision O17
(`docs/design/decisions.md`). **Not planned yet:** this file only collects
what is already decided for Sprint 4. Full stories, a sprint goal, the out of
scope list and the open questions come when the sprint is planned, after the
architect's sync design pass (O6). Sprint 4 builds on Sprint 3
(`sprint-03.md`).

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

## Carried over from Sprint 3

Added by the analyst on 2026-12-01 from the triage of Sprint 3's open QA
observations (`docs/qa/sprint-03-report.md`; `sprint-03.md`, the update of
2026-12-01 and section 3). Each is low or trivial: no user meets it on one
phone in normal use today, so it didn't hold up v0.3.0. Each becomes a
story, or joins one, when Sprint 4 is planned. What a user would meet went
into S03-32 instead.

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
   cancelled.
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
   - observation 194: `partSquareMetres` nets the lobes of a part whose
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
    labelled as an image is stored and that tile shows blank for 30 days.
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
    Q121 test, which pins today's behaviour, changes with it.
16. **"Put your property on the map" only for an empty property** (Q122,
    observation 251; S03-8 AC6, S03-13, low). The card shows only when the
    property has no feature with a readable shape and no boundary. When the
    filters hide every feature, there is no card, the camera goes where it
    would with nothing hidden, and the bar's "Showing 0 of 12 features"
    with "Clear" (and the legend's "Nothing to show…") explain the empty
    map. QA's Q122 test changes with it.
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
25. **The "Go to my location" dot takes a tap on a point's centre**
    (observation 291; S03-8, S03-9, low). The 22 dp dot is drawn on top, so
    after "Go to my location" a tap on the middle of the feeder the user
    stands at is a tap on the map. The dot ignores pointers, so the tap
    reaches the point.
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
dialog's gallery sentence when the gallery copy failed) went to the main
session as a possible change before v0.3.0, and becomes an item here if it
waits.
