# The map's overlays on small screens

Written by the architect on 2026-12-07, at `sprint-05` commit `70cda13`
(schema v5; every required Sprint 5 story `Done`; the later commit
`6ac5baf` changes only the sprint file). It answers what QA and the
analyst left with the architect before v0.5.0 is released: two defects
(D05-15, D05-16), three observations on how the Map tab's overlays share a
small body (37, 63, 80), and three design questions (52, 53, 54).

It builds on the [map design](map.md), section 11 of the
[map history design](map-history.md) ("The form of S05-15's sign") and
[D1 to D46](decisions.md). D03-111 and D03-140 are Sprint 3's two layout
defects; their text is in `docs/backlog/sprint-03.md` and in the comments
of the code they changed, not in `map.md`.

References name a file and what to search for, not line numbers.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [What is sound and stays](#3-what-is-sound-and-stays)
4. [The causes](#4-the-causes)
5. [The rule](#5-the-rule)
6. [What the tests must pin](#6-what-the-tests-must-pin)
7. [The three design questions](#7-the-three-design-questions)
8. [Proposed decisions](#8-proposed-decisions)
9. [Proposed stories](#9-proposed-stories)
10. [For the owner](#10-for-the-owner)
11. [Left for later, and not recommended](#11-left-for-later-and-not-recommended)

## 1. Verdict

**The layout's structure is sound, and one rule settles four of the five
items; v0.5.0 should build it.** The Map tab's body has the right parts
in the right places (a map, a tool's bar under it, overlays laid out
around the credit by one widget for both maps). What it lacks is a rule
for when they don't all fit. Today three things are sized with no regard
to their own least size: a tool bar's cap can fall below its buttons, the
map's buttons take whatever width they want, and the "More" chip is laid
over a column of any width or height. So under pressure things are
squeezed, cut or laid over each other instead of giving way. The rule is:
**nothing on the map's body is squeezed; what has no room for its least
size steps aside until there is, in a fixed order, and only text gives up
height.** "Add" already does this (S05-11). Three small changes, in five
files, apply it to the bars, the buttons and the chip. A throwaway build
of them (section 2) removed every failure QA reported and every one a
wider sweep found, and changed no existing test but the eight that pin
today's failures.

The five items are wider than reported. Observation 80 needs no tool: a
tap on "Go to my location" with location off is enough. D05-15 also
reaches the drawing and editing bars. And in landscape the "More" chip's
touch target is cut to about 27 dp. All are minor and most last four
seconds, but two come from this release's own stories (S05-26's fourth
button, S05-15's chip), and each later bar, button or language would
repeat them, so the rule is cheapest now.

Observation 63 is the rule working, and needs no change. Observation 37
(the chip over "Clear") stays as built for v0.5.0, with the owner's phone
check to judge it. Observations 52 and 53 are corrected in
`map-history.md`. Observation 54 is real but unreachable by a person
today; D44 should be widened before the first sync story, not in v0.5.0.

## 2. What was checked

- **Read:** `app/lib/features/map/map_overlays.dart`, `map_buttons.dart`,
  `map_screen.dart` (`_MapBody`, the status cards, `_showMessage`),
  `crosshair.dart`, `drawing/drawing_bar.dart`, `overview_map.dart`'s use
  of `MapOverlays`, `core/map/map_credit.dart` and `map_crosshair.dart`,
  `core/widgets/asked.dart`, `features/log/entry_screen.dart`,
  `features/import/import_wizard_screen.dart`,
  `core/widgets/discard_edit.dart`,
  `core/domain/map/placement_changes.dart` and `placement_texts.dart`.
  The tests `map_overlays_layout_test.dart`, `map_overlays_test.dart`,
  `map_messages_test.dart`, `map_messages_round5_qa_test.dart` and
  `test/support/late_answer_scan.dart`. QA's Sprint 5 report on each
  item, S04-32 in `sprint-04.md`, and the fourth triage in
  `sprint-05.md`.
- **Measured, as built.** A probe in a scratch copy of `70cda13` (a git
  worktree in the session's scratchpad, since removed), on the real map
  surface with Roboto, offline, on a property with a placed point, so
  all four buttons show. It reproduced each of QA's cases and found the
  wider ones in section 4.
- **A sweep.** One checker (section 6) run over 8 sizes (320 x 568, 340
  x 640, 360 x 640, 360 x 740, 412 x 915, 568 x 320, 640 x 360 and 740 x
  360 dp), 3 text sizes (1.0x, 1.3x, 2.0x), 5 modes (no tool, "Point at
  the center of the map", "Move", drawing an area, editing a shape) and
  3 moments (no message, "Location is off for …" showing, after it
  goes): 360 states.
  - As built: 104 states break at least one check (449 breaks).
  - With the throwaway build: none.
- **A throwaway build of the rule,** in the same scratch copy
  (`app/lib` in the repository is untouched): 178 lines added and 71
  removed in five files, much of it one widget indented a level deeper.
  With it, all of `test/features/map` ran: 2,213 passed, 1 skipped and 8
  failed. The eight that fail are the seven "(as built)" tests for
  D05-15 and observation 80, and v0.4.0's "cramped case, today" test,
  each of which pins a failure the rule removes. The rest of the suite
  wasn't run: nothing outside `features/map/` uses the five files. S03-32 AC6's, S04-32 AC2's, D03-111's
  and D03-140's matrices, the overview's fit tests (S04-46, S04-50),
  S05-15's and S05-26's pass unchanged.
- **The button rows of the bars,** as laid out: "Cancel", "Finish" and
  "Save" are 56 dp high at every size tried, with bold text too. "Place
  point" and "Use my location" wrap onto two lines and are 80 dp high at
  2.0x on 320 and 360 dp wide phones.
- **D44's scan run over the rest of the app** (a throwaway test): of 108
  waits in the screens outside `features/map/`, it flags 109 places; of
  65 in `core/widgets/`, 55.
- **Logs** are in the session's scratchpad, under `arch/` (a temporary
  folder, so they may not outlast the session): `probe1.log`
  (as built), `probe1-proto3.log`, `probe2.log` (the bars' buttons),
  `sweep-asbuilt.log`, `sweep-proto3.log`, `proto3-maptests.log`, the
  probes themselves in `arch/probes/`, and the throwaway build as
  `arch/prototype3.patch`. The patch is evidence, not a patch to apply:
  it has no tests, no docs and prototype names.
- **Not checked:** a phone. Every number is from widget tests on the
  host. The release's phone checks (section 9) cover what only a phone
  shows.

## 3. What is sound and stays

- **One widget lays out what lies over the map, for both maps**
  (`MapOverlays`; S04-15 AC1). The rule goes in once and reaches the
  overview.
- **A tool's bar sits under the map, not over it** (D03-111), so the
  crosshair is always the map's center and the credit ends above the bar.
- **The overlays are laid out around the credit, measured as it is drawn**
  (`MapCredit.heightFor`).
- **The 48 dp square at the map's center is kept clear of the status
  cards** while a tool's bar shows and on the overview (D03-140, S04-16).
- **"Add" steps aside when a message leaves it no room** (S05-11's room
  check, `_actionHeight` in `map_overlays.dart`). This is the rule; the
  rest of the body doesn't follow it yet.
- **The drawing and editing bars lift over a message** (S04-32 AC2), and
  the map keeps 240 dp beside a bar where the body allows
  (`_MapBody.minMapHeight`).
- **The "More" chip's form** (design 11): a pill over the cards' bottom
  edge, inside their column, shown only while more lies below. It gains
  two guards (5.3) and keeps its place (section 4, observation 37).
- **Nothing here is stored.** No table, setting, wire name or text
  changes, so D6, D9 and O15 aren't touched, and any of this can change
  again without a migration.

## 4. The causes

Ranked by what each costs if left: the first two are met again by every
later map button, tool bar and language.

### F1. The map's buttons take whatever width they want (observation 80, and v0.4.0's observation 21)

- **What.** `MapButtons` (`map_buttons.dart`, search
  `direction: Axis.vertical`) is a `Wrap` that runs down a column and,
  when the map is too short, wraps into more columns to the left. It sits
  in `MapOverlays`' row as a child with no width limit (`_laidOut`, search
  `Alignment.bottomCenter`), so the cards' column gets what is left.
  Nothing stops the columns reaching the center square or starving the
  cards.
- **Measured, as built** (four buttons, offline):

  | Where | What happens |
  | --- | --- |
  | 320 x 568 dp, 2.0x, **no tool**, "Location is off for …" (268 dp tall) | Four in a row; the cards' column is 80 dp wide; the "More" pill overflows by 31 dp. With three buttons the column is 136 dp and nothing overflows |
  | 320 x 568 dp, 1.3x, drawing, the same message (132 dp) | The map is 180 dp. Four in a row; "Zoom in" and "Zoom out" over the center square; the pill overflows by 8.7 dp |
  | 320 x 568 dp, 2.0x, drawing, the same message | The map is 98.4 dp. The four buttons are squeezed to 12.4 dp high; the pill overflows by 31 dp |
  | 360 x 640 dp, 2.0x, drawing, the same message | Nothing overflows, but "Zoom in" and "Zoom out" are over the center square |

- **Wider than reported, twice.**
  - It needs no tool. "Go to my location" with location off, on a 320 dp
    wide phone at 2.0x, is the first row. So QA's smallest fix ("Show
    property" steps aside while a tool's bar is lifted) wouldn't cover it.
  - On 360 dp wide phones nothing overflows, but two buttons cover the
    crosshair. QA's "never on 360 dp wide phones" is about the overflow.
- **Why it matters.**
  - NFR-5: a map button 12 dp high, and a crosshair under two buttons
    while "Add my position" has just failed and the user must place the
    point by hand.
  - It is a regression of v0.5.0: with three buttons, none of this
    overflowed.
  - Every later map button meets it again: the fourth button was enough.
    The property map has no "Map layers" button yet, and a route
    recording (NFR-8) or a measuring tool would add one.
  - v0.4.0 closed observation 21 ("Zoom in" over the crosshair's arm
    under a long message) as "No change". The same cause; the rule
    removes it too.
- **Cost.** Now: one pure function and a width limit (5.2). Later: the
  same, plus a QA round of measurements for each button added meanwhile.

### F2. A tool bar's cap can fall below its buttons (D05-15, D05-16)

- **What.** `_MapBody` caps a bar's height (`map_screen.dart`, search
  `maxBarHeight`): the larger of 40% of the body and the body less 240
  dp, worked out on the body less a lifted message. The bar's own column
  (`CrosshairBar` in `crosshair.dart`; `_Bar` in
  `drawing/drawing_bar.dart`) scrolls its text and keeps its buttons, so
  it needs at least its padding, a gap and its buttons: 92 dp for the
  crosshair's and "Move"'s bar, 88 dp for the drawing and editing bars,
  more when a label wraps. Nothing keeps the cap above that.
- **Measured, as built:**

  | Where | Cap | Bar needs | Short by |
  | --- | --- | --- | --- |
  | 640 x 360 dp, any text size, "Point at the center of the map" or "Move" | 89.6 dp | 92 dp | 2.4 dp (D05-15) |
  | 568 x 320 dp, the same | 73.6 dp | 92 dp | 18.4 dp (D05-15) |
  | 568 x 320 dp, **drawing or editing**, no message | 73.6 dp | 88 dp | 14.4 dp |
  | 320 x 568 dp, 2.0x, drawing or editing, "Location is off for …" | 65.6 dp | 88 dp | 22.4 dp: "Cancel" and "Finish" run 10.4 dp under the message (D05-16) |
  | 640 x 360 dp, 1.0x, drawing, the same message (68 dp tall there) | 62.4 dp | 88 dp | 25.6 dp |
  | 640 x 360 dp, 2.0x, drawing, the same message (148 dp) | 30.4 dp | 88 dp | 57.6 dp; the map's buttons are 3.6 dp high |

  QA's "overflows by 20 dp" for D05-16 is the number Flutter reports
  while the message slides in; at rest the bar is 22.4 dp short, which is
  QA's 10.4 dp under the message plus the bar's 12 dp of padding.
- **Wider than reported.** D05-15 names the crosshair's and "Move"'s
  bar. The drawing and editing bars overflow too on a 320 dp tall phone
  turned sideways, and on any phone turned sideways once a message shows.
- **Why a fixed floor isn't the fix.** D05-15 suggests a cap of at least
  `max(40% of the body, 92 dp + the bottom inset)`. But the bars' fixed
  part isn't one number. The drawing bars need 88 dp. "Place point" and
  "Use my location" are 80 dp high at 2.0x on a 320 or 360 dp wide
  phone, so those bars need 116 dp there. Spanish (NFR-13) would make
  more labels wrap. A constant would be wrong for one bar or the other
  today and for all of them later. The bar's buttons have to be measured
  by the layout itself (5.1).
- **Why it matters.**
  - S04-32 AC2 fails in its own named case (320 dp, 2.0x) with the app's
    longest message. Its tests pass only because they use the timeout
    message, which they call "S03-9 AC3's longest". It is the shortest of
    the three (`locationDeniedMessage`, `locationOffMessage` and
    `locationTimeoutMessage` in `map_screen.dart`: about 113, 87 and 74
    characters).
  - NFR-10 (layouts that hold at 200% text) and NFR-13 (Spanish) both
    lengthen labels.
  - A later tool bar (recording a spotlight route, an import's preview,
    MAP-7) would copy the bar's frame and its hole.
- **Cost.** Now: about 30 lines in three files (5.1). Later: the same,
  for each bar that exists by then.

### F3. The "More" chip is laid over a column of any size (observation 80's overflow; new: a cut touch target)

- **What.** `_StatusScrolling` (`map_overlays.dart`, search
  `map-status-more`) positions the chip at the bottom of the cards'
  column, whatever the column's width or height.
  - In a column narrower than the pill it overflows (F1's table; the pill
    is 111.5 dp wide at 2.0x).
  - In a column shorter than 48 dp the chip hangs out of the column's top
    and is clipped to it. With any tool's bar on a phone turned sideways
    the column is 27 dp high (640 x 360 dp) or 15 dp (568 x 320 dp), so
    the chip's touch target is that high. The sweep counts 101 states
    where the chip isn't whole, 95 of them on a phone turned sideways.
    S05-15's tests measure the chip's own box, which is 48 dp, not what
    is left of it.
- **Why it matters.** NFR-5's 48 dp, and S05-15 AC1's "a touch target at
  least 48 dp high and wide".
- **Cost.** Two conditions, now or later (5.3). They are in the same
  widget F1's fix makes room for, so they belong in the same story.

### F4. No test holds the body to one set of checks

- **What.** Each layout story measured its own cases by hand, and each
  QA round found the next size or message with a probe. The checks
  (nothing overflows, no button under 48 dp, nothing over the credit or
  the center square, the bar's buttons whole and above the message) are
  written out again in each matrix of `map_overlays_layout_test.dart`,
  for the sizes that story named. No landscape size ran before S05-26,
  and no test used the longest message.
- **Why it matters.** The owner's rule that refactoring later is
  expensive applies to tests too: five items reached the architect
  because nothing swept the grid.
- **Cost.** Now: one checker and one grid (section 6), which the
  throwaway sweep shows is about 100 lines. Later: another round of
  probes for each change to the Map tab.

### Observation 63: while "Add" steps aside, the map's buttons take its row

- **What.** `MapOverlays._layout` hides the action when the room is under
  64 dp (search `_actionHeight + _overlayMargin`). The column then has
  one child fewer, so the buttons and the bottom card end 8 dp above the
  message, 64 dp lower than with "Add".
- **It is not a defect, and the row can't be kept empty.** "Add" steps
  aside exactly when less than 64 dp is left above the message. Keeping
  its 64 dp row would leave the buttons less than nothing. The row "Add"
  leaves is all the room there is, and the buttons moving into it is what
  keeps them whole.
- **Decision: no change.** It is the rule of section 5 at work. QA's test
  for it ("QA S05-11 (round 14, observation 60): with room, …" in
  `map_overlays_test.dart`) isn't named "(as built)" and stays as it is.

### Observation 37: the "More" chip can lie over the middle of "Clear"

- **What.** Design 11 puts the chip over the cards. While more than 8 dp
  is cut, it covers the bottom 48 dp of the column's middle, whatever is
  there. A tap there scrolls the cards; "Clear" then sits near the top
  and the next tap works.
- **The choices, weighed:**

  | Choice | What it gives | What it costs |
  | --- | --- | --- |
  | As built | Design 11's sign, covering no more of the map | The first tap on a "Clear" or "Show today" under the chip scrolls instead. Two of QA's twelve measured cases; nothing is lost |
  | The chip in a strip of its own, under the cards' viewport | The chip never covers a control | 48 dp less of the cards whenever they are cut. At the map's least height beside a bar (240 dp) the cards' column is 80 dp high (measured, 320 x 568 dp, drawing, offline, at 1.0x too). A strip would leave 32 dp of cards there, against 80 dp today with the chip over the middle of the lower 48 dp. That is arithmetic from the measured column; the strip wasn't built |
  | The scroll view's end padded by 48 dp (QA's first) | Nothing at rest: the chip already goes at the end of the cards | — |
  | The touch target on the 32 dp pill only (QA's second) | A smaller overlap, still over the label | A target under 48 dp (NFR-5): the 8 dp below the pill is outside the column, where a tap doesn't reach it |

- **Decision: no change for v0.5.0.** The strip is the only choice that
  removes the overlap, and it costs most exactly where the cards have
  least room: a small phone, a tool running, offline, a past year shown,
  which is where v0.5.0's new work happens. The owner's phone check of
  the chip (S05-15 AC4) is the right place to judge it (section 10,
  question 2). If the owner wants the strip, it is a small later story in
  one widget.
- **T3.** When this is recorded, QA's test in `map_overlays_test.dart`
  loses "(as built, observation 37)" and stays: it pins what a tap on the
  chip does. Its dated note of 2026-12-07 (S05-11 moved it to today's
  filter bar at 2.0x) stays with it.

## 5. The rule

**Nothing on the map's body is squeezed. Each thing has a least size;
when there isn't room for it, it steps aside until there is. Only text
gives up height.** In order:

1. **A message** takes the height the Scaffold gives it.
2. **A tool bar's buttons** keep their full height, measured by the
   layout. A bar that lifts (the drawing and editing bars, S04-32) sits
   above the message while the body has room for its buttons above it;
   past that, the lift gives way and the message covers the bar until it
   goes.
3. **The bar's text** takes what the cap leaves, and scrolls.
4. **The map** takes the rest: 240 dp where the body allows, less where
   it doesn't, down to nothing.
5. **On the map,** the credit and (while a tool's bar shows, and on the
   overview) the 48 dp square at the center are never covered. What lies
   over the map is whole or absent:
   - "Add" needs 56 dp and its margin (as built);
   - the map's buttons show as many, in their listed order, as fit whole
     in columns that stay right of the center square, or that leave the
     cards 120 dp;
   - the "More" chip shows only in a column at least 48 dp high, and its
     label shrinks before it overflows.

The split of the body is `_MapBody`'s; what lies over the map is
`MapOverlays`'. A new bar, button, card or sign is added in one of those
two places with its least size.

### 5.1 A bar's cap is a cap on its text (D05-15, D05-16)

Three changes where the bar is placed (`_MapBody.build`, search
`tool-bar-lift`) and where each bar lays out its column:

- **The bar is bounded by the body, not by the cap.** Its column keeps
  `Flexible` text over a gap and the button row, as now, so Flutter's own
  layout gives the buttons their height first and the text what is left
  of the body.
- **The text's limit is lowered by "the body less the cap".** A small
  widget around each bar's scrolling part takes the height it is given
  and gives its child that much less, never under zero. `_MapBody` passes
  the amount down (an inherited widget in the throwaway build), with the
  cap worked out as today (`maxBarHeight`, on the body less the lift).
  The text then gets the cap less the bar's fixed part as it was laid
  out. No number for a bar's height is written anywhere, so a wrapped or
  translated label is counted.
- **The lift is flexible.** The spacer under a lifting bar asks for the
  message's height and takes what the body has left after the bar. So
  the buttons stay whole, and above the message whenever both fit.

What follows:

- Where the cap was already above the bar's fixed part, every box is
  where it is today (the existing matrices pass unchanged).
- 640 x 360 dp: the crosshair's bar is 92 dp and the map 132 dp. Nothing
  overflows.
- 320 x 568 dp, 2.0x, drawing, "Location is off for …": the bar is 88
  dp, "Cancel" and "Finish" are whole above the message, and the map is
  76 dp for the message's four seconds. S04-32 AC2 holds with the longest
  message.
- Where the body can't hold the message and the bar's buttons (568 x 320
  dp at 2.0x: 184 dp for a 148 dp message and an 88 dp bar), the map has
  no height, the bar keeps its buttons at full size and the message
  covers part of it until it goes. Nothing overflows or throws, and the
  map's camera is where it was afterward. No layout can show both; the
  message is the one that leaves by itself.
- `minMapHeight` becomes what the map keeps where the body allows, not a
  promise. Its comment and `maxBarHeight`'s say so.
- **The floor.** A body shorter than a bar's own buttons (about 92 to
  116 dp, a window under about 250 dp tall in split screen) still
  overflows. Nothing reaches it on a phone held either way; it is named
  in section 11.

### 5.2 The map's buttons: as many as fit, in order (observation 80)

- **`MapOverlays` limits the buttons' width** (`_laidOut`):
  - with the center kept clear: half the map's width, less half the
    square (24 dp) and two margins (16 dp), so no column reaches the
    square. That is two columns on a 320 or 360 dp wide phone and four
    at 568 dp;
  - otherwise: what leaves the cards' column 120 dp (the pill's 111.5 dp
    at 2.0x, rounded up). That is three columns at 320 dp and four at 360
    dp.
- **`MapButtons` shows the buttons that fit whole** in the box it is
  given. One pure function says how many, from the count, the width and
  the height: rows of 48 dp with 8 dp between, columns the same. The
  first that many of the list show, in today's `Wrap`, so where all fit
  nothing moves. The list's order is the order they are kept: "Zoom in",
  "Zoom out", then the map's own ("Go to my location"), then the rest
  ("Show property"; on the overview, "Map layers").
- **Under 48 dp of height, none shows.** Today they are squeezed.

What follows (throwaway build, four buttons):

| Where | As built | With the rule |
| --- | --- | --- |
| 320 x 568 dp, 2.0x, no tool, "Location is off for …" | Four in a row, the pill overflows by 31 dp | Three in a row ("Show property" aside), the cards 136 dp wide, nothing overflows |
| 320 x 568 dp, 1.3x, drawing, the same message | Two buttons over the crosshair, the pill overflows | "Zoom in" and "Zoom out" in a row, clear of the square; the cards 192 dp wide |
| 360 x 640 dp, 2.0x, drawing, the same message | Two buttons over the crosshair | "Zoom in" and "Zoom out", clear of the square |
| 320 x 568 dp, 2.0x, drawing, the same message | Buttons 12.4 dp high | None for the message's four seconds (the map is 76 dp) |
| Every state with no message, on all 8 sizes | Four buttons | Four buttons. They move only where 5.1 changes a bar's height (2.4 dp at 640 x 360 dp) |

- A button steps aside only while a message shows, in the sizes swept,
  and comes back when it goes.
- "Add" keeps its place before the buttons, as built: with room for
  "Add" and not for a button beside it, "Add" shows.
- The overview gets the same limit, since its center is always kept
  clear. Its tests pass unchanged.

### 5.3 The "More" chip: whole or absent

- **Shown only in a column at least 48 dp high** (its own target). In a
  shorter one the cards still scroll by dragging.
- **Its label shrinks to fit** a column narrower than the pill, inside a
  target that stays at least 48 dp each way. With 5.2 the column is at
  least 120 dp on any phone, so this is a guard for a narrower window,
  not something the grid meets.
- Its place, its colors, its texts and what a tap does don't change
  (design 11, S05-15 AC1 to AC3).

## 6. What the tests must pin

**One checker,** in `test/support/` (T2), given the tester and whether a
tool's bar shows. It is the sweep's `check` (in the scratchpad's
`arch/probes/arch_sweep_test.dart`), made to fail instead of list:

| # | Check |
| --- | --- |
| 1 | No exception, and no `RenderFlex` whose children are longer than it (`overflowingFlexes`, today in `map_overlays_layout_test.dart`) |
| 2 | Every map button that shows is at least 48 by 48 dp, whole on the map, and they are the first of the list, in order. One that doesn't show isn't in the tree |
| 3 | No shown button overlaps another, the status cards' visible box, "Add", the credit's text or the message; with a bar showing, none overlaps the 48 dp square at the map's center, and neither do the status cards |
| 4 | The "More" chip, when it shows, is at least 48 by 48 dp and wholly inside the cards' visible box |
| 5 | With a bar: it starts at the map's bottom edge; "Cancel" and its main button are at least 56 dp high and wholly inside it |
| 6 | With a lifting bar and a message: both buttons end above the message whenever the body, less the message, is at least as tall as the bar |
| 7 | "Add", when it shows, is whole above the message |

**One grid,** in `map_overlays_layout_test.dart` (T1: the layout's file),
calling the checker at three moments (before the message, while it shows,
after it goes; afterward the map's box is what it was):

- **Sizes:** 320 x 568 and 360 x 740 dp (today's two), 360 x 640 dp
  (S04-32's), and turned sideways 640 x 360 and 568 x 320 dp.
- **Text:** 1.0x, 1.3x and 2.0x.
- **Modes:** no tool, "Point at the center of the map", "Move", drawing
  an area, editing a shape; each on a property with a placed point, so
  "Show property" shows.
- **The message:** the longest of S03-9 AC3's three, chosen by the test
  from the three texts by length and not by name, so a reworded message
  can't leave the tests on a shorter one.
- **Offline,** so the banner is in the cards. One more row with a past
  year and a filter (the year's card with "Clear") at 320 x 568 dp.
- **Themes.** No size in the layout reads the theme: a search for a
  brightness read in `map_overlays.dart`, `map_buttons.dart`,
  `crosshair.dart`, `drawing/drawing_bar.dart`, `offline_banner.dart`
  and `map_screen.dart` finds none, and the theme gives them colors
  only. So the grid runs in the light theme, and in both at its two
  extremes (320 x 568 and 568 x 320 dp at 2.0x). The existing matrices
  keep both themes. S05-15's contrast test keeps both.

That is 225 states in 75 tests; the throwaway sweep's 120 tests ran in a
minute.

**Unit and widget tests beside it:**

- The pure function for the buttons: the count for heights of 47, 48,
  103, 104 and 160 dp and widths of 48, 103, 104, 120 and 216 dp; none
  for a height or width under 48 dp; all of them with no width limit.
- `MapOverlays` with stand-in cards (`map_overlays_test.dart`): the
  buttons' width limit with and without the center kept clear, at 320,
  360 and 568 dp; no chip in a column under 48 dp; the chip's label
  shrunk in a 60 dp column with no overflow and a 48 dp target.
- The bars alone, at 320 dp and 2.0x with bold text: in a box as tall as
  the body allows, each bar's buttons are whole, and "Place point" and
  "Use my location" are the 80 dp they wrap to. This pins that a bar's
  height is measured, not assumed.
- The landscape state the body can't hold (568 x 320 dp, 2.0x, drawing,
  the longest message): nothing throws, the bar's buttons keep 56 dp, and
  after the message goes the camera's center is what it was.

**What a phone must show** is in the stories' manual criteria (section
9): the layout tests can't see a real status bar, a display cutout or the
gesture bar's inset.

## 7. The three design questions

### Observation 52: "Fix position" is offered "Always"

**Corrected in `map-history.md`, in two places,** each with a note dated
2026-12-07:

- 6.3's table "What a change may do": "Always" now reads that the place
  shown has a shape this version can read, in any view; every place a
  view draws has one, and a "not there" row or a shape it can't read
  (D16) doesn't.
- 6.1, "On a past year's map": "is always offered" now reads "is offered
  for every place a view draws".

This is what `offerFix` does since S05-25 (`placement_changes.dart`) and
what 6.1's "Where it's been" table already said. No code or story
changes. The test name the triage mentions
(`placement_changes_test.dart`, "S05-13 AC1: "Fix position" is always
offered, with no date") gains "for a place with a shape" when a story
next touches that file, as the triage says.

### Observation 53: 6.11's "not offered" table

**Corrected in `map-history.md` 6.11,** with a note dated 2026-12-07:

- "Only" is gone from the first row. A place the year's map draws can
  stop short of the next year because the feature was removed in the
  year, was removed on Jan 1 after it (the removal's lines, as before),
  or moved on Jan 1 after it.
- A row for that third case, with S05-10 AC12's line ("Feeder 4 moved on
  Jan 1, 2024, so 2023 was its last year here.").
- A row the table also lacked: S05-5 AC10's line for "No longer there"
  on the day the place shown began.
- A sentence that a reason shared by several answers shows its line once
  (`whyNotOfferedLines`, `placement_texts.dart`).

The words are those of the sprint file's "Texts and labels", which stays
the list the developers build from. No code or story changes.

### Observation 54: should D44 hold outside the Map tab?

- **What.** Two screens pop after a wait with only a `mounted` check:
  - the entry's "Delete" (`features/log/entry_screen.dart`, `_delete`):
    it waits for `softDelete`, then `router.pop(deletion)`;
  - the plan wizard's close (`features/import/import_wizard_screen.dart`,
    `_closeEdit`): it waits for the draft's check and discard, then
    `leaveToPlanScreen` pops.

  If another route were put on top during the wait, the pop would close
  that route, not the screen. `mounted` doesn't see it: the screen is
  still mounted underneath.
- **D44 already says it.** Its rule is general: "An answer that arrives
  after a wait is used only while what it was asked for is still
  current. A screen that waits takes one token …". Only its last
  sentence, the scan, stops at the Map tab. So the question is where the
  rule is enforced, not whether it holds.
- **Why not now.**
  - Nobody can reach it. Both waits are local writes of a few
    milliseconds, and each confirmation is answered on top before the
    wait starts. The only thing that can change the routes meanwhile
    today is a reminder tapped inside those milliseconds. QA read the
    code and didn't run it, and neither did this review.
  - D44's scan can't simply be pointed at the rest of the app. It asks
    for `.still` after every wait. Run over the other screens it flags
    109 places, and in `core/widgets/` 55. Most are right as they are:
    they set their own state after a `mounted` check, which is the
    correct check for that. Asking a route check of them would be wrong
    (a "Deleting…" spinner would never clear on a screen that was
    covered for a moment). The rule outside the Map tab needs its own
    words and a narrower scan.
  - It would add two features' files and a QA round to a release that is
    otherwise done.
- **Why before sync.** Sync brings what today is missing: routes that
  change with no tap (a property removed by another phone and D43's
  fallback, a signed-out account, an invitation's link) and waits a
  person can see (sign-in, Drive). D45 already makes the same cut:
  existing writes "convert before sync".
- **Decision: D48, proposed (section 8), with one story for the sprint
  that starts sync** (9.3). The two pops are that story's first two rows.
  Nothing for v0.5.0.

## 8. Proposed decisions

**Proposed by the architect on 2026-12-07; accepted by the owner on
2026-12-07 (O60, Q217), and recorded in `decisions.md`.** For
`decisions.md` when the owner agrees (section 10, question 1). Neither
replaces a decision: D47 is new ground, and D48 adds to D44.

| # | Decision | Consequences |
| --- | --- | --- |
| D47 *(proposed)* | The Map tab's body is shared in a fixed order, and nothing on it is squeezed. A message takes its height; then a tool bar's buttons, measured by the layout and never by a number; then the bar's text, which scrolls; then the map, whose credit and (while a tool's bar shows, and on the overview) center square are never covered. What lies over the map has a least size: with no room for it, clear of those two and of what comes before it, it isn't shown until there is. The split of the body is `_MapBody`'s and what lies over the map is `MapOverlays`', for both maps; a new bar, button, card or sign is added there with its least size, and one test checker holds every size, text size and message to it. The "More" chip is the one sign that lies over others: the cards it scrolls. (F1 to F4; D05-15, D05-16, observations 63 and 80; NFR-5) | No overflow and no touch target under 48 dp at any size, text size or language (NFR-10, NFR-13). A later tool bar or map button costs a line and a row in the grid, not a round of measurements. A button can be absent for the seconds a long message shows. |
| D48 *(proposed)* | D44 holds for every screen and sheet. Outside the Map tab the token is the screen's route. After a wait, what only changes the screen's own state needs the screen mounted; what leaves, opens or announces (a pop, a `go`, a push, a dialog, a sheet, a message) needs its route to be the current one, checked in one spelling. A scan fails one of those that follows a wait in `lib/features/` or `core/widgets/` without the check or a stated reason. It is built before the first sync story. (Observation 54; D05-5; D43) | A late answer can't close or cover a screen the user has since been given, whoever gave it: a reminder today; a sync, a link or a sign-out later. The scan is narrower than the Map tab's, so a `mounted` check before `setState` stays right. |

## 9. Proposed stories

For the analyst. Two for v0.5.0, which one developer can build in order
in one batch (they share the checker, and S05-30's files are not
S05-31's except for the tests); one for the sprint that starts sync. The
numbers are the next free ones in `sprint-05.md`.

### 9.1 S05-30 A tool's bar keeps its buttons whole (v0.5.0)

Fixes D05-15 and D05-16. Traces: MAP-3, MAP-6, NFR-5, NFR-10; S03-9,
S03-10, S03-11, S03-32 AC6, S04-32 AC2; D03-140; D47 (proposed); this
design 5.1 and 6.

**Files:** `features/map/map_screen.dart` (`_MapBody`: `maxBarHeight`,
`minMapHeight`, `tool-bar-lift`), `features/map/crosshair.dart`
(`CrosshairBar`), `features/map/drawing/drawing_bar.dart` (`_Bar`),
`test/support/` (the checker), `test/features/map/map_overlays_layout_test.dart`,
`map_messages_test.dart`.

**Criteria must pin:**

1. On a 640 x 360 and a 568 x 320 dp phone, at 1.0x and 2.0x, with the
   crosshair's bar, "Move"'s bar, the drawing bar and the shape-editing
   bar: nothing overflows; "Cancel" and the bar's main button are whole,
   at least 56 dp high and inside the bar; the bar starts at the map's
   bottom edge and ends above the navigation bar. [widget]
2. S04-32 AC2 with the longest of S03-9 AC3's messages, chosen by length
   (today "Location is off for …"): at 360 x 640 dp and 1.0x and at 320
   x 568 dp and 2.0x, for each drawing mode and the shape edit, "Cancel"
   and "Finish" (or "Save") are whole, above the message and can be
   tapped; nothing overflows; everything is back when the message goes.
   [widget]
3. Where the body can't hold the message and the bar's buttons (568 x
   320 dp, 2.0x, drawing, the longest message): nothing overflows or
   throws; the bar's buttons keep their height; when the message goes,
   every box and the camera's center are what they were. [widget]
4. A bar's height comes from its layout: at 320 dp and 2.0x, "Place
   point" and "Use my location" are whole on their two lines, and no
   constant for a bar's height is added to `lib/`. [widget]
5. Where a bar had room before, nothing moves: S03-32 AC6's, D03-111's
   and D03-140's matrices and S04-32 AC2's other tests pass unchanged,
   except as named below. [widget]
6. The checker of section 6 exists in `test/support/`, and the grid's
   rows for the four bars with no message, and for the lifting bars with
   the message, pass. [widget]
7. On a phone turned sideways: "Point at the center of the map" and a
   drawing show their buttons whole. At the largest text on the smallest
   phone at hand, with location off, "Add my position" while drawing:
   "Cancel" and "Finish" stay above the message. [manual]

**Tests that change (T3):**

- Deleted: QA's three "QA S05-26 AC6 (round 16, as built, D05-15): …"
  in `map_overlays_layout_test.dart`. The grid's landscape rows replace
  them.
- Renamed and changed: the two crosshair halves of "S05-26 AC6: offline
  on a 640 x 360 dp phone at text scale 2.0 …" lose "(as built, D05-15:
  …)" and the one overflow they accept, and expect none. With a dated
  note.
- Changed, with a dated note: `map_messages_test.dart`'s "S04-32 AC2: …"
  matrix uses the longest message, and its map height expectation
  becomes the least of 240 dp, 60% of what the message leaves, and what
  the message and the bar's buttons leave. The "S03-9 AC3's longest
  message" comments in it, in `map_overlays_layout_test.dart` and in
  `map_messages_round5_qa_test.dart` are corrected.
- S04-32 AC2 in `sprint-04.md` gains a dated note that "any other"
  message includes the longest, and S05-26 AC6 a note that its crosshair
  half no longer accepts an overflow.

### 9.2 S05-31 The map's buttons and the "More" chip are whole or absent (v0.5.0)

Settles observation 80 and, with it, v0.4.0's observation 21. Traces:
MAP-1, MAP-14, NFR-5; S03-8 AC14, S05-11, S05-15, S05-26; D03-111,
D03-140; D47 (proposed); this design 5.2, 5.3 and 6.

**Files:** `features/map/map_buttons.dart` (`MapButtons` and the pure
function), `features/map/map_overlays.dart` (`_laidOut`,
`_StatusScrolling`, `_MoreChip`), their tests, and the grid.

**Criteria must pin:**

1. The pure function: how many of a count of 48 dp buttons, 8 dp apart,
   fit whole in a width and a height, in columns filled top to bottom;
   none under 48 dp either way. [unit]
2. `MapOverlays` gives the buttons at most the width that keeps them
   right of the center square with 8 dp to spare, while the center is
   kept clear, and otherwise the width that leaves the cards 120 dp.
   `MapButtons` shows the first buttons of its list that fit whole and
   builds no other. [widget]
3. On a 320 x 568 dp phone at 2.0x with no tool, offline, on a property
   with a placed point, while "Location is off for …" shows: "Zoom in",
   "Zoom out" and "Go to my location" show whole in a row, "Show
   property" doesn't, and nothing overflows. When the message goes, all
   four are where they were. [widget]
4. Drawing an area on the same phone at 1.3x and at 2.0x, and on a 360 x
   640 dp phone at 2.0x, while that message shows: no button and no
   status card overlaps the 48 dp square at the map's center; each
   button that shows is 48 dp; nothing overflows. [widget]
5. The "More" chip shows only in a column at least 48 dp high, and
   wholly inside it; in a column narrower than its pill the label
   shrinks, nothing overflows and the target is still 48 dp each way.
   On a 640 x 360 dp phone with a tool's bar, offline, no chip shows and
   the cards still scroll by dragging. [widget]
6. The whole grid of section 6 passes, in both themes at its two
   extremes. [widget]
7. The overview's tests (S04-46, S04-50, its buttons) and S05-15 AC1 to
   AC3's pass unchanged. [widget]
8. With no message, on every size of the grid, all four buttons show;
   on the sizes of today's matrices they are where they are today.
   [widget]
9. On the smallest phone at hand, at the largest text, with location
   off: tap "Go to my location", then draw an area and tap "Add my
   position". Nothing is cut or stacked while the message shows, the
   crosshair is clear, and the buttons are back when it goes. [manual]

**Tests that change (T3):**

- Deleted, each replaced by a test of the opposite with the same
  arrangement and the longest message: the developer's "S05-26 AC6 (as
  built, observation 80: S05-26's reading 2): …" and QA's "QA S05-26 AC6
  (round 16, as built, observation 80): …", both in
  `map_overlays_layout_test.dart`.
- Rewritten, with a dated note: "QA S04-32 AC2 (cramped case, today): at
  320 x 568 and 2.0x text, … "Zoom in" covers part of the crosshair …"
  in `map_messages_round5_qa_test.dart` now expects no button over the
  crosshair. The story rewrites its unit's test, so by T1 it moves to
  the layout's file.
- In `map_messages_test.dart`'s "S04-32 AC2: …" matrix, the check of the
  buttons against the crosshair loses its `if (mapRect.height >= 240)`.
- S05-15 AC1 and S05-26 AC6 in `sprint-05.md` each gain a dated note
  (the chip's two guards; a button may step aside under a message).

**For the triage, with no story:**

- Observation 63: no change (section 4).
- Observation 37: no change for v0.5.0; the test loses "(as built,
  observation 37)" (section 4), unless the owner chooses the strip.
- v0.4.0's observation 21 ("No change" then): settled by S05-31.
- Observations 52 and 53: corrected in `map-history.md` (section 7).

### 9.3 Later: navigation after a wait checks its route, app-wide (the sprint that starts sync)

Builds D48, if accepted. Traces: D44, D48 (proposed), D43, D31;
observation 54; D05-5.

**Criteria must pin:**

1. One helper, in `core/widgets/`, gives a screen or a sheet a token for
   its route, taken before the first wait, with D44's one spelling.
2. A scan, beside `late_answer_scan.dart`, fails a pop, a `go`, a push,
   a dialog, a sheet or a message that can follow a wait in
   `lib/features/` (outside `map/`, which keeps its own) or
   `core/widgets/` without the check or a `// No check:` reason; a
   `setState` after a `mounted` check passes. Mutation tests as S05-18
   AC3's.
3. The entry's "Delete" and the plan wizard's close: with another route
   put on top during the wait, that route stays and the screen under it
   isn't popped; the write still happens.
4. No behavior a person can reach changes.

The scan's first run sizes the story: QA's hand search found only these
two pops, but a throwaway run of today's stricter scan flags 109 places
in the other screens and 55 in `core/widgets/`, most of them state
changes that are right as they are.

## 10. For the owner

1. **Accept D47 and D48** (section 8)? D47 is the rule the two v0.5.0
   stories build; D48 widens D44 to the whole app before sync.
   **Recommended: yes to both.**
2. **When the map's messages are cut off, the "More" button can sit on
   top of "Clear" or "Show today", and the first tap then scrolls
   instead** (observation 37). Keep it, or give "More" a strip of its
   own, which hides 48 dp more of the messages whenever they are cut?
   **Recommended: keep it for v0.5.0, and look at it in the phone check
   of the chip** (largest text, offline, a past year shown). The strip is
   a small later story if it annoys.
3. **Turning the phone sideways.** After these fixes nothing is cut or
   overflows sideways, but the map is small there: the bottom navigation
   bar takes 80 dp of a 360 dp tall screen, so with a tool the map is
   about 130 dp high, and it is hidden while a long message shows. Is
   sideways use something you want made good (a later story: the
   navigation at the side, the messages beside the crosshair), or is
   upright enough? **Recommended: leave it as it is after the fixes, and
   plan a sideways layout only if you use the map that way** (a truck
   mount, a tablet).

## 11. Left for later, and not recommended

| Item | Why not now |
| --- | --- |
| The crosshair's and "Move"'s bars lift over a message too, so no tool's buttons are ever under one | One line (`liftToolBar` in `map_screen.dart`), and D47's order would then have no exception. But S03-32 AC6 and S04-32 AC2 pin today's behavior, no QA item reports it, and those bars are covered only for a location message's four seconds. A small story for the next release, with those two tests changed |
| A layout for a phone turned sideways (the navigation at the side, the cards beside the center square) | Question 3. A larger story across the app's shell, not the Map tab alone |
| The "More" chip in a strip of its own | Question 2; section 4 has the cost |
| A body shorter than a bar's buttons (a split-screen window under about 250 dp tall) | The rule's floor (5.1). Nothing reaches it on a phone; if split screen matters, the bar as a whole can scroll, anchored at its buttons |
| The credit over the crosshair when the map is under about 180 dp at large text (the credit is 66 dp there) | Only while a long message shows over a lifted bar, and the message leaves in four seconds. The credit must stay (S03-8 AC2) |
| Moving the layout tests' helpers (`pumpMap`, `useLargeText`, the modes) into `test/support/` | T2's allow-list would shrink by the eight files that import them, but the helpers import three more test files in turn. The new checker goes in `test/support/` and needs none of them; the rest is merge on touch |
| One shared frame for the two bars' columns | They differ by a 12 or 8 dp gap, and 5.1's small widget already holds the rule once. Merge on touch |
| **Not recommended:** a fixed floor for the bar's cap (D05-15's suggestion) | The bars' fixed parts differ and grow with wrapped labels (F2) |
| **Not recommended:** "Show property" hidden while a bar is lifted (observation 80's first suggestion) | It misses the case with no tool, and leaves two buttons over the crosshair with three (F1) |
| **Not recommended:** locking the app upright to avoid the sideways cases | It hides F2 rather than fixing it (the same cap fails upright under a long message), and a later tablet layout would have to undo it |
