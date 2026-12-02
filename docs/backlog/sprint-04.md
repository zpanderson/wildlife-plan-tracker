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
   first.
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

Not carried over: observation 196 (the start-up sweep and a photo type this
version doesn't know) went to the developer; observations 188, 190, 197 to
200 needed only wording or nothing (QA agreed, or closed them). From the
second triage: observations 126 and 148 went into S03-32 (AC9, AC10);
80, 86, 102 and 129 (points 4 and 5) needed only wording in `sprint-03.md`;
87, 127, 147 and 149 to 152 needed nothing; 129 point 6 is the owner's
question Q116 (`sprint-03.md`, section 4), answered as O22 (item 13).
