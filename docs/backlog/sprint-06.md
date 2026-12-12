# Sprint 06 backlog

Written by the analyst on 2026-12-08, at `sprint-06` commit `f599e47`
(v0.5.0 is released). Sprint 6 builds on Sprint 5 (`sprint-05.md`) and
ends with v0.6.0.

Sources:

- the architect's reports design, `docs/design/reports.md`, as revised on
  2026-12-08 for O62 to O64 (quoted as "design 6.7" and so on). Its
  section 9 proposes S06-1 to S06-17 and what each one's criteria must
  pin; section 6 is the design, section 7 the form field by field,
  section 10 the owner's answers and section 11 the requirements
  re-export;
- the decisions in `docs/design/decisions.md`: D49 to D55 (accepted on
  2026-12-08, O65), the owner's answers O62 to O68, and the earlier
  decisions they build on: D1 to D3, D5 to D14, D16, D17, D25, D27, D28,
  D31, D37, D39, D41 to D45, D48, O15, O18, O34;
- `docs/requirements.md` for requirement IDs and releases: "Reports and
  export" (RPT-1 to RPT-11), the NFRs and SYN-8;
- `docs/backlog/sprint-05.md` for the format, the two optional stories
  moved to this release (S05-17, S05-29), its out of scope rows and its
  phone checks;
- `docs/qa/sprint-05-report.md` rounds 17 and 18 for observations 82 to
  89, which no triage had taken;
- (Added on 2026-12-08.) the architect's design pass of 2026-12-08 for
  Sprint 6's build: `reports.md` section 9, "Changes proposed on
  2026-12-08", and every passage marked "(Updated on 2026-12-08: …)";
  and `docs/qa/sprint-06-report.md`, round 1's observations 1 to 8.
- (Added on 2026-12-10.) the architect's round 3 of 2026-12-08
  (`reports.md`, every passage marked "(Updated on 2026-12-08 (round
  3): …)", in 6.6, 6.7, 6.8, 8, 9, 10 and 12; section 9's "Changes
  proposed on 2026-12-08 (round 3)"); the owner's answers O69 to O71 in
  `decisions.md`; and Developer 1's readings in S06-6's and S06-7's
  handoffs.
- (Added on 2026-12-11.) the architect's round 4 of 2026-12-11
  (`reports.md`, the "Design pass of 2026-12-11, round 4" paragraph,
  the passages of 6.8 marked "(Updated on 2026-12-11 (round 4): …)" and
  section 9's "Changes proposed on 2026-12-11 (round 4)"); and
  `docs/qa/sprint-06-report.md`, rounds 7 and 8 (observations 21 to 25
  and round 7's review of the code).
- (Added on 2026-12-11, the last backlog pass.)
  `docs/qa/sprint-06-report.md`, rounds 9 to 11 (observations 26 to 36
  and QA's view of the readings), and the handoffs of S06-21, S06-24
  and S06-25.

**What this plan rests on.** D49 to D55 are accepted (O65), with five
bundled font files and the form's measuring scripts in Python, run by
hand and never in CI. The owner answered every question of the design:
the form's pages match TPWD's page for page and grow when an answer is
longer than its blank (O62); the wording and TPWD's logo ship with TPWD's
credit and terms (O63); the report is signed once, on the form; Part II's
box is ticked for work logged under the year's plan, Met or In progress;
Liberation fonts are bundled; attached PDFs go in with `pdfrx` as the
sprint's last story (O64). The owner will send a PDF of the blank form
saved from Word itself (O66, Q226); the build doesn't wait for it, and
S06-17 AC8 stays open until it arrives.

(Updated on 2026-12-08 for O68.) The owner then answered Q227 and Q229:
the texts are used as written and reviewed on the phone before v0.6.0
ships (O67); and "Leave the form pages out" is dropped: every report
prints the app's copy of the form. If a district rejected the copy, the
owner would use the app's form to fill in TPWD's own Word file by hand
(O68). D49's "a build can leave the form out" no longer holds, and S06-14
keeps only "Mark as filed", optional.

(Updated on 2026-12-08 for the architect's design pass for Sprint 6's
build, at `sprint-06` head `76e82ff`.) The architect answered Q228: a
`choice` stores the key of one of its options, or empty for neither
box; and a practice that could go in several items has one answer for
each candidate item, `pwd888.item_for.<catalogKey>.<itemKey>`, `yes` or
`no`. The pass also says how much a row grows (each blank's `room`),
keeps the form's borders joined when a row grows (`stretch`), confirms
S06-17's additions to the page rules (rule 7: no page is opened for
blocks that draw nothing) and takes up QA's round 1 observations 1 to 8
("QA round 1's observations 1 to 8", below). It proposes D56 (a restore
asks "newer version?" first) and amends D49, D50 and D54; the owner
accepts them or not (Q232). S06-4, S06-6 to S06-10, S06-12's notes,
S06-13's notes and S06-17 AC8 change; S06-19 and S06-20 are new. Q230 to
Q232 are new questions for the owner.

(Updated on 2026-12-10 for the architect's round 3 and O69 to O71.) The
owner approved the four packages `pdf` brings and Pillow for the
hand-run overlay script (O69), accepted the amendments to D52 and D53
(O70, which answers Q236), and answered Q235 differently from the
architect's recommendation: the PDF's title and subject leave out emoji,
and their spaces are tidied (O71). The architect closed Q233 ("No
change") and Q234 ("Yes; `layoutForm` already does it"). S06-11 AC1,
AC2, AC3, AC6 and AC7 and its notes change, and Developer 2 reworks
S06-11 from them; S06-12 AC2 and its notes, S06-6 AC6, S06-10 AC7 and
S06-17 AC7 gain a sentence each; S06-4's QA test loses "(as built)" in
QA's next round. Developer 1's readings from S06-6 and S06-7 are decided
("Developer 1's readings from S06-6 and S06-7", below), and "Texts and
labels" gains the texts they built. Q237 to Q239 are new questions for
the owner, from O71's rule.

(Updated on 2026-12-10 for QA's round 4 and the handoffs of S06-8,
S06-9, S06-11, S06-12 and S06-20.) The developers' readings are decided
("Developers' readings from S06-8, S06-9, S06-11, S06-12 and S06-20",
below), and "Texts and labels" gains the texts they built. Observation
15 is decided: "Start from 2025's answers" names the latest earlier year
with an answer it copies (S06-4 AC5 and S06-9 AC4 change; built with
S06-9's next fix). Observation 17's fix is cheap and goes with S06-15
AC4. Changes: S06-11 AC6 (a U+FE0E no longer keeps an emoji, reading 1
corrected), S06-8 AC2 (no "Edit in Property details" on the year's
line), S06-9 AC1 (the counter reads "12/2,000"), S06-12 AC5 and AC6 (a
picture without a copy, a document not on the phone, both copies at
quality 75), S06-20 AC2 (`tooLarge` for a size, as built). S06-21 is new
and optional: "Characters that won't print" covers the evidence sections
too (S06-12's reading 7). No new question for the owner; nothing stored
changes.

(Updated on 2026-12-11 for QA's rounds 5 and 6 and the handoffs of
S06-13 to S06-16.) Observation 18 is closed "No change"; observations 19
and 20 and S06-13's reading 2 ("Open"'s messages) become two small
optional stories, S06-22 ("Built reports": "Open"'s three messages, the
list while it loads, a failed read) and S06-23 ("Stop" between photo
copies). The readings are decided ("Developers' readings from S06-13 to
S06-16", below), and "Texts and labels" gains the texts they built.
Changes: S06-14 AC1 (the picker's first day, as built), S06-16 AC2
(reworded: the references pass the catalog's checks and every address
answers; nothing points into `references.json`), S06-15 AC8 (new: once
PDFium reads the PDFs, the review's advice counts only Word, ODT, RTF
and text files as "can't be put into the PDF"). "Gaps and readings of
the design" gains item 22 (design 7 and the two new catalog practices),
for the architect's next pass. No new question for the owner; nothing
stored changes.

(Updated on 2026-12-11 for the architect's round 4 and QA's rounds 7
and 8.) Observation 22 is closed "No change" (design 6.8, round 4): a
build with attached PDFs' pages says "PDFium" as its producer, and the
title, creator, subject and creation date are the rendered file's.
"Texts and labels" splits the creator's and the producer's row, S06-11
AC6 says so (S06-11 stays `Done`), and S06-15 gains AC9, a test's new
name and expectations (S06-15 is `Done` except AC9). Observation 23 is
closed "No change". Observations 24 and 25 become two small optional
stories that don't hold v0.6.0: S06-24 (an insert of attached PDFs'
pages that is told to stop leaves no file: a stop flag in the PDFium
adapter, round 4's outline) and S06-25 (the size before a build counts
the attached PDFs that go in, and the image documents). Observation 21
(several builds of a year marked filed) goes to the sync sprint's story
that names the Drive file. Round 7's two notes on the code are decided
("QA round 7's observation 21"). "Gaps and readings of the design"
gains items 23 and 24. No new question for the owner; nothing stored
changes.

(Updated on 2026-12-11 for QA's rounds 9 to 11 and the last backlog
pass, at `sprint-06` commit `09989c9`.) Every story is `Done`. S06-17 is
`Done` except AC8, which waits for O66. Observations 26 to 36 are
settled in the tables of QA's rounds 9 to 11, and none needs a fix
before the release, so there is no new story:

- **"No change":** 26, 30 (S06-21 AC2 gains a sentence on the cover's
  repeats of Part I, as built and tested), 31, and 34 (the per-stage
  time limits stand; no build-wide deadline).
- **No code change:** 27, a test rule for later sprints.
- **Tidied in this pass:** 28.
- **Later stories, in "Out of scope for v0.6.0":** 29, 35 (tolerant
  reads of `documents.size_bytes`, with the sync design pass), 36 (a
  missing photo adds nothing to the estimate), and 33 (pdfrx's save
  token, only if the owner's phone step finds "Stop" slow).
- **With observation 16's phone run:** 32.

The readings of S06-21, S06-24 and S06-25 are decided ("Developers'
readings from S06-21, S06-24 and S06-25"). S06-24's readings 1 and 2
are corrected, there and in its handoff. "Texts and labels" now states
v0.6.0 as built in every row. "Gaps and readings of the design", 10,
says the 3 minutes limits each stage. "Release conditions" is rewritten
to the current state, and the new "For the release notes" lists every
sentence the notes need. No new question for the owner; nothing stored
changes.

**Story numbers.** S06-1 to S06-17 keep the design's numbers, so its
cross-references hold. S06-18 is S05-29, moved from v0.5.0. S05-17 is
not carried as a story ("Carried from Sprint 5", below, says why).
S06-19 and S06-20 are the design pass's (2026-12-08), with its numbers.

**Where this plan departs from the design's section 9** (each is in
"Gaps and readings of the design", at the end):

- Developer 2 starts S06-17 on day one, as the main session asked: its
  reader of TPWD's Word file comes first, since S06-2 AC4 numbers the
  form's fields from it.
- S06-7 (Export CSV, step 3) builds the report screen's route and shell,
  so the CSV has somewhere to live before the review screen (S06-8, step
  5). The design's S06-8 criterion 1 is S06-7 AC1 here.
- S06-8 AC8 (pages and the page to sign) waits for S06-10's layout.
- Two stored values the design didn't name (a `choice` field's value;
  the item chosen for a practice with several candidates) were Q228.
  The architect answered it on 2026-12-08 (Open questions).

File references name a file and a search term (a function, field or
text), never a line number. Names of new files are proposals; the
developer may choose others and says so in the handoff.

## Goal

The owner can build the year's annual report on the phone, offline: TPWD's
form PWD-888 filled in from the plan, the year's logged work and the
year's answers, page for page as TPWD's form looks, reviewed on a screen
first, signed once on its last page, followed by a cover, a summary, the
year's work, photos and supporting documents, in one PDF that is kept,
opened and shared. This year's answers can start from last year's. The
year's entries can be exported as a CSV file for a spreadsheet. One
schema change (v6); two approved packages (`pdf`, then `pdfrx` with
`pdfrx_engine` named directly); five font files and TPWD's logo as
assets.

## What this plan covers

| Requirement or decision | Where |
| --- | --- |
| RPT-1: the annual report PDF for a chosen year, on the phone, offline | S06-5 (model), S06-10 and S06-11 (the form's pages), S06-12 (the evidence), S06-13 (the build) |
| RPT-2: one package, form first (as O64 changes it: signed on the form, no closing signature page; every report prints the form, O68) | S06-5 AC8, S06-12 AC1 to AC3 |
| RPT-3: the share sheet (e-mail, print) | S06-7 (CSV), S06-13 AC5 (PDF). Saving to Drive's Reports folder is the sync sprint's ("Out of scope") |
| RPT-4: entries as CSV | S06-3, S06-7. Census counts and harvest records wait for census ("Out of scope") |
| RPT-5: date, plan version and app version of each build | S06-1 (the `reports` table), S06-13 AC1 and AC4 |
| RPT-9: the form filled in and reviewed before the build | S06-2, S06-6, S06-8, S06-9, S06-10, S06-17 |
| RPT-10: start from last year's answers | S06-4 AC5, S06-9 AC4 |
| RPT-11: every report and About say the app isn't TPWD's | S06-12 AC3 (the cover, every report); About already has it (S03-20) |
| PHO-4, PHO-10: photos marked for the report, "Taken in the app" | S06-5 AC6, S06-12 AC5 |
| PHO-5: documents in the package | S06-5 AC7, S06-12 AC6, S06-15 |
| LOG-8, LOG-14: "Entered late", "Logged on site" | S06-3 AC2, S06-5 AC5 |
| PLN-11: unplanned work flagged | S06-6 AC4 (Part II's hint), S06-3 ("Plan status") |
| NFR-2: offline | Every story: nothing here needs the network |
| NFR-5, NFR-10: 48 dp targets, 200% text | S06-8 AC9, S06-9 AC8 |
| NFR-14: fields validate as typed | S06-9 AC1 |
| NFR-15: rules advise, validations block | S06-4 AC2 (blocks), S06-6 AC8 and S06-8 AC1 (advice) |
| SYN-8 (Next): the Activity Log Sheet | Not built; S06-3's column list is what it will write (D54) |
| D49 (the form drawn by the app, to TPWD's measurements; its "a build can leave the form out" no longer holds, O68) | S06-2, S06-17, S06-10, S06-11 |
| D50 (a year's answers are rows) | S06-1, S06-4 |
| D51 (worked out, never stored; each build kept) | S06-1, S06-5, S06-6, S06-13 |
| D52 (one model, two pure layout steps, `pdf` behind an interface) | S06-5, S06-10, S06-11, S06-12 |
| D53 (long text always crosses a page; bundled fonts; isolate and stop) | S06-10 AC8, S06-11 AC4 and AC5, S06-12 AC1 |
| D54 (one list of columns) | S06-3 |
| D55 (what blocks, what advises; the cover's statement; signed once) | S06-4 AC2, S06-6 AC8, S06-12 AC3 |
| O62 (pages match TPWD's; a long answer pushes the rest down) | S06-17, S06-10 AC2 to AC7, S06-11 AC7 and AC8 |
| O63 (wording and logo with TPWD's credit and terms) | S06-2 AC1, AC5, AC6, AC8, S06-12 AC3 |
| O64 (signed once; Part II's rule; Liberation; `pdfrx` last) | S06-12 AC2, S06-6 AC4, S06-10, S06-15 |
| O65 (five fonts; Python scripts by hand) | S06-10 AC1, S06-17 AC1 |
| O66 (Word's own PDF of the form) | S06-17 AC8, open until it arrives |
| O67 (Sprint 6's texts as written; the owner reviews them on the phone before v0.6.0 ships) | "Texts and labels" |
| O68 (every report prints the app's copy of the form; "Leave the form pages out" dropped) | S06-5 AC8, S06-12 AC3, S06-14 (only "Mark as filed", optional); "Out of scope for v0.6.0" |
| Design 6.12's later features (map page, expenses, plan summary, census, Drive, the Sheet) | "Out of scope for v0.6.0" |
| S05-29 (optional, moved from v0.5.0) | S06-18 (optional) |
| S05-17 (optional, moved from v0.5.0) | Not carried: with D46 and review L3 it is a refactor of the map seam, which waits for the report's map page ("Carried from Sprint 5") |
| v0.5.0 QA observations 82 to 89 | "Observations 82 to 89", below |
| SYN-10: a full backup restores on another phone (from v0.6.0, a newer version's backup is called newer, not damaged) | S06-20 (added on 2026-12-08) |
| D49 as amended (a row grows by what its cell lacks; no form page for blocks that draw nothing; a face the app doesn't bundle prints in its family's regular file; proposed, Q232) | S06-19, S06-10 AC1, AC2, AC5, AC7 and AC12 (added on 2026-12-08) |
| D50 as amended (a `choice` holds an option's key or empty; one `item_for` answer per candidate item; proposed, Q232) | S06-4 AC2, AC5 and AC7, S06-6 AC3 and AC6, S06-9 AC1 and AC7 (added on 2026-12-08) |
| D54 as amended (a fixed list's values are a wire format too; proposed, Q232) | S06-7 AC8 (added on 2026-12-08) |
| D56 (a restore asks "newer version?" first; proposed, Q232) | S06-20 (added on 2026-12-08) |
| v0.6.0 QA round 1, observations 1 to 8 | "QA round 1's observations 1 to 8", below (added on 2026-12-08) |
| O69 (`pdf`'s four packages, barcode, qr, bidi and image; Pillow for `tool/forms/overlay.py`) | S06-11 (added on 2026-12-10) |
| D52 as amended (O70: what the app uses from inside `pdf` sits in one file, held by tests that read the built file; `pdf` changes version only in a commit of its own) | S06-11 AC1 and AC3, its notes (added on 2026-12-10) |
| D53 as amended (O70: exact widths, one tagged subset per face, the properties as UTF-16 text) | S06-11 AC2, AC3, AC6 and AC7, S06-12 AC2 (added on 2026-12-10) |
| O71 (the PDF's title and subject leave out emoji; their spaces are tidied) | S06-11 AC6 (added on 2026-12-10) |
| Q233 and Q234, closed by the architect's round 3 | S06-4 (QA's test renamed), S06-6 AC6, S06-10 AC7, S06-17 AC7 (added on 2026-12-10) |
| v0.6.0 QA round 4, observations 15 to 17; the readings of S06-8, S06-9, S06-11, S06-12 and S06-20 | "QA round 4's defect and observations 15 to 17" and "Developers' readings from S06-8, S06-9, S06-11, S06-12 and S06-20", below; S06-21 (optional) (added on 2026-12-10) |
| v0.6.0 QA rounds 5 and 6, observations 18 to 20; the readings of S06-13, S06-14, S06-15 and S06-16 | "QA round 5's observation 18", "QA round 6's observations 19 and 20" and "Developers' readings from S06-13 to S06-16", below; S06-22 and S06-23 (optional), S06-15 AC8 (added on 2026-12-11) |
| v0.6.0 QA rounds 7 and 8, observations 21 to 25 and round 7's review of the code; the architect's round 4 (observation 22 closed "No change"; a stop flag for observation 25) | "QA round 7's observation 21" and "QA round 8's observations 22 to 25", below; "Texts and labels" ("The PDF"), S06-11 AC6, S06-15 AC9; S06-24 and S06-25 (optional); "Out of scope for v0.6.0" (added on 2026-12-11) |
| v0.6.0 QA rounds 9 to 11, observations 26 to 36; the readings of S06-21, S06-24 and S06-25 | "QA round 9's observations 26 to 28", "QA round 10's observations 29 to 32", "QA round 11's observations 33 to 36" and "Developers' readings from S06-21, S06-24 and S06-25", below; S06-21 AC2's sentence; "Texts and labels"; "Out of scope for v0.6.0"; "Release conditions" and "For the release notes" (added on 2026-12-11, the last backlog pass) |

## Build order

At most two developers, as design 9 proposes: Developer 1 has the data,
the rules and the screens; Developer 2 has the form's page and the PDF.
Each column is built top to bottom.

| Step | Developer 1: data, rules, screens | Developer 2: the form's page, the PDF | Why the pair can run side by side |
| --- | --- | --- | --- |
| 1 | S06-1 Schema v6; then S06-3 Columns and CSV text | **Day one:** S06-17 starts with its scripts: fetching TPWD's files, the hash check, and the reader of the Word file's structure, fields and logo (S06-17 AC1 and AC4). Then S06-2 The form's fields, wording and logo, written from the reader's list of the 476 fields | S06-1 is alone in `database.dart`, the tables, the registry and the repositories. S06-3 is pure Dart in `core/domain/report/`. S06-17's scripts are in `tool/forms/` and touch no app code; S06-2 is the form's file, its parser and About |
| 2 | S06-4 Answers: writes and "Start from last year" | S06-17 goes on: the measured file, the `computed` rows and the generator (AC2, AC3, AC5 to AC7) | S06-4 needs S06-1 and S06-2. If S06-2 isn't merged when S06-3 ends, Developer 1 starts S06-5's parts that don't read the form (AC2 to AC5) and comes back to S06-4. S06-17 writes the form file's `layout` only; S06-4 reads `parts` |
| 3 | S06-5 The year's report (model); then S06-7 Export CSV, with the report screen's route and shell | S06-19 The layout's `room` and `stretch` (data); then S06-10 The form's pages: layout, growth, fonts and characters (S06-10's AC1 to AC4 may come first; its AC5 and AC12 wait for S06-19) | S06-5 needs S06-2 and S06-3; S06-7 needs S06-5 and is the first thing a user sees. S06-19 changes S06-17's scripts, measured file and generator. S06-10 needs S06-17, and S06-19 for its growth; it is pure and tested with values given by key, so it doesn't wait for S06-6. (Updated on 2026-12-08: S06-19.) |
| 4 | S06-6 Working out the form | S06-11 The PDF: the form's pages | S06-6 needs S06-5. S06-11 adds `pdf` and needs S06-10 |
| 5 | S06-8 The report screen: review | S06-12 The PDF: the evidence sections | S06-8 needs S06-6 and S06-7, and S06-10 for AC8. S06-12 needs S06-5 and S06-11's renderer |
| 6 | S06-9 Editing answers; then S06-13 Build, keep, open, share and delete | S06-12 goes on; then S06-16 The catalog's two missing practices (optional) | S06-9 needs S06-4 and S06-8. S06-13 needs S06-1, S06-8 and S06-11; it can start on a renderer that prints the form only and gains the evidence when S06-12 merges. S06-16 needs S06-17 `Done` (both change `pwd_888.json`) |
| 7 | S06-14 Mark as filed (optional); then S06-18 `MapFilter.showing` goes (optional) | S06-15 Attached PDFs as pages (last; may slip) | S06-14 needs S06-13. S06-15 needs S06-12 and S06-13. They share no file: S06-14 is the list of built reports and the `filed_on` write, S06-15 `report_layout.dart` (the documents section and the index's count) and the PDF. (Updated on 2026-12-08 for O68: S06-14 no longer changes the cover.) S06-18 shares no file with any Sprint 6 story |

**S06-20** (a restore asks "newer version?" first) is either
developer's, whoever is free. It needs nothing and shares no file with
another Sprint 6 story, except that S06-13 AC8's test may sit in the
same test file (Files, below). (Added on 2026-12-08.)

**S06-21** ("Characters that won't print" covers the evidence sections;
optional) is either developer's, after S06-12 and S06-13 are `Done`: it
changes `report_layout.dart` (S06-12's, S06-15's) and the report
screen's advice (S06-13's `report_screen.dart`). If S06-15 is in
progress, it waits for it or rebases on it. (Added on 2026-12-10:
S06-12's reading 7.)

**S06-22** ("Built reports": "Open"'s messages and the list while it
loads; optional) is Developer 1's, after S06-14 (it changes
`built_reports.dart` and `report_screen.dart`, which S06-14 has just
changed; if S06-14 fails QA, its fix goes first). If S06-21 is in
progress, whoever lands second rebases (`report_screen.dart`,
`report_providers.dart`). (Added on 2026-12-11: S06-13's reading 2,
observation 20.)

**S06-23** ("Stop" between photo copies; optional) is either
developer's, after S06-15 is merged or dropped (both change
`report_build_service.dart`). (Added on 2026-12-11: observation 19.)

**S06-24** (an insert told to stop leaves no file; optional) is either
developer's, after S06-23 is merged or dropped: both change
`report_build_service.dart`, and S06-24 passes "Stop" as S06-23's
`stopped` does. **S06-25** (the size before a build; optional) is
either developer's, after S06-21 and S06-22 are merged or dropped (all
three change `report_screen.dart`). The two share no file. (Added on
2026-12-11: observations 25 and 24.)

**S06-15 AC9** (the test change; added on 2026-12-11) is Developer 2's,
or whoever is free: one test file, shared with no other story.

**What depends on what** (complete):

- S06-2 needs S06-17's reader (AC4's list of the Word file's fields, AC5's
  logo). The rest of S06-17 needs S06-2's keys.
- S06-3 needs nothing.
- S06-4 needs S06-1 and S06-2.
- S06-5 needs S06-2 (the form's types) and S06-3 (the entry value).
- S06-6 needs S06-5.
- S06-7 needs S06-3 and S06-5.
- S06-8 needs S06-6 and S06-7; its AC8 needs S06-10.
- S06-9 needs S06-4 and S06-8.
- S06-10 needs S06-17 (AC2, AC6, AC7 at least: the layout and the
  reference table). Its AC5 and AC12 need S06-19 (each blank's `room`,
  the upright rules' `stretch`). (Updated on 2026-12-08.)
- S06-11 needs S06-10.
- S06-12 needs S06-5 and S06-11.
- S06-13 needs S06-1, S06-8 and S06-11 (and S06-12 for the cover, which
  RPT-11 needs in every report: S06-13 isn't `Done` until S06-12 is).
- S06-14 needs S06-13 (its list of built reports and the repository).
  (Updated on 2026-12-08 for O68: it no longer needs S06-12, since it no
  longer changes the cover.)
- S06-15 needs S06-12 and S06-13.
- S06-16 needs S06-2, and S06-17 and S06-19 `Done` (all three change
  `pwd_888.json`).
- S06-18 needs nothing.
- S06-19 needs S06-17 (its scripts, measured file and generator). If
  QA of S06-17 returns defects, their fixes go first. (Added on
  2026-12-08.)
- S06-20 needs nothing. S06-13 AC8's restore runs through S06-20's
  order once both are in; neither waits for the other. (Added on
  2026-12-08.)
- S06-21 needs S06-12 and S06-13 `Done` (and S06-15, if it is in
  progress, for `report_layout.dart`). (Added on 2026-12-10.)
- S06-22 needs S06-13 `Done` and S06-14 through QA (the list's row and
  the screen's actions). (Added on 2026-12-11.)
- S06-23 needs S06-12 and S06-13 `Done`, and S06-15 merged or dropped
  (`report_build_service.dart`). (Added on 2026-12-11.)
- S06-24 needs S06-15 `Done` and S06-23 merged or dropped
  (`report_build_service.dart`). (Added on 2026-12-11.)
- S06-25 needs S06-15 `Done` (`pdfsGoInProvider`, AC8), and S06-21 and
  S06-22 merged or dropped (`report_screen.dart`). (Added on
  2026-12-11.)

**Files each story touches** (paths under `app/` unless they start with
`tool/` or `docs/`). Stories in different columns share no file but those
named in the last column.

| Story | Files | Shared with |
| --- | --- | --- |
| S06-1 | `lib/core/data/tables/report_answers.dart` and `reports.dart` (new), `tables/file_states.dart`, `database.dart` and its generated files, `drift_schemas/app_database/drift_schema_v6.json`, `write/table_registry.dart`, `repositories/report_answer_repository.dart` and `report_repository.dart` (new), `core/domain/ids.dart`, `core/domain/stored_files.dart`, `core/data/file_sweep.dart`; `test/drift/app_database/migration_v5_to_v6_test.dart` (new), `test/core/data/write/wire_names_test.dart`, the registry's test | S06-4, S06-13 and S06-14 later add writes to the repositories (Developer 1) |
| S06-2 | `assets/forms/pwd_888.json` (`parts`, source, logo entry), `assets/forms/pwd_888_logo.png`, `pubspec.yaml` (assets), `lib/core/domain/report/form_definition.dart` (new: the form's types), `lib/core/catalog/form_file.dart` (new: the parser) and a provider, `lib/core/domain/about_texts.dart`, `lib/features/settings/about_screen.dart` | `pwd_888.json` with S06-17 (`layout`) and S06-16 (`catalogKeys`), in order |
| S06-3 | `lib/core/domain/report/entry_columns.dart`, `csv_text.dart` (new) | — |
| S06-4 | `lib/core/domain/report/answer_rules.dart` (new: validations, the package keys and the `item_for` keys), `repositories/report_answer_repository.dart`, `lib/core/data/report_service.dart` (new), `lib/core/catalog/form_file.dart` (the reserved `item_for` keys and a repeated part key), a test of the bundled catalog (no practice key has a dot) (updated on 2026-12-08) | `report_service.dart` with S06-5 (same column); `form_file.dart` with S06-10 (Developer 2): the two developers agree the order |
| S06-5 | `lib/core/domain/report/report_inputs.dart`, `year_report.dart` (new), `lib/core/data/report_service.dart` (`readInputs`), `lib/core/app/report_providers.dart` (new) | — |
| S06-6 | `lib/core/domain/report/form_values.dart`, `fill_rules.dart`, `report_advice.dart` (new) | — |
| S06-7 | `lib/core/app/app_routes.dart`, `lib/app.dart`, `lib/features/reports/report_screen.dart` and `csv_export.dart` (new), `lib/features/home/plan_dashboard.dart` (or wherever Home's year actions sit), `lib/features/properties/property_details_screen.dart` (its Annual report section), `lib/core/domain/report/export_names.dart` (new), `lib/core/domain/report/entry_columns.dart` (the Activity column's own values), `test/core/domain/report/csv_text_test.dart` (QA's pin renamed, T3), `test/support/surface_scan.dart` (updated on 2026-12-08) | `report_screen.dart` with S06-8, S06-9, S06-13, S06-14 (same column) |
| S06-8 | `lib/features/reports/report_screen.dart`, `form_review.dart`, `advice_list.dart`, `package_section.dart` (new) | — |
| S06-9 | `lib/features/reports/item_editor_screen.dart` (new), `form_review.dart`, `report_screen.dart`; `test/support/surface_scan.dart` | — |
| S06-10 | `assets/fonts/` (five files, new; six if Q230 is yes), `assets/licenses/liberation-fonts-ofl-1.1.txt` (new), `pubspec.yaml`, `lib/core/domain/report/font_metrics.dart`, `form_layout.dart`, `printable_text.dart` (new), `form_definition.dart` (the layout's types), `lib/core/catalog/form_file.dart` (reading `layout`), `lib/core/app/app_licenses.dart` (updated on 2026-12-08) | `form_file.dart` with S06-4 (Developer 1): the two developers agree the order |
| S06-11 | `pubspec.yaml` and `pubspec.lock` (`pdf`), `lib/core/report/report_renderer.dart` (new: the interface), `lib/core/report/pdf/` (new; with `pdf_internals.dart`, the one file that imports `package:pdf/src/`, updated on 2026-12-10), `lib/core/report/render_isolate.dart` (new), `lib/core/domain/report/report_properties.dart` (new; O71's rule, updated on 2026-12-10), `test/core/layers_test.dart`, `test/support/pdf_bytes.dart`, `tool/forms/read_back.py`, `overlay.py` and `requirements.txt` (Pillow, O69) | — |
| S06-12 | `lib/core/domain/report/report_layout.dart` (new), `lib/core/report/pdf/` (the sections; the `pw.Font` that hands `pdf`'s widgets the document's own fonts, updated on 2026-12-10), `lib/core/data/report_photo_copies.dart` (new) | `report_layout.dart` with S06-15 (documents), step 7 |
| S06-13 | `lib/core/data/report_build_service.dart` (new), `repositories/report_repository.dart` (insert, soft delete), `lib/features/reports/built_reports.dart`, `build_progress.dart` (new), `report_screen.dart`, `lib/core/app/form_guards.dart` (a build is unsaved work, D43), `lib/core/data/tables/reports.dart` (`formRevision`'s comment only, O68) | — |
| S06-14 | `lib/features/reports/built_reports.dart` ("Mark as filed"), `repositories/report_repository.dart` (the `filed_on` write). No change to `report_layout.dart`, `year_report.dart` or `package_section.dart` (updated on 2026-12-08 for O68) | `built_reports.dart` and `report_repository.dart` after S06-13 (same column) |
| S06-15 | `pubspec.yaml` and `pubspec.lock` (`pdfrx`, `pdfrx_engine`), `lib/core/platform/pdf_pages.dart` (new: interface and adapter), `test/support/pdf_page_fakes.dart` (new), `lib/core/report/pdf/` (appending), `report_layout.dart` (documents, index), `report_build_service.dart` (page counts before the build), `test/core/layers_test.dart`, `test/support/import_rules.dart` (observation 17, added on 2026-12-10), `lib/core/domain/report/report_advice.dart` and `lib/core/app/report_providers.dart` (AC8, added on 2026-12-11) | `report_layout.dart` after S06-12; `report_build_service.dart` after S06-13 is `Done`; `report_advice.dart` and `report_providers.dart` before S06-21 |
| S06-16 | `assets/catalog/practices.json`, `assets/forms/pwd_888.json` (two items' `catalogKeys`), `docs/catalog/practices-review.md` | After S06-17 and S06-19 |
| S06-17 | `tool/forms/` (new: Python scripts, README), `docs/design/data/forms/pwd-888-measured.json` (new), `tool/generate_form_layout.dart` (new, Dart, beside `generate_reference_lines.dart`), `assets/forms/pwd_888.json` (`layout`), `test/support/forms/pwd_888_reference.json` (new), the generator's test | — |
| S06-18 | `lib/core/domain/map/map_filter.dart`, four test files in `test/core/domain/map/` (S05-29's notes) | — |
| S06-19 | `tool/forms/word_model.py`, `measure_page.py`, `measure_blocks.py` and `README.md`, `docs/design/data/forms/pwd-888-measured.json`, `app/tool/generate_form_layout.dart`, `assets/forms/pwd_888.json` (`layout` only), `test/support/forms/pwd_888_reference.json`, `test/tool/pwd_888_measured_test.dart` and `generate_form_layout_test.dart` (added on 2026-12-08) | S06-17's files, after it (same column); `pwd_888.json` before S06-16 |
| S06-20 | `lib/core/domain/backup.dart`, `lib/core/data/backup_service.dart`, `test/core/domain/backup_test.dart`, `test/core/data/backup_service_test.dart` (added on 2026-12-08) | `backup_service_test.dart` with S06-13 AC8's test, if it sits there: whoever lands second rebases |
| S06-21 | `lib/core/domain/report/report_layout.dart` (a record of what `printableText` replaced, and where), `lib/core/domain/report/report_advice.dart`, `lib/core/app/report_providers.dart`, `lib/features/reports/report_screen.dart` (added on 2026-12-10) | After S06-12, S06-13 and S06-15 (if in progress) |
| S06-22 | `lib/features/reports/built_reports.dart`, `lib/features/reports/report_screen.dart` (`_open`), `lib/core/domain/report/built_report_texts.dart`, `lib/core/app/report_providers.dart` (`builtReportsProvider`), their tests (added on 2026-12-11) | `built_reports.dart` and `report_screen.dart` after S06-14; `report_screen.dart` and `report_providers.dart` with S06-21: whoever lands second rebases |
| S06-23 | `lib/core/data/report_photo_copies.dart` (`make`), `lib/core/data/report_build_service.dart` (step 2), their tests (added on 2026-12-11) | `report_build_service.dart` after S06-15 |
| S06-24 | `lib/core/platform/pdf_pages.dart` (`PdfPages.insert`'s `stopped`), `lib/core/data/report_attached_pdfs.dart` (`insert`), `lib/core/data/report_build_service.dart` (passing "Stop"), `test/support/pdf_page_fakes.dart`, their tests (added on 2026-12-11) | `report_build_service.dart` after S06-23 |
| S06-25 | `lib/core/domain/report/report_inputs.dart` (`ReportDocument.sizeBytes`), `lib/core/data/report_service.dart` (`readInputs`), `lib/core/domain/report/report_review.dart` (`estimatedPdfBytes`), `lib/features/reports/package_section.dart`, `lib/features/reports/report_screen.dart`, their tests (added on 2026-12-11) | `report_screen.dart` after S06-21 and S06-22 |

**Every commit is safe.** Until S06-13 lands, the report screen offers
"Export CSV" (S06-7) and the review (S06-8, S06-9), and no "Build PDF". A
form file with no `layout` (S06-2 before S06-17) parses; nothing draws it
until S06-11.

**What can slip without a schema change** (design 9), only by the owner's
decision: S06-15 (attached PDFs are then listed as "Sent separately"),
then S06-12's documents (the section is then the list alone). **The
match does not slip:** a form whose 14 computed rows are still
unconfirmed by Q226 can ship, with that said in the release notes.
S06-14, S06-16 and S06-18 are optional. (Updated on 2026-12-08 for O68:
S06-14 is now "Mark as filed" alone, and no longer in the order of what
slips; the form is in every report and never slips.)

**The schema change.** S06-1, first, is Sprint 6's only schema change
(D9), v5 to v6, through drift's `make-migrations` steps and generated
schema tests (O15; no copy before the upgrade, no stop-at-every-statement
tests). A year's choices about the package are answers (design 6.4), and
`filed_on` and `drive_file_id` are in v6, so nothing else in Sprint 6
needs a column. Anything a story finds it needs stored joins `_from5To6`
before S06-1 is merged.

**S04-43's guard list.** Every story that adds a box, a sheet or a screen
(S06-7, S06-9, S06-13, S06-14) adds it to `test/support/surface_scan.dart`
with a `shows` that names something only the full surface has. A story
that first uses `showMenu` or `showSearch` adds it to the scan
(`showMenu` likely carries S06-9's "Copy answers from 2025").

**The test rules** (CLAUDE.md, T1 to T4) hold for every story: tests filed
by unit, no test imports a test (helpers in `test/support/`), "(as built)"
tests named, and the full local run is the committed shards, each named
in the handoff with its count.

**Dates in tests** (carried from `sprint-05.md`, with observations 83 and
85). A test that expects a calendar date derives it from its clock in the
local zone (`test/support/test_dates.dart`, S05-28's helper), or builds
its clock as a local time; the developer runs the story's changed date
tests once with `TZ=Australia/Sydney` and names that run in the handoff.
Added for Sprint 6:

- **(Observation 85.)** A test about a stored moment's local date (a
  build's date on the list and the cover, "Logged at (UTC)" against the
  entry's start date, `filed_on`'s default) uses a moment near midnight,
  on the side where its UTC and local dates differ in the zone it runs
  in; at 15:00 they agree in both of CI's zones and the test catches
  nothing.
- **(Observation 83.)** The 30 existing fixtures left for merge on touch
  are listed, by file and test ID, in S05-28's handoff in `sprint-05.md`
  (under "Handoff (developer)" of S05-28; the heading there says "13 more
  in Sprint 5 files" and lists 19: 35 in all, of which 6 were already
  fixed by AC2). A story that touches one of those 18 files merges its
  fixtures then.

**Main session's edits** (not this backlog's): CLAUDE.md's stack table
moves `pdf` out of "Later sprints" when S06-11 adds it, and adds `pdfrx`
with `pdfrx_engine` when S06-15 does (S06-15 AC7); the Liberation fonts
and TPWD's logo get a line each as assets; the layout gains
`core/report/`, `core/domain/report/`, `features/reports/`,
`assets/forms/`, `assets/fonts/` and `tool/forms/`. And the release notes
(see "Release conditions"). (Updated on 2026-12-10 for O69: `pdf`'s row
names the four packages it brings, barcode, qr, bidi and image, and says
the app imports none of them; the form measuring scripts' row adds
Pillow, for `tool/forms/overlay.py` only.)

## Texts and labels

New texts used by these stories; the stories quote them exactly.
"Design 6.1" and so on name the section that gives a text; "Analyst" marks
the analyst's wording where the design gives none (O67: the owner accepted
them as written and reviews them on the phone before v0.6.0 ships; any
one can still change, and nothing stored depends on any text). "The form"
marks TPWD's wording, which comes from `pwd_888.json` and is never
changed. Dates are shown as "Dec 8, 2026" (`formatDate`); names, years,
counts and sizes are examples. A sentence ends with a period; a label, a
button or a field's error doesn't.

(Updated on 2026-12-08 for O68.) Every report prints the form, so the
package's switch ("Leave the form pages out"), the cover's statement for
a report without the form and the PDF's subject for one are gone.

**One rule for every text** (design 9, "Also for the analyst"): no text of
the app calls its copy of the form "official". The app's screens, the
cover and the release notes say "TPWD's form PWD-888, printed by the
app" where they need to say what the pages are.

**Getting there, and the report screen**

| Where | Text | Source |
| --- | --- | --- |
| Home's button, for the year the year selector shows (S06-7 AC1); under the 3-of-7 card, so it shows while a plan is in effect for that year (updated on 2026-12-10: as built, S06-7's reading 3) | "Annual report" | Design 6.1 |
| Property details' Annual report section, its row that opens the screen for the selected year (S06-7 AC1) | "2026 annual report" | Analyst |
| The screen's title, with the property's name under it (S06-7 AC1) | "2026 annual report" | Analyst |
| The screen's year choice (S06-7 AC1) | "Year" (the year selector's label) | Existing |
| The screen's parts, top to bottom (S06-8 AC1 to AC6, S06-13 AC4) | "Before you build", "The form", "The package", "Built reports" | Design 6.1 |
| The form's part headings and item titles (S06-8 AC2) | As the form's file gives them (`parts`) | The form |
| The link beside each Part I line but the year's, which has none because the year isn't in Property details (S06-8 AC2; updated on 2026-12-10: S06-8's reading 4; tidied on 2026-12-11: as built in S06-9's fix) | "Edit in Property details" | Analyst |
| A value's source (S06-8 AC3) | "From your log", "From the map", "From property details", "You wrote this", "Copied from 2025". None for a value the report itself gives (the year, Part V's attachments): no sixth source (updated on 2026-12-10: as built, S06-8's reading 2) | Design 6.1 |
| A Part II box's reading (S06-8 AC2, S06-6 AC4) | "Met"; "In progress: 40 of 60 acres" (an activity with one practice in progress that has an amount; otherwise "In progress"); "Not started"; "Not in plan" | Design 6.1 (`ActivityState`); the "otherwise" is the analyst's |
| Part II's hint for unplanned work, or work outside the plan's years, alone (S06-6 AC4) | "Unplanned work logged; it may not count until the plan is amended." | Design 6.6 (the period added) |
| An activity's closed group of items with no work and no answer (S06-8 AC2) | "Not done this year (12)" | Design 6.1 |
| A practice on a line of its own (S06-6 AC5, S06-8 AC4; also printed on the form) | "Not on TPWD's list for this activity" | Design 6.6 |
| A candidate item for a practice with several (S06-6 AC6, S06-8 AC4, S06-9 AC7) | "Your plan's "Riparian and wetland management" may belong here."; button "Put it here"; on an item the practice was put in, button "Take it out" (updated on 2026-12-08 for Q228), with the practice's description (the plan's words) above it, so two practices put in one item can be told apart (updated on 2026-12-10: as built, S06-8's reading 1) | Design 6.6; the buttons are the analyst's |
| The line on a past year (S06-8 AC5) | "Owner and property details are today's. Change a line here if it was different in 2024." | Design 6.6 |
| Part V on the screen (S06-8 AC2 and AC8) | "The signature and date are left blank, for you to sign in ink." (AC2); "Sign and date: page 9" (AC8: the page that draws the date's blank) | Analyst (design 6.1's sense); design 6.7 and 7 |
| The package part (S06-8 AC6) | "Sections: Form, Cover and index, Summary, Work by activity, Photos, Supporting documents"; "31 photos, 4 documents", "1 photo, 1 document", "0 photos, 0 documents"; "About 12 MB", in whole megabytes, rounded, at least 1, so "About 1 MB" for any estimate under 1.5 MB (updated on 2026-12-10: the forms for one and none and the rounding, as built, S06-8's reading 1). The estimate is 150 KB, plus 250 KB for each photo (one not on this phone too) and for each image document in the package and on this phone, plus the stored size of each attached PDF that goes in: on this phone, in the package, and with a known size of at most 50 MB. It reads no file (S06-25; added on 2026-12-11: observation 24; tidied on 2026-12-11 for v0.6.0 as built. Observation 36 leaves the missing photo's 250 KB for a later change) | Analyst |
| The screen's buttons (S06-7, S06-13) | "Build PDF", "Export CSV" | Design 6.1 |
| The screen when the form's file can't be loaded (S06-7) | "The annual report form couldn't be loaded." (About's text, below) | Analyst |
| The screen when the year's report can't be worked out for any other reason, such as a database error (S06-7) | "This year's report couldn't be loaded." (updated on 2026-12-10: as built in S06-7, its reading 1) | Analyst |

**Editing answers (S06-9)**

| Where | Text | Source |
| --- | --- | --- |
| The item editor's title | The item's title, from the form's file | The form |
| The item editor's button (AC2) | "Save" (added on 2026-12-10: as built, S06-9's reading 2) | Existing (the other editors) |
| A box of several lines, its counter (AC1) | "12/2,000": user-perceived characters, then the limit with its comma, as "Use 2,000 characters or fewer" writes it (added on 2026-12-10: S06-9's reading 2; tidied on 2026-12-11: as built in S06-9's fix, in place of Flutter's own "12/2000"). It counts the text as typed, spaces at its ends included, and turns the error's color past the limit, while Save checks the trimmed text: 2,000 characters and a trailing space read "2,001/2,000" in red, with no error under the field, and save the 2,000 (updated on 2026-12-11: as built, observation 18 closed "No change") | Analyst |
| The editor when it can't load (AC1) | "This year's report couldn't be loaded."; when the form's file is what failed, "The annual report form couldn't be loaded." (added on 2026-12-10: as built, S06-9's reading 2; the report screen's two texts) | Analyst |
| A field with an answer, its button (AC3) | "Use the app's value" | Design 6.1 |
| A copied answer, its line and button (AC4) | "Copied from 2025"; "Keep" | Design 6.1 |
| The offer when the year has no answers and an earlier year has an answer that "Start from last year" copies (AC4; updated on 2026-12-10: observation 15; tidied on 2026-12-11: as built in S06-9's fix) | Button "Start from 2025's answers", with the line "Copies what usually stays the same: Part III, practice details and Additional Information." | Design 6.1 (button); analyst (line) |
| The screen's menu (AC4) | "Copy answers from 2025" | Design 6.1 |
| After copying (AC4) | "Copied 37 answers from 2025." / "Copied 1 answer from 2025." / "No answers to copy from 2025." | Analyst |
| A field over its length (AC1; S06-4 AC2) | "Use 200 characters or fewer" / "Use 2,000 characters or fewer" (`tooLongMessage`) | Existing |
| Leaving with changes (AC2) | "Discard changes?", "What you changed here won't be saved.", "Keep editing", "Discard" (`DiscardTexts`) | Existing |
| A refused or failed save (AC5), and a refused or failed copy, "Keep", "Put it here" or "Take it out" (AC4, AC7; added on 2026-12-10: as built, S06-9's reading 3) | "The answers couldn't be saved." | Analyst (the pattern of `photoChangeFailedMessage`) |

**"Before you build": the advice (S06-6 AC8)**

Each is an `Advice` (`core/domain/advice.dart`). "Sourced" cites the
reference named; "Recommendation" shows the label and its reason; "Note"
is the text alone.

| Case | Text | Kind | Source |
| --- | --- | --- | --- |
| 3 of 7 isn't met for the year | "2 of 7 activities are met for 2026. At least 3 are needed." / "1 of 7 activities is met for 2026. At least 3 are needed." / "0 of 7 activities are met for 2026. At least 3 are needed." (updated on 2026-12-10: the forms for one and none, as built in S06-6) | Sourced, `threeOfSevenRule` | Analyst (design 6.10's case) |
| Fewer than three boxes checked in Part II | "Only 2 activities are checked in Part II. At least 3 are needed." / "Only 1 activity is checked in Part II. At least 3 are needed." / "No activities are checked in Part II. At least 3 are needed." (updated on 2026-12-10: the forms for one and none, as built in S06-6) | Sourced, `threeOfSevenRule` | Analyst |
| A checked activity isn't Met | "Erosion control is checked in Part II, but the app reads it as In progress." | Recommendation, based on `threeOfSevenRule` | Analyst |
| No plan in effect for the year | "No plan was in effect in 2026, so the form can't be checked against one." | Recommendation | Analyst |
| A Part I line is empty | "Part I has no owner's name." / "Part I has no account number." / "Part I has no county." Each followed by "Add it in Property details, or type it here." | Note | Analyst |
| Owners with different mailing addresses | "The form has room for one mailing address. Pat Smith's address isn't on it." | Note | Analyst (design 7's case) |
| A past year | "Owner and property details are today's. Change a line here if it was different in 2024." | Note | Design 6.6 |
| Copied answers not looked at | "4 answers copied from 2025 haven't been looked at." / "1 answer copied from 2025 hasn't been looked at." | Note | Analyst |
| A practice may belong in one of several items (while none of its candidates is answered `yes`) | "Your plan's "Riparian and wetland management" could go under more than one item. Choose where it goes in Part IV." (updated on 2026-12-08: with Q228's answer it can go in several, so "Choose one" became "Choose where it goes") | Note | Analyst |
| Photos not on this phone | "3 photos aren't on this phone. They print as a box with their caption." / "1 photo isn't on this phone. It prints as a box with its caption." (updated on 2026-12-10: the form for one, as built in S06-6) | Note | Analyst (design 6.7's case) |
| Documents not on this phone, or that can't go into the PDF | "2 documents aren't on this phone and will only be listed." / "1 document isn't on this phone and will only be listed." / "2 documents can't be put into the PDF and will be listed as "Sent separately"." / "1 document can't be put into the PDF and will be listed as "Sent separately"." (updated on 2026-12-10: the forms for one, as built in S06-6). "Can't be put into the PDF" counts the documents on this phone that are neither an image nor a PDF: Word, ODT, RTF and text files, since PDFium puts attached PDFs' pages in. A PDF that turns out damaged, locked or over 50 MB is only known at the build, and is then listed "Sent separately" in the PDF; the advice doesn't count it (updated on 2026-12-11: S06-15's reading 2, S06-15 AC8; tidied on 2026-12-11: v0.6.0 ships S06-15, and only tests use `NoPdfPages`, with which PDFs are counted too) | Note | Analyst |
| Characters that won't print | "Some characters can't be printed and will show as "?": "☐" in Brush Management, Additional Information." With several: each character once, with the first place it is, joined with "; ", up to five characters; then ", and 1 more place" or ", and 3 more places", counting every place of a character that isn't the one named, and every place of the characters after the fifth; then the period. So one character in three places reads `"☐" in Brush Management, Additional Information, and 2 more places.` (Updated on 2026-12-10: the format as built in S06-6, its reading 9, which replaces "and 3 more places after five".) The evidence sections' places follow the form's, in the package's order: "Cover and contents", "Summary", "Work by activity, Feb 3, 2026" (the entry's start date; a group's heading takes its first entry's), "Photos, Feb 4, 2026" (the date of the photo's details line), "Supporting documents, Mar 5, 2026" (the date added). (Added on 2026-12-10: S06-12's reading 7; built in S06-21.) The property's name counts once, at Part I's tract name: the cover's title, its "Property" fact and the footers add no place while Part I prints the same name, and the cover's name is a "Cover and contents" place when Part I's is typed over. The cover's other repeats of Part I (owners, counties, accounts) are "Cover and contents" places of their own. (Updated on 2026-12-11: as built, S06-21's readings 1 and 3; observation 30 closed "No change".) | Recommendation | Analyst (design 6.7's case) |
| Over 20 MB | "The PDF will be about 26 MB. Many mail services refuse files over 20 MB." (after a build, "The PDF is 26 MB. …"). Before a build it reads "About N MB"'s estimate ("The package", above, which counts the attached PDFs that go in and the image documents, S06-25); after a build, the file's real size. "Over" is more than 20,000,000 bytes (added on 2026-12-11: observation 24; tidied on 2026-12-11: as built in S06-25). Advice only, never a block (NFR-15) | Recommendation | Analyst (design 6.7) |
| Answers longer than their blanks change the form's length | "Three answers are longer than their blanks. The form will have 10 pages, not 9." (numbers in words up to ten, as the design's example); for one, "One answer is longer than its blank. The form will have 10 pages, not 9." (updated on 2026-12-10: the form for one, as built in S06-6). Shown only when the form has more pages than nine | Note | Design 6.10 |
| The form's revision, always (every report prints the form, O68) | "These pages are the app's copy of TPWD's form PWD 888-W7000 (07/08), not TPWD's file. Check with your appraisal district that it accepts them." | Note, last in the list | Design 6.10 |

**Building, the list of built reports, the CSV (S06-7, S06-13, S06-14)**

| Where | Text | Source |
| --- | --- | --- |
| While building (S06-13 AC10) | "Building the PDF…", with "Stop" | Analyst; "Stop" design 6.1 |
| Leaving while it builds (S06-13 AC7) | Title "Stop building the PDF?"; "The PDF isn't finished. Leaving stops it."; buttons "Keep building", "Stop and leave" | Analyst |
| After "Stop" (S06-13 AC10) | "Stopped. No PDF was saved." "Stop" tapped while the photo copies are made shows it once the picture being copied is done (S06-23), and while attached PDFs' pages are put in, once the insert reaches its next check (S06-24) (added on 2026-12-11: observation 19; tidied on 2026-12-11: as built in S06-23 and S06-24) | Analyst |
| A failed build (S06-13 AC10) | "The PDF couldn't be built." | Analyst |
| A build stopped by the time limit (S06-13 AC10) | "The PDF took too long to build and was stopped." Shown when a render passes its 3-minute limit. An insert of attached PDFs' pages that passes its own 3-minute limit isn't shown as a failure: the PDF is rendered again with those PDFs listed "Sent separately", under a 3-minute limit of its own (F7). (Added on 2026-12-11: as built, observation 34.) | Analyst |
| A finished build (S06-13 AC10) | "PDF built: 38 pages, 4.2 MB." | Analyst |
| A built report's row (S06-13 AC4) | "Built Dec 8, 2026"; under it "Plan version 2 · App 0.6.0 · 38 pages · 4.2 MB"; with no plan, "No plan in effect · …" | Analyst |
| Its buttons (S06-13 AC5, AC6; S06-14 AC1) | "Open", "Share", "Delete"; "Mark as filed" | Design 6.1 |
| No report built yet (S06-13 AC4) | "No PDF built for 2026 yet." | Analyst |
| The list of built reports can't be read (S06-22 AC3) | "The built reports couldn't be loaded." under "Built reports", in place of the list; the list comes back with the next read that succeeds. Before the first read, nothing shows under "Built reports" (S06-22 AC4). (Added on 2026-12-11: observation 20; tidied on 2026-12-11: as built in S06-22, observation 28.) | Analyst (the pattern of "This year's report couldn't be loaded.") |
| "Delete"'s dialog (S06-13 AC6) | Title "Delete this PDF?"; "The PDF built on Dec 8, 2026 will be removed from this phone."; buttons "Delete", "Cancel" | Analyst |
| A refused or failed delete (S06-13 AC6) | "The PDF couldn't be deleted." (Added on 2026-12-11: as built, S06-13's reading 1.) | Analyst (the pattern of "The entry couldn't be deleted.") |
| "Open" fails (S06-13 AC5; S06-22 AC1) | The documents section's three, by what failed: a file not on this phone, "This file is no longer on this phone."; no app that opens PDFs, "No app on this phone can open PDF files. Install one from the Play Store and try again." (`noAppToOpenMessage`); any other failure, "This file couldn't be opened.", which here includes a file store that throws (the app's folder can't be found), where the documents section says "This file is no longer on this phone." (Updated on 2026-12-11: S06-13's reading 2; tidied on 2026-12-11: as built in S06-22, observations 26, closed "No change", and 28.) | Existing (`documents_section.dart`, `plan_document.dart`) |
| "Share" fails (S06-13 AC5) | "The PDF couldn't be shared." | Analyst |
| The shared PDF's name (S06-13 AC5) | "2026 Annual Report - Home Ranch.pdf" | Design 6.8 |
| The CSV's name (S06-7 AC2) | "2026 entries - Home Ranch.csv" | Design 6.9 |
| A failed CSV (S06-7 AC5) | "The CSV file couldn't be written." | Analyst |
| A CSV written but not shared (the share sheet fails; S06-13 AC11) | "The CSV file couldn't be shared.", beside "The PDF couldn't be shared."; "The CSV file couldn't be written." is for a file that wasn't written (S06-7 AC5). (Added on 2026-12-10: S06-7's reading 2; tidied on 2026-12-11: as built in S06-13.) | Analyst |
| "Mark as filed"'s date (S06-14 AC1) | Date picker titled "Filed on"; today by default; its days run from the build's local date (today, if the phone's clock is behind it) to today; the row then shows "Filed Jan 15, 2027" and a button "Not filed" that clears it (updated on 2026-12-11: the first day, as built, S06-14's reading 2) | Analyst |
| A refused or failed write of "Mark as filed" or "Not filed" (S06-14 AC1) | "The filing date couldn't be saved." (Added on 2026-12-11: as built, S06-14's reading 1.) | Analyst (the pattern of "The answers couldn't be saved.") |
| A built report's row, "1 page" | Never shown: every report prints the form's nine pages, so the row always reads "38 pages". (Added on 2026-12-11: as built, S06-13's reading 2.) | Analyst |

**The PDF (S06-11, S06-12)**

| Where | Text | Source |
| --- | --- | --- |
| The PDF's title property (S06-11 AC6) | "2026 Wildlife Management Annual Report - Home Ranch", the property's name without its emoji and with its spaces tidied ("Oak Hollow 🦌" gives "… - Oak Hollow"); for a name that is nothing but emoji and spaces, "2026 Wildlife Management Annual Report" (Q238's assumption). (Updated on 2026-12-10 for O71.) | Design 6.8; O71 |
| Its creator | "Wildlife Plan Tracker 0.6.0" (the version without the build number), in every build | Design 6.8 |
| Its producer | The creator's text, "Wildlife Plan Tracker 0.6.0", in a build with no attached PDFs' pages. "PDFium" when attached PDFs' pages are in (S06-15): PDFium then writes the file and names itself. It is PDFium's text, not the app's, and a test pins it, so a change shows on the commit that changes `pdfrx`'s version. (Updated on 2026-12-11: observation 22; design 6.8, round 4.) | Design 6.8 |
| Its subject | "TPWD form PWD 888-W7000 (07/08), filled in and printed by Wildlife Plan Tracker, with supporting records. Not a TPWD publication." | Design 6.8 |
| The cover's title (S06-12 AC2) | "2026 Wildlife Management Annual Report", with the property's name under it | Analyst |
| The cover's title and the app's footer: the property's name | As the pages print it, "?" for a character the fonts lack (not O71's title, which leaves emoji out): O71 is about the properties, and the pages print what was typed. "Characters that won't print" names it at Part I's tract name (S06-6 AC8). (Added on 2026-12-10: as built, S06-12's reading 8.) | Design 6.7 |
| The cover's facts, as labels (S06-12 AC2; S06-5 AC3) | "Property", "Majority county", "Additional counties", "Appraisal accounts", "Total acres", "Plan version" (or "Plan versions" when several were in effect), "Year", "Owners", "Built" | Analyst (RPT-2's list) |
| The cover's facts, values (S06-12 AC2) | One value a row (each owner, account, county and version). With no plan in effect, "Plan version" reads "No plan in effect" (S06-13 AC4's words). A majority county or total acres the property doesn't have leaves its row out (the advice says what Part I lacks). Accounts always with their county, "R-0001 (Llano County)"; an account with no county is its number. (Added on 2026-12-10: as built, S06-12's reading 2.) | Analyst |
| The summary (S06-12 AC4) | Home's words, unchanged: "Activities met in 2026", "1 of 7", the 3-of-7 status line, each activity's state, each practice's status with "12 of 60 acres" or "6 entries", and "Retired practices" with its paragraph, subtitle and progress (added on 2026-12-10: as built, S06-12's reading 1) | Existing (Home's dashboard) |
| The cover's RPT-11 sentences (S06-12 AC3) | `importantParagraphs`' first three, unchanged | Existing (S03-20) |
| The cover's statement about the form (S06-12 AC3) | "Pages 1 to 9 are TPWD's form PWD 888-W7000 (07/08), filled in and printed by Wildlife Plan Tracker 0.6.0. They are not a TPWD publication." | Design 6.10 |
| TPWD's credit lines, under it (S06-12 AC3) | "Information courtesy Texas Parks and Wildlife Department © 2008" and "Artwork courtesy Texas Parks and Wildlife Department © 2008", from the form's file | Design 6.4 (S06-2 checks the year) |
| The index (S06-12 AC2) | "Contents"; a line per section with its page; "Sign and date: page 9" | Analyst; design 6.7 |
| The sections' titles and bookmarks (S06-12 AC1, AC2) | "TPWD form PWD-888", "Cover and contents", "Summary", "Work by activity", "Photos", "Supporting documents" | Analyst (RPT-2's names) |
| "Work by activity"'s groups (S06-12 AC4) | "Counted toward the plan", "Retired practices", "Outside the plan's years", "Unplanned work" | Analyst |
| An entry's marks (S06-12 AC4) | "Logged on site", "Entered late" | Existing (LOG-14, LOG-8) |
| A photo's source (S06-12 AC5) | "Taken in the app", "From the gallery" | Existing (PHO-10), design 6.7 |
| A photo's details line, under its picture (S06-12 AC5) | "Feb 4, 2026 · 30.75102, -98.67541 · Taken in the app": the date taken, else the entry's date, else the date added; a part with no value is left out with its " · ". The caption is the paragraph under it (added on 2026-12-10: as built, S06-12's reading 4) | Analyst |
| A photo this phone doesn't hold (S06-12 AC5) | "This photo wasn't on the phone that built the report." | Design 6.7 (the period added) |
| A picture this phone holds whose report copy couldn't be made (S06-12 AC5, AC6) | In its frame, "This photo couldn't be added to the report." / for an image document, "This image couldn't be added to the report." A thumbnail without a copy stays an empty frame, with no words: it is a fifth of a row, and the advice and the photo's own entry say the rest. (Added on 2026-12-10: S06-12's reading 5; tidied on 2026-12-11: as built in S06-12's fix.) | Analyst |
| The documents list, a document's lines (S06-12 AC6) | Its name; then "Receipt · Mar 5, 2026" (the kind's label and the date added), with " · Sent separately" when it is one; then its entry, "Feb 3, 2026 · Brush management". (Added on 2026-12-10: as built, S06-12's reading 3.) | Analyst |
| A document this phone doesn't hold, in the list (S06-12 AC6) | " · Not on the phone that built the report", in place of " · Sent separately" (it prints as neither a page nor a file sent). (Added on 2026-12-10: S06-12's reading 3; tidied on 2026-12-11: as built in S06-12's fix.) | Analyst (the pattern of the missing photo's sentence) |
| A document not put into the PDF (S06-12 AC6, S06-15 AC2) | "Sent separately" | Design 6.7 |
| The app's footer, from the cover on (S06-12 AC2) | "Home Ranch · 2026 · Page 12 of 38" | Design 6.7 |
| The form's own footer | "PWD 888-W7000 (07/08)", the page number, and "." as the measured file has them | The form |
| `workSummary`'s text on the form (S06-6 AC2) | "3 entries, 42.5 acres, Feb 3 to Mar 12, 2026. See Work by activity." With no amount: "2 entries, Feb 3 to Mar 12, 2026. See Work by activity." One entry, one day: "1 entry, 12 acres, Feb 3, 2026. See Work by activity." | Design 6.6; the other forms are the analyst's |
| `workDates` on the form (S06-6 AC2) | Dates joined with "; ", a range as "Mar 1 to Mar 4, 2026", "and 3 more" after ten | Design 6.6; the joining is the analyst's |
| An account number with its county (S06-6 AC1), when the property has additional counties or its accounts name two or more counties; an account with no county is its number alone (updated on 2026-12-10: as built in S06-6, its reading 6) | "R-0001 (Example County)", accounts joined with ", " | Design 7; the form "(Example County)" is the analyst's |
| City, state and ZIP (S06-6 AC1) | "Anytown, TX 12345" | Analyst |
| Part V's attachments box (S06-6) | "Work by activity, 46 entries; Photos, 31; Supporting documents, 4" | Design 7 |

**About and Licenses**

| Where | Text | Source |
| --- | --- | --- |
| About's data sources, the form's row (S06-2 AC8) | "Wildlife Management Annual Report (PWD-888, 07/08) and TPWD's logo as the form prints it", then "Texas Parks and Wildlife Department", "Retrieved Dec 7, 2026" with the link, and the two credit lines | Design 6.4; the arrangement follows the existing rows |
| When the form's file can't be loaded | "The annual report form couldn't be loaded." | Analyst (the pattern of `practiceCatalogFailedMessage`) |
| The Licenses page (S06-10 AC10) | An entry "Liberation Fonts" with the SIL Open Font License 1.1 text, naming the five files | Design 6.7 |

## Stories

In build order by column: Developer 1's S06-1, S06-3, S06-4, S06-5,
S06-7, S06-6, S06-8, S06-9, S06-13, S06-14, S06-18; Developer 2's S06-17
(begun), S06-2, S06-17, S06-19 (before S06-10's AC5 and AC12), S06-10,
S06-11, S06-12, S06-16, S06-15; S06-20 by either developer, whoever is
free. They are listed here by number. (Updated on 2026-12-08: S06-19
and S06-20.) S06-21 (optional) by either developer, after S06-12 and
S06-13. (Updated on 2026-12-10.) S06-22 (optional) Developer 1's, after
S06-14; S06-23 (optional) by either developer, after S06-15. (Updated on
2026-12-11.)

### S06-1 Schema v6: answers and built reports

Status: Done (QA Sprint 6 round 1; AC9 a phone check)
Traces: RPT-5, RPT-10, SYN-10, D1, D3, D5, D6, D8, D9, D12, D14, D16, D17, D50, D51, O15; design 6.2, 6.3, 6.11

Plumbing; nothing a user sees changes. Sprint 6's one schema change
(D9), built whole in one story.

**Acceptance criteria**

1. Given schema v6, then `report_answers` has the common columns,
   `property_id` (TEXT NOT NULL, foreign key to `properties`), `year`
   (INTEGER NOT NULL), `field_key` (TEXT NOT NULL, CHECK not blank once
   trimmed, no list CHECK), `value` (TEXT NULL, no CHECK) and
   `copied_from_year` (INTEGER NULL), with the index
   `report_answers_property_year` on `(property_id, year)` and no UNIQUE;
   and `reports` has the common columns, `property_id`, `year`,
   `plan_version_id` (TEXT NULL, foreign key to `plan_versions`),
   `app_version` (TEXT NOT NULL, CHECK not blank), `form_revision` (TEXT
   NULL), `sections` (TEXT NOT NULL, CHECK `json_valid`, no list CHECK),
   `page_count` and `size_bytes` (INTEGER NOT NULL, CHECK > 0),
   `content_hash` (TEXT NOT NULL, CHECK 64 lowercase hex characters),
   `filed_on` (TEXT NULL, CHECK the date pattern `log_entries` uses) and
   `drive_file_id` (TEXT NULL), with the index `reports_property_year`
   and no UNIQUE. [unit]
2. Given the registry, then `report_answers` has `id`, `property_id`,
   `year` and `field_key` set once, `value` and `copied_from_year` shared
   in one merge group, history kept for `value`, and rules saying the id
   is `reportAnswerId`'s and that a row with a key or value this build
   doesn't know is kept, read as no answer and never rewritten; `reports`
   has every build column set once, `filed_on` and `drive_file_id`
   shared, no merge group and no history columns. The registry test and
   `wire_names_test.dart` pass with both tables, their columns, the
   values `yes` and `no` and the section keys (`form`, `cover`,
   `summary`, `work`, `census`, `map`, `photos`, `documents`,
   `expenses`) listed. [unit]
3. Given `file_states`, when a row of kind `report`, or any other
   non-blank kind, is written, then it is stored; a blank kind is refused
   by the CHECK. [unit]
4. Given a schema 5 database with photos, documents, their `file_states`
   rows, placements and boundary rows, when it upgrades (`_from5To6`),
   then every existing value is unchanged (`file_states` rebuilt with
   `TableMigration`, every row copied as stored), both new tables are
   empty, the foreign key check passes, and drift's generated schema test
   for 5 to 6 passes. [unit]
5. Given a backup made at schema 5, when it is restored into this build,
   then it is upgraded as it is restored, with the same photos,
   documents and file states; and given a schema 6 manifest checked by
   `checkBackupManifest` with 5 as the newest schema it reads, then it is
   refused as made by a newer version before any path is read. [unit]
6. Given `reportAnswerId(propertyId, year, fieldKey)`, then it is
   `derivedId(['report_answers', propertyId, '<year>', fieldKey])`: the
   same for the same three on any phone, different when any one differs,
   and pinned by one known value. [unit]
7. Given `FileKind.report`, then its path is
   `reports/<propertyId>/<id>.pdf`, `tryParse` round trips it and refuses
   a segment that isn't a checked id, `storedFileFolders` includes
   `reports`, a backup export contains a file under `reports/`, a file
   there that no row names is swept after the grace period, and a
   soft-deleted report's file is kept for exactly 30 days and swept
   after (`deletedFileRetention`). [unit]
8. Given rows with a key this build's form doesn't know, a value no
   field can hold, or `sections` that is valid JSON but not a list of
   strings, when the repositories read them, then nothing throws: each
   answer is handed out as stored, each `reports` row is listed (with
   its sections read as unknown and the text kept), and a later write
   to another answer leaves those rows byte for byte as they were. [unit]
9. Given the owner's phone with v0.5.0 and its data, when v0.6.0 is
   installed over it, then the app opens with every property, plan,
   entry, feature, photo and document as before. [manual, Needs device]

**Notes for the developer**

- **Steps**, as S05-1 did for v5: the tables in
  `core/data/tables/report_answers.dart` and `reports.dart`; add them to
  `database.dart`; change `file_states.dart`'s CHECK; raise
  `schemaVersion` to 6; `dart run drift_dev make-migrations` (writes
  `drift_schemas/app_database/drift_schema_v6.json`, regenerates
  `database.steps.dart` and `test/drift/app_database/generated/`); write
  `_from5To6` (create both tables and indexes, rebuild `file_states`)
  and add it to `stepByStep`; the registry; `build_runner`.
- The data test goes beside `migration_v4_to_v5_test.dart`
  (`migration_v5_to_v6_test.dart`). No row is created, so D9's derived
  ids have nothing to do (design 6.3).
- `FileKind.report`: extension `pdf`, folder `reports`. The backup takes
  every folder in `storedFileFolders` (`backup_service.dart`,
  `restore_swap.dart`), so adding the folder should be all it needs; AC7
  proves it.
- The repositories only read here (and S06-4, S06-13 add the writes).
  Interpreting an answer (unknown key, impossible value: "no answer") is
  S06-6's, in the domain; the repository hands rows out as stored.
- `sections` with valid JSON that isn't a list of strings can only come
  from another phone or a newer app; the CHECK makes text that isn't JSON
  impossible.
- No screen, no text, no package.

**Handoff (developer)**

Built on 2026-12-08, on `afa5e7f`. No screen, no text and no package;
nothing a user sees changes.

*What changed* (paths under `app/`)

- **Schema 6.** `lib/core/data/tables/report_answers.dart` and
  `reports.dart` (new) as design 6.2: the common columns; `property_id`
  TEXT NOT NULL with its foreign key (and `reports.plan_version_id` to
  `plan_versions`); CHECKs only for "key not blank", app version not
  blank, `json_valid(sections)`, pages and size above 0, the hash 64
  lowercase hex characters (`length = 64 AND NOT GLOB '*[^0-9a-f]*'`) and
  `filed_on`'s date pattern (the one `log_entries` uses); indexes
  `report_answers_property_year` and `reports_property_year` on
  `(property_id, year)`; no UNIQUE, no list CHECK. `tables/file_states.dart`:
  `kind`'s list CHECK becomes a table CHECK "not blank".
  `lib/core/data/database.dart`: both tables, `schemaVersion` 6 and
  `_from5To6` in `stepByStep` (creates both tables and indexes, then
  `TableMigration(schema.fileStates)`; no row made, no value changed).
- **Generated** (`build_runner`, then `dart run drift_dev make-migrations`;
  both run again at the end and change nothing):
  `drift_schemas/app_database/drift_schema_v6.json`, `database.g.dart`,
  `database.steps.dart` (`Schema6`, `from5To6`),
  `test/drift/app_database/generated/schema.dart` and `schema_v6.dart`.
- **Ids** (`lib/core/domain/ids.dart`): `reportAnswerId(propertyId, year,
  fieldKey)` = `derivedId(['report_answers', propertyId, '<year>',
  fieldKey])`.
- **Files** (`lib/core/domain/stored_files.dart`): `FileKind.report`
  (extension `pdf`), path `reports/<propertyId>/<id>.pdf`, a `reports`
  case in `FileKey.tryParse`, `storedFileFolders` gains `reports`, and
  `reportStem`. The backup and the restore swap needed nothing else.
- **The sweep** (`lib/core/data/file_sweep.dart`): `reports` rows name
  their file (path and stem) while live and for 30 days after the delete
  (`isPastRetention`), then release it; a report's `file_states` row is
  reconciled with the files there, as a document's is (S06-13 writes those
  rows). `FileSweep` takes an optional `ReportFileStates`, defaulting to
  the documents' database, so no caller changed.
- **The registry** (`lib/core/data/write/table_registry.dart`):
  `report_answers` (set once: `id`, `created_*`, `property_id`, `year`,
  `field_key`; shared: `value`, `copied_from_year` in one group; history
  for `value`; rules: the id is `reportAnswerId`'s, and an unknown key or
  value is kept, read as no answer and never rewritten) and `reports`
  (every build column set once; `filed_on` and `drive_file_id` shared; no
  group, no history; a rule on tolerant `sections`).
- **Repositories** (read only): `repositories/report_answer_repository.dart`
  (`getYear`, `watchYear`: live rows of a property and year, as stored, by
  key then id) and `repositories/report_repository.dart` (`getYear`,
  `watchYear`: live rows, latest built first, each a `StoredReport` with
  the row as stored and `sections` read by `readReportSections`, null when
  it isn't a JSON list of strings; `Report.fileKey`; `ReportFileStates`
  for the sweep).

*Tests* (each criterion; files under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `drift/app_database/migration_v5_to_v6_test.dart`: the fresh shape (columns, types, NOT NULL, foreign keys, the exact CHECKs and only those, the indexes' columns, no UNIQUE), and each CHECK refusing and allowing |
| 2 | `core/data/write/table_registry_test.dart` (group "S06-1 AC2", and the shared maps of set-once columns, groups and history); `core/data/write/wire_names_test.dart` (both tables, their columns, and `openTextValues`: `yes`, `no` and the nine section keys, with a check that no CHECK lists them) |
| 3 | `migration_v5_to_v6_test.dart` (fresh and upgraded files: `report`, `mapTiles` and other kinds stored; `''`, spaces, tabs and line breaks refused); `core/data/schema_v3_test.dart` S03-7 AC12 now expects a blank kind refused |
| 4 | `migration_v5_to_v6_test.dart`: a v5 file with two properties, a plan, entries, a feature, its placement, a boundary row, a plan file, a receipt, two photos, three `file_states` rows, owners, an account, an icon choice, a done mark, a reminder, a change and a setting; every value compared by storage class and bytes before and after; new tables empty; `foreignKeyProblems()` 0; `migrateAndValidate(db, 6)`; upgraded shape equals fresh. The generated simple-migration tests (`migration_test.dart`) now include every pair to 6 |
| 5 | `migration_v5_to_v6_test.dart` (a v5 zip with its four stored files restores through the same step: rows byte for byte, files byte for byte, the photos' and the receipt's `file_states`); `core/domain/backup_test.dart` (a schema 6 manifest with a `reports/` file, checked with 5, is "newer version" even when the sizes would be damaged) |
| 6 | `core/domain/ids_test.dart` (two values worked out with Python's `uuid5` over the netstring name, same three same id, each part changes it, table name first) |
| 7 | `core/domain/stored_files_test.dart` (path, round trip, refused segments, the folder list); `core/data/file_sweep_test.dart` (unnamed after the grace period, live kept, deleted kept at exactly 30 days and swept 1 ms after, `file_states` reconciled); `core/data/backup_service_test.dart` (an export holds `reports/<p>/<id>.pdf`, a restore brings row and file back); `core/data/report_repository_test.dart` (`fileKey`) |
| 8 | `core/data/report_answer_repository_test.dart`, `core/data/report_repository_test.dart`: unknown key, impossible value, blank-on-purpose and odd text handed out as stored; sections as an object, numbers, a mixed list, a string, an empty list, unknown keys; a later write through the write path (`RowWriter`, as S06-4 will) leaves the odd rows byte for byte |
| 9 | Manual, for the owner's phone: install v0.6.0 over v0.5.0 with its data and check every property, plan, entry, feature, photo and document is as before |

Shared helper: `test/support/report_rows.dart` (raw `reports` and
`report_answers` rows, and rows read back by storage class and bytes).
`test/core/data/backup_support.dart`'s `files()` now lists
`storedFileFolders`.

*Existing tests changed* (the latest version is 6, as S05-1 did for 5;
each change carries a dated "S06-1 (2026-12-08)" comment): the version
pins in `drift/app_database/migration_test.dart`, `migration_qa_test.dart`,
`migration_recheck_qa_test.dart` (also 12 ignored statements, not 10:
one more `user_version` write and the `file_states` rebuild),
`migration_v3_to_v4_test.dart` (default `version: 6`),
`migration_v3_to_v4_qa_test.dart` (v6's tables and indexes left out of the
v4 comparison, and `file_states` compared with S06-1's one change
undone), `migration_v4_to_v5_test.dart`, `migration_v4_to_v5_qa_test.dart`,
`core/data/database_test.dart` (twenty-one tables),
`schema_v2_test.dart`, `schema_v3_test.dart`, `backup_map_icons_test.dart`,
`backup_schema_v3_test.dart`, `backup_restore_qa_test.dart`,
`backup_hostile_zip_qa_test.dart` (the app's schema 6, so 7 is newer),
`backup_restore_recovery_test.dart`,
`backup_service_test.dart`; the restore swap's step lists gain
`move in reports` (`backup_service_test.dart`,
`backup_restore_qa_test.dart`, now 10 steps, `restore_kill_round6a_qa_test.dart`:
the phones there have no `reports/` folder, so nothing is moved aside);
`core/data/write/row_writer_test.dart` fills both new tables (18 shared
tables). No test was weakened or deleted.

*Runs* (from `app/`, 2026-12-08): `flutter analyze` no issues;
`dart format --set-exit-if-changed lib test` 0 changed; the committed
shards in UTC, with S06-3 in the tree (`TZ=UTC dart run
tool/test_shards.dart --shard k --of 3 --run`): shard 1 +3257 ~1, shard 2
+3307 ~3, shard 3 +3364 ~8, all passed. The story's new tests and
S06-3's once with `TZ=Australia/Sydney`: +84, all passed.

*Probes* (each broken alone, the named tests failed, then restored;
checksums of `lib/`, `test/` and `drift_schemas/` matched afterwards):
Q1 `_from5To6` without the `file_states` rebuild (8 failed: AC3, AC4 and
drift's simple migrations to 6); Q2 without the reports index (3); Q3
`reportAnswerId` with the key before the year (1); Q4 `storedFileFolders`
without `reports` (6: AC7's folder, sweep and backup tests); Q5 `tryParse`
without the reports case (2); Q6 the sweep reading no report rows (2;
leaving out only the path while keeping the stem is still safe and
caught nothing, as designed: the stem alone keeps the file); Q7 a deleted
report's file going at exactly 30 days (1); Q8 sections that aren't a
list of strings read as a list (2); Q9 `value` and `copied_from_year`
not one group (2); Q10 `filed_on` set once (2); Q11 the manifest's sizes
checked before its schema (1); Q12 the answers' read leaving out keys
not starting `pwd888.` (1); Q13 the hash CHECK taking uppercase (2, with
`build_runner`); Q14 `file_states.kind` keeping its list CHECK (2, with
`build_runner`).

*Readings for QA*

- **An older app and a v6 backup (design 6.3).** AC5 holds as written:
  `checkBackupManifest` compares the schema first. But v0.5.0's restore
  (`backup_service.dart` on `main`) runs `checkBackupListing` before it
  reads the manifest, and that check refuses any name
  `FileKey.tryParse` doesn't know, so v0.5.0 calls a v0.6.0 backup that
  holds a built report's file "damaged or unsafe", not "made by a newer
  version". A v0.6.0 backup with no `reports/` file (before S06-13 builds
  one) gets "newer version". v0.5.0 can't change; for later folders, a
  story could read the manifest's schema version before the names are
  checked. Left for the analyst; the release notes may want to say
  "update the app before restoring a newer backup".
- **"Blank once trimmed."** SQLite's `trim(x)` trims spaces only, so the
  three new CHECKs use `trim(x, char(9, 10, 13, 32))`: tabs and line
  breaks alone are refused too. The older tables' CHECKs are unchanged.
- **Nothing holds the section keys or `yes`/`no` in code yet**: they are
  listed in `wire_names_test.dart` (`openTextValues`); S06-4 and S06-5
  add the code that writes them.
- **AC8's "later write"** is made through `RowWriter`, the write path the
  repositories use; S06-4 adds the repository's own write.
- **Manual for the owner's phone (AC9):** install v0.6.0 over v0.5.0 with
  its data; open each property, its plan, entries, map features (and the
  year selector on the map), photos and documents. Nothing new shows.

**QA (round 1, 2026-12-08, on `0816c4b`)**

Done. AC1 to AC8 pass (`docs/qa/sprint-06-report.md`, "Round 1"); AC9
is the owner's phone check, with QA's two notes there (back up with
v0.5.0 first; open a photo and a document after). No defects. QA added
9 tests: in `migration_v5_to_v6_test.dart` (the v5 data fills all 19
tables, counts and `integrity_check` after the upgrade, the rebuilt
`file_states` keeps its UNIQUE and CHECKs, 84 blank texts refused in each
"not blank" column), `backup_service_test.dart` (a restore clears the
phone's own `reports/`), the two repositories' tests (history and
set-once roles through `RowWriter`; 999-deep and 10,000-key `sections`
listed) and `ids_test.dart` (three ids from Python's `uuid5`). Reading 1
is confirmed end to end on v0.5.0's code: a v6 backup holding a built
report's file is "damaged or unsafe" there. Observation 1 asks for a
sentence in the release notes and a later story that compares the
manifest's schema before the names; observations 2 and 3 are notes on
the CHECKs (other whitespace; text in `page_count`) for the architect.

### S06-2 The PWD-888's fields and wording, and the logo

Status: Done (QA Sprint 6 round 1)
Traces: RPT-9, RPT-11, D6, D13, D16, D39, D49, O61, O63; design 2, 5.7, 6.4, 7

As a landowner, I want the app to know every line of TPWD's annual report
form, so that what it prints asks and says exactly what TPWD's form does.

Written from S06-17's reader (its list of the Word file's 476 fields in
order, and the logo), which Developer 2 builds first.

**Acceptance criteria**

1. Given `app/assets/forms/pwd_888.json`, then it has `format` 1,
   `version` 1, `form` `pwd888`, `number` "PWD 888-W7000", `revision`
   "07/08", design 6.4's `source` block (name, address, the source file's
   SHA-256 `9c7675…ac96`, retrieved 2026-12-07, the credit and the terms)
   and `logo` entry (asset, SHA-256, pixels, where it came from, its
   credit), and `parts` with every part, item and field in the form's
   order, with section 7's keys, labels in TPWD's words, kinds, `carry`,
   `fill` rules and `catalogKeys`. [unit]
2. Given the parser (`core/catalog/`), when it reads the bundled file,
   then it returns the form's domain types; given a file with `format` 2,
   then it is refused; given a field of a kind or a `fill` rule this
   build doesn't know, then the file is read, the field is kept as its
   label (shown, left for the user) and the rule fills nothing; given a
   file with no `logo` entry, or no `layout` yet, then it is read with
   none. [unit]
3. Given the bundled file, then every key starts `pwd888.`, uses only
   lowercase letters, digits, `_`, `-` and dots, and is unique; every
   `catalogKeys` entry is a key in `practices.json`; every catalog
   practice is in some item's `catalogKeys` or in the file's list of
   practices the form doesn't have (`forest_management`,
   `pond_tank_improvements`); and the fields account for all 280 boxes
   and 167 blanks, a `choice` taking one box for each option. [unit]
4. Given each blank, box and option, then it records its place among the
   Word file's 476 fields in document order (1 to 476, as S06-17's reader
   lists them): no number is used twice, all 447 are used, and the 29
   numbers left are exactly the one-point fields the reader lists. [unit]
5. Given `app/assets/forms/pwd_888_logo.png`, then its SHA-256 is the
   `logo` entry's (`cc5d2b…4a0b`) and it is 669 by 669 pixels: the
   picture inside TPWD's Word file, unchanged. [unit]
6. Given a scan of `app/lib/`, then no Dart file names the logo's asset
   (`pwd_888_logo`); its path comes only from the form's file. [unit]
7. Given the file and TPWD's form, when a second reader (QA) compares
   them line by line (every part and item title, every label, in order),
   then each difference is fixed or recorded; and the credit lines' words
   and year are checked against TPWD's copyright policy and recorded.
   [manual]
8. Given About, then its data sources list "Wildlife Management Annual
   Report (PWD-888, 07/08) and TPWD's logo as the form prints it", with
   TPWD's name, the retrieved date, the link and both credit lines
   ("Information courtesy …", "Artwork courtesy …"), built from the
   form's file; when the file can't be loaded, the row shows "The annual
   report form couldn't be loaded." [widget]
9. Given the repository, then no `.doc` or `.docx` file and no copy of
   TPWD's PWD-885 PDF is in it (a scan of the checkout from the test, or,
   if the test can't reach above `app/`, a recorded `git ls-files`
   check). [unit]

**Notes for the developer**

- **Where things live.** The form's types (parts, items, fields, kinds,
  fill rules, and later the layout's blocks) are pure domain types in
  `core/domain/report/form_definition.dart`, because `layoutForm` (S06-10)
  and the model (S06-5) are in the domain and the domain imports nothing
  outside it. The parser and its provider are in `core/catalog/`, as the
  practice catalog's are (`catalog.dart` imports domain types the same
  way).
- **Keys** are permanent (D6): never renamed, reused or given a new
  meaning. Section 7 gives the item keys; field keys under them follow
  6.4's example (`checked`, `acres`, `mechanical`, `grubber`,
  `additional`). The handoff lists every key.
- **Kinds and lengths:** `check`, `text` (200 user-perceived
  characters), `longText` (2,000), `choice`. A `choice`'s options have
  keys of their own (Q228: the stored value is the option's key, such as
  `yes` and `no` for Part III, until the architect says otherwise).
- **The package key** (`package.document.<id>`) is not the form's and
  is not in this file (S06-4). (Updated on 2026-12-08 for O68:
  `package.include_form` is gone; every report prints the form.)
- **The two catalog practices with no item** are a list in the file
  (for example `catalogNotOnForm`), so S06-6 AC9 and this story's AC3
  read one list.
- **About** uses the existing data-source rows (`about_screen.dart`,
  `about_texts.dart`); the two credit lines are a D39 credit "built from
  the file and tested with it".
- The 29 one-point fields of the Word file print nothing and get no key.
- `pubspec.yaml` gains `assets/forms/`.

**Handoff (developer, 2026-12-08)**

Built on 2026-12-08, on `afa5e7f`, from S06-17's reader (its list of the
Word file's 476 fields, committed in
`docs/design/data/forms/pwd-888-measured.json`, and the logo it took out
of the Word file). AC1 to AC6, AC8 and AC9 have tests; AC7 is QA's second
reading. No package, schema or generated file changes.

*What changed*

- **The form's file** (`app/assets/forms/pwd_888.json`, new): `format` 1,
  `version` 1, `form` `pwd888`, `number`, `revision`, design 6.4's
  `source` (plus `publisher`, `title` and `code`, which About's row is
  built from) and `logo` entries, `catalogNotOnForm`
  (`forest_management`, `pond_tank_improvements`) and `parts`: 12 parts
  (Parts I to III, Part IV's heading, its seven activities, Part V), 63
  items, 439 field keys (8 of them `choice`s with two options each), every
  box, blank and option with its `wordField` (its place among the Word
  file's fields, 1 to 476). No `layout` yet (S06-17 AC6 writes it).
- **The logo** (`app/assets/forms/pwd_888_logo.png`, new): written by
  `tool/forms/measure_pwd888.py` from the Word file's Data stream, byte
  for byte (3,240 bytes, SHA-256 `cc5d2b…4a0b`, 669 × 669).
- **The types** (`app/lib/core/domain/report/form_definition.dart`, new,
  pure): `FormDefinition`, `FormPart`, `FormItem`, `FormFieldDef`,
  `FormFieldKind` (`check`, `text`, `longText`, `choice`, `unknown`),
  `FormOption`, `FillRule` and `FillRuleName`, `FormSource`, `FormLogo`;
  `formTextMaxLength` 200 and `formLongTextMaxLength` 2,000;
  `allFields`, `allItems`, `fieldByKey`. The field type is `FormFieldDef`,
  not `FormField`, so a screen that imports `material_ui` needs no prefix.
- **The parser** (`app/lib/core/catalog/form_file.dart`, new; `dart:` and
  relative imports only, so `app/tool/generate_form_layout.dart` can use
  it): `parseFormDefinition`, `isWellFormedFormKey`. It refuses another
  `format`, a malformed or repeated key, a choice without options, and a
  missing required entry; it reads an unknown kind (kept as its label), an
  unknown fill rule or a known one whose parameters it can't read (kept by
  name, `known` null: fills nothing), no `logo` (none) and no `layout`
  (it doesn't read `layout` yet; its types come with S06-17 AC6 and
  S06-10).
- **The provider** (`app/lib/core/catalog/form_file_provider.dart`, new):
  `formDefinitionProvider`, `pwd888AssetPath`. It decodes the asset's
  bytes itself, as `referenceLinesProvider` does: `loadString` hands a
  file over 50 KB to another isolate, which never finishes in a widget
  test.
- **About** (`app/lib/core/domain/about_texts.dart`:
  `formSourceRow`, `annualReportFormFailedMessage`;
  `app/lib/features/settings/about_screen.dart`: `_formSources`, and
  `_SourceRow` gains `lines` under the name and `notes` after the links):
  the form's row comes right after the practice catalog's.
- `app/pubspec.yaml`: `assets/forms/`.
- **Tests:** `test/core/catalog/form_file_test.dart` (AC2, 20 tests),
  `test/core/catalog/pwd_888_bundled_test.dart` (AC1, AC3 to AC6, AC9;
  22), `test/features/settings/about_annual_report_form_test.dart` (AC8,
  4), and a group in `test/core/domain/about_texts_test.dart` (AC8, 3).
  Changed for the new row, each change marked "S06-2 AC8":
  `about_screen_test.dart` (a fixture form, `failForm`, the row in the
  ordered list, a taller screen), `about_screen_qa_round10a_test.dart`
  (20 links, not 19; "Retrieved Dec 7, 2026" once) and
  `about_catalog_source_test.dart` (a taller screen, so the whole list is
  still built).

*How each criterion is tested*

- AC1: the header, the source and logo entries (hashes against the
  measured file), the parts and items in order (an explicit list of the
  63 item keys), Part I to III's keys, every own box (`checked`,
  `workLogged`), the 42 "Additional Information" lines (`longText`,
  `workSummary`, carried), the exact set of other fill rules (section 7's
  "The app proposes" as a table in the test), the `carry` rule, the kinds.
  And "TPWD's words": every part and item title, note, group and option
  label is found in the measured file's printed text, and each field's
  label beside its own Word field (its block or the one either side).
- AC2: a small file written in the test: types, full keys, kinds, options,
  every rule's parameters; format 2 refused; an unknown kind and an
  unknown rule read; no logo; no layout, and a layout ignored; nine
  malformed files refused.
- AC3: 439 keys, all `pwd888.…`, well formed, unique (item and part keys
  too); every `catalogKeys` entry in `practices.json` (and every item's
  practices of its part's activity); every catalog practice mapped or in
  `catalogNotOnForm`; 280 boxes and 167 blanks.
- AC4: 447 numbers, none twice, the 29 left exactly the measured file's
  one-point fields; each box and option one of the reader's boxes, each
  blank one of its blanks; in document order.
- AC5: the asset's SHA-256, its PNG header (669 × 669) and size, against
  the entry and the measured file.
- AC6: a scan of `lib/` for `pwd_888_logo`, and the scan itself tested on
  a temporary folder.
- AC8: widget tests on the bundled file (the row's six texts in order, the
  link opens through `openLink`), with no logo entry (no logo words, one
  credit), a failed load (the message), and the row's place.
- AC9: a scan of the checkout from `app/..`, skipping dot folders (`.git`,
  `.dart_tool`, agents' worktrees) and `build`: no `.doc` or `.docx`, and
  no PDF named for the PWD-885 or with its SHA-256. Also checked by hand:
  `git ls-files` lists no `.pdf`, `.doc` or `.docx` file.
- AC7 (manual, QA): to help the second reading, `pwd-888-measured.json`'s
  `blocks` hold the form's printed text in order with each field's number
  in it (`[n]` a box, `{n}` a blank), and its `fields` hold each field's
  printed neighbors and Word's status-bar text for it.

*Probes* (each broke one rule, ran the file that pins it, saw it fail,
and restored it): a `wordField` used twice (1 failing); an uppercase key
(19); a label not in TPWD's words (1); `forest_management` dropped from
`catalogNotOnForm` (1); the logo's hash changed by one digit (2); a box
made `text` (2); an item's own box carried (2); a key repeated (19); the
logo's path written in `lib/` (1); `format` 2 in the parser's fixture
(8); a one-point field's number used for a box (3); a `.doc` file put in
`docs/` (AC9 failed). The measured file's probes are under S06-17.

*Runs*: `flutter analyze` no issues; `dart format --set-exit-if-changed
lib test` no changes; the committed shards in UTC (`dart run
tool/test_shards.dart --shard k --of 3 --run`): shard 1 of 3, 3,503 passed
(6 skipped); shard 2 of 3, 3,390 passed (4 skipped); shard 3 of 3, 3,033
passed (2 skipped); 9,926 in all, none failed. An import reordered in
`about_screen.dart` after shards 1 and 2 had started was covered by
running `test/features/settings/` again (98 passed). The
changed date tests (About's "Retrieved Dec 7, 2026", and the parser's
dates) also pass with `TZ=Australia/Sydney` and `TZ=America/Chicago`.

*Readings*

1. **Wording.** Labels are TPWD's printed words with runs of spaces and
   tabs collapsed to one space; TPWD's own spelling and spacing are kept
   ("Season deferred :", "1 herd/3pasture", "Owner’s Name:" with its curly
   apostrophe). Titles end where the form's own sentence does ("Brush
   Management."), and an instruction printed with an item or part is its
   `note` ("Check grazing system being utilized.").
2. **Two properties the design doesn't name:** `note` (on parts and items)
   and `group` (on fields: TPWD's heading over a set of boxes, such as
   "Seeding Method:", "Type of wildlife watering facility:"). Both are
   optional text; nothing stored depends on them.
3. **Items section 7 doesn't key** (the form's lines that belong to no one
   practice): `predator.bird_control_method` (the cowbird and grackle
   methods), `predator.predator_control_method` (the methods under the
   seven predators and feral hogs), `predator.general` (the predator
   block's one "Additional Information" line) and `certification` (the
   Word file's "Date signed" blank, Word field 473, under the
   certification: `pwd888.certification.date`, no rule, not carried).
   Design 7 says the signature and date are left for ink; S06-8 and S06-9
   should leave this blank empty unless the user types in it. Part I to
   III and V are items of their own part (`part1` …), so their keys are
   section 7's (`pwd888.part1.year`).
4. **Fill rule names** (a wire format of the file; S06-6 implements them):
   Part I `year`, `accounts`, `ownerNames`, `ownerStreet`,
   `ownerCityStateZip`, `ownerPhone`, `propertyName`, `propertyCounty`,
   `propertyAdditionalCounties`; Part II `anyChecked` with `activity`;
   Part V `attachments`; `workLogged` with `catalogKeys` for the food
   plots' "Cool season annual crops:" and "Warm season annual crops:"
   boxes (design 7's "also checks"); `workSummary` with `scope`
   `activity` for `predator.general.additional` (the whole activity's
   work, since that line serves every predator item). "Remote detection
   (i.e., cameras)" is `workLogged` (camera_survey, design 7). Nest boxes
   have no rule (a hint only).
5. **Choices** are the eight Yes and No pairs, in the form's order of
   boxes (the water diversion's "Vegetated:" prints No first). Other sets
   of boxes (types, slopes, patterns, methods) are `check`s: the form
   doesn't say only one may be ticked, and a choice would refuse a second.
6. **`carry`**: Part III, every detail box and blank with no rule, and
   every "Additional Information"; not Part I, Part II, an item's own box,
   what a rule fills (amounts, dates, the food plots' two planting boxes,
   the feeder count), Part V's box or the certification's date.
7. **Kinds:** "Additional Information" and Part V's box are `longText`;
   every other blank is `text`.
8. **The credit lines** (for AC7): TPWD's copyright policy, read again
   on 2026-12-08, gives "Information courtesy Texas Parks and Wildlife
   Department © 2004, (author's name if available)." for wording used
   verbatim and "Artwork courtesy Texas Parks and Wildlife Department ©
   2004, (artist's name if available)." for artwork, the year being the
   example's; the file uses 2008, the form's revision (07/08). The policy
   doesn't mention logos.
9. `source.retrieved` stays 2026-12-07 (design 6.4); the file fetched on
   2026-12-08 is byte for byte the same.

*For QA*: the Word file's status-bar texts (in the measured file) are
TPWD's, not the printed form; one of them (Word field 24) still says
"Part VIII" (the plan form's numbering). They are not used for any label.

*Every key* (each line is an item, `pwd888.<item>.<field>`; a detail's
key adds its own segment, `[…]`; a choice's options are in `(…)`):

- `part1`: year, account_number, owner_name, mailing_address, city_state_zip, phone, tract_name, majority_county, additional_counties
- `part2`: habitat_control, erosion_control, predator_control, census, supplemental_water, supplemental_food, supplemental_shelter
- `part3`: member (yes/no), association_name
- `habitat.grazing_management`: checked, one_herd_three_pastures, one_herd_four_pastures, one_herd_multiple_pastures, hilf, short_duration, other [describe], additional
- `habitat.prescribed_burning`: checked, acres, burn_date, additional
- `habitat.range_enhancement`: checked, acres, date, broadcast, drilled, native_hay, mixture, fertilized (yes/no), weed_control (yes/no), additional
- `habitat.brush_management`: checked, acres, mechanical [grubber, chain, roller_chopper, rhome_disc, brush_hog, dozer, hand_cutting, hydraulic_shears, other [describe]], chemical [kind, rate], design [block, mosaic, strips [width, length]], additional
- `habitat.fence_modification`: checked, pronghorn, bighorn_sheep, fold_up_bottom [gap_width], replace_sections [gap_width, miles], replace_entire [miles], additional
- `habitat.riparian_management`: checked, fencing [complete, partial], deferment [complete, partial, season], vegetation [trees [species], shrubs [species], herbaceous [species]], additional
- `habitat.wetland_enhancement`: checked, seasonal_water, permanent_water, moist_soil, other [describe], additional
- `habitat.species_of_concern`: checked, fencing, firebreaks, prescribed_burning, nest_parasites, habitat_manipulation, ungulate_control, other [describe], additional
- `habitat.prescribed_control`: checked, vegetation, animals, species_controlled [species], method [describe], additional
- `habitat.wildlife_restoration`: checked, habitat, wildlife, target_species [species], method [describe], additional
- `erosion.pond_construction`: checked, surface_acres, cubic_yards, dam_length, date, additional
- `erosion.gully_shaping`: checked, total_acres, acres_annually, seeding_mix, date, additional
- `erosion.revegetation`: checked, native_hay_bales, fencing, filter_strips, upland_buffer, rip_rap, stream_crossings, other [describe], date, additional
- `erosion.critical_areas`: checked, windbreak, shrub_mottes, plant_diversity, wildlife_habitat, no_till, crp_cover, additional
- `erosion.dike_levee`: checked, reshaping, revegetating, water_control, fencing, additional
- `erosion.water_diversion`: checked, channel, ridge, level, graded, length, vegetated (no/yes), native [species], crop [kind], additional
- `predator.fire_ants`, `predator.cowbirds`, `predator.grackle_starling_sparrow`: checked
- `predator.bird_control_method`: trapping, shooting, baiting, scare_tactics [describe]
- `predator.coyotes`, `predator.feral_hogs`, `predator.raccoon`, `predator.skunk`, `predator.bobcat`, `predator.mountain_lion`, `predator.rat_snakes`, `predator.feral_cats_dogs`: checked
- `predator.predator_control_method`: trapping, shooting, m44, poison_collars, other [describe]
- `predator.general`: additional
- `water.marsh_wetland`: checked, greentree_reservoirs, roost_pond, flooded_crops, artificial_wetlands, marsh_restoration, prairie_pothole, moist_soil_units, date, additional
- `water.watering_facilities`: checked, new_well [depth, gallons_per_minute], windmill, pump, pipeline [size, length], modification [fencing, overflow, trough, pipeline], distance, pvc_pipe [number], drum [number], small_game_guzzler [number], pipe_dripper [number], plastic_container [number], bowl_trough [number], big_game_guzzler [number], umbrella_guzzler [number], flying_saucer_guzzler [number], ranch_specialties_guzzler [number], other [describe], additional
- `water.spring_development`: checked, fencing, diversion, brush_removal, clean_out, other [describe], additional
- `food.grazing_management`, `food.prescribed_burning`, `food.range_enhancement`: checked
- `food.food_plots`: checked, size, fenced (yes/no), irrigated (yes/no), cool_season [crops], warm_season [crops], annual_native [plants], perennial_native [plants], additional
- `food.feeders_minerals`: checked, supplementation, harvesting, species, feed_type, mineral_type, feeder_type, feeders, mineral_dispensing, mineral_locations, year_round (yes/no), when, additional
- `food.tame_pasture`: checked, overseeding, disturbance, no_till, additional
- `food.transition_management`: checked, overseed, clover, peas, vetch, other [describe], additional
- `shelter.nest_boxes`: checked, target_species, cavity [number], bat_boxes [number], raptor_poles [number], additional
- `shelter.brush_piles`: checked, type [slash, brush_piles], per_acre, additional
- `shelter.fence_line`: checked, length, initial_establishment (yes/no), trees, shrubs, forbs, grasses, additional
- `shelter.hay_meadow`: checked, acres, roadside, terraces, field_borders, shelterbelts, crp_lands, annual, perennial, mixture, deferred_mowing [period], mowing [acres], no_till, additional
- `shelter.half_cutting`: checked, acreage, half_cuts, additional
- `shelter.woody_plant`: checked, block, mosaic, strips [width], acreage, spacing, species, additional
- `shelter.snags`: checked, species, size, per_acre, additional
- `census.spotlight`: checked, species, route_length, visibility, date_a, date_b, date_c, additional
- `census.incidental`: checked, species, feeders, food_plots, blinds, vehicle, other [describe], dates, additional
- `census.stand_counts`: checked, stands, dates, additional
- `census.aerial`: checked, species, helicopter, fixed_wing, total, half, other [percent], additional
- `census.track_counts`: checked, predators, furbearers, deer, other [describe], additional
- `census.daylight_counts`: checked, deer, turkey, dove, quail, other [describe], additional
- `census.harvest_data`: checked, deer, game_birds, age, weight, sex, antler_data, harvest_date, additional
- `census.browse_surveys`: checked, additional
- `census.protected_species`, `census.nongame`: checked, species, method_dates, additional
- `census.miscellaneous`: checked, species, remote_detection, hahn_line, roost, booming_ground, time_area, songbird, quail_call, point_counts, small_mammal_traps, drift_fences, bat_departures, dove_call, chachalaca, turkey_hen, waterfowl, alligator, other [describe], additional
- `part5`: attachments
- `certification`: date

**QA (round 1, 2026-12-08, on `0816c4b`)**

Done. AC1 to AC9 pass (`docs/qa/sprint-06-report.md`, "Round 1"); no
defects. AC7, QA's second reading: all 468 titles, notes, groups, labels
and option labels of `parts` are in LibreOffice's text of TPWD's Word
file (fetched 2026-12-08, the same SHA-256), in order; TPWD's words not
in `parts` are the title lines, "Signature" and TPWD's notice (all
`layout`'s) and the doubled "1." of the habitat heading (S06-17's reading
5, for Q226). The credit lines match TPWD's copyright policy, read the
same day. The handoff's key list is the file's, key for key. QA added 3
tests in `pwd_888_bundled_test.dart`: version 1's 439 keys and kinds,
written out once in `test/support/forms/pwd_888_keys_v1.txt`, so a key
can only be added (D6); and a scan of the checkout by content and hash,
which catches TPWD's Word file under any name (the name scan doesn't).
Readings 1 to 9 agreed or confirmed. Observation 4 asks whether S06-8
and S06-9 offer `pwd888.certification.date` (design 7 leaves it for ink);
observation 5 asks the architect to list the file's new property and
rule names in design 6.4 and 6.6.

### S06-3 One list of columns, and the CSV's text

Status: Done (QA Sprint 6 round 1)
Traces: RPT-4, SYN-8 (Next: the list it will write), D2, D6, D54; design 6.9

Pure Dart in `core/domain/report/`.

**Acceptance criteria**

1. Given the entries' column list, version 1, then it has design 6.9's
   23 columns with their headers, types and order; a test holds the
   version 1 list as a prefix of the current one, so a column can only be
   added at the end and a rename, move or removal fails. [unit]
2. Given entries, then each column's value is right for: a one-day entry
   (end date equals the start) and a ranged one; each plan status
   ("Planned", "Retired", "Outside plan years", "Unplanned"); no amount
   (amount and unit blank); cost in cents (12345 is "123.45", 5 is
   "0.05", none is blank); several features (names joined with "; ", in
   name order); "Logged on site" yes, no and not recorded (blank); a late
   entry ("Yes"); no plan version (blank); and instants in UTC with
   milliseconds and `Z`. [unit]
3. Given rows, when the CSV text is written, then it starts with the
   UTF-8 byte order mark, ends lines with CRLF, quotes a cell holding a
   comma, a quote, a line break or a leading or trailing space and
   doubles its quotes, writes numbers with "." and no thousands separator
   and no unit, dates as `YYYY-MM-DD` and yes or no as "Yes" or "No";
   given no rows, it is the byte order mark, the header and CRLF. [unit]
4. Given a text cell starting with `=`, `+`, `-`, `@`, a tab or a
   carriage return, then it gets an apostrophe in front; given a negative
   longitude, a date or an instant, then it doesn't. [unit]
5. Given entries in any order, then the rows are ordered by start date,
   then when logged (`created_at`), then id. [unit]

**Notes for the developer**

- **The input** is one plain value per entry (for example
  `ExportedEntry`) holding what the columns need: dates, activity,
  practice text, plan status, amount and unit, hours, cost in cents,
  performed by, feature names, logged on site (yes, no or unknown), the
  logged position and accuracy, notes, photo and document counts, late,
  plan version number, created and updated instants, id. S06-5 builds
  these from rows; this story needs no other story.
- **Numbers:** an amount or hours in its shortest form ("12.5", not
  "12.50"); cost always two decimals.
- **The guard is the CSV writer's alone** (D54); the column list holds
  raw values, so the Sheet (SYN-8) can write them as they are.
- "Who logged it" is not a column yet (added at the end with USR-4).

**Handoff (developer)**

Built on 2026-12-08, on `afa5e7f` with S06-1 beside it. Pure Dart in
`lib/core/domain/report/` (new folder); no screen, no package.

*What changed* (paths under `app/`)

- `lib/core/domain/report/entry_columns.dart` (new): `ColumnType` (text,
  number, date, instant, yesNo), `ExportColumn<T>` (permanent header, type,
  raw value function, and `fractionDigits` for a number always written
  with fixed decimals), `ExportPlanStatus` ("Planned", "Retired",
  "Outside plan years", "Unplanned"), `ExportedEntry` (the plain input
  S06-5 will build), `entryColumns` (design 6.9's 23, unmodifiable),
  `compareFeatureNameText` and `sortExportedEntries` (start date, then
  `createdAt`, then id).
- `lib/core/domain/report/csv_text.dart` (new): `csvText` and `csvBytes`
  (UTF-8), `csvCell` (a raw value to its cell by type; a value of the wrong
  type is an `ArgumentError`), `guardCsvText`, `csvField` (RFC 4180),
  `csvNumber`, `csvDate`, `csvInstant`, and the constants
  `csvByteOrderMark`, `csvLineEnd`, `csvFormulaStarts`.

*Tests* (`app/test/core/domain/report/`)

| AC | Where |
| --- | --- |
| 1 | `entry_columns_test.dart`: the 23 headers and types in order, cost alone with two fixed decimals; a written-out version 1 list held as a prefix of the current one, shown to pass for a column added at the end and to fail for a rename, a move, a removal, a new type and an insert; the list can't change at run time |
| 2 | `entry_columns_test.dart`: one-day and ranged dates; each plan status; activity label, practice text, unit name; no amount (amount and unit blank); cents to dollars (12345, 5, 0, none); features joined with "; " in name order ignoring case; "Logged on site" yes, no, blank, with the position as stored; late; no plan version; instants |
| 3 | `csv_text_test.dart`: BOM bytes `EF BB BF`, CRLF only, a whole row written out, the header alone for no rows; quoting of commas, quotes (doubled), LF, CRLF, leading and trailing spaces and a trailing tab, and no quoting for others; numbers shortest with no exponent, cost `123.45`, `0.05`, `0.00`, `1000000.00`; dates, instants (microseconds dropped, local moments in UTC), "Yes", "No", empty cells |
| 4 | `csv_text_test.dart`: `=`, `+`, `-`, `@`, tab, carriage return each guarded (quoted where needed), in the notes, the practice, the performer and the features; a negative longitude, the dates and the instants unguarded; the raw value of a text column unguarded |
| 5 | `entry_columns_test.dart`: five entries in three orders sort by start date, then logged, then id; the list given is unchanged |

*Runs*: as S06-1's handoff (the same tree): `flutter analyze` no issues;
format 0 changed; shards in UTC 1 +3257 ~1, 2 +3307 ~3, 3 +3364 ~8;
`TZ=Australia/Sydney flutter test test/core/domain/report` +22.

*Probes* (each broken alone, run in `TZ=Australia/Sydney`, restored):
P1 a header renamed (5 failed); P2 no byte order mark (2); P3 LF line
ends (4); P4 no guard (1); P5 the guard on number cells (2); P6 edge
spaces not quoted (2); P7 rows by id before when logged (1); P8 a unit
kept with no amount (2); P9 the cost in shortest form (2); P10 quotes not
doubled (2); P11 an instant written in local time (1); P12 a column
removed (7).

*Readings for QA*

- The cost's raw value is dollars as a `double` (cents / 100), written
  with two decimals; exact for any cost the app can store.
- A cell is quoted for a tab at either end as well as a space; quoting
  more never changes what a spreadsheet reads.
- Numbers never use an exponent: `1e21` is written out in full and
  `0.0000001` as such.
- Dates are written from the value's own year, month and day (work dates
  are UTC midnight, D2); instants are converted to UTC.
- Feature names sort ignoring case, then exactly, as
  `compareFeatureNames` does (without ids, which the input doesn't carry).

**QA (round 1, 2026-12-08, on `0816c4b`)**

Done. AC1 to AC5 pass (`docs/qa/sprint-06-report.md`, "Round 1"); no
defects. QA added 6 tests in `csv_text_test.dart` and
`entry_columns_test.dart`: 21 hostile rows read back by an RFC 4180
reader written apart from the writer (23 cells a row, each text cell its
guarded raw value), the cost exact for every cent to 20,000 dollars and
near the app's largest cost, a local instant near midnight written in UTC
(also run in `TZ=Australia/Sydney`), zero and negative numbers, and the
order across a year end. Readings 1 to 5 agreed or confirmed. Observation
6: the Activity cells are the screens' labels ("Census counts"), pinned
by an "(as built)" test; the analyst decides whether they are permanent
like the headers. Observation 7, for S06-7's tests: Dart's `utf8.decode`
drops the byte order mark, so compare the file's bytes.

### S06-4 Answers: writing them, and starting from last year

Status: Done (QA Sprint 6 round 3: D06-1 fixed; AC1 to AC7 pass)
Traces: RPT-9, RPT-10, NFR-14, NFR-15, D5, D11, D27, D41, D45, D50 (as amended, Q232), D55, Q228; design 6.2, 6.4, 6.6, 6.10

**Acceptance criteria**

1. Given a field with no row, when an answer is written, then a row with
   `reportAnswerId`'s id is made through the write path (D5); when the
   same value is written again, then nothing changes (no new
   `updated_at`, no `changes` row); when "Use the app's value" is
   written, then `value` becomes null and the row stays. [unit]
2. Given the answer validations (one domain function, called by the
   editor and by the repository, D11), then each of these is refused as
   `WriteRefused` with the reason `invalid`, writing nothing: a `text`
   answer over 200 and a `longText` answer over 2,000 user-perceived
   characters (an emoji counts one); a `check` value other than `yes` or
   `no` (empty included: a check's "blank on purpose" is `no`); a
   `choice` value that is neither the key of one of its options, as the
   form's file spells it, nor empty; a key that isn't well formed; an
   `item_for` answer (`pwd888.item_for.<catalogKey>.<itemKey>`) whose
   value isn't `yes` or `no`, or whose `<itemKey>` is no item of this
   build's form, or whose item's `catalogKeys` doesn't hold
   `<catalogKey>`; and a year after today's. Each of these is accepted:
   an empty `text` or `longText` (blank on purpose); an empty `choice`
   (neither box, on purpose); `yes` or `no` for
   `package.document.<id>`; and `yes` or `no` for an `item_for` key
   whose item lists its catalog key (for example
   `pwd888.item_for.riparian_wetland_management.habitat.riparian_management`).
   (Updated on 2026-12-08 for O68: `package.include_form` is gone.
   Updated on 2026-12-08 for Q228, answered: a `choice` may be empty,
   and `item_for` is one answer for each candidate item, holding `yes`
   or `no`; it replaces `pwd888.item_for.<catalogKey>` holding an
   item's key.) [unit]
3. Given an editor's save of several fields, then only the fields whose
   values differ from what the editor opened with are written (D41); a
   field another write changed meanwhile and the editor didn't touch
   keeps that write's value. [unit]
4. Given an answer with `copied_from_year`, when it is edited, or kept
   ("Keep"), then `copied_from_year` becomes null in the same write.
   [unit]
5. Given earlier years with answers, when "Start from last year" runs
   for a year, then it takes the latest earlier year with any live,
   non-null answer; copies only fields this build knows that are marked
   `carry`, the package's choices of documents
   (`package.document.<id>`) and the `item_for` answers, `yes` and `no`
   alike, whose item this build's form has and lists that catalog key,
   each with a non-null value, into keys that have no row or a null
   value (an empty answer is kept); marks each copy with the year it
   came from; runs in one transaction; copies nothing of Part I, Part
   II, an item's own box, amounts, dates or `pwd888.certification.date`;
   and run twice, or on two databases from the same rows, gives the same
   rows. An answer with a key this build doesn't know, or an `item_for`
   answer whose pair this build's form doesn't have, is neither copied
   nor changed. (Updated on 2026-12-08 for Q228: the `item_for`
   answers; design 6.6, "What copies forward".) **The year it takes**
   (updated on 2026-12-10: QA's round 4, observation 15) is the latest
   earlier year with an answer this list copies: a live, non-null
   answer that reads as one, of a `carry` field, a package choice or an
   `item_for` pair this build's form has. A later year whose answers
   don't copy (Part I's phone alone, say) is passed over, so "Start from
   2025's answers" never offers a year that copies nothing; with no such
   year there is no earlier year (null). Which rows this year already
   has doesn't change the year. Built with S06-9's next fix
   (`latestEarlierYear` in `report_service.dart`, and S06-4's test "a
   latest year with nothing that carries copies 0", which now passes
   over that year to the one before). [unit]
6. Given an answer whose `value` changes, then the change is kept in
   `changes` with the earlier value (history on `value`). [unit]
7. Given a form file with a part or an item whose key is `item_for` or
   starts with `item_for`, or with a part key used twice, when the
   parser (`core/catalog/form_file.dart`) reads it, then it refuses the
   file, as it refuses a repeated field key; and given the bundled
   catalog (`practices.json`), then no practice key has a dot, so
   `pwd888.item_for.<catalogKey>.<itemKey>` reads only one way. (New on
   2026-12-08: design 6.4, "Answers that aren't the form's fields"; the
   repeated part key is QA's round 1, observation 8.) [unit]

**Notes for the developer**

- **Files:** `core/domain/report/answer_rules.dart` (the validations,
  well-formed keys, and the package key `package.document.<id>` with its
  values and `carry`: it carries, design 6.6),
  `repositories/report_answer_repository.dart`
  (writes), `core/data/report_service.dart` (`startFromYear`: the copy).
- "The latest earlier year" means the latest year before this one with
  any live answer that reads as one (AC5; design 6.6), whether or not
  any of it carries: a year whose answers don't carry is still taken,
  and nothing is copied (S06-9's "No answers to copy from 2025."). The
  screen's text names it (S06-9: "Start from 2025's answers"). (Updated
  on 2026-12-08: QA's round 2, observation 9; as built.) **Replaced on
  2026-12-10** (QA's round 4, observation 15): "the latest earlier
  year" is the latest year before this one with an answer AC5 copies;
  a year whose answers don't carry is passed over (AC5, "The year it
  takes"). Design 6.6's "the latest earlier year that has any" is read
  as "any answer to copy" ("Gaps and readings of the design", 20).
- A year earlier than any plan is never offered by the screen; the
  repository only refuses a future year.
- **Q228, answered by the architect on 2026-12-08** (design 6.2, "What
  a value holds"; 6.6). (a) A `choice` stores the key of one of its
  options exactly as the form's file spells it (`yes` or `no` for all
  eight of the PWD-888's), or empty for "neither box, on purpose". (b)
  A practice with several candidate items has one answer for each
  candidate, `pwd888.item_for.<catalogKey>.<itemKey>`, holding `yes` or
  `no` as a check does, marked `carry`. `no` is "not here, on purpose";
  `no` and no answer read the same (S06-6 AC6). This replaces the
  earlier assumption (`pwd888.item_for.<catalogKey>` holding an item's
  key): the key gains the item, and the value becomes a check's. The
  `item_for` key shape, its values and its `carry` are constants in
  `answer_rules.dart`, beside the package key; the validation takes the
  form's definition as a plain value to check the item and its
  `catalogKeys`. Both values become a wire format when v0.6.0 ships
  (D6). D50's amendment records them, and the owner's acceptance of it
  is Q232; build on it meanwhile. (Updated on 2026-12-08.)
- **`core/catalog/form_file.dart`** is changed by S06-10 too (Developer
  2, the layout's types): the two developers agree the order, and
  whoever lands second rebases. (Added on 2026-12-08.)
- A row with an `item_for` key or a `choice` value this build would
  refuse that arrives from another phone is kept and read as no answer
  (D16); only this phone's writes are validated (D11).
- Changes that arrive from another phone skip validations (D11).
- **No `package.include_form`** (O68): every report prints the form, so
  the package has no switch and no answer for it, and no build writes
  that key. (Updated on 2026-12-08 for O68.)

**Handoff (developer, 2026-12-08)**

Built on `d581a4d` (S06-1 to S06-3 `Done`). **Q228 as the architect
answered it:** built to `docs/design/reports.md` at `76e82ff`, 6.2 ("What
a value holds"), 6.4 ("The file's names, format 1"), 6.6 (`item_for`) and
section 9 ("Changes proposed on 2026-12-08"), not to this story's text
above, which the analyst is updating: a `choice` may also be empty
(neither box, on purpose), and the item for a practice is one answer per
candidate, `pwd888.item_for.<catalogKey>.<itemKey>`, `yes` or `no`. The
owner hasn't yet accepted D50's amendment (Q232); if the answer is no,
only `answer_rules.dart`'s constants, `itemForSegment` and their tests
change. No screen, no text, no package, no schema change (v6 as S06-1
left it; nothing new is stored). Developer 2's files (`tool/forms/`,
`tool/generate_form_layout.dart`, `pwd_888.json`) are untouched; I
changed `core/catalog/form_file.dart` now, as asked, ahead of S06-10.

*What changed* (paths under `app/`)

- `lib/core/domain/report/answer_rules.dart` (new, pure): the stored
  constants `answerYes`, `answerNo` (`checkAnswerValues`),
  `choiceNeither` (`''`), `packageKeySegment`, `packageDocumentKeyPrefix`
  with `packageDocumentKey(id)` / `packageDocumentIdOf(key)`,
  `itemForKey(form, catalogKey, itemKey)` and `itemForPartsOf(form, key)`
  (the third segment is the catalog key, the rest the item's key), and
  `candidateItems(form, catalogKey)` (the items listing a catalog key,
  when two or more do; for S06-6). `AnswerSpec` (kind, values a box or
  choice can hold, `carry`, `maxLength`) and `answerSpec(form, key)` for
  the three kinds of key: a form field (from the file; a `choice` holds
  an option's key or `''`), `package.document.<id>` (`yes`/`no`,
  carried) and `pwd888.item_for.<catalogKey>.<itemKey>` (`yes`/`no`,
  carried, only for an item the form has whose `catalogKeys` lists the
  catalog key). The one validation, D11:
  `answerProblem(form, key:, value:, year:, today:)` giving an
  `AnswerProblem` (`malformedKey`, `unknownKey`, `futureYear`, `tooLong`,
  `notAValue`) or null; `answerValueProblem`, `cleanAnswer` (a blank's
  text trimmed) and `readsAsAnswer` (tolerant reading, D16, D50).
- `lib/core/data/repositories/report_answer_repository.dart`: the writes.
  `writeAnswer` (one field; null is "Use the app's value"), `saveAnswers`
  (an editor's save with `opened` and `values`, D41: only what differs
  from what it opened with, validated first, one transaction),
  `keepAnswer` ("Keep": clears `copied_from_year`, value unchanged) and
  `putAnswer` (the write below validation, for the service's copy). Every
  write goes through `RowWriter` with `reportAnswerId`'s id; a refusal is
  `WriteRefused(invalid)`, a missing or deleted property
  `WriteRefused(gone)`, writing nothing.
- `lib/core/data/report_service.dart` (new): `ReportService` with
  `latestEarlierYear(form, propertyId, year)` (what "Start from 2025's
  answers" names, S06-9) and `startFromYear(form, propertyId, year)`
  returning `CopiedAnswers` (`fromYear`, `copied`; null when there is no
  earlier year), in one transaction.
- `lib/core/data/providers.dart`: `reportAnswerRepositoryProvider`,
  `reportServiceProvider`.
- `lib/core/domain/report/form_definition.dart`: `isWellFormedFormKey`
  moved here from `core/catalog/form_file.dart`, so the domain's
  validation can use it (the domain imports nothing from `core/catalog/`);
  `form_file.dart` uses it and re-exports it, so its callers and tests
  are unchanged. The rule itself is the same. Also `itemForSegment`
  (`item_for`) and `isReservedFormKey`, here so the parser keeps its
  dart:-and-relative imports.
- `lib/core/catalog/form_file.dart`: the parser refuses a part or item
  key that is, or starts with, `item_for` ("reserved"), design 6.4.

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `core/data/report_answer_repository_test.dart`, group "S06-4: writing answers": the first answer makes the row with `reportAnswerId`'s id through the write path (stamped, no history for the insert); the same value again (and the same text with spaces around it) leaves the row and `changes` as they were; "Use the app's value" keeps the row with null, and writes nothing with no row; stored trimmed, the empty text kept; a value brings back a deleted row, null doesn't |
| 2 | `core/domain/report/answer_rules_test.dart` (group "S06-4 AC2", 16 tests: 200 and 2,000 at and over the limit, in emoji, ZWJ sequences and "É"; spaces not counted; empty accepted; `yes`/`no` exactly, never trimmed; a choice's option keys on the bundled form and on a form with `low`/`high`; nine malformed keys; unknown keys and an unknown kind; the future year; null for every known key; `package.document.<id>`, and `package.include_form` unknown; an empty choice taken, `' '` and an empty check refused (Q228 (a)); `pwd888.item_for.<catalogKey>.<itemKey>` takes `yes`/`no` for every candidate of the three shared practices, refused for no such item, an item not listing the catalog key, a key of the wrong shape or another form's segment (Q228 (b))); and the repository's group "S06-4 AC2: refused as WriteRefused(invalid), writing nothing" (10 tests, each checking no row and no `changes` row; the year judged on the local date at 00:30 on Jan 1, 2027; one bad field refuses the whole save; a deleted property is `gone`; an empty choice stored apart from null; `item_for` written and refused) |
| 3 | `report_answer_repository_test.dart`: only differing fields are written (an unchanged one keeps its row and stamps); a field another write changed meanwhile keeps that write's value; a field changed back, or only by spaces, isn't written |
| 4 | `report_answer_repository_test.dart`, group "S06-4 AC4" (6): editing (alone or in a save) and "Use the app's value" clear the mark in the same write, one stamp; "Keep" clears it with no history of the value, and twice changes nothing; writing the copied value itself is a "Keep"; "Keep" with no row writes nothing and is refused for an unknown key or a future year. Also `report_service_test.dart`'s last S06-4 test (a copy edited) |
| 5 | `core/data/report_service_test.dart`, group "S06-4 AC5" (12): what carries and what doesn't (Part I, Part II, an item's own box, an amount, a date) with `package.document.<id>` and `item_for` answers (`yes` and `no`) carried, and one whose pair the form doesn't have left; the latest earlier year with any live, non-null answer, skipping deleted, null, unknown-key and impossible-value rows; a latest year with nothing that carries copies 0; no earlier year gives null; into no row, a null value or a deleted row only (an answer and the empty answer kept); a copied empty answer and an empty choice; an unknown key neither copied nor changed (rows byte for byte); impossible values not copied; run twice gives the same rows and no `changes`; two databases from the same rows give the same rows; one transaction (a failing write partway leaves nothing); future year `invalid`, deleted property `gone`. `answer_rules_test.dart` "S06-4 AC5" (2): no field of Part I or II, no item's own box and no field with a fill rule but `workSummary` carries on the bundled form; what reads as an answer |
| 6 | `report_answer_repository_test.dart`, "S06-4 AC6": four changes of a value, each in `changes` with the earlier value (as JSON), the table and the property |

`core/data/write/wire_names_test.dart` (observation 3, reading 3): a
new list `answerKeyForms` (`package.document.<documentId>`,
`pwd888.item_for.<catalogKey>.<itemKey>`), `emptyChoiceValue` (`''`),
and a test holding `answerYes`, `answerNo`, `checkAnswerValues`,
`choiceNeither`, `packageDocumentKey`, `itemForKey`, `packageKeySegment`
and `itemForSegment` to them and to `openTextValues`.

Section 9's new criterion: `core/catalog/form_file_test.dart`, group
"S06-4: item_for is reserved" (7: `item_for`, `item_for.habitat` and
`item_former` refused as a part key and as an item key; `item_for` later
in a key, or as a field's key, read); `core/catalog/catalog_test.dart`,
"S06-4 …: no catalog key in practices.json has a dot" (read from the
file, not through the parser).

*Runs* (the tree with S06-4 and S06-5 together, after the Q228 change):
`flutter analyze` no issues; `dart format --set-exit-if-changed lib test`
0 changed; the committed shards, from `app/`, `dart run
tool/test_shards.dart --shard k --of 3 --run`: shard 1 +3523 ~1, shard 2
+3273 ~1, shard 3 +3306 ~10, all passed. `TZ=Australia/Sydney flutter
test test/core/domain/report test/core/data/report_answer_repository_test.dart
test/core/data/report_service_test.dart test/core/app/report_providers_test.dart
test/core/data/write/wire_names_test.dart test/core/catalog/form_file_test.dart
test/core/catalog/catalog_test.dart`: +176, all passed (the same files
also passed in `America/Chicago` and `Pacific/Kiritimati` before the
Q228 change).

*Probes* (each broken alone, then restored): `startFromYear` without its
transaction (AC5's transaction test fails).

*Readings, for QA, the analyst and the architect*

1. **Q228, as answered at `76e82ff`** (Q232 pending): a choice's values
   are its option keys then `''` (`_fieldSpec`'s `choice` case), and an
   `item_for` answer is valid for any item the form has whose
   `catalogKeys` lists the catalog key, as 6.6 and 6.10 state it. So a
   pair whose practice the form lists in one item only
   (`brush_management` with `habitat.brush_management`) is accepted too;
   the screen (S06-9) only offers candidates of practices in several
   items. **For the architect:** say if such a pair should be refused.
   `predator_management` and `predator_control_pre_fawning` are listed by
   all seven predator items, so they have seven candidates each.
2. **"The latest earlier year"** follows AC5's words: the latest year
   with any live answer that reads as an answer. The developer note says
   "with an answer to copy"; the two differ when the latest year has only
   answers that don't carry (Part I overrides, say): AC5's reading takes
   that year and copies nothing (S06-9's "No answers to copy from
   2025."), the note's would skip to an older year. **For the analyst:**
   say which is meant; it is one query in `latestEarlierYear`.
3. **A key this build doesn't know is refused** (`unknownKey`, reason
   `invalid`), not only a malformed one: writing it would rewrite a row
   this build can only keep (D16, the registry's rule). The same for a
   field of a kind this build doesn't know.
4. **A blank's answer is stored trimmed**, and its length is counted
   trimmed, as `maxLengthError` counts it; a check or choice value is
   taken exactly (`" yes"` is refused).
5. **Writing an answer clears the copy mark** in the same write, even
   when the value is the copied one: it is then a person's answer, the
   same as "Keep".
6. **Reading tolerantly includes length:** a stored text over its limit
   (only another phone or a backup could leave one) reads as no answer
   and is neither copied nor counted as the year's answer. S06-6 may want
   to show it; it is kept as stored either way.
7. **Observation 4:** `pwd888.certification.date` is treated like any
   other `text` field (200 characters, not carried, no rule). **For the
   analyst** (with S06-8 and S06-9): whether the review offers it at all.
8. **A refused property** (missing or deleted) is `WriteRefused(gone)`,
   as `place_writes.dart` does; `startFromYear` checks the year before
   anything else, then the property, inside its transaction.

**QA note (2026-12-08, round 2, on `d72a886`)**

`Failed QA`: AC1 to AC6 pass; **AC7 fails (D06-1, minor)**: the parser
reads a form file with a part key used twice (it checks field keys for
repeats, and part and item keys only for their form and `item_for`). QA's
failing test, skipped with the ID: `QA S06-4 AC7 (round 2, D06-1): …` in
`app/test/core/catalog/form_file_qa_test.dart`; drop its `skip` with the
fix. `form_file.dart` is shared with S06-10. Q228 is built as answered,
the wire names are pinned, and the validation is one domain function the
repository calls (D11). QA's view of the readings: 2 ("latest earlier
year") keep as built, observation 9 for the note's wording; 7
(`certification.date`) fits; 1 (one-item `item_for` pairs) observation
10, for the architect. Details: `docs/qa/sprint-06-report.md`, round 2.

**Next (2026-12-08):** Developer 2 fixes D06-1 in
`core/catalog/form_file.dart` (a repeated part key refused in `part()`,
as a repeated field key is) and drops the `skip` on QA's test; QA then
retests AC7. Nothing else in S06-4 changes. (Updated on 2026-12-08:
QA's round 2.)

**Fixed D06-1 (Developer 2, 2026-12-08, on `619e021`):** `_Parser.part()`
in `app/lib/core/catalog/form_file.dart` keeps the part keys it has read
and throws `FormatException('Part key <key> is repeated')` for one used
twice, as `field()` does for a repeated field key. QA's test `QA S06-4
AC7 (round 2, D06-1): …` (`app/test/core/catalog/form_file_qa_test.dart`)
has its `skip` removed; it failed with the fix reverted and passes with
it. Item keys are not checked for repeats (AC7 asks for part keys; a
repeated item with fields is already refused through its field keys).
Status left for QA.

**Q233 closed (updated on 2026-12-10: the architect's round 3, design
6.6).** "No change": an `item_for` pair whose practice the form lists
in one item only is accepted and carried, and never read (S06-6 AC6
holds the reading). No code changes in S06-4. In its next round, QA
renames its test "QA S06-4 AC5 (round 2, as built, observation 10) …"
in `app/test/core/data/report_service_test.dart`, taking "(as built)"
out of its name (T3); that is QA's edit, not the developer's. The
developer's test "S06-4 AC2, Q228 (b): an item_for answer is refused …"
stands, with its line "An item that is the practice's only one is a
pair the form has".

### S06-5 The year's report: the model

Status: Done (AC1 to AC9 QA Sprint 6 round 2; AC10 QA Sprint 6 round 3)
Traces: RPT-1, RPT-2 (as O64 changes it), RPT-5, LOG-8, LOG-14, PHO-4, PHO-5, PHO-10, D2, D7, D12, D37, D51, D52; design 6.5, 6.7

Pure Dart in `core/domain/report/`, and one read in `ReportService`.

**Acceptance criteria**

1. Given `buildYearReport(inputs, year:, today:)`, then it reads no
   clock or time zone (the domain's import test covers
   `core/domain/report/`), and the same inputs give an equal report.
   [unit]
2. Given a property's rows, when `ReportService` reads `ReportInputs`
   for a year, then it reads in one transaction the property, its live
   owners and accounts, its counties' names, the saved plan versions and
   practices, the year's live entries with their features, photos and
   documents, the done marks, the year's features and boundary (D37), the
   year's answers, the form and the catalog. [unit]
3. Given inputs, then the cover's facts are the property's name, its
   majority and additional counties, its accounts (each with its county),
   total acres, owners, the year, the plan version that counts for the
   year (`versionForYear`) and every version in effect during the year
   (by its dates alone, AC10), and the date built (today, passed in).
   [unit]
4. Given inputs, then the summary equals `buildYearDashboard` for the
   same inputs: the 3-of-7 result, each activity's practices planned
   against done, and retired practices as Home shows them. [unit]
5. Given entries, then "Work by activity" has each live entry of the year
   once, under counted, retired, outside the plan's years or unplanned
   (`classifyEntries`), with its features, "Logged on site" read from the
   boundary on the entry's date, "Entered late" (`isLate`) and its photos;
   and the CSV's values (S06-3) are built from the same entries, so the
   PDF and the CSV agree. [unit]
6. Given photos, then the appendix has exactly those with "Include in
   report" on that belong to the year (an entry's by the entry's year, a
   feature's by the year it was taken), and a photo this phone doesn't
   hold is marked missing. [unit]
7. Given documents, then an entry's documents are in unless answered `no`
   for the year, the property's own documents are out unless answered
   `yes` (`package.document.<id>`), and each is marked as a page (an
   image), listed as "Sent separately" (a PDF, until S06-15; a Word, ODT,
   RTF or text file) or missing (not on this phone). [unit]
8. Given inputs, then the sections are in design 6.7's order (`form`,
   `cover`, `summary`, `work`, `photos`, `documents`), `form` and `cover`
   are always there (every report prints the form; updated on 2026-12-08
   for O68), `census`, `map` and `expenses` are absent, a section with
   nothing behind it is absent
   (no photos, no `photos`; no documents, no `documents`; no entries, no
   `work`; no plan in effect, no `summary`), and the report's `sections`
   list holds only what is there; with no plan in effect the report
   still builds. [unit]
9. Given a past year, then the report reads that year's plan versions
   (`forYear`), features and boundary (`featuresIn`, `boundaryIn`), and
   today's owner and tract details. [unit]
10. Given saved plan versions, then the cover's versions in effect are
    every version `versionInEffectOn` gives for some day from Jan 1 to
    Dec 31 of the year (to today in the current year), by its dates
    alone, whatever plan years it covers, and never a draft; so every
    "Plan version" the CSV names for the year's entries is on the cover.
    For example, with version 1 (plan years 2021 to 2025) in effect until
    version 2 takes effect on Mar 1, 2026, the 2026 cover lists versions
    1 and 2, and an entry of Jan 20, 2026 has "Plan version" 1 in the
    CSV. The version that counts (`versionForYear`) is unchanged.
    `_versionsInEffect` in `year_report.dart` drops its plan-years
    filter; QA's test "QA S06-5 AC3, AC5 (round 2, as built, observation
    12) …" in `year_report_test.dart` is deleted and this criterion's
    test replaces it (T3). (New on 2026-12-08: QA's round 2, observation
    12; it replaces the developer's reading 4.) [unit]

**Notes for the developer**

- **Reuse** `buildYearDashboard`, `classifyEntries`, `PropertyPlans.forYear`,
  `featuresIn` and `boundaryIn`, and the existing "Logged on site" and
  `isLate` functions; nothing here works out a rule again.
- **"Missing" photos and documents:** this phone holds a file when its
  `file_states` row says so (D12); the service passes that as a plain
  flag.
- **The form section** is always in the model: every report prints the
  form (O68). Filling it in is S06-6's. (Updated on 2026-12-08 for O68.)
- `core/app/report_providers.dart` exposes the report for the current
  property and a year, rebuilt when rows change (S06-8 AC7 relies on
  it).

**Handoff (developer, 2026-12-08)**

Built on `d581a4d` with S06-4 beside it (they share
`report_service.dart`). No screen, no text, no package, no schema
change.

*What changed* (paths under `app/`)

- `lib/core/domain/report/report_inputs.dart` (new, pure): the plain
  inputs. `ReportProperty` (name, majority county's name, additional
  counties' names, total acres), `ReportOwner`, `ReportAccount` (number,
  county's name), `ReportEntry` (`EntryInfo` plus `loggedOn`, the local
  date it was saved, the stored instants, hours, cost, performer, notes,
  logged position and the linked feature ids), `ReportFeature` (with
  `deleted`), `ReportPhoto` (`isOnPhone`, `takenOn` and `addedOn` as local
  dates), `ReportDocument` (`isOnPhone`), `ReportAnswerInfo`, and
  `ReportInputs` (plans as `PropertyPlans`, done marks, features,
  today's boundary and its rows, the form, and the catalog as names by
  key).
- `lib/core/domain/report/year_report.dart` (new, pure): `ReportSection`
  (the nine permanent keys, `name` stored), `ReportCover`,
  `ReportWorkEntry` (status, practice, feature names, `LoggedSiteStatus`,
  late, photos, and its `ExportedEntry`), `ReportWorkGroup`,
  `ReportDocumentMark` (`page`, `sentSeparately`, `missing`),
  `ReportDocumentItem`, `YearReport` (year, `builtOn`, form, answers by
  key, cover, plan, summary, work, `exportedEntries` for the CSV, photos,
  documents, the year's map features and boundary, and `sections`), and
  `buildYearReport(inputs, year:, today:)`. It calls `PropertyPlans.forYear`,
  `retiredIn`, `buildYearDashboard`, `classifyEntries`,
  `loggedSiteBoundary` and `loggedSiteStatus`, `isLate`, `photoDate`,
  `featuresIn`, `boundaryIn`, `versionInEffectOn`, `storedFileKind` and
  `readsAsAnswer`; no rule is worked out again.
- `lib/core/data/report_service.dart`: `readInputs(propertyId, year,
  form:, catalog:, counties:)`, one transaction, null for a missing or
  deleted property. The catalog and the county directory are optional
  inputs (names only).
- `lib/core/app/report_providers.dart` (new): `yearReportProvider`
  (`PropertyYear` to `YearReport?`), a stream worked out again whenever
  one of `reportTables` changes (drift's table updates on the 15 tables
  `readInputs` reads), or today, the form, the catalog or the county
  directory. It waits for the form (its error is the provider's) and for
  the catalog and directory to settle (a failed one gives no names).

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `core/domain/report/year_report_test.dart`, "S06-5 AC1" (2): the same inputs give an equal report (the whole report written out as plain values, the CSV text included), and the date built is today as passed in. No clock or zone: the existing `core/domain/no_flutter_imports_test.dart` (S03-24 AC3's scan) covers `core/domain/report/` and passes |
| 2 | `core/data/report_service_test.dart`, "S06-5 AC2" (10), on rows written through the repositories: property, owners (all six fields) and accounts with county names; plan versions and practices, the year's live entries (not last year's, not a deleted one) with their links, position, hours, cost; done marks; the local date logged (an entry saved at 00:30 on Jan 1, 2027 is late); features with deleted ones marked, today's boundary and its rows, and "Logged on site" read through them; photos of the year's entries and of features, with the file state as a flag and the taken date read locally (00:30 on May 6); documents (an entry's, the property's own; not plan files, not deleted ones, not last year's); the year's answers, the form, the catalog; null for no or a deleted property; **one transaction** (a rename and an answer written while it reads are seen both or neither); no directory reads "County 48053" |
| 3 | `year_report_test.dart`, "S06-5 AC3" (3): every fact; in the current year a version taking effect after today isn't yet in effect, in a later year it is; a version whose plan years exclude the year isn't in effect for it |
| 4 | `year_report_test.dart`, "S06-5 AC4": the summary written out equals `buildYearDashboard`'s for the same inputs (practices, 3 of 7, unplanned, outside the plan's years, retired), and what it says is checked too |
| 5 | `year_report_test.dart`, "S06-5 AC5" (3): each live entry once under counted, retired, outside the plan's years and unplanned, in that order, by date then when logged; feature names (a deleted feature's too); "Logged on site" against the boundary on the entry's date (on site under the old outline, which today's would call outside); late; photos by position; the `ExportedEntry` of each built from the same entry (status, features, late, logged on site yes, no and blank, counts, plan version on the start date) and the CSV text written from them |
| 6 | `year_report_test.dart`, "S06-5 AC6" (3): exactly the year's photos with "Include in report" on, an entry's by its year, a feature's by the year taken (or added, with no date taken), in date order; one not on this phone marked missing; Dec 31 and Jan 1 in their own years |
| 7 | `year_report_test.dart`, "S06-5 AC7" (2): an entry's documents in unless answered `no` (an answer that isn't `yes` or `no` is no answer), the property's own out unless `yes`, plan files never; marks for JPEG, PNG and HEIC (page), PDF, DOCX, ODT, RTF and TXT (sent separately), and not on this phone (missing) |
| 8 | `year_report_test.dart`, "S06-5 AC8" (4): design 6.7's order with census, map and expenses absent; each empty section absent (no entries, no photos, all photos turned off, no documents); no plan in effect: no summary, work classified as unplanned, and a report with nothing but the form and the cover; the keys are `reports.sections`' |
| 9 | `year_report_test.dart`, "S06-5 AC9": 2025's plan version and practices, its map (a windmill taken down in Feb 2025 on it, a trough put up in 2026 not), its boundary, today's owners, accounts and tract; `report_service_test.dart`, "S06-5 AC9": 2025's inputs are 2025's entries, answers and photos with today's owners |

Also `core/app/report_providers_test.dart` (3): the report for a property
and year, built on today's local date (00:30 on Jan 1, 2027, in any
zone); worked out again after an answer, an owner and the property's
deletion (null); a form that can't load is the provider's error. And
`core/data/write/wire_names_test.dart`: `ReportSection`'s names are
`openTextValues['reports.sections']` (reading 3).

*Runs*: as S06-4's handoff (the same tree): analyze clean, format 0
changed, shards +3523 ~1, +3273 ~1, +3306 ~10; the Sydney run of the
changed files +176. The date tests use moments just after local
midnight (observation 85): an entry saved, a photo taken and the report
built at 00:30 local time.

*Probes* (each broken alone, then restored): `readInputs` without its
transaction (AC2's transaction test fails); the date logged read in UTC
(fails in `TZ=Australia/Sydney`).

*Readings, for QA, the analyst and the architect*

1. **The catalog is names only.** `Catalog` lives in `core/catalog/`,
   which the domain may not import, so the inputs carry its practice
   names by key; county codes are named in the service
   (`accountCountyName`, "County 48999" for a code the directory doesn't
   have).
2. **Local dates are worked out by the reader**: when an entry was saved
   (for "Entered late"), and a photo's taken and added dates. The model
   reads no zone; the CSV's instants stay as stored.
3. **"Logged on site" in the CSV**: on site is "Yes", not recorded is
   blank, and everything else is "No": outside, too rough, and also **no
   boundary** and a boundary this build can't read. **For the analyst:**
   whether those last two should be blank instead (design 6.9 only names
   "not recorded").
4. **"Every version in effect during the year"** is a version in effect
   on some day from Jan 1 to Dec 31 (to today in the current year) whose
   plan years include the year; a version still in effect after its plan
   years ended doesn't count, as `forYear` reads it.
5. **A photo is on this phone** when its `file_states` row has the
   original or the display copy (the report's copies are made from the
   display copy, design 6.7); a document when it has the original.
6. **The CSV's "Photos" and "Documents"** count all of an entry's live
   photos and documents, not only those in the package.
7. **"Plan version"** in the CSV is the version in effect on the start
   date by `versionInEffectOn`, not the stored, derived
   `log_entries.plan_version_id` (they agree unless the derived column is
   stale).
8. **A feature's photos** count for the year they were taken (added,
   with no date taken), whether or not the feature is on that year's
   map; a deleted feature's photos are deleted with it.
9. **Work groups** are counted practices by activity, then plan order;
   then retired, outside the plan's years and unplanned, as
   `classifyEntries` gives them. With no plan in effect the work is still
   classified (outside the plan's years or unplanned), so the report and
   the CSV still list it.
10. **An entry's feature names** are in the order linked; a link to a
    feature this build can't find is left out. Links made in one save
    share a stamp, so their order is by id.

**QA note (2026-12-08, round 2, on `d72a886`)**

`Done`: AC1 to AC9 pass, in UTC and in `TZ=Australia/Sydney`. QA added
that `readInputs` reads exactly `reportTables`, that the work and the CSV
are the same `ExportedEntry` objects, the versions at the year's edges,
and the sections' absence rules. Two readings are observations for the
analyst: 3 ("Logged on site" "No" with no boundary: observation 11,
recommended blank) and 4 (versions whose plan years include the year:
observation 12, the cover and the CSV can disagree). Readings 5 and 6
agreed. Details: `docs/qa/sprint-06-report.md`, round 2.

**Handoff (developer, 2026-12-08, AC10)**

Built with S06-7 and S06-6 in one tree (on `760b0ef`, with QA round 2's
`year_report_test.dart` from `sprint-06` and the analyst's backlog of
`619e021`).

- `lib/core/domain/report/year_report.dart`: `_versionsInEffect` now
  walks each day from Jan 1 to Dec 31 (to today in the current year)
  and keeps every version `versionInEffectOn` gives, by its dates alone:
  no plan-years filter, never a draft, and (as `versionInEffectOn`
  reads overlaps) not a version that a higher-numbered one covers on
  every one of its days. `versionForYear` is unchanged. The same file
  also gained S06-6's `YearReport.owners` and S06-7 AC9's "Logged on
  site" (both in their handoffs).
- `test/core/domain/report/year_report_test.dart`, only these edits:
  QA's "QA S06-5 AC3, AC5 (round 2, as built, observation 12) …" and
  "QA S06-5 AC5 (round 2, as built, observation 11) …" deleted (T3);
  my S06-5 AC3 test "a version whose plan years don't include the year
  isn't in effect for it" deleted too, since it pinned the reading AC10
  replaces; the groups "S06-5 AC10" (3: the criterion's example, with
  the CSV naming version 1 for Jan 20 and `versionForYear` still version
  2, and a draft never listed; every CSV "Plan version" on the cover,
  only up to today in the current year, none before any version; a
  version hidden by a higher one on all its days not listed) and
  "S06-7 AC9" added at the end. QA's other tests are untouched.
- Probe: with the plan-years filter put back, the first AC10 test fails.

### S06-6 Working out the form

Status: Done (QA Sprint 6 round 3)
Traces: RPT-9, RPT-10, LOG-7, PLN-11, NFR-15, D11, D16, D49, D50, D51, D55, O18, O64 (Q223); design 6.6, 6.10, 7

Pure Dart in `core/domain/report/`.

**Acceptance criteria**

1. Given rows, then Part I is section 7's: several owners joined as
   `joinWithAnd` does; several accounts in one county joined with ", ",
   and across two counties each with its county ("R-0001 (Example
   County)"); no owner (the owner's lines blank); additional counties'
   names joined with ", "; the first owner's street, "City, TX ZIP" and
   phone; the tract's name; the majority county; and the year. [unit]
2. Given entries that are counted, retired, unplanned and outside the
   plan's years, and a done mark, then each fill rule of design 6.6
   gives its value: `workLogged` (checked by counted or retired work, or
   a done mark; not by unplanned or outside work), `loggedAmount` (the
   year's total in the unit, as Home shows it), `workDates` (in order,
   each once, ranges kept, "and 3 more" after ten), `workDate` (the nth),
   `featureCount` (features of the type on the year's map) and
   `workSummary` (Texts and labels). [unit]
3. Given an answer, then it wins over the app's value; a null answer
   doesn't; an empty answer prints blank (an empty `choice` prints
   neither box and shows as the user's, "You wrote this"; updated on
   2026-12-08 for Q228); and each field in the model
   carries its value, its source, the app's value when an answer
   overrides it, and the year it was copied from. An answer with a key
   the form doesn't know, or a value its field can't hold, is read as no
   answer (D16). [unit]
4. Given Part IV, then each Part II box is checked when anything under
   its activity is checked, by the app or by the user, a practice on a
   line of its own included, and can itself be overridden by an answer;
   an activity whose planned work was logged is checked whether its state
   is Met or In progress (O64, Q223); unplanned work alone, and work
   outside the plan's years, check nothing and give the hint "Unplanned
   work logged; it may not count until the plan is amended."; each box
   carries the app's reading (`ActivityState`). [unit]
5. Given a plan practice with no item on the form (`forest_management`,
   `pond_tank_improvements`, or a practice in the plan's own words with
   no `catalogKey`), then it is on a line of its own under its activity,
   after the form's items, with its box, its description as the plan has
   it, its amount and dates, and "Not on TPWD's list for this activity",
   and it counts toward Part II. [unit]
6. Given a practice whose catalog key is in several items' `catalogKeys`
   (design 7's gaps) and no `item_for` answer of `yes` for it, then it
   checks none of them, is on a line of its own, and each candidate item
   is marked with it; given `yes` for one or more candidates
   (`pwd888.item_for.<catalogKey>.<itemKey>`), then each of those items
   is filled from the practice's work (its box, its summary and any
   other rule of the item), the line of its own goes, and the candidates
   not answered `yes` stay marked; `no` reads as no answer; and with two
   candidates answered `yes`, Part II's box is checked once. (Rewritten
   on 2026-12-08 for Q228, answered: one answer for each candidate
   item.) Given an `item_for` answer, `yes` or `no`, for a practice
   whose catalog key is in one item's `catalogKeys` only (for example
   `pwd888.item_for.brush_management.habitat.brush_management`), then
   the form is what it is without that answer: the practice fills its
   one item, and no item is marked "may belong here". (Updated on
   2026-12-10: the architect's round 3, Q233 closed "No change"; design
   6.6. The code already does it, S06-6's reading 3; QA adds the test
   in its round of S06-6.) [unit]
7. Given two practices in one item (the two food plot practices, the
   three watering practices), then the item is checked when either has
   work, amounts are summed where the units match and shown per unit
   where they don't, and each food plot practice also checks its own box
   ("Warm season annual crops", "Cool season annual crops"). [unit]
8. Given the cases of design 6.10's advice list, then one domain function
   returns one `Advice` for each (Texts and labels, "Before you build"),
   with its source, or "Recommendation" and its reason, or as a note; one
   test per case; and none of them blocks anything. The characters that
   won't print, the form's page count and the answers longer than their
   blanks, and the PDF's estimated size are plain inputs to it. [unit]
9. Given the bundled form and catalog, then every catalog practice lands
   in an item, a candidate list or a line of its own. [unit]
10. Given an answer stored under `pwd888.certification.date` (from
    another phone or a later version), then the model leaves the date
    blank whatever is stored, so the screen's "left blank" and the page
    can't disagree (D52); the stored answer is kept and never rewritten
    (D16). (New on 2026-12-08: design 7, Part V; QA's round 1,
    observation 4.) [unit]

**Notes for the developer**

- **Inputs from S06-10:** the advice function takes "characters that
  won't print, with where", "form pages" and "answers longer than their
  blanks" as values, so this story doesn't wait for S06-10. S06-8 AC8
  wires them.
- **"In progress: 40 of 60 acres"** is the reading for an activity with
  one practice in progress that has an amount; otherwise "In progress".
- **Section 7's "The app proposes"** column is the list of `fill` rules
  S06-2 puts in the file; this story implements the rules, not the list.
  Nest boxes: a hint only, no fill (design 7).
- **Several candidates** (Q228, answered on 2026-12-08): "Put it here"
  (S06-9 AC7) writes `yes` to that candidate's `item_for` answer, and
  "Take it out" writes `no`. Each candidate answered `yes` is filled
  from the practice's work through the item's own rules (`workLogged`,
  `workSummary`); none of the candidate items has an amount or a date
  rule, so nothing is counted twice (design 6.6). The advice "could go
  under more than one item" shows while no candidate is answered `yes`.
  The user can still check any other item by hand.
- **The certification's date** (`pwd888.certification.date`, Word field
  473) is one of the 167 blanks and keeps its key (D6), but the app
  doesn't fill it, offer it or print it: the owner dates the signature
  in ink (design 7; O64, O67). Its page is the page to sign (S06-10
  AC13, S06-8 AC8). (Added on 2026-12-08.)
- Unplanned work never checks anything by itself (PLN-11); the "Not in
  plan" reading is for an activity with no practice in the year's plan.
- **Readings decided** (updated on 2026-12-10; "Developer 1's readings
  from S06-6 and S06-7", below, says why): Part II's "anything under it
  is checked" is an item's own box or a practice on a line of its own,
  never a detail box (reading 1); accounts carry their county when the
  property has additional counties or its accounts name two or more
  counties, and an account with no county is its number alone (reading
  6); "Characters that won't print" and the forms for one are as built
  (readings 8 and 9; "Texts and labels"). All as built: no code change.

**Handoff (developer, 2026-12-08)**

Built on `760b0ef`, after S06-7 in the same tree. Pure Dart in
`core/domain/report/`; no screen, no package, no schema change, nothing
stored. S06-8 shows it and wires the advice's plain inputs.

*What changed* (paths under `app/`)

- `lib/core/domain/report/fill_rules.dart` (new): the rules' texts.
  `workDatesText` (in order, each once by calendar date, ranges kept as
  "Mar 1 to Mar 4, 2026", joined with "; ", "; and 3 more" after ten),
  `workDateText` (the nth distinct date), `workSpanText`,
  `loggedAmountText` (a plain number when every amount is in the rule's
  unit, else "12 acres; 3 each", the rule's unit first), `amountsText`,
  `workSummaryText` ("Texts and labels"' three forms; several units as
  "4 acres, 2 each"), `accountsText` and `accountsNameCounties`,
  `ownerNamesText` (`joinWithAnd`), `cityStateZipText` ("Anytown, TX
  12345", missing parts left out) and `attachmentsText` ("Work by
  activity, 46 entries; Photos, 31; Supporting documents, 4").
- `lib/core/domain/report/form_values.dart` (new): the model.
  `fillForm(report)`, cached per report as `report.filledForm`, gives a
  `FilledForm`: `FilledPart`s in the form's order, each with its
  `FilledItem`s (every field depth first as a `FilledField`: `value` as
  it prints, `source` (`log`, `map`, `propertyDetails`, `report`,
  `answer`, `none`), `appValue` when an answer overrides it,
  `copiedFromYear`; the plan practices filled in; the `ItemCandidate`s
  marked "may belong here", `placed` when answered `yes`; `hasWork`,
  `hasAnswer`, `box`) and its `OwnLinePractice`s (reason `notOnForm`,
  `ownWords` or `severalCandidates`; box, description, amount, dates,
  candidates); `partTwo`, the seven `PartTwoBox`es (field, `ActivityState`,
  reading text, `unplannedOnly` for the hint); `printedValues`, the map
  `layoutForm` takes. Constants: `notOnTpwdListLabel`,
  `unplannedWorkHint`, `certificationDateKey(form)`.
- `lib/core/domain/report/report_advice.dart` (new): `reportAdvice(report,
  today:, unprintable:, formPages:, longAnswers:, pdfBytes:, built:)`,
  every case of "Before you build" in the table's order, the revision note
  last and always; `unprintablePlaces(form, FormPages.unprintable)` turns
  S06-10's characters by field key into "Brush Management, Additional
  Information"; `countWord`, `blankFormPages` (9),
  `mailSizeLimitBytes` (20,000,000).
- `lib/core/domain/report/year_report.dart` (S06-5's, one addition):
  `YearReport.owners`, today's `ReportOwner`s with their addresses and
  phones, which Part I and the address advice need (the cover has names
  only). Optional in the constructor; `buildYearReport` passes
  `inputs.owners`. No S06-5 test file was touched.
- `test/support/report_fixtures.dart` (new): `pwd888`, `planPractice`,
  `workEntry`, `mapFeature` and `reportOf(...)`, the year's report from
  plain inputs.

*Tests* (under `app/test/core/domain/report/`)

| AC | Where |
| --- | --- |
| 1 | `form_values_test.dart`, "S06-6 AC1" (3): two owners joined, the first's street, city line and phone, tract, county, no additional county, the year, accounts in one county; two counties with each account's county and the counties joined; no owner leaves the owner's lines blank (source `none`). `fill_rules_test.dart`, "S06-6 AC1" (3): the texts alone |
| 2 | `form_values_test.dart`, "S06-6 AC2" (8), on two plan versions: counted work, a retired practice's work (the pond) and a done mark check their items; unplanned water work and a practice's work outside the plan's years (2027 only) don't, even in an item another practice fills; 42.5 acres as Home's `loggedTotal`; burn dates "Feb 3, 2026; Mar 1 to Mar 4, 2026" (a repeated range once); the spotlight's A, B and C; two feeders and a water source on the map give "2"; the summaries, and the predator block's for the whole activity; Part V's attachments. `fill_rules_test.dart`, "S06-6 AC2" (5): "and 3 more" after ten, the nth date, a range across a year end, the summary's three forms |
| 3 | `form_values_test.dart`, "S06-6 AC3" (6): an answer wins and the field carries the app's value and the year copied from; a null answer doesn't win; an empty answer prints blank and is the user's; an empty `choice` prints neither box (not in `printedValues`) and is the user's; a bad value ("maybe" on a box, "perhaps" on a choice, 201 characters on a blank) and an unknown key read as no answer, the row kept as stored; every field of the form is in the model, in order |
| 4 | `form_values_test.dart`, "S06-6 AC4" (6): habitat checked In progress ("In progress: 22.5 of 60 acres"), shelter checked Met (a done mark), census Not started, erosion Not in plan, in the form's order with census fourth; "In progress" alone with two in progress; a box checked by hand checks Part II, an answer on Part II wins (with the app's value carried); a detail box (answered, copied) doesn't; unplanned work and work outside the plan's years check nothing and set the hint, planned work beside unplanned doesn't; no plan: all "Not in plan" |
| 5 | `form_values_test.dart`, "S06-6 AC5": `forest_management` (checked, "15 acres", its dates), `pond_tank_improvements` (unchecked) and a practice in the plan's own words, each under its own activity's part, counting toward Part II, filling no item |
| 6 | `form_values_test.dart`, "S06-6 AC6" (5): no `yes`: no candidate checked, both marked, a line of its own (with its candidates), Part II checked through it; `yes` for one: that item's box and summary filled, the line gone, the other still marked; `yes` for both: both filled, Part II `yes` once; `no` for both: as no answer; the predator practice marked on all seven species, `yes` for two |
| 7 | `form_values_test.dart`, "S06-6 AC7" (2): food plots, warm alone and both (4 then 6.5 acres; each season's box by its own practice); the three watering practices, two in "each" summed and one in hours shown on its own. `fill_rules_test.dart`, "S06-6 AC7" (2) |
| 8 | `report_advice_test.dart` (18): one test per case of the table (3 of 7, "is" and "are"; Part II's count; a checked activity not Met; no plan; Part I's three lines, and a typed line not empty; other addresses; a past year; copied answers, 4 and 1; several candidates, gone once one is `yes`; photos, 3 and 1; documents, missing and sent separately, 2 and 1; characters, one and "and 3 more places"; the places from the form; over 20 MB, estimated and built, and 20 MB itself quiet; the form's length, "Three", "One", "12", and quiet at nine pages; the revision always last); nothing to say gives the revision alone; the order, and no `error` level |
| 9 | `form_values_test.dart`, "S06-6 AC9": a plan with every practice of the bundled catalog: each lands in an item, a candidate list or a line of its own; the `notOnForm` lines are the form file's `catalogNotOnForm`; each line under its own activity |
| 10 | `form_values_test.dart`, "S06-6 AC10": an answer under `pwd888.certification.date` leaves the field blank, source `none`, not answered, not in `printedValues`, the row kept as stored |

*Runs* (S06-6, S06-7 and S06-5 AC10, one tree, from `app/`): `flutter
analyze` no issues; `dart format --set-exit-if-changed lib test` 0
changed; shards (`dart run tool/test_shards.dart --shard k --of 3
--run`) 1: +3406 ~3, 2: +3590 ~2, 3: +3309 ~7, all passed. The Sydney run: `TZ=Australia/Sydney
flutter test` on the changed date tests (`features/reports/`,
`export_names_test`, `entry_columns_test`, `csv_text_test`,
`form_values_test`, `fill_rules_test`, `report_advice_test`,
`year_report_test`): +146, all passed.
S06-7 AC1's Jan 1, 2027 test reads today at 00:30 local, Dec 31 in UTC
there (observation 85); S06-6's dates are calendar dates (D2), read by
their fields.

*Readings, for QA, the analyst and the architect*

1. **Part II's "anything under it is checked"** reads as an item's own
   box (`…checked`) or a practice on a line of its own. Detail boxes
   don't count: they copy forward (`carry`), so counting them would
   check Part II every year from last year's answers.
2. **The item's practices** are the year's plan practices and the
   retired ones with work in the year (their work counts, design 6.6).
   A practice of the plan with no work still sits on its line of its own
   (unchecked), and still marks its candidates.
3. **An `item_for` pair with a single candidate** (my S06-4 reading,
   which `answerSpec` accepts) changes nothing here: a practice with one
   item always fills it.
4. **`loggedAmount`** sums each practice's total in its own unit, as Home
   does (`evaluatePractice`), then by unit across the item's practices.
   When every practice's unit is the rule's, the blank gets the number
   alone ("42.5"); otherwise each unit with its total. A practice whose
   amounts are in another unit than its own counts them nowhere, as Home.
5. **`featureCount`** fills whenever the year's map has features of the
   type, whether or not the item has a practice.
6. **Accounts with their counties** when the property has additional
   counties (design 7) **or** its accounts name two counties (AC1's
   "across two counties"). An account with no county is its number.
7. **Sources:** Part I is "From property details"; the year and Part V's
   attachments are `report` (the screen's wording is S06-8's: none of
   design 6.1's five fits them exactly); a rule that gives nothing has
   source `none`.
8. **For the analyst: four texts the table doesn't give**, by its
   pattern: "No activities are checked in Part II. At least 3 are
   needed."; "1 of 7 activities is met for 2026. …"; "1 photo isn't on
   this phone. It prints as a box with its caption."; "1 document isn't
   on this phone …" and "1 document can't be put into the PDF …".
   "One answer is longer than its blank. The form will have 10 pages,
   not 9." for one. And the hint `unplannedOnly` holds when the activity
   has unplanned or outside work and no counted work.
9. **"Characters that won't print"**: each character once with the first
   place it is, joined with "; ", up to five; then ", and n more
   places" counts the (character, place) pairs not named.
10. **Size**: 1 MB is 1,000,000 bytes, rounded; over 20 MB is more than
    20,000,000 bytes.
11. **Owners' other addresses**: one note per owner after the first whose
    address (street, city, state, ZIP, compared trimmed and without case)
    is set and differs from the first owner's.
12. **Copied answers** count the fields whose answer reads as one and
    still has `copiedFromYear`, one note per year copied from.
13. **The 3-of-7 readings with no plan**: the "checked but not Met"
    advice needs a plan in effect (with none, the "no plan" advice says
    it); Part II's count shows with or without one.

### S06-7 Export CSV, and the report screen's route

Status: Done (QA Sprint 6 round 3; AC7 a phone check)
Traces: RPT-4, RPT-3, D6, D10, D25, D28, D44, D48, D54 (as amended, Q232); design 6.1, 6.9

As a landowner, I want to export the year's entries as a spreadsheet
file, so that I can keep or check them outside the app.

This story also builds the report screen's route and an empty screen
with "Export CSV", which S06-8 fills (the design's S06-8 criterion 1 is
AC1 here).

**Acceptance criteria**

1. Given Home with a year shown, when "Annual report" is tapped, and
   given Property details, when its Annual report section's "2026 annual
   report" is tapped, then the report screen opens for that property and
   year, titled "2026 annual report" with the property's name, and the
   property is selected through `selectCurrentProperty` (D25, D28); its
   year choice offers `selectableYears` (the current year included, no
   future year); a route naming a year not on that list opens the latest
   year on it. [widget]
2. Given a year's entries, when "Export CSV" is tapped, then S06-3's text
   for that year's live entries is written to the cache folder as "2026
   entries - Home Ranch.csv" and the share sheet opens with it as
   `text/csv`; the test compares the file's bytes with S06-3's
   `csvBytes`, byte order mark included, not decoded text (updated on
   2026-12-08: QA's round 1, observation 7). [widget]
3. Given a property name with characters a file name can't hold (`/ \ :
   * ? " < > |` and control characters), leading or trailing dots or
   spaces, an empty result, or a name long enough to pass 255 bytes in
   UTF-8, then the name is made safe (each such character replaced by
   "-", the ends trimmed, "Property" when empty, the name cut to fit);
   the PDF's share name (S06-13 AC5) uses the same function. [unit]
4. Given an earlier export in the cache folder, when "Export CSV" runs,
   then the earlier CSV export is deleted first, and nothing else in the
   folder is (a backup zip, a PDF copy). [unit]
5. Given the file can't be written, when "Export CSV" is tapped, then
   "The CSV file couldn't be written." shows and nothing is shared.
   [widget]
6. Given the export finishes after the screen was left, then nothing is
   shown or shared (D48: the screen's route is the token). [widget]
7. Given the exported file on the owner's phone, when it is opened in a
   spreadsheet app, then accented names read correctly and a note that
   starts with "=" shows as text. [manual, Needs device]
8. Given each of the seven activities, then the CSV's Activity column
   writes it from its own seven constants in
   `core/domain/report/entry_columns.dart`, with today's words ("Habitat
   control", "Erosion control", "Predator control", "Supplemental
   water", "Supplemental food", "Supplemental shelter", "Census
   counts"), not from `Activity.label`; a test pins the seven values;
   and QA's test that pins them in `csv_text_test.dart` ("QA S06-3 AC2
   (round 1, as built, observation 6)") loses "(as built)" and
   "observation 6" from its name (T3). [unit]; that the column doesn't
   read `Activity.label` is QA's reading of the code. [manual] (New on
   2026-12-08: design 6.9; D54's amendment, Q232; QA's round 1,
   observation 6.)
9. Given an entry logged with a position, when the property had no
   boundary on its start date (`LoggedSiteStatus.noBoundary`) or has one
   this build can't read (`unreadableBoundary`), then its "Logged on
   site" cell is blank, as for an entry with no position
   (`notRecorded`); on site is "Yes", and outside or too rough is "No".
   The value is set in S06-5's `_workEntry`
   (`core/domain/report/year_report.dart`), so the PDF's model and the
   CSV still share one `ExportedEntry`; a test pins all six statuses,
   and QA's test "QA S06-5 AC5 (round 2, as built, observation 11) …" in
   `year_report_test.dart` is deleted (T3). (New on 2026-12-08: design
   6.9's blank covers every case where nothing could say whether it was
   on site; LOG-14; QA's round 2, observation 11.) [unit]

**Notes for the developer**

- **Files:** `core/app/app_routes.dart` (a route naming the property and
  the year), `app.dart`, `features/reports/report_screen.dart` and
  `csv_export.dart`, Home's year actions (`plan_dashboard.dart` or
  `home_screen.dart`), `property_details_screen.dart`'s Annual report
  section (`annual_report_fields.dart` holds that section's fields),
  `core/domain/report/export_names.dart` (the safe name), and
  `test/support/surface_scan.dart` (the screen).
- **Compare bytes** (QA's round 1, observation 7): Dart's `utf8.decode`
  drops a leading byte order mark, so a test that decodes the written
  file and compares text passes without one. Compare the file's bytes,
  as `csv_text_test.dart` does. (Added on 2026-12-08.)
- **The Activity column** (AC8) writes from its own constants, so a
  screen label can be reworded, or translated (NFR-13), without changing
  what an export or the later Sheet (SYN-8) says. Plan status already
  has its own (`ExportPlanStatus`), Unit writes the stored enum name
  (D6) and yes or no is "Yes" or "No"; those need no change. A list of
  values only grows (D54's amendment). `entry_columns.dart` is S06-3's
  file (`Done`). (Added on 2026-12-08.)
- **The CSV's rows** come from S06-5's model for the year, so the CSV and
  the PDF can't disagree.
- **Earlier exports:** delete by the export's own name pattern ("<year>
  entries - *.csv"), as backup exports delete earlier zips
  (`isBackupFileName`).
- The screen reaches 48 dp targets and no overflow at 320 dp and 200%
  text (S06-8 AC9 tests the whole screen).
- **Readings decided** (updated on 2026-12-10; "Developer 1's readings
  from S06-6 and S06-7", below): "This year's report couldn't be
  loaded." is in "Texts and labels" as built (reading 1); a failed
  share gets its own text, "The CSV file couldn't be shared.", in
  S06-13 AC11, not here (reading 2); Home's "Annual report" stays under
  the 3-of-7 card, shown while a plan is in effect for the year shown,
  and Property details' row reaches every year (reading 3); the screen's
  year choice is its own (reading 4). No change to S06-7.

**Handoff (developer, 2026-12-08)**

Built on `760b0ef`, with S06-6 and S06-5 AC10 in the same tree; AC9 was
added from the analyst's backlog of `619e021` the same day. No package
(share_plus, path_provider and path were in), no schema change; the only
stored-like values are AC8's column values and AC9's blank.

*What changed* (paths under `app/`)

- `lib/core/domain/report/entry_columns.dart`: `exportActivityText`, the
  Activity column's own seven values in an exhaustive switch, today's
  words ("Census counts" included); the column writes it, not
  `Activity.label` (AC8).
- `lib/core/domain/report/year_report.dart` (AC9, added on 2026-12-08):
  S06-5's `_workEntry` sets the `ExportedEntry`'s "Logged on site" by an
  exhaustive switch: `onSite` true; `tooRough` and `outside` false;
  `notRecorded`, `noBoundary` and `unreadableBoundary` null (blank). The
  PDF's model and the CSV still share the one `ExportedEntry`.
- `lib/core/domain/report/export_names.dart` (new, pure):
  `safeFileNamePart` (AC3: `/ \ : * ? " < > |`, C0, DEL and C1 controls
  become "-"; dots and spaces trimmed at both ends; "Property" when
  empty; cut by whole user-perceived characters so the whole file name
  fits 255 bytes of UTF-8, and trimmed again after the cut),
  `csvExportFileName` ("2026 entries - Home Ranch.csv"),
  `isCsvExportFileName` (`^\d{4} entries - .+\.csv$`) and
  `reportShareFileName` ("2026 Annual Report - Home Ranch.pdf", for S06-13
  AC5, through the same function).
- `lib/core/domain/report/report_labels.dart` (new): `annualReportLabel`
  ("Annual report") and `annualReportTitle(year)` ("2026 annual report"),
  shared by Home, Property details and the screen.
- `lib/core/app/app_routes.dart`: `annualReport(propertyId, year)`,
  `/properties/<id>/annual-report?year=2026`. `lib/app.dart`: the route,
  wrapped in `OpensForProperty` (D25, D28: `selectCurrentProperty`; an
  unknown or deleted property opens Home); a missing or unreadable `year`
  reads as none.
- `lib/core/app/year_providers.dart`: `propertyYearsProvider(propertyId)`
  (the selector's `selectableYears` for any property, whichever is
  current), `offeredYear(years, wanted)` (the shown year's rule: the
  wanted year when offered, else the latest), and
  `propertyShownYearProvider(propertyId)` for Property details' row.
  `selectableYearsProvider` and `shownYearProvider` now go through them,
  with the same results.
- `lib/features/reports/report_screen.dart` (new): the shell. The AppBar
  title "2026 annual report", the property's name under it (the body's
  first line, so 200% text can't overflow the bar), the year choice (a
  menu like the year button, tooltip "Year", `offeredYear` of the
  route's year), a spinner until the year's report is worked out, then
  "Export CSV". A form that can't load shows About's "The annual report
  form couldn't be loaded."; any other failure "This year's report
  couldn't be loaded." (reading 1). Export: `csvBytes(entryColumns,
  report.exportedEntries)` from S06-5's model, written by the exporter,
  then `ShareSheet.shareFile(file, mimeType: 'text/csv')`; a failure
  shows "The CSV file couldn't be written.". The State is a
  `SheetAsking` one: after each wait `if (!asked.still) return;`, the
  token being the screen's route (D48, AC6).
- `lib/features/reports/csv_export.dart` (new): `CsvExporter`
  (interface), `CacheCsvExporter` (the cache folder from
  `getTemporaryDirectory`; deletes earlier exports first, writes, and
  deletes a half-written file on failure), `deleteEarlierCsvExports`, and
  `csvExporterProvider`.
- `lib/features/home/plan_dashboard.dart`: "Annual report" under the
  3-of-7 card, for `shownYearProvider`'s year.
- `lib/features/properties/property_details_screen.dart`: the Annual
  report section's last row, "2026 annual report", for
  `propertyShownYearProvider`.
- `test/support/system_bar_surfaces.dart` (S04-43's guard list; the scan
  itself is `surface_scan.dart`, unchanged): the row "Annual report",
  scan key `route '/properties/:propertyId/annual-report'`, `shows`
  "Export CSV" (only the loaded screen has it).
- `test/support/csv_export_fakes.dart` (new): `FakeCsvExporter` (records,
  fails, or holds its answer).
- `test/features/properties/save_imagery_test.dart` (S03-28 AC6) and
  `save_imagery_stop_test.dart` (S04-24 AC1, AC3): the new row moves
  Property details' list, and at its end the "Map icons" row was then
  8 dp under the app bar, which the tap-target guideline counts as a
  40 dp target (S03-28's passed with the row hidden). Their eight
  guideline tests now call `revealHalfHiddenRow` (new in
  `test/support/property_helpers.dart`) before the check: a tappable row
  half under the app bar is scrolled fully into view. No expectation was
  loosened.
- `test/core/domain/report/csv_text_test.dart`: QA's pin renamed "QA
  S06-3 AC2 (round 1): the Activity cells are …" (T3); nothing else
  changed. `entry_columns_test.dart`: S06-3's own test said "the activity
  is its label"; now "its column's text".

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `features/reports/report_screen_test.dart`, "S06-7 AC1" (8): Home's button opens the year shown (2026, and 2025 after choosing it); Property details' row opens another property's screen and makes that property current; the row names the selected year when the property offers it, else its latest; the year choice offers 2026 and 2025 (plan from 2025), not 2027, and choosing 2025 retitles the screen; routes naming 2027, 2024, `x` and no year open 2026; at 00:30 local on Jan 1, 2027 the choice offers 2027, 2026, 2025 and a route naming 2028 opens 2027 (observation 85: in Sydney that moment is still Dec 31 in UTC); an unknown property opens Home |
| 2 | `report_screen_test.dart`, "S06-7 AC2" (2): with the real `CacheCsvExporter` in a temporary folder (real file I/O through `runAsync`), the shared file is `<cache>/2026 entries - Home Ranch.csv`, `text/csv`, and its **bytes** equal `csvBytes(entryColumns, report.exportedEntries)` of the provider's report, starting EF BB BF; two rows (a 2025 entry and a deleted 2026 one left out), the "=" note guarded and quoted; a year with no entries writes the header alone. `features/reports/csv_export_test.dart`: the bytes written byte for byte |
| 3 | `core/domain/report/export_names_test.dart` (8, and one for the PDF's name): each unsafe character, controls (C0, DEL, C1), the ends, "Property", accents kept, 600 bytes of "Ñ" cut to a 255-byte name, a 25-byte family emoji never split, a cut ending on a space trimmed, a name of exactly 255 bytes unchanged; the PDF's name through the same function |
| 4 | `csv_export_test.dart` (2): earlier exports of any year and property deleted; a backup zip, a PDF copy, `notes.csv` and a folder named like an export stay; a missing cache folder is nothing to delete. `export_names_test.dart`: which names are exports |
| 5 | `report_screen_test.dart`, "S06-7 AC5": the message, nothing shared, and the button works again; `csv_export_test.dart`: a write that fails throws and leaves no file |
| 6 | `report_screen_test.dart`, "S06-7 AC6" (3): a write answering after Back shares and shows nothing; with the Plan screen pushed over it (mounted, its route not current) a failed write shows nothing and a written one shares nothing, and back on the screen it exports; S05-18's scan (`late_answer_scan.dart`) over `lib/features/reports/` finds every wait checked and no exemption (`csv_export.dart` is skipped: it shows nothing) |
| 7 | Manual, needs the phone |
| 8 | `core/domain/report/entry_columns_test.dart`, "S06-7 AC8" (2): the seven pinned values through `exportActivityText` and through the column; seven distinct. QA's pin in `csv_text_test.dart` renamed. For the [manual] reading: the column is `(e) => exportActivityText(e.activity)` |
| 9 | `core/domain/report/year_report_test.dart`, "S06-7 AC9": all six `LoggedSiteStatus` values reached through `buildYearReport` (on site, too rough, outside and no position against the boundary on the date; a positioned entry with no boundary and with one this build can't read), each with its `ExportedEntry.loggedOnSite` (true, false, false, null, null, null) and the CSV cells "Yes", "No", blank. QA's "QA S06-5 AC5 (round 2, as built, observation 11) …" deleted (T3) |

*Runs*: S06-6's handoff (one tree, one run).

*Readings and questions*

1. **For the analyst: a text "Texts and labels" doesn't have.** "This
   year's report couldn't be loaded." shows when the year's report fails
   for a reason other than the form's file (a database error).
2. **For the analyst: a failed share** shows the same "The CSV file
   couldn't be written." (share_plus rarely throws). A "The CSV file
   couldn't be shared." would follow S06-13's pattern, if wanted.
3. **Where the buttons sit** (the owner judges them on the phone, O67):
   Home's outlined "Annual report" is under the 3-of-7 card, so it shows
   only while a plan is in effect for the year shown; Property details'
   row opens the screen for any property, with or without a plan.
4. **The screen's year choice is its own**: choosing a year there
   doesn't change Home's year, and isn't written back to the route.
5. **Earlier exports deleted** are every "<year> entries - *.csv" in the
   cache folder, of any year and property, as backup exports delete every
   earlier zip.
6. **AC3's control characters** are C0, DEL and C1 (U+0080 to U+009F);
   other characters (such as U+2028) pass unchanged.

### S06-8 The report screen: reviewing the year's form

Status: Done (QA Sprint 6 round 4; AC2's year line, as updated on 2026-12-10, passes in round 5)
Traces: RPT-9, RPT-11, NFR-5, NFR-10, NFR-15, D25, D52, D55, O64; design 6.1, 6.10

As a landowner, I want to see the year's form as the PDF will print it,
with where each value came from and what to check, so that I can review it
before I build and sign it.

**Acceptance criteria**

1. Given the year's advice (S06-6 AC8), then "Before you build" lists it,
   each item with its source or "Recommendation", and nothing on the
   screen is disabled because of it. [widget]
2. Given the year's form, then the screen shows it by part: Part I's
   lines, each with "Edit in Property details"; Part II's seven boxes in
   the form's order, each with the app's reading beside it; Part III;
   Part IV by activity, items with work this year or an answer first and
   open, the rest under "Not done this year (n)", closed, each of which
   opens; and Part V, whose `certification` item isn't listed as fields:
   in its place Part V shows "The signature and date are left blank, for
   you to sign in ink." (Updated on 2026-12-08: design 7; QA's round 1,
   observation 4.) **The year's line has no "Edit in Property details"**
   (updated on 2026-12-10: S06-8's reading 4, corrected): the year is the
   report's own value, which Property details doesn't hold, so the link
   would open a screen that can't change it; the other eight lines keep
   it. Built with S06-9's next fix (`form_review.dart`), which changes
   the test "S06-8 AC2" from nine links to eight and holds that the
   year's line has none; QA retests it with S06-9. [widget]
3. Given values from the log, the map, property details, an answer and a
   copied answer, then each shows its source: "From your log", "From the
   map", "From property details", "You wrote this", "Copied from 2025".
   [widget]
4. Given a practice on a line of its own and a practice with candidate
   items, then the line shows "Not on TPWD's list for this activity" and
   each candidate shows "Your plan's "…" may belong here." [widget]
5. Given a past year, then the screen shows "Owner and property details
   are today's. Change a line here if it was different in 2024." [widget]
6. Given the year's report, then "The package" lists its sections, how
   many photos and documents, and about how big the PDF will be. [widget]
7. Given the screen is open, when an entry, an answer or a property
   detail changes, then the screen shows the change. [widget]
8. Given S06-10's layout of the year's form, then Part V names the page
   to sign ("Sign and date: page 9"): the page `layoutForm` draws
   `pwd888.certification.date`'s blank on (S06-10 AC13), not the form's
   last page; shown with answers that leave only TPWD's notice on the
   form's last page, where the page to sign is the one before it. When
   answers make the form longer than nine pages, the advice says how
   many pages it will have and how many answers are longer than their
   blanks (S06-10 AC13's list of answers that made a row grow); and the
   characters that won't print are listed. *Waits for S06-10.* (Updated
   on 2026-12-08: the page to sign is the date's page, design 7; the
   ink sentence is AC2's.) [widget]
9. Given a 320 dp wide screen at 200% text, then nothing overflows and
   every target is at least 48 dp. [widget]

**Notes for the developer**

- **Files:** `features/reports/report_screen.dart`, and new
  `form_review.dart`, `advice_list.dart`, `package_section.dart`.
- **"About how big":** the photo count times a per-photo size, plus a
  base; the analyst's assumption is 250 KB a photo and 150 KB for the
  rest, as one constant to correct after S06-12 AC7's device check.
- The 20 MB advice reads the estimate before a build and the real size
  after one (S06-13).
- The screen reads S06-5's provider; it builds nothing itself (D52).
- Until S06-13, no "Build PDF". "The package" has no switch for the
  form: every report prints it. (Updated on 2026-12-08 for O68.)

**Handoff (developer, 2026-12-10)**

Built on `512c06f` with S06-9 in the same tree (one run for both, in
S06-9's handoff). No package, no schema change, nothing stored; every
text is from "Texts and labels" but those named in reading 1.

*What changed* (paths under `app/`)

- `lib/core/domain/report/report_review.dart` (new, pure): the review's
  and the editor's texts, `valueSourceText` (AC3), `showsOpen` and
  `showsField` (AC2), `isReviewed` (the certification never is),
  `fieldLabel`, `choiceText`, `signPage` and `longAnswerCount` (AC8,
  from `layoutForm`'s `pageOfField` and `grown`), `estimatedPdfBytes`
  (150 KB and 250 KB a photo, one place), `packageSectionsText`,
  `packageCountsText`, `aboutSizeText` (AC6), `yearHasAnswers`.
- `lib/core/catalog/form_fonts_provider.dart` (new): `formFontsProvider`,
  the five bundled fonts' metrics read once from the asset bundle (S06-13
  can reuse it).
- `lib/core/app/report_providers.dart`: `yearFormPagesProvider` (the
  year's `layoutForm` of `printedValues`, again when the report changes;
  null while fonts or report load) and `earlierAnswersYearProvider`
  (S06-9's offer and menu).
- `lib/features/reports/report_screen.dart`: under the property's name,
  "Before you build", "The form", "The package", then "Export CSV" (design
  6.1's order). The advice is `reportAdvice` with the layout's
  unprintable places, page count and long answers, and the estimate as
  `pdfBytes` (the 20 MB advice before a build).
- `lib/features/reports/advice_list.dart` (new): each advice through
  `AdviceView` (source, "Recommendation" and "Based on", or the note).
- `lib/features/reports/form_review.dart` (new): the form by part. A part
  whose one item repeats its title (I, II, III, V) is headed by that
  item's tile; each item's tile opens its editor (S06-9). Part I's lines
  each with "Edit in Property details" (pushes Property details); Part
  II's seven boxes with the reading and the unplanned work hint; Part IV
  by activity: open items with their fields, then the lines of their own,
  then "Not done this year (n)" (an `ExpansionTile`, closed); Part V's
  attachments, then "The signature and date are left blank, for you to
  sign in ink." and, once laid out, "Sign and date: page 9".
- `lib/features/reports/package_section.dart` (new): the three lines.
- `test/features/reports/report_screen_test.dart` (S06-7's tests,
  adapted, nothing loosened): "Export CSV" is now after the review, so
  the taps scroll to it first (`tapExport`); the two "name under the
  title" checks find the name in its keyed line, as Part I now repeats it
  as the tract's name; AC5's second tap waits for the message to go, as
  the SnackBar covers the screen's last button.
- `test/support/system_bar_surfaces.dart`: the "Annual report" row's
  `shows` is "Before you build" ("Export CSV" isn't built when the screen
  opens).

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `features/reports/report_screen_test.dart`, "S06-8 AC1" (2): sourced advice followed by "Source: …", a Recommendation between its label and "Based on: …", a note alone, the revision last; every button and tile enabled from top to end |
| 2 | `features/reports/form_review_test.dart`, "S06-8 AC2" (4): Part I's nine links and one opening Property details; Part II's order, readings ("In progress: 12.5 of 60 acres", "Met", "Not started", "Not in plan"), boxes and the hint; Part IV's open items, "Not done this year (7)" and "(5)" (an answered item opens), a closed item's editor; Part V's box and ink line, no certification. `core/domain/report/report_review_test.dart` (3): `showsOpen`, `showsField`, `fieldLabel`, `choiceText` |
| 3 | `form_review_test.dart`, "S06-8 AC3": the five sources on one screen; `report_review_test.dart`: the same, and none for the year and Part V's attachments |
| 4 | `form_review_test.dart`, "S06-8 AC4": "Not on TPWD's list for this activity" on a catalog practice with no item and on the plan's own words; "may belong here" and "Put it here" on both riparian candidates, none on brush management |
| 5 | `form_review_test.dart`, "S06-8 AC5": 2025 shows the line in Part I; 2026 doesn't |
| 6 | `report_screen_test.dart`, "S06-8 AC6" (2): ten photos and a receipt, "Sections: Form, Cover and index, Summary, Work by activity, Photos, Supporting documents", "10 photos, 1 document", "About 3 MB"; 2025 with nothing. `report_review_test.dart` (2): 31 photos "About 8 MB", rounding |
| 7 | `report_screen_test.dart`, "S06-8 AC7": an entry, an answer and the county changed while open |
| 8 | `form_review_test.dart`, "S06-8 AC8" (3): "Sign and date: page 9" on the blank form; twenty lines in Part V's box leave TPWD's notice alone on page 10, still page 9, with "One answer is longer than its blank. The form will have 10 pages, not 9."; three long answers ("Three answers …", page 11) and "☐" listed. `report_review_test.dart` (3) |
| 9 | `report_screen_test.dart`, "S06-8 AC9" (2, 2026 and 2025): 320 dp, 200% text, scrolled top to end with each closed group opened (seven), tap-target guidelines at every step, no exception |

*Readings and questions*

1. **For the analyst: texts the table doesn't give.** "1 photo, 1
   document" and "0 photos, 0 documents" (the table's plural example);
   "About 1 MB" for anything under 1.5 MB (whole megabytes, rounded, at
   least 1, as the advice rounds); after "Put it here" the item shows the
   practice's description (the plan's words) above "Take it out", so two
   practices in one item can be told apart.
2. **For the analyst: no source line for the year and Part V's
   attachments** (S06-6's reading 7: `FormValueSource.report`): none of
   design 6.1's five fits; a sixth ("From this report"?) would be new
   text.
3. **Which items open** (AC2): work, an answer, any value the log or the
   map gives (so predator control's activity-wide "Additional
   Information" opens when the activity has work), or a practice that
   may belong there. The rest are closed.
4. **Part I's links** are on all nine lines, the year's included (AC2's
   "each"). Part II's reading is under the box's label, not beside it,
   for 320 dp.
5. **A practice that may belong in several items**, on its own line,
   isn't labeled "Not on TPWD's list for this activity" (it is on the
   list, twice or more); its candidates say "may belong here".
6. **The page to sign** shows once the fonts are loaded (a moment after
   the screen); a form file without `layout` shows none.
7. **"Export CSV" is at the end** (design 6.1), below "The package". A
   SnackBar covers it for four seconds after a message.

### S06-9 Editing answers, and "Start from last year"

Status: Done (QA Sprint 6 round 5: D06-2 fixed; AC1 to AC9 pass, with the 2026-12-10 changes to AC1 and AC4; observation 18)
Traces: RPT-9, RPT-10, NFR-5, NFR-14, NFR-15, D31, D41, D42, D45, D48, D50; design 6.1, 6.6

As a landowner, I want to fill in the parts of the form only I know, and
start from last year's answers, so that each year I change only what
changed.

**Acceptance criteria**

1. Given an item, when it is tapped, then its editor shows its fields by
   kind (a box for `check`, one choice among options for `choice`, a line
   for `text`, a box of several lines with a counter for `longText`, and
   a field of a kind this build doesn't know as its label only), with the
   app's value where there is no answer, and validates as the user types,
   with the error under the field ("Use 200 characters or fewer"); a
   `choice` can be cleared: tapping the chosen option again shows
   neither, and Save writes empty, while "Use the app's value" still
   writes null. (Updated on 2026-12-08 for Q228.) The counter reads
   "12/2,000": the user-perceived characters typed, then the limit with
   its comma, as the error writes it (updated on 2026-12-10: S06-9's
   reading 2; as built it is Flutter's "12/2000", and the next fix sets
   it). [widget]
2. Given changes, when Save is tapped, then only the changed fields are
   written (S06-4 AC3) and the editor closes; when the user leaves with
   changes, then "Discard changes?" asks first, through the form session
   (D42, D31). [widget]
3. Given a field with an answer, when "Use the app's value" is tapped,
   then the field shows the app's value, and Save writes null. [widget]
4. Given a year with no answers and an earlier year with an answer that
   "Start from last year" copies, then "Start from 2025's answers" shows
   (2025 being the latest such year, S06-4 AC5), and only then; given
   2025 with only answers that don't copy (Part I's phone) and 2024 with
   one that does, then the offer and the menu name 2024; given no
   earlier year with an answer that copies, then neither shows (updated
   on 2026-12-10: QA's round 4, observation 15; the next fix, with
   D06-2's); when it is tapped, then the answers are
   copied, "Copied 37 answers from 2025." shows, each copied answer shows
   "Copied from 2025" until it is edited or "Keep" is tapped, and the
   advice counts those left; the menu's "Copy answers from 2025" fills
   only fields still unanswered. [widget]
5. Given a refused write, when Save is tapped, then its message shows
   and the editor stays open with what was typed (D45). [widget]
6. Given a save or a copy that finishes after the screen was left, then
   it changes nothing on screen and shows nothing (D48). [widget]
7. Given a candidate item for a practice with several, when "Put it here"
   is tapped, then `yes` is written to that item's `item_for` answer
   (`pwd888.item_for.<catalogKey>.<itemKey>`) and the item shows the
   practice's work; given an item the practice was put in, when "Take it
   out" is tapped, then `no` is written and the item is a candidate again
   ("may belong here"); and putting the practice in a second candidate
   leaves it in the first. (Updated on 2026-12-08 for Q228, answered.)
   [widget]
8. Given the editor at 320 dp wide and 200% text, then nothing overflows
   and every target is at least 48 dp; the editor is on the guard list.
   [widget]
9. Given Part V, then no editor offers the `certification` item, so
   `pwd888.certification.date` can't be typed in the app: the date is
   left for ink (design 7). (New on 2026-12-08: QA's round 1,
   observation 4.) [widget]

**Notes for the developer**

- **Files:** `features/reports/item_editor_screen.dart` (new; a form
  with a session, D42), `form_review.dart` ("Keep", "Put it here", the
  offer), `report_screen.dart` (the menu), `surface_scan.dart`.
- Part I's lines are edited here too: an answer holds for this year only.
- Save passes what the editor opened with beside what it has now (D41).
- **The next fix, beside D06-2's** (added on 2026-12-10 by the
  analyst, from QA's round 4 and the readings; QA retests these with
  S06-9):
  1. **Observation 15** (AC4, S06-4 AC5): `latestEarlierYear` takes
     the latest earlier year with an answer the copy takes, so the
     offer, the menu and `earlierAnswersYearProvider` never name a year
     that copies nothing. QA's "QA S06-9 AC4 (round 4, as built,
     observation 15) …" (`form_review_qa_test.dart`) is deleted and
     replaced by a test of AC4's 2025-then-2024 case (T3); S06-4's
     "a latest year with nothing that carries copies 0" in
     `report_service_test.dart` changes to the year passed over.
  2. **The year's Part I line** loses "Edit in Property details"
     (S06-8 AC2, as updated).
  3. **The counter** reads "12/2,000" (AC1, as updated), through the
     field's `buildCounter`, counting user-perceived characters as
     Flutter's counter does.

  Nothing stored changes, and no text but the counter's.

**Handoff (developer, 2026-12-10)**

Built on `512c06f` with S06-8 in the same tree. No package, no schema
change; the only writes are S06-4's (`saveAnswers`, `writeAnswer`,
`keepAnswer`, `startFromYear`).

*What changed* (paths under `app/`)

- `lib/features/reports/item_editor_screen.dart` (new):
  `ReportItemEditorScreen`, a form with a session (D42) and a
  `DiscardGuard`, titled with the item's title (and the title again in
  the body, as the bar cuts a long one). Fields by kind, nested ones
  indented, TPWD's `group` heading once: a `CheckboxListTile`; a
  `ChoiceChip` for each option (tapping the chosen one again chooses
  neither, `''`); a line; a box of 3 to 10 lines with Flutter's counter
  (`maxLength` 2,000, never enforced); a kind this build doesn't know as
  its label. Errors as typed (`maxLengthError`, trimmed, "Use 200
  characters or fewer"). Under a field with an answer, "Use the app's
  value"; under a copied answer as opened, "Copied from 2025". Save:
  `validateAndReveal`, then `saveAnswers(opened:, values:)` (D41), then
  closes; refused: "The answers couldn't be saved." and it stays (D45).
- `lib/core/app/app_routes.dart`, `lib/app.dart`: `reportItem(propertyId,
  year, itemKey)`, `/properties/<id>/annual-report/items/<itemKey>?year=
  2026`, a child of the report's route. No year, the certification (AC9)
  or an item the form doesn't have: "Page not found".
- `lib/features/reports/form_review.dart`: "Start from 2025's answers"
  with its line, at the top of "The form", while the year has no answer
  (`yearHasAnswers`) and an earlier year has (AC4); "Keep" under each
  copied answer; "Put it here" and "Take it out" on each candidate
  (`FilledItem.candidates`, so never on a practice the form lists in one
  item: Q233's reading).
- `lib/features/reports/report_screen.dart`: the menu (a
  `PopupMenuButton`, so no new `showMenu` for the scan) with "Copy
  answers from 2025" whenever an earlier year has answers; the offer and
  the menu are one call, `startFromYear`, which fills only unanswered
  fields, then "Copied 37 answers from 2025." / "Copied 1 answer …" / "No
  answers to copy from 2025.". Keep, Put and Take write through S06-4's
  repository. All four go through `_writeAnswers`: after the wait, `if
  (!asked.still) return;` (D48; S05-18's scan of `lib/features/reports`
  passes with no exemption); a refusal or failure shows "The answers
  couldn't be saved.".
- `lib/core/widgets/form_session.dart` (**shared by every form**): a
  refusal that answers after the form has gone shows nothing; it was
  shown through the app's messenger over whatever replaced the form.
  Found by "S06-9 AC6: … a save that then is refused …", which failed
  before the change (a SnackBar on Home).
- `test/support/system_bar_surfaces.dart`: the row "Annual report: an
  item's editor", scan key `route '/properties/:propertyId/annual-report'
  > 'items/:itemKey'`, `shows` the editor's Save.
- `test/support/report_review_helpers.dart` (new): `ReviewWorld` (the app
  with the bundled form and fonts, a ranch whose plan fills Part IV each
  way the review shows), `HeldAnswerRepository` and `HeldReportService`
  (refuse or hold), `showInReview`, `tapInReview`,
  `expectReviewGuidelines`.

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `features/reports/item_editor_screen_test.dart`, "S06-9 AC1" (4): the title, a box, a line and a box of several lines with "n/2000", each with the app's value; 201 "é" and 2,001 characters show their errors as typed, nothing cut, Save blocked; a choice: Yes, No, No again is neither, Save writes `''`, then "Use the app's value" writes null; a kind the build doesn't know (the form given with `drawing`) is its label only |
| 2 | `item_editor_screen_test.dart`, "S06-9 AC2" (4): only the two changed fields written, closed, "You wrote this" on the review; no change writes nothing; Back with no change asks nothing, with a change "Discard changes?", "Keep editing" keeps the text, "Discard" writes nothing; a box checked and cleared again asks and writes `no` |
| 3 | `item_editor_screen_test.dart`, "S06-9 AC3": a line and a box answered; each shows the app's value and Save writes null; the review shows 12.5 again |
| 4 | `report_screen_test.dart`, "S06-9 AC4" (4): the offer only with 2025's answers and none in 2026 (not on 2025's own screen), with its line; "Copied 2 answers from 2025." (Part I's phone and an item's own box not copied), each "Copied from 2025", the advice "2 answers …"; "Copied 1 answer from 2025."; the menu fills only the unanswered field, then "No answers to copy from 2025.". `form_review_test.dart`, "S06-9 AC4": "Keep" clears the mark and the advice says "1 answer …". `item_editor_screen_test.dart`, "S06-9 AC4": the mark in the editor until edited; Save clears it |
| 5 | `item_editor_screen_test.dart`, "S06-9 AC5": the message, the editor open with "13", nothing written, then Save works; `report_screen_test.dart`, "S06-9 AC5": a refused copy; `form_review_test.dart`, "S06-9 AC5, AC6": a refused "Put it here" |
| 6 | `item_editor_screen_test.dart`, "S06-9 AC6" (3): Back while saving says "Saving…" and the editor stays; with the app sent to Home while it saves, a save that ends, and one that is refused, show nothing and change nothing on screen. `report_screen_test.dart`, "S06-9 AC6" (2): a copy after Back, and after the Plan screen was opened over it. `form_review_test.dart`: "Put it here" after Back |
| 7 | `form_review_test.dart`, "S06-9 AC7" (2): "Put it here" writes `yes`, the box is checked from the practice's work and its own line goes; a second candidate leaves the first `yes`; "Take it out" writes `no` and "may belong here" is back. Q233: no Put or Take on brush management, whose `item_for` answer `no` changes nothing |
| 8 | `item_editor_screen_test.dart`, "S06-9 AC8" (3): brush management, the watering facilities (38 fields) and Part III at 320 dp and 200% text, scrolled to the end, guidelines at every step. The guard list's row (S04-43's tests pass) |
| 9 | `form_review_test.dart`, "S06-9 AC9": no tile for the certification and its route is "Page not found" |
| — | `core/domain/report/report_review_test.dart`, "S06-9 AC4" (2): `yearHasAnswers` and the texts |

*Runs* (S06-8 and S06-9, one tree)

- `flutter analyze`: no issues. `dart format --set-exit-if-changed lib
  test tool`: 0 changed.
- The committed shards (T4), two at a time: shard 1 of 3, 248 files,
  3,515 passed, 3 skipped (30:03, beside shard 2); shard 2, 247 files,
  3,320 passed, and `core/data/write/write_path_analyzer_test.dart`'s
  three did not complete (the kernel killed the analyzer for memory
  while two shards ran); run alone after, its 3 passed (1:09); shard 3,
  247 files, 3,569 passed, 9 skipped (27:55).
- `TZ=Australia/Sydney flutter test test/features/reports/
  test/core/domain/report/report_review_test.dart test/core/widgets/`:
  221 passed.

*Readings and questions*

1. **Any touch makes an answer:** a box checked and cleared writes `no`,
   a choice chosen and unchosen writes `''`, a line typed back to the
   app's value writes that text. Only "Use the app's value" goes back to
   null. So "Discard changes?" asks after any touch.
2. **For the analyst: the editor's Save** is "Save", as the other editors
   say it; the table names none. The box's counter is Flutter's ("12/2000",
   no comma). Its load failure reuses S06-7's "This year's report couldn't
   be loaded." (S06-7's reading 1) or About's form message.
3. **A failed copy, "Keep", "Put it here" or "Take it out"** shows "The
   answers couldn't be saved." (the table gives it for a save).
4. **The menu** offers "Copy answers from 2025" whenever an earlier year
   has answers, while the offer shows too; the two are one call.
5. **D48 in the editor:** Back can't leave while it saves ("Saving…",
   D42), so AC6 is shown with a navigation that replaces the app (as a
   restore or a tapped reminder could); the `FormSession` change above
   covers every form.

**Fixed D06-2, with the next fix's three changes (developer,
2026-12-10, on `a343b66`).** No package, no schema change, nothing
stored changes.

*D06-2* (AC2): in
`app/lib/features/reports/item_editor_screen.dart`, `_textError` now
takes the field's key and checks a line's length only while it holds an
answer (`_answers[key] != null`). A line showing the app's value, which
Save doesn't write, never blocks Save; a line the user types in becomes
an answer and is checked as before (AC1's tests unchanged). Tests: QA's
two "QA S06-9 AC2 (round 4, D06-2): …" tests have their `skip` removed,
and "QA S06-9 AC1 (round 4, D06-2, as built): …" is deleted (T3), in
`app/test/features/reports/item_editor_screen_qa_test.dart`; new in
`app/test/features/reports/item_editor_screen_test.dart`, "S06-9 AC3
(D06-2): a line typed past its 200 characters shows its error; "Use the
app's value" brings back an app value longer than 200 characters with
no error, and Save writes null and closes". All three failed with the
fix reverted and pass with it.

*Observation 15* (AC4, S06-4 AC5): `latestEarlierYear`
(`app/lib/core/data/report_service.dart`) takes the latest earlier year
with a live, non-null answer that reads as one and whose key the form
marks `carry`, the same test `startFromYear` copies by; so the offer,
the menu and `earlierAnswersYearProvider` (its doc comment in
`app/lib/core/app/report_providers.dart`) never name a year that copies
nothing. Tests: QA's "QA S06-9 AC4 (round 4, as built, observation 15)
…" is deleted from `form_review_qa_test.dart` (T3); new in
`form_review_test.dart`, "S06-9 AC4: with 2025's only answer one that
doesn't copy (Part I's phone), neither the offer nor the menu shows;
with 2024's answer that copies, both name 2024, and the copy takes it
from 2024". In `app/test/core/data/report_service_test.dart`, S06-4's
"it takes the latest earlier year even when that year has nothing that
carries …" (copied 0 from 2025) is now "a latest year with nothing that
carries is passed over for the year before it with an answer that
copies" (copied 1 from 2024), and "with earlier answers but none that
carries, there is no earlier year: it writes nothing and gives null" is
new.

*The year's Part I line* (S06-8 AC2): `form_review.dart` gives Part I's
lines "Edit in Property details" except the field whose fill rule is
`year` (`FillRuleName.year`, read from the form's file rather than a
key). The test "S06-8 AC2" (`form_review_test.dart`) now holds the year's
line with its value and no link, and eight links in all.

*The counter* (AC1): the box of several lines has `buildCounter`, which
shows `characterCounterText` (new in `app/lib/core/domain/text_input.dart`,
`formatNumber` on both sides): "12/2,000", "2,001/2,000". It counts as
Flutter's counter does (user-perceived characters, untrimmed), is gray
(`onSurfaceVariant`, `bodySmall`) and red past the limit, and a screen
reader hears Flutter's "n characters remaining". Tests: "S06-9 AC1"'s
first test reads "n/2,000"; its second, "Cafe" with a combining accent
and seven letters reads "12/2,000", and 2,001 characters "2,001/2,000";
`app/test/core/domain/text_input_test.dart` (new) for the text.

*Runs:* `flutter analyze`: no issues; `dart format --set-exit-if-changed
lib test tool`: 0 changed. The committed shards (T4), one at a time,
751 files: shard 1 of 3, 251 files, 3,754 passed, 3 skipped (18:27);
shard 2, 250 files, 3,333 passed, 1 skipped (20:09); shard 3, 250
files, 3,419 passed, 8 skipped (22:47). 10,506 passed, 12 skipped (round
3's 12; D06-2's 2 are no longer skipped). Status left for QA.

### S06-10 The form's pages: layout, growth, fonts and characters

Status: Done (QA Sprint 6 round 3; observation 14 on the fonts' source)
Traces: RPT-1, RPT-2, RPT-9, D49 (as amended, Q232), D52, D53, O62, O64, O65, Q230, Q231; design 5.7, 6.4, 6.5, 6.7

Pure Dart in `core/domain/report/`, and five font assets. Needs S06-17,
and S06-19 for AC5 and AC12. (Updated on 2026-12-08 for the design
pass: AC1, AC2, AC5 and AC7 changed; AC12 to AC14 are new.)

**Acceptance criteria**

1. Given the five bundled font files (Liberation Sans regular, bold,
   italic and bold italic, and Liberation Serif regular, version 2.1.5,
   2,044,108 bytes in all, each file's size and SHA-256 recorded and
   checked), when `FontMetrics` reads one, then it gives which
   characters the file has, each one's width and a line's pitch, from
   the file's own tables (`cmap`, `hmtx`, `head`, `hhea`); known widths
   of sample strings in each of the five are pinned, and the pitch is
   pinned at 12.65 pt at 11 pt in each Sans face, and at 13.80 pt at
   12 pt and 11.50 pt at 10 pt in Serif. Given the layout's type names,
   then `Arial` maps to Liberation Sans and `Times New Roman` to
   Liberation Serif, each file picked by `face`, and a face that isn't
   bundled (the year's Times New Roman bold) to its family's regular
   file. (Updated on 2026-12-08: the pitch and the mapping, design 6.5
   and 6.7; D49's amendment, Q232; Q230.) [unit]
2. Given the bundled form with no answers, when `layoutForm` lays it out,
   then it gives nine pages, and against S06-17's reference table each
   row of design 6.7's "what matches means" holds, one test each: each
   block on its page; each label's start within 0.5 pt, its baseline
   within 0.25 pt and each of its words within 0.75 pt, in the same face
   and size; each rule, side border and band within 0.5 pt, its thickness
   within 0.1 pt and the same gray; each box's corners within 0.5 pt and
   its size within 0.25 pt; the logo's box within 0.5 pt; TPWD's footer
   on every page. The nine pages come from design 6.7's seven rules (the
   five, rule 3's chain and floating rows, and rules 6 and 7), as
   S06-17's `flowForm` gives them; the test also holds that page 9's
   blocks end at 726.88 pt and that without rule 7 the blank form has
   ten pages, so the day Q226's PDF changes the heights, the test says
   the rule has stopped acting. (Updated on 2026-12-08: rule 7.) [unit]
3. Given the blank form's layout, then what it places is the reference
   table's list, item for item, with nothing added. [unit]
4. Given each blank in turn with a one-character answer, then every other
   item stays where the blank form has it; given each box checked, then
   an X in 8 pt is centered in it and nothing moves. [unit]
5. Given an answer of n lines in a blank with its `room` (S06-19), then
   its row grows by `max(0, n × pitch − room)`, the greatest over the
   row's blanks, and the things in the row move by their `hold` (design
   6.7, "How much a row grows"). With the numbers taken from the
   layout's `room`, it is shown for: a blank with room for one line (the
   second line adds one pitch and the first line stays on its
   baseline); a bottom-held blank with spare room (the row grows by less
   than a pitch and the last line sits on the rule); Part I's "Current
   mailing address" (centered: the label moves down by half the growth
   and the lines stay centered); the account number (floating, Liberation
   Serif at 12 pt, 13.80 pt between lines: its growth is added to the
   "Part I" line's block, and Part I's table moves down by it); the year
   (four lines fit before the title row grows); and Part V's box (17
   lines move nothing; the 18th grows the box by what it needs). In
   each, every later block moves down by the growth and no earlier block
   moves. (Rewritten on 2026-12-08 for design 6.7's "How much a row
   grows" and D49's amendment, Q232. It replaces "grows by exactly one
   line's pitch", which holds for 31 of the 167 blanks. *Needs S06-19.*)
   [unit]
6. Given answers, then lines break at spaces, a word wider than its blank
   breaks between letters, a typed line break starts a line, and no line
   is wider than its blank. [unit]
7. Given design 6.7's five rules for where a page ends, then: the four
   section rows ("2. Erosion control", "3. Predator control", "6.
   Providing supplemental shelter", "7. Census") start a page whatever
   the answers; a block that doesn't fit moves whole, and a heading moves
   with the block it stays with; a block that may split, and one taller
   than a page, divide between lines with their borders on both parts;
   every page has the footer and the numbers run on; a long answer
   under habitat control gives ten pages, pages 4 on unchanged but for
   their numbers; and design 6.7's added rules hold. Rule 3's chain: a
   chain of `keepWithNext` blocks moves together, never across a forced
   page start, and a group that wouldn't fit on an empty page is flowed
   block by block. Rule 3's floating rows: a floating row is on its next
   block's page, placed from that block's top, and is never divided.
   Rule 6: b14's 12 pt `spaceBefore` is dropped when a long Part I
   answer pushes "Part II" to the top of page 2, and kept otherwise.
   Rule 7: a filled-in form whose notice ends within 13.8 pt of 720 has
   no extra page; when the notice itself doesn't fit, it starts a page
   and the count includes it. (Updated on 2026-12-08: rules 3, 6 and 7,
   from S06-17's `flowForm`.) Rule 7 comes before rule 2: given a small
   layout whose last block draws nothing and is marked in the form's
   file as starting a page, then that block opens no page, and the page
   count is still the page of the last block that draws. (Updated on
   2026-12-10: the architect's round 3, Q234 closed "Yes"; design 6.7,
   rule 7. `layoutForm` already does it, "Rule 2, and rule 7" in
   `form_layout.dart`; QA adds the test in its round of S06-10.) [unit]
8. Given the longest allowed value in every field, with a typed line break
   after every character in one `longText`, then the layout finishes
   within 5 seconds in CI, every character of every answer is on the
   pages in order, and nothing but the footer is placed outside the text
   area (72 to 720 pt). [unit]
9. Given text, then the printable-text function replaces each character
   the fonts lack with "?", returns what it replaced and where, and
   leaves the rest unchanged, taking its coverage from `FontMetrics`.
   [unit]
10. Given the Licenses page, then it has an entry for the Liberation
    fonts with the SIL Open Font License 1.1, naming the five files.
    [widget]
11. Given `core/domain/report/`, then `layoutForm`, `FontMetrics` and the
    printable-text function import nothing outside the domain (the layers
    test). [unit]
12. Given any growth, then no border opens: each upright rule (`stretch`,
    S06-19) and side border that met the rules above and below it on the
    blank form still meets them. Shown on Part I's rows and on one Part
    IV row with upright rules. (New on 2026-12-08: design 6.4,
    `stretch`. *Needs S06-19.*) [unit]
13. Given answers, then `layoutForm` returns, beside the pages, the page
    each field is drawn on and which answers made a row grow; S06-8 AC8
    (the page to sign, from `pwd888.certification.date`'s page) and the
    advice (answers longer than their blanks) read them. (New on
    2026-12-08.) [unit]
14. Given the form file's `layout`, then the parser reads it into domain
    types with design 6.4's tolerance: a property it doesn't know is
    ignored; a drawn thing whose first name it doesn't know is skipped; a
    `hold`, `font` or `face` it doesn't know reads as `top`, `Arial` and
    `regular`; a blank without `room` reads as one line's pitch; and a
    block, or a known drawn thing, without its required numbers makes the
    file unreadable. (New on 2026-12-08: design 6.4, "The file's names,
    format 1".) [unit]

**Notes for the developer**

- **The fonts** come from the Liberation fonts' 2.1.5 release (Red Hat,
  SIL OFL 1.1); record the download's address and each file's SHA-256 in
  the handoff and beside the license text. About 2.0 MB for the five
  (O65). They are assets, not packages.
- `layoutForm(form, values, fonts)` takes the form's file, each field's
  value by key and the fonts' widths as plain values (design 6.5); it
  doesn't wait for S06-6.
- Measured with `FontMetrics`, so what is laid out is what S06-11 draws
  (S06-11 AC3 holds the two equal).
- The "stated time" of AC8 is the analyst's: 5 s in CI, where the spike
  laid out 26,552 characters in 240 ms. The handoff records the time
  measured.
- Name the 27 `computed` blocks in the handoff (S06-17's handoff lists
  them: the 14 rows and the 13 paragraphs around them): the match on
  them is to the rule, not to Word. (Updated on 2026-12-08.)
- **Q230** (a sixth font file, so the year prints in bold) is the
  owner's. Meanwhile: five files, and the year prints in Liberation
  Serif regular at 10 pt (AC1's mapping). If the answer is yes, a sixth
  file, Liberation Serif Bold (2.1.5, 370,196 bytes), is added with its
  size and hash, its line in the mapping and its name on the Licenses
  page (AC10), and AC1 pins the year's face in it. Nothing stored and
  nothing in the form's file changes either way. (Added on 2026-12-08.)
- **Q231** (print an empty tenth page if Word's PDF has one?) is the
  owner's. Meanwhile: no; rule 7 stands. (Added on 2026-12-08.)
- **`core/catalog/form_file.dart`** is changed by S06-4 too (Developer
  1, the reserved `item_for` keys): agree the order with Developer 1.
  The layout's names, and how each is read, are design 6.4's table,
  "The file's names, format 1" (QA's round 1, observation 5); none is
  renamed (D6). (Added on 2026-12-08.)
- **"Without rule 7, ten pages"** (AC2): no seam is named. The
  developer chooses how the test turns rule 7 off (for example a
  parameter used only by tests) and says which in the handoff. (Added
  on 2026-12-08.)

**Handoff (developer, 2026-12-08)**

Built on `448a623` with S06-19. Every criterion has its tests and they
pass. **One open item, the fonts' source:** the release download was
refused, and the five files are Debian's copies of Liberation 2.1.5 from
this machine (below). The main session decides whether that is enough
for QA or waits for the release's own files.

*The fonts: where they come from*

- **The download was blocked.** The release's ttf tarball,
  `https://github.com/liberationfonts/liberation-fonts/files/7261482/liberation-fonts-ttf-2.1.5.tar.gz`
  (release 2.1.5 of `github.com/liberationfonts/liberation-fonts`), was
  refused by the session's proxy: host **github.com**, HTTP 403, "This
  GitHub API path is not available: sessions are bound to their
  configured repositories" (`gh api` on the repository gave the same).
  Not retried by another route.
- **What was used instead, as a stand-in:** the five files of Debian's
  package `fonts-liberation` 1:2.1.5-3 (`/usr/share/fonts/truetype/liberation/`
  on this machine; Debian's changelog: "New upstream version 2.1.5"),
  copied unchanged. Each file's own name table says "Version 2.1.5" and
  "Licensed under the SIL Open Font License, Version 1.1"; the sizes are
  the architect's figures exactly (the architect's figures were read from
  these same files: `arch-s06-r1-fonts.py` reads "the Liberation files on
  this machine"). Not shown: that they are byte for byte the release
  tarball's (Debian may build them from the sources).
- **Sizes and SHA-256** (recorded in `FormFontFile`, beside the license
  text in `assets/licenses/liberation-fonts-ofl-1.1.txt`, and checked by
  a test):

| File | Bytes | SHA-256 |
| --- | --- | --- |
| `LiberationSans-Regular.ttf` | 410,820 | `4659bc0c58c5028dd488ec928d41d9265db43d9b669fc14ca8b0832daca7b144` |
| `LiberationSans-Bold.ttf` | 414,568 | `3973aa5054fb467dd5627245d3dc82e37bf16fe075756156a570455871351582` |
| `LiberationSans-Italic.ttf` | 415,920 | `830c5fa600505fb4c1a271b4271c53c44bae43f492b2a240d0e98a3a7a380121` |
| `LiberationSans-BoldItalic.ttf` | 409,108 | `c80fa7f2ffa0e01d4d8dcd6a6d1e43eda665222d1b4db597dde1174c456006cf` |
| `LiberationSerif-Regular.ttf` | 393,692 | `705903ae1382f0150f115d6f10a30f5b2f3d6ade649c474afe6366c39174fb65` |

  2,044,108 bytes in all. **When github.com is reachable:** fetch the
  tarball into a new scratch folder, compare the five files; if any
  differs, replace the asset and its size and hash in `FormFontFile`, the
  license file and `font_metrics_test.dart` (the widths, the pitch and
  every layout test should not move: same version, same tables).
- The license file holds the fonts' copyright lines (from the files' own
  name tables), the release's address, the five files with sizes and
  hashes, and the SIL Open Font License 1.1 unchanged (SIL's text, one
  paragraph to a line).

*What changed*

- `app/assets/fonts/` (new, the five files) and
  `app/assets/licenses/liberation-fonts-ofl-1.1.txt` (new);
  `app/pubspec.yaml`: `assets/fonts/` (read as bytes, not a font family
  of the screens). No package added.
- `lib/core/domain/report/form_page_spec.dart` (new): the layout's types
  (the page, the footer, blocks, and the eight drawn things; `FormHold`
  with `stretch`; `FormType` as Word names it). `form_definition.dart`:
  `FormDefinition.layout` (optional, null when the file has none).
- `lib/core/catalog/form_page_file.dart` (new): `parseFormPageSpec`, design
  6.4's tolerance. `lib/core/catalog/form_file.dart`: **only** two
  imports, the doc comment's sentence on `layout`, `layout:
  _layout(decoded)` in the constructor call and the three-line `_layout`
  function after `parseFormDefinition`; the code that reads `parts` is
  untouched, for Developer 1's S06-4 merge.
- `lib/core/domain/report/font_metrics.dart` (new): `FontMetrics` (reads
  `cmap` formats 4 and 12, `hmtx`, `hhea`, `head`, `OS/2`'s cap height,
  `name`), `FormFontFile` (the five assets with size and SHA-256),
  `fontFileFor` (the mapping) and `FormFonts`.
- `lib/core/domain/report/printable_text.dart` (new): `printableText`.
- `lib/core/domain/report/form_layout.dart` (new): `layoutForm`,
  `wrapText`, and what they return: `FormPages` (pages, `pageOfField`,
  `grown`, `unprintable`), `FormPage`, `PlacedBlock` and the placed items
  (`PlacedText` with its role and font file, `PlacedBlank`, `PlacedBox`,
  `PlacedRule`, `PlacedUpright`, `PlacedBand`, `PlacedLogo`).
- `lib/core/app/app_licenses.dart`: a second entry, "Liberation Fonts".
- Tests (new): `test/core/domain/report/form_layout_test.dart` (36),
  `font_metrics_test.dart` (9), `printable_text_test.dart` (5),
  `test/core/catalog/form_page_file_test.dart` (10),
  `test/core/app/app_licenses_test.dart` (2), and the helper
  `test/support/forms/form_fonts.dart`. Changed:
  `test/core/domain/no_flutter_imports_test.dart` (AC11, 1 test);
  `test/core/catalog/form_file_test.dart` (S06-2 AC2's "a file with a
  layout is read too" now gives a minimal valid layout, as AC14 makes a
  layout without its page unreadable, and checks `layout`);
  `test/features/settings/about_symbols_test.dart` (S04-6 AC10's "one
  entry" finds the icons' entry among two, still first, and evicts the
  fonts' license too); `test/support/system_bar_surfaces.dart` (the
  Licenses surface evicts the fonts' license after each test, as it does
  the icons': without it the page's second opening in a file waited for
  a load cached by the first and S04-43's three later Licenses cases
  failed, found by the first shard 2 run).

*How each criterion is shown*

- **AC1:** sizes, hashes, the folder's contents and 2,044,108 bytes;
  each name table's version, license and copyright; units per em and
  `hhea` read from each file; pitch 12.65 at 11 pt in the four Sans
  faces, 13.80 at 12 and 11.50 at 10 in Serif (1.149902 em in all five);
  14 sample widths at 11 pt across the five files and three at 8, 10
  and 12 pt, read independently with a
  short Python reader of `cmap` and `hmtx` (in the session's scratchpad,
  `dev2-s06-1910-scripts/fontcheck.py`); coverage (accented letters,
  euro, dashes, curly quotes and the en space yes; emoji, Chinese and
  U+FFFD no); bytes that aren't a font refused. The mapping: Arial by
  face to the four Sans files, Times New Roman in every face to Serif
  regular, the bundled year (Times New Roman bold) to Serif regular.
  **Q230:** a sixth file is one more `FormFontFile` value, one line in
  `fontFileFor` (the `(timesNewRoman, bold)` case above the fallback),
  and its name in the license file; AC1's test would then pin the year
  in it.
- **AC2:** one test each: blocks on their page and top (and every page's
  content bottom) as the reference has them; labels (start within 0.5,
  baseline within 0.25, same face and size); **words within 0.75 of
  where TPWD's PDF starts them**; rules, sides, upright rules and bands
  (0.5, thickness 0.1, the same gray); boxes (corners 0.5, size 0.25);
  the logo; the footer on every page (the number centered on 306 in
  Serif). On the blank form every number is the reference table's, to
  floating-point error (worst 2e-13 pt). **Words:** the reference
  table had no word positions, so S06-19 now writes them for the 307
  measured labels of two or more words, from TPWD's PDF of the PWD-885.
  Measured on that PDF, Word puts each word at the label's start plus the
  fonts' unrounded widths (787 words of regular-face labels, worst 0.20
  pt), not at widths rounded to its 0.06 pt grid (worst 0.77 pt, on the
  notice's 7 pt line), so the layout uses the unrounded widths. The 27
  computed blocks have no PDF words to match: their labels are held by
  start and baseline only.
- **AC2 and rule 7:** page 9's blocks end at 726.88; **without rule 7
  the blank form has ten pages**, the tenth holding only b328 and the
  footer, pages 1 to 9 unchanged. **How the test turns rule 7 off
  (gap 17):** `layoutForm(form, values, fonts, noEmptyLastPage: false)`,
  a named parameter that defaults to true; only the tests pass false.
- **AC3:** each page's items, block by block and kind by kind, are the
  reference table's, with nothing added; the blank form has no answer
  and no X.
- **AC4:** 167 layouts, one per blank with "Q": the one answer line sits
  at the blank's start and baseline on the blank's page, and every other
  item is where the blank form has it, to the thousandth; 280 boxes
  checked (every check, and each choice's options in turn): an 8 pt X
  in Liberation Sans, its advance centered across and its cap height
  centered down, and nothing moves.
- **AC5:** the six cases, each with "every later block on the page moves
  down by the growth, no earlier block moves": riparian management's
  "Additional Information" (b85, room for one line: growth one pitch to
  the room's hundredth, first line on the blank's baseline); its tree
  species (b82, bottom-held, 15.72 pt: growth 9.58 pt, the last line as
  far above the row's rule as the blank form's); the mailing address (b8,
  centered: the label down by half the growth, the lines centered); the
  account number (b4, floating, Serif 12 pt, 13.80 pt apart: b5 grows by
  it and b6 on move down by it); the year (four lines move nothing, the
  last on the blank's baseline; five grow b1 by 10.30 pt); Part V's box
  (17 lines nothing, 18 grow it by 0.33 pt).
- **AC6:** breaks at spaces with every line as full as it can be; a word
  wider than the blank between letters (user-perceived characters); a
  typed line break (`\n`, `\r\n`, `\r`) starts a line, an empty one
  included; every answer line of a form with every blank filled is within
  its blank.
- **AC7:** the four section rows start pages whatever the answers; three
  lines in riparian management's "Additional Information" give ten pages,
  pages 5 to 10 equal to the blank form's 4 to 9 but for the numbers; a
  block that doesn't fit moves whole, and Part III's first row (b29,
  stays with the next) goes to page 2 with b30 when b30 no longer fits;
  Part V's box with 40 lines divides between lines onto page 10, its
  sides on both parts; b85 with 60 lines divides though it may not split
  (taller than a page); footers and running numbers on a 12-page form;
  floating rows (b4 with b5, b322 with b323, never divided); rule 3's
  chain, its forced start and a chain taller than a page (small layouts);
  rule 6 (b14's 12 pt kept on the blank form, dropped when a long mailing
  address pushes "Part II" to the top of page 2); rule 7 (18 lines in
  Part V's box: the notice ends 6.6 pt from 720 and the form has nine
  pages; 19 lines and a two-line date: the notice starts page 10, the
  form has ten, the date is still on page 9).
- **AC8:** every `text` field 200 characters, every `longText` 2,000, one
  `longText` (habitat's first "Additional Information" in the form's
  order) a letter and a line break 1,000 times; checks and choices set.
  **Measured: 85 pages, 111,614 characters, laid out in 22 to 28 ms** on
  this machine with the file alone, and 47 and 63 ms in the two shard 2
  runs (the limit is 5 s; the test prints its time). Every answer's characters are on the
  pages in order; every item but the footer is inside 72 to 720 pt.
- **AC9:** text the font has comes back unchanged; an emoji, a Chinese
  character and U+FFFD become "?" with their index (UTF-16 code units, a
  Dart string's) and character; 400 characters of each file's own `cmap`
  are kept; typed line breaks are kept; `layoutForm` prints the replaced
  text and returns it by field (`unprintable`).
- **AC10:** the Licenses page lists "Liberation Fonts" and opens on its
  first lines; the entry's text is the bundled file: SIL's license 1.1,
  the two copyright lines, and each of the five files with its size and
  SHA-256.
- **AC11:** the four files of the layout (`form_layout.dart`,
  `font_metrics.dart`, `printable_text.dart`, `form_page_spec.dart`)
  break no domain rule and import no `dart:io`; the layers test passes.
- **AC12:** Part I's six rows grown at once, and pond construction's
  dam length row (b116, Part IV, two stretching upright rules): each
  upright rule's top keeps its distance from its block's top and its
  bottom from the next block's top, which is where the next row's top
  rule is.
- **AC13:** `pageOfField` has every key the page draws (year on page 1,
  the date signed on page 9) and agrees with where each blank is placed;
  `grown` gives b11 with the tract name and majority county (in that
  order) and its growth, and b318; with the notice pushed onto page 10
  the date signed is still on page 9.
- **AC14:** every name of design 6.4's table read from a small layout;
  the bundled layout (328 blocks, 280 boxes, 167 blanks all with room, 53
  upright rules of which 44 stretch, two floating rows, six that stay
  with the next, four page starts, b14's space before); unknown
  properties ignored; unknown drawn things and footer items skipped;
  unknown hold, font and face read as top, Arial and regular; a blank
  without room reads as one pitch (its second line grows the row by one
  pitch); 26 ways a block, the page, the footer or a known drawn thing
  lacks its numbers, each refused, and a form file with one refused.

*The 27 computed blocks* (matched to the height rule, not to Word, until
Q226): b1 (the title row), b2, b14, b15, b16 to b24 (Part II's nine
rows), b27, b29 to b32 (Part III's four rows), b33, b34, b35, b37, b317,
b318 (Part V's box), b319, b320 and b325.

*Runs* (2026-12-08, from `app/`): `flutter analyze` no issues; `dart
format --set-exit-if-changed lib test tool` 0 changed; the committed
shards, `dart run tool/test_shards.dart --shard k --of 3 --run`, one or
two at a time beside Developer 1's: shard 1 of 3, 3,229 passed, 6
skipped; shard 2 of 3, 3,594 passed, 1 skipped (its first run failed
S04-43's three later Licenses cases, fixed in `system_bar_surfaces.dart`
above, then run again whole); shard 3 of 3, 3,279 passed, 5 skipped.
10,102 passed in all. Shards 1 and 3 ran before that one-line support
change; the files that use it outside shard 2
(`system_bar_scan_test.dart`, `qa_s04_43_system_bar_test.dart`,
`system_bar_shell_keyboard_test.dart`) and the two license test files
were run again after it, all passing. No test about a calendar date
changed, so there was no `TZ=Australia/Sydney` run. Logs in the
session's scratchpad (`dev2-s06-1910-shard1.log`, `shard2b.log`,
`shard3.log`).

*Readings* (for the architect, the analyst and QA)

1. **TPWD's notice may split** (b327 has `canSplit`). So a push of a few
   points divides it between its 7 pt lines by rule 4 (part on page 9,
   the rest on page 10), and it starts a page whole only when not one of
   its lines fits, which is what AC7's test shows. If the architect wants
   the notice never divided, that is its `canSplit` in the layout, a data
   change.
2. **Where a block divides:** at the bottom of one of its lines (a label
   or an answer line), where no other line, box, rule or logo is cut;
   sides, upright rules and bands are cut there and drawn on both parts.
   No level border is added at the cut (Word may draw the cell's bottom
   border at a page end; not measured). A block none of whose lines fits
   in what is left of a page goes to the next page whole.
3. **A floating row's growth** is added to its next block's height, and
   that block's own items move by their hold within it (b5's are all
   `top`, so none moves).
4. **The X** is centered by its advance width across and by its cap height
   (`OS/2`) down: the capital's middle on the box's middle.
5. **Rooms are to the hundredth**, so a one-line room of 12.66 pt lets
   the second line grow its row by 12.638 pt, not 12.649; the tests allow
   0.02 pt there.
6. **What `layoutForm` doesn't do:** it doesn't refuse answers over the
   field's length (validations are S06-4's), and prints whatever it is
   given; it replaces characters the fonts lack itself and reports them
   (`unprintable`), so S06-11 never meets a missing glyph.
7. **Word's 0.06 pt grid** is not how Word's PDF places words within a
   line (AC2's evidence above). The measuring's height rule uses it for
   label starts in computed blocks; nothing here changes that.

### S06-11 The PDF: the form's pages

Status: Done (QA Sprint 6 round 4: AC1 to AC7 pass; AC6's corrected step 1 passes in round 6; AC8's pictures are in the QA report and the owner compares page 1 and a practice page with TPWD's form; AC9 a phone check, now possible with S06-13's "Build PDF")
Traces: RPT-1, RPT-2, RPT-9, RPT-11, D10, D49, D52 and D53 (as amended, O70), D55, O69, O71; design 6.5, 6.7, 6.8

Adds `pdf` (approved; CLAUDE.md "Later sprints"). The packages it brings
with it are recorded in the handoff. (Updated on 2026-12-10: the four
packages, barcode, qr, bidi and image, and Pillow for the hand-run
overlay script are approved, O69; the main session added them. The
architect's round 3 changes AC1, AC2, AC3, AC6 and AC7 and the notes,
for D52 and D53 as amended, O70, and the owner's answer to Q235, O71.
Developer 2 reworks the held renderer from this text.)

**Acceptance criteria**

1. Given `app/lib/`, then no file outside `core/report/pdf/` imports
   `package:pdf` (a rule in the layers test), and no file but
   `core/report/pdf/pdf_internals.dart` imports `package:pdf/src/`. That
   file holds the two things the renderer needs that `pdf` doesn't
   export: a number (`PdfNum`, for `/W`) and a text string (`PdfString`,
   for the properties). (Updated on 2026-12-10: D52 as amended, O70;
   design 6.7, "The renderer and `pdf`".) [unit]
2. Given `layoutForm`'s result, when the renderer draws the form's pages,
   then it draws them item by item on fixed Letter pages with `pdf`'s
   plain canvas calls and none of its rows, columns, tables or page
   lists; the PDF has as many form pages as the layout, and its embedded
   fonts are the bundled files. (Updated on 2026-12-10: D53 as amended,
   O70; design 6.7.) **Fonts:** each embedded font is named, in both of
   its `/BaseFont` entries (the Type 0 font and its CID font) and in its
   descriptor's `/FontName`, by the bundled file's PostScript name after
   a subset tag of six capital letters and a plus sign (such as
   `ABCDEF+LiberationSans`); the five tags differ; and the same job
   built twice gives the same names. This replaces the held test's "the
   base fonts are the five names". **The logo:** the PDF's logo is one
   picture, 669 by 669 pixels, drawn once, on page 1; its pixels, read
   from the file, are the asset's, pixel for pixel; and its mask is
   opaque everywhere. This replaces "its bytes are the asset's" for the
   PDF: design 6.7's table now says "its pixels are the asset's" (a PDF
   holds no PNG stream); the bytes the render job carries are still the
   asset's, with the hash the form's file gives. [unit]
3. Given sample strings in each of the five faces, when the file is
   built, then the widths **the file holds** (each font's `/W` array and
   `/ToUnicode` map, read from the file's bytes, not from `pdf`'s
   objects) give each string `FontMetrics`' width to within 0.001 pt at
   each size the form uses. And a plain `PdfTtfFont` of `pdf` still
   writes whole-number widths, in a test named for S06-11's reading 2
   that says the app's override goes the day it fails. (Rewritten on
   2026-12-10: D53 as amended, O70; design 6.7. The held test read
   `font.widthsObject` and `font.unicodeCMap`, `pdf`'s own objects,
   which would stay green if `pdf` built `/W` somewhere else.) [unit]
4. Given S06-10's worst-case form, then it renders within 20 seconds in
   CI. [unit]
5. Given a render, then it runs in a spawned isolate; "Stop" ends it and
   leaves no file; a time limit ends it as a failed build and leaves no
   file. [unit]
6. Given a built PDF, then its properties are design 6.8's (title, the
   app and its version, the subject saying the pages are the app's print
   of TPWD's form), and they hold no owner's name, address or account
   number. In a build with attached PDFs' pages (S06-15 AC9) the title,
   creator, subject and creation date are the same and the producer is
   "PDFium" (design 6.8, round 4; observation 22). [unit] (Updated on
   2026-12-10: D53 as amended, O70, and the owner's answer to Q235,
   O71. It replaces round 3's "with an emoji it reads back as typed".
   Updated on 2026-12-11: the sentence on attached PDFs' pages,
   observation 22 closed "No change".)
   - **Written as UTF-16.** **The renderer writes** the title, creator,
     producer and subject as PDF text strings in UTF-16 after a byte
     order mark,
     with the text's code units as they are (a surrogate pair stays a
     pair; a half without its partner becomes U+FFFD). Read back from
     the file's bytes: a property's name with a curly apostrophe
     ("O’Brien Ranch") reads back as typed; one with a no-break space
     ("Home Ranch" typed with U+00A0) reads back "Home Ranch" with a
     plain space (as built it read "Home€Ranch"); and "Oak Hollow 🦌"
     reads back "2026 Wildlife Management Annual Report - Oak Hollow".
     After PDFium's save (S06-15) the title, creator and subject are
     still UTF-16 text strings with the same text; the producer is then
     PDFium's own "PDFium". [unit] (Updated on 2026-12-11: "The renderer
     writes" and the last sentence; design 6.8, round 4; observation
     22. The last sentence is tested by S06-15 AC9's test.)
   - **O71: no emoji, and the spaces tidied.** One pure function,
     `propertyText` (in `core/domain/report/report_properties.dart`),
     makes a property's text, in this order:
     1. **Emoji go.** The text is split into user-perceived characters
        (grapheme clusters, as `package:characters` splits them: the
        count S06-4 uses for lengths). A cluster is an emoji, and goes
        whole, when (a) its first code point has Unicode's
        `Emoji_Presentation` property: 🦌 (U+1F98C), 😀, ⌚ (U+231A), a
        regional indicator (so every flag, such as 🇺🇸, and a lone
        indicator), a skin tone alone; or (b) its first code point is
        `Extended_Pictographic` and lies past U+FFFF: Unicode gives that
        property to the code points reserved for future pictographs
        too, so an emoji newer than the SDK's `Emoji_Presentation` table
        still goes; or (c) its first code point is
        `Extended_Pictographic` and the cluster holds U+FE0F (the emoji
        variation selector), U+200D (the zero-width joiner) or a skin
        tone (U+1F3FB to U+1F3FF): ❤️ (U+2764 U+FE0F), ✔️, ™️, ☺️, 🏳️‍🌈,
        ⛹🏽; or (d) it is a keycap: "0" to "9", "#" or "*", with or
        without U+FE0F, then U+20E3 (1️⃣, #️⃣). A cluster that (a) or
        (b) takes goes whether or not it holds U+FE0E (the text
        variation selector): a deer, or a watch, then U+FE0E goes
        whole. (Updated on 2026-12-10: Developer 2's reading 1,
        corrected. Round 3 kept such a cluster as text; with step 2
        dropping its U+FE0E, a second run removed it, so the developer
        kept the U+FE0E instead, and the title then carried a deer.
        O71 asks for no emoji; most of these code points have no text
        form in Unicode's variation sequences, so a viewer shows the
        deer anyway; and with this rule a kept cluster's first code
        point is never one (a) or (b) takes, so run twice gives the
        same text by construction. A symbol that (a) and (b) don't
        take is kept as before: "™" then U+FE0E gives "™" (step 2).)
        An emoji goes with every
        selector, joiner, skin tone, tag character and keycap mark in
        it, so a family (👨‍👩‍👧), a flag, a keycap and a skin-toned hand
        each go as one and leave nothing behind. Each emoji leaves a
        space in its place (Q237's assumption), which step 3 tidies.
     2. **Everything else stays,** including what Unicode lists as
        `Emoji` but shows as text by default, typed without U+FE0F: the
        digits, "#" and "*" outside a keycap, "©", "®", "™", "♥", "☺",
        "✔", "↔" (Q239's assumption). After a kept character, the marks
        that only belong to an emoji are left out: U+FE0E, U+FE0F,
        U+20E3, a skin tone and the tag characters U+E0020 to U+E007F
        ("™" then U+FE0E gives "™"; "a" then a skin tone gives "a"). A zero-width joiner after a
        kept character stays, since some scripts need it, as do other
        invisible characters (a zero-width space, say).
     3. **Spaces tidied.** Each character Dart's RegExp `\s` matches
        (the space, tab, line breaks, U+00A0 no-break space, U+2007,
        U+202F, U+3000 and the rest of Unicode's white space, and
        U+FEFF) becomes a space; a run of spaces becomes one; the ends
        are trimmed.

     The title is "2026 Wildlife Management Annual Report - " and the
     property's name through `propertyText`. When that is empty (a name
     of emoji and spaces only, such as "🦌 🦌"), the title is "2026
     Wildlife Management Annual Report", with no dash (Q238's
     assumption). The subject runs through `propertyText` too (O71 names
     it) and is unchanged by it, as are the creator and producer, which
     hold no emoji. The function run twice gives the same text. Unit
     tests, one each: "Oak Hollow 🦌" gives "Oak Hollow"; "Deer🦌Ranch"
     and "Deer 🦌 Ranch" give "Deer Ranch"; two spaces, "Home", two
     no-break spaces, "Ranch" and a tab give "Home Ranch"; "Oak ❤️
     Hollow", "Lazy 🇺🇸 Ranch", "👨‍👩‍👧 Ranch", "👍🏽 Ranch" and "Ranch 1️⃣"
     lose their emoji whole, nothing left behind; "Smith Ranch™", "Ranch
     ©", "Ranch No. 7", "O’Brien Ranch" and "Ñandú Ranch" stay as typed;
     "™" then U+FE0E gives "™"; "Ranch", a deer and U+FE0E, and
     "Ranch", ⌚ and U+FE0E, give "Ranch" (added on 2026-12-10: it
     replaces the test that names reading 1); "🦌 🦌" gives the title
     without a dash; and the subject is unchanged. Each test writes its
     emoji by code point, so a file's encoding or an editor can't
     change it. [unit]
   - **The form's pages are unchanged** by O71: Part I's tract name
     still prints "?" for an emoji, and "Characters that won't print"
     says so (S06-6 AC8). The share sheet's file name (S06-7 AC3, S06-13
     AC5) keeps the emoji, as built.
7. Given the built blank form, when QA reads it with `pdftotext -bbox`
   and a script kept in `tool/forms/`, then every word is within design
   6.7's tolerances of the reference table, and the result is in the QA
   report; given a filled form, then an owner's name with a curly
   apostrophe, an X in a checked box and a three-line answer read back
   right; and the record holds `pdffonts`' lines for the blank form: the
   five fonts, embedded, "sub yes" (updated on 2026-12-10: D53 as
   amended, O70). [manual] (recorded; S06-15 AC5 makes it a test if
   PDFium loads in tests)
8. Given the script's nine overlay pictures (the app's blank page over
   the reference page, in two colors), then they are in the QA report,
   and the owner compares page 1 and one practice page with TPWD's form.
   [manual]
9. Given the owner's phone, when a filled form is built, then it opens in
   a PDF app and prints; the time and peak memory are recorded.
   [manual, Needs device]

**Notes for the developer**

- **Files:** `core/report/report_renderer.dart` (the interface, D52),
  `core/report/pdf/` (its implementation), `core/report/render_isolate.dart`
  (spawn, stop, time limit), `test/core/layers_test.dart`,
  `tool/forms/read_back.py` and the overlay script (QA runs them).
- **Bounded memory:** use `pdf` 3.13.1's output-stream serialization and
  lazy JPEG streams (design 6.8); AC9 measures the result.
- **The time limit** is the analyst's: 3 minutes by default, one constant,
  injected short in tests; S06-12 AC7's device check may change it.
- The page numbers print in Liberation Serif, as TPWD sets them in Times
  New Roman; the logo only on page 1, from the form's file.
- The PDF's creator reads "Wildlife Plan Tracker 0.6.0": `appVersion`
  without its build number.
- **Round 3, for the rework** (added on 2026-12-10: design 6.7, "The
  renderer and `pdf`", and 6.8; D52 and D53 as amended, O70):
  - **The font class does both jobs:** the exact `/W` (rewritten from
    the same metrics after `pdf` prepares the font, as the held
    `ExactWidthTtfFont` does) and `fontName` with the tag.
    `PdfTtfFont.fontName` is the getter both `/BaseFont` entries and the
    descriptor's `/FontName` read, so overriding it names all three.
    The tag is six capitals worked out once from the font's PostScript
    name and the characters drawn in it (`crypto` is at hand for the
    hash), so the five differ, two reports with different characters
    differ, and the same report gives the same names.
  - **`pdf_internals.dart`** is the only file with
    `// ignore: implementation_imports`. It gives the rest a `/W`
    number (`PdfNum`) and a UTF-16 text string (`PdfString`); the
    renderer writes the four properties itself with it, the producer
    through `info.params` as built.
  - **`pdf` changes version only in a commit of its own** that runs
    this story's tests and AC7's read-back again; `pubspec.lock` pins
    it meanwhile (D52 as amended).
  - **The handoff's reading 6** ("QA shouldn't read it as whole
    fonts") is replaced by the tag: `pdffonts` says "sub yes" (AC7).
  - **O71's rule** (AC6) is pure Dart in `report_properties.dart`,
    which the held `reportProperties` already is. Dart's `RegExp` with
    `unicode: true` takes ECMAScript's property escapes, among them
    `\p{Emoji_Presentation}` and `\p{Extended_Pictographic}`; if the
    SDK refuses either, or its `Extended_Pictographic` leaves out the
    reserved code points past U+FFFF, use one constant table of ranges
    from Unicode's `emoji-data.txt` instead. Either way the tests pin
    AC6's cases, and the handoff says which was used and its Unicode
    version.
  - **Readings settled:** 1 (the four packages) and 8 (Pillow) by O69;
    2 (cut widths) accepted with `PdfNum`, held by AC3; 3 (the logo)
    by its pixels, AC2; 4 (lazy JPEG streams) is S06-12's photos; 5
    (the properties' text) by O70 and O71, AC6; 6 by the tag, AC2 and
    AC7; 7 (the producer) confirmed as built. Reporting the cut widths
    to `pdf`'s author is the main session's or the owner's, not this
    story's.
- **Next (added on 2026-12-10 by the analyst: the round 3 rework's
  readings).** Reading 1 is corrected (AC6, step 1): a cluster that (a)
  or (b) takes goes whole, U+FE0E or not. Developer 2 makes it in
  `propertyText` with the next commit that touches Developer 2's files
  (with S06-12's next fix, below, if that comes first), replacing the
  test that names reading 1 with AC6's two new cases; QA's 4,000 names
  and probe 3's property hold unchanged. QA retests AC6 then; the rest
  of S06-11 stands. Readings 2 (marks with nothing before them go) and
  3 (the tag follows the characters drawn) are confirmed as built.

**Handoff (Developer 2, 2026-12-08, on `619e021`; In progress, blocked)**

**Why it is not Ready for QA.** `flutter pub add pdf` takes `pdf` 3.13.1
(publisher nfet.net, released 2026-09-19: maintained) and brings four
packages that are neither published by `flutter.dev`, `dart.dev` or
`tools.dart.dev` nor in CLAUDE.md's table. By the main session's
instruction they were not kept: `pdf` is **not** in `pubspec.yaml` or
`pubspec.lock`, and the renderer that needs it is held outside the
repository until the owner answers. **For the owner:**

| Package | Version | Publisher | Latest release | Why `pdf` needs it |
| --- | --- | --- | --- | --- |
| `barcode` | 2.2.9 | nfet.net (`pdf`'s own author) | 2.2.9, 2025-01-25 | `pdf`'s barcode widget |
| `qr` | 3.0.3 (4.0.1 out, not allowed by `barcode`) | kevmoo.com | 4.0.1, 2026-10-29 | `barcode`'s QR codes |
| `bidi` | 2.0.13 | pwa.ir | 2.0.13, 2025-04-03 | right-to-left text in `pdf`'s text layout |
| `image` | 4.13.1 | taosengine.com (the publisher of `archive`, already approved) | 4.13.1, 2026-11-14 | decoding pictures (the logo's PNG; photos in S06-12) |

`pdf`'s other dependencies are already in the lock or approved:
`archive` (table), `crypto` and `meta` (dart.dev), `path_parsing` and
`vector_math` (flutter.dev), and `xml` (lukas-renggli.ch), already in the
lock through another package. All four new ones are pulled in by `pdf`
whatever it is used for; none can be left out.

**What is in the repository** (paths under `app/` unless they start with
`tool/`), none of it needing `pdf`:

- `lib/core/report/report_renderer.dart` (new, D52): `ReportRenderer`
  (`render(RenderJob, path)`), `RenderJob` (`layoutForm`'s `FormPages`, the
  five font files' bytes, the logo's bytes, the properties: plain values,
  sent to the isolate) and `RenderedReport` (pages, bytes).
- `lib/core/report/render_isolate.dart` (new, AC5): `RenderRun.start`
  spawns an isolate (`Isolate.spawn`, one port for the result and the
  exit, so they arrive in order; the entry ends with `Isolate.exit`);
  `stop()` and the time limit kill it (`Isolate.immediate`, which also
  stops a loop that never yields); once it has gone, the file is deleted
  unless it finished. Outcomes: `RenderDone`, `RenderStopped`,
  `RenderFailed(timedOut:, error:)`. `renderTimeLimit` = 3 minutes, one
  constant, injected short in tests.
- `lib/core/domain/report/report_properties.dart` (new, pure, AC6; not in
  the story's file list): `reportProperties(year:, propertyName:, form:,
  appVersion:)` gives the title, creator (= producer) and subject of
  "Texts and labels", the form's number and revision from its file;
  `appVersionName` drops the build number.
- `test/core/layers_test.dart` (AC1): a separate group, "S06-11 AC1",
  with its own small rule (`pdfImportViolations`, in the test file): no
  file under `lib/` outside `core/report/pdf/` imports or exports
  `package:pdf/…` (`pdfrx` allowed); and the check fails on six paths.
- `test/core/report/render_isolate_test.dart` (AC5, 6 tests, with fake
  renderers that finish, wait, spin or throw): runs in a spawned isolate
  (the file holds the isolate's name), the job arrives whole (9 pages);
  "Stop" on a waiting render and on one in a loop that never yields
  leaves no file; the time limit (500 ms injected) is `RenderFailed`
  with `timedOut`, no file, for both; a throw is `RenderFailed`, not
  timed out, with its error, no file; "Stop" after the end changes
  nothing; the constant is 3 minutes.
- `test/core/domain/report/report_properties_test.dart` (AC6, 4 tests).
- `test/support/forms/form_render_job.dart` (a job of the bundled form)
  and `worst_case_form.dart` (S06-10 AC8's worst case, moved out of
  `form_layout_test.dart` so S06-11 AC4 can share it, T2;
  `form_layout_test.dart` now calls it, unchanged otherwise).
- `tool/forms/read_back.py` (AC7), `tool/forms/form_fonts.py` (the
  bundled fonts' widths and the app's mapping, standard library only) and
  a section of `tool/forms/README.md`, "Checking the app's PDF".
  `tool/forms/overlay.py` (AC8) and Pillow 13.0.0 in
  `tool/forms/requirements.txt` (the overlay's drawing; Python, run by
  hand, never in CI or the app, O65) wait with the renderer, because
  Pillow is a new package too (reading 8; main session, 2026-12-08).

**What waits for the approval** (written, run and tested here with `pdf`
added, then taken out): kept by the main session on the branch
`wip/s06-11-pdf-renderer` (never merged), in its folder
`wip/s06-11-pdf-renderer/` at the same paths as in the repository. To
apply: copy its `app/` into `app/` and its `tool/` into `tool/`, apply
`requirements-pillow.patch`, then `flutter pub add pdf` from `app/` (its
`pubspec.patch` is the lock as resolved on 2026-12-08).

**Applied (main session, 2026-12-10, O69):** the held files are in the
repository at their paths, Pillow is in `tool/forms/requirements.txt`, and
`flutter pub add pdf` resolved the same versions as `pubspec.patch`.
`flutter analyze` reports no issues; `test/core/report/` (with the 11
renderer tests) and `layers_test.dart` pass.

- `lib/core/report/pdf/pdf_report_renderer.dart`: `PdfReportRenderer`
  draws the form's pages, sets the properties and writes the document
  straight to its file with `PdfDocument.write` (3.13.1's output-stream
  serialization) through `file_pdf_stream.dart` (64 KB pieces), so the
  file is never whole in memory.
- `pdf_form_pages.dart`: each `FormPage` a fixed Letter page
  (`PdfPage` + `PdfGraphics`); text by `drawString` on its baseline,
  rules, sides, bands and the box's four edges as filled rectangles, the
  logo by `drawImage`. It imports `package:pdf/pdf.dart` only (no
  widgets).
- `exact_width_font.dart`: reading 2 below.
- `test/core/report/pdf/pdf_report_renderer_test.dart` (11 tests, all
  passing on this tree with `pdf` added): AC2 (9 Letter pages, the five
  fonts by PostScript name with five font programs; the fonts are the
  bundled files' bytes; a grown form has the layout's page count; every
  text's `Td`, every rectangle's `re` and the logo's `Do` at the layout's
  place, in order, read from the uncompressed drawing; the drawing file
  imports no widgets); AC3 (sample strings in each face at 8 to 14 pt:
  the `/W` widths the PDF holds and `stringMetrics` equal `FontMetrics`;
  every label of the form too); AC4; AC5 (the real renderer stopped and
  timed out at 1 ms, no file); AC6 (the properties read back from the
  file; with an owner's name, address, account and phone on the form,
  none is in the properties or anywhere in the file as text; a title
  with a curly apostrophe). `test/support/pdf_bytes.dart` reads a built
  file (Flate streams inflated, strings, media boxes, fonts).
- `tool/write_form_pdf.dart`: writes the blank and filled PDFs and the
  filled answers' places for the scripts.
- Probes (each broken alone, then restored): `ExactWidthTtfFont` left to
  `pdf`'s widths fails AC3; the producer left to `pdf` fails AC6; no
  file deletion in `RenderRun` fails four AC5 tests.

**My run of the checks** (on the PDFs from the bundle, in the
scratchpad; QA's starting point):

- **AC4:** the worst case (S06-10 AC8's values: 85 pages, 165,604
  bytes) rendered through `RenderRun` in **296 ms** here. Blank form:
  9 pages, 79,757 bytes; filled: 9 pages, 80,735 bytes.
- **AC7, read back** (`python3 -I tool/forms/read_back.py … --filled …`;
  the PDFs in the scratchpad's `dev2-s06-11-pdf/`, the log
  `dev2-s06-11-read-back.log`): **PASS, 0 problems.** Blank: 9 pages, Letter;
  491 lines and 1,366 words, every word found; worst label start
  0.038 pt (limit 0.5), baseline 0.000 pt (0.25), word 0.170 pt (0.75);
  no word that isn't the table's. Filled: "Mary O’Brien" (curly
  apostrophe), the three X's (two Part II boxes, Part III "Yes") and
  Part V's three lines read back with their text at their places.
  `pdfinfo`: the four properties as "Texts and labels" give them;
  `pdffonts`: the five Liberation fonts, embedded, CID TrueType.
- **AC8, overlay** (`python3 -I tool/forms/overlay.py`, pictures in
  `dev2-s06-11-overlay/`, nine pages): black where the two agree; 5 to 99
  pixels per page strongly red or blue, of 85,000 to 154,000 inked (the
  app's widths against TPWD's measured word starts, up to 0.17 pt). The
  reference page is drawn from the reference table, as there is no PDF
  of TPWD's PWD-888 until Q226.

**AC9 on the owner's phone** (needs S06-13's "Build PDF" too; there is
no way to build a PDF in the app before it): 1. Install the build with
S06-11 and S06-13. 2. For a property and 2026, answer an owner's name
with a curly apostrophe (O’Brien), check a Part II box and write three
lines in Part V. 3. Before building, note memory with `adb shell dumpsys
meminfo com.wildlifeplantracker.app` (or Developer options, Memory);
tap "Build PDF" and time it to "done"; run `dumpsys meminfo` again
during the build and keep the highest "TOTAL PSS". 4. Open the PDF in
a PDF app (Drive's viewer, or another): nine pages, the logo on page 1,
the name, the X and the lines. 5. Print it from the share sheet at
100% (not "fit to page") and check that the borders and page numbers
are on the paper. Record the phone, the time, the peak memory, the PDF
app and the printer.

**Q230:** drawn with the five files: the year in Liberation Serif
regular (`fontFileFor`'s fallback); `pdffonts` lists no Serif Bold.
No date tests changed, so no Sydney run.

**Runs** (this tree, without `pdf`, with D06-1's fix): `flutter analyze`
no issues; `dart format --set-exit-if-changed lib test tool` 0 changed;
the committed shards from `app/`, `dart run tool/test_shards.dart --shard
k --of 3 --run`, two at a time: shard 1, 244 files, +3188 ~8; shard 2,
244 files, +3281; shard 3, 244 files, +3764 ~4; all passed (732 files,
10,233 passed, 12 skipped: D06-1's skip is gone). With `pdf` added and
the bundle in place: `flutter analyze` no issues, and the bundle's 11
tests with the repository's S06-11 tests passed.

**Readings, for the architect** (and the owner, 1):

1. **The four packages** above: the owner's approval decides whether
   S06-11, and S06-12 to S06-15 after it, can be built with `pdf`.
2. **`pdf` writes each glyph's width cut to whole thousandths of an
   em** (`(advanceWidth * 1000).toInt()` in its `/W` array), so a viewer
   draws every line short of what `FontMetrics` measured: by up to
   0.498 pt at the end of the form's longest label (Part V's, 11 pt).
   That would break AC3 and use most of 6.7's 0.75 pt. The bundle's
   `ExactWidthTtfFont` rewrites `/W` with the exact widths after `pdf`
   prepares the font, which needs `PdfNum` from
   `package:pdf/src/pdf/format/num.dart` (not exported: an
   implementation import with `// ignore: implementation_imports`). AC3's
   test pins it, so a `pdf` upgrade that changes it fails there. The
   alternative is placing each word at its own `x`; say which.
3. **The logo's "bytes are the asset's"** (6.7's table): `pdf` decodes
   the PNG (1-bit, 669 by 669) with `image` and stores its pixels
   Flate-compressed, so the PDF holds the asset's pixels, not its bytes.
   Embedding the PNG's own compressed data (a PNG predictor) would keep
   the bytes; say if that is wanted.
4. **Lazy JPEG streams** aren't used by the form's pages (no JPEG on
   them); S06-12's photos are where `PdfImage.jpegStream` applies. The
   output-stream half is used.
5. **`pdf` encodes a property's text in UTF-16 one code unit at a
   time** and turns a surrogate into U+FFFD, so an emoji in a property's
   name shows as "��" in the PDF's title property (nothing printed on
   a page). Harmless, but the title is what a PDF app shows.
6. **`pdffonts` says "sub no"**: `pdf` names its subsets without the
   six-letter tag, though each font program is a subset of the
   characters drawn (the blank PDF is 79,757 bytes with five fonts of
   2,044,108). QA shouldn't read it as whole fonts.
7. **`pdf` adds its own name to a producer it is given**; the renderer
   sets `/Producer` to the creator's text exactly, as "Texts and labels"
   asks.
8. **Pillow** is a new Python package for a hand-run script
   (`overlay.py`), beside pdfminer.six (O65 approved the scripts in
   Python). It never ships or runs in CI; if it needs the owner's word
   too, the overlay can be dropped to pdftoppm's pictures alone.

**Handoff (Developer 2, 2026-12-10, on `a2fed0c`; Ready for QA)**

The round 3 rework (design 6.7 and 6.8; D52 and D53 as amended, O70;
O71). This handoff replaces the one above where they differ; the older
one's AC4, AC5 and AC9 notes still hold. Paths under `app/` unless they
start with `tool/`.

**What changed**

- `lib/core/report/pdf/pdf_internals.dart` (new, AC1): the one file with
  `// ignore: implementation_imports` and imports of `package:pdf/src/`.
  It gives the rest `pdfNumber` (a `PdfNum`, for `/W`) and
  `pdfTextString` (a `PdfString` of UTF-16BE after `FE FF`, written in
  hex: each code unit as it is, a pair stays a pair, a lone half becomes
  U+FFFD; `utf16TextBytes` makes the bytes).
- `lib/core/report/pdf/exact_width_font.dart` (AC2, AC3):
  `ExactWidthTtfFont` now does both jobs. `prepare()` works out the tag
  once (`subsetTag`: six capitals from a SHA-256, with `crypto`, of the
  PostScript name and the sorted set of characters drawn), then rewrites
  `/W` exactly as before, now through `pdfNumber`. `fontName` returns
  `TAG+PostScriptName`, which both `/BaseFont` entries and the
  descriptor's `/FontName` read. Before `prepare()` it gives the tag of
  the characters drawn so far (nothing reads it then). A font `pdf`
  would write whole (its simple TrueType path, never taken for the
  bundled fonts) keeps its bare name.
- `lib/core/report/pdf/pdf_report_renderer.dart` (AC6): writes the four
  properties itself, `PdfInfo(document).params['/Title' …]` with
  `pdfTextString`; `pdf` keeps only `/CreationDate`.
- `lib/core/domain/report/report_properties.dart` (AC6, O71):
  `propertyText(text)`, pure, the rule's three steps; the title is
  "2026 Wildlife Management Annual Report", plus " - " and the name only
  when the name's text isn't empty (Q238); the subject goes through it.
  **Which tables:** the SDK's, `RegExp('^\p{Emoji_Presentation}$',
  unicode: true)` and `\p{Extended_Pictographic}`; Dart 3.14.0 takes both,
  and its tables hold Unicode 17.0's emoji (probed: U+1FAEA, U+1FAC8,
  U+1FACD, U+1FA8A are `Emoji_Presentation`) and the reserved
  `Extended_Pictographic` code points (U+1FC00, U+1FFFD, U+1F2FF), so no
  constant table was needed. The patterns are built from the property's
  name, because the analyzer's `valid_regexps` reads a literal without
  `unicode: true` and refuses `\p{…}`.
- `test/core/layers_test.dart` (AC1): `pdfImportViolations` also refuses
  `package:pdf/src/` everywhere but `pdf_internals.dart`, inside
  `core/report/pdf/` too; two new tests (the rule on `lib/`, with
  `implementation_imports` ignored in that file only; the check fails on
  five paths, import and export).
- `test/core/report/pdf/pdf_report_renderer_test.dart`: AC2's first test
  now holds the tagged names (both `/BaseFont` and `/FontName` the same,
  `^[A-Z]{6}\+` and the PostScript name, five tags) in place of "the base
  fonts are the five names"; new AC2 tests: the same job twice gives the
  same names, and a name with other characters changes only the face it
  is drawn in; `subsetTag` ignores order and repeats; the logo (one
  669 by 669 RGB picture and its mask, the pixels equal to the asset's
  decoded independently, the mask all 255, named only on page 1 and drawn
  once there). AC3 is rewritten to read `/W` and `/ToUnicode` from the
  written file's bytes (five faces, the samples at 8 to 14 pt, within
  0.001 pt; and every text of a filled form, 400+, from the renderer's
  own file), plus "S06-11 reading 2: a plain PdfTtfFont of pdf still
  writes whole-number widths … the day this fails … the override goes"
  (each width a whole number, equal to the exact one truncated, and some
  cut in each face). AC6: the four properties start `<FEFF`; the titles
  read back from the bytes (curly apostrophe as typed, a no-break space
  as a space, "Oak Hollow" and a deer as "… - Oak Hollow", two deer and a
  space as the title without a dash); a pair (U+20000) stays and a lone
  half reads U+FFFD.
- `test/core/domain/report/report_properties_test.dart`: 13 new AC6
  tests, one for each of the story's cases plus (a) to (d) one by one,
  the white space list, joiners, and "run twice"; every emoji and
  invisible character is written as a `\u` escape.
- `test/support/pdf_bytes.dart`: reads each object by number (its
  dictionary and its stream, inflated), the page tree, the fonts
  (`PdfFontRead`: the three names, the `/W` widths by character through
  `/ToUnicode`) and the pictures. `test/support/png_pixels.dart` (new):
  a small PNG reader (chunks, zlib, the five filters, palettes, 1 to 8
  bits), so the logo is not checked with `image`, the decoder `pdf` used.
- `tool/forms/README.md`: "Checking the app's PDF" adds `pdffonts` and
  `pdfinfo` and what they show.
- `pubspec.yaml` and `pubspec.lock` unchanged; no new package.

**Probes** (each broken alone, then restored): `fontName` left to `pdf`
fails three tests (AC2's names, AC2's twice, AC3's samples); the `/W`
rewrite removed fails both AC3 width tests; the properties given to
`PdfInfo` as built fails AC6's UTF-16 and surrogate tests.

**Readings, for QA and the analyst**

1. **A U+FE0E that makes a character text is kept.** Step 2 leaves
   U+FE0E out of a kept character, but for a cluster that (a) or (b)
   would take without it (a deer, or a watch, then U+FE0E) that makes
   the result an emoji, which the function run again would remove,
   breaking "run twice gives the same text". So a kept cluster whose
   marks-removed form would be an emoji keeps its U+FE0E after the first
   code point ("Ranch", a deer, U+FE0E gives the same text back). "™"
   then U+FE0E still gives "™", as the story says. A test names this
   reading. If the analyst prefers otherwise, say which rule gives way.
2. **Marks with no character before them.** A kept cluster loses every
   U+FE0E, U+FE0F, U+20E3, skin tone and tag character in it, also one
   that starts the text (where there is no kept character before it).
3. **The tag** covers the characters drawn in the face as a set, so the
   filled form's tags differ from the blank form's for the faces its
   answers add characters to (the filled PDF: Sans, Sans Bold and Serif
   change; Italic and Bold Italic stay).

**My run of AC7 and AC8** (QA's starting point; the PDFs and logs in
the scratchpad, `dev2-s06-11r-pdf/`, `dev2-s06-11r-read-back.log`,
`dev2-s06-11r-pdffonts.log`, `dev2-s06-11r-overlay/`). From `app/`,
`dart run tool/write_form_pdf.dart <empty folder>`: blank 9 pages,
80,573 bytes (368 ms); filled 9 pages, 81,558 bytes. Then from the
repository root, the commands in `tool/forms/README.md`:

- **AC7, read back:** **PASS, 0 problems.** Blank: 9 pages, 491 lines,
  1,366 words; worst label start 0.038 pt (limit 0.50), baseline
  0.000 pt (0.25), word 0.170 pt (0.75). Filled: 11 answer lines and
  marks, "Mary O’Brien", the three X's and Part V's three lines at their
  places, worst 0.000 pt.
- **AC7, `pdffonts`** (poppler 24.02.0), blank form:

  ```
  name                                 type              encoding         emb sub uni object ID
  ------------------------------------ ----------------- ---------------- --- --- --- ---------
  TNRXDJ+LiberationSans-Bold           CID TrueType      Identity-H       yes yes yes      8  0
  GAUZHX+LiberationSans-BoldItalic     CID TrueType      Identity-H       yes yes yes     13  0
  NWVADG+LiberationSans                CID TrueType      Identity-H       yes yes yes     18  0
  JJUATO+LiberationSerif               CID TrueType      Identity-H       yes yes yes     23  0
  SXPUQS+LiberationSans-Italic         CID TrueType      Identity-H       yes yes yes     30  0
  ```

  `pdfinfo`: Title "2026 Wildlife Management Annual Report - Home
  Ranch", Creator and Producer "Wildlife Plan Tracker 0.6.0", Subject
  "Texts and labels"' text, PDF 1.7, Letter. With names built for the
  check (`dev2-s06-11r-pdfinfo-titles.log`), `pdfinfo -enc UTF-8`
  shows "O’Brien Ranch" as typed, "Home Ranch" with a plain space, "Oak
  Hollow" for the deer, the title without a dash for two deer, U+20000
  kept, and "Smith Ranch™ ©".
- **AC8, overlay:** nine pictures in `dev2-s06-11r-overlay/`; 5 to 99
  pixels per page strongly red or blue, of 84,779 to 128,738 inked, as
  before (the app's widths against TPWD's measured starts). For the
  owner: page 1 and one practice page with TPWD's form.
- **AC9** is unchanged: the steps in the handoff above, on the owner's
  phone, once S06-13's "Build PDF" exists.

**Runs** (this tree): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` 0 changed; the committed shards,
`dart run tool/test_shards.dart --shard k --of 3 --run` from `app/`: shard
1, 247 files, +3364 ~2; shard 2, 246 files, +3456 ~6; shard 3, 246 files,
+3545 ~4; all passed (739 files, 10,365 passed, 12 skipped). The S06-11
tests are in shard 1 (`layers_test.dart`) and shard 3
(`report_properties_test.dart`, `pdf_report_renderer_test.dart`).
**Reruns:** two shards first ran at once. Shard 1's first run stopped
without progress at `derived_owners_scan_qa_round9b_test.dart`'s
teardown (I stopped it by its process id), and shard 3's first run
failed only `symbol_choices_parameters_qa_test.dart`, whose analyzer
setup never finished (25 minutes). Both are analyzer scans of the
resolved `lib/`, and each stall began when another `flutter` command
started in `app/` or the machine ran short of memory (three agents ran
shards). Shard 1 was rerun whole, and then shard 3 was rerun whole and
alone. Both passed, those two files with them, and the counts above
come from those reruns. Shard 2 passed on its first run.

**Handoff note (Developer 2, 2026-12-10, on `a343b66`: AC6 step 1
corrected)**

The analyst's correction of reading 1 ("Next", above), made with
S06-12's next fix. Paths under `app/`.

- `lib/core/domain/report/report_properties.dart`: (a) and (b) no longer
  look for U+FE0E, so a cluster either takes goes whole with it ("Ranch",
  a deer, U+FE0E gives "Ranch"; so does a watch, and U+1FC00 then U+FE0E
  by (b)). The kept-U+FE0E step is gone: a kept cluster now only loses
  its emoji marks, and run twice gives the same text with no special
  handling. (c) and (d) and step 2 are unchanged, so "™" then U+FE0E
  still gives "™".
- `test/core/domain/report/report_properties_test.dart`: the test that
  named reading 1 ("a watch or a deer with U+FE0E is text and stays …")
  is removed; three tests replace it: "Ranch", a deer and U+FE0E (with
  and without the space, and with a skin tone after); "Ranch", ⌚ and
  U+FE0E; and (b)'s U+1FC00 then U+FE0E. The "™" then U+FE0E test and the
  run-twice list (which holds both new cases) are unchanged. QA's round 4
  group over 4,000 names passes unchanged; its last check ("… unless
  U+FE0E follows it") can no longer meet such a character, so it now
  holds more strictly than it says. QA may want to drop that clause when
  it next touches the file.
- How to verify: `flutter test
  test/core/domain/report/report_properties_test.dart` (21 tests).
  Analyze, format and the shards: see S06-12's note of today.

### S06-12 The PDF: the evidence sections

Status: Done (QA Sprint 6 round 6: AC1 to AC6 pass, with the 2026-12-10 changes to AC2, AC5 and AC6; AC7 a phone check; observation 19)
Traces: RPT-2 (as O64 changes it), RPT-11, PHO-4, PHO-10, LOG-8, LOG-14, D52, D53, D55, O64; design 6.7, 6.10

**Acceptance criteria**

1. Given a report, when `layoutReport` lays out its sections, then the
   blocks are in design 6.7's order (cover and index, summary, work by
   activity, photos, supporting documents); every text a person can make
   long (notes, captions, descriptions) is a block of its own, one per
   paragraph; a test walks the blocks of a worst-case report (the longest
   value in every field, the most owners and accounts the forms allow,
   500 entries) and fails on a row, column or cell holding more than 200
   characters; the layout finishes within 5 seconds in CI; and every
   `MultiPage` sets `maxPages`. [unit]
2. Given a built PDF, then the cover and index follow the form, the index
   gives each section's first page and names the page to sign ("Sign and
   date: page 9"), the sections are bookmarks, the form's pages have
   TPWD's footer only, every page from the cover on has the app's footer
   ("Home Ranch · 2026 · Page 12 of 38"), and there is no signature page
   after the evidence (O64). The built package holds one font program
   for each bundled file drawn with, shared by the form's pages and the
   sections (five, or six with Q230, never ten), each with exact widths
   and its subset tag (S06-11 AC2 and AC3, read from the file's bytes).
   (Updated on 2026-12-10: D53 as amended, O70; design 6.7.) [unit]
3. Given the cover, then it prints `importantParagraphs`' first three
   sentences, then "Pages 1 to 9 are TPWD's form PWD 888-W7000 (07/08),
   filled in and printed by Wildlife Plan Tracker 0.6.0. They are not a
   TPWD publication." (with the form's real page range), then TPWD's two
   credit lines from the form's file; and a scan of `app/lib/` finds no
   text that calls the form "official". [unit]
4. Given S06-5's model, then the summary and "Work by activity" say what
   the model says: each entry as a line (dates, practice, amount, map
   features, "Logged on site", "Entered late") with its notes as
   paragraphs under it and its thumbnails after, under its group's
   heading. "Logged on site" prints only for an entry the model calls
   on site (as the entry screen's chip, LOG-14's evidence); an entry
   with no position, no boundary, a boundary this build can't read,
   outside or too rough prints no mark, and never "No". (Updated on
   2026-12-08: QA's round 2, observation 11.) [unit]
5. Given photos, then report copies of 1,280 px and 320 px, both at
   quality 75 (updated on 2026-12-10: as built, the developer's reading
   9), are made with `DisplayCopyMaker` in the cache folder and deleted
   after the build, the originals and display copies untouched; each
   photo prints with its caption, date, coordinates and "Taken in the
   app" or "From the gallery"; a missing photo prints a box with its
   caption and "This photo wasn't on the phone that built the report.";
   a photo this phone holds whose copy couldn't be made prints its
   frame with "This photo couldn't be added to the report." in it, and
   a thumbnail without a copy an empty frame (updated on 2026-12-10:
   the developer's reading 5; the next fix); and the PDF's size is
   within 5% of the copies' total plus the photo-free PDF. [unit]
6. Given documents, then the section starts with the list (name, kind,
   date, the entry it belongs to); an image becomes a page through the
   copy maker, and one whose copy couldn't be made prints its frame
   with "This image couldn't be added to the report."; a PDF, a Word,
   ODT, RTF or text file is listed as "Sent separately"; and a document
   this phone doesn't hold is listed with "Not on the phone that built
   the report" in place of a page or "Sent separately" (updated on
   2026-12-10: the developer's readings 3 and 5; the next fix). [unit]
7. Given a year with 500 entries and 60 photos on the owner's phone, when
   the PDF is built, then it finishes, and the time, peak memory and size
   are recorded. [manual, Needs device]

**Notes for the developer**

- **Files:** `core/domain/report/report_layout.dart` (pure), the sections
  in `core/report/pdf/`, `core/data/report_photo_copies.dart` (the copies,
  made on the main isolate before the render, design 6.8 step 2; S06-13
  calls it).
- **The index** is laid out after the sections it lists and inserted
  after the form (`Document.addPage(index:)`, the spike's way).
- **The page to sign** in the index ("Sign and date: page 9") is the
  page `layoutForm` draws `pwd888.certification.date`'s blank on
  (S06-10 AC13), as in S06-8 AC8, not the form's last page: a long
  answer can push TPWD's notice onto a page after the signature (design
  7). (Added on 2026-12-08 by the analyst; design 9 changed S06-8 AC8
  and not this story.)
- `importantParagraphs` takes `maxImageryBytes` and has seven
  paragraphs; the cover takes the first three only. A small named
  function for those three keeps About and the cover from drifting.
- "Logged on site" and "Entered late" are the app's existing words.
- Fake the copy maker in tests (`test/support/`); the size check (AC5)
  uses the fake's bytes.
- **Every report prints the form** (O68): the cover always carries AC3's
  statement and TPWD's credit lines, and the index always names the page
  to sign; there is no cover for a report without the form, and S06-14
  no longer touches `report_layout.dart`. (Updated on 2026-12-08 for
  O68.)
- **One font object for each face** (updated on 2026-12-10: design 6.7,
  "The renderer and `pdf`"; D53 as amended, O70): `pdf`'s widgets get
  the document's own font objects, the ones S06-11's form pages use,
  through a `pw.Font` whose `buildFont` returns them (public, in `pdf`'s
  `lib/src/widgets/font.dart`; no import of `package:pdf/src/` outside
  `pdf_internals.dart`, S06-11 AC1). Otherwise each face is embedded
  twice, once exact and once cut.
- **Photos go in as their JPEG bytes,** with `PdfImage.jpegStream`,
  never `PdfImage.file` or `pw.MemoryImage`, which hand each picture to
  the `image` package to decode (design 6.7). That keeps memory bounded,
  and `image` only ever reads the app's own logo. AC5's size check
  already shows the bytes pass through. (Updated on 2026-12-10.)
- **The next fix** (added on 2026-12-10 by the analyst, from the
  handoff's readings; best made before QA takes S06-12, so one round
  covers it; otherwise QA records AC5's and AC6's new sentences as the
  open part):
  1. **A picture without a copy** (reading 5): `ReportPhotoBlock` and
     `ReportDocumentImage` carry their sentence from the layout ("This
     photo couldn't be added to the report." / "This image couldn't be
     added to the report."), so the texts stay in the layout (D52), and
     the renderer prints it in the frame when `RenderJob.images` has no
     copy for the id. A thumbnail without a copy stays an empty frame.
  2. **A document this phone doesn't hold** (reading 3): its kind line
     ends " · Not on the phone that built the report" and it has no
     page; it is never also "Sent separately".
  3. **S06-11 AC6's corrected step 1** (`propertyText`), if S06-11's
     change isn't in yet.

  The rest of the readings are decided as built ("Developers' readings
  from S06-8, S06-9, S06-11, S06-12 and S06-20"); reading 7 is S06-21.

**Handoff (Developer 2, 2026-12-10, on `cede8e3`; Ready for QA)**

AC1 to AC6 are built with tests; AC7 needs the owner's phone and S06-13's
build. Paths under `app/`.

**What changed**

- `lib/core/domain/report/report_layout.dart` (new, pure; AC1 to AC6):
  `layoutReport(report, form:, fonts:, appVersion:)` gives a
  `ReportLayout`: the sections after the form in design 6.7's order
  (cover and index, summary, work, photos, documents; a section with
  nothing behind it is absent), each a flat list of blocks, and the index
  (the form first). Blocks: `ReportParagraph` (text a person can make
  long, and the lines that hold it: notes one per typed line, captions,
  practice and entry descriptions, file names, an entry's line, which
  lists map features), `ReportHeading`, `ReportRow`, `ReportIndexLine`,
  `ReportPhotoBlock`, `ReportMissingPhoto`, `ReportThumbnails` (five to a
  row), `ReportDocumentImage`, `ReportPageBreak`, `ReportGap`. Each
  block's `cells` are what it puts in a row, column or cell;
  `overlongCells` finds any over 200 characters (user-perceived). Every
  text goes through `printableText` for the face it is set in
  (`ReportTextStyle` names a bundled file and a size). The cover's facts
  are one value per row (each owner, account, county and version on a
  row of its own), then `disclaimerParagraphs()`, the statement
  (`formStatementText`, the form's real page count), the form file's two
  credit lines, "Contents", a line per section and "Sign and date: page
  9" (`signPage`, the certification date's page). The texts of "Texts and
  labels" are constants here (`reportCoverTitle`, `reportSectionTitle`,
  `workStatusTitle`, `photoSourceText`, `photoNotOnPhoneText`,
  `sentSeparatelyText`, `appFooterText`, `entryLineText`).
- `lib/core/domain/about_texts.dart` (AC3): `disclaimerParagraphs()`,
  RPT-11's three sentences; `importantParagraphs` starts with them.
- `lib/core/domain/report/report_copies.dart` (new, AC5): 1,280 px,
  320 px, quality 75, and `reportCopySize` (never enlarged).
- `lib/core/data/report_photo_copies.dart` (new, AC5, AC6):
  `ReportPhotoCopies.make(report, propertyId:)` makes, on the main
  isolate, with `DisplayCopyMaker`, a 1,280 px copy of each appendix
  photo, a 320 px thumbnail of each photo an entry shows, and a 1,280 px
  copy of each image document, in `<cache>/report_copies/build_*`, from
  the display copy (the original when there is none); sizes read from the
  headers. `ReportCopies.delete()` removes the folder. Nothing calls it
  yet: S06-13 makes the copies, builds the job and deletes them.
- `lib/core/domain/report/report_inputs.dart`, `lib/core/data/report_service.dart`:
  `ReportPhoto.mimeType` (optional, added), so a copy can be made from
  the original's file when the display copy isn't there.
- `lib/core/report/report_renderer.dart`: `RenderJob.sections`
  (`ReportLayout?`; null only in the form's own tests) and
  `RenderJob.images` (`ReportImages`: `ReportImageCopy` path, pixels and
  bytes, by photo or document id).
- `lib/core/report/pdf/pdf_report_sections.dart` (new): each section a
  `pw.MultiPage` (Letter, 54 pt margins, `maxPages: blockMaxPages`, 10),
  generated in order, then the cover generated last and inserted after
  the form (`generate(document, index: formPageCount)`); all are painted
  once the page list is whole, so the index's page numbers (a small
  widget that reads its section's first `PdfPage` when drawn) and the
  footer's "Page n of N" are final. The bookmarks are added in the
  package's order. Paragraphs are `Text(overflow: span)` in padding only
  (a missing photo's caption also in the box's sides and bottom).
  **Fonts:** `_DocumentFont`, a `pw.Font` whose `buildFont` returns
  `PdfFormPages.font(file)`, the form's own `ExactWidthTtfFont`; the
  theme and every style use them. **Pictures:** `PdfImage.jpegStream`
  with the copy's width, height and length, its bytes read from the file
  when the PDF is written, shown through `pw.ImageProxy`; a picture
  without a copy prints an empty 4:3 frame.
- `lib/core/report/pdf/pdf_report_renderer.dart`: `drawReport` builds on
  a `pw.Document` (its `PdfDocument` takes the form's pages as before)
  and returns `sections` too; it paints every page itself, so writing the
  document is still all `render` does, through `FilePdfStream`.
- Tests: `test/core/domain/report/report_layout_test.dart` (new),
  `test/core/report/pdf/pdf_report_sections_test.dart` (new),
  `test/core/data/report_photo_copies_test.dart` (new),
  `test/core/domain/report/report_copies_test.dart` (new), one test in
  `test/core/domain/about_texts_test.dart`. Support:
  `test/support/report_copy_fakes.dart` (new: `headerJpeg`,
  `HeaderJpegCopyMaker`, `HeaderSizeReader`, `reportRenderJob`) and
  `test/support/pdf_bytes.dart` (`pageTexts`: each page's text read
  through the fonts' `/ToUnicode` maps).

**How to verify (by criterion)**

- AC1: `report_layout_test.dart` "S06-12 AC1 …": the order; notes,
  descriptions and captions are paragraphs, never cells; the worst case
  (names, counties, owners and addresses at their limits, 50 owners and
  50 accounts, 21 practices of 200 characters, 500 entries with
  2,000-character notes in three paragraphs, 20 features of 100
  characters on each, two captioned photos and a 255-character file name
  each) has no cell over 200 and every note, caption, description and
  file name in its paragraphs, laid out in about 230 ms here (limit 5 s);
  the check itself; "?" for a character the fonts lack.
  `pdf_report_sections_test.dart`: twelve 2,000-character notes, one at
  least crossing a page, every word on the pages; and a scan that every
  `MultiPage(` in `lib/core/report/pdf/` passes `maxPages:`.
- AC2: `pdf_report_sections_test.dart` "S06-12 AC2 …", from the written
  file: cover on page 10; the index's numbers are the pages each section
  starts on; "Sign and date: page 9" last; the bookmarks' titles and
  pages; pages 1 to 9 have TPWD's footer and no app footer, every page
  from 10 has exactly one "Home Ranch · 2026 · Page n of N" with the
  right n and N, and none says "signature"; five fonts, five
  `/FontFile2` programs, ten `/BaseFont` names, five different tags, every
  `/W` width equal to `FontMetrics`' within 0.00001 of a thousandth, and
  the note's "Ω" (which no form page prints) in Liberation Sans regular's
  one map; `drawReport`'s document holds exactly the form's five
  `ExactWidthTtfFont` objects.
- AC3: the layout test (the paragraphs in order, the real page range on
  a form that grew past 9 pages) and the PDF test (the same texts in
  order on page 10); the scan of every string literal in `lib/` (with the
  analyzer's parser) for "official" finds none, and finds one when one is
  planted.
- AC4: the layout tests "S06-12 AC4 …" (the summary from the dashboard,
  the work under its headings with notes, then thumbnails; the four
  group headings; `entryLineText` for each of the six `LoggedSiteStatus`
  values: "Logged on site" for `onSite` only, never the word "No").
- AC5: `report_photo_copies_test.dart` (sizes, quality 75, sources, the
  folder, deletion, the originals' and display copies' bytes and times
  unchanged; the original used without a display copy; a failed copy or
  a missing file leaves nothing); `pdf_report_sections_test.dart` (each
  copy is one `/DCTDecode` image, byte for byte, no `/SMask`; with
  photos 471,138 bytes against 92,735 photo-free plus 377,255 of copies,
  0.2% off; the appendix's details, captions and the missing photo's
  box); a scan that `core/report/` makes pictures with
  `PdfImage.jpegStream` only, but for the logo's `PdfImage.file`, and
  never uses `MemoryImage`.
- AC6: both test files: the list (name; kind, date, "Sent separately"
  for PDF, Word, ODT, RTF and text; the entry), then a page with the
  image's name and its picture.
- AC7 (manual, needs the phone and S06-13). On this host, 500 entries
  with notes and no photos render in the render isolate to 100 pages,
  315,525 bytes, in under 1 s (printed by the test).
- **QA's starting point:** a sample with real JPEGs (made with Pillow:
  12 photos at 1,280 px and 320 px, quality 75; one photo not on the
  phone; a PDF, a scanned page, a Word file and a missing PDF):
  `/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/dev2-s06-12-sample.pdf`,
  **22 pages, 1,504,242 bytes** (copies 1,393,211 bytes; the same report
  photo-free, `dev2-s06-12-sample-photo-free.pdf` beside it, 22 pages,
  105,363 bytes). `pdffonts` lists the five fonts, embedded, "sub yes";
  `pdfimages -list` lists the logo and its mask (page 1) and 25 JPEGs.
  The generator is `dev2-s06-12-sample_test.dart` in the same folder
  (copy it into `test/` to run it; the copies are in
  `dev2-s06-12-sample-copies/`).

**Checks (T4).** `flutter analyze`: no issues. `dart format
--set-exit-if-changed lib test tool`: clean. The committed shards, one
after another: `--shard 1 --of 3`: 249 files, 3,508 passed, 3 skipped;
`--shard 2 --of 3`: 249 files, 3,607 passed, 1 skipped; `--shard 3 --of
3`: 248 files, 3,350 passed, 8 skipped (746 files). Shard 3's first run
failed the spelling guard on a `pdf` color constant with the British
spelling; the frame's
gray is now a `PdfColor` of its own, and shard 3 and
`pdf_report_sections_test.dart` passed again after it.

**Readings and questions** (texts not in "Texts and labels" are for the
analyst)

1. The summary uses Home's words, which aren't in the table: "Activities
   met in 2026", "1 of 7", the 3-of-7 status line, the activities'
   states, each practice's status and "12 of 60 acres" or "6 entries",
   and "Retired practices" with its paragraph, subtitle and progress.
2. The cover's "Plan version" with none in effect says "No plan in
   effect" (S06-13 AC4's words). A missing majority county or total
   acres leaves its row out. Accounts are "R-0001 (Llano County)"
   (`accountsText` with counties) on the cover always.
3. The documents' list: the name, then "Receipt · Mar 5, 2026" (the
   document kind's label and the date added), with " · Sent separately"
   when it is one, then the entry as "Feb 3, 2026 · Brush management". A
   document not on this phone is listed with no mark; the table gives it
   none.
4. A photo's details line is "Feb 4, 2026 · 30.75102, -98.67541 · Taken
   in the app" (the date taken, else the entry's date, else the date
   added). Its caption is the paragraph under the picture; a missing
   photo's caption closes its box.
5. With no words given: a photo on the phone whose copy can't be made, an
   image document likewise, and a thumbnail of a photo not on the phone
   print an empty frame.
6. "The most owners and accounts the forms allow": the app sets no
   limit, so the worst case uses 50 of each.
7. Characters the fonts lack in the evidence sections print as "?", but
   the review screen's advice lists only the form's answers (S06-6).
   Should it list notes, captions and names too?
8. The footer and the cover print the property's name as the pages do
   ("?" for an emoji), not as O71's title does (the emoji left out).
9. The thumbnail's quality is 75, as the appendix copy's; AC5 names a
   quality for the 1,280 px copy only.
10. `estimatedPdfBytes` assumes 250 KB a photo; the sample's synthetic
    photos come to about 116 KB each (copy and thumbnail). AC7's device
    check should set it.
11. `pdf` checks `maxPages` in debug builds only (an `assert`); in a
    release build the render's time limit is the backstop.

**Handoff note (Developer 2, 2026-12-10, on `a343b66`: the next fix)**

The analyst's corrections to AC5 and AC6 ("The next fix", items 1 and
2; item 3 is in S06-11's note of today). Paths under `app/`.

- `lib/core/domain/report/report_layout.dart`: new constants
  `photoNotAddedText` ("This photo couldn't be added to the report."),
  `imageNotAddedText` ("This image couldn't be added to the report.")
  and `documentNotOnPhoneText` ("Not on the phone that built the
  report"), the texts of "Texts and labels". `ReportPhotoBlock` and
  `ReportDocumentImage` carry `missingCopyText` (through `printableText`,
  in the body style), and it is one of their `cells`. A document this
  phone doesn't hold (`ReportDocumentMark.missing`) has its kind line
  end " · Not on the phone that built the report"; it was already never
  "Sent separately" and never a page.
- `lib/core/report/pdf/pdf_report_sections.dart`: `_picture` takes the
  block's `missingCopyText`; without a copy, the photo's or image's
  4:3 frame (as before) holds that sentence, centered, in the body
  style. A thumbnail passes none and stays an empty frame.
- The details line already left out a part with no value with its
  " · "; a test now pins it. Both copies are at quality 75: one constant,
  `reportCopyJpegQuality`, which `ReportPhotoCopies` passes for every
  copy, already pinned by `report_copies_test.dart` and
  `report_photo_copies_test.dart` (every request at 75).
- Tests. `test/core/domain/report/report_layout_test.dart`: AC5, a photo
  carries "This photo couldn't be added …"; AC5, the details line
  without coordinates or source ("Feb 3, 2026", "Feb 3, 2026 · 30.75102,
  -98.67541"); AC6, documents not on the phone (a PDF and an image) end
  with the new mark, none "Sent separately", no page; AC6, an image
  document carries "This image couldn't be added …". In the existing
  AC6 list test, the line that held reading 3's "no mark" for
  `gone.pdf` now expects the mark (the criterion changed).
  `test/core/report/pdf/pdf_report_sections_test.dart`, read back from
  the file: without copies, both photos' frames print the sentence
  above their details, the missing photo keeps its own sentence and
  the pages before "Photos" (the thumbnails) print neither; with every
  copy, no page says "couldn't be added"; an image without a copy
  prints "scan.jpg This image couldn't be added to the report." on its
  page, and `gone.jpg` is listed "Receipt · Mar 5, 2026 · Not on the
  phone that built the report" with no page of its own. Each new test
  needs the change: before it, the layout tests don't compile (no
  `missingCopyText`) and the PDF tests find none of the three texts.
- **Checks (T4).** `flutter analyze`: no issues. `dart format
  --set-exit-if-changed lib test tool`: 0 changed. The committed shards,
  one after another, from `app/` (`dart run tool/test_shards.dart
  --shard k --of 3 --run`): shard 1, 250 files, +3426 ~5; shard 2, 250
  files, +3255 ~5; shard 3, 250 files, +3830 ~4; all passed (750 files,
  10,511 passed, 14 skipped). `report_layout_test.dart` and
  `pdf_report_sections_test.dart` are in shard 1,
  `report_properties_test.dart` in shard 2. Shard 1's first run was
  stopped by my own 10-minute limit on the command at +2300 (no test had
  failed); it was rerun whole with a longer limit, and its counts are
  the rerun's.
- AC7 is unchanged: the owner's phone, once S06-13's "Build PDF" exists.

### S06-13 Build, keep, open, share and delete

Status: Done (QA Sprint 6 round 6: AC1 to AC8, AC10 and AC11 pass; AC9 the owner's, with the appraisal district; the phone steps are in the QA report; observations 19 and 20)
Traces: RPT-1, RPT-3, RPT-5, D3, D5, D12, D43, D44, D48, D51; design 6.8

As a landowner, I want to build the year's PDF, keep each one I build and
share it, so that I can file it and still open what I filed.

**Acceptance criteria**

1. Given "Build PDF", when the build succeeds, then it has run design
   6.8's steps (inputs in one transaction; photo copies on the main
   isolate; render in a spawned isolate to a temporary file; hash; move
   into the file store), and there is one new `reports` row with the
   year, the plan version that counts (null with none), `appVersion`, the
   form's revision, the sections, pages, size and hash, a `file_states`
   row of kind `report`, and the file at `reports/<propertyId>/<id>.pdf`,
   the two rows written in one transaction. [unit]
2. Given a build that is stopped, fails or reaches the time limit, then no
   row is written and no file is left, the temporary file included.
   [unit]
3. Given a second build of the same year, then a second row and file are
   added and the first row and file are unchanged. [unit]
4. Given built reports, then "Built reports" lists each with its date,
   plan version, app version, pages and size, newest first (RPT-5), and
   "No PDF built for 2026 yet." when there is none. [widget]
5. Given a built report, when "Open" is tapped, then the file goes to
   `DocumentOpener`; when "Share" is tapped, then a copy named "2026
   Annual Report - Home Ranch.pdf" (S06-7 AC3's safe name) is made in the
   cache folder, earlier copies there deleted first, and the share sheet
   opens with `application/pdf`; a failure shows its message. [widget]
6. Given "Delete", then "Delete this PDF?" asks; when confirmed, the row
   is soft-deleted and the file is left for the sweep. [widget]
7. Given a build running, when the user leaves the screen or a
   notification's route replaces the stack, then "Stop building the
   PDF?" asks first (D43); given a build that finishes after the screen
   was left, then nothing is shown there (D48). [widget]
8. Given a backup made after a build, when it is restored, then the
   `reports` row and its file come back. [unit]
9. Given the owner's real year, when the owner builds it, signs it on the
   form's last page and shows it to their appraisal district beside
   TPWD's blank form, then what the district says is recorded (Q220's
   safeguard, O62). [manual, Needs device]
10. Given "Build PDF" tapped, then "Building the PDF…" shows with "Stop";
    "Stop" shows "Stopped. No PDF was saved."; a failure shows "The PDF
    couldn't be built."; the time limit shows "The PDF took too long to
    build and was stopped."; success shows "PDF built: 38 pages, 4.2 MB."
    and the new report at the top of the list. [widget]
11. Given "Export CSV" whose file is written but whose share sheet
    fails, then "The CSV file couldn't be shared." shows, not "The CSV
    file couldn't be written."; a file that can't be written still
    shows "The CSV file couldn't be written." (S06-7 AC5). (Added on
    2026-12-10: S06-7's reading 2, the pattern of "The PDF couldn't be
    shared."; both shares' failures are in `report_screen.dart`.)
    [widget]

**Notes for the developer**

- **Files:** `core/data/report_build_service.dart` (the steps; it is
  `ReportService`'s "recording a build"), `report_repository.dart`
  (insert, soft delete), `features/reports/built_reports.dart`,
  `build_progress.dart`, `report_screen.dart`, `core/app/form_guards.dart`
  (a build in progress registers as unsaved work, D43).
- **Can start before S06-12 merges,** on a renderer that prints the form
  only, but isn't `Done` until the cover is in (RPT-11: every report).
- The `reports` row's id is a UUID v4 made before the file is moved
  under it, as photos do.
- Recording the build is a step of its own after the render (design
  6.11: a Viewer's build will skip it once roles exist).
- "Share" deletes earlier report copies by their own name pattern only.
- **AC8 and S06-20.** S06-20 changes the order of a restore's checks,
  not what a backup holds, so AC8 stands as written (design 9); once
  both are in, its restore runs through S06-20's order. (Added on
  2026-12-08.)
- **The `formRevision` comment** (the note under "Every report prints
  the form", below; QA's round 1 review, row "D49, O68") still says
  "null when the form's pages were left out". This story rewords it in
  `tables/reports.dart`, for example: "The form's revision as its file
  gives it ("07/08"). Every build sets it (O68); null only in a row
  this build didn't write.", and runs `build_runner`. (Added on
  2026-12-08.)
- **Every report prints the form** (O68): `form_revision` is always the
  form file's revision and `sections` always starts with `form`. The
  column stays nullable as S06-1 built it (no schema change; a null is
  only ever read, from a row this build didn't write). Its doc comment
  in `tables/reports.dart` still says "null when the form's pages were
  left out"; this story rewords it and runs `build_runner`, which copies
  the comment into `database.g.dart` (no schema change). (Updated on
  2026-12-08 for O68.)

**Handoff (developer, 2026-12-10)**

Built on `3001cfb` (S06-20 merged), then, as the main session asked, with
`git diff 3001cfb b40213c` (S06-12 merged, and QA's rounds 3 and 4)
applied to the tree with `git apply --3way`: no conflict. Nothing in
`core/report/pdf/` changed; the build uses the renderer through
`ReportRenderer`, `RenderJob` (with S06-12's `sections` and `images`) and
`RenderRun` only. No package, no schema change (`reports.dart`'s comment
only, `build_runner` run: one comment in `database.g.dart`). Every text is
from "Texts and labels" but those in readings 1 and 2.

*What changed* (paths under `app/`)

- `lib/core/data/report_build_service.dart` (new): `ReportBuildService`
  (a `ReportBuilder`), `ReportBuild` (`stop()`, `outcome`), the outcomes
  `ReportBuilt`, `ReportBuildStopped`, `ReportBuildFailed(timedOut)`,
  `ReportCopiesMaker` and `printedSections` (the sections recorded:
  `layoutReport`'s index, the form first). Design 6.8's steps: (1)
  `ReportService.readInputs` (one transaction), `buildYearReport`,
  `layoutForm`, `layoutReport` (S06-12's sections), the fonts' and logo's
  bytes, `reportProperties`; (2) S06-12's `ReportPhotoCopies.make` on the
  main isolate, the copies deleted (`ReportCopies.delete`) when the build
  ends, however it ends; (3) `RenderRun.start` with the sections and the
  copies into `<cache>/report-builds/<id>.pdf`,
  the id a UUID v4 made first; (4) the SHA-256 off the main isolate, the
  file into the store (`FileStore.save` from the temporary file, which is
  then deleted: the store has no move, reading 4), and
  `ReportRepository.recordBuild`, under the store lock. "Stop" works
  until the rows are being written; a file moved and then not recorded is
  deleted; the temporary file goes in every case.
- `lib/core/data/repositories/report_repository.dart`: `recordBuild`
  (the `reports` row through the write path and the `file_states` row,
  kind `report`, `has_original`, `queued`, in one transaction),
  `softDelete`, `watchListed` (with the plan version's number),
  `BuiltReportFields`, `ListedReport`.
- `lib/core/data/tables/reports.dart`: `formRevision`'s comment, as the
  notes give it (O68).
- `lib/core/data/report_files.dart` (new): `BuiltReportFiles`: "Open"
  (never throws; a file not on this phone is `fileNotFound`) and
  "Share"'s copy (throws when the file isn't here).
- `lib/core/platform/report_share_copy.dart` (new): `ReportShareCopier`,
  `CacheReportShareCopier` (the cache folder, earlier copies deleted
  first by `isReportShareFileName` only, as CSV exports are).
- `lib/core/domain/report/export_names.dart`: `isReportShareFileName`.
- `lib/core/domain/report/built_report_texts.dart` (new, pure): the
  texts of building, the list, "Delete this PDF?" and the messages.
- `lib/core/data/providers.dart`: `reportRepositoryProvider`.
  `lib/core/app/report_providers.dart`: `reportRendererProvider` (`pdf`'s),
  `reportBuilderProvider` (with `ReportPhotoCopies` on the store, the
  display copy maker, the size reader and the cache folder),
  `builtReportsProvider`,
  `reportShareCopierProvider`, `reportFilesProvider`.
- `lib/features/reports/built_reports.dart` (new): "Built reports"'s list
  and `askDeletePdf`. `build_progress.dart` (new): "Building the PDF…"
  with "Stop", and `askStopBuilding`.
- `lib/features/reports/report_screen.dart`: "Built reports" after "The
  package", then "Build PDF" (or the progress), then "Export CSV"; Open,
  Share, Delete and the build, each late answer checked by the route
  (D48). D43: the screen is wrapped in a `DiscardGuard` whose
  `FormSession` reads "a build runs": Back and a notification's route
  that replaces the stack ask "Stop building the PDF?", "Stop and leave"
  stops the build. AC11: the CSV's write and share are caught apart.
- Tests' support: `test/support/report_build_fakes.dart` (new: renderers
  that write, wait or throw in the spawned isolate; the service on a
  test's database and folders; `FolderCopies`, a copies maker whose
  folders a test checks; `FakeReportBuilder`,
  `FakeReportShareCopier`, `recordTestBuild`); `backup_fakes.dart`:
  `FakeShareSheet` can fail or wait; `system_bar_surfaces.dart`: the two
  new dialogs, by `clearBy` as the other dialogs are.
- `test/core/widgets/form_session_qa_test.dart` (QA's round 4 scan of
  every `FormSession` in `lib/`, merged with S06-12): the report screen
  is the seventh form, added to its pinned list and its name ("seven"),
  as D43 asks; nothing else in it changed. For QA to confirm.

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `core/data/report_build_service_test.dart`, "S06-13 AC1" (4): the row (UUID v4, year, plan version, `0.6.0+7`, `07/08`, `["form","cover","summary"]`, pages, size and SHA-256 of the stored file), the `file_states` row, the file at `reports/<propertyId>/<id>.pdf`, rendered in the isolate named "report render" into `<work>/<id>.pdf` with the sections and a report copy that was there during the render; the copy's folder and the temporary file are gone; no plan gives null; a refused `file_states` insert leaves no `reports` row and no file (one transaction); `pdf`'s own renderer (with S06-12's sections): the form's 9 pages and more, the row's pages the PDF's page objects, its size and hash |
| 2 | same file, "S06-13 AC2" (6): the report copies gone after a stopped, a failed and a timed-out build; "Stop" while rendering and before it, a renderer that throws, the time limit (timed out), a missing property and a refused `reports` insert: no row, no `file_states` row, no file in the store or the work folder |
| 3 | same file, "S06-13 AC3": a second build adds a row and a file; the first row is equal and its file byte for byte; listed newest first |
| 4 | `features/reports/built_reports_test.dart`, "S06-13 AC4" (2): "No PDF built for 2026 yet." under "Built reports", after "The package"; two builds newest first with "Built Dec 8, 2026", "Plan version 1 · App 0.6.0 · 38 pages · 4.2 MB" and "No plan in effect · App 0.6.1 · 9 pages · 1.2 MB", a 2025 and a deleted build not listed; the date is a moment near midnight whose UTC date differs (observation 85). `core/domain/report/built_report_texts_test.dart` (3); `core/data/report_repository_test.dart`, "S06-13 AC4" |
| 5 | `built_reports_test.dart`, "S06-13 AC5" (4): "Open" gives the stored path and `application/pdf`; a failed open, no app and no file say "This file couldn't be opened."; "Share" copies as "2026 Annual Report - Home Ranch.pdf" and shares the copy as `application/pdf`; a failed copy, a file not here and a failed share sheet say "The PDF couldn't be shared." `core/platform/report_share_copy_test.dart` (3): the copy, earlier copies deleted (a CSV, a zip, another PDF and a folder stay), a failed copy leaves nothing. `core/domain/report/export_names_test.dart`, "S06-13 AC5" |
| 6 | `built_reports_test.dart`, "S06-13 AC6": "Delete this PDF?" with "The PDF built on Dec 8, 2026 will be removed from this phone."; "Cancel" keeps it; "Delete" sets `deleted_at` and the store keeps the file. `report_repository_test.dart`, "S06-13 AC6" |
| 7 | `features/reports/build_progress_test.dart`, "S06-13 AC7" (6): the app bar's back and system back ask; "Keep building" stays and the build goes on; "Stop and leave" stops it, leaves and shows nothing; no build, no question; a notification's Home route asks, "Keep building" drops it, "Stop and leave" stops and goes Home; a build that fails or succeeds while the plan screen is over the report screen shows nothing, and the new report is listed back on it (D48); a screen removed without asking stops its build |
| 8 | `core/data/backup_service_test.dart`, "S06-13 AC8": a build by the service, a backup after it, a restore into an empty app: the `reports` row and its file are back, every row and file as the source's |
| 9 | Manual, needs the owner (below) |
| 10 | `build_progress_test.dart`, "S06-13 AC10" (5): the request (property, 2026, the form, today, the catalog), "Building the PDF…" with "Stop" in place of "Build PDF", the year choice off while it runs; "Stop" and its message; "Stop" off once tapped; failed and timed out; "PDF built: 38 pages, 4.2 MB." with the new report first |
| 11 | `features/reports/report_screen_test.dart`, "S06-13 AC11" (2): a written CSV whose share sheet fails says "The CSV file couldn't be shared." and not "written"; a failed write still says "written"; a share that fails after the screen was left shows nothing. (Before the fix the first fails: the old code said "written".) |

*Readings and questions*

1. **For the analyst: "The PDF couldn't be deleted."** A refused or
   failed soft delete needs a message and the table has none; this one
   follows "The entry couldn't be deleted.".
2. **For the analyst: "Open"'s messages.** The table gives "This file
   couldn't be opened." for "Open" fails; it is shown for every failure,
   a file not on this phone and no PDF app included. The documents
   section says "This file is no longer on this phone." and "No app on
   this phone can open PDF files. Install one from the Play Store and try
   again." (`noAppToOpenMessage`) for those two;
   should the report use them? Also "1 page" for one page (never, while
   every report prints the 9-page form).
3. **S06-12's parts, wired** (after the merge): the sections recorded
   are `layoutReport`'s index (the form, the cover, then what the year
   has). The copies' folder is under `<cache>/report_copies/`; a build
   killed with the app leaves it, as reading 5 says of the temporary
   file. Nothing in the renderer's interface is missing.
4. **The move is a copy.** `FileStore` has `save` (a stream copy that
   leaves no partial file) and no rename, so the temporary file is
   copied into the store and then deleted. A rename would need a new
   `FileStore` method; not needed for a few MB.
5. **The temporary folder** is `<cache>/report-builds/`. A build killed
   with the app (not by "Stop") leaves its file there until Android
   clears the cache; the app doesn't sweep it.
6. **"Stop" while the rows are written** is too late: the build is kept
   and "PDF built: …" shows. The year choice is off while a build runs,
   since the build and its messages are that year's.
7. **D43 and D48:** "Stop and leave" shows no "Stopped…" message,
   although the route is current until the pop. A notification's route
   that is pushed over the screen asks nothing (as for forms); the build
   goes on and its end shows nothing until the user is back, when the
   list has it. A screen removed without asking stops its build.

*Phone checks*

- **S06-11 AC9** (now possible): 1. Install the build with S06-11 and
  S06-13. 2. For a property and 2026, answer an owner's name with a
  curly apostrophe (O’Brien), check a Part II box and write three lines
  in Part V. 3. Before building, note memory with `adb shell dumpsys
  meminfo com.wildlifeplantracker.app`; tap "Build PDF" and time it to
  "PDF built: …"; run `dumpsys meminfo` again during the build and keep
  the highest "TOTAL PSS". 4. "Open" it in a PDF app: nine pages, the
  logo on page 1, the name, the X and the lines. 5. "Share" it and print
  at 100% (not "fit to page"): the borders and page numbers are on the
  paper. Record the phone, the time, the peak memory, the PDF app and
  the printer.
- **S06-13 on the phone:** 1. Build twice: two rows, the newer first,
  each with its date, plan version, "App 0.6.0", pages and size. 2.
  "Build PDF", then "Stop" at once: "Stopped. No PDF was saved." and no
  new row. 3. During a build, Back: "Stop building the PDF?"; "Keep
  building" finishes it; again with "Stop and leave". 4. During a build,
  tap a reminder: the question first. 5. "Open": the PDF app. "Share":
  Gmail shows the attachment as "2026 Annual Report - <property>.pdf";
  share twice and check, in Files, that one copy is in the app's cache
  (if Files shows it). 6. "Delete": the question, then the row goes. 7.
  Make a backup, restore it: the reports come back and open. 8. "Export
  CSV" with no app able to receive it, if the phone allows: "The CSV file
  couldn't be shared." (otherwise unit-tested only).
- **AC9** (the owner): build the real 2026 year, sign it on the form's
  last page ("Sign and date: page 9" on the screen), show it to the
  appraisal district beside TPWD's blank form, and record what the
  district says (Q220, O62).

*Runs* (this tree, with the upstream patch): `flutter analyze` no
issues; `dart format --set-exit-if-changed lib test tool` 0 changed; the
committed shards from `app/`, `dart run tool/test_shards.dart --shard k
--of 3 --run`, one at a time: shard 1, 252 files, +3411 ~7; shard 2, 252
files, +3637 ~1; shard 3, 251 files, +3497 ~6; all passed (755 files).
Shard 3's first run failed only QA's form session scan (above), fixed
before its second run. The changed date tests
(`built_reports_test.dart`, `build_progress_test.dart`,
`report_build_service_test.dart`, `built_report_texts_test.dart`) also
ran with `TZ=Australia/Sydney`: +34, all passed.

### S06-14 Mark as filed (optional)

Status: Done (QA Sprint 6 round 7: AC1 passes, as updated on 2026-12-11; the handoff's phone check fits round 6's phone steps; observation 21)
Traces: RPT-5, RPT-3 (partly: the filed build is the one a later Reports folder in Drive names, design 6.2), NFR-15, D2, D5, D41, D51, O68; design 6.1, 6.2

(Updated on 2026-12-08 for O68.) The owner dropped "Leave the form pages
out": every report prints the app's copy of the form, and if a district
rejected it, the owner would use the app's form to fill in TPWD's own
Word file by hand. This story keeps only "Mark as filed", optional (the
main session's reading of O68; the owner can drop it too). The former
AC1 and AC2 are gone; the former AC3 is AC1.

As a landowner, I want to mark which built report I filed and when, so
that I can tell it from the year's other builds.

**Acceptance criteria**

1. Given a built report, when "Mark as filed" is tapped, then a date
   picker titled "Filed on" offers today by default and no future day;
   the row then shows "Filed Jan 15, 2027", and "Not filed" clears it;
   only `filed_on` changes. [widget] (Updated on 2026-12-11: as built,
   the handoff's readings 1 and 2.) Its first day is the build's local
   date, since a report can't be filed before it was built; when the
   phone's clock is behind that date, the first day is today. A refused
   or failed write of either shows "The filing date couldn't be saved."
   and changes nothing. The picker's range is the only place the first
   day is held: the repository refuses only a future day (a data
   validation, NFR-15), so a date before the build read from a restored
   or synced row is shown as stored.

**Notes for the developer**

- **Files:** `features/reports/built_reports.dart` (the button, the date
  picker, the row's "Filed …" line) and
  `repositories/report_repository.dart` (the write of `filed_on` alone,
  through the write path, D5), both after S06-13. No change to
  `report_layout.dart`, `year_report.dart` or `package_section.dart`.
- `filed_on` is a work date (D2); "Mark as filed" names one field (D41).
- Needs S06-13 only (its list of built reports and the repository).
- Optional (O68); if it isn't `Done` when the rest is, it moves to the
  next release.

**Handoff (developer, 2026-12-10)**

Built on `40eb611` (S06-13 merged). No schema change (`filed_on` is
S06-1's), no package, no generated code. Nothing in `report_layout.dart`,
`year_report.dart`, `package_section.dart`, `report_properties.dart` or
`core/report/pdf/` changed. Every text is from "Texts and labels" but the
failed write's message (reading 1).

*What changed* (paths under `app/`)

- `lib/core/data/repositories/report_repository.dart`:
  `ReportRepository.setFiledOn(id, DateTime?)`: the work date (D2) as
  `YYYY-MM-DD`, or null for "Not filed", through the write path (D5) with
  a companion that names `filed_on` alone (D41), so only `filed_on` and
  the stamp change and the change sink gets `filed_on` alone; the same
  value again writes nothing. It refuses (`ArgumentError`, nothing
  written) a day after today's local date by the clock and a date with a
  time of day, and (`StateError`) a deleted or missing report.
  `StoredReport.filedOn` and `readFiledOn` read `filed_on` tolerantly
  (D16, D17): a text that isn't a real date ("2027-13-45" passes the
  CHECK) reads as not filed and is kept.
- `lib/core/domain/report/built_report_texts.dart`: "Mark as filed",
  "Filed on", "Filed Jan 15, 2027" (`filedOnText`), "Not filed", and the
  failed write's message.
- `lib/features/reports/built_reports.dart`: on each row, "Mark as filed"
  after "Delete"; a filed row shows "Filed Jan 15, 2027" under its
  details line and "Not filed" in the button's place. `pickFiledOn`:
  Flutter's date picker with the help text "Filed on", opened on today,
  its last day today, its first the build's local date (reading 2).
- `lib/features/reports/report_screen.dart`: the two actions, each late
  answer checked by the route (D48), as "Delete" is.

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `features/reports/built_reports_test.dart`, "S06-14 AC1" (4): "Mark as filed" opens "Filed on" on today, the local date of a moment near midnight whose UTC date differs (observation 85), first day the build's date, last day today; OK writes `2027-01-20` to that row's `filed_on` alone (every other column of every row as stored, the other report's stamp unchanged), and the row reads "Built Jan 10, 2027", its details, "Filed Jan 20, 2027", "Open", "Share", "Delete", "Not filed"; a typed future day says "Out of range." and writes nothing; a typed earlier day is filed; "Not filed" clears `filed_on` alone and "Mark as filed" is back; "Cancel" writes nothing; a refused write of either says "The filing date couldn't be saved." and changes nothing. `core/data/report_repository_test.dart`, "S06-14 AC1" (5): the write and the change sink's `filed_on` alone; clearing, and the same value again writing nothing; today accepted and tomorrow refused near midnight, a time of day refused; deleted and missing reports refused; an unreadable `filed_on` read as not filed, `readFiledOn` never throwing. `core/domain/report/built_report_texts_test.dart`, "S06-14 AC1" (1) |

S06-13 AC4's row test (`built_reports_test.dart`) pins a row's texts
whole; it now lists "Mark as filed" after "Delete", with a comment. No
other test changed.

*Readings and questions*

1. **For the analyst: "The filing date couldn't be saved."** A refused or
   failed write of "Mark as filed" or "Not filed" needs a message and the
   table has none; this one follows S06-13's "The PDF couldn't be
   deleted." (also a question).
2. **The picker's first day is the build's local date**: a report can't
   be filed before it was built. If the phone's clock is behind the
   build's date, the first day is today. The AC names only "no future
   day"; for the analyst to confirm (or give another first day).
3. **"Not filed" writes at once**, without asking, as a toggle names its
   one field (D41). To change the date, "Not filed" and then "Mark as
   filed".
4. **The future day is also refused by the repository**, as an entry's
   start date is: the picker can't offer it, and the write path blocks it
   (a data validation, NFR-15).
5. **No surface on S04-43's list**: Flutter's date picker keeps its
   dialog in a `SafeArea`, as "Change date" (`change_date.dart`).

*Runs* (S06-14 and S06-16 built together in one tree, 2026-12-10 to
2026-12-11): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` 0 changed; the committed shards from
`app/`, `dart run tool/test_shards.dart --shard k --of 3 --run`, one at a
time: shard 1, 253 files, +3600 ~4; shard 2, 252 files, +3436 ~1; shard
3, 252 files, +3531 ~7; all passed (757 files). The first runs of shards
1 and 2 failed only on the catalog pins (S06-16's list) and on S05-18's
late-answer scan of `pickFiledOn` (a wait followed by an `if`, now a
`return`), fixed before the runs above. The changed date tests
(`built_reports_test.dart`, `report_repository_test.dart`) also ran with
`TZ=Australia/Sydney`: +25, all passed.

*Phone check*

1. Build a PDF, then tap "Mark as filed": "Filed on", today chosen, later
   days grayed. 2. Pick an earlier day: the row shows "Filed <day>" and
   "Not filed". 3. "Not filed": the line goes and "Mark as filed" is back.
4. Both themes; the row's buttons wrap on a narrow phone.

### S06-15 Attached PDFs as pages (Sprint 6's last story)

Status: Done (QA Sprint 6 round 11: AC9 passes; observation 22 closed "No change", its test renamed). QA Sprint 6 round 8: AC1 to AC5, AC7 and AC8 pass; AC6 recorded by the main session at the release (2026-12-12): the v0.6.0 release APK is 105,580,640 bytes against v0.5.0's 78,748,556 (+26,832,084). PDFium's share is 17,822,956 bytes (`libpdfium.so` 6,598,376 arm64-v8a, 4,324,288 armeabi-v7a and 6,886,848 x86_64, plus the gate libraries' 13,444); `libapp.so` grew 7,847,936 bytes over the three ABIs and the fonts add 1,066,094 compressed. CI's debug APK had grown 11,437,692 bytes with PDFium. The release notes say "about 27 MB", corrected after the run from the debug build's "about 11 MB"
Traces: RPT-2 (section 8), PHO-5, D10, F7, O29, O64 (Q225); design 5.6, 6.7, 6.8 (round 4: the producer)

Adds `pdfrx` (approved) and names its Dart half, `pdfrx_engine` (same
publisher), directly, as O29 did for the address lookup. Both sit behind
an interface in `core/platform/` (D10). If it slips, attached PDFs stay
listed as "Sent separately".

**Acceptance criteria**

1. Given an attached PDF, then its pages follow the documents list,
   unchanged, and the index and "Page n of N" count them (page counts
   read before the build, design 6.8 step 2). [unit]
2. Given a PDF that is damaged or needs a password, then it is listed as
   "Sent separately" and the build goes on. [unit]
3. Given an attached file, then it is read as untrusted input: its path
   is built from ids (D12), never read from a row; a file over the size
   limit is listed, not opened; and no failure in reading it ends the
   build (F7). [unit]
4. Given `app/lib/`, then only the adapter in `core/platform/` imports
   `pdfrx` or `pdfrx_engine` (the layers test). And the layer rules
   read every address of a directive: `directiveUris`
   (`test/support/import_rules.dart`) also returns each `if (…)`
   configuration's address of a conditional import or export, and a
   test plants `import 'a.dart' if (dart.library.io) 'package:pdf/src/…';`
   outside `pdf_internals.dart` and sees S06-11 AC1's rule fail.
   (Updated on 2026-12-10: QA's round 4, observation 17; a few lines,
   and a platform adapter is where a conditional import would first
   appear.) [unit]
5. Given `flutter test` on the cloud machine and in CI, then whether
   PDFium loads is found out first and recorded; if it does, S06-11 AC7's
   read-back becomes a test (the built blank form's words, read with
   PDFium, within design 6.7's tolerances of the reference table); if it
   doesn't, the read-back stays QA's recorded check and the handoff says
   why. [unit] or recorded
6. Given the release APK, then its size before and after is recorded in
   the handoff and in the release notes. [manual]
7. Given CLAUDE.md's stack table, then it names `pdfrx` and `pdfrx_engine`
   (the main session's edit). [manual]
8. Given the PDFium reader as `pdfPagesProvider`'s reader, and a year
   whose documents on this phone are two PDFs, a Word file, an RTF file
   and a photo of a page, when the advice is worked out, then "Before
   you build" shows "2 documents can't be put into the PDF and will be
   listed as "Sent separately"." (the Word and RTF files), and a year
   whose only such documents are PDFs shows no such advice; given
   `NoPdfPages` as the reader, then the two PDFs are counted too (4), as
   built. A document not on this phone is still counted by "… isn't on
   this phone and will only be listed." alone. [unit] (Added on
   2026-12-11: the handoff's reading 2.)
9. Given a build with attached PDFs' pages, then the file's title,
   creator, subject and creation date are the rendered file's, read
   from the file's bytes, the first three still UTF-16 text strings;
   its producer is "PDFium"; and no property holds anything from an
   attached PDF's own properties (its title, author or producer).
   [unit] (Design 6.8, round 4; observation 22.) (Added on 2026-12-11:
   observation 22 closed "No change"; "AC9, the test change", below.)

**Notes for the developer**

- **AC9, the test change** (added on 2026-12-11: design 6.8 and 9,
  round 4). A test change only: no file under `lib/` changes. In
  `test/core/platform/pdf_pages_pdfium_test.dart`:
  1. The test "S06-15 (as built, observation 22; the handoff's reading
     4): with attached pages put in, the producer is "PDFium", not the
     app's" becomes "S06-15 AC9 (observation 22): with attached pages
     put in, the producer is "PDFium" and the other properties are the
     rendered file's". T3: observation 22 is closed "No change", so the
     name loses "(as built)".
  2. Its comment says what design 6.8 decided (round 4): PDFium writes
     the whole file again and names itself as the producer, has no call
     that writes a property, and that stands; the creator still names
     the app. A change in PDFium's text shows in this test on the
     commit that changes `pdfrx`'s version.
  3. Its attached PDF is given a title, an author and a producer of its
     own (`pw.Document(title:, author:, producer:)`; for example a
     parameter of the file's `attachedPdf` helper, or a document of the
     test's own), and none of the three texts is in any of the built
     file's properties.
  4. The title, creator, subject and creation date (`/CreationDate`,
     which AC1's test doesn't read) of the built file, read from its
     bytes, equal the rendered file's, and the title, creator and
     subject are still UTF-16 text strings (after `FE FF`), read as
     S06-11 AC6's tests read them. The producer expectations stay: the
     rendered file's is the app's, the built file's is "PDFium".
  5. Nothing else changes; AC1's test keeps its own property check. The
     next QA report then lists 45 "(as built)" tests. QA's round 7
     notes on the code are not folded in ("QA round 7's observation
     21").
- **Files:** `core/platform/pdf_pages.dart` (interface and adapter),
  `test/support/pdf_page_fakes.dart`, `core/report/pdf/` (appending the
  pages), `report_layout.dart` (the documents section, the index's
  count), `report_build_service.dart` (page counts before the build),
  `pubspec.yaml`, `test/core/layers_test.dart`,
  `test/support/import_rules.dart` (AC4's conditional imports; updated
  on 2026-12-10).
- **If S06-15 slips**, AC4's conditional-import change goes with it to
  the next release: no file in `lib/` has a conditional import today
  (observation 17). (Added on 2026-12-10.)
- **AC8, the advice's count** (added on 2026-12-11: the handoff's
  reading 2). Built with S06-15's finish, in the commit that makes the
  PDFium reader `pdfPagesProvider`'s, so the advice never says less than
  the build does. The advice stays pure (`report_advice.dart`): it is
  told whether PDFs go in (for example a `pdfsGoIn` flag from
  `report_providers.dart`, true when the reader is not `NoPdfPages`),
  and with it counts only `sentSeparately` documents that aren't
  `isPdfDocument`. `ReportDocumentMark` and the package's counts don't
  change. A PDF that turns out damaged, locked or over 50 MB is listed
  "Sent separately" in the PDF and the advice doesn't foresee it: the
  review reads no PDF (design 6.8: page counts are read at the build),
  and no file size is in `ReportDocument`. No new text. If S06-15
  slips, AC8 slips with it and the advice stays as built.
- **The size limit** is the analyst's: 50 MB per attached PDF, one
  constant.
- The handoff records both packages' versions and what else they bring.

**Handoff (developer, 2026-12-10)**

Built on `c8445dd`. **Blocked on packages.** `flutter pub add pdfrx
pdfrx_engine` resolved `pdfrx` 3.6.0 and `pdfrx_engine` 0.10.6 (both
espresso3389.jp, published 2026-12-08), and they bring four packages that
are not in `pubspec.lock`, not in CLAUDE.md's stack table and not
published by flutter.dev, dart.dev or tools.dart.dev:

| Package | Version | Publisher | Latest release | Brought by |
| --- | --- | --- | --- | --- |
| `pdfium_dart` | 0.4.4 | espresso3389.jp | 0.4.4, 2026-11-17 | `pdfrx_engine` (PDFium's FFI bindings and its native-asset build hook) |
| `pdfium_flutter` | 0.4.4 | espresso3389.jp | 0.4.4, 2026-11-17 | `pdfrx` (packages PDFium in the APK) |
| `rxdart` | 0.28.0 | fluttercommunity.dev | 0.28.0, 2024-06-14 | both |
| `synchronized` | 3.6.1+2 | tekartik.com | 3.6.1+2, 2026-12-08 | both |

`pdfrx_engine` alone needs `pdfium_dart`, `rxdart` and `synchronized`, so
naming only the Dart half doesn't avoid them. The resolution also raises
the lock's Flutter floor from 3.47.0 to 3.50.0 (this machine and CI have
3.50.1), and `pdfrx_engine`'s README says a native build needs a C
toolchain (`native_toolchain_c`, already in the lock) for a small library
of its own. So the packages were taken out again (`pubspec.yaml` and
`pubspec.lock` are unchanged), and the parts that need them are in a
bundle for when the owner approves the four (an open question for the
analyst to list).

*What changed* (paths under `app/`; no package, no schema change)

- `lib/core/platform/pdf_pages.dart` (new): the interface `PdfPages`
  (`count(path)`, never throws, `PdfPagesCounted(n)` or
  `PdfPagesNotRead(password | damaged | unavailable)`; and
  `insert(source, target, inserts)`, the attached PDFs' pages put in
  place of the pages the renderer left, false and no target on any
  failure), `PdfPagesInsert`, and `NoPdfPages`, the provider's reader
  until `pdfrx` is in: it reads no PDF, so every PDF stays "Sent
  separately", as before. `pdfPagesProvider`.
- `lib/core/domain/report/attached_pdfs.dart` (new, pure):
  `attachedPdfSizeLimit` (50 MB, 50,000,000 bytes, the app's MB),
  `attachedPdfReadLimit` (30 s per file, mine), `isPdfDocument` (the
  stored copy's extension is `pdf`, by name or MIME type),
  `attachablePdfs` (the list's PDFs on this phone, in order) and
  `AttachedPagesPlace` (a document's first page and count in the file).
- `lib/core/data/report_attached_pdfs.dart` (new): `ReportAttachedPdfs`.
  `read` counts each attachable PDF on the main isolate (design 6.8 step
  2): the path is `FileKey(document, propertyId, documentId, 'pdf')`
  (D12; the row's `local_path` and file name are never read), a link or
  folder at that place isn't read, a file over 50 MB is never opened, a
  count that throws, needs a password, is damaged or passes the read
  limit leaves the PDF out ("Sent separately"), and the others go on.
  `insert` hands the places and files to `PdfPages.insert` under the
  render's time limit, and gives false (no target left) on any failure.
- `lib/core/domain/report/report_layout.dart`: `layoutReport(…,
  attachedPdfs:)` takes the counts by document id; a counted PDF loses
  " · Sent separately" and gets a `ReportAttachedPages(documentId,
  pageCount)` block after the documents list and the image pages, in the
  list's order; a count for anything else (a Word file, an image, a
  document not on the phone, zero) is ignored. `ReportLayout
  .attachedPages`. `year_report.dart`: the mark's comment only.
- `lib/core/report/report_renderer.dart`, `pdf/pdf_report_renderer.dart`,
  `pdf/pdf_report_sections.dart`: at each `ReportAttachedPages` the
  section's `MultiPage` ends and that many empty Letter pages are added
  (no footer), then the blocks after it go on in a new `MultiPage`. The
  page list counts them, so the index, the bookmarks and every "Page n
  of N" do; `RenderedReport.attached` says where they are, read from the
  finished page list (after the cover's insertion).
- `lib/core/data/report_build_service.dart`: `attachedPdfs` (optional);
  step 2 counts the pages and lays the sections out with them; after the
  render, the pages are put in (`<id>.pages.pdf` in the work folder,
  renamed over the temporary file) before the hash. When they can't be
  (F7), the file is rendered again with the PDFs listed "Sent separately"
  and the build is kept. `lib/core/app/report_providers.dart` wires
  `ReportAttachedPdfs` with `pdfPagesProvider`.
- AC4: `test/support/import_rules.dart`: `directiveUris` also returns
  each `if (…)` configuration's address of a conditional import or
  export, however the directive is spread over lines.
  `test/core/layers_test.dart`: S06-15 AC4's rule (only
  `core/platform/pdf_pages.dart` imports `pdfrx`, `pdfrx_engine`, or the
  PDFium packages they bring), and the planted
  `import 'a.dart' if (dart.library.io) 'package:pdf/src/…';` that fails
  S06-11 AC1's rule outside `pdf_internals.dart` (before the change the
  rule missed it: only `a.dart` was read).
- Tests: `test/support/pdf_page_fakes.dart` (new, `FakePdfPages`),
  `test/core/data/report_attached_pdfs_test.dart` (new),
  `test/core/platform/pdf_pages_test.dart` (new), S06-15 groups in
  `report_layout_test.dart`, `pdf_report_sections_test.dart` and
  `report_build_service_test.dart` (one build with `pdf`'s renderer and
  the fake: the row counts the 4 pages, the fake is asked for the right
  place; one where the insert fails and the build is kept "Sent
  separately"). `report_copy_fakes.dart`'s `reportRenderJob` and
  `report_build_fakes.dart`'s `testReportBuildService` take the new
  argument.

*The bundle* (kept by the main session on the branch `wip/s06-15-pdfrx`,
never merged, in its folder `wip/s06-15-pdfrx/`; at repository paths,
never compiled or run): `pubspec.diff` (the two packages and the lock),
`app/lib/core/platform/pdf_pages.dart` with `PdfiumPdfPages` (opens with
`PdfDocument.openFile`, `PdfPasswordException` is "password", anything
else "damaged"; `insert` sets the report's `pages` with each place's
empty pages swapped for the attached PDF's and saves with `saveTo` to a
staging file renamed to the target; PDFium loaded once with
`pdfrxFlutterInitialize`, and unavailable when it doesn't load) and the
provider switched to it, `app/test/core/platform/pdf_pages_test.dart`
(the provider's test for it) and `pdf_pages_pdfium_test.dart` (AC5
first: PDFium counts a `pdf`-made PDF under `flutter test`; AC1 read back
with PDFium: the attached pages' text in their places, every other
page's text and the bookmarks unchanged; AC2 a cut file and a text file).
Written from the packages' sources (read in the pub cache), so a compile
error or two is possible.

*Per criterion*

- AC1: built and tested with the fake (layout, renderer, build), but the
  pages are only put in once the bundle is in; "unchanged" is the
  bundle's PDFium test.
- AC2 and AC3: built and tested (`report_attached_pdfs_test.dart`, the
  build's fallback). A real password-protected PDF can't be made with
  `pdf` (no encryption), so with the bundle it is a QA check with a real
  file.
- AC4: done (tested).
- AC5: **not found out**: PDFium was never loaded here, since the
  packages are blocked. Design 5.6's spike loaded it with `dart run` on
  this machine (`pdfrx_engine` 0.10.5). Until the bundle's test runs,
  S06-11 AC7's read-back stays QA's recorded check.
- AC6: not measurable here (no Android SDK, packages out). Before: CI's
  `app-debug-apk` artifact for `c8445dd` is 108,288,030 bytes; the last
  release APK, v0.5.0, is 78,748,556 bytes. After: compare CI's
  `app-debug-apk` for the commit that adds the bundle with `c8445dd`'s,
  and the v0.6.0 release APK with a release build of the commit before
  it (design 5.6: PDFium is 8.0 MB on Linux).
- AC7: the main session's edit, with the bundle.

*Readings*

1. Where the pages go: after the documents list and the image
   documents' pages, in the list's order, with no page of the app's
   before them (the list names the file; the pages are unchanged). The
   documents section is last today; a later section (expenses) would
   follow them, and the renderer already numbers that right (tested).
2. The review screen's advice still counts PDFs among the documents that
   "can't be put into the PDF". It is true while `NoPdfPages` is the
   reader; once the bundle is in, it should count only Word, ODT, RTF and
   text files, and a PDF that turns out damaged is only known at the
   build. The analyst's call (a text, `report_advice.dart`).
3. A failed insert renders the file a second time (F7: the build goes
   on), so such a build takes about twice as long.

*Verify*: `flutter analyze` (no issues); `dart format
--set-exit-if-changed lib test tool` (0 changed); the three committed
shards, one after another: shard 1 of 3, 3,359 passed and 3
skipped; shard 2 of 3, 3,605 passed and 1 skipped; shard 3 of 3, 3,614
passed and 8 skipped (all passed; the skips are the suite's own).

*Phone checks* (with the bundle): a real phone's build with an attached
PDF of several pages (opens in the phone's PDF app; its pages match the
original), a password-protected PDF ("Sent separately"), and the APK's
size before and after (AC6).

**Handoff (developer, 2026-12-11)**

Built on `823a967`, with the bundle of `4a221ef` and AC8 (the analyst's,
`3264a2e`).

*Packages.* `flutter pub add pdfrx pdfrx_engine` resolved **`pdfrx`
3.7.0** and **`pdfrx_engine` 0.10.7** (espresso3389.jp, both published
2026-12-11, one release after the bundle's 3.6.0 and 0.10.6; the
difference is dark-mode rendering only). They bring exactly O72's four
and nothing else new: **`pdfium_dart` 0.4.4** and **`pdfium_flutter`
0.4.4** (espresso3389.jp), **`rxdart` 0.28.0** (fluttercommunity.dev) and
**`synchronized` 3.6.1+2** (tekartik.com); their other dependencies were
already in the lock. The lock's Flutter floor goes from 3.47.0 to 3.50.0
(CI pins 3.50.1). Two dev dependencies, both already in the lock, now
named: **`pdfium_dart` ^0.4.4** (O72) and **`ffi` ^2.2.0** (2.2.0,
dart.dev), for the read-back below, which calls PDFium directly. CLAUDE.md's
stack table (AC7) is the main session's: it needs `pdfrx`, `pdfrx_engine`,
the four, and `ffi` (dev, dart.dev; the read-back's).

*What changed* (paths under `app/`)

- `lib/core/platform/pdf_pages.dart`: the bundle's `PdfiumPdfPages`,
  which compiled as written; the provider gives it. One fix: pdfrx's
  `pdfrxFlutterInitialize` asks `path_provider` for its cache folder, which
  has no implementation under `flutter test`, so PDFium never loaded. The
  adapter now takes `cacheFolder` (default `getTemporaryDirectory`, as
  `GalGallerySaver` does) and sets `Pdfrx.cacheDirectoryPath` before it
  initializes pdfrx.
- AC8: `report_advice.dart`'s `reportAdvice(…, pdfsGoIn:)` (default
  false): when true, the "can't be put into the PDF" count leaves out
  `isPdfDocument` documents. `report_providers.dart`'s `pdfsGoInProvider`
  (true unless the reader is `NoPdfPages`), passed by `report_screen.dart`.
  No new text; `ReportDocumentMark` and the package's counts unchanged.
- `pubspec.yaml`, `pubspec.lock`.
- Tests: `test/core/platform/pdf_pages_pdfium_test.dart` (new, the
  bundle's, with the cache folder; AC1 made stronger: each attached
  page's text and size are its file's, every other page's text and size
  and every bookmark's title and page are the rendered file's, and the
  title, creator and subject are kept; AC2's password case added),
  `pdf_pages_test.dart` (the bundle's, plus the reader when PDFium doesn't
  load), `test/core/report/pdf/pdf_report_renderer_pdfium_test.dart`
  (new, S06-11 AC7's read-back), `test/support/pdfium_words.dart` (new: a
  PDF's words with their start and baseline, from PDFium's
  `FPDFText_GetCharOrigin`, which `pdfrx_engine` doesn't give),
  `test/support/pdf_password.dart` (new: a one-page PDF with user
  password "secret", RC4 40-bit, standard security handler revision 2;
  poppler's `pdfinfo` and `pdftotext` open it with "secret" or the owner
  password and refuse it with none or a wrong one), S06-15 AC8 in
  `report_advice_test.dart` and `report_providers_test.dart`.

*Per criterion*

- AC1: done. With PDFium, a rendered report's three empty pages take a
  3-page A5 PDF's pages: text and size the attached file's own, the
  report's other pages and bookmarks unchanged.
- AC2: done. A cut file and a text file are `damaged`; a real
  password-protected PDF is `password`, its insert gives false and leaves
  no file, and the reader goes on counting. PDFium not loading reads as
  `NoPdfPages` (tested). The fake's tests stay as they were.
- AC3, AC4: as on 2026-12-10 (the layers test passes with the packages
  in).
- AC5: **PDFium loads under `flutter test` on this machine.**
  `pdfium_dart`'s build hook fetched PDFium `chromium/8125` for linux-x64
  (`libpdfium.so`, 8,049,768 bytes) from github.com
  (`bblanchon/pdfium-binaries`) through the proxy, with no refusal, and
  compiled its small gate library (`libpdfrx_pdfium_gate.so`) with the
  machine's clang. So no test skips: a machine whose download fails fails
  `flutter test`'s build outright (as sqlite3's hook would), so nothing
  could skip without anyone noticing. S06-11 AC7's read-back is now a test, `tool/forms/read_back.py`
  in Dart with the same tolerances, matching and "nothing else": the
  blank form, 9 Letter pages, 491 lines and 1,366 words, the same count
  page by page as QA's round 4 run, 0 problems; worst label start 0.130
  pt (limit 0.5), baseline 0.000 pt (0.25), word 0.495 pt (0.75). The
  filled form: 11 answer lines and marks, 36 words, 0 problems ("Mary
  O’Brien", three X's, the three-line answer); worst word 0.243 pt. Given
  the filled form as the blank, it fails on "Mary" and "O’Brien" (no
  label of the table). `pdffonts`' lines stay QA's (S06-11 AC2's tests
  hold the fonts).
- AC6: not measurable here (no Android SDK), and CI's artifact download
  was refused (`productionresultssa7.blob.core.windows.net`, HTTP 403).
  **Before:** CI's `app-debug-apk` artifact for `823a967` is 108,307,637
  bytes (the Actions API's `size_in_bytes`, the measure the 2026-12-10
  handoff used for `c8445dd`, 108,288,030); the v0.5.0 release APK is
  78,748,556 bytes. **How CI measures it:** the `app-debug-apk`
  artifact's `size_in_bytes` (`gh api
  'repos/{owner}/{repo}/actions/artifacts?name=app-debug-apk'`) for the
  commit that adds this change, against `823a967`'s; and, on an
  unzipped artifact, `unzip -l app-debug.apk 'lib/*/libpdfium.so'
  'lib/*/libpdfrx_pdfium_gate.so'`, the libraries pdfrx adds per ABI
  (the same files go into the release APK). For the release notes, the
  v0.6.0 APK against v0.5.0's 78,748,556 bytes, with the same `unzip -l`
  line for PDFium's share (the sprint's other changes are in the rest).
  Estimate: PDFium is 8.0 MB on linux-x64; with three ABIs in the
  release APK, expect growth on the order of 20 MB.
- AC7: the main session's (versions above).
- AC8: done, [unit]: two PDFs, a Word file, an RTF file and a photo of a
  page give "2 documents can't be put into the PDF…" with PDFs going in,
  4 without (as built); only PDFs give no such note; documents not on
  the phone are counted by their own note alone; the provider is true
  with PDFium's reader and false with `NoPdfPages`.

*CI's needs* (read from `.github/workflows/ci.yml`; not run here)

- Test jobs: the hook downloads PDFium for linux-x64 from github.com and
  compiles the gate library with the host's C compiler; `ubuntu-latest`
  has clang and gcc, and github.com is reachable (sqlite3's hook already
  downloads from there). Nothing to add.
- Build and release jobs: the hook downloads PDFium for each Android ABI
  and compiles the gate library with the Android NDK. It is the first
  hook in this app that compiles C for Android (sqlite3 downloads;
  objective_c is Apple only). Flutter finds the NDK through
  `ANDROID_NDK_HOME`, `ANDROID_NDK_PATH` or `ANDROID_NDK_ROOT`, then the
  newest `ndk/` in the SDK; `ubuntu-latest` has NDKs and sets
  `ANDROID_NDK_HOME`, so nothing should need adding. If the first CI build
  says no NDK, install `flutter.ndkVersion`'s (28.2.13676358) with
  `sdkmanager` in both build jobs. The existing retry covers a failed
  download.

*Readings*

4. **The producer.** PDFium's page import sets `/Producer` to "PDFium",
   and PDFium has no call that sets it back. A build with attached pages
   says "PDFium" where S06-11 AC6 and design 6.8 want the app's text; the
   title, creator and subject are kept. Pinned by "S06-15 (as built, the
   handoff's reading 4)" in `pdf_pages_pdfium_test.dart`. A fix would
   append an update to the file that rewrites `/Info` (hand-written PDF
   objects). That is the analyst's or architect's decision; I didn't do it.
5. **PDFium places words a little short.** In the read-back, words drift
   left along a line, always negative, up to 0.495 pt at a long line's
   end (pdftotext: 0.170 pt). The pattern fits PDFium keeping a CID
   font's `/W` widths as whole numbers, the cut D53's exact widths avoid.
   It is within 0.75 pt. PDFium-based viewers (Chrome's, Android's
   `PdfRenderer`) may draw the form the same way.
6. Reading 2 of 2026-12-10 is AC8 (built). Reading 3 stands.

*Verify*: `flutter analyze` (no issues); `dart format
--set-exit-if-changed lib test tool` (0 changed); the three committed
shards, one after another: shard 1 of 3, 3,641 passed and 9
skipped; shard 2 of 3, 3,490 passed; shard 3 of 3, 3,486 passed and 3
skipped (all passed; the skips are the suite's own, none S06-15's).

*Phone checks*: (1) attach a PDF of several pages to an entry, build the
year's PDF, open it in the phone's PDF app: the pages follow the
documents list, match the original, and "Page n of N" counts them; (2) a
password-protected PDF: listed "Sent separately", the build finishes;
(3) a Word file and two PDFs: "Before you build" counts 1 (AC8); (4) the
APK's size before and after (AC6), from CI.

**Handoff (developer, 2026-12-11, AC9)**

Only AC9 is for QA. A test change, on `3aa6333`; no file under `lib/`
changes. In `app/test/core/platform/pdf_pages_pdfium_test.dart` the "(as
built, observation 22; …)" test is now "S06-15 AC9 (observation 22): with
attached pages put in, the producer is "PDFium" and the other properties
are the rendered file's", its comment says what design 6.8 decided
(round 4), and its attached PDF has a title, an author and a producer of
its own (`attachedPdf(…, title:, author:, producer:)`, which makes
`pw.Document(title:, author:, producer:)`). It reads the built file's
information dictionary (the trailer's `/Info`): title, creator, subject
and `/CreationDate` equal the rendered file's, the first three still
`<FEFF…>` UTF-16 strings; the producer is the app's in the rendered file
and "PDFium" in the built one; the dictionary's keys are the rendered
file's five; and none of the attached file's three texts is in any of
them (no `/Author` anywhere). A reader of that dictionary was added to
`test/support/pdf_bytes.dart` (`infoText`, `info`), because
`strings('Title')` also finds the bookmarks' titles. AC1's test is
unchanged. Verify as S06-24's handoff says (same run).

### S06-16 The catalog: the form's two missing practices (data, optional)

Status: Done (QA Sprint 6 round 7: AC1 to AC4 pass, with AC2 as reworded on 2026-12-11; QA's `check_links.dart` run on 2026-12-11: 19 URLs, all 200 with no redirect)
Traces: IMP-3, PLN-1, D6, D13; design 7 ("The gaps"), 6.12

As a landowner whose plan includes fence modification or the transition
of a tame grass monoculture, I want to pick them from the catalog, so that
they land on the form's own lines.

**Acceptance criteria**

1. Given `practices.json` version 5, then it adds fence modification
   (habitat control) and transition management of tame grass
   monocultures (supplemental food), each with a new permanent key, its
   name, default unit, window and frequency, and its TPWD reference;
   every existing key and entry is unchanged and `format` is unchanged.
   [unit]
2. Given the catalog's checks (`data_file_checks.dart`), then they pass
   on version 5, and each new practice's references (its own title and
   address pairs in `practices.json`) pass them: TPWD's addresses,
   titles within the limit, none repeated. [unit] And given
   `tool/catalog/check_links.dart`, when it is run on the new addresses,
   then each answers 200 with no redirect, recorded in the handoff with
   its date. [manual] (Reworded on 2026-12-11: the handoff's reading 1.
   A practice's references are its own pairs; nothing in a practice
   points into `references.json`, whose entries are the advice's sources
   by id, and a pointer would be a new field, which AC1's unchanged
   `format` rules out. "Resolve in `references.json`" was the analyst's
   slip for "resolve"; no code change. As built.)
3. Given the form's file, then `habitat.fence_modification` and
   `food.transition_management` name the two keys in `catalogKeys`;
   S06-2 AC3 and S06-6 AC9 still pass; and a plan practice with either
   key fills its item. [unit]
4. Given TPWD's guidelines, then each practice's defaults are checked
   against them and recorded in a dated section of
   `docs/catalog/practices-review.md`, as that review did. [manual]

**Notes for the developer**

- **Keys** are the developer's proposal (for example `fence_modification`
  and `tame_grass_transition`), named in the handoff; once released they
  never change (D6).
- Changes only `parts` in `pwd_888.json`, after S06-17 is `Done`. The
  form file stays at `version` 1 while nothing has shipped.

**Handoff (developer, 2026-12-10)**

Built on `40eb611`. Data and tests; no app code, no package, no schema
change. **The keys** (permanent once released, D6): `fence_modification`
and `tame_grass_transition`.

*What changed*

- `app/assets/catalog/practices.json`: version 5, updated 2026-12-10.
  Two practices added at the end of the file, so no version 4 entry
  moves: `fence_modification` (habitat control, "Fence modification",
  miles, Jan–Dec, once a year; "Trans-Pecos guidelines, Appendix A:
  Habitat Control, p. 4 ("Fence Modification")"; links to that page,
  PWD-885 p. 3 and the agricultural appraisal page) and
  `tame_grass_transition` (supplemental food, "Transition management of
  tame grass monocultures", acres, Jan–Dec, once a year; "Edwards
  Plateau and Cross Timbers & Prairies guidelines, Appendix A:
  Supplemental Food, p. 3 ("Transition Management of Tame Grass
  Monocultures")"; links to that page, PWD-885 p. 7 and the appraisal
  page). Every version 4 entry is byte for byte as it was; `format` (1),
  `source` and the top-level fields are unchanged.
- `app/assets/forms/pwd_888.json`: the two items' `catalogKeys` only
  (`habitat.fence_modification`: `["fence_modification"]`,
  `food.transition_management`: `["tame_grass_transition"]`); `version`
  stays 1, `layout` and `catalogNotOnForm` unchanged.
- `docs/catalog/practices-review.md`: "Changes in version 5 (checked on
  2026-12-10)" (AC4), with the two rows in the review's seven-column
  table, the TPWD text behind each default, and what was noted without
  changing a default; "Candidates to add" says the transition practice
  was added.
- `tool/catalog/tpwd_sources.txt`: the Trans-Pecos Appendix A: Habitat
  Control address, for the yearly re-check.
- `app/test/core/catalog/fixtures/practices_v4.json` (new): version 4 as
  it was, as version 3 was kept when version 4 came.

*Tests* (under `app/test/core/catalog/`)

| AC | Where |
| --- | --- |
| 1 | `catalog_v5_test.dart`, "S06-16 AC1" (4): version 5, 2026-12-10, format 1, the same top-level fields and source as version 4; against the version 4 fixture every entry equal field by field and in order, and exactly the two keys added at the end, neither in version 4; each new practice's activity, name, unit, window, frequency, `tpwdRef` and links |
| 2 | `catalog_v5_test.dart`, "S06-16 AC2" (1): the parser (with `data_file_checks.dart`'s checks) reads it; each new practice's three links are TPWD's, titled within 100 characters, none repeated. The existing catalog checks pass on version 5 (`catalog_test.dart`, `catalog_tpwd_test.dart`, `catalog_tpwd_qa_test.dart`, `catalog_qa_test.dart`). Links: `tool/catalog/check_links.dart` on 2026-12-10, 19 URLs, all 200 with no redirect. See reading 1 |
| 3 | `catalog_v5_test.dart`, "S06-16 AC3" (3): each item names its key, and no other item does; `catalogNotOnForm` unchanged; a plan practice with either key and work logged fills its item (box checked, "1 entry, 3 miles, Apr 4, 2026. See Work by activity." or "… 3 acres …"), with no candidate and no line of its own (before the change it was a line of its own). `pwd_888_bundled_test.dart` "S06-2 AC3" and `core/domain/report/form_values_test.dart` "S06-6 AC9" pass unchanged |
| 4 | Recorded: `docs/catalog/practices-review.md`, "Changes in version 5 (checked on 2026-12-10)". TPWD's seven complete guidelines, PWD-885, the EP/XT Appendix A: Supplemental Food and the Trans-Pecos Appendix A: Habitat Control, fetched with `tool/catalog/fetch_tpwd.dart` into a folder outside the repository and read with `pdftotext` |

Tests that pin the bundled catalog's version, date and count were
brought to version 5, each with an "S06-16" comment, as S02-22 and
S03-32 did for versions 3 and 4: `catalog_test.dart` (51 practices,
version 5, 2026-12-10, habitat control 10 and supplemental food 6, 40
year-round practices outside the calendar, the two rows at the end of
S01-3's table), `catalog_qa_test.dart` (version, the appended copy's
index 51, 51 practices), `catalog_provider_test.dart` (51),
`catalog_tpwd_test.dart` (version and date),
`catalog_tpwd_qa_test.dart` (version 1's keys then the two new ones; a
Trans-Pecos `tpwdRef` opens the `tp2010` appendix; the new address,
checked on 2026-12-10, beside QA's 18), `catalog_v4_test.dart` (reads
the version 4 fixture), `features/settings/about_catalog_source_test.dart`
(version 5, with version 4's source), and the bundled version in
`features/import/catalog_version_qa_test.dart` and
`features/import/warm_season_window_test.dart`, and habitat control's
10 practices in `features/import/practices_review_test.dart` ("Add from
catalog"). No assertion was removed.

*Readings and questions*

1. **For the analyst: AC2's "both references resolve in
   `references.json`".** A practice's references are its own (title,
   address) pairs in `practices.json`; nothing in a practice points into
   `references.json`, whose entries are the advice's sources by id. A
   pointer would be a new field, which AC1's unchanged `format` rules
   out. Built as: both practices' references pass the catalog's checks,
   and every link resolves (`check_links.dart`, above). Please reword
   AC2, or say what was meant.
2. **S06-17 isn't `Done`** (AC8 waits for O66). The story says "after
   S06-17 is `Done`" because both change `pwd_888.json`; this changes two
   `catalogKeys` lines in `parts` and nothing in `layout`, which AC8
   would change, so the two don't meet. The main session assigned it now.
3. **Fence modification is described only in the Trans-Pecos edition**
   (under Habitat Control, and again under Supplemental Water and
   Supplemental Food, where it "can not qualify under more than one
   Activity"); the other six editions name it only in Appendix C's plan
   overview. The catalog follows PWD-885 and PWD-888: habitat control.
   Its first link is the Trans-Pecos Appendix A, the catalog's first
   link from that edition.
4. **`source` is unchanged**, so About still says "Retrieved Nov 30,
   2026" for the catalog; the two new practices were retrieved on
   2026-12-10, which the review records. Changing `source` would change
   About's row (S03-32 AC4) and needs its words; not done.
5. **At the end of the file**, the two show last in their activity's
   list wherever the catalog is offered.
6. **A plan that already has either practice in its own words** (no
   catalog key) keeps it that way: it stays a line of its own on the
   form until the user picks the catalog's practice. Nothing migrates.
7. **Design text**: `docs/design/reports.md` section 7 ("The form,
   field by field", Part IV) still says "none" for these two items'
   catalog practice, and its gaps table that S06-16 proposes adding
   them; for the architect, if the design should follow.

*Runs* (S06-14 and S06-16 built together in one tree, 2026-12-10 to
2026-12-11): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` 0 changed; the committed shards from
`app/`, `dart run tool/test_shards.dart --shard k --of 3 --run`, one at a
time: shard 1, 253 files, +3600 ~4; shard 2, 252 files, +3436 ~1; shard
3, 252 files, +3531 ~7; all passed (757 files). The first runs of shards
1 and 2 failed only on the catalog pins (S06-16's list) and on S05-18's
late-answer scan of `pickFiledOn` (a wait followed by an `if`, now a
`return`), fixed before the runs above. The changed date tests
(`built_reports_test.dart`, `report_repository_test.dart`) also ran with
`TZ=Australia/Sydney`: +25, all passed.

### S06-17 The form's page, measured

Status: Done except AC8 (QA Sprint 6 round 2: AC1 to AC7 pass; AC7's `flowForm` sentence, added on 2026-12-10 (Q234), passes in round 8; AC8 waits for O66, the owner's PDF of the blank form saved from Word)
Traces: RPT-9, D13, D39, D49, O61, O62, O65, O66 (Q226); design 2, 5.7, 6.4, 6.7

Scripts and data; no app code. Starts on day one (its reader first; S06-2
is written from it). Goes ahead without Q226 and marks what Q226 would
settle.

**Acceptance criteria**

1. Given `tool/forms/`, then it holds the measuring scripts (Python, run
   by hand, never in CI, O65) and a README: they fetch TPWD's PWD-888
   Word file, PWD-885 Word file and PWD-885 PDF by address, refuse a file
   whose SHA-256 isn't design section 2's, and write the measured file;
   TPWD's files are not committed (O61). Running them from a clean
   checkout gives the committed file. [manual] (recorded)
2. Given `docs/design/data/forms/pwd-888-measured.json`, then it lists the
   form from top to bottom: every table row (288) and every paragraph
   outside a table as a block, with its height, whether it starts a page
   (four rows), may split or stays with the next, and what is drawn in
   it with its place, face, size, thickness or gray, and what it holds to
   (design 6.4); every one of the 280 boxes and 167 blanks is drawn
   once, tied to its key by its place among the Word file's fields
   (S06-2 AC4). [unit]
3. Given each block, then it says where its numbers came from:
   `measured` (TPWD's PDF of the PWD-885, for a row the two Word files
   share, shown by comparing their tables) or `computed` (design 5.7's
   height rule); the handoff lists every `computed` block, which the
   design expects to be Part II's nine rows, Part III's four, Part V's
   box, the title's two lines and the paragraphs between them. [manual]
4. Given the Word file's bytes (not a conversion), then a test of the
   measured file pins the six page-break characters in four rows, the
   13 tables and 288 rows, the 476 fields (280 boxes, 167 blanks, 29
   one-point fields) and the logo's hash. [unit]
5. Given LibreOffice's PDF of the PWD-888, then where each label starts
   across the page agrees within 0.5 pt on every line with no box before
   the label; each difference is explained in the handoff; LibreOffice's
   PDF is the source of no number. [manual]
6. Given the measured file and S06-2's fields, when the generator
   (`tool/generate_form_layout.dart`, Dart) runs, then it writes the
   form file's `layout` and `test/support/forms/pwd_888_reference.json`;
   a test fails when the committed files differ from what it gives.
   [unit]
7. Given the blocks flowed by design 6.7's rules, then the form has nine
   pages, the count Word stored in TPWD's file; the handoff lists each
   page's first and last row and how far page 1's content runs (the
   number Q226 checks). [unit] and handoff. And `flowForm` skips a
   forced page start for a block after the last one that draws, as
   `layoutForm` does (rule 7 before rule 2, one condition), while the
   generator still gives the committed `pwd_888.json` and
   `pwd_888_reference.json` byte for byte (AC6's test). The change that
   makes it deletes QA's "QA S06-17 AC7 (round 2, as built, observation
   13) …" in `app/test/tool/generate_form_layout_qa_test.dart` and puts
   in its place a test that such a block opens no page (T3). Built with
   AC8 at the latest, or with the next change to
   `app/tool/generate_form_layout.dart` if that comes first, so the two
   flows agree before a second form file or a new revision is measured.
   (Updated on 2026-12-10: the architect's round 3, Q234 closed "Yes";
   design 6.7, rule 7.) [unit]
8. **When Q226's PDF arrives** (O66): its SHA-256 and its page count
   are recorded, and where TPWD's notice ends on page 9; the 27 computed
   blocks (the 14 rows and the 13 paragraphs around them) are measured
   from it; the reference table's pages 1 to 3 and 9 come from it; and
   any of the other 274 rows that differs by more than 0.5 pt is
   reported to the architect before anything is changed. If it has nine
   pages, page 9's five computed blocks (b317 to b320 and b325) are
   measured from it, and rule 7 stops acting on the blank form (it
   stays, for filled-in forms). If it has ten, the tenth empty but for
   its footer, the architect is told before anything changes (design
   6.7, rule 7; Q231). Until then this criterion is open and the
   release notes say so. (Updated on 2026-12-08: the page count, where
   the notice ends, and the 27 computed blocks.) [manual]

**Notes for the developer**

- **Order:** first the fetch, the hash check and the Word reader (AC1,
  AC4), with its list of the 476 fields in order and the logo's bytes,
  for S06-2; then S06-2; then the PWD-885 comparison, the measured file
  and the generator (AC2, AC3, AC5 to AC7).
- **The spike's scripts** (design 5.7, under `rpt-rev/src/` in the
  session's scratchpad; the main session has their paths) are the start:
  the Word reader, the PDF reader (pdfminer) and the comparison. The
  README pins the Python version and the packages' versions.
- **Where the generator lives:** the design says "in `tool/`" and "Dart,
  like the map's"; the map's generators are in `app/tool/`
  (`generate_reference_lines.dart`), so the generator is
  `app/tool/generate_form_layout.dart`, and the Python scripts are in the
  root `tool/forms/`, beside `tool/catalog/` and `tool/counties/`.
- Design 5.7 says the spike missed some shapes on pages 3, 5 and 10 of
  the PWD-885 (1.2%, 1.3%, 7.9% of dark pixels); find which, and say so
  in the handoff.
- A pushed file under `docs/design/data/` starts a CI run (S05-22), as
  intended.

**Handoff (developer, 2026-12-08; day one: AC1's fetch, hash check and
Word reader, and AC4)**

Built on 2026-12-08, on `afa5e7f`. **Where it stops:** the fetch, the
hash check and the reader of the Word file's structure, fields and logo
(AC1, its first part) and AC4, with the reader's list of the 476 fields
that S06-2 is written from. **Not started:** reading TPWD's PDF of the
PWD-885 (AC1's second part), the blocks' heights and what is drawn in them
(AC2), `measured` and `computed` (AC3), the LibreOffice cross-check (AC5),
the generator (AC6) and the flow into pages (AC7). AC8 waits for Q226.
The story stays `In progress`; S06-10 can't start until AC2, AC6 and AC7
are built.

*What changed*

- `tool/forms/` (new): `README.md` (how to run, the Python version, what
  each file is), `requirements.txt` (`pdfminer.six==20260107`, for the
  PDF steps still to come; what is built uses the standard library only),
  `sources.py` (the three files' addresses, sizes, SHA-256s and dates,
  and the logo's SHA-256), `fetch_forms.py` (the fetch and the hash
  check), `checked_files.py`, `word_doc.py` (a reader of a Word 97-2003
  file from its bytes, after [MS-CFB] and [MS-DOC]: the compound file, the
  piece table, paragraph, row and character properties with the style
  sheet, the rows whose properties are in the Data stream, the section's
  page, the font table, form fields with their FFData, the PNG in the Data
  stream and Word's stored page count), `form_structure.py` (blocks,
  rows, cells; fields as boxes, blanks and one-point fields) and
  `measure_pwd888.py` (writes the two outputs). The scripts write no
  bytecode beside themselves.
- `docs/design/data/forms/pwd-888-measured.json` (new, generated): the
  source, the structure summary, the logo entry, 328 blocks (288 rows, 40
  paragraphs outside tables) with their printed text, row properties and
  fields, and the 476 fields in order (kind, block, font, size, bold, the
  printed text either side, Word's status-bar text). One block and one
  field to a line, so a later change shows as the lines it touches.
- `app/assets/forms/pwd_888_logo.png` (new, written by the script; S06-2
  ships it).
- `app/test/tool/pwd_888_measured_test.dart` (new; AC4, 8 tests).

*AC1, recorded (the part built)*

- Run on 2026-12-08 from this worktree: `python3 -I
  tool/forms/fetch_forms.py <scratch folder>` fetched all three files from
  tpwd.texas.gov, each with the size and SHA-256 of design section 2 (the
  PWD-888 byte for byte the owner's copy); `python3 -I
  tool/forms/measure_pwd888.py <scratch folder>` wrote the two outputs; run
  again, both were byte for byte the same (`cmp`). TPWD's files stayed in
  the session's scratchpad. Python 3.13 (3.13.18); hosts: tpwd.texas.gov
  only. Not done: a run from a separate fresh clone (the run was from this
  worktree, with nothing else in `tool/forms/`).
- Probes: a copy of the Word file with one byte changed is refused by the
  measuring script (`HashMismatch`); a download whose SHA-256 isn't the one
  in `sources.py` is refused, not kept, and the script exits 1.

*AC4, how it is tested*: the source's SHA-256 and size; 13 tables and 288
rows, from the summary and counted from the blocks (tables in order); the
six page-break characters, 2, 1, 1 and 2 at the start of the four rows,
whose headings are checked; the 476 fields numbered in order, 280, 167
and 29, boxes 8 pt and one-point fields 1 pt; each field marked once in
its block's text; the logo (hash, pixels, bytes, offset 343, 47.2 pt, the
first block) against the shipped asset's own hash; Letter with 1-inch
margins and Word's stored page count 9; no exact row height, and nine rows
with their properties in the Data stream. Probes: the page-break count
changed (1 failing); a box marked as a blank (2 failing).

*Runs*: as under S06-2 (the same run).

*Readings* (for the architect and for AC2 onward)

1. **What held, measured from the bytes:** every number of design 2 and
   5.7 above, and Word's page count of 9. The nine rows "in another
   stream" are read (sprmPHugePapx), so all 288 rows' properties are known:
   253 can't split (244 of the 279 in the main stream, as 5.7 says).
2. **One row states no height:** TPWD's notice (table 13) is "auto", not
   "at least"; 5.7 says every row states one.
3. **The two Word files' tables:** compared row by row (printed text with
   fields as their kind, cell edges, minimum height and rule, can't split,
   cell borders and alignment), 273 PWD-888 rows match a PWD-885 row
   exactly. The 15 that don't are the title row (other cell widths; 5.7
   says its height is the same, which makes the 274), Part II's 9 rows,
   Part III's 4 and Part V's box: the 14 rows 5.7 expects to be
   `computed`.
4. **Two blanks are not Arial:** the year (Word field 1) has no font of
   its own and takes the document's default, Times New Roman, 10 pt bold;
   the account number (field 2) is Times New Roman 12 pt (the Normal
   style's size). 5.7 says everything visible is Arial but the page
   number. The blank form is unchanged (the blanks are empty), but an
   answer typed there in Word prints in Times New Roman. For S06-10 and
   S06-11: print those two answers in Liberation Serif (already bundled
   for the page number), or record the difference; the architect's call.
5. **"1.  1.  HABITAT CONTROL":** the habitat heading's text is that in
   both Word files (no hidden or deleted text, no field, no list
   numbering; both "1.  " runs have the same properties), yet TPWD's PDF
   of the PWD-885 prints "1." once, at x 47.7, then "HABITAT CONTROL" (read
   character by character). The likely reason: the PDF was made on
   2008-07-24 and the PWD-885's Word file was last changed on 2008-07-25
   (its `Last-Modified`), so the Word file may have been edited after the
   PDF, and Word would print the doubled "1.  ". If so, **the PDF is not
   always the Word file's page**, and AC2 must not take a row's text from
   it where the two differ. Q226's PDF settles this row for the PWD-888.
   S06-2's part title is "1. HABITAT CONTROL" for now.
6. **Keep with next** is set on the Part I, Part II and Part IV heading
   paragraphs (as 5.7 says), and also on a paragraph inside Part III's
   first row, inside "6. PROVIDING SUPPLEMENTAL SHELTER"'s row and on the
   last paragraph (TPWD's notice's one-point fields). For AC7's flow.
7. Design 5.7's shapes missed on the PWD-885's pages 3, 5 and 10: not
   looked at yet (AC2).

**Handoff (developer, 2026-12-08; second part: AC1's PDF steps and its run
from a fresh clone, AC2, AC3, AC5 to AC7)**

Built on `54ba0bb`. Every criterion but AC8 holds; **AC8 waits for O66**
(the owner's PDF of the blank PWD-888 saved from Word), so the 27
`computed` blocks below, and where pages 1 to 3 and 9 end, still rest on
the height rule. One judgment for QA and the architect: **AC7's nine pages
rest on one rule added to design 6.7's five** (reading 3): blocks at the
form's end that draw nothing open no page. By the five rules alone the
blank form has ten pages, the tenth holding only an empty paragraph.

*What changed*

- `tool/forms/` (Python, run by hand, O65): new `pdf_page.py` (a PDF's
  characters, filled shapes, drawn lines and pictures, with pdfminer.six),
  `word_model.py` (paragraph and row formats from the Word file, and the
  height rule), `measure_page.py` (which blocks the two Word files share;
  where each PWD-885 block is on TPWD's PDF), `measure_blocks.py` (what
  each PWD-888 block draws, measured or computed), `flow.py` (6.7's rules,
  to check them on the PWD-885) and `check_libreoffice.py` (AC5).
  `measure_pwd888.py` now also reads `pwd-885.doc` and `pwd-885.pdf`
  (each refused unless its SHA-256 is section 2's), writes the page part
  of the measured file, and stops, writing nothing, if any block can't be
  measured. `README.md` says how the page is measured and how to run all
  of it; `requirements.txt` keeps `pdfminer.six==20260107`, now used.
- `docs/design/data/forms/pwd-888-measured.json` (regenerated): adds
  `measuredOn` (the PWD-885 files' addresses and hashes), `page`,
  `footer`, `checks`, and for each block `basis`, `from` (PWD-885 block,
  PDF page and top), `height`, `startsPage`, `canSplit`, `floating`,
  `spaceBefore` and `draw`. Earlier keys unchanged.
- `app/tool/generate_form_layout.dart` (new, Dart): writes the form file's
  `layout` (inserted before `parts`; `parts` untouched) and
  `app/test/support/forms/pwd_888_reference.json` (new, the blank form page
  by page). Its `flowForm` is 6.7's rules for the blank form.
- `app/assets/forms/pwd_888.json`: gains `layout` (page, footer, 328
  blocks). The logo asset is unchanged, byte for byte.
- Tests: `app/test/tool/pwd_888_measured_test.dart` (14 new: AC2 10, AC3
  4) and `app/test/tool/generate_form_layout_test.dart` (new, 12: AC6 5,
  AC7 7).

*AC1, recorded (the rest of it).* From a fresh clone (`git clone` of
`54ba0bb` into the scratchpad, this story's scripts and generator copied
over, nothing else), following the README: a virtual environment with
`requirements.txt` (pdfminer.six 20260107 from PyPI), `fetch_forms.py`
into a new empty folder (all three files fetched again from
tpwd.texas.gov, each with section 2's size and SHA-256),
`measure_pwd888.py` (about 10 s), then `dart run
tool/generate_form_layout.dart`: the measured file, the logo, the form
file and the reference table were byte for byte this worktree's (`cmp`).
Python 3.13.18. Hosts: tpwd.texas.gov and PyPI; none blocked. No bytecode
written beside the scripts.

*AC2, how it is tested:* all 328 blocks (288 rows, 40 paragraphs) have a
height, a basis, whether they start a page and may split, and what they
draw; only the two floating rows take no height; the four rows with
page-break characters start a page and no other block does; each of the
280 boxes and 167 blanks is drawn exactly once, in its own block, and no
one-point field is; every drawn thing has its place, face, size,
thickness or gray and what it holds to, and lies inside its block;
Part I's labels hold to the center, Part IV's to the bottom; the year
and account number are Times New Roman (reading 1); the habitat heading
(reading 2); the keep-with-next blocks (reading 4); TPWD's footer and the
text area; the logo once, measured.

*AC3:* each measured block names the PWD-885 block, page and top it was
read from, in order; the computed list is pinned; the measuring's
recorded checks are pinned (below). **The 27 computed blocks:** rows b1
(the title row: its cells have other widths than the PWD-885's), b16 to
b24 (Part II's nine), b29 to b32 (Part III's four) and b318 (Part V's
box); paragraphs b2 ("Submit this plan … Tax Appraiser"; the PWD-885 says
"Chief Appraiser"), b14 (Part II's heading), b15, b27 (Part III's
heading), b33, b34, b35 (Part IV's heading), b37 (Part IV's instruction:
other words, and bold in the PWD-888's file), b317 (Part V's heading),
b319, b320 (the certification: other words) and b325 ("Signature … Date":
other words and tabs). b15, b33, b34 and b319 are empty paragraphs with
no twin in the PWD-885 at their place. So: the design's list, plus the
paragraphs around Part IV, Part V and the signature whose words differ.
The title row's logo is the one measured item in a computed block (the
same picture, at the same size, in the same cell corner in both files).
Every other block, 301 (273 rows and 28 paragraphs), is `measured`.

**How good the height rule is**, against the 299 measured blocks that
take height (recorded in the file's `checks`): block heights median 0.03
pt, 95% within 1.44, worst 2.25; label starts median 0.03, 95% within
0.37, worst 1.09; field starts worst 0.38. The larger errors are double
borders and the reserved inside border in Part IV's rows, which the
computed rows don't have; on the PWD-885's Part V and VII tables, laid out
like the PWD-888's Part II and III, the rule is within 0.05 pt in height
and 0.03 pt in label start. **The flow rules, checked:** the PWD-885's 380
blocks, flowed from their measured heights by 6.7's rules, give TPWD's ten
pages with every block on its PDF page at its top (within 0.3 pt).

*AC5, recorded:* LibreOffice 24.2.7.2's PDF of the PWD-888, against the
measured file (`check_libreoffice.py`): 143 labels with no box before them
were found in LibreOffice's PDF; 126 start within 0.5 pt (median 0.11);
17 differ by 0.53 to 1.84 pt and 2 were not found, all for LibreOffice's
reasons, as TPWD's own PDF shows Word's places:
- 6 "Additional Information:" labels in erosion control (b117 to b146),
  +1.82: the row gives cells 0 and 1 a padding of 1.45 pt
  (sprmTCellPadding, 0xD632), which Word uses; LibreOffice sets them about
  3.3 pt in;
- 11 labels in cells whose padding the row sets to 0 (b162, b168, b175,
  b183, b188, b190, b226, b265, b304, b305, b314: the supplemental water
  rows, the food, shelter and census headings, census's last rows),
  -0.53 to -1.56: Word keeps the text 0.33 pt or more inside the cell;
  LibreOffice starts it at or before the cell's edge;
- not found: b38, the habitat heading, which LibreOffice prints as "1.  1.
  HABITAT CONTROL" (it doesn't clip the first "1.  ", reading 2), and
  b317's second line, as LibreOffice squeezes Part V's two-line heading
  into one line of its PDF.
LibreOffice's PDF is the source of no number.

*AC6:* the committed form file and reference table are what the
generator writes from the committed measured file, with or without a
`layout` already in the form file; the form file parses and keeps its 12
parts; the layout draws each box and blank of the fields exactly once by
key (a `choice`'s boxes by option) and nothing else with a key; the
generator refuses a box drawn twice and a field never drawn.

*AC7:* nine pages (and Word's stored count, 9); each page's first and last
block; page 1's content bottom; the four section rows start pages 4, 5,
7 and 8, and food starts page 6 after a full page; every page has TPWD's
footer with its own number and nothing else below 720; and the rules on
small cases (fit, keep with next, a dropped space before, a forced start,
trailing empty blocks, a block taller than a page). **The pages:**

| Page | First block | Last block | Blocks end at (pt) | Ink ends at (pt) |
| --- | --- | --- | --- | --- |
| 1 | b1, the title row (computed) | b34, an empty paragraph | 709.43 | 681.83 (Part III's box) |
| 2 | b35, "Part IV." (computed) | b75, a habitat spacer row | 711.43 | 711.43 |
| 3 | b76, riparian management | b112, an empty paragraph | 703.14 | 661.74 |
| 4 | b113, "2. EROSION CONTROL" (forced) | b151 | 708.84 | 653.64 |
| 5 | b152, "3. PREDATOR CONTROL" (forced) | b189 | 715.44 | 715.44 |
| 6 | b190, "5. PROVIDING SUPPLEMENTAL FOOD" | b225 | 687.42 | 604.62 |
| 7 | b226, "6. PROVIDING SUPPLEMENTAL SHELTER" (forced) | b264 | 715.14 | 687.54 |
| 8 | b265, "7. CENSUS" (forced) | b302 | 709.26 | 709.26 |
| 9 | b303, nongame census | b328, the notice's one-point fields | 726.88 | 713.08 (TPWD's notice) |

**How far page 1's content runs (what Q226 checks): 709.43 pt**, its last
ink at 681.83; "Part IV" (12.65 pt, staying with what follows) doesn't
fit and heads page 2, as design 5.7 expected by the height rule (about
713). Pages 2 to 8 are the PWD-885's pages 3 to 9, block for block, each
block's top within 0.07 pt of TPWD's PDF (page 2's first and third
blocks, computed, are as tall as the PWD-885's there).

*Probes* (each on a scratch clone, then put back):
1. A block's height changed by hand in the form file's `layout`: AC6's
   two tests fail.
2. Box 27 taken out of the measured file: AC2's "each box once" fails,
   AC6 fails, and the generator refuses ("Fields with a key the page
   never draws: [27]").
3. `flowForm` without the trailing-block rule: AC7's nine pages and its
   rule test fail (and AC6, as the reference changes).
4. One byte of TPWD's PDF of the PWD-885 changed: `measure_pwd888.py`
   refuses it (`HashMismatch`) and writes nothing.
5. The cell clipping of reading 2 turned off: the measuring stops ("Not
   measured: block 38 …") and writes nothing.

*Runs* (2026-12-08, from `app/`): `flutter analyze` no issues; `dart
format --set-exit-if-changed lib test` 0 changed (and the generator);
the committed shards in UTC (`TZ=UTC dart run tool/test_shards.dart
--shard k --of 3 --run`), two at a time: shard 1 of 3, 3,279 passed, 1
skipped; shard 2 of 3, 3,165 passed, 8 skipped (holds
`generate_form_layout_test.dart`); shard 3 of 3, 3,567 passed, 3 skipped
(holds `pwd_888_measured_test.dart`). 10,011 passed in all. Logs in the
session's scratchpad (`dev-s06-17b-shard1.log` to `3`).

*Readings* (for QA, the architect and S06-10)

1. **Reading 4, as measured:** the year blank (Word field 1, the title
   row) is Times New Roman 10 pt bold, the account number (field 2, the
   floating row b4) Times New Roman 12 pt; TPWD's PDF of the PWD-885
   prints its account number in Times New Roman too. Both recorded as
   `"font": "Times New Roman"` in the measured file and the layout; every
   other label and blank is Arial. How they print is S06-10's and
   S06-11's (Liberation Serif is bundled, O65).
2. **Reading 5, settled:** the habitat heading's paragraph is indented
   -18 pt, which puts its first "1.  " left of its cell, and Word doesn't
   print text outside a table cell: TPWD's PDF prints the second "1." at
   47.70 and "HABITAT CONTROL" after it, exactly where the Word file puts
   them. So the PDF *is* the Word file's page here; the earlier guess (a
   later edit) was wrong. The measured file and the layout draw "1.
   HABITAT CONTROL" at 47.70, the text taken from the Word file with the
   clipped part left out; no label anywhere differs from what TPWD's PDF
   prints. The other section headings are not doubled.
3. **Nine pages, and the rule I added (for the architect).** By the
   computed heights, page 9's blocks run to 726.88 pt: TPWD's notice ends
   at 713.08 and the last paragraph (b328, two one-point fields and a
   12 pt mark, printing nothing) would not fit, so by 6.7's five rules it
   would open a tenth, empty page. `flowForm` keeps blocks at the form's
   end that draw nothing off a new page, so the form has nine. Word
   itself would print that empty page if page 9 were this full, and
   Word's stored count says 9, so page 9's computed blocks (Part V's
   heading and box, the certification, the signature line) are probably
   about 7 pt taller than Word makes them; Q226's PDF settles it. Word's
   stored count is weak evidence on its own: the PWD-885's file stores 1
   page for its ten, and the PWD-888's 9 was stored by the Word that saved
   it on 2015-01-14, not the one that made the 2008 PDF. S06-10's
   `layoutForm` needs the same rule, or the architect's replacement.
4. **Reading 6 carried:** `keepWithNext` on b5 (Part I), b14 (Part II),
   b29 (Part III's first row), b35 (Part IV), b226 (the shelter row) and
   b328. Two rows float (b4, the account number's box; b322, the date
   signed): Word positions them beside the paragraph after them, so they
   take no height, stay with that block in the flow, and their items are
   placed from that block's top.
5. **Reading 8, what the spike missed** on the PWD-885's pages 3, 5 and
   10: on pages 3 and 5 nothing was missing but order: the bold section
   headings ("1. HABITAT CONTROL", "2. EROSION CONTROL") sit on gray
   bands, and the spike drew in pdfminer's layout order (text first), so
   its bands covered the text. On page 10 the same happened to the
   PWD-885's shaded signature table, and the two signature lines are
   stroked lines (0.75 pt), which the spike didn't draw (it drew only
   filled shapes). The measured file lists each block's bands first (the
   order TPWD's PDF paints them) and the signature lines as rules (b324).
6. **Cells centered vertically:** Part I's rows (14 labels, 7 blanks)
   hold to the `center`, as Word's cells there are centered; 6.4 and 6.7
   speak of top and bottom only. When such a row grows, a centered item
   moves down by half the growth: S06-10 or the architect to confirm.
7. **Word drops a paragraph's space before it at the top of a page**
   (TPWD's PDF of the PWD-885: "Part IV" on its page 2). The layout gives
   `spaceBefore` (only b14, 12 pt); `flowForm` drops it at a page top. No
   PWD-888 page starts with b14.
8. **Boxes as drawn:** 184 are 9.84 by 10.14 pt, 90 (the bold boxes)
   10.38 tall, six 9.78 or 9.90 wide; each recorded as measured.
9. **What the height rule knows** (all from TPWD's PDF): Word applies a
   row's default cell padding and then each cell range's own (0xD632);
   reserves the table's inside border above a row whose cells take it,
   drawn or not (the 5.7 14.88 pt row); counts a paragraph's mark only on
   an empty line; and doesn't count cells merged down the rows.

*For S06-10* (the layout and the reference table)

- **Blocks** (`layout.blocks`, in order): `id` (`b1` to `b328`, the
  measured file's block numbers), `height`, `basis`, `startsPage`,
  `canSplit`, and when set `keepWithNext`, `spaceBefore`, `floating`
  (height 0) and `draw`.
- **Draw items**, x across the page, y from the block's top, in paint
  order (bands first): `text` (y its baseline; `font` "Arial" or "Times
  New Roman", `face` regular, bold, italic or boldItalic, `size` nominal
  pt, `hold`); `blank` (the field's full key, as `pwd888.part1.year`;
  answer start, baseline, `width` to its cell's right text edge, type,
  `hold`); `box` (full key, and `option` for a `choice`; top-left corner,
  `width`, `height`, `line` 0.48, `hold`); `rule` ([x0, x1], y its top,
  `thickness`, `gray`, `hold`); `side` (x, `thickness`: from the block's
  top to its bottom); `vrule` (x, y [top, bottom], `thickness`, `hold`);
  `band` ([x0, x1], y [top, bottom], `gray` 0.88, `hold` top, bottom or
  `stretch`); `logo` ([x, y, width, height]). `hold` is top, center or
  bottom.
- **The reference table** (`test/support/forms/pwd_888_reference.json`):
  `pageCount` 9; per page the blocks (`id`, `top`, `basis`),
  `contentBottom`, `drawnBottom` and every item placed on the page (y from
  the page's top; a side as y [top, bottom]), each with its block's id,
  and the footer's three items, the page number with its text. Items of
  `computed` blocks match the rule, not Word, until AC8.
- **The flow** for the blank form is `flowForm` in
  `app/tool/generate_form_layout.dart`; `layoutForm` should give the same
  page and top for every block of the blank form, and add growth and
  splitting.

**QA note (2026-12-08, round 2, on `d72a886`)**

`Done except AC8`: AC1 to AC7 pass; AC8 is waiting for O66, not failed.
QA reran the measuring script from a `git archive` copy (the measured
file and the logo byte for byte) and the generator from both the
committed form file and the one before S06-17 (the form file and the
reference table byte for byte); QA's own pdfminer reader found all 301
measured blocks' labels, boxes and heights on TPWD's PDF within 0.5 pt;
the LibreOffice check gave the handoff's counts; no file of TPWD's is
tracked. Rule 7 moves no ink on the blank form; observation 13 (a trailing
empty block that starts a page still opens one) is for S06-10's
`layoutForm`. Nothing else in S06-17 depends on `_hold_at`'s `bottom` for
full-height upright rules (S06-19's). Details:
`docs/qa/sprint-06-report.md`, round 2.

**Handoff (developer, 2026-12-11: AC7's `flowForm` sentence, Q234)**

Built on `178e368`. AC7's added sentence holds; AC8 still waits for O66
(the owner's PDF), so the Status line is unchanged.

- `app/tool/generate_form_layout.dart`: `flowForm` works out `trailing`
  (a block after the last one that draws) before rule 2, and a forced
  page start is skipped for such a block (`&& !trailing`), the one
  condition `layoutForm` has (design 6.7, rule 7 before rule 2). Its doc
  comment says so.
- The generator, run again (`dart run tool/generate_form_layout.dart`):
  `assets/forms/pwd_888.json` and `test/support/forms/pwd_888_reference.json`
  are byte for byte the committed files (`cmp`), and AC6's tests pass:
  b328, the form's one trailing block, doesn't start a page, so the blank
  form doesn't move.
- `app/test/tool/generate_form_layout_qa_test.dart`: QA's "QA S06-17 AC7
  (round 2, as built, observation 13) …" is deleted (T3) and, in its
  place, "S06-17 AC7 (Q234, observation 13): a block after the last one
  that draws opens no page, even one that starts a page (rule 7 before
  rule 2), as layoutForm": two trailing empty blocks that start a page
  stay on page 1 at 172 and 186 pt; an empty block that starts a page
  before a block that draws still opens one, and so does a later block
  that draws (one condition, not a general skip).
- Probe: `&& !trailing` taken out of rule 2: the new test fails and the
  QA file's other three pass; put back. Both generator test files pass
  (19 tests).
- Runs: with S06-18's, on the same tree (S06-18's handoff): `flutter
  analyze` no issues, `dart format` 0 changed, the three shards 3,356, 3,599
  and 3,633 passed (`generate_form_layout_qa_test.dart` in shard 1,
  `generate_form_layout_test.dart` in shard 2).

### S06-18 `MapFilter.showing` goes (optional)

Status: Done (QA Sprint 6 round 8: AC1 to AC3 pass; optional; S05-29, moved from v0.5.0 on 2026-12-07, O61)
Traces: MAP-9, S03-13 AC5, S04-31, S04-38, D21; map-history design 6.3; v0.5.0 QA observations 39 and 50; S05-25 AC1

S05-29 as written in `sprint-05.md`, renumbered; its criteria and notes
are unchanged and are not repeated here, except in short:

**Acceptance criteria**

1. Given `core/domain/map/map_filter.dart`, then `MapFilter.showing` is
   gone; `hidesByYear` and `MapFilterTexts.showing` stay. [unit]
2. Given `MapFilter.showing`'s tests in the four files S05-29 names, then
   each is removed only when a test of `showingInView`,
   `showingOverTime` or `showingOnDate` has the same arrangement and
   asserts at least as much, and is otherwise rewritten against
   `showingInView`, with a dated note; a file left with no test is
   deleted (T1); the handoff lists each old test with its twin or
   rewrite. [unit]
3. Given the rewritten tests, when `showingInView` is broken to leave the
   feature's activity hidden (a probe), then a test fails; the handoff
   names the probe. [unit]

**Notes for the developer**

- `sprint-05.md`, "S05-29", has the full notes. It shares no file with
  any Sprint 6 story; whoever is free takes it.

**Handoff (developer, 2026-12-11)**

Built on `178e368`. No schema, text, route, stored name or package
change; `lib/` loses one method.

*What changed*

- `app/lib/core/domain/map/map_filter.dart`: `MapFilter.showing` and its
  doc comment are gone (AC1). Nothing in `lib/` called it. `hidesByYear`
  (which `visibleFeatures` uses), `showingOverTime` and
  `MapFilterTexts.showing` (in `features/map/filters_sheet.dart`, the
  count's text) are unchanged.
- `app/test/core/domain/map/map_views_test.dart` (the file of
  `showingInView`, T1): a helper `featureOf` (a feature with no placement
  rows, so on today's map and there in every year) and two groups, each
  with a dated note: "S06-18: "Show" (S03-13 AC5, S04-31, S04-38) through
  showingInView" (13 tests) and "QA S04-38 (round 10): "Show" over the
  filter table, through showingInView" (6 tests).
- The four files S05-29 names lose their 19 `showing` tests, and each
  file's header says where they went (dated). None is left empty, so none
  is deleted: `map_filter_show_test.dart` keeps S04-31 AC3's three
  `hides` tests, `map_filter_show_year_test.dart` S04-38's `hidesByYear`
  test, `map_legend_test.dart` its other S03-13 tests and
  `map_filter_show_year_round10_qa_test.dart` its two `visibleFeatures`
  table tests. Each still imports `feature` from `map_filter_test.dart`,
  so `test/test_imports_allowed.txt` is unchanged (the new tests import
  only `test/support/`, T2).

*AC2: each old test and its rewrite.* No twin: no test of
`showingInView`, `showingOverTime` or `showingOnDate` had the same
arrangement (S05-2 AC8's and S05-3 AC8's use other filters, features and
years), so all 19 are rewritten against `showingInView`. Where the old
test's feature is there in the chosen year with no work logged, the
rewrite expects design 6.3's rule: the year stays and "Only features with
work logged" goes off, where `showing` set "Any year" (marked "design
6.3" in the name).

| Old test (file) | Rewrite in `map_views_test.dart` |
| --- | --- |
| S04-31 AC1: "Show" … sets "Any year", so a new feature shows (`map_filter_show_test`) | S04-31 AC1 (S06-18, design 6.3): with a year set … keeps the year, the switch goes off, and it shows |
| S04-31 AC1: a year that alone hides the feature is cleared | S04-31 AC1 (S06-18, design 6.3): a year that alone hides the feature stays; only the switch goes off |
| S04-31 AC2: with no year set, "Show" does as before | S04-31 AC2 (S06-18): same expectations |
| S04-31 AC3: after "Show", the feature is no longer hidden | S04-31 AC3 (S06-18): same expectations |
| S04-38 AC1 ×3: a year with work is kept; only features with work come back; a "No activity" gate (`map_filter_show_year_test`) | S04-38 AC1 (S06-18) ×3: same expectations |
| S04-38 AC2: work in other years only sets "Any year" | S04-38 AC2 (S06-18, design 6.3): the year stays and the switch goes off |
| S04-38 AC2: a new feature with no work gets "Any year" (Q121) | S04-38 AC2 (S06-18, design 6.3): keeps the year, switch off, with years missing or empty |
| S04-38 AC2: with no year set, nothing changes the year | S04-38 AC2 (S06-18): same expectations |
| S03-13 AC5 ×2: activity and type shown again; "No activity" (O10) (`map_legend_test`) | S03-13 AC5 (S06-18) ×2: same expectations |
| S03-13 AC5, S04-31 AC1: the year is no longer kept | S03-13 AC5, S04-31 AC1 (S06-18, design 6.3): the year stays, the switch goes off, the feature shows |
| QA S04-38 AC1, AC2: the 300-filter table (`map_filter_show_year_round10_qa_test`) | QA S04-38 AC1, AC2 (round 10; S06-18, design 6.3): the year is always kept; the switch goes off exactly when the feature has no work in it (both counted, each over 100); the rest as before, and a second "Show" changes nothing |
| QA S04-38 reading 3: hidden only by the year gets "Any year" | … reading 3 (round 10; S06-18, design 6.3): the filter with the switch off |
| QA S04-38 reading 2: with no years given, S04-31's "Any year" | … reading 2 (round 10; S06-18, design 6.3): with no work logged (`{}` and an empty set), activity and type shown, the year kept, the switch off when a year is set |
| QA S04-38: an entry linked to two features (O9) | QA S04-38 (round 10; S06-18): same expectations |
| QA S04-38: the year before or after never keeps the year | QA S04-38 (round 10; S06-18, design 6.3): the year stays; the switch goes off without work in it and stays on with it |
| QA S04-38 AC3: the saved filter's JSON names | QA S04-38 AC3 (round 10; S06-18): same expectations |

*AC3, the probe:* `showingInView` ending in `.withActivity(feature.activity,
shown: false)` (the feature's activity left hidden): `map_views_test.dart`
fails 25 tests, all 19 rewrites and S05-3 AC8's six; put back.

*How to verify:* from `app/`, `flutter test
test/core/domain/map/map_views_test.dart` and the four files above, and
`grep -rn "\.showing(" lib test` finds nothing but `MapFilterTexts`.

*Runs* (2026-12-11, from `app/`): `flutter analyze` no issues; `dart format --set-exit-if-changed lib test
tool` 0 changed; the committed shards in UTC (`TZ=UTC dart run
tool/test_shards.dart --shard k --of 3 --run`), one at a time: shard 1 of
3, 3,356 passed, 3 skipped (holds `map_filter_show_year_round10_qa_test.dart`
and `generate_form_layout_qa_test.dart`); shard 2 of 3, 3,599 passed, 1
skipped (`map_filter_show_year_test.dart`, `map_legend_test.dart`,
`generate_form_layout_test.dart`); shard 3 of 3, 3,633 passed, 8 skipped
(`map_filter_show_test.dart`, `map_views_test.dart`). 10,588 passed in
all. Logs in the session's scratchpad (`dev2-s06-1718-shard1.log` to `3`).

*Readings*

1. Three of the four files are now named for a function that is gone
   (`map_filter_show_test.dart` holds `hides` tests,
   `map_filter_show_year_test.dart` a `hidesByYear` test) or for a round
   (`…_round10_qa_test.dart`). AC2 deletes only files left empty, so they
   stay; they could merge into `map_filter_test.dart` (and a
   `map_filter_qa_test.dart`) with the next story that touches
   `map_filter.dart`, which would also drop four lines from the import
   allow-list.

### S06-19 The layout says how a row grows: `room` and `stretch` (data)

Status: Done (QA Sprint 6 round 3)
Traces: RPT-9, D13, D49 (as amended, Q232), O62; design 5.7, 6.4, 6.7

(New on 2026-12-08: design 9, "Changes proposed on 2026-12-08".)
Scripts, the measured file, the form file's `layout` and the reference
table; no app code. Developer 2, after S06-17 and before S06-10's AC5
and AC12. QA verifies it with S06-10.

The measured file doesn't yet say two things S06-10 needs to grow a row
as Word does (O62): how much room each blank's answer has before its
row grows, and which upright rules run the height of their block.
Without the second, a row that grows leaves a gap in the form's border
as tall as the growth. The blank form can't show that, so the reference
table doesn't catch it.

**Acceptance criteria**

1. Given the measured file and the form file's `layout`, then each of
   the 167 blanks has `room`, at least its line's pitch: the row's inner
   height less the rest of its cell's content, from the Word model
   (`layout_row` in `tool/forms/word_model.py`), moved for a `measured`
   block that takes height by its measured height less the model's (a
   floating row keeps the model's). Pinned: 31 blanks have room for one
   line only; Part V's box has 227.35 pt; the year 47.2 pt; the account
   number 18.0 pt; Part I's seven between 17.25 and 22.25 pt (the
   model's numbers; a measured row's may differ by the height rule's
   error, 1.44 pt at the 95th percentile). [unit]
2. Given the upright rules (`vrule`), then each one whose top end is in
   its block's top half and whose bottom end is in its bottom half is
   marked `stretch`: 44 of the 53, in 22 blocks; the others keep `top`
   or `bottom`. A band that runs its block's height stays `stretch`, and
   a `side` carries no `hold`. [unit]
3. Given the measured file, when the generator
   (`app/tool/generate_form_layout.dart`) runs, then it carries `room`
   and `stretch` into the form file's `layout` and the reference table;
   S06-17 AC6's test still finds the committed files equal to what it
   gives; and the regenerated reference table places every item of the
   blank form where it did before, with the same size, so S06-10's AC2
   to AC4 don't move. [unit]
4. Given `tool/forms/README.md`, then it says how `room` and `stretch`
   are worked out; and the scripts, run from a clean checkout, give the
   committed measured file, as S06-17 AC1 recorded. [manual] (recorded)

**Notes for the developer**

- **Files:** `tool/forms/word_model.py`, `measure_page.py` (`_hold_at`,
  which today marks an upright rule `top` or `bottom` by where its
  middle is), `measure_blocks.py` and `README.md`;
  `docs/design/data/forms/pwd-888-measured.json` (regenerated);
  `app/tool/generate_form_layout.dart`; `app/assets/forms/pwd_888.json`
  (`layout` only, `parts` untouched);
  `app/test/support/forms/pwd_888_reference.json` (regenerated);
  `app/test/tool/pwd_888_measured_test.dart` and
  `generate_form_layout_test.dart`.
- **Design 6.7's table** of room beyond one line (31 with none, 49 at
  3.1 pt, 23 at 5.3 pt, 62 others, the year, Part V's box) is the
  model's. The handoff gives the file's own counts. If the file's count
  of one-line blanks isn't 31, the handoff says why and the architect
  confirms before the pin changes.
- **`room` is a height, not a count of lines.** S06-10 divides it by
  the blank's own pitch (`FontMetrics`), so the year's 47.2 pt holds
  four lines of 10 pt and Part V's 227.35 pt seventeen lines of 11 pt.
- A layout without `room` is read as one line's pitch (design 6.4), so
  a form file from before this story still parses.
- `room` and `stretch` are names of the form file's format 1 (design
  6.4, "The file's names, format 1"): never renamed (D6).
- S06-16 changes `pwd_888.json`'s `parts` after this story.

**Handoff (developer, 2026-12-08)**

Built on `448a623`. Every criterion holds. **The file's count of blanks
with room for one line only is 31**, the architect's figure, so AC1's
pin stands unchanged (below for how the file gets there).

*What changed*

- `tool/forms/word_model.py`: `layout_row` also returns each cell's
  content height; new `blank_room(model, field)`: the row's inner height
  less the blank's cell content, plus the blank's own line (one line of
  its type, 1.15 times its size), never less than that line.
- `tool/forms/measure_blocks.py`: each blank gets `room`; new
  `measured_room` moves a measured block's room by its measured height
  less the model's (a computed block and a floating row keep the
  model's). Also new, for S06-10 AC2: each measured label of more than
  one word gets `words`, where TPWD's PDF starts each of its words
  (`_word_starts`).
- `tool/forms/measure_page.py`: new `_upright_hold`: an upright rule whose
  top end is in its block's top half and bottom end in its bottom half is
  `stretch`; otherwise `top` or `bottom` as before (`_hold_at`). Bands
  and sides unchanged.
- `tool/forms/README.md`: step 3 says how `stretch` is decided, new step
  4 how `room` is worked out, and the measured file's description names
  `hold`, `room` and `words`.
- `docs/design/data/forms/pwd-888-measured.json` (regenerated): `room` on
  the 167 blanks, `stretch` on 44 upright rules, `words` on 307 labels.
  Nothing else changed.
- `app/tool/generate_form_layout.dart`: the reference table keeps each
  blank's `room` and an item's `hold` when it is `stretch` (no other
  hold); a label's `words` go into the reference table only, never into
  the form file (`_withoutWords`), so the form file's names stay design
  6.4's. The reference's `about` says so.
- `app/assets/forms/pwd_888.json` (`layout` only: 167 `room`, 44 holds
  `bottom` to `stretch`; `parts` and everything else byte for byte as
  before) and `app/test/support/forms/pwd_888_reference.json`
  (regenerated).
- Tests: `app/test/tool/pwd_888_measured_test.dart` (S06-17 AC2's check
  of upright rules now allows `stretch`; new group "S06-19", 7 tests:
  AC1 5, AC2 2) and `app/test/tool/generate_form_layout_test.dart` (new
  group "S06-19 AC3", 3 tests).

*AC1, the file's own counts.* Room beyond one line, against design
6.7's table (the model's):

| Room beyond one line | The file | Design 6.7 (the model) |
| --- | --- | --- |
| None | 31 | 31 |
| 3.1 pt | 47 | 49 |
| 5.3 pt | 19 (and 2 at 5.4) | 23 |
| Other amounts, 0.79 to 11.3 pt | 68 (the 2 at 5.4 among them) | 62 |
| The year | 35.7 (47.2 pt in all) | 47.2 pt |
| Part V's box | 214.7 (227.35 pt in all) | 227.35 pt |

The model gives exactly 31 blanks with room equal to one line. In the
file, 18 of them sit in measured rows 0.05 pt shorter on TPWD's PDF than
the model, which would put their room 0.05 pt under one line: the floor
of one line holds them at 12.65 pt. The other 13 are measured rows a few
hundredths taller (12.66 pt). So "room for one line only" is pinned as
less than half a point beyond one pitch: 31, and every other blank has at
least 0.75 pt more. The other buckets move by the same height-rule error
(a 15.75 pt row measured at 15.72), which is why 47 and 19 rather than
49 and 23. Pinned: Part V's box 227.35, the year 47.2, the account
number 18.0; Part I's seven 19.74, 17.4, 17.46, 21.06, 22.2, 22.2 and
17.22 (the model's 17.25 to 22.25, each within the rule's 1.44 pt; the
last is 0.03 under 17.25 as measured).

*AC2:* 53 upright rules; 44 `stretch` in 22 blocks (b8 to b12 of Part I
among them, and b303's two from 4.5 pt down); the other 9 keep `top` (8)
or `bottom` (1). Bands that run their block's height stay `stretch`;
sides carry no hold. All 44 were `bottom` before.

*AC3:* the generator's test still finds the committed files equal to its
output; a new test strips `room` and turns `stretch` back into `bottom`
and shows every item of the reference table at the same place and size
(1,865 items; only `room`, `hold: stretch` and `words` added). Checked
once more by hand against the files at `448a623`: page blocks, content
and drawn bottoms, every item's numbers equal.

*AC4, recorded:* run on 2026-12-08 from a clean export of `448a623`
(`git archive`) with this story's scripts and generator copied over:
`measure_pwd888.py` on the three TPWD files (hash-checked; fetched by
S06-17 into the session's scratchpad, not fetched again) and `dart run
tool/generate_form_layout.dart`: the measured file, the logo, the form
file and the reference table were byte for byte this worktree's (`cmp`).
Python 3.13.18 with pdfminer.six 20260107; no bytecode written beside the
scripts.

*Runs:* see S06-10's handoff (one run for both stories).

### S06-20 A restore asks "newer version?" first

Status: Done (QA Sprint 6 round 5: AC1 to AC4 pass; AC5 recorded by the main session at the release, 2026-12-12: `docs/releases/v0.6.0.md` carries the sentence verbatim, in bold under its first paragraph)
Traces: SYN-10, O15, D13, D56 (proposed, Q232); design 6.3; v0.6.0 QA round 1, observation 1

(New on 2026-12-08: design 9, "Changes proposed on 2026-12-08".) Either
developer; needs nothing. Plumbing.

As a landowner, I want an older copy of the app to tell me a backup is
from a newer version, not that it is damaged, so that I update the app
instead of thinking my backup is lost.

v0.5.0 calls a v0.6.0 backup that holds a built report "damaged or
unsafe": `prepareRestore` runs `checkBackupListing` on the zip's names
before it reads the manifest, and that check refuses a name
`isBackupEntryName` doesn't know (a `reports/…` path), so the schema
version is never compared. v0.5.0 can't change. From v0.6.0 the restore
compares the versions first (design 6.3's five steps), and the release
notes say what v0.5.0 does.

**Acceptance criteria**

1. Given a backup whose manifest has a schema version or a `format`
   above this build's, and an entry whose name this build doesn't know
   (a new folder, a new kind of file), when it is restored, then it is
   refused as made by a newer version (`newerVersion`), not as damaged,
   and no other entry's name, kind or size is judged. [unit]
2. Given a backup of this build's version with a name it doesn't know,
   an entry that isn't a plain file or a name listed twice, then it is
   refused as before (`damaged`); given one with an entry, or entries in
   total, over the size limit, then it is refused as before
   (`tooLarge`); and a zip over the size limit is refused as before
   (`tooLarge`), also when it claims a newer version. (Updated on
   2026-12-10: the developer's reading 1. The criterion said `damaged`
   for an entry over the limit, but "as before" was `tooLarge`, as
   built and tested.) [unit]
3. Given a zip with no manifest or no database, then it is "not a
   backup" (`notBackup`), as before; given a manifest entry that isn't a
   plain file or is listed twice, a manifest over its size limit
   (`manifestSizeLimit`) or one that doesn't parse, then it is
   `damaged`; and in every refused case nothing was unpacked. [unit]
4. Given the folders and kinds of file a backup may hold (the names
   `isBackupEntryName` takes), then a test pins them beside the schema
   version and the backup `format`, and fails when one is added without
   a higher schema version or `format`. [unit]
5. Given v0.6.0's release notes, then they say: "A backup made with
   v0.6.0 can only be restored with v0.6.0 or later; an older version
   may call it damaged. Update the app before restoring." [manual] (the
   main session's, recorded at the release; "Release conditions")

**Notes for the developer**

- **Files:** `core/domain/backup.dart` (`checkBackupListing`,
  `checkBackupManifest`, `isBackupEntryName`), `core/data/backup_service.dart`
  (`prepareRestore`), and their tests (`test/core/domain/backup_test.dart`,
  `test/core/data/backup_service_test.dart`). No other Sprint 6 story
  changes these files. S06-13 AC8's test (a backup made after a build
  restores) may sit in `backup_service_test.dart`: whoever lands second
  rebases.
- **The order** (design 6.3): (1) the zip's size against the limit, and
  the listing; (2) the manifest and the database are there, else
  `notBackup`, and the manifest's entry is a plain file listed once,
  else `damaged`; (3) the manifest is read with `manifestSizeLimit` and
  parsed, else `damaged`; (4) its `format` and schema version are
  compared with this build's: above either, `newerVersion`, and nothing
  else is judged; (5) only then the rest of `checkBackupListing` and of
  `checkBackupManifest`. Steps 2 to 4 read one entry of bounded size, so
  no safety check is lost.
- A damaged or hostile zip that claims a later version is told to update
  the app; that changes nothing on the phone.
- The existing backup tests (`backup_hostile_zip_qa_test.dart` and the
  other `backup_*` files) still pass. Where one expects `damaged` for a
  zip that also claims a newer version, the handoff names it and why its
  expectation changes.
- `newerVersion`'s message is the existing one (`backup_screen.dart`);
  no new text.
- D56 is proposed; the owner's acceptance is Q232. Build it as proposed
  meanwhile: the order of the checks changes no stored value and no
  file format.

**Handoff (developer, 2026-12-10)**

*What changed* (under `app/`)

- `lib/core/domain/backup.dart`: `checkBackup(entries, readManifest:,
  schemaVersion:, sizeLimit:)` runs design 6.3's steps 2 to 5 in order
  and returns the manifest: `checkBackupManifestEntry` (new: manifest and
  database there, else `notBackup`; the manifest's entry a plain file
  listed once, else `damaged`), the read and `BackupManifest.parse`
  (`damaged` when it isn't UTF-8 or a manifest), `checkBackupVersion`
  (new: `format` or schema version above this build's is `newerVersion`),
  then `checkBackupListing` and `checkBackupManifest` unchanged (the
  latter now calls `checkBackupVersion`). Pure Dart.
- `lib/core/data/backup_service.dart`: `prepareRestore` checks the zip's
  size, lists it, then calls `checkBackup` with the archive's bounded read
  of the manifest (`manifestSizeLimit`); everything after (free space,
  unpacking, SHA-256, the database's integrity and version) is unchanged.
  No text, stored value or file format changes.
- `test/core/data/backup_hostile_zip_qa_test.dart`: four call-order
  expectations change from `['list']` to `['list', 'read']`, because the
  bounded manifest is now read before the rest of the listing is judged
  (D56's step 3): the symbolic link test, the duplicates test (a second
  database or file; a second manifest stays `['list']`), the zip bomb and
  the entries over the limit in total. Each refusal (`damaged`,
  `tooLarge`) and "nothing unpacked" are unchanged. No existing test
  expected `damaged` for a zip that also claims a newer version.

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `core/domain/backup_test.dart`, "S06-20 AC1" (2): a schema or a format above this build's beside a new folder, a new kind of file, a new top-level file, a link, a folder, a device, a duplicate, an entry or a total over the limit, a negative size and an unsafe name is `newerVersion`, and only the manifest is read. `core/data/backup_service_test.dart`, "S06-20 AC1" (2): real zips, schema 7 and format 2, with `audio/…`, `reports/….docx` and `settings.json`; then a link, a duplicate database and contents over the limit; archive calls `['list', 'read']`, nothing unpacked, the phone's rows and files unchanged |
| 2 | `backup_test.dart`, "S06-20 AC2" (2): the same entries at this build's schema and the one before are `damaged`; an entry or the total over the limit is `tooLarge`. `backup_service_test.dart`, "S06-20 AC2" (2): the three unknown names `damaged`; a zip over the limit `tooLarge` before it is listed, also when it claims a newer version |
| 3 | `backup_test.dart`, "S06-20 AC3" (3): no manifest or database `notBackup` with no read; a manifest that is a link, folder or device, or listed twice, `damaged` with no read, whatever it claims; a read refused for size, not UTF-8, not JSON, not an object, a string format, a missing `createdAt` are `damaged`. `backup_service_test.dart`, "S06-20 AC3" (3): the same on real zips, nothing unpacked |
| 4 | `backup_service_test.dart`, "S06-20 AC4": the names `isBackupEntryName` takes (every `FileKey` path, and a grid of folders, subfolders and extensions near them, ids as `<property>` and `<row>`) equal the set pinned under the export's own schema version and `format` (6, 1); a pin missing for the current version, or a different set, fails with a message naming D56; `storedFileFolders` pinned; pins go up |
| 5 | [manual], the main session's at the release |

*Readings and questions*

1. **AC2's "(`damaged`)" and an entry over the size limit.** Before
   S06-20 an entry, or the total, over the limit was `tooLarge`, not
   `damaged`; the criterion says "as before", so it stays `tooLarge`
   (tested). For the analyst: the parenthesis may want to read "(`damaged`,
   or `tooLarge` for a size)".
2. **A manifest of this format that doesn't parse is `damaged`, even when
   it claims a newer schema** (for example `{"format": 1,
   "schemaVersion": 99}` with no `createdAt`): the `format` says which
   parser reads it (D13), so a newer schema keeps format 1's shape. A
   `format` above 1 is `newerVersion` whatever else the manifest holds.
3. **The schema check on the database file itself** (`user_version`,
   after unpacking) is unchanged: a backup whose manifest says this
   build's version but whose database is newer is still `newerVersion`,
   as before.
4. **AC4's pin sits in `backup_service_test.dart`**, not the domain test,
   because it compares with the schema version the export writes
   (`AppDatabase.schemaVersion`), which the domain can't import. A later
   version that adds a folder or kind adds a new pin; the comment says a
   pin is never edited.
5. **No new text.** `newerVersion` shows the existing message.

*Checks*: `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` no changes; the three committed
shards (S05-22), run one after another: shard 1 of 3, 248 files, 3,515
passed, 3 skipped; shard 2 of 3, 247 files, 3,331 passed; shard 3 of 3,
247 files, 3,577 passed, 9 skipped. No date test changed.

### S06-21 "Characters that won't print": the evidence sections too (optional)

Status: Done (QA Sprint 6 round 10: AC1 to AC5 pass; the developer's readings 1 to 4 fit the ACs and "Texts and labels"; observations 29 to 32)
Traces: RPT-9, NFR-15, D52, D53; design 6.7 ("Characters"), 6.10

(New on 2026-12-10: S06-12's reading 7.) Either developer, after S06-12
and S06-13 are `Done`. Optional: if it isn't `Done` when the rest is, it
moves to the next release, and the evidence sections still print "?"
for a character the fonts lack, unannounced.

As a landowner, I want to be told before I build when my notes,
captions or file names have characters the PDF can't print, so that I
can change them or know why a "?" shows.

Design 6.7 says the review's advice lists the characters that won't
print and where, and the one function that replaces them serves the
form and the sections alike. S06-6 AC8 and S06-8 AC8 list only the
form's answers; a note typed on a phone with an emoji in it prints "?"
in "Work by activity" without a word.

**Acceptance criteria**

1. Given a 2026 entry starting Feb 3, 2026 whose note holds "🦌", and
   nothing else unprintable, when the advice is worked out, then
   "Before you build" shows `Some characters can't be printed and will
   show as "?": "🦌" in Work by activity, Feb 3, 2026.` [unit]
2. Given unprintable characters in a practice's description (the
   summary), an owner's name (the cover), a photo's caption, a
   document's name and a note, then each place is named as "Texts and
   labels" gives it ("Summary", "Cover and contents", "Photos, Feb 4,
   2026", "Supporting documents, Mar 5, 2026", "Work by activity, Feb 3,
   2026"), after the form's places, in the package's order, in the one
   advice and its one format (S06-6's reading 9: each character once, at
   its first place, up to five, then ", and n more places"). The
   property's name counts once, where the form prints it (Part I); the
   cover's title and the footers repeat it and add no place. (Updated on
   2026-12-11: observation 30 closed "No change". The cover's "Property"
   fact repeats the name too and adds no place. When Part I's tract name
   is typed over, the cover's name is a "Cover and contents" place. The
   cover's other repeats of Part I, the owners' names, the counties and
   the accounts, are "Cover and contents" places of their own, as AC3
   counts every place that prints "?". This states what was built and
   tested; no test changes.) [unit]
3. Given S06-12 AC1's worst-case report with one character the fonts
   lack planted in every text a person can type, then the places the
   advice counts are exactly the places the PDF's sections print "?"
   (read from `layoutReport`'s blocks), so the two can't disagree.
   [unit]
4. Given the report screen, when a note gains or loses an emoji while
   it is open, then the advice shows the change (as S06-8 AC7), and
   nothing on the screen is disabled by it (S06-8 AC1). [widget]
5. Given S06-12 AC1's worst-case report, then the places are worked out
   within 1 second in CI, and the screen doesn't lay out the sections'
   pages to find them. [unit]

**Notes for the developer**

- **Files:** `core/domain/report/report_layout.dart` (each block keeps
  what `printableText` replaced in it, or one pure function over the
  same texts in the same faces, `ReportTextStyle`'s), `report_advice.dart`
  (the places after the form's), `core/app/report_providers.dart`,
  `features/reports/report_screen.dart`.
- **One source:** the faces' coverage differs little, but AC3 holds the
  advice to the PDF, so whichever way is chosen reads the same texts in
  the same faces as `layoutReport`.
- **Observation 16** (the review lays out the form on the screen's
  isolate): this story adds no layout of pages to the screen; checking
  characters against `FontMetrics` is a lookup per character.
- No new text but the places, which are in "Texts and labels"
  ("Before you build", "Characters that won't print").

**Handoff (developer, 2026-12-11)**

Built on `60e38d5`. No schema change, no package, no generated code, no
new text but the places. Nothing in `core/data/report_photo_copies.dart`,
`core/data/report_build_service.dart` or `core/report/` changed. S06-15's
`pdfsGoIn` and `pdfsGoInProvider` and S06-22's screen and provider
changes are kept as they were.

*What changed* (paths under `app/`)

- `lib/core/domain/report/report_layout.dart`: every block that prints
  text keeps what `printableText` replaced in it, each with its place
  (`ReportBlock.unprintable`; `ReportLayout.unprintable` lists them in
  the package's order). The layouter records the place as it goes:
  "Cover and contents", "Summary", "Work by activity, Feb 3, 2026" (an
  entry's start date), "Photos, Feb 4, 2026" (the date of the photo's
  details line), "Supporting documents, Mar 5, 2026" (the date added).
  New `reportUnprintablePlaces(report, fonts:)` runs the same layouter
  without the form's pages (the form's page count, the page to sign and
  the attached PDFs' counts only change the app's own words) and returns
  the blocks' places: one source for the screen and the PDF (AC3). The
  cover's subtitle and "Property" fact and the footers repeat the
  property's name and add no place while Part I prints the same name.
  "Work by activity"'s activity line under a practice is now checked in
  the face it prints in (body), not the italic one; the PDF is unchanged.
- `lib/core/domain/report/printable_text.dart`: the `UnprintablePlace`
  type moved here (`report_advice.dart` exports it, so its users are
  unchanged). `printableText` builds a new text only when it replaces a
  character; the same results (a test pins them on the old and the new
  code), about a third faster on the worst case.
- `lib/core/domain/report/report_advice.dart`: the type's move and the
  doc of `unprintable` (the form's places, then the sections'). The
  format is S06-6's, unchanged.
- `lib/core/app/report_providers.dart`: `yearSectionsUnprintableProvider`
  (property and year): `reportUnprintablePlaces` of the year's report in
  the bundled fonts, again whenever the report changes. It reads neither
  the form's pages nor the renderer.
- `lib/features/reports/report_screen.dart`: the advice's `unprintable`
  is the form's places, then the provider's.

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `core/domain/report/report_advice_test.dart`, "S06-21 AC1" (1): the advice is `Some characters can't be printed and will show as "?": "🦌" in Work by activity, Feb 3, 2026.`, through the form's layout and the sections' places. `core/domain/report/report_layout_test.dart`, "S06-21 AC1" (1): the place, and that the screen's function and `layoutReport`'s blocks agree |
| 2 | `report_layout_test.dart`, "S06-21 AC2" (3): the five places in the package's order; a practice's description in a "Work by activity" heading (its group's first entry), on each entry's line and on a document's entry line, a document's name in the list and on its image's page, a photo's date from its entry; the property's name: no place while Part I prints it (the form counts it at Part I's tract name), the cover's place when Part I is typed over. `report_advice_test.dart`, "S06-21 AC2" (2): with the form's two places first, `"🦃" in <Part I>; "🐝" in <Part III>; "🌵" in Summary; "🦌" in Work by activity, Feb 3, 2026; "📷" in Photos, Feb 4, 2026, and 2 more places.`; and with nothing on the form, all five sections' places named in one advice |
| 3 | `report_layout_test.dart`, "S06-21 AC3" (1): S06-12 AC1's worst case with "🦌" in place of the first character of every text a person can type (`worstCaseInputs(plant:)`): without it, no block prints "?"; with it, every block keeps exactly as many places as it prints "?", each at its section, but the two cover repeats of the property's name, which Part I counts; `reportUnprintablePlaces` equals `layoutReport`'s blocks' places, in order; every place has one of the five shapes and all five sections have places |
| 4 | `features/reports/report_screen_test.dart`, "S06-21 AC4" (1): with the screen open, an entry whose note holds "🦌" adds the Recommendation at once; every button and tile is enabled from the top to the end (S06-8 AC1's check, now a helper both use); the note edited to "deer" removes it. It fails without the screen's change (checked once, then put back). `core/app/report_providers_test.dart`, "S06-21 AC4, AC5" (1): the provider follows the note both ways |
| 5 | `report_layout_test.dart`, "S06-21 AC5" (1): the worst case's 14,703 places within 1 second (106 to 400 ms here). `report_providers_test.dart`, "S06-21 AC4, AC5": the provider works with the form's pages provider set to throw, so it lays out no page. `printable_text_test.dart`, "S06-21 AC5" (1): `printableText`'s results at the start, at the end, side by side and for a lone surrogate |

`report_layout_test.dart`'s `worstCaseInputs` gained `plant` (empty by
default, so S06-12's tests are as they were). S06-8 AC1's "nothing on
the screen is disabled" loop moved into a helper of
`report_screen_test.dart`, with the same checks.

*Readings*

1. **The property's name** adds no place while Part I prints the same
   name (the cover and the footers print it in Part I's face, Liberation
   Sans regular, so they lack the same characters). When Part I's tract
   name is typed over, the cover's name is a "Cover and contents" place,
   so the advice still covers every "?" (AC3).
2. **A practice's description prints in several places**: the summary,
   the heading of its group in "Work by activity" (placed at the group's
   first entry), each of its entries' lines, and the entry line under a
   document. Each is a place, so one emoji in a description used by many
   entries gives a long "and n more places". The places are distinct
   (character, place) pairs, as S06-6 built.
3. **"Work by activity"'s headings** before any entry (a status title, a
   group's heading) take the group's first entry's date; the section's
   own title is "Work by activity" alone (the app's words, never "?").
4. **The screen works the places out on its isolate** when the report
   changes (the blocks, no page): about 0.1 to 0.4 s on the worst case
   here, as the build's own step 1 does with `layoutReport`.

*Runs* (2026-12-11): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` 0 changed; the affected tests
(`test/core/domain/report/`, `test/core/report/`,
`test/core/app/report_providers_test.dart`, `test/features/reports/`):
+459, all passed. The committed shards from `app/`, `dart run
tool/test_shards.dart --shard k --of 3 --run`, one at a time: shard 1,
255 files, +3841 ~4; shard 2, 254 files, +3504 ~6; shard 3, 254 files,
+3320 ~2; all passed (763 files).

### S06-22 "Built reports": "Open"'s messages, and the list while it loads (optional)

Status: Done (QA Sprint 6 round 9: AC1 to AC4 pass; the developer's readings 1 and 2 fit AC3 and AC1; observations 26 to 28)
Traces: RPT-1, RPT-5, NFR-15, D10, D48; S02-10 AC7 (the documents'
messages)

(New on 2026-12-11: S06-13's reading 2 and QA's round 6, observation
20.) Developer 1, after S06-14. Optional: if it isn't `Done` when the
rest is, it moves to the next release, and the list behaves as S06-13
built it.

As a landowner, I want "Open" to tell me why my PDF didn't open, and the
list of built reports to stay put, so that I know what to do and don't
tap the wrong button.

**Acceptance criteria**

1. Given a built report whose file isn't on this phone, when "Open" is
   tapped, then "This file is no longer on this phone." shows; given no
   app that opens PDFs, then "No app on this phone can open PDF files.
   Install one from the Play Store and try again." shows; given any
   other failure, then "This file couldn't be opened." shows, as
   before. Each only while the screen's route is current (D48).
   [widget]
2. Given the report screen with built reports, when "Built reports"
   scrolls out of view and back, then in the first frame it is drawn
   again, "Build PDF" and "Export CSV" are where they are once the list's
   data has arrived (no jump), at 320 dp and 200% text (QA's round 6
   case). [widget]
3. Given the list of built reports can't be read, then "Built reports"
   shows "The built reports couldn't be loaded." in place of the list,
   "Build PDF" and "Export CSV" stay usable, and the list comes back
   when a read succeeds. [widget]
4. Given the first read of the list when the screen opens, then nothing
   shows under "Built reports" until it arrives, as built (no
   "No PDF built for 2026 yet." before the rows are known). [widget]

**Notes for the developer**

- **Files:** `features/reports/report_screen.dart` (`_open`: map
  `DocumentOpenResult` as `documents_section.dart` does, with
  `noAppToOpenMessage('PDF')`, or the type name `storedFileType` gives a
  `.pdf`), `core/domain/report/built_report_texts.dart` (the failed
  read's text; `pdfOpenFailedMessage` stays for the third case),
  `features/reports/built_reports.dart` (the error state),
  `core/app/report_providers.dart` (`builtReportsProvider`).
- **AC2, the developer's choice** (QA named two): keep the list's
  provider alive while the report screen is open (the screen watches
  it, or a `keepAlive` link it closes on dispose), or keep the last
  value while a new subscription loads. Either way the list's rows are
  the same rows; nothing in the repository changes.
- `BuiltReportFiles.open` already gives `fileNotFound` for a file not on
  this phone (S06-13's handoff); AC1 only maps it to its text.
- No new surface for S04-43's list: the messages are SnackBars, as
  before.
- QA's round 6 test that scrolls until "Build PDF" stays may then be
  simplified; it isn't an "(as built)" test.

**Handoff (developer, 2026-12-11)**

Built on `b86e1af`. No schema change, no package, no generated code.
Nothing in `core/platform/pdf_pages.dart`, `core/domain/report/report_advice.dart`,
`core/data/report_build_service.dart` or `core/report/` changed (S06-15's
files). Every text is from "Texts and labels"; no text changed anywhere
else.

*What changed* (paths under `app/`)

- `lib/core/domain/plan_document.dart`: the documents section's two
  literal texts as `fileNotOnPhoneMessage` ("This file is no longer on
  this phone.") and `fileOpenFailedMessage` ("This file couldn't be
  opened."), beside `noAppToOpenMessage`.
  `lib/core/widgets/documents_section.dart` and `lib/core/widgets/plan_files.dart`
  use them in place of their literals (same words), so the three screens
  read one source.
- `lib/core/domain/report/built_report_texts.dart`: `pdfNotOnPhoneMessage`,
  `pdfNoAppToOpenMessage` (`noAppToOpenMessage` with the type name
  `storedFileType` gives `application/pdf`: "PDF") and
  `pdfOpenFailedMessage` (kept, the third case), each the documents
  section's; `builtReportsLoadFailedMessage` ("The built reports couldn't
  be loaded.").
- `lib/features/reports/report_screen.dart`: `_open` maps
  `DocumentOpenResult` as `documents_section.dart` does (AC1), after its
  route check (D48). The screen's `build` holds `builtReportsProvider` for
  its property and year with a `ref.listen` (AC2, the first of QA's two
  ways): the list stays read while the screen is open, so "Built reports"
  drawn again after scrolling back has its rows in its first frame. A
  listen, not a watch, so a change to the list rebuilds only the list. Its
  first read starts with the screen's, not when the list is scrolled to.
- `lib/features/reports/built_reports.dart`: a failed read shows "The
  built reports couldn't be loaded." (key `built-reports-failed`) in the
  list's place (AC3); before the first read, nothing, as built (AC4).
- `lib/core/app/report_providers.dart`: `builtReportsProvider` has
  `retry: noRetry`, as the other watched rows (D01-1): Riverpod's default
  retry would read a failing list again for up to half a minute. Drift's
  watch stream stays open after a failed read, so the list comes back
  with the next change to the rows (AC3).

*Tests* (under `app/test/`)

| AC | Where |
| --- | --- |
| 1 | `features/reports/built_reports_test.dart`, "S06-22 AC1" (2): a report not on this phone (the opener not asked) and the opener's `fileNotFound` say "This file is no longer on this phone."; `noAppToOpen` says "No app on this phone can open PDF files. Install one from the Play Store and try again."; `failed` says "This file couldn't be opened."; each alone; `opened` says nothing. Each of the three answered after the screen was left (Back) shows nothing and throws nothing. `core/domain/report/built_report_texts_test.dart`, "S06-22 AC1" (1): the three texts, and that they are the documents section's |
| 2 | `built_reports_test.dart`, "S06-22 AC2" (1): at 320 dp and 200% text with two reports, scrolled to "Export CSV"; twice, jumped to the top (the list out of the tree) and back: in the first frame both rows are there and "Build PDF" and "Export CSV" are where they were, and still there once settled. Without the `ref.listen` it fails at the first frame's rows |
| 3 | `built_reports_test.dart`, "S06-22 AC3" (2): a read that fails after the rows were shown: the text under "Built reports", no rows, no "No PDF built for 2026 yet."; "Export CSV" writes and "Build PDF" builds (its end's message shows); the next read brings the rows back. And on the stored rows (a repository whose list fails while set): the text, then a new build's row change brings both rows back. `built_report_texts_test.dart`, "S06-22 AC3" (1) |
| 4 | `built_reports_test.dart`, "S06-22 AC4" (1): until the first read, nothing under "Built reports" (no rows, no "No PDF built for 2026 yet.", no failed text; "Build PDF" only the heading's gap and its own below the heading); then "No PDF built for 2026 yet." |

S06-13's test "an open that fails, finds no app, or finds no file on this
phone says "This file couldn't be opened."" pinned what S06-22 AC1
changes ("Texts and labels": "S06-22 splits them"); it is replaced by
S06-22 AC1's test, which keeps its checks (the opener not asked for a
file not here; the failed case's text). No other test changed. QA's
round 6 test that scrolls until "Build PDF" stays
(`report_screen_qa_test.dart`) is left as it is: it passes, and it is
QA's file.

*Readings*

1. **A failed read after rows were shown replaces them** with the text
   (Riverpod keeps the last rows in its error, but AC3 says "in place of
   the list"), and the rows come back with the next read that succeeds,
   which for the stored rows is the next change to them (a build, a
   delete, "Mark as filed"). Nothing reads again on its own (no retry),
   as for every watched list of the app.
2. **The opener's own "file not found"** (the file gone between the
   check and the opener) reads "This file is no longer on this phone.",
   as in the documents section.
3. **The documents section's texts moved to constants**, same words, so
   the same failure reads the same on the three screens.

*Runs* (2026-12-11): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` 0 changed; the committed shards
from `app/`, `dart run tool/test_shards.dart --shard k --of 3 --run`,
one at a time: shard 1, 254 files, +3442 ~4; shard 2, 254 files, +3805
~5; shard 3, 253 files, +3381 ~3; all passed (761 files). Without the
screen's `ref.listen`, S06-22 AC2's test fails at the first frame's rows
(checked once, then put back).

*Phone check*

1. Build a PDF, then scroll "Built reports" out of view and back slowly:
   "Build PDF" doesn't move. 2. Uninstall or disable every PDF app, then
   "Open": "No app on this phone can open PDF files. …". The failed read
   can't be made on a phone; the widget tests check it.


### S06-23 "Stop" between photo copies (optional)

Status: Done (QA Sprint 6 round 9: AC1 and AC2 pass; QA's tests add the 60 photos as stored rows; the owner's phone step times "Stop" again)
Traces: RPT-1, D53 (isolate and stop); design 6.8 (step 2)

(New on 2026-12-11: QA's round 6, observation 19.) Either developer,
after S06-15 is merged or dropped. Optional: if it isn't `Done` when the
rest is, it moves to the next release, and "Stop" waits for every copy,
as S06-13 built it. The owner's phone step 4 (QA's round 6) times
"Stop" to its message either way; if that time is a second or two on a
year with many photos, the owner may drop this story.

As a landowner with many photos, I want "Stop" to stop the build
promptly, so that I'm not left waiting with a grayed button.

**Acceptance criteria**

1. Given a build making the copies of a year with 60 photos, when
   "Stop" is tapped after the third copy has started, then no copy is
   started after the one in progress, "Stopped. No PDF was saved."
   shows once that copy ends, and no render is started, no row is
   written and the copies' folder is gone (S06-13 AC2). [unit]
2. Given a build that isn't stopped, then the copies are the same files
   as before, in the same order (S06-12 AC5, AC6). [unit]

**Notes for the developer**

- **Files:** `core/data/report_photo_copies.dart` (`make` takes a
  "stopped" check, read before each picture: photos, thumbnails, image
  documents), `core/data/report_build_service.dart` (step 2 passes
  `build._stopped`).
- `make` may return the copies made so far, or throw a stop of its own;
  either way the build's "however it ends" deletion
  (`ReportCopies.delete`) removes them.
- **The time limit is unchanged:** it is the render's (S06-11 AC5, 3
  minutes), as built. A single copy that never ends still holds the
  build; the user can leave ("Stop building the PDF?", D43), and the
  next build starts afresh.
- QA's round 6 test "'Stop' while the copies are being made" holds
  either way and stays.

**Handoff (developer, 2026-12-11)**

Built on 2026-12-11, on `b94c16d`. No screen, no text, no package, no
schema; nothing changes for a build that isn't stopped.

*What changed* (paths under `app/`)

- `lib/core/data/report_photo_copies.dart`: `make` takes an optional
  `bool Function()? stopped`, read before each picture (each photo's
  copy, each thumbnail, each document; before the "missing" and "not a
  page" skips too). Once it is true no other copy starts and `make`
  returns the copies made so far in their folder (the notes' first
  choice: no stop error of its own). The copy in progress is never cut
  short. Without `stopped`, `make` is as before.
- `lib/core/data/report_build_service.dart`: the `ReportCopiesMaker`
  typedef gains the same optional `stopped`; step 2 passes
  `stopped: () => build._stopped`. The existing check after `make` then
  returns `ReportBuildStopped`, and the existing `finally` deletes the
  copies (`ReportCopies.delete`). The time limit is unchanged (the
  render's). `core/app/report_providers.dart` is untouched: its
  `ReportPhotoCopies(...).make` tear-off still fits the typedef.
- Tests' copies makers gain the parameter, since a function without it no
  longer fits the typedef: `test/support/report_build_fakes.dart`
  (`FolderCopies.call`) and, in
  `test/core/data/report_build_service_qa_test.dart`, the local `held`
  (now passes `stopped` on to the real `make`) and `throwing` makers of
  QA's round 6 tests. Signatures only: no expectation changed, and
  "'Stop' while the copies are being made" stays and passes (it stops
  after `make` has ended, so the stop check isn't reached).
- `test/support/report_copy_fakes.dart`: `HeldCopyMaker`, a
  `HeaderJpegCopyMaker` that notes each copy when it starts and holds
  copy number `holdAt` until released.

*Tests* (both ACs fail with the check taken out of `make`)

- AC1: `test/core/data/report_build_service_test.dart`, group "S06-23":
  "S06-23 AC1: a build making the copies of a year with 60 photos, "Stop"
  tapped after the third copy has started: …": the build's real
  `ReportPhotoCopies.make` (a held copy maker, the 60 photos' display
  copies in the store), "Stop" while copy 3 is held; the outcome waits
  for that copy, then is `ReportBuildStopped`; exactly 3 copies started
  (photos 1 to 3); the renderer never ran (a marker it writes is absent);
  no `reports` or `file_states` row, no file under `reports/` or the work
  folder; the `report_copies/build_…` folder is gone. The screen shows
  "Stopped. No PDF was saved." for `ReportBuildStopped`, as S06-13's
  tests pin (`build_progress_test.dart`). In
  `test/core/data/report_photo_copies_test.dart`, group "S06-23": the
  same with `make` alone (60 photos, stop during copy 3: three started,
  three returned, folder deleted with them), "Stop" read before each
  picture (stopped during each of 6 copies in turn: 2 photos, 2
  thumbnails, 2 documents; exactly that many started), and "Stop" before
  the first picture (none started).
- AC2: "S06-23 AC2: a build that isn't stopped makes every copy, …"
  (build test: 60 photos and 60 thumbnails started in order, the render
  had all 120, each on disk, the PDF kept, the folder gone after), and
  "S06-23 AC2: a build that isn't stopped makes the same files as before,
  in the same order (S06-12 AC5, AC6)" (`make` with a `stopped` that is
  always false against `make` without one: same requests in the same
  order, same files, sizes and bytes; one check per picture).

*How to verify* (from `app/`): `flutter analyze` (no issues);
`dart format --set-exit-if-changed lib test tool` (0 changed); `flutter
test test/core/data/ test/core/report/ test/features/reports/` (1,772
passed, 1 skipped); the committed shards, one at a time (`dart run
tool/test_shards.dart --shard N --of 3 --run`): shard 1, 255 files,
3,840 passed, 4 skipped; shard 2, 254 files, 3,498 passed, 6 skipped;
shard 3, 254 files, 3,300 passed, 2 skipped (763 files).

*Assumed or deferred*

- The build test's year of 60 photos is a `YearReport` the test's copies
  maker hands to the real `make` (the database year has no photos):
  seeding 60 photo rows would need `photo_test_helpers.dart`, a test
  file, which T2 forbids importing. The service's part (passing "Stop"
  on) and `make`'s part are both real.
- On the phone: "Stop" while the copies are made now shows the message
  once the copy in progress ends (QA's phone step 4 may time it again).

### S06-24 An insert of attached PDFs' pages that is told to stop leaves no file (optional)

Status: Done (QA Sprint 6 round 11: AC1 to AC3 pass; the developer's four readings fit, with observations 33 and 34 for the analyst)
Traces: RPT-1, D12, D53 (isolate and stop), F7; design 6.8 (steps 3 and 4, round 4)

(New on 2026-12-11: QA's round 8, observation 25; the architect's
outline, design 9, round 4.) Either developer, after S06-23 is merged
or dropped. Optional: if it isn't `Done` when the rest is, it moves to
the next release, like S06-22 and S06-23, and doesn't hold v0.6.0 (as
built, a PDF that takes PDFium over 3 minutes may leave one file in the
cache, never a wrong report or a row).

As a landowner, I want a build that is stopped, or stopped by the time
limit, to leave nothing behind on the phone, so that a large attached
PDF doesn't sit in storage after a build that saved nothing.

**Acceptance criteria**

1. Given `PdfiumPdfPages.insert` with PDFium, a rendered report and an
   attached PDF, when its `stopped` check turns true at its first read,
   then at its second, and so on to the last read a whole insert makes
   (one run each), then each run gives false and leaves neither the
   target nor its `.part`; and given no `stopped`, or one that is
   always false, then the insert is as S06-15 built it (S06-15's AC1,
   AC2 and AC9 tests pass unchanged). [unit]
2. Given `ReportAttachedPdfs.insert` with a fake `PdfPages` whose insert
   writes its target only after the time limit has passed, when the
   fake's insert ends, then it was told to stop (its `stopped` read true
   once the limit passed), no `<id>.pages.pdf` is left in the work
   folder, and the build is rendered again with the PDFs listed "Sent
   separately", as now (F7). [unit]
3. Given a build whose insert of attached PDFs' pages is in progress
   (a fake insert that runs until it reads `stopped`), when "Stop" is
   tapped, then the insert ends at its next check, and the build ends
   stopped (`ReportBuildStopped`, "Stopped. No PDF was saved.") with no
   file in the work folder or the store and no `reports` or
   `file_states` row. [unit]

**Notes for the developer**

- **Files:** `core/platform/pdf_pages.dart`: `PdfPages.insert` takes
  `bool Function()? stopped`, as `ReportPhotoCopies.make` does
  (S06-23); `NoPdfPages` takes and ignores it. `PdfiumPdfPages.insert`
  reads it after each file is opened, in each chunk's write (the
  `saveTo` callback, or through `saveTo`'s
  `PdfDocumentSaveCancellationToken` if the developer prefers), and
  last before the rename, with no `await` between that check and
  `staging.rename` (today `out.flush()` and `out.close()` sit between
  the save and the rename, so the last check goes after them).
  Stopped, it gives false, and its `finally` deletes the `.part` as
  now.
- `core/data/report_attached_pdfs.dart`: `insert` takes the build's
  `stopped` and sets a flag of its own when its time limit passes, and
  hands the adapter a check that reads either. It deletes the target
  again when the adapter's future ends, not only at the limit (a rename
  may be in flight as the limit passes): the timeout still answers
  false at the limit, and the clean-up waits for the adapter's future
  without holding the build.
- `core/data/report_build_service.dart`: passes "Stop" in as
  `() => build._stopped`, as step 2 does since S06-23.
- `test/support/pdf_page_fakes.dart`: `FakePdfPages` records `stopped`
  and can hold its insert until it reads true, or write its target
  late. Its header still says "the PDFium adapter's own tests come with
  `pdfrx`", true since S06-15 (QA's round 8 review of the code): its
  tense is fixed while the file is open.
- Tests: `pdf_pages_pdfium_test.dart` (AC1), `report_attached_pdfs_test.dart`
  (AC2), `report_build_service_test.dart` (AC3).
- **A flag can't interrupt PDFium inside one call** (an import, a
  save's chunk; `pdfrx_engine` says the same of its own save token), so
  a slow insert may still run on after "Stop" or the limit; it then
  ends without a file. AC1 tests the places the flag is read; QA reads
  the code for "no `await` between the last check and the rename".
- **No sweep of `report-builds`** (design 6.8 and 9, round 4): a sweep
  leaves the file (the report and up to 50 MB for each PDF) until the
  next build, which may be next year, and has to be sure nothing is
  still writing there. S06-13's readings 3 to 5 (a build killed with
  the app leaves its files in the cache, which Android clears) stay as
  built; a sweep by age would be a story of its own.
- No text, no schema, no package. The time limit is unchanged (the
  render's, S06-11 AC5, 3 minutes).

**Handoff (developer, 2026-12-11)**

Built on `3aa6333`. No text, no schema, no package; no sweep of
`report-builds`; the time limit is unchanged (the render's, 3 minutes).
None of S06-21's four files is touched.

*What changed* (paths under `app/`)

- `lib/core/platform/pdf_pages.dart`: `PdfPages.insert` takes `bool
  Function()? stopped`; `NoPdfPages` takes and ignores it.
  `PdfiumPdfPages.insert` reads it after the rendered file and after each
  attached PDF is opened, in each chunk's write (`saveTo`'s callback
  throws a private `_InsertStopped`, so the save and the insert fail),
  and last after the staging file is flushed and closed, with no `await`
  between that check and `staging.rename(target)`. Stopped, it gives
  false; its `finally` deletes the `.part` as before.
- `lib/core/data/report_attached_pdfs.dart`: `insert` takes `stopped`
  and hands the adapter a check that reads it or its own flag, set when
  `timeLimit` passes. The answer is still false at the limit; the target
  is deleted then and again when the adapter's future ends (however it
  ends), without the caller waiting for it.
- `lib/core/data/report_build_service.dart`: passes `stopped: () =>
  build._stopped` to the insert (and the library comment's step 3 says
  so).
- `test/support/pdf_page_fakes.dart`: `FakePdfPages` records each
  insert's `stopped`, every value it read (`stoppedReads`), when the last
  insert ended (`lastInsertEnded`), and can run until `stopped` reads
  true (`runsUntilStopped`) or write its target late (`writesLateAfter`,
  `writtenLate`); its header's tense is fixed (the PDFium tests are
  `pdf_pages_pdfium_test.dart`). `report_attached_pdfs_test.dart`'s
  `_NeverInserts` gains the parameter (signature only).

*Per criterion*

- AC1 (`pdf_pages_pdfium_test.dart`, group "S06-24 AC1"): with PDFium, a
  rendered report and two attached PDFs (3 and 2 pages), a whole insert
  makes 3 + chunks + 1 reads (here several 64 KiB chunks); for each read
  in turn, a run whose `stopped` turns true there gives false, reads no
  more, and leaves neither the target nor `.part` (nothing else in the
  folder). No `stopped`, or one always false: the same pages, text and
  size. S06-15's AC1, AC2 and AC9 tests and QA's round 8 tests pass
  unchanged. QA reads the code for "no `await` between the last check
  and the rename".
- AC2: `report_attached_pdfs_test.dart`, "S06-24 AC2: a reader whose
  insert writes its target only after the time limit…" (50 ms limit, a
  write at 300 ms: false within the limit; the fake's `stopped` read
  false at its start, true once the limit passed; once it ended no
  `<id>.pages.pdf` is left), and "…the build's "stopped" is handed on…";
  `report_build_service_test.dart`, "S06-24 AC2: …the build is rendered
  again with the PDF listed "Sent separately" (F7)" (a 3 s limit and a
  write at 4 s, with a fast test renderer that leaves the places: the
  build is kept from the second render, with no attached pages; the late
  `<id>.pages.pdf` is gone once the insert ends; the work folder is
  empty). Fails without the flag or without the second deletion.
- AC3: `report_build_service_test.dart`, "S06-24 AC3: "Stop" while the
  attached PDFs' pages are being put in…": a fake insert that runs until
  `stopped` reads true; "Stop" ends it at its next check, the build ends
  `ReportBuildStopped` (the screen's "Stopped. No PDF was saved.", as
  S06-13's tests pin), no file in the work folder or `reports/`, no
  `reports` or report `file_states` row. Times out without the build's
  `stopped` passed on.

*How to verify* (from `app/`): `flutter analyze` (no issues); `dart
format --set-exit-if-changed lib test tool` (0 changed); `flutter test
test/core/platform/ test/core/data/report*_test.dart test/core/report/`
(299 passed, 5 skipped); the committed shards, one at a time: shard 1 of
3, 255 files, 3,844 passed, 4 skipped; shard 2 of 3, 254 files, 3,505
passed, 6 skipped; shard 3 of 3, 254 files, 3,322 passed, 2 skipped (763
files, all passed; the skips are the suite's own).

*Assumed or deferred*

- The check is the `saveTo` callback, not pdfrx's
  `PdfDocumentSaveCancellationToken` (its flag is set, not read from a
  function). So PDFium's encoding to pdfrx's own spool file
  (`Directory.systemTemp`/`pdfrx-save-*`, which pdfrx deletes when the
  save ends) is not interrupted; a stop then is read at the first chunk.
- The tests wait on real time (a few seconds in the build's AC2 test).

*Corrected by the analyst on 2026-12-11* (QA round 11, observations 33
and 34; "Developers' readings from S06-21, S06-24 and S06-25"). The
first bullet's reason is only partly right. In pdfrx_engine 0.10.7,
`PdfDocumentSaveCancellationToken` is a plain class whose
`throwIfCancelled` is called in each block PDFium writes to the spool,
so a subclass that reads `stopped` would end the encoding partway. The
callback runs only once the encoding is done. The callback was one of
the two ways the notes allowed; the token is a later story only if a
phone finds "Stop" slow. And a build can take three time limits, not
two: the render's, the insert's and, when the insert runs out, F7's
second render's, 3 minutes each. Before them come up to 30 s for each
PDF's page count and the photo copies. That is about 9.5 minutes at
worst with one PDF. The per-stage limits stand.

### S06-25 The size before a build counts attached PDFs and image documents (optional)

Status: Done (QA Sprint 6 round 11: AC1 to AC5 pass; the developer's two readings confirmed, observations 35 and 36 for the analyst)
Traces: RPT-1, RPT-2 (section 8), PHO-5, NFR-15; design 6.7 ("Size"), 6.8

(New on 2026-12-11: QA's round 8, observation 24.) Either developer,
after S06-21 and S06-22 are merged or dropped (`report_screen.dart`).
Optional: if it isn't `Done` when the rest is, it moves to the next
release, like S06-22 and S06-23, and doesn't hold v0.6.0. The 20 MB is
advice (NFR-15): it blocks nothing either way, and after a build the
file's real size shows, with the same advice when it is over.

As a landowner attaching scanned PDFs, I want "About N MB" to count
them, so that I know before a build that the PDF may be too large to
e-mail.

**Acceptance criteria**

1. Given PDFs go in (`pdfsGoInProvider` true, S06-15 AC8) and a year
   whose package has 4 photos and two PDFs on this phone whose stored
   sizes are 8,000,000 and 14,000,000 bytes, when the size before a
   build is worked out, then it is 150,000 + 4 × 250,000 + 22,000,000 =
   23,150,000 bytes: "The package" shows "About 23 MB" and "Before you
   build" shows "The PDF will be about 23 MB. Many mail services refuse
   files over 20 MB.". [unit]
2. Given `NoPdfPages` (PDFs don't go in), then the same year's estimate
   leaves the two PDFs out, as built (1,150,000 bytes, "About 1 MB"),
   since they are only listed. [unit]
3. Given PDFs go in, then a PDF adds nothing when its stored size is
   unknown (`size_bytes` null, or a value that isn't a whole number of
   bytes of zero or more), when its stored size is over
   `attachedPdfSizeLimit` (50,000,000 bytes: it is listed, never
   opened, S06-15 AC3), when it isn't on this phone, or when it isn't
   in the package (an entry's document answered `no`, a property's own
   not answered `yes`). [unit]
4. Given image documents in the package on this phone (`ReportDocumentMark
   .page`), then each adds what a photo adds (`photoBytesEstimate`):
   they print as pages, copied as photos are (S06-12 AC6); an image
   document not on this phone adds nothing. [unit]
5. Given the report screen, then "The package"'s "About N MB" and the
   advice's estimate are the same number, from one function both pass
   `pdfsGoIn` to. [widget]

**Notes for the developer**

- **Files:** `core/domain/report/report_inputs.dart` (`ReportDocument`
  gains `sizeBytes`, an `int?`), `core/data/report_service.dart`
  (`readInputs` reads `documents.size_bytes`, tolerantly, D16 and D17:
  anything but a whole number of zero or more reads as null),
  `core/domain/report/report_review.dart` (`estimatedPdfBytes(report,
  pdfsGoIn:)`), `features/reports/package_section.dart` and
  `report_screen.dart` (both pass `ref.watch(pdfsGoInProvider)`).
- A PDF counts when its mark is `sentSeparately` and `isPdfDocument`
  says it is a PDF (S06-15's `attached_pdfs.dart`); a Word, ODT, RTF or
  text file adds nothing (it is listed only).
- The estimate reads no file: the review reads no PDF (design 6.8; page
  counts are read at the build). A PDF that turns out damaged or locked
  is known only then and is counted meanwhile, so the estimate errs
  high, the safe side for advice that warns. A PDF's stored size isn't
  its size in the built file (PDFium copies its pages' objects and
  drops what they don't use), which is why the screen says "About".
- No new text; "About N MB"'s rounding and the advice's texts are as
  built ("Texts and labels"). Nothing stored changes. After a build,
  the list and its advice use the file's real size, unchanged.
- The constants stay one place each: `photoBytesEstimate`,
  `baseBytesEstimate` (`report_review.dart`), `attachedPdfSizeLimit`
  (`attached_pdfs.dart`), `mailSizeLimitBytes` (`report_advice.dart`).

**Handoff (developer, 2026-12-11)**

Built on 2026-12-11, on `e8b4822`. No new text, no package, no schema;
nothing stored changes, and the estimate reads no file.

*What changed* (paths under `app/`)

- `lib/core/domain/report/report_inputs.dart`: `ReportDocument` gains
  `sizeBytes` (`int?`, optional, default null).
- `lib/core/domain/report/report_review.dart`: `estimatedPdfBytes(report,
  {required bool pdfsGoIn})`: the base, `photoBytesEstimate` for each
  photo (as built: every photo of the appendix, a missing one too) and
  for each document marked `page`, and, when `pdfsGoIn`, the stored size
  of each of `attachablePdfs(report)` (S06-15's rule: `sentSeparately`
  and `isPdfDocument`) whose size is known, zero or more and at most
  `attachedPdfSizeLimit`. A PDF not on this phone is `missing`, one not
  in the package isn't in `report.documents`: neither is reached.
- `lib/core/data/report_service.dart`: `readInputs` reads `documents`
  with `selectOnly` and `size_bytes` as stored (`DriftAny`), so a value
  that isn't a whole number no longer fails the whole read (the typed
  row's `int.parse` threw on text and truncated a fraction); the other
  columns are read as before. New `readStoredSizeBytes(Object?)`: an
  `int` of zero or more, or a whole finite `double` of zero or more up
  to 2^53; anything else null. Never throws.
- `lib/features/reports/report_screen.dart`: `_review` watches
  `pdfsGoInProvider` once and passes it to both `estimatedPdfBytes` and
  `reportAdvice`. `lib/features/reports/package_section.dart`:
  `PackageSection` is a `ConsumerWidget` and passes
  `ref.watch(pdfsGoInProvider)` to `estimatedPdfBytes`.

*Tests*

- AC1 to AC4: `test/core/domain/report/report_review_test.dart`, group
  "S06-25": AC1 (23,150,000 bytes, "About 23 MB", and `reportAdvice`
  holds "The PDF will be about 23 MB. …"), AC2 (`pdfsGoIn: false`:
  1,150,000, "About 1 MB", no size advice), AC3 (unknown sizes null, -1,
  -8,000,000 add nothing and 0 adds zero; 50,000,001 adds nothing and
  50,000,000 adds its size; a PDF not on this phone; an entry's PDF
  answered `no`, a property's own answered `yes` and not answered; Word,
  ODT, RTF and text files), AC4 (two images on the phone add
  2 × 250,000 either way; one not on the phone adds nothing). The
  existing S06-8 AC6 test now passes `pdfsGoIn` both ways (no
  documents: the same number).
- AC3, the read: `test/core/data/report_service_test.dart`, group
  "S06-25 AC3": sizes passed on as stored (14,000,000 and 0); null, -1,
  1.5, -2.0, 'abc', '' and a blob read as null with the rest of the
  document read as before (text 'abc' failed the read before); '8000000'
  and 8000000.0, which SQLite stores as the integer, read as 8,000,000;
  `readStoredSizeBytes` on its own.
- AC5: `test/features/reports/report_screen_test.dart`, group "S06-25
  AC5": the AC1 year through the app (4 photos, two PDFs attached with
  8,000,000 and 14,000,000 bytes): with the default PDF reader
  "package-size" reads "About 23 MB" and the advice holds "The PDF will
  be about 23 MB. …"; with `NoPdfPages` "About 1 MB" and no size advice.
- Changed expectation: S06-8 AC6's widget test "its sections, how many
  photos and documents, …" attaches a 1,200,000-byte PDF on the phone
  with PDFs going in, so it now reads "About 4 MB" (3,850,000 bytes),
  not "About 3 MB": the change this story makes.

*Checks*: `flutter analyze` no issues; `dart format --set-exit-if-changed
lib test tool` clean; the affected tests (`test/core/domain/report/`,
`test/core/data/report_*_test.dart`, `test/core/app/report_providers_test.dart`,
`test/features/reports/`) 547 passed. Shards (T4), one at a time: `dart run tool/test_shards.dart --shard 1
--of 3 --run` (255 files) +3,849 ~4; shard 2 of 3 (254 files) +3,513
~6; shard 3 of 3 (254 files) +3,329 ~2; all passed.

*Readings for the analyst*

- Only `readInputs` reads `size_bytes` tolerantly. The app's other
  `documents` reads (`document_repository.dart`,
  `plan_document_repository.dart`) still map the typed row, so text in
  `size_bytes` from a restored or synced row would fail them; the build
  reads its inputs through `readInputs`, so it is covered. A story could
  make those reads tolerant too.
- Photos count as built: every photo of the appendix, a missing one
  (printed as a box with its caption) too; the estimate errs high.

## Carried from Sprint 5

- **S05-29 → S06-18** (optional). Small, plumbing, no shared file.
- **S05-17 is not carried as a story.** Its developer note (2026-12-06)
  found that with D46 accepted (O56), review L3 joins it: the map seam's
  camera insets, who moved the camera, the overview's camera logic
  rewritten (about 80 tests), and the fake surface starting where the
  real one does. That is a refactor of `core/map/surface/` and the
  overview, not an optional story of a few hours, and Sprint 6 touches
  no map file. Design 6.12 puts review L4 (the fit as a pure function)
  with the report's map page (RPT-6, Next), which needs L3 too. So S05-17
  stays `Todo` in `sprint-05.md` and goes with L3 and L4 to the sprint
  that builds the map page ("Out of scope for v0.6.0").
- **D48's story** (one check after a wait on every screen, with a scan)
  is for the sprint that starts sync (O60), not Sprint 6. Sprint 6's
  screens follow D48 by hand (S06-7 AC6, S06-9 AC6, S06-13 AC7).
- **The out of scope rows of v0.5.0** stay where that table puts them;
  the ones a reader of this sprint might expect are repeated below.

## Observations 82 to 89

From `docs/qa/sprint-05-report.md` rounds 17 and 18, numbered as there.
None changes what is stored, a decision or a package.

| # | What | Decision |
| --- | --- | --- |
| 82 | S05-28's handoff swallowed S05-29's heading | No change: QA restored it in round 17 |
| 83 | S05-28's count ("13 more" over a list of 19) and where the list of 30 fixtures for merge on touch lives | "Dates in tests" (Build order) now points to S05-28's handoff for the list and states the count; no code |
| 84 | `RemoveRanch`'s May 1 clock stays UTC, for a reason that isn't needed | No change. The fixture's note may say plainly that UTC is fine the next time `test/support/remove_ranch.dart` is touched; no Sprint 6 story touches it |
| 85 | A test of a stored moment's local date catches a UTC read only where the moment's two dates differ | "Dates in tests" gains the rule (Build order); Sprint 6's date tests follow it |
| 86 | The checker's check 5 didn't check a bar starts at the map's bottom edge | No change: QA fixed it in round 18 |
| 87 | Sideways with no tool, the "More" chip steps aside too | No change: as D47 says; no sideways layout is planned (Q219, O60). A sideways layout, if ever planned, starts here |
| 88 | Four test names in `map_messages_round5_qa_test.dart` still say "the longest message" | Renamed on next touch (merge on touch), or moved to `longestLocationMessage`; no Sprint 6 story touches the file ("Out of scope") |
| 89 | The map's credit lies over the crosshair while a long message shows on a 320 dp phone at the largest text | No change for v0.6.0: the owner's phone check of S05-31 AC9 ("Phone checks carried from Sprint 5") is where it is judged; a story follows only if the owner finds it a problem |

**T3:** none of 82 to 89 has an "(as built)" test.

## QA round 1's observations 1 to 8

From `docs/qa/sprint-06-report.md`, round 1, numbered as there; taken
up by the architect's design pass of 2026-12-08. (Added on 2026-12-08.)

| # | What | Where it goes |
| --- | --- | --- |
| 1 | v0.5.0 calls a v6 backup that holds a built report "damaged or unsafe" | S06-20 (a restore asks "newer version?" first; D56 proposed, Q232), and the release notes' sentence ("Release conditions") |
| 2 | The "not blank once trimmed" CHECKs take other whitespace | No change: the CHECK is a backstop (D8); the domain refuses such a key (`isWellFormedFormKey`, S06-4) and `app_version` comes from the build |
| 3 | `page_count > 0` and `size_bytes > 0` take text and fractions, and `getYear` then throws for the whole year | The sync design pass: a project-wide question for D8 and D16, since no INTEGER column has a `typeof` CHECK ("Out of scope") |
| 4 | `pwd888.certification.date` has a key | Design 7 (Part V): the key stays and the date is left for ink. S06-6 AC10 (the model leaves it blank whatever is stored), S06-8 AC2 (Part V shows the note, not the fields) and AC8 (the page to sign is the page that draws it), S06-9 AC9 (no editor offers it); S06-12's notes (the index's page to sign) |
| 5 | The form file's own names aren't in the design | Recorded in design 6.4 ("The file's names, format 1") and 6.6 (the rules' names and parameters); no story. S06-10 AC14 reads the layout by that table |
| 6 | The CSV's Activity cells are the screens' labels | S06-7 AC8 (the column's own seven values) and D54's amendment (Q232); S06-7 renames QA's "(as built)" test (T3) |
| 7 | Dart's `utf8.decode` drops a leading byte order mark | S06-7's tests compare the file's bytes (AC2 and its notes) |
| 8 | (a) The parser checks field keys for repeats, not part keys. (b) `file_sweep.dart`'s class comment has a line of 99 characters | (a) S06-4 AC7, which changes the parser's key checks anyway. (b) The next story that changes `file_sweep.dart`; no Sprint 6 story plans to ("Out of scope") |

**T3:** observation 6's test is round 1's only "(as built)" test; S06-7
AC8 takes "(as built)" and "observation 6" out of its name.

## QA round 2's defect and observations 9 to 13

From `docs/qa/sprint-06-report.md`, round 2, numbered as there. (Added
on 2026-12-08.)

| # | What | Where it goes |
| --- | --- | --- |
| D06-1 | S06-4 AC7: the parser reads a form file with a part key used twice | Developer 2 fixes it next in `core/catalog/form_file.dart` and drops the `skip` on QA's test; QA retests S06-4 AC7 (S06-4's note "Next") |
| 9 | S06-4's note on "the latest earlier year" differs from AC5 | The note now says what AC5 says, as built; no code |
| 10 | An `item_for` pair whose practice the form lists in one item only is accepted and carried | Q233, closed "No change" by the architect's round 3 (updated on 2026-12-10): accepted, carried, never read; S06-6 AC6 holds the reading, and QA's test loses "(as built)" (S06-4's note) |
| 11 | The CSV's "Logged on site" is "No" with no boundary or one this build can't read | Blank, as "not recorded" is: S06-7 AC9 (the value is set in S06-5's `_workEntry`). The PDF prints "Logged on site" only on site, never "No": S06-12 AC4 |
| 12 | The cover's versions (filtered by plan years) can leave off a version the CSV's "Plan version" names | The cover lists versions by their dates alone: S06-5 AC10, built with S06-7 |
| 13 | `flowForm` lets a trailing empty block that starts a page open one | Q234, closed "Yes" by the architect's round 3 (updated on 2026-12-10): rule 7 comes before rule 2. `layoutForm` already does it (S06-10 AC7, QA's test); `flowForm` follows (S06-17 AC7, built with AC8 at the latest) |

**T3:** of round 2's four "(as built)" tests, S06-7 AC9 deletes
observation 11's and S06-5 AC10 deletes observation 12's; observation
10's and 13's wait for Q233 and Q234. (Updated on 2026-12-10: both are
closed. Observation 10's test, "QA S06-4 AC5 (round 2, as built,
observation 10) …", loses "(as built)" in QA's next round, since Q233
was closed "No change". Observation 13's, "QA S06-17 AC7 (round 2, as
built, observation 13) …", is deleted by the change that makes
`flowForm` follow rule 7, and replaced by a test that holds the rule
(S06-17 AC7); until then it stays, and QA's reports list it.)

## Developer 1's readings from S06-6 and S06-7

From the handoffs of S06-6 and S06-7 (2026-12-08), numbered as there.
None changes what is stored, a decision or a package. (Added on
2026-12-10.)

| Reading | What | Decision |
| --- | --- | --- |
| S06-6, 1 | Part II's "anything under it is checked" reads as an item's own box or a practice on a line of its own; detail boxes don't count | **As built.** Detail boxes copy forward (`carry`), so counting them would check Part II every year from last year's answers, against O64's rule (a box is checked for work logged under the year's plan). An item's own box is checked by the year's work or by hand, so a person who did the work still checks Part II through it. S06-6's notes |
| S06-6, 3 | An `item_for` pair with one candidate changes nothing | **As built,** and now a criterion: S06-6 AC6 (Q233, closed "No change") |
| S06-6, 6 | Accounts carry their county when the property has additional counties **or** its accounts name two or more counties; an account with no county is its number | **As built.** Both are the case design 7 names (accounts in more than one county), and naming the county on each account where the property spans counties tells the district which is which. "Texts and labels" says when |
| S06-6, 8 | Texts the table didn't give: "No activities are checked in Part II. …", "Only 1 activity is …", "1 of 7 activities is met …", the one-photo and one-document forms, "One answer is longer than its blank. …" | **As built,** in "Texts and labels" ("Before you build"). They follow the table's pattern; the owner reviews them with the rest on the phone (O67) |
| S06-6, 9 | The format of "Characters that won't print": each character once, with the first place it is, "; " between, up to five; then ", and n more places" counting every place not named | **As built,** in "Texts and labels". It replaces the table's "and 3 more places after five": counting every unnamed place tells the owner how many places to look at, which the old wording didn't |
| S06-7, 1 | "This year's report couldn't be loaded." for a failure that isn't the form's file | **As built,** in "Texts and labels" |
| S06-7, 2 | A failed share shows "The CSV file couldn't be written." | **Better wording:** "The CSV file couldn't be shared.", the pattern of "The PDF couldn't be shared." The file was written, so "written" is wrong. S06-13 AC11 (it adds the PDF's share failure to `report_screen.dart` anyway); S06-7 doesn't reopen |
| S06-7, 3 | Home's "Annual report" sits under the 3-of-7 card, so it shows only while a plan is in effect for the year shown; Property details' row opens the screen for any property and year | **As built.** A year with no plan in effect has no 3-of-7 to report against, and its report is still reachable from Property details, where the advice says no plan was in effect. The owner judges the placement on the phone with the texts (O67); no question |
| S06-7, 4 | The screen's year choice is its own: it doesn't change Home's year or the route | **As built** |

## QA round 3's observation 14

From `docs/qa/sprint-06-report.md`, round 3 (2026-12-10). No defect in
round 3; D06-1 is fixed.

| # | What | Where it goes |
| --- | --- | --- |
| 14 | S06-10's five font files are byte for byte Debian's `fonts-liberation` 1:2.1.5-3, not shown to be the Liberation 2.1.5 release tarball's (github.com refused the download to the developer and to QA, HTTP 403). AC1 holds as written | The main session and the owner: compare the five files with `liberation-fonts-ttf-2.1.5.tar.gz` before v0.6.0 ships, from a session or machine that can reach github.com; if one differs, replace it with its size and hash (S06-10's handoff says where) |

**T3:** observation 14 has no "(as built)" test. QA renamed observation
10's test (Q233 "No change"); observation 13's stays until S06-17 AC7's
`flowForm` change (design round 3).

## QA round 4's defect and observations 15 to 17

From `docs/qa/sprint-06-report.md`, round 4 (2026-12-10): S06-8 and
S06-11 Done, S06-9 Failed QA.

| # | What | Where it goes |
| --- | --- | --- |
| D06-2 | S06-9 AC2 (major): in the item editor, a line the user didn't touch whose app value is longer than 200 characters (Part I's owners joined, a practice's dates of work, accounts with their counties) shows "Use 200 characters or fewer" on Save, which writes nothing and stays open, though Save would write only the changed fields | The developer: check a line's length only while it holds an answer (`_answers[key] != null` in `item_editor_screen.dart`), drop the `skip` on QA's two "QA S06-9 AC2 (round 4, D06-2) …" tests and delete "QA S06-9 AC1 (round 4, D06-2, as built) …" (`item_editor_screen_qa_test.dart`); QA retests S06-9 |
| 15 | "Start from 2025's answers" (and the menu) names the latest earlier year with any answer, but the copy takes only carried answers: a 2025 with only Part I's phone offers it, copies nothing ("No answers to copy from 2025.") and never reaches 2024's carried answers. As AC4 and S06-4 AC5 say | The analyst: keep (close "No change"), or name the latest earlier year with a carried answer (S06-4's `latestEarlierYear` and S06-9 AC4). **Decided (2026-12-10): changed.** The offer and the menu name the latest earlier year with an answer the copy takes (S06-4 AC5, "The year it takes"; S06-9 AC4). RPT-10 is "start from last year's answers": a button that copies nothing and stays offered is a dead end, and it hides the year that has the answers. The copy names its year ("Copied from 2024"), and the advice counts what hasn't been looked at, so a year passed over is never hidden. One query; built with S06-9's next fix, beside D06-2's (S06-9's notes) |
| 16 | The review runs `layoutForm` on the screen's isolate whenever the year's report changes (`yearFormPagesProvider`) | The developer and the owner's phone runs (S06-11 AC9, S06-13): if it shows as a stall, lay out after a short wait or in an isolate |
| 17 | The layer rules' `directiveUris` reads the first URI of a directive only, so a conditional import's other URIs aren't checked (none in `lib/` today) | The developer, the next time `test/support/import_rules.dart` is touched. **Recorded (2026-12-10), and the fix is cheap:** S06-15 AC4 makes `directiveUris` return each configuration's address too, with a planted test. S06-15 adds the first platform adapter of the sprint, where a conditional import would first appear; if S06-15 slips, the change goes with it |

**T3:** D06-2's "(as built)" test is deleted by its fix; observation
15's, "QA S06-9 AC4 (round 4, as built, observation 15) …"
(`form_review_qa_test.dart`), loses "(as built)" if 15 is closed "No
change" and is deleted if the offer changes. 16 and 17 have none.
(Updated on 2026-12-10: the offer changes, so S06-9's next fix deletes
observation 15's test and replaces it with one that holds AC4's
2025-then-2024 case.)

## QA round 5's observation 18

From `docs/qa/sprint-06-report.md`, round 5 (2026-12-10): S06-9 and
S06-20 Done; S06-8 AC2 and S06-4 AC5, as updated, pass. No defect.

| # | What | Where it goes |
| --- | --- | --- |
| 18 | The box's counter counts the text as typed (AC1: "the user-perceived characters typed") and turns the error's color past the limit, but the length check counts the trimmed text (S06-4 AC2): 2,000 characters and a trailing space read "2,001/2,000" in red with no error under the field, and Save writes the 2,000 characters. Low; Save is right | The analyst: keep (close "No change"), or color the counter by the check (`maxLengthError`) rather than by the count. QA's "QA S06-9 AC1 (round 5, as built, observation 18) …" (`item_editor_screen_qa_test.dart`) loses "(as built)" if "No change", and is deleted by the story that changes the color (T3). **Decided (2026-12-11): "No change".** It takes 2,000 characters and a space or line at the end; Save is right and says nothing wrong; and coloring by the check would show "2,001/2,000" in the plain color, which reads as wrong too. Counting the trimmed text instead would freeze the count while spaces are typed, and AC1 counts the text as typed. "Texts and labels" (the counter's row) records the behavior |

**T3:** observation 18's test, "QA S06-9 AC1 (round 5, as built,
observation 18) …" (`item_editor_screen_qa_test.dart`), loses "(as
built)" in QA's next round. (Added on 2026-12-11.)

## QA round 6's observations 19 and 20

From `docs/qa/sprint-06-report.md`, round 6 (2026-12-11): S06-12 and
S06-13 Done; S06-11 AC6's corrected step 1 passes. No defect.

| # | What | Where it goes |
| --- | --- | --- |
| 19 | The build looks at "Stop" before and after making the photo copies (S06-12's `ReportPhotoCopies.make`, design 6.8 step 2), not during it, and the render's time limit covers the render only. "Stop" tapped while the copies are made shows "Stopped. No PDF was saved." only once every copy is made ("Stop" is off meanwhile); with S06-12 AC7's 60 photos that may take seconds. The outcome is right: no render, no row, the copies deleted. Low | S06-12 AC7's phone check times it (QA's phone steps, step 4). The developer, if it is slow: let `make` stop between pictures. QA's test "QA S06-13 AC2 (round 6): "Stop" while the copies are being made …" holds either way; no "(as built)" test. **Decided (2026-12-11): changed, optional.** S06-23: `make` looks at "Stop" before each picture, so the message comes once the picture in progress is copied. A grayed "Stop" for tens of seconds reads as a hang, and the change is a few lines; but the outcome is already right, so it doesn't hold v0.6.0. The time limit stays the render's (S06-11 AC5), as built: "the build's time limit" in "Gaps and readings of the design", 10, is that one |
| 20 | `BuiltReportsList` watches an `autoDispose` stream and draws nothing until its first value, so each time "Built reports" scrolls back into view, "Build PDF" and "Export CSV" below it jump down by the list's height a frame later (seen in QA's 320 dp, 200% text test). A failed read of the list shows nothing, not even "No PDF built for 2026 yet.". Low | The developer: keep the list's provider alive while the screen is open, or keep the last value while loading; or keep it ("No change"). QA's phone steps, step 3, look for the jump. No "(as built)" test. **Decided (2026-12-11): changed, optional.** S06-22 AC2 (no jump) and AC3 ("The built reports couldn't be loaded."). A button that moves as the user reaches for it lands a tap on a row's "Open" or "Delete" ("Delete" asks first, so nothing is lost), and a list that silently shows nothing on a failed read hides the year's builds, while every other failure on the screen says so. Both are small and share their files with "Open"'s messages (S06-13's reading 2), so one story takes the three. Optional: neither loses data |

## QA round 7's observation 21

From `docs/qa/sprint-06-report.md`, round 7 (2026-12-11): S06-14 and
S06-16 Done; observation 18's test lost "(as built)". No defect.

| # | What | Where it goes |
| --- | --- | --- |
| 21 | "Mark as filed" is on every built report, so two builds of the same year can both read "Filed …". Design 6.8 names the Drive file "2026 Annual Report.pdf" "for the build marked filed, or the latest when none is", which assumes one. Nothing in v0.6.0 reads `filed_on` but the row, so nothing goes wrong today. Low | The analyst, for the sync sprint's story that names the Drive file: a rule for several filed builds (for example the latest filed build, or the latest `filed_on`), or one filed build a year. No "(as built)" test. **Decided (2026-12-11): the sync sprint; v0.6.0 as built.** Several builds of a year may be marked filed: an owner who files a corrected report has filed twice, and each row says when. Nothing in v0.6.0 reads `filed_on` but its row, so the rule belongs to the sync sprint's story that names the Drive file ("Out of scope for v0.6.0"; "Gaps and readings of the design", 24). The analyst's recommendation to that story: the build with the latest `filed_on`, and of builds filed the same day the latest built; with none filed, the latest built (design 6.8's fallback). A rule of one filed build a year would need a write that clears another row's `filed_on`, which D41's one-field toggle doesn't do, for no gain today |

**QA's round 7 review of the code, two notes** (decided on 2026-12-11).
Neither is folded into S06-15 AC9's test change, which is one test file
under `test/core/platform/` and shares no file with either:

- **`filedOnFailedMessage`'s doc comment** (`built_report_texts.dart`)
  still says the text is "Not in 'Texts and labels'" and a question for
  the analyst; since 2026-12-11 it is in both. **Left for the next
  story that changes `built_report_texts.dart`** ("Out of scope for
  v0.6.0"). S06-22 lists that file and is being built now, so a second
  hand on it would only make a merge conflict; a doc comment changes no
  behavior.
- **`readFiledOn`** (`report_repository.dart`) repeats `parseIsoDate`
  (`core/catalog/data_file_checks.dart`) by a round trip through
  `DateOnlyConverter`. **No change:** both agree (QA), `readFiledOn`
  reads a stored column through the column's own converter and never
  throws (D16, D17), and `parseIsoDate` is the catalog's reader of data
  files; calling it from a repository would tie the data layer to the
  catalog's helper for no change in behavior.

## QA round 8's observations 22 to 25

From `docs/qa/sprint-06-report.md`, round 8 (2026-12-11): S06-15 and
S06-18 Done; S06-17 AC7's `flowForm` sentence passes (S06-17 stays Done
except AC8). No defect.

| # | What | Where it goes |
| --- | --- | --- |
| 22 | **A build with attached PDFs says "PDFium" as its producer** (the handoff's reading 4). PDFium's save writes `/Producer (PDFium)` (pdfinfo: Creator "Wildlife Plan Tracker 0.6.0", Producer "PDFium"); title, creator, subject, creation date and the catalog are kept. As written, S06-11 AC6 ("Given a built PDF, then its properties are design 6.8's") with "Texts and labels" (creator and producer "Wildlife Plan Tracker 0.6.0") and AC6's UTF-16 bullet does not hold for such a file: it is broken for builds with attached PDFs only. Nothing private leaks; the creator still names the app and its version. Medium (it decides whether a written AC is met at release). Pinned by "S06-15 (as built, observation 22; the handoff's reading 4) …" in `pdf_pages_pdfium_test.dart` | **Closed, no change** (design 6.8, round 4): accepted, with S06-11 AC6, "Texts and labels" and S06-15 AC9 saying so. The test is renamed "S06-15 AC9 (observation 22): …" and gains AC9's expectations (S06-15's notes, "AC9, the test change"). (Decided on 2026-12-11; the options were (a) accept it, or (b) append an update that rewrites `/Info` after PDFium's save. Round 4 chose (a): the fix puts hand-written file structure on the file the owner signs, for a field nobody reads, and the readers at hand can't tell a right tail from a wrong one) |
| 23 | **PDFium reads words up to 0.495 pt left of where pdftotext does** (the handoff's reading 5, confirmed). On the blank form, PDFium's word start less pdftotext's is between -0.495 and +0.000 pt for all 1,366 words (1,072 negative, 135 zero, 159 under 0.0001). So the read-back test's 0.75 pt word limit is effectively asymmetric where PDFium reads short: a word drawn up to about 1.2 pt right of its place could pass there, and one drawn 0.26 pt left fail. QA's probes (a mid-line word moved 0.8 pt right; a label 0.6 pt; a baseline 0.3 pt; one word changed) were all caught. Low | No change needed. When the layout changes, QA runs `tool/forms/read_back.py` (pdftotext) beside the test as a cross-check. No "(as built)" test. **Closed, no change** (2026-12-11), as QA proposes: the test's limits stay, and QA's cross-check with `read_back.py` goes with every story that changes the form's `layout` (the next is S06-17 AC8, when Q226's PDF arrives) |
| 24 | **"About N MB" and the 20 MB advice before a build leave out attached PDFs**, which now go in at up to 50 MB each (design 6.8: the estimate counts photos only; the review reads no PDF). After the build the real size shows and the advice is right. `documents.size_bytes` (nullable) holds most PDFs' sizes. Low | The analyst: whether the estimate adds the stored size of each PDF on this phone (a pure change in `report_review.dart` with `ReportDocument` gaining the size), or stays as designed. No "(as built)" test. **Decided (2026-12-11): changed, optional.** S06-25: with PDFs going in, the estimate adds each PDF's stored size (none for an unknown size, one over 50 MB, or one not on this phone), and each image document counts as a photo does, since those print as pages too and are also left out as built. Each attached PDF can now add up to 50 MB, so "About 1 MB" may stand for a file of 40, and the number on screen should be honest; the change is pure and small. It doesn't hold v0.6.0: the 20 MB is advice (NFR-15), which blocks nothing either way, and after the build the real size shows with the same advice |
| 25 | **A PDFium insert that passes the time limit keeps running.** `ReportAttachedPdfs.insert` gives false at the render's time limit (3 min) and the build renders again "Sent separately", but `PdfiumPdfPages.insert` can't be stopped and may later write `<id>.pages.pdf.part` and rename it to `<id>.pages.pdf` in the cache's `report-builds` folder, after the build's cleanup; nothing sweeps that folder. Only a PDF that takes PDFium over 3 minutes does it. Low | The analyst, for a later story: sweep `report-builds` when a build starts (no build runs at once with another), or have the adapter check a stop flag before the rename. No "(as built)" test. **Decided (2026-12-11): changed, optional, a stop flag, not a sweep** (design 6.8 and 9, round 4). S06-24: `PdfPages.insert` takes a `stopped` check, which the PDFium adapter reads after each file is opened, in each chunk's write and last before the rename; `ReportAttachedPdfs.insert` sets it at the time limit and deletes the target when the adapter's future ends; the build passes "Stop" in too. The flag ends the work and leaves no file, where a sweep leaves it until the next build and must be sure nothing still writes there. It doesn't hold v0.6.0: as built, the rare case leaves a file in the cache, never a wrong report or a row |

## QA round 9's observations 26 to 28

From `docs/qa/sprint-06-report.md`, round 9 (2026-12-11): S06-22 and
S06-23 Done. No defect.

| # | What | Where it goes |
| --- | --- | --- |
| 26 | **A store that throws reads differently on two screens.** On the report screen `BuiltReportFiles.open` answers `failed` ("This file couldn't be opened.") when the file store itself throws (the app's folder can't be found); the documents section's `openDocumentItem` treats the same throw as "This file is no longer on this phone.". Each fits its AC (S06-22 AC1's "any other failure"); S06-22's reading 3 holds for the opener's answers, not this case. Rare. Low | No change suggested. No "(as built)" test. **Decided (2026-12-11): "No change".** When the store itself throws, the file may still be there. "This file couldn't be opened." is true either way, where "no longer on this phone" may not be. The documents section's older reading (S02-10's) belongs to no Sprint 6 story, and changing it would change three screens for a case that happens only when `LocalFileStore` can't find the app's documents folder. "Texts and labels" ("Open" fails) records the difference |
| 27 | **Tests that fail a provider's read with an `Error` can't see Riverpod's retry.** Riverpod 3's default retry passes over `Error`s, so with S06-22's `retry: noRetry` taken out the developer's AC3 tests (a `StateError`) still pass. Drift's failures are exceptions (`SqliteException`), which it retries. QA's "QA S06-22 AC3 (round 9) …" (`report_providers_test.dart`) fails the read with an exception and pins the one read. Low | The developers: fail watched rows with an `Exception` in future tests. No "(as built)" test. **Decided (2026-12-11): no code change; a test rule for later sprints.** S06-22's one read is pinned by QA's test, which fails the read with an exception. The rule goes into the next sprint's backlog beside the test rules ("Out of scope for v0.6.0") |
| 28 | **"Texts and labels" still reads "As built (S06-13) …" for S06-22's two rows** ("The list of built reports can't be read": "As built (S06-13) it shows nothing"; "Open" fails: "As built (S06-13) every failure shows the last; S06-22 splits them"). Both are history now that S06-22 is Done. Low | The analyst, a tidy at the release. **Done (2026-12-11, the last backlog pass).** Both rows now state v0.6.0's behavior, and every other row of "Texts and labels" was read for wording that said "as built … until" an optional story, or "with S06-NN (optional)", or "the next fix". Those rows were rewritten too, each dated: Part I's link, "The package", the counter, the offer, the documents' and characters' advice, "Over 20 MB", "Stop", the time limit, the CSV's share, and the pictures and documents not on the phone |

**T3:** none of 26 to 28 has an "(as built)" test. (Added on
2026-12-11.)

## QA round 10's observations 29 to 32

From `docs/qa/sprint-06-report.md`, round 10 (2026-12-11): S06-21 Done.
No defect.

| # | What | Where it goes |
| --- | --- | --- |
| 29 | **The footers' `repeat: true` isn't what keeps them out.** In `_ReportLayouter.run`, `assert(_pending.isEmpty, …)` comes before the footers' `_p(report.cover.propertyName, …, repeat: true)`, and nothing takes what that call records. With `repeat: false` every test passes and the places are the same (QA's probe J). Harmless today; the flag only states the intent. Low | The developers, the next time `report_layout.dart` is touched: move the assert after the footers' `_p`, so a record nothing takes is caught there too. No "(as built)" test. **Decided (2026-12-11): a later tidy; no change for v0.6.0.** Today the flag only states the intent, and every place is right (QA's probe J). The next story that changes `report_layout.dart` moves the assert ("Out of scope for v0.6.0") |
| 30 | **The cover's other repeats of Part I count; the property's name doesn't.** The owners' names, the counties and the accounts print in Part I and again on the cover, and each adds a "Cover and contents" place beside its Part I place; only the property's name counts once (AC2 says so for the name alone). The advice names each character once, so this only adds 1 to "and n more places". AC3 holds either way (every "?" is counted). Low | The analyst: keep ("No change"; AC2 as written), or treat the cover's repeats of Part I's other answers as the name is. No "(as built)" test. **Decided (2026-12-11): "No change"; S06-21 AC2 says so.** The owners' names, the counties and the accounts on the cover are places where the PDF prints "?", and AC3 holds the advice to every such place. The name is the one exception, because it repeats in every page's footer and in the cover's title, where counting would swamp the count. Treating the other repeats as the name is treated would need each cover fact compared with its Part I text. They can differ: the cover always names an account's county, and a Part I answer can be typed over. All that would save is 1 in "and n more places", since the advice already names each character once. S06-21 AC2 gains a sentence saying so, and names the cover's "Property" fact, which repeats the name too (updated on 2026-12-11). No test changes: S06-21 AC3's test already holds every cover place but the name's two |
| 31 | **While the form's pages aren't known, a character in the property's name is named nowhere.** The cover's repeats add no place while Part I prints the name (reading 1), and the screen adds the form's places only once `yearFormPagesProvider` has a value: while it is worked out, or if it fails, the advice leaves the name's character out. The build lays out the same form, so a form that fails fails the build too. Momentary on the screen. Low | No change suggested. No "(as built)" test. **Decided (2026-12-11): "No change",** as QA suggests. The gap lasts only until `yearFormPagesProvider` has a value. A form that fails to lay out fails the build too, so no PDF prints that "?" unless the advice has named it |
| 32 | **The screen's isolate now does two passes when the report changes.** S06-21's places (reading 4: 146 to 173 ms on QA's host for the worst case; the developer's 106 to 400 ms) run beside observation 16's `layoutForm`, on each change of the report while the report screen is in the navigation stack. AC5 (1 second in CI; no page laid out) holds. Low | Observation 16's phone run (the owner's phone steps, round 10's step 2): if the two show as a stall, both move off the screen's isolate together. No "(as built)" test. **Decided (2026-12-11): no change for v0.6.0; the phone run decides.** AC5 holds, and only a phone can show whether the two passes stall. If round 10's step 2 shows a stall, a story in the next sprint moves both off the screen's isolate together ("Out of scope for v0.6.0") |

**T3:** none of 29 to 32 has an "(as built)" test. (Added on
2026-12-11.)

## QA round 11's observations 33 to 36

From `docs/qa/sprint-06-report.md`, round 11 (2026-12-11): S06-15 (AC9),
S06-24 and S06-25 Done. No defect.

| # | What | Where it goes |
| --- | --- | --- |
| 33 | **S06-24's reading 1: pdfrx's save token could stop PDFium's own encoding, and the callback can't.** The developer read "Stop" in `saveTo`'s callback, which S06-24's notes allow. In pdfrx_engine 0.10.7 that callback is called only once PDFium has written the whole file to pdfrx's spool (`pdf_document_save.dart`: "Native PDFium finishes encoding before invoking this callback"). The token, though, is checked in each block PDFium writes to the spool (`pdfium_file_write.dart`, `writeAndSignal`), so it would end the encoding partway. The reading's reason ("its flag is set, not read from a function") is only partly right: `PdfDocumentSaveCancellationToken` is a plain class, and a subclass whose `throwIfCancelled` reads `stopped` would work, since 0.10.7 calls `throwIfCancelled`. Either way no file is left, because pdfrx deletes its `pdfrx-save-*` folder when the save ends. All that changes is how soon "Stop" or the limit takes effect while a large PDF is encoded. Low | The analyst: no change for v0.6.0. If the owner's phone step (S06-24's "Stop" during a large PDF's pages) is slow, a later story can add the token. No "(as built)" test. **Decided (2026-12-11): the reading is corrected; no change for v0.6.0; the token is a later story only if the phone step is slow.** The correction is in "Developers' readings from S06-21, S06-24 and S06-25" (S06-24, 1) and S06-24's handoff. The callback was one of the two ways S06-24's notes allowed, so AC1 holds. Nothing is left on the phone either way, and the owner can leave at any time. So the token is worth its reliance on pdfrx's internals only if round 11's step 2 shows "Stop" taking much longer than a few seconds on a large PDF. The story's outline is in "Out of scope for v0.6.0" |
| 34 | **S06-24's reading 2: a build can take three time limits, not two.** First the render (3 min), then the insert (its own 3 min). If the insert runs out of time, F7 renders the file again with a 3-minute limit of its own (`_render` calls itself with the job without attached pages, and `RenderRun.start` gets `timeLimit` again). Before these come the page counts (30 s for each PDF, `attachedPdfReadLimit`) and the photo copies. With one PDF that is about 9.5 minutes at worst. This fits S06-24, whose notes say the limit is unchanged, and S06-13 AC2. Since S06-24, "Stop" ends every stage promptly, so nobody has to sit out the limits. Low | The analyst: correct the reading to three limits, and decide whether a build-wide deadline is wanted (a later story) or the per-stage limits stand. No "(as built)" test. **Decided (2026-12-11): the reading is corrected, and the per-stage limits stand; no build-wide deadline, no story.** The correction is in "Developers' readings from S06-21, S06-24 and S06-25" (S06-24, 2), S06-24's handoff and "Gaps and readings of the design", 10: three 3-minute limits, the render's, the insert's and F7's second render's, after up to 30 s for each PDF's page count and the photo copies, which no limit bounds. That is about 9.5 minutes at worst with one PDF. Each limit is there to end a stage that hangs, not to set how long the owner waits. Since S06-23 and S06-24, "Stop" ends every stage at its next check, and leaving asks first (D43). A deadline across the stages would stop a slow build that is still making progress on an older phone, save nothing, and need its own text and a time chosen before any device check. The constants are corrected after the device checks (S06-11 AC9, S06-12 AC7) |
| 35 | **S06-25's reading 1, confirmed: the app's other reads of `documents` fail on a text `size_bytes`.** QA checked it with a temporary test, since deleted. `DocumentRepository.getById` on a row whose `size_bytes` is 'abc' throws `FormatException` ("Invalid radix-10 number"), and on 1.5 it reads 1. `watchForProperty`, `withoutContentHash`, `allIncludingDeleted` and `PlanDocumentRepository.documentsFor` map the same typed row. The column has no CHECK, and `PRAGMA integrity_check` doesn't check types, so a restored backup (or, later, sync) can bring such a value in; the app itself only writes whole numbers. The report reads through `readInputs`, which now reads it tolerantly. A side note: `readStoredSizeBytes`'s whole-`double` branch can't be reached through SQLite, because INTEGER affinity stores every whole REAL within 64 bits as an INTEGER. What stays REAL is a fraction, an infinity or a number past 2^63, and those read as null anyway. Harmless. Low | The analyst: whether a later story makes those reads tolerant too (D16, D17), or a restore checks the column. No "(as built)" test. **Decided (2026-12-11): a later story; no release-notes sentence.** Every read of `documents` will map `size_bytes` through one tolerant reader, as `readInputs` does, so a stray value reads as an unknown size (D16, D17). Whether a restore or a merge also refuses or cleans such values is the sync design pass's project-wide question on INTEGER columns (observation 3), so the two go together. That comes before the sync sprint's first merge of rows, and before v1.0 at the latest (O15) ("Out of scope for v0.6.0", with the methods, what fails and the tests). It doesn't hold v0.6.0. No app version writes anything but a whole number there, so such a value takes a hand-edited backup or, later, another writer. Then the documents' screens can't read the row, and the start-up sweep and hash backfill do nothing (both are guarded, and the sweep reads the rows before it deletes anything), but no data is lost and the report still builds. For the same reason the release notes say nothing: no file the app writes holds such a value, and a sentence would give the reader nothing to do. QA's side note (the whole-`double` branch SQLite never reaches) is harmless: no change |
| 36 | **S06-25's reading 2: a photo not on this phone still adds 250,000 bytes, while an image document not on this phone adds nothing** (AC4). For each missing photo the estimate errs high by 250 KB, which is the safe side for advice that warns. The two rules differ only because AC4 says so for documents, while S06-8's estimate counted every photo. Low | The analyst: whether a missing photo should add nothing too (one line in `estimatedPdfBytes`, plus S06-8 AC6's wording), or it stays as it is. No "(as built)" test. **Decided (2026-12-11): a later change; v0.6.0 as built.** A missing photo prints as a box with its caption, with no picture, so it should add nothing, as a missing image document doesn't. One rule is easier to explain than two. It doesn't hold v0.6.0: the estimate errs high, the safe side for advice that warns, and the real size shows after the build. Photos missing from this phone are rare until sync, and then common, so the change goes with the per-photo constant's correction after S06-12 AC7's device check, and in the sync sprint at the latest ("Out of scope for v0.6.0"). "Texts and labels" ("The package") records v0.6.0's rule |

**T3:** none of 33 to 36 has an "(as built)" test; 45 remain, all Sprint
5's (QA round 11). (Added on 2026-12-11.)

## Developers' readings from S06-21, S06-24 and S06-25

From the handoffs of 2026-12-11, with QA's view. S06-21's are numbered
as its handoff numbers them and were checked in QA's round 10. S06-24's
are numbered as QA's round 11 numbers them: its handoff's "Assumed or
deferred" holds 1 and 3, and QA's round 11 records 2 and 4 as the
developer's too. S06-25's are numbered as its handoff numbers them
("Readings for the analyst") and were checked in QA's round 11. None
changes what is stored, a text, a decision or a package, and none needs
the owner. (Added on 2026-12-11, the last backlog pass.)

| Reading | What | Decision |
| --- | --- | --- |
| S06-21, 1 | The property's name adds no place while Part I prints the same name: the cover's title, its "Property" fact and the footers print it in Part I's face. When Part I's tract name is typed over, the cover's name is a "Cover and contents" place | **Accepted** (QA round 10: fits AC2 word for word, and AC3, since each "?" there is a "?" in Part I, which the form's places name). The cover's other repeats of Part I are observation 30 and the name's place while the form's pages aren't known is observation 31, both "No change". S06-21 AC2 now names the "Property" fact and the cover's other repeats (observation 30) |
| S06-21, 2 | A practice's description counts each place it prints (the summary, its group's heading, each entry's line, a document's entry line), so one emoji there may give a long "and n more places" | **Accepted** (QA round 10: fits AC3 and "Texts and labels"). Places are distinct (character, place) pairs, and the advice names the character once, at its first place |
| S06-21, 3 | "Work by activity"'s headings before any entry take the group's first entry's date; the section's own title is the app's words | **Accepted** (QA round 10). The heading is on that entry's page, and its place merges with the entry's in the advice. "Texts and labels" ("Characters that won't print") says so |
| S06-21, 4 | The screen works the places out on its isolate when the report changes, about 0.1 to 0.4 s for the worst case | **Accepted** (QA round 10: fits AC5, 146 to 173 ms on QA's host, no page laid out). Beside observation 16's layout this is observation 32, judged on the owner's phone run (round 10, step 2). A stall moves both off the isolate ("Out of scope for v0.6.0") |
| S06-24, 1 | The stop is read in `saveTo`'s callback, not through pdfrx's `PdfDocumentSaveCancellationToken` ("its flag is set, not read from a function"), so PDFium's encoding to pdfrx's spool isn't interrupted, and a stop then is read at the first chunk | **Accepted, its reason corrected** (QA round 11, observation 33). S06-24's notes allowed either way, so AC1 holds. But in pdfrx_engine 0.10.7 the token isn't only a flag that is set. It is a plain class, and 0.10.7 calls its `throwIfCancelled` in each block PDFium writes to the spool (`pdfium_file_write.dart`, `writeAndSignal`), so a subclass that reads `stopped` would end the encoding partway. The callback runs only once the encoding is done. Either way no file is left: pdfrx deletes its `pdfrx-save-*` folder when the save ends. Only how soon "Stop" or the limit takes effect during a large PDF's encoding differs. The token is a later story only if the owner's phone step finds it slow ("Out of scope for v0.6.0") |
| S06-24, 2 | The insert has its own 3-minute limit after the render's, so a build can take about two limits | **Corrected** (QA round 11, observation 34): three limits, not two. They are the render's (3 min), the insert's (3 min) and, when the insert runs out, F7's second render's (3 min: `_render` calls itself with the job without attached pages, and `RenderRun.start` takes `timeLimit` again). Before them come each PDF's page count (up to 30 s each, `attachedPdfReadLimit`) and the photo copies, which no limit bounds. That is about 9.5 minutes at worst with one PDF. It is as S06-24's notes say (the limit unchanged) and as S06-13 AC2 allows. The per-stage limits stand; no build-wide deadline (observation 34). "Gaps and readings of the design", 10, and "Texts and labels" (the time limit's message) say so |
| S06-24, 3 | The tests wait on real time, about 4 s in the build's AC2 test | **Accepted** (QA round 11). The limit has to cover a real render isolate, so a 3 s limit with a write at 4 s is reasonable. The three files ran in about 20 s, and the render started in time in every run, shard 3 included |
| S06-24, 4 | AC2's build test proves "Sent separately" through a fake renderer's marker | **Accepted** (QA round 11). The marker shows that the kept file came from the job without attached pages. That this job lists the PDFs "Sent separately" is S06-15's F7 test, with the real renderer, on the same branch of `_render` |
| S06-25, 1 | `document_repository.dart` and `plan_document_repository.dart` still read `size_bytes` typed, so text there fails them | **Confirmed** (QA round 11, observation 35): a later story, with the sync design pass's question on INTEGER columns. No release-notes sentence ("Out of scope for v0.6.0"; "For the release notes") |
| S06-25, 2 | A photo counts in the estimate even when it isn't on this phone, so the estimate errs high | **Confirmed** (QA round 11, observation 36): as built for v0.6.0. A missing photo adding nothing is a later change ("Out of scope for v0.6.0") |

## Developers' readings from S06-8, S06-9, S06-11, S06-12 and S06-20

From the handoffs of 2026-12-10, numbered as there, with QA's round 4
view where it gave one. None changes what is stored, a decision or a
package, and none needs the owner: each text is the analyst's under O67
(reviewed on the phone before v0.6.0 ships), or the design's. (Added on
2026-12-10.)

| Reading | What | Decision |
| --- | --- | --- |
| S06-8, 1 | Texts the table didn't give: "1 photo, 1 document", "0 photos, 0 documents"; "About 1 MB" under 1.5 MB; the practice's description above "Take it out" | **As built,** in "Texts and labels". They follow the table's patterns; the description is what tells two practices in one item apart |
| S06-8, 2 | No source line for the year and Part V's attachments (`FormValueSource.report`) | **As built: no sixth source.** The year is the screen's own year choice, and the attachments line repeats "The package"'s counts on the same screen; a line for either says nothing the screen doesn't. When the user answers either, "You wrote this" shows as for any answer. "Texts and labels" says so |
| S06-8, 3 | Which items open: work, an answer, any value the log or the map gives (so an activity-wide "Additional Information" opens with the activity's work), or a practice that may belong there | **As built:** a value from the log or the map is the year's work (AC2), and a candidate needs the user's choice |
| S06-8, 4 | "Edit in Property details" on all nine Part I lines, the year's included; Part II's reading under its label, not beside it | **Corrected for the year:** the year isn't in Property details, so its line has no link (S06-8 AC2, as updated; S06-9's next fix). The other eight keep it. **The reading under the label: as built,** what "beside" means at 320 dp and 200% text (AC9) |
| S06-8, 5 | A practice that may belong in several items, on its own line, isn't labeled "Not on TPWD's list for this activity" | **As built:** it is on TPWD's list, in more than one item; its candidates say "may belong here" (AC4) |
| S06-8, 6 | The page to sign shows once the fonts are loaded; a form file without `layout` shows none | **As built** |
| S06-8, 7 | "Export CSV" at the end, below "The package"; a SnackBar covers it for four seconds | **As built** (design 6.1's order; S06-13 puts "Build PDF" beside it) |
| S06-9, 1 | Any touch makes an answer (a box checked and cleared writes `no`; a line typed back to the app's value writes it); only "Use the app's value" goes back to null | **As built.** The saved field then says "You wrote this", so the user sees that it no longer follows the log, and "Use the app's value" undoes it. Comparing with the app's value instead would make a typed answer vanish whenever the log happened to agree |
| S06-9, 2 | "Save"; Flutter's counter "12/2000"; the load failure reuses the report screen's texts | **"Save" and the load texts as built,** in "Texts and labels". **The counter: better wording,** "12/2,000", as the field's own error writes the limit ("Use 2,000 characters or fewer"); S06-9 AC1, its next fix |
| S06-9, 3 | A failed copy, "Keep", "Put it here" or "Take it out" shows "The answers couldn't be saved." | **As built,** in "Texts and labels": each is a write of answers |
| S06-9, 4 | The menu offers "Copy answers from 2025" whenever an earlier year has answers, while the offer shows too | **As built,** with observation 15's year: both name the latest earlier year with an answer to copy, and both are one call |
| S06-9, 5 | D48 shown with a navigation that replaces the app; the `FormSession` change covers every form | **As built** (QA's round 4 held the other forms) |
| S06-11, 1 | A U+FE0E is kept after a kept character when dropping it would make that character an emoji, so run twice gives the same text | **Corrected** (S06-11 AC6, step 1): a cluster that (a) or (b) takes goes whole, U+FE0E or not. O71 asks for no emoji in the title; most such code points (the deer among them) have no text form in Unicode's variation sequences, so a viewer shows them as emoji anyway; and the rule becomes idempotent by construction. Developer 2's next commit (S06-11's notes, "Next") |
| S06-11, 2 and 3 | Marks with nothing before them go; the subset tag follows the characters drawn | **As built** (QA agrees) |
| S06-12, 1 | The summary uses Home's words | **As built,** in "Texts and labels" (Existing): one set of words for the same facts on Home and in the PDF |
| S06-12, 2 | The cover: "No plan in effect" for the plan version; no row for a missing majority county or total acres; accounts always with their county | **As built,** in "Texts and labels". A row with nothing in it says nothing, and the advice already names what Part I lacks. The cover has a row for each account, so its county costs nothing and tells the district which is which |
| S06-12, 3 | The documents list's format; a document not on this phone has no mark | **The format as built,** in "Texts and labels". **The missing document: better wording,** " · Not on the phone that built the report" (the missing photo's sense): otherwise a reader can't tell a document left out from one printed later. S06-12 AC6, its next fix |
| S06-12, 4 | A photo's details line, "Feb 4, 2026 · 30.75102, -98.67541 · Taken in the app" | **As built,** in "Texts and labels"; a part with no value is left out with its separator |
| S06-12, 5 | Empty frames, no words: a photo or image document whose copy can't be made, a thumbnail of a photo not on the phone | **Thumbnails: as built** (a fifth of a row; the advice and the appendix say the rest). **A photo or an image document: better wording,** "This photo couldn't be added to the report." / "This image couldn't be added to the report." in its frame, since it was on the phone and the missing photo's sentence would be wrong. S06-12 AC5 and AC6, its next fix |
| S06-12, 6 | The worst case uses 50 owners and 50 accounts | **As built:** the app sets no limit; 50 is far past any real property |
| S06-12, 7 | Characters the fonts lack in the evidence sections print "?", but the advice lists the form's only | **Yes, list them too** (design 6.7, "Characters", doesn't limit the advice to the form): S06-21, new and optional |
| S06-12, 8 | The footer and the cover print the property's name as the pages do ("?" for an emoji), not as O71's title does | **As built.** O71 is about the PDF's properties and keeps the pages as typed; the cover and footers are pages. The advice names the character at Part I's tract name already. The owner sees it in the phone review (O67); a change would be one call to `propertyText` in two places |
| S06-12, 9 | The thumbnail's quality is 75, as the 1,280 px copy's | **As built:** S06-12 AC5 now says both |
| S06-12, 10 and 11 | `estimatedPdfBytes`' 250 KB a photo; `pdf` checks `maxPages` in debug builds only | **As built.** S06-12 AC7's device check sets the per-photo size ("Gaps and readings of the design", 10); in a release build the render's time limit (S06-11 AC5) is the backstop |
| S06-20, 1 | AC2 says an entry over the size limit is refused "as before (`damaged`)", but before it was `tooLarge`, as built | **The criterion's wording is fixed** (S06-20 AC2): `tooLarge` for an entry or the total over the limit. No code change |
| S06-20, 2 to 5 | A manifest of this format that doesn't parse is `damaged` even when it claims a newer schema; the database's own version check unchanged; AC4's pin in the service's test; no new text | **As built:** the `format` says which parser reads the manifest (D13), so only a higher `format` makes an unreadable manifest newer |

## Developers' readings from S06-13 to S06-16

From the handoffs of S06-13 (2026-12-10), S06-14, S06-15 and S06-16
(2026-12-10 and 2026-12-11), numbered as there, with QA's round 6 view
where it gave one. None changes what is stored, a decision or a
package, and none needs the owner: each text is the analyst's under O67
(reviewed on the phone before v0.6.0 ships), or an existing one. (Added
on 2026-12-11.)

| Reading | What | Decision |
| --- | --- | --- |
| S06-13, 1 | "The PDF couldn't be deleted." for a refused or failed delete | **As built,** in "Texts and labels": the pattern of "The entry couldn't be deleted." (QA agrees) |
| S06-13, 2 | "Open" shows "This file couldn't be opened." for every failure; the documents section has its own texts for a file not on this phone and for no app. Also "1 page" | **Better wording:** the documents section's three, by what failed: "This file is no longer on this phone.", "No app on this phone can open PDF files. Install one from the Play Store and try again." and "This file couldn't be opened." The same failure should read the same on every screen, and only the specific text tells the user what to do (install a PDF app). S06-22 AC1 (optional), with observation 20's fix in the same files. **"1 page": as built,** never shown (every report prints nine form pages) |
| S06-13, 3 to 5 | The sections recorded are `layoutReport`'s index; the move into the store is a copy; a build killed with the app leaves its copies' folder and temporary file in the cache | **As built** (QA agrees): neither is in the store or a backup, and Android clears the cache |
| S06-13, 6 and 7 | "Stop" while the rows are written is too late; "Stop and leave" shows no message; a notification's route pushed over the screen asks nothing | **As built:** AC1 (the rows aren't stopped half-way), D43 and D48 (QA's late-end tests) |
| S06-14, 1 | "The filing date couldn't be saved." for a refused or failed write of "Mark as filed" or "Not filed" | **As built,** in "Texts and labels" and S06-14 AC1 |
| S06-14, 2 | The picker's first day is the build's local date (today, if the phone's clock is behind it); the AC named only "no future day" | **As built, now in S06-14 AC1:** a report can't be filed before it was built, and a picker that offers such a day invites a slip of the thumb. It is the picker's range, not a validation: the repository refuses only a future day |
| S06-14, 3 to 5 | "Not filed" writes at once; the repository also refuses a future day; no surface for S04-43's list | **As built:** a toggle names its one field (D41); a future work date is a data validation (NFR-15); Flutter's date picker keeps its dialog in a `SafeArea` |
| S06-15, 1 | The attached PDFs' pages follow the documents list and the image documents' pages, in the list's order | **As built** (design 6.7's order: the list names the file, the pages follow unchanged) |
| S06-15, 2 | The review's advice still counts PDFs among the documents that "can't be put into the PDF" | **Changed, with S06-15's finish:** once the PDFium reader is `pdfPagesProvider`'s, the advice counts only Word, ODT, RTF and text files (S06-15 AC8, new). With `NoPdfPages` it stays as built, so the advice and the build agree whether S06-15 ships or slips. A PDF that turns out unreadable is known only at the build and is listed "Sent separately" in the PDF; "Texts and labels" says so |
| S06-15, 3 | A failed insert renders the file a second time, so such a build takes about twice as long | **As built** (F7: the build goes on); within the render's time limit each time |
| S06-16, 1 | AC2's "both references resolve in `references.json`" can't hold: a practice's references are its own pairs | **The criterion is reworded, as built** (S06-16 AC2): the references pass the catalog's checks, and every new address answers (`check_links.dart`, recorded). "In `references.json`" was the analyst's slip; nothing was meant to point there, and no code changes |
| S06-16, 2 | Built before S06-17 is `Done` | **Accepted:** it changes two `catalogKeys` lines in `parts`; S06-17 AC8 changes only `layout` |
| S06-16, 3 | Fence modification is described only in the Trans-Pecos edition; the catalog puts it under habitat control | **As built:** PWD-885 and PWD-888 put it there, and the form's item is `habitat.fence_modification` |
| S06-16, 4 | The catalog's `source` is unchanged, so About still says "Retrieved Nov 30, 2026" | **As built:** `source` is the catalog's source as a whole; `practices-review.md` dates the two additions (Dec 10, 2026). Changing About's row would need S03-32 AC4's words, for no gain to the owner |
| S06-16, 5 and 6 | The two show last in their activity's list; a plan that has either in its own words keeps it, on a line of its own, until the user picks the catalog's practice | **As built:** appending leaves every version 4 entry as it was (AC1), and nothing in a plan is rewritten behind the user |
| S06-16, 7 | Design 7 still says these two items have no catalog practice | **For the architect:** "Gaps and readings of the design", 22 |

## Out of scope for v0.6.0

What a reader might expect here, and where it goes instead.

| Item | Requirement IDs | When |
| --- | --- | --- |
| The report's map page: an aerial image with the year's work, drawn by the renderer from the scene and the tile store (design 6.12), with review L3 (camera insets) and L4 (the fit as a pure function), and S05-17 | RPT-6 (Next), MAP-5, D21, D46 | The sprint that builds RPT-6. The `map` section key is reserved |
| Expenses by activity | RPT-7 (Next) | Later; the `expenses` section key and the CSV's cost column are ready |
| The plan summary PDF | RPT-8 (Next) | Later; same blocks and renderer, not a `reports` row (design 6.12) |
| Census: surveys, counts, herd figures, the report's census section, better fill rules for Part IV's census items, and the census counts and harvest records CSVs | RPT-2 section 5, RPT-4 (the rest), CEN-* | The census design (schema v7). Census work logged as entries is in the entries CSV today |
| Saving reports to the property's Reports folder in Drive; the Activity Log Sheet | RPT-3 (Drive half), SYN-7, SYN-8 (Next) | The sync sprint: `drive_file_id`, `filed_on` and D54's column list are ready |
| Sign-in, Drive sync, members, roles; D41's check (review L1); `WriteRefused` everywhere (review L2); D48's story; the rows a merge brings (v0.5.0 observations 14, 15, 26, 31, 34, 35) | USR-*, SYN-*, D41, D45, D48 | The sync design pass and the sprint that starts sync (`sprint-05.md`'s rows) |
| Who logged each entry, in the CSV and the PDF | USR-4 | With members; a column added at the end (D54) |
| A "Print" button, a signature drawn on the phone, PDF/A, a tagged PDF for screen readers | RPT-3, NFR-10 | Later (design 12). Printing goes through the share sheet |
| Saying whether a built report is out of date | RPT-5 | Later (design 12) |
| The owner's and tract's details by year | — | Not planned: a year's answers override Part I (D51, design 12) |
| A report without the form ("Leave the form pages out", `package.include_form`, the cover's "attachment" statement) | RPT-2 | Not planned (O68, 2026-12-08): every report prints the app's copy of the form. If a district rejected the copy, the owner would use the app's form to fill in TPWD's own Word file by hand |
| A practice in the plan's own words placed under a form item for good | PLN-* | Later (design 12): a year's answer that copies forward meanwhile |
| A limit on an answer's length for a narrow blank | RPT-9 | Later, if asked (design 12): the form grows, and the advice says so |
| Sharing the report together with files that couldn't go in it | RPT-3 | Later (design 12) |
| Stopping the report reminders once a year is filed | SCH-7 | Later (design 12); `filed_on` is there for it |
| A full-quality photo option for the report | PHO-3 | Later (design 12) |
| The PWD-885 as a second form file; reading a filled-in plan | IMP-6 (Next) | Later (design 12); most of its page is measured by S06-17 |
| PHO-7's date and position stamp on report copies | PHO-7 (Next) | Later |
| Spanish | NFR-13 (Later) | Later: the app's own section titles are translated, TPWD's wording never |
| Observation 88's four test names | — | The next story that changes `map_messages_round5_qa_test.dart` |
| v0.5.0's three doc comments (observation 70) | — | The next story that changes each file, as `sprint-05.md` says |
| A `typeof` CHECK on INTEGER columns (`page_count` and `size_bytes` take text and fractions; v0.6.0 QA round 1, observation 3) | D8, D16 | The sync design pass: a project-wide question, not one table's (added on 2026-12-08) |
| The 99-character comment line in `file_sweep.dart` (v0.6.0 QA round 1, observation 8) | — | The next story that changes `file_sweep.dart` (added on 2026-12-08) |
| Which build is the year's Drive file when several are marked filed (v0.6.0 QA round 7, observation 21): design 6.8's "for the build marked filed, or the latest when none is" assumes one | RPT-3 (Drive half), SYN-7, D12 | The sync sprint's story that names the Drive file. Recommended: the latest `filed_on`, then the latest built; none filed, the latest built. v0.6.0 lets several builds be filed, as built (added on 2026-12-11) |
| Stale doc comments: `filedOnFailedMessage`'s in `built_report_texts.dart` (QA round 7's review). (`pdfsGoInProvider`'s, which sat under `builtReportsProvider`'s doc comment in `report_providers.dart` (QA round 8's review), was fixed in the S06-22 merge, `60e38d5`.) | — | The next story that changes the file. `pdf_page_fakes.dart`'s header (round 8's review) went with S06-24 and is fixed (QA round 11) (added on 2026-12-11; updated on 2026-12-11) |
| Tolerant reads of `documents.size_bytes` everywhere (v0.6.0 QA round 11, observation 35; S06-25's reading 1). Only `readInputs` reads the column tolerantly (S06-25). `DocumentRepository`'s `getById`, `watchForProperty`, `withoutContentHash` and `allIncludingDeleted`, and `PlanDocumentRepository.documentsFor`, map the typed row. Text such as 'abc' throws `FormatException`, and 1.5 reads as 1. So such a row would stop the documents section, plan imports and discards that read it, and the start-up file sweep and content hash backfill. Both start-up passes are guarded, and the sweep reads the rows before it deletes anything, so nothing is lost; they just do nothing until the row is fixed. The story: every read of `documents` maps `size_bytes` through one tolerant reader (`readStoredSizeBytes` moved into `core/data/mappers.dart`, or a column converter), so anything but a whole number of zero or more reads as null, an unknown size, as the report does. Tests: rows with 'abc', '', 1.5, -1 and a blob read through each of the five methods with the rest of the row intact, and `FileSweep.run` and `ContentHashBackfill.run` complete with such a row. Whether the whole-`double` branch, which SQLite never reaches (QA's side note), stays is the developer's choice. Whether a restore or a merge also refuses or cleans such values is the sync design pass's question on INTEGER columns (observation 3's row, above) | D16, D17, O15, SYN-10 | Before the sync sprint's first merge of rows, and before v1.0 at the latest, with observation 3's design question. No app version writes such a value: it takes a hand-edited backup or, later, another writer. So it doesn't hold v0.6.0 and adds no sentence to the release notes (added on 2026-12-11) |
| A photo not on this phone adds nothing to the size before a build (v0.6.0 QA round 11, observation 36; S06-25's reading 2). As built it adds `photoBytesEstimate`, 250 KB, while an image document not on this phone adds nothing (S06-25 AC4). A missing photo prints as a box with its caption, text and no picture. The change: `estimatedPdfBytes` counts only the photos whose copy is on this phone; "Texts and labels" ("The package") and S06-25 AC4's sentence say so. Tests: a year with photos missing gives the estimate without them, beside S06-25 AC4's image document | RPT-1, NFR-15 | With the per-photo constant's correction after S06-12 AC7's device check ("Gaps and readings of the design", 10), and in the sync sprint at the latest. With sync, photos taken on another phone are often not on this one, and 250 KB each would warn of 20 MB falsely. In v0.6.0 the estimate errs high, which is the safe side for advice that warns (added on 2026-12-11) |
| pdfrx's save token for a prompter "Stop" while PDFium encodes a large PDF (v0.6.0 QA round 11, observation 33; S06-24's reading 1). As built, `PdfiumPdfPages.insert` reads `stopped` in `saveTo`'s callback, which pdfrx_engine 0.10.7 calls only once PDFium has encoded the whole file to its spool. A subclass of `PdfDocumentSaveCancellationToken` whose `throwIfCancelled` reads `stopped`, passed to `saveTo`, is checked in each block PDFium writes to the spool (`pdfium_file_write.dart`, `writeAndSignal`), so the encoding ends partway. The callback's check stays. Test: with PDFium, a stop that turns true during the encoding ends the insert before the first chunk reaches the callback, leaving neither the target, its `.part` nor a `pdfrx-save-*` folder. The token's behavior is pdfrx's, not public API, so the test is what shows a change on the commit that upgrades `pdfrx` | RPT-1, D53 | Only if the owner's phone step (QA round 11, step 2: "Stop" during a large PDF's pages) takes much longer than a few seconds. Either way no file is left, since pdfrx deletes its spool (added on 2026-12-11) |
| The review's form layout and the sections' places off the screen's isolate (v0.6.0 QA round 4, observation 16, and round 10, observation 32): after a short wait, or in an isolate, both together | RPT-9 | Only if the owner's phone run (QA round 10, step 2) shows a stall when the report is worked out again. As built, S06-21 AC5 holds (146 to 173 ms for the worst case's places on QA's host) (added on 2026-12-11) |
| `_ReportLayouter.run`'s `assert(_pending.isEmpty, …)` moved after the footers' `_p(…, repeat: true)`, so a place recorded and never taken is caught there too (v0.6.0 QA round 10, observation 29). No behavior changes | — | The next story that changes `report_layout.dart` (added on 2026-12-11) |
| A test rule: a test that fails a watched provider's read uses an `Exception`, not an `Error`, because Riverpod 3's default retry passes over an `Error` and so can't be seen (v0.6.0 QA round 9, observation 27). QA's "QA S06-22 AC3 (round 9) …" pins S06-22's one read | — | The next sprint's backlog repeats it beside the test rules (added on 2026-12-11) |
| Everything else in `sprint-05.md`'s out of scope table (the "More" chip's strip, a sideways layout, an undo for "Remove this change", the flutter_map upgrade, "Ready for v1.0", MAP-7, restoring a deleted feature, the map rows marked "later") | see `sprint-05.md` | As that table says |
| Not recommended (design 12): answers drawn over pictures of TPWD's pages; LibreOffice's PDF as the page to match; the form built from `pdf`'s rows, columns and tables; shipping Arial or Times New Roman; a logo from TPWD's website; a second signature page; calling the copy official; answers as JSON in one row or a column per field; storing the worked-out form; building a past year over its old file; one wide table with a notes column; `pdf`'s built-in fonts; a screenshot as the PDF; fillable fields; machine names as CSV headers; blocking a build until 3 of 7 is met | — | — |

## Open questions

Numbered from Q227. Q227 and Q229 are answered (O67, O68), and Q228 by
the architect (updated on 2026-12-08). Q230 to Q232 are the owner's,
from the design pass of 2026-12-08 (design 10); nothing being built
waits for any of them. None changes what is stored except Q232: the
D50 amendment it asks the owner to accept records Q228's two values,
which become a wire format (D6) when v0.6.0 ships, so Q232 is answered,
or its assumption accepted, before then. Each has the assumption the
developer uses meanwhile.

(Updated on 2026-12-10.) Q233 and Q234 are closed by the architect's
round 3, Q235 by O71 and Q236 by O70. Q237 to Q239 are new, the
owner's, from O71's rule (S06-11 AC6); none changes what is stored, and
S06-11 is built on their assumptions meanwhile.

(Updated on 2026-12-10, QA's round 4 and the developers' readings.) No
new question: each reading is decided in "Developers' readings from
S06-8, S06-9, S06-11, S06-12 and S06-20", and the new texts are the
analyst's under O67, reviewed by the owner on the phone. S06-11 AC6's
corrected step 1 (a text-style deer goes too) is within O71 and Q239's
assumption, which keeps only symbols shown as text by default.

(Updated on 2026-12-11, QA's rounds 5 and 6 and the readings of S06-13
to S06-16.) No new question: observations 18 to 20 and the readings are
decided ("QA round 5's observation 18", "QA round 6's observations 19
and 20", "Developers' readings from S06-13 to S06-16"); the new texts
("The PDF couldn't be deleted.", "The filing date couldn't be saved.",
"The built reports couldn't be loaded.") are the analyst's under O67,
"Open"'s two others are the documents section's, and the rest are
behavior the owner sees on the phone with the texts. Q240 is the next
number.

(Updated on 2026-12-11, the architect's round 4 and QA's rounds 7 and
8.) No new question. Observation 22's producer was the design's text
(6.8), not an owner's decision, and O70 and O71 stand as they are; the
architect closed it "No change". Observations 21 and 23 to 25 and round
7's notes on the code are decided ("QA round 7's observation 21", "QA
round 8's observations 22 to 25"): no new text, nothing stored, no
package, and S06-24 and S06-25 are optional. Q240 is still the next
number.

(Updated on 2026-12-11, QA's rounds 9 to 11 and the last backlog pass.)
No new question. Observations 26 to 36 and the readings of S06-21,
S06-24 and S06-25 are decided without the owner: none changes what is
stored, a text, a decision or a package, and none needs a fix before
the release. The release notes' sentences are listed in "For the
release notes". **Q230, Q231 and Q237 to Q239 ship with their
assumptions** unless the owner says otherwise before the release. Each
assumption is what v0.6.0 does, and each other answer is a small change
in a later version. **Q232 is answered, or its assumption accepted,
before the release** ("Release conditions"). Q240 is still the next
number.

| # | For | Question | Recommended | Assumption meanwhile |
| --- | --- | --- | --- | --- |
| Q227 | The owner | Use the texts in "Texts and labels" as written: the design's, and the analyst's where the design gives none (the screen's title, the advice's wording, the build's messages, the cover without the form)? Any one can change later. | **Yes** | **Answered by O67 (2026-12-08):** yes, as written; the owner reviews them on the phone before v0.6.0 ships. Each is one text in the code and its tests; nothing stored depends on any. The texts for a report without the form are gone (O68) |
| Q228 | The architect | Two stored values the design doesn't name. (a) What does a `choice` field's `value` hold? Design 6.2 says a box holds `yes` or `no` and "anything else is the text". (b) Where is the item chosen for a practice with several candidate items stored? Design 6.6 says the choice "is an answer that copies forward", but an item's own box doesn't copy forward, and no key is given. | (a) The option's key from the form's file (`yes`, `no` for Part III), permanent like a field key. (b) Its own answer, `pwd888.item_for.<catalogKey>`, whose value is the chosen item's key (such as `habitat.riparian_management`), marked `carry` | **Answered by the architect on 2026-12-08** (design 6.2, "What a value holds"; 6.6): (a) the option's key, exactly as the form's file spells it, or empty for neither box, on purpose; (b) one answer for each candidate item, `pwd888.item_for.<catalogKey>.<itemKey>` = `yes` or `no`, marked `carry`. (b) differs from the recommendation: every practice with several candidates spans several items by its own name, so one item's key would leave the others to be ticked by hand every year, and two phones' placements would overwrite each other. Built in S06-4 AC2, AC5 and AC7, S06-6 AC3 and AC6, S06-9 AC1 and AC7. The owner's acceptance of the D50 amendment that records it is Q232 |
| Q229 | The owner | "Leave the form pages out" (S06-14) is the fallback D49 keeps and one of the two safeguards you kept with O62, for a district that wants TPWD's own Word form. The design marks S06-14 optional and second to slip. Keep it optional? | **Keep it optional**, as the design does: S06-13 AC9 (showing the first report to your district) comes first, and if your district refuses the app's copy before v0.6.0 ships, S06-14 becomes required | **Answered by O68 (2026-12-08):** no. "Leave the form pages out" is dropped and every report prints the app's copy of the form; if a district rejected the copy, the owner would use the app's form to fill in TPWD's own Word file by hand. S06-14 keeps only "Mark as filed", optional |
| Q230 | The owner | Should the year on the form's first page print in bold, as Word prints it? TPWD's Word file sets the year in Times New Roman bold. The five font files (O65) have Times New Roman's stand-in only in regular, so the year would print in the right typeface but lighter. A sixth file, Liberation Serif Bold (0.37 MB, the same maker and license), makes it bold (design 6.7, 10). Added on 2026-12-08. | **Yes, add it** (the architect): the same reasoning that added the fifth file for the page numbers, and the year is on the first page of every report | Five files: the year prints in Liberation Serif regular at 10 pt (S06-10 AC1: a face the app doesn't bundle prints in its family's regular file), and the release notes list the difference. If yes, S06-10 adds the sixth file (its notes). Nothing stored and nothing in the form's file depends on it; the file can be added in any later version |
| Q231 | The owner | If Word's own PDF of the blank form (Q226) has a tenth page with nothing on it but the footer, should the app print that empty page too? By the measurements so far, the form's last paragraph, which prints nothing, falls just past page 9's end: either Word prints an empty tenth page, or page 9's five computed blocks are about 7 pt too tall. Only the owner's PDF will say (design 6.7, rule 7). Added on 2026-12-08. | **No, don't print it** (the architect): a numbered sheet with nothing on it helps nobody at the appraisal district, and a filled-in form needs the same rule anyway | No: the app never prints a form page with only a footer on it (rule 7; S06-10 AC2 and AC7). If the PDF has ten pages, S06-17 AC8 tells the architect before anything changes, and the release notes list it under "Where 'identical' does not hold" |
| Q232 | The owner | Accept D56 and the amendments to D49, D50 and D54 (design 8)? In short: a restore says "made by a newer version" before it calls a backup damaged (D56); a row of the form grows by what Word would grow it, and the app prints no empty form page (D49); a practice that fits several of TPWD's items can be put in more than one, and stays there next year (D50); and the words an export writes in its Activity and similar columns never change (D54). Added on 2026-12-08. | **Yes to all four** (the architect) | As proposed: S06-20 (D56); S06-19 and S06-10 AC1, AC2, AC5, AC7 and AC12 (D49); S06-4, S06-6 and S06-9 (D50); S06-7 AC8 (D54). D50's values become a wire format when v0.6.0 ships, so Q232 is answered, or this assumption accepted, before then ("Release conditions"). **Answered by O73 (2026-12-12): yes to all four, as built** |
| Q233 | The architect | Should an `item_for` answer be refused when the form lists its practice in one item only (for example `pwd888.item_for.brush_management.habitat.brush_management`)? Design 6.6 and 6.10 refuse only a missing item or an unlisted catalog key, so S06-4 accepts and carries it; S06-6 reads `item_for` only for practices with several candidates, so such a row is inert. QA's round 2, observation 10 (S06-4's reading 1). Added on 2026-12-08. | **No change** (QA): a pair's meaning shouldn't depend on how many items list a practice in one revision of the form | As built: accepted and carried, never read for a one-item practice, and S06-9 never offers it. If closed "No change", QA's "QA S06-4 AC5 (round 2, as built, observation 10) …" in `report_service_test.dart` loses "(as built)" (T3); if refused, S06-4 reopens (`answerSpec`'s `item_for` case and the test "S06-4 AC2, Q228 (b): an item_for answer is refused …"). **Answered by the architect's round 3 (2026-12-08; recorded on 2026-12-10):** no change. Whether a pair is valid asks only whether this build's form has that item listing that catalog key; an `item_for` answer is read only for a practice with several candidate items (design 6.6). S06-6 AC6 holds the reading; QA's test loses "(as built)" in its next round (S06-4's note) |
| Q234 | The architect | Design 6.7's rule 7 says the blocks after the last one that draws never start a page, but `flowForm` (`app/tool/generate_form_layout.dart`) applies a block's forced page start before it looks for trailing blocks, so an empty block at the form's end that starts a page still opens one, a page with only a footer (Q231). No PWD-888 block does this (b328 doesn't start a page), so the blank form and the reference table are right. Should `layoutForm` (S06-10) apply rule 7 to forced starts too, and `flowForm` follow? QA's round 2, observation 13. Added on 2026-12-08. | **Yes** (QA): `layoutForm` applies rule 7 to forced starts too, and `flowForm` follows the next time the generator is changed | As built: S06-17 and S06-10 don't change for it, since no block of the bundled form is affected; S06-10's QA records whether `layoutForm` has the same edge, not as a failure. QA's "QA S06-17 AC7 (round 2, as built, observation 13) …" in `generate_form_layout_qa_test.dart` changes with the answer (T3). **Answered by the architect's round 3 (2026-12-08; recorded on 2026-12-10):** yes, and `layoutForm` already does it: rule 7 comes before rule 2, so a block after the last one that draws never starts a page, even when the form's file says it starts one (design 6.7, rule 7). S06-10 AC7 gains QA's test; S06-17 AC7 makes `flowForm` follow, built with AC8 at the latest, the committed files unchanged byte for byte, and replaces QA's "(as built, observation 13)" test with one that holds the rule (T3) |
| Q235 | The owner | When a property's name has an emoji in it, should the PDF's title show the name as typed? The title is what a PDF app shows as the document's name; no page prints it. As built, it showed two "�" marks where the emoji is, and a no-break space showed as "€" (design 6.8, 10). Added on 2026-12-10, from the architect's round 3. | **Yes, as typed** (the architect) | **Answered by O71 (2026-12-10), differently from the recommendation:** "Shouldn't we just strip the emoji and white space". The PDF's properties (title, subject) leave out emoji, and their spaces are tidied: a no-break space becomes a space, a run of spaces becomes one, the ends are trimmed; "Oak Hollow 🦌" gives "Oak Hollow". The form's pages are unchanged. S06-11 AC6 states the rule exactly; Q237 to Q239 are what it left open |
| Q236 | The owner | Accept the amendments to D52 and D53 (design 8, round 3)? What the app uses from inside `pdf` sits in one file and is held by tests that read the built PDF, and `pdf` is upgraded only on purpose (D52); the PDF's letter widths are exactly the fonts', each font is embedded once and named as the PDF format asks, and the file's properties are written so any name reads right (D53). Added on 2026-12-10, from the architect's round 3. | **Yes to both** (the architect) | **Answered by O70 (2026-12-10):** yes to both. S06-11 AC1, AC2, AC3, AC6, AC7 and its notes; S06-12 AC2 and its notes |
| Q237 | The owner | When an emoji sits between two words with no space around it, as in "Deer🦌Ranch", should the PDF's title read "Deer Ranch" or "DeerRanch"? Added on 2026-12-10, from O71. | **"Deer Ranch":** each emoji leaves a space, which the tidying then merges, so "Oak Hollow 🦌" still gives "Oak Hollow" and no two words are run together | Each emoji leaves a space (S06-11 AC6, step 1). If the owner prefers "DeerRanch", one line of `propertyText` and its test change; nothing stored |
| Q238 | The owner | If a property's name is nothing but emoji (say "🦌 🦌"), what should the PDF's title be once the emoji are left out? Added on 2026-12-10, from O71. | **"2026 Wildlife Management Annual Report",** without the dash and the name. The share sheet's file name still carries the name as typed | The title without the dash (S06-11 AC6). The other choice is a stand-in such as "Property", as the safe file name uses when a name is empty (S06-7 AC3); either is one line of `propertyText`'s caller |
| Q239 | The owner | Should the title keep symbols that Unicode also lists as emoji but that are usually typed as plain text, such as "©", "®", "™", "♥" or "✔" (for example "Smith Ranch™")? Added on 2026-12-10, from O71. | **Keep them** when typed as text, and leave them out only in their emoji style, the colored form a phone's emoji keyboard types (with U+FE0F after the symbol). The plain forms are ordinary text, and "©", "®" and "™" also print on the form's pages | Kept as text; their emoji style goes (S06-11 AC6, steps 1 and 2). If the owner wants them gone too, the rule takes them by name, one list in `propertyText` |

## Phone checks carried from Sprint 5

Recorded when the owner sends them, as `sprint-05.md` says; none holds a
v0.6.0 story:

- From v0.5.0, `[manual, Needs device]`: upgrading v0.4.0's real database
  (S05-1), S05-4 AC10, S05-10 AC11, S05-15 AC4 (where the owner judges
  the "More" chip over "Clear", Q218; sideways the chip doesn't show,
  observation 87), S05-30 AC7 and S05-31 AC9 (with observation 89: on a
  320 dp phone at the largest text the credit lies over the crosshair
  while a long message shows).
- From the fourth triage of v0.5.0: how easy "Remove this change" is to
  tap by mistake (observation 69); a property whose boundary ended, with
  no point (observation 81).
- S05-22's checks on GitHub at the v0.6.0 merge and release, if not yet
  recorded (S05-22 AC3, AC4, AC6).
- Everything in `sprint-05.md`'s "Phone checks carried from Sprint 4".

## For the next requirements re-export

From design section 11 (as revised for O62 to O64). The main session
updates `docs/requirements.md` from this list; the wording is the
design's.

1. **Domain background and Sources:** the PWD-888 link is the Word
   document; the `.pdf` address returns 404.
2. **Reports and export:** replace "Whether TPWD's current PWD-888 PDF has
   fillable fields is still to be checked" with: TPWD publishes the
   PWD-888 only as a Word document (checked 2026-12-07). The app prints
   its own copy, whose pages match TPWD's and grow when an answer is
   longer than its blank (O62). It carries the form's wording and TPWD's
   logo with TPWD's credit (O63).
3. **The package's order:** item 10 ("Signature and certification")
   goes (O64). Item 1 becomes: "TPWD form PWD-888: filled in from the
   plan, the year's logged work and the year's answers, reviewed by the
   user before the PDF is built, and signed on its last page."
4. **RPT-2:** "The PDF is one submission package in the order above: the
   filled-in PWD-888 first, signed where the form has its certification,
   then the cover and index, the evidence sections and the supporting
   documents."
5. **RPT-9:** "filled in from the plan, the year's logged work and the
   year's answers", and: "The form's pages match TPWD's, page for page;
   an answer longer than its blank makes its row taller and moves the
   rest down."
6. **RPT-11:** no change.
7. **RPT-4:** the census counts and harvest records files arrive with
   census.
8. **IMP-6:** TPWD's PWD-885 PDF has no fillable fields (checked
   2026-12-07); its Part VIII is the PWD-888's Part IV, row for row
   (2026-12-08).
9. **Data model:** "Report" becomes `reports` (year, built at, plan
   version, app version, form revision, sections, pages, size, hash,
   filed on, Drive file), and "ReportAnswer" (`report_answers`: year,
   field key, value, copied from year) is added.

## Release conditions

(Rewritten on 2026-12-11, the last backlog pass of Sprint 6, after QA's
round 11. The conditions of 2026-12-08 to 2026-12-11 on what was
required, optional or could slip are met: every story shipped, and
nothing slipped.)

**Where things stand.** Every story, S06-1 to S06-25, is `Done`, with no
defect open (QA round 11). S06-17 is `Done` except AC8, which stays open
until the owner's PDF of the blank form saved from Word arrives (O66,
Q226); v0.6.0 ships without it, and the release notes say so ("For the
release notes", item 7). The planned S06-15 is in, so attached PDFs'
pages go into the report, and its AC8 and AC9 with it. The optional
S06-14, S06-16, S06-18 and S06-21 to S06-25 are in too. No fix is needed
before the release: QA's observations 26 to 36 are settled without one
(rounds 9 to 11's tables).

**What remains before the release is the main session's:**

1. **S06-15 AC6:** the release APK's size, v0.6.0's against v0.5.0's
   78,748,556 bytes, with PDFium's share (`unzip -l` of the libraries,
   S06-15's handoff), recorded in S06-15's handoff and in the release
   notes. CI's debug APK grew 11,437,692 bytes with PDFium (QA round 8).
2. **S06-20 AC5:** the backup sentence in the release notes, recorded at
   the release.
3. **Q232:** answered "Yes to all four" by the owner on 2026-12-12
   (O73): D56 and the amendments to D49, D50 and D54 are accepted as
   built and recorded in `docs/design/decisions.md`.
4. Then the release (CLAUDE.md): the version 0.6.0 in `app/pubspec.yaml`,
   `docs/releases/v0.6.0.md` written from "For the release notes",
   below, the merge of `sprint-06` to `main`, and the Release run.

**The owner's questions that ship with their assumptions** unless the
owner says otherwise before the release: Q230 (five font files: the
year prints in Liberation Serif regular, and the notes say so), Q231 (no
form page with only a footer on it, and the notes say so), Q237 (an
emoji between two words leaves a space: "Deer Ranch"), Q238 (a name that
is only emoji gives the title without the dash) and Q239 (symbols typed
as text are kept in the title). None changes anything stored; each other
answer is a small change in a later version (Open questions).

**Also "before v0.6.0 ships" by the record, and the owner's.** Neither
is a story's criterion, and neither is in the main session's list
above; the main session asks the owner whether each is done or waived
before the Release run:

- observation 14 (QA round 3): the five font files compared with the
  Liberation 2.1.5 release tarball, from a machine that can reach
  github.com (S06-10's handoff says how to replace one that differs);
- O67: the owner's phone review of Sprint 6's texts ("Texts and labels",
  which now states v0.6.0 as built in every row).

**Manual criteria recorded before the release** (QA's, in the cloud):
S06-2 AC7, S06-11 AC7 and AC8 (QA's pictures), S06-17 AC1, AC3 and AC5,
and S06-19 AC4 are recorded (QA rounds 1 to 4).

**Recorded when the owner sends them; they don't hold the release:**
S06-1 AC9 (upgrading v0.5.0 on the phone), S06-7 AC7, S06-11 AC8 (the
owner's comparison) and AC9, S06-12 AC7, S06-13 AC9 (the district's
answer); the owner's phone steps of QA's rounds 6 and 8 to 11; and
"Phone checks carried from Sprint 5". Three of those steps can start a
later story ("Out of scope for v0.6.0"): round 10's step 2 (observations
16 and 32: a stall moves both passes off the screen's isolate), round
11's step 2 (observation 33: a slow "Stop" during a large PDF's pages
adds pdfrx's save token), and S06-12 AC7's timing (the per-photo
constant, with observation 36).

## For the release notes

(Added on 2026-12-11, the last backlog pass.) Every sentence the backlog
requires in `docs/releases/v0.6.0.md`, in one list. The main session
writes the notes from it. Item 1's words are fixed by S06-20 AC5. The
other items' words are a draft that the main session may rephrase, but
not their facts. No sentence calls the app's copy of the form
"official" (design 9; "Texts and labels", "One rule for every text").

1. **The backup sentence** (S06-20 AC5, verbatim; QA round 1,
   observation 1): "A backup made with v0.6.0 can only be restored with
   v0.6.0 or later; an older version may call it damaged. Update the app
   before restoring."
2. **What the form's pages are** (design 9; RPT-11): "The annual report
   starts with TPWD's form PWD-888, printed by the app: filled in from
   your plan, your log and your answers, and laid out page for page as
   TPWD's Word form. It is not a TPWD publication."
3. **The appraisal district** (design 6.10): "Before you file the
   report, check with your appraisal district that it accepts these
   pages."
4. **Where "identical" does not hold** (design 6.7, a sentence each;
   items 4a to 4i):
   - 4a. **The typeface:** "The form prints in the Liberation fonts,
     whose letters are exactly as wide as Arial's and Times New Roman's,
     so lines break where Word's do; the letter shapes differ a little."
   - 4b. **Half a point:** "Words and lines sit within about half a
     point of where Word puts them, not exactly there: Word rounds each
     letter to its printer's grid."
   - 4c. **A checked box:** "A checked box keeps the blank form's size,
     and its label stays put; in Word, typing an X makes the box
     narrower and moves the label 2.7 points to the left."
   - 4d. **Long answers:** "Where an answer runs to several lines, a
     line may end one word earlier or later than Word's would."
   - 4e. **The computed blocks:** "Most of the form is measured from
     TPWD's own PDF of its sister form, PWD-885. 27 blocks (14 table rows
     in Parts II, III and V and 13 paragraphs around them), the page
     breaks of pages 1 to 3 and the end of page 9 are worked out by rule
     until a PDF of the blank form saved by Word itself measures them."
   - 4f. **The year's weight** (Q230's assumption: v0.6.0 has five font
     files): "The year on the form's first page prints in regular type,
     where Word prints it in bold."
   - 4g. **A long account number:** "When a long account number wraps,
     Part I's table moves down by the number's whole growth; Word would
     first use the 1.8 points of space above the table."
   - 4h. **An empty last page** (rule 7; Q231's assumption): "The app
     never prints a form page with nothing on it but its footer. Whether
     Word's blank form ends with such a page is not known yet."
   - 4i. **Screen readers:** "The PDF isn't tagged for screen readers,
     and the Word form's help texts aren't in it."
5. **The APK's growth** (S06-15 AC6): "The app is N MB larger than
   v0.5.0 (78.7 MB), mostly because it now carries PDFium, which puts
   attached PDFs' pages into the report." N and PDFium's share are
   measured from the v0.6.0 release APK (S06-15's handoff says how).
6. **The producer** (optional, the main session's choice; design 9,
   round 4; observation 22): "A report with attached PDFs' pages names
   PDFium, which put the pages in, as its PDF producer; its creator is
   still the app."
7. **The measurement still to come** (S06-17 AC8, "Until then this
   criterion is open and the release notes say so"): covered by 4e and
   4h, which say what waits for Word's own PDF. No other sentence is
   needed.

**Observation 35 adds no sentence.** No database or backup the app
writes, in any version, holds anything but a whole number in a
document's `size_bytes`. Only a hand-edited file could, and the report
reads it anyway, so a sentence would only alarm readers and tell them
nothing to do. The later story is in "Out of scope for v0.6.0".

## Gaps and readings of the design

Where the design leaves something undecided or reads two ways, and what
this backlog does. Q228 is answered by the architect and Q229 by O68
(updated on 2026-12-08); Q230 to Q232 are the owner's (Open questions).
(Updated on 2026-12-10: Q233 and Q234 are answered by the architect,
Q235 by O71 and Q236 by O70; Q237 to Q239 are the owner's.)

1. **S06-2 needs S06-17's reader.** S06-2's criterion 4 numbers the
   fields 1 to 476 as the Word file has them and its criterion 5 checks
   the logo from it, but design 9 puts S06-2 first and says it "needs
   nothing". Here Developer 2 builds S06-17's reader first (day one),
   then S06-2, then the rest of S06-17.
2. **S06-7 has no screen before S06-8.** Design 9 puts Export CSV at step
   3 and the report screen, with its route, at step 5. Here S06-7 builds
   the route and the screen's shell (the design's S06-8 criterion 1 is
   S06-7 AC1).
3. **S06-8's page count and the characters' advice need S06-10.** The
   design's S06-8 criterion 7 takes the count from S06-10's layout, and
   the "characters that won't print" advice (S06-6) needs `FontMetrics`,
   but design 9 has S06-8 wait only for S06-6. Here the advice takes them
   as plain inputs, and S06-8 AC8 waits for S06-10.
4. **A `choice` field's stored value** was not given (6.2). Q228 (a),
   answered on 2026-12-08 (design 6.2): the option's key, or empty for
   neither box.
5. **The item chosen for a practice with several candidates** was "an
   answer that copies forward" (6.6), but an item's own box doesn't copy
   forward (6.6, "What doesn't") and no key was named. Q228 (b),
   answered on 2026-12-08 (design 6.6): one answer for each candidate
   item, `pwd888.item_for.<catalogKey>.<itemKey>`, which copies forward.
6. **"Before you build" is never empty:** 6.1 says it is "empty when
   there is nothing to say", and 6.10's revision advice always applies,
   since every report prints the form (O68). Read: the revision note
   always shows, last.
7. **The package key's `carry` and values** (`package.document.<id>`;
   `package.include_form` is gone, O68) aren't in the form's file and 6.4
   doesn't say where they are defined. Read: a constant in
   `core/domain/report/answer_rules.dart` (S06-4).
8. **The summary with no plan in effect:** 6.5 says a section with
   nothing behind it is absent, and S06-5's criterion 7 says the report
   still builds. Read: no `summary` section with no plan in effect;
   the advice says no plan was in effect (S06-5 AC8).
9. **`app_version`** is `appVersion` ("0.5.0+6" today, with the build
   number), while the cover and the PDF's properties print "0.6.0". Read:
   stored as `appVersion`, shown without "+" and the build number.
10. **"A stated time" and the build's time limit** aren't given (6.7,
    6.8, S06-10 criterion 8, S06-11 criteria 4 and 5). The analyst's: 5 s
    in CI for each worst-case layout, 20 s for the worst-case render, a
    3-minute build limit, 50 MB per attached PDF, and 250 KB a photo for
    the size estimate; each one constant, corrected after the device
    checks. (Updated on 2026-12-11: QA's round 11, observation 34. As
    built, the 3 minutes, `renderTimeLimit`, limits each stage, not the
    build. It applies to the render, to the insert of attached PDFs'
    pages, and, when the insert runs out, to F7's second render. Before
    them each PDF's page count has up to 30 s (`attachedPdfReadLimit`),
    and the photo copies have no limit of their own. A build with one
    PDF can take about 9.5 minutes at worst. The per-stage limits stand,
    with no build-wide deadline ("QA round 11's observations 33 to 36").)
11. **Where the generator lives:** "a generator in `tool/`" and "Dart,
    like the map's", whose generators are in `app/tool/`. Read:
    `app/tool/generate_form_layout.dart`, with the Python scripts in the
    root `tool/forms/`.
12. **D49's "a build can leave the form pages out"** no longer holds
    (O68, which answers Q229; updated on 2026-12-08): every report prints
    the form, and S06-14 keeps only "Mark as filed", optional. The
    design's switch, `package.include_form`, the cover and the PDF's
    subject for a report without the form, and its S06-14 criterion 1 are
    not built. `reports.md` and D49's text in `decisions.md` still carry
    them until the architect revises them; O68 is the record meanwhile.
13. **Section 8's heading** says D49 to D55 were accepted (O65), while its
    text still says "None is accepted yet" and labels each "proposed".
    `decisions.md` is the record; nothing here depends on it.
14. **S06-20's requirement** (2026-12-08). Design 9 traces S06-20 to
    "NFR (backup and restore)"; no NFR covers backups. The requirement
    is SYN-10 (MVP: "export a full backup (zip) and restore it on another
    phone"), which S06-20 traces, with O15 for later versions.
15. **S06-12's page to sign** (2026-12-08). Design 9 changes S06-8 AC8 to
    name the page that draws `pwd888.certification.date`, but not
    S06-12, whose index names the same page. Read: the same page, by
    design 7 (S06-12's notes).
16. **Two texts** (2026-12-08). With Q228's answer a practice can go in
    several items, so the advice's "Choose one in Part IV." reads
    "Choose where it goes in Part IV."; and design 9 leaves the reverse
    of "Put it here" to the analyst: "Take it out". Both are in "Texts
    and labels"; the owner reviews the texts on the phone (O67).
17. **"Without rule 7, ten pages"** (S06-10 AC2, 2026-12-08). The design
    asks the test to hold it but names no way to turn the rule off.
    Read: the developer chooses and says so in the handoff.
18. **The PDF's properties and O71** (2026-12-10). Design 6.8 (round 3)
    says "the fix is not to clean the name" and recommends the title as
    typed (Q235). The owner chose otherwise (O71): the title and subject
    leave out emoji and tidy their spaces. Both halves hold together:
    the properties are still written as UTF-16 (O70), which a curly
    apostrophe or an accent needs, and the name is cleaned first. Design
    6.8 and section 9's AC6 sentence ("as typed, recommended") still
    say otherwise until the architect revises them; O71 is the record
    meanwhile, and S06-11 AC6 is built from it. O71 named which spaces
    are tidied but not which characters are emoji; S06-11 AC6 states
    that from Unicode's emoji properties, and Q237 to Q239 ask the
    owner the three cases it couldn't settle.
19. **Developer 2's S06-11 reading 8** (Pillow for `tool/forms/overlay.py`)
    is settled by O69 (2026-12-10): approved, run by hand, never shipped
    or run in CI. The main session added it to
    `tool/forms/requirements.txt`; CLAUDE.md's stack table is the main
    session's edit.
20. **"The latest earlier year that has any"** (design 6.6, "Starting
    from last year"; 2026-12-10, QA's round 4, observation 15). The
    sentence reads two ways: any answer at all, or any answer of the
    kind it goes on to copy. Design 6.1 says the offer shows "when the
    year has no answers and an earlier year does". Read: any answer the
    copy takes (S06-4 AC5, "The year it takes"; S06-9 AC4), so the
    offer never names a year that copies nothing. The architect may
    reword 6.1 and 6.6 when next revising them.
21. **The characters the advice lists** (design 6.7, "Characters";
    2026-12-10, S06-12's reading 7). The design's advice lists "the
    characters that won't print and where", with no limit to the form;
    S06-6 AC8 and S06-8 AC8 built it for the form's answers. S06-21
    (optional) adds the evidence sections.
22. **Design 7 and the two new catalog practices** (2026-12-11; S06-16's
    reading 7). Design 7 ("The form, field by field", Part IV) still
    gives "none" as the catalog practice of Fence Modification
    (`habitat.fence_modification`) and Transition management of tame
    grass monocultures (`food.transition_management`), and its gaps
    table lists both under "On the form, not in the catalog", which
    "S06-16 proposes adding". S06-16 added them in `practices.json`
    version 5, as `fence_modification` (habitat control, miles) and
    `tame_grass_transition` (supplemental food, acres), and the form's
    file names them in those two items' `catalogKeys`. For the
    architect's next pass: the two rows' catalog practice and the
    amount each fills, and the gaps table's row. The backlog and the
    bundled files are the record meanwhile; nothing is built from
    design 7's "none".
23. **The size before a build** (design 6.7, "Size"; 2026-12-11, QA's
    round 8, observation 24). The design estimates the PDF's size "from
    the photos' count", written while PDFs were only listed; since
    S06-15 each attached PDF can add up to 50 MB, and image documents
    print as pages too. S06-25 (optional) adds both, from
    `documents.size_bytes` and the photo's estimate. For the
    architect's next pass: 6.7's sentence. The backlog is the record
    meanwhile. (Updated on 2026-12-11: S06-25 is `Done`. A photo not on
    this phone still adds 250 KB, while an image document not on this
    phone adds nothing. That is observation 36, a later change ("Out of
    scope for v0.6.0").)
24. **The Drive file of a year with several filed builds** (design 6.8,
    "Opening and sharing"; 2026-12-11, QA's round 7, observation 21).
    The Drive name is worked out "for the build marked filed, or the
    latest when none is", which assumes one, and S06-14 lets any build
    be marked filed. For the sync design pass and the sync sprint's
    story that names the Drive file ("Out of scope for v0.6.0"), with
    the analyst's recommendation there; nothing in v0.6.0 depends on
    it.
