# The annual report (the PWD-888 package) and CSV export

Written by the architect on 2026-12-07, at `sprint-05` commit `c70cae0`
(schema v5; v0.5.0 not yet released). It is the design pass that
[map-history.md](map-history.md) section 11 asked for ("The report and CSV
design pass, beside Sprint 5"; O54, Q212), and it must be accepted before
the analyst writes any report or CSV story for Sprint 6. It covers RPT-1 to
RPT-5 and RPT-9 to RPT-11 (MVP), and says how RPT-6 to RPT-8, census,
Drive and the Activity Log Sheet (SYN-8) attach later.

**Revised on 2026-12-08 for O62 to O64,** at `sprint-06` commit `7ba1f8a`
(v0.5.0 is released). The owner answered every question of section 10:
the form's pages match TPWD's, page for page, and grow as TPWD's Word
file does when an answer is longer than its blank (O62); the app carries
the form's wording and TPWD's logo, with TPWD's credit and terms (O63);
and Q222 to Q225 are yes, as recommended (O64). The revision changes
sections 1, 2, 4 (P1, with notes on P4 and P7), 5 (5.1, 5.5 and a new
5.7), 6.4 to 6.8, 6.10, 6.12, 7, 8 (D49, D52, D53 and D55), 9, 10, 11
and 12. Each changed part carries the date. Sections 3, 6.1 to 6.3, 6.9
and 6.11 stand as written. One new question, Q226, is in section 10.

It builds on [decisions.md](decisions.md) (D1 to D48, O1 to O64), the
[foundations review](foundations-review.md), the
[review of v0.4.0](review-v0.4.0.md), [map.md](map.md) and
[map-history.md](map-history.md). D49 to D55 are proposed, as revised
here, until the owner accepts them.

*Note of 2026-12-08 (main session):* the owner dropped "Leave the form pages
out" (O68): every report prints the form, and `package.include_form` and the
cover's "attachment" statement go. Where this document still offers them,
O68 and `docs/backlog/sprint-06.md` are the record.

**Design pass of 2026-12-08 for Sprint 6's build,** at `sprint-06` commit
`62bc55d` (S06-1 to S06-3 `Done`, S06-17 `Ready for QA`). It answers Q228
(what two stored values hold), settles S06-17's additions to 6.7's page
rules before S06-10 builds on them, and takes up QA's round 1
observations 1, 4, 5 and 6 (`docs/qa/sprint-06-report.md`). It changes
5.7 (two corrections), 6.2, 6.3, 6.4, 6.5, 6.6, 6.7, 6.9, 6.10 (one
line), 6.11, 7, 8 (D56 proposed; D49, D50 and D54 amended), 9 (a new
part, "Changes proposed on 2026-12-08") and 10 (Q230 to Q232). Each
change is marked
"(Updated on 2026-12-08: …)". Two things in it were not asked for and
are the pass's own findings: how much a row grows (6.7, "answers") and
the form's upright rules when a row grows (6.4, `stretch`).

**Design pass of 2026-12-08, round 3,** at `sprint-06` commit `7299e09`
(S06-10 and S06-19 `Ready for QA`; S06-11 blocked on the four packages
`pdf` brings), with the renderer held on the branch
`wip/s06-11-pdf-renderer` (commit `deecbfd`). It answers Q233 and Q234
(QA's round 2, observations 10 and 13) and S06-11's readings 2, 3 and 5
to 7, and says what the fallback would be if the owner declines the four
packages. It changes 6.6 (one bullet), 6.7 (the logo's row, rule 7 and a
new part, "The renderer and `pdf`"), 6.8 (the properties), 8 (D52 and
D53 amended), 9 (a new part, "Changes proposed on 2026-12-08
(round 3)"), 10 (Q235, Q236 and the packages) and 12. Each change is
marked "(Updated on 2026-12-08 (round 3): …)". `pdf`'s source was read
in the pub cache (3.13.1), and a throwaway spike outside the repository
built small PDFs with it and read them with `pdffonts`, `pdfinfo` and
`pdftotext`. Two findings were not asked for: a no-break space in a property's name prints as "€" in
the PDF's title as built (6.8), and S06-11 AC3's test reads `pdf`'s
objects where it should read the file (6.7).

**Design pass of 2026-12-11, round 4,** at `sprint-06` commit `5177c3f`
(QA's round 8 merged; every story `Done` but the phone checks). It
decides QA's observation 22 (a build with attached PDFs' pages says
"PDFium" as its producer; S06-15's reading 4) and says which fix fits
observation 25 (an insert that outlives the time limit). It changes 6.8
(the properties, and one paragraph after the build's steps) and 9 (a
new part, "Changes proposed on 2026-12-11 (round 4)"). Each change is
marked "(Updated on 2026-12-11 (round 4): …)". No decision changes and
nothing is for the owner to decide. A throwaway test outside the
repository ran the app's PDFium adapter (`pdfrx_engine` 0.10.7) on two
stand-ins for the rendered file (`pdf`'s PDF 1.5 and 1.4 output) with
three kinds of attached PDF, and its output, and QA's round 8 file
(the real renderer's, after PDFium), were read byte by byte and with
`pdfinfo` and `pdftotext`; the scripts and files are in the session's
scratchpad under `arch-obs22-work/`.

References name a file and what to search for, not line numbers. The
document quotes TPWD's form only as far as it must to name a field; the
form's full wording enters the repository with S06-2, with TPWD's credit
(O63).

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [What is sound and stays](#3-what-is-sound-and-stays)
4. [Findings, ranked by the cost of fixing them later](#4-findings-ranked-by-the-cost-of-fixing-them-later)
5. [The spike](#5-the-spike)
6. [The design](#6-the-design)
7. [The form, field by field](#7-the-form-field-by-field)
8. [Proposed decisions](#8-proposed-decisions)
9. [Proposed stories](#9-proposed-stories)
10. [For the owner](#10-for-the-owner)
11. [For the next requirements re-export](#11-for-the-next-requirements-re-export)
12. [Left for later, and not recommended](#12-left-for-later-and-not-recommended)

## 1. Verdict

**The data model is ready for the report, and the report itself can be
built with the approved `pdf` package, offline, with no rework of what
exists. Four things have to be right before the first story, because
people will keep the output and other phones will merge the rows: how
the form gets onto the page, how a year's answers are stored, what is
frozen, and how text is laid out.**

Everything TPWD's form asks about the owner and the tract is already
stored (owners with a mailing address and phone, accounts by county, the
tract name, the counties: schema v3, O16 and O17). The plan and the map
already answer for a year (`PropertyPlans.forYear`, D37), and Home's
dashboard is the report's summary. Nothing sits between those rows and a
page yet, the catalog doesn't know the form, and nothing stores an
answer or a built report.

**The form: drawn by the app, to TPWD's measurements** (revised on
2026-12-08 for O62 and O63). TPWD publishes the PWD-888 only as a Word 97
document. There is no PDF of it, fillable or otherwise (section 2). No
approved package can fill a Word file or turn one into a PDF on a phone,
and `pdf` can't open an existing PDF. So the app still draws the form
itself, from a bundled data file. What changed is what the file holds:
beside the form's parts, items and wording it now carries every row's
measurements (where each label, rule, box and shaded band sits, in which
type, and where a page starts), and TPWD's logo ships beside it. A blank
form from the app then matches TPWD's page, and an answer longer than its
blank makes its row taller and pushes the rest down, as typing into the
Word file does.

**"Identical" can be built and proved, with three limits stated
plainly** (6.7 has the detail):

- **The reference is TPWD's own, but for a sister form.** Word decides
  where a line goes when it opens the file; the file doesn't store it,
  and Word isn't available here. LibreOffice's PDF is not a stand-in:
  measured against a real Word page it sets rows closer (130 pt of drift
  by the tenth page) and ignores the file's page breaks (5.7). What
  exists is TPWD's own PDF of the plan form, PWD-885, made by TPWD with
  Word in July 2008. Its Part VIII is the PWD-888's Part IV row for row,
  and its owner block, signature block and notice are the same too: 274
  of the PWD-888's 288 table rows. The other 14 rows (Parts II, III and
  V) are worked out by a rule the shared rows confirm. Q226 asks the
  owner for Word's own PDF of the PWD-888, which settles those rows and
  the first three page breaks.
- **The type is Liberation Sans, not Arial.** It has Arial's widths, so
  every word sits where TPWD's does (within about half a point in the
  spike). The letter shapes differ slightly. Arial can't be shipped.
- **A checked box keeps its size.** TPWD's "check boxes" are two-character
  text fields with a border. Typing an X into one in Word makes the box
  narrower and moves the label beside it. The app keeps the blank form's
  box and centers the X, which is closer to TPWD's page than Word's own
  result.

The second spike (5.7) drew TPWD's ten PWD-885 pages with `pdf` and
Liberation Sans from measured positions: all 1,698 words read back on
the same page, each starting within 0.51 pt of TPWD's and each baseline
within 0.06 pt, in 270 ms.

The nine points of map-history.md section 11, in short:

| # | Point | Answer | Where |
| --- | --- | --- | --- |
| 1 | Storage, schema v6 | Two shared tables: `report_answers` (one row per property, year and form field, D27's shape) and `reports` (one row per PDF built). `file_states.kind` loses its list CHECK | 6.2, 6.3 |
| 2 | Live or frozen (H7) | Live until built; each built PDF is kept as built. Only what a person wrote is stored. A year's answer can override any owner or tract line | 6.6, D51 |
| 3 | How the form gets into the PDF | Drawn by the app from a data file that holds the form's wording and its measured page, with the form's revision and terms. Each page matches TPWD's; a long answer makes its row taller. The whole form is printed. TPWD's logo ships as the form's own picture; TPWD's Word file doesn't ship (revised 2026-12-08, O62, O63) | 5.7, 6.4, 6.7, D49 |
| 4 | One model | `YearReport`, a pure function of rows, year and today. Then two pure steps: the form's pages as positioned lines, rules and boxes, and the evidence sections as a flat list of blocks. `pdf` stays behind an interface. A section with nothing behind it is absent | 6.5, D52 |
| 5 | One list of columns | Per kind of record, permanent headers, added to only at the end. CSV: UTF-8 with BOM, CRLF, RFC 4180, a guard on text cells | 6.9, D54 |
| 6 | The map page | Not in the MVP (RPT-6 is Next). Later it is drawn by the report from the scene and the tile store, with no screen. Review item L4 waits with it | 6.12 |
| 7 | Photos and documents | 1,280 px copies of the photos marked "Include in report"; the PDF is as big as its photos. Images of documents become pages; attached PDFs are appended by `pdfrx` (Sprint 6's last story, O64), or listed. Built off the main isolate, with a stop | 6.7, 6.8 |
| 8 | Where a report lives before Drive | In the file store under its row id, in backups, out through the share sheet with a readable name. An old report is kept; building again adds one | 6.8 |
| 9 | What blocks and what advises | Nothing about compliance or evidence blocks a build. One advice list on the review screen. RPT-11's sentences are on the cover and in About; the form's pages carry nothing of the app's (revised 2026-12-08) | 6.10, D55 |

**What the owner settled** (2026-12-07 and 12-08): the form's pages
match TPWD's (O62), the wording and the logo ship with credit while the
owner looks into TPWD's permission (O63), and the report is signed once,
on the form (O64). **What is still open:** Q226, a PDF of the blank form
from Word itself, to check the app's page against; and whether an
appraisal district takes the app's copy, which only the owner's district
can say (S06-13's last criterion).

## 2. What was checked

**The code,** at `c70cae0`, by reading: every table in
`app/lib/core/data/tables/`, `database.dart` and its four upgrade steps,
the write path (`core/data/write/row_writer.dart`,
`table_registry.dart`), the derived ids (`core/domain/ids.dart`), the
year's rules (`core/domain/dashboard.dart`, `three_of_seven.dart`,
`practice_progress.dart`, `retired_practices.dart`, `entry_rules.dart`),
the map's readers for a year (`core/domain/map/map_views.dart`), files
(`core/domain/stored_files.dart`, `core/platform/file_store.dart`),
backups (`core/domain/backup.dart`, `core/data/backup_service.dart`),
the share sheet, the display copy maker, About's texts, and the catalog
(`app/assets/catalog/practices.json`: format 1, version 4, 49
practices). Nothing in the main checkout was changed, and `flutter
analyze` and the tests were not run, since no code changed.

**TPWD's form.** The owner's file
(`pwd-888.doc`, 547,840 bytes) and its LibreOffice conversions.

- It is the current revision. On 2026-12-07 tpwd.texas.gov answered, and
  the file it serves at
  `/publications/pwdforms/media/pwd_888_w7000_wildlife_management_appraisal_report.doc`
  is byte for byte the owner's (SHA-256
  `9c7675501badc52a353ca15bf9110466c88c928f8f25019b7ce389bd0079ac96`;
  `Last-Modified` 2015-01-14). Its footer reads "PWD 888-W7000 (07/08)".
- **There is no PDF of it.** The `.pdf` address in `docs/requirements.md`
  (Domain background and Sources) returns 404. TPWD's page
  (`/landwater/land/private/agricultural_land/`) links the report only as
  "Wildlife Management Annual Report (PWD-888) WORD … (fillable)". This
  closes the requirements' note "Whether TPWD's current PWD-888 PDF has
  fillable fields is still to be checked".
- The plan form, PWD-885, does have a PDF there (`Last-Modified`
  2008-07-25), and it has no form fields either (`pdfinfo`: "Form:
  none"). That matters to IMP-6 (section 11).
- The form is 9 pages with 476 fields. *Corrected on 2026-12-08 from
  the Word file itself; the first count, "194 blanks and 282 check
  boxes", was LibreOffice's reading and was wrong.* All 476 are text
  fields:
  - 280 are the "check boxes": 8-point fields of at most two characters
    with a border drawn round them. The form is checked by typing an X.
  - 167 are blanks to type in: 165 in 11-point type, the year in
    10-point bold, and the account number. 42 follow an "Additional
    Information" label.
  - 29 are one-point fields that print nothing. They hold the help text
    a screen reader speaks.
- LibreOffice's PDF of it is not TPWD's page: it draws the boxes as
  broken marks, sets the rows closer than Word does and breaks the pages
  elsewhere (5.7).

**Checked again on 2026-12-08, for O62** (section 5.7 has the numbers):

- **The Word file's own structure,** read from its bytes and not through
  a converter: the text, each paragraph's and row's properties, each
  field's kind and type size, and the picture it embeds. The file has
  13 tables and 288 rows, six page-break characters at the start of four
  rows, and one picture, the logo.
- **TPWD's PWD-885 files,** the plan form: the Word document
  (`pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.doc`,
  718,336 bytes, SHA-256
  `22e5151bb6de2d89f122247f76a8973cac977746126d8c95a187b2da9bb9d66b`)
  and TPWD's PDF of it (197,617 bytes, SHA-256
  `426efb0d2d09715a278223ebd47faa3c55ba2287454ee2f7d2bfeffd950d6141`;
  made with "Acrobat PDFMaker 8.1 for Word" on 2008-07-24, the month of
  the PWD-888's revision). It is the one page TPWD publishes that Word
  itself laid out from these tables.
- **Not reached:** bastropcad.org, whose PDF copy of the PWD-888 the
  main session mentioned, and web search. The session's proxy refuses
  both hosts.

**TPWD's terms.** Its copyright policy
(`https://tpwd.texas.gov/site/policies/copyright-policy`, read
2026-12-07) says: "No part of this work may be copied, reproduced, or
translated in any form or medium without the prior written consent of
Texas Parks Wildlife Department except where specifically noted", that
nothing may be sold without written permission, and that information
"can be used for 'noncommercial and/or educational' usage as long as …
the agency is given full credit", with the credit line "Information
courtesy Texas Parks and Wildlife Department ©" and the year. I am not a
lawyer; question Q221 put it to the owner, who answered on 2026-12-07
(O63): the wording and the logo ship with TPWD's credit, and the owner
is looking into whether TPWD's permission is needed. *Read again on
2026-12-08:* the policy also gives a credit line for graphics, "Artwork
courtesy Texas Parks and Wildlife Department ©" with a year, and asks
that each credit be "appropriately placed" with what is reproduced. Its
text doesn't mention logos or trademarks.

**The rule on the form.** The Comptroller's guidelines (96-354, July
2023, from an earlier download) say: "If an annual report is required,
it must be completed on the form prescribed by TPWD and signed by the
property owner or their agent." Its footnotes cite 34 TAC §9.2003; I
didn't read the rule's own text.

**The spike** (section 5), in a scratch worktree at `c70cae0`, since
removed: `pdf` 3.13.1 (published 2026-09-19, publisher nfet.net) and
`pdfrx` 3.5.0 (2026-12-07, espresso3389.jp), Flutter 3.50.1, Dart
3.14.0, on the cloud machine (4 cores). **The second spike** (5.7,
2026-12-08), in a scratch worktree at `7ba1f8a`, since removed: `pdf`
3.13.1 again, LibreOffice 24.2.7, poppler's `pdftotext` and `pdftoppm`,
and pdfminer for reading a PDF's text and paths.

**Not checked.** Nothing ran on a phone: build times, memory and the
size PDFium adds to the APK are for the stories' device checks.
Whether an appraisal district accepts the copy can't be known from
here. The photos in the spike were synthetic and compress worse than
real ones. **Word's own page of the PWD-888 was not seen** (added
2026-12-08): no copy of Word is available here, so 14 of the form's
rows and its first three page breaks rest on a rule and not on a
measurement (5.7, Q226).

## 3. What is sound and stays

| What | Evidence | Why it matters to the report |
| --- | --- | --- |
| The owner and tract details the form asks for are rows already | `property_owners.dart` ("a mailing address and a phone for TPWD's forms"), `appraisal_accounts.dart` ("in one county's district"), `properties.dart` (`additionalCounties`) | Part I needs no schema |
| A year's plan is one function | `PropertyPlans.forYear` and `retiredIn` in `core/domain/dashboard.dart` | The cover's plan version, the summary and RPT-5's record read it |
| The summary exists | `buildYearDashboard` (the foundations review's 5.3: "the report's summary section already") | Section 3 of the package is a table over `YearDashboard` |
| Entries are sorted into counted, retired, outside the plan's years and unplanned | `classifyEntries` in `core/domain/entry_rules.dart` | "Work by activity", the form's boxes and the CSV's "Plan status" agree with Home |
| A place answers for a year | `featuresIn`, `boundaryIn` in `core/domain/map/map_views.dart` (D37) | "Logged on site", feature counts and the later map page read the year, not today |
| A file is its row id and hash, and its path is built from ids | `FileKey` in `core/domain/stored_files.dart` (D12) | A built PDF is one more kind of file |
| A backup takes every file the store would name | `BackupService` ("every file under the file store's folders") | Built reports are backed up by adding a folder |
| One write path, with a registry | `RowWriter`, `tableRegistry` (D5) | The new tables get stamps, history and, later, sync and roles in one place |
| One row per independent part of a shared setting | `map_symbol_choices` and `mapSymbolChoiceId` (D27) | The shape a year's answers take |
| RPT-11's three sentences are written once | `importantParagraphs` in `core/domain/about_texts.dart` | The cover page prints the same text |
| The app's version is a constant | `appVersion` in `core/app_version.dart` ("RPT-5") | The build's record |
| The share sheet and the document opener are interfaces | `ShareSheet.shareFile`, `DocumentOpener` | Sharing and opening a report need no new adapter |
| A JPEG copy of any size is one call | `DisplayCopyMaker.make` | The report's smaller photo copies |

## 4. Findings, ranked by the cost of fixing them later

| # | Finding | If built wrong, what it costs later |
| --- | --- | --- |
| P1 | The form can only be drawn by the app, and both its wording and its page are someone else's (revised 2026-12-08) | Every report already filed looks different from the next; the form's text and measurements have to be pulled out of code |
| P2 | A year's answers must be rows, one per field | A change of wire format after sync, and lost answers when two people edit |
| P3 | Only what a person wrote may be stored; the built PDF is the frozen copy | Stored copies of worked-out values go stale and must be migrated when a rule improves (census, the map) |
| P4 | `pdf` never finishes when long text sits inside a column or a table cell | A report that hangs on one user's long note, found in the field |
| P5 | The catalog and the form don't line up | The form's boxes stay empty for most plans, or the mapping is scattered through code |
| P6 | Headers and columns become permanent the day someone keeps a CSV | A renamed column breaks a spreadsheet someone built on it, and the Sheet (SYN-8) |
| P7 | A character the PDF font lacks is dropped without a word | A signed report with letters missing |
| P8 | The store and the local file table know two kinds of file | A rebuild of a local table, and reports missing from backups |
| P9 | The PDF is exactly as big as its photos | Reports too big to e-mail |

### P1. The form can only be drawn by the app

*Revised on 2026-12-08 for O62 and O63: choice A2 replaces A.*

**What.** TPWD publishes the PWD-888 as a Word 97 file with legacy form
fields (section 2). The approved packages are `pdf` (writes new PDFs),
`printing` (prints and shares them) and `pdfrx` (PDFium: shows, reads
and combines PDFs). None reads or writes Word. `pdf` has a hook for
loading an existing PDF (`PdfDocumentParserBase` in its
`src/pdf/document_parser.dart`) and no parser behind it, so it can't
draw onto another PDF's pages either.

**The choices.**

| Choice | Works offline on the phone? | What the reviewer sees | Verdict |
| --- | --- | --- | --- |
| A. Lay the form out afresh with `pdf`, with the app's own spacing and page breaks | Yes (first spike) | The form's title, parts, items and words in TPWD's order, but not TPWD's page: the spacing and the page breaks differ, and there is no logo | Was chosen on 2026-12-07; **replaced by A2** (O62) |
| A2. Draw the form to TPWD's measurements: every label, rule, box, band and page start where TPWD's page has it, the logo included, from a data file. A row grows when its answer is longer than its blank | Yes (second spike, 5.7) | TPWD's page, in a type with Arial's widths. A long answer makes its row taller and pushes the rest down, as in Word | **Chosen** (O62, O63) |
| B. Draw answers over pictures of the form's pages, made ahead of time | Yes (first spike) | TPWD's page with answers at fixed spots. An answer longer than its blank is cut off or must go to an added page, which O62 rules out. Nine page pictures add 1.7 MB to the app. Someone must export clean pages from Word at each revision, since LibreOffice's are wrong | Not recommended |
| C. Fill TPWD's Word file | No. Nothing approved writes Word 97 fields, and nothing turns Word into PDF on a phone | — | Not possible |
| D. The user fills TPWD's file by hand and the app makes only the evidence | Yes | TPWD's own form, then the app's package | **Kept as a fallback:** a build can leave the form pages out |

**Why it matters.** RPT-2 puts the filled-in form first, and the
Comptroller's guidelines say the report "must be completed on the form
prescribed by TPWD". A copy is a copy, however faithful; whether a
district takes it is that district's call. The owner chose the copy
that looks like TPWD's page (O62). The design keeps the remaining risk
small: the copy follows the form line for line and place for place, the
app never calls it official (6.10), and it can be left out.

**What A2 costs over A.** Three things, all in Sprint 6:

- **Measuring.** The page's geometry has to be taken from TPWD's files
  once per revision of the form and kept as data (6.4, S06-17). The
  revision in use dates from July 2008.
- **A small layout of the app's own.** `pdf`'s rows, columns and tables
  can't be made to land on another program's positions, and long text
  inside them never finishes (P4). So the form's pages are positioned
  by a pure function of the app's and only drawn by `pdf` (6.5, 6.7).
  That function is about rows, lines and page ends; it is not a word
  processor.
- **A test that compares** the app's blank form with TPWD's page (6.7).

**Recommendation.** D49. The form is a bundled data file
(`assets/forms/pwd_888.json`, 6.4) with permanent keys, the form's
number and revision, its source, the source file's hash and TPWD's
terms (D13, D39), and now its measured page. The app prints the whole
form, practices not done included, so a reviewer finds every line where
the form has it.

**Cost now or later.** Now: one data file, one measuring step, one
layout function and one painter. Later: every report already filed
would look different from the next, and the wording and the
measurements would have to be taken then anyway.

### P2. A year's answers must be rows, one per field

**What.** RPT-10 needs last year's written answers; the form has 476
fields, and two members will edit them once Drive sync exists. Nothing
stores an answer today.

**Why it matters.** SYN-4 merges field by field. One row per report
with the answers as JSON would be one merge field: two people who each
fill in a different practice would lose one set. A column per field
would be 476 columns and a migration at every form revision. D27
already names the shape for "a later setting that a property's members
share, and that has independent parts": a row per part, with a derived
id.

**Recommendation.** D50 and 6.2: `report_answers`, one row per property,
year and field key, id UUID v5 from the three.

**Cost now or later.** Now: one table. After sync: a wire-format change
(D6) and a merge of blobs that can't be done.

### P3. Only what a person wrote may be stored (H7)

**What.** Map-history's H7: "`properties.total_acres` and the owners and
accounts are current values". A 2024 report rebuilt in 2027 would name
2027's owners. The same question applies to everything the app works
out: which boxes are checked, the acres logged, the dates.

**Why it matters.** Two ways to go wrong. Storing a copy of every
worked-out value when a report is first opened freezes mistakes: a late
entry (LOG-8) or a fixed place (O50) would not reach the form, and when
census arrives its better figures would have to be migrated into old
answers. Storing nothing and keeping no file loses what was filed.

**Recommendation.** D51. The report is worked out each time from the
rows and the year's answers. An answer exists only where a person wrote
one, and it wins over the app's value. Each built PDF is kept as built,
with a `reports` row; that file is the frozen copy. The owner and tract
lines can be overridden for one year by an answer, which covers "the
owners were different in 2024" without a history of the property's
details. For a past year the review screen says the details are
today's.

**Cost now or later.** Now: nothing beyond P2's table and the file.
Later, if worked-out values had been stored: a migration each time a
rule improves, and two sources of truth.

A history of acres, owners and accounts by year stays out (section 12):
no requirement asks for it, and a year's answers give the report what
it needs.

### P4. Long text inside a column or a table cell never finishes

**What.** The spike's second test (5.2). In `pdf` 3.13.1 a text taller
than a page breaks across pages only when it is a direct child of the
page list with `overflow: TextOverflow.span`. Inside a column or a table
cell the layout loops forever: no error, memory growing, at 5,600
characters and up. Inside a row it throws. Entry notes may be 2,000
characters (`maxNotesLength` in `core/domain/entry_validation.dart`),
and in a narrow table column one would be taller than a page.

**Why it matters.** RPT-1's report must build for every user. A hang
that depends on how much someone wrote is found in the field, the week
the report is due.

**Recommendation.** D52 and D53. The page is a flat list of small
blocks made by a pure function. Text a person can make long is always
its own block. The build runs off the main isolate with a stop and a
time limit, and one test builds the longest allowed value of every
field.

**Cost now or later.** Now: a rule the first renderer story follows.
Later: every section's layout redone.

*Added on 2026-12-08.* The rule still holds under O62, and the form's
pages meet it another way: they use none of `pdf`'s rows, columns,
tables or page lists. The app's own function breaks an answer into
lines and places each line on a page; `pdf` only draws what it is
given. A row taller than a page is split between two lines, so no
answer can make something that has nowhere to go (6.7). The evidence
sections keep the block rule as written.

### P5. The catalog and the form don't line up

**What.** `practices.json` has 49 practices with `key`, `activity`,
`name`, defaults and references, and nothing about the form (the
foundations review's 5.6: the mapping is "added by the reports pass").
Section 7 lines them up: 42 catalog practices have one place on the
form (a few share an item), five could go in several items, two have
none, and two of the form's practices weren't in the catalog (S06-16
added them in catalog version 5). A practice
in the plan's own words (`catalogKey` null in `planned_practices.dart`)
has no place either.

**Recommendation.** The mapping lives in the form's file, not in the
catalog: each form item lists the catalog keys that belong to it
(6.4). The catalog can then change without knowing every form, and a
practice with no item, or with several, has one stated rule (6.6).

**Cost now or later.** Now: one list in a data file. Later: the same,
plus undoing whatever code guessed in the meantime.

### P6. Columns are permanent once kept

**What.** RPT-4's CSV, the report's tables and the later Activity Log
Sheet show the same records. Nothing lists their columns.

**Recommendation.** D54 and 6.9: one list per kind of record, with
permanent headers, added to only at the end.

**Cost now or later.** Now: one file. Later: a spreadsheet someone built
on last year's headers breaks.

### P7. A character the font lacks is dropped silently

**What.** The spike (5.3). With `pdf`'s built-in Helvetica, "Owner’s
gate" prints as "Owner s gate": the curly apostrophe Android keyboards
type is not in the font, and nothing is reported. With a bundled
TrueType font the usual punctuation and accents print, and an emoji is
still dropped silently.

**Recommendation.** D53: bundled fonts (Q224; yes, O64), and one pure
function that replaces what the font can't print with a visible mark
and tells the review screen.

### P8. Files: two kinds are known, and the report is a third

**What.** `FileKind` in `core/domain/stored_files.dart` has plan files,
documents and photos; `storedFileFolders` is `documents` and `photos`;
`file_states.kind` has a CHECK for `photo` and `document`.

**Recommendation.** 6.2 and 6.8: a `report` kind under `reports/`, and
v6 drops the list CHECK on `file_states.kind` (D17: a list that will
grow has none).

### P9. The PDF is as big as its photos

**What.** The spike (5.4): `pdf` embeds a JPEG as it is. 40 photos of
18.3 MB made an 18.3 MB PDF; at the display copies' 2,048 px they made
46.8 MB.

**Recommendation.** 6.7: the report makes its own 1,280 px copies, shows
the size, and advises above 20 MB.

## 5. The spike

Throwaway code, kept in the session's scratchpad under `rpt-spike/` and
not in the repository. Four scripts, run with `dart run` in a scratch
worktree with `pdf` and `pdfrx` added. A second spike on 2026-12-08
(5.7, under `rpt-rev/`) measured TPWD's page for O62.

### 5.1 The form laid out afresh

*Note of 2026-12-08: this was choice A, with the app's own spacing. O62
replaced its layout with TPWD's measurements (5.7, 6.7). What it showed
about `pdf` still holds: the speed, the size, the index placed after
the pages it lists, and text that can be read back.*

The form's first page and a half (the title, Parts I to III, the start
of Part IV with "Grazing management" and "Brush Management"), then 200
log entries as a table, then a cover with a page index.

| Asked for | Result |
| --- | --- |
| One page | With short answers, the title to "Brush Management" fit on one Letter page, a little more than TPWD's first page holds |
| A check box | Drawn as a square and a check with lines, so no font needs a box glyph. Checked and unchecked read clearly at 70 dpi |
| Wrapped text | Three long owner names wrapped to two lines on the "Owner’s Name" rule, and the rule moved down with them. Three account numbers with their counties fit the "Account Number" line |
| A long answer flowing to a second page | A 4,000-character "Additional Information" continued on page 2 inside its frame. With a 26,552-character one the form ran to 5 pages, built in 240 ms |
| A page index placed before the pages it lists | The cover was laid out last and inserted after the form (`Document.addPage(index:)`); its numbers and every footer's "Page 3 of 13" were right |
| Size | 64,887 bytes for 13 pages with three fonts embedded as subsets |
| Time | 531 ms the first time, then 162 to 274 ms |
| Text | `pdftotext` and PDFium both read every line back in order, so the PDF can be searched and copied from |

**What a reviewer at an appraisal district would see** (revised on
2026-12-08 for O62 and O63). TPWD's page: the logo at the top left, the
title, "Part I. Owner Information" to "Part V", each practice with its
box, each rule, shaded band and page start where TPWD's form has it,
the answers typed on the rules, and the certification and signature
lines on the last page. The footer is TPWD's: "PWD 888-W7000 (07/08)"
and the page number. Nothing on a form page comes from the app except
the answers. The typeface is Liberation Sans, which has Arial's widths
and slightly different letter shapes. The line "Laid out by Wildlife
Plan Tracker … Not a TPWD publication" of the first design is no longer
on these pages (6.10).

### 5.2 Which nestings let long text cross a page

Each case ran in its own isolate, stopped after 10 seconds.

| Where the long text sits | 2,520 characters | 5,600 | 16,800 | 84,000 |
| --- | --- | --- | --- | --- |
| A direct child, `overflow: span` | 1 page | 2 pages | 6 pages | 27 pages, 0.6 s |
| A direct child inside a frame's sides and padding, `overflow: span` | 1 page | 2 pages | 6 pages | 27 pages, 0.7 s |
| A direct child without `span` | 1 page | throws `PdfException` | throws | — |
| One paragraph per child, in a column | 1 page | 2 pages | 6 pages | — |
| Inside a column, with or without `span` | 1 page | **never finishes** | never finishes | never finishes |
| In a table cell | 3 pages | **never finishes** | never finishes | never finishes |
| In a row beside its label, `span` | 1 page | throws `PdfException` | throws | throws |

Two more facts for the renderer. `MultiPage` has a `maxPages` limit of
20 by default and throws when a widget keeps making pages past it, so
each section sets it deliberately. A frame that crosses a page break is
drawn as blocks that each draw the frame's sides.

### 5.3 Characters

The text "Owner’s gate — “north” 30°45′ ñ é ½ ☐ ✓ → 😀 日本":

| Font | Printed | Dropped, with no error |
| --- | --- | --- |
| `pdf`'s built-in Helvetica | "Owner s gate north 30°45 ñ é ½" | The curly apostrophe and quotes, the dash, the prime, the box, the check, the arrow, the emoji, the Japanese |
| Liberation Sans (TrueType) | "Owner’s gate — “north” 30°45′ ñ é ½ →" | The box, the check, the emoji, the Japanese |

### 5.4 Photos, the isolate and a stop

| Case | Result |
| --- | --- |
| 40 photos of 1,280 × 960 (18.3 MB of JPEG) | An 18.3 MB PDF of 20 pages in 579 ms |
| 120 of the same (54.8 MB) | 54.9 MB, 33 pages, 2.9 s |
| 40 photos of 2,048 × 1,536 (46.7 MB) | 46.8 MB in 963 ms |
| The 40-photo build in `Isolate.run` | 521 ms; the main isolate ran every one of its 16 ms ticks meanwhile |
| A build killed after 300 ms | Gone 7 ms later |

The synthetic photos are noisy, at 468 KB each for 1,280 px; a real
photo at that size should be smaller, by how much is for the device
check. The point holds either way: the PDF adds nothing to its photos
and takes nothing away.

### 5.5 Answers drawn over a picture of TPWD's page

Page 1 of LibreOffice's PDF as a 150 dpi gray JPEG (167 KB), with the
same answers drawn at coordinates read off the page.

- It works offline: the picture is an asset, and the page is 177 KB.
- The owner line shows "…Trustees of the" and stops. The account line
  stops after the second number. The blanks hold one line.
- LibreOffice drew each check box as a dash over an underscore, so an
  "X" beside it is the best the overlay can do. Clean pages would have
  to be exported from Word by hand at every revision.
- The page carries TPWD's logo, in an app that says it isn't affiliated
  with TPWD (RPT-11). *Note of 2026-12-08: the owner has since chosen to
  carry the logo (O63), so this no longer counts against the overlay.
  What rules it out is the cut-off answers: O62 wants a long answer to
  push the rest down.*

### 5.6 PDFium, for attached PDFs and for tests

`pdfrx_engine` 0.10.5 (the Dart half of `pdfrx`) with PDFium on the
cloud machine:

- It appended a 9-page PDF to the spike's 13-page report in 44 ms: 22
  pages, the appended ones unchanged.
- It drew a page at 150 dpi in 18 ms.
- It read page 1's text back in 10 ms.
- The PDFium library it fetched is 8.0 MB for Linux. What it adds to the
  APK is not measured.

This was `dart run`; whether the same loads under `flutter test` is for
the story to confirm.

### 5.7 Measuring TPWD's page (2026-12-08, for O62)

O62 asks for pages that match TPWD's. That needs a page to match, and
TPWD publishes none for this form. The second spike answers three
doubts: what LibreOffice's PDF can be trusted for, what the Word file
itself says, and whether `pdf` can put ink where another program did.
Scripts and outputs are in the scratchpad under `rpt-rev/`; the scratch
worktree is removed.

**What LibreOffice's PDF can be trusted for.** TPWD publishes the plan
form, PWD-885, both as a Word file and as its own PDF, made with Word.
LibreOffice 24.2.7's PDF of that Word file, compared with TPWD's PDF
word by word (1,556 words matched):

| | LibreOffice against Word |
| --- | --- |
| Where a word starts on its line, with no box before it | Within 0.3 pt (median 0.02 to 0.1) |
| After a box on the same line | 1.6 to 2.3 pt to the left for each box, because its box is narrower than Word's |
| Down the page | Rows are set closer: a word is 3 pt high at the foot of page 1, 20 pt on page 2 and 130 pt by page 10 |
| Page breaks | Ten pages, as Word; but 99 of the matched words are on another page. It ignores the file's page breaks, so "2. Erosion control" and every later section start partway down a page |
| Boxes | Broken marks |
| Field kinds | Its `.docx` export loses the boxes' borders; the count of "282 check boxes" in the first design came from its reading |

So LibreOffice's PDF is used for one thing: a cross-check of where a
label starts across the page, on lines with no box before it. It is
never the source of a vertical position, a box, a rule or a page break.

**What the Word file itself says.** Read from its bytes (the text, the
paragraph, row and character properties, and the fields' data), not
through a converter:

- Letter paper, 1-inch margins, the footer half an inch from the foot.
  The tables hang into both side margins.
- 13 tables with fixed column widths, 288 rows. Every row states a
  minimum height ("at least"); none states an exact one.
- **Six page-break characters, at the start of four rows:** "2. EROSION
  CONTROL", "3. PREDATOR CONTROL", "6. PROVIDING SUPPLEMENTAL SHELTER"
  and "7. CENSUS". The PWD-885 file has the same six in the same rows,
  and in TPWD's PDF each of those rows starts a page, shelter included,
  although 32.6 pt were free on the page before it.
- Of the 279 rows whose properties are in the main stream, 244 are
  marked "can't break across pages". (Nine rows keep theirs in another
  stream, not read.)
- "Keep with next" comes only from the heading styles of the Part I,
  Part II and Part IV lines. (Updated on 2026-12-08: S06-17 read every
  paragraph. It is also set on a paragraph inside Part III's first row,
  inside the "6. PROVIDING SUPPLEMENTAL SHELTER" row and on the form's
  last paragraph: six blocks in all, b5, b14, b29, b35, b226 and b328.
  And one row states no height, TPWD's notice. 6.7 has the rules.)
- **Type.** Everything visible is Arial: 11 pt regular, italic and bold;
  14 pt bold for the title; 9 pt bold italic for the "Submit this plan"
  line; 8 pt in the boxes and the footer; 7 pt for TPWD's notice.
  **One exception: the page number is Times New Roman, 12 pt.** Empty
  paragraphs between tables are 8 to 12 pt; they print nothing and
  take height. (Updated on 2026-12-08: two blanks are Times New Roman
  too, so the blank form is as described but two answers are not Arial.
  The year's blank has no font of its own and takes the document's:
  Times New Roman 10 pt bold. The account number's is Times New Roman
  12 pt regular; TPWD's PDF of the PWD-885 prints its account number
  that way. S06-17, readings 4 and 1; 6.7 says how they print.)
- The seven activity heading rows are shaded light gray (`E0E0E0`).
- The fields are as section 2 lists them: 280 bordered boxes, 167
  blanks, 29 that print nothing.
- **One picture, TPWD's logo:** a PNG of 669 × 669 pixels, one bit per
  pixel, 3,240 bytes, at byte 343 of the file's `Data` stream, SHA-256
  `cc5d2b8202ff4fb91cc7a75d5e5e30af82918537f994e26d84c30b668cb64a0b`.
  It is placed 47.2 pt square. The `image1.png` in LibreOffice's `.docx`
  conversion is the same bytes.
- Word's own count of pages, stored in the file: 9.
- No positions. Word works those out when it opens the file.

**TPWD's PDF of the PWD-885 is Word's page for most of the PWD-888.**

- Compared table by table (rows, minimum heights, cell widths, borders,
  labels, fields), the PWD-888's Part IV is the PWD-885's Part VIII:
  five tables and 263 rows with no difference but the fields' names.
  Part I's table, the account number box, the signature block and
  TPWD's notice are the same too, and the title row has the same
  height. That is 274 of the PWD-888's 288 rows.
- Only the PWD-888 has Part II's table (9 rows), Part III's (4 rows)
  and Part V's box (1 row), and its title cells have other widths.
- In TPWD's PDF a row's top and bottom can be read to 0.06 pt, because
  Word drew the side borders one row at a time. The PDF also gives each
  label's start and baseline; the rules as drawn (0.24, 0.48, 0.72,
  0.96, 2.22 and 3.0 pt); the shading (gray 0.879); the footer (the
  form's number at x 72, baseline 744.96; the page number centered on
  306, baseline 748.68; a period on a line of its own at 754.2); and
  the logo's box (x 50.4, y 72.0, 47.5 pt).
- **A box, as Word draws it:** 9.84 pt wide and 10.14 pt high outside,
  with a 0.48 pt line, its bottom edge 2.3 pt below the line's
  baseline, and one space before its label.
- **A row's height, as Word sets it:** the greater of its stated
  minimum and its content, plus the width of its top border. Part I's
  rows state 19.75, 17.5, 17.5, 21.1, 22.25 and 17.25 pt and measure
  19.74 (under a 2.28 pt border), 17.70, 17.76, 21.36, 22.50 and 17.52
  (each with the 0.24 pt rule above it). A row holding one 11-point line
  and a smaller minimum measures 14.88 pt: the line's 12.6 and a
  2.28 pt border.
- Word's pages end between 687 and 716 pt down a page whose text area
  ends at 720. Each break is where the next row would not fit whole, or
  at one of the four forced starts.

**What follows for the PWD-888's nine pages.**

| Page | Content | Basis |
| --- | --- | --- |
| 1 | Title, Parts I to III | Part I and the title from TPWD's PDF; Parts II and III by the height rule |
| 2 and 3 | Part IV's heading and habitat control | The PWD-885's pages 3 and 4, row for row, if "Part IV" heads page 2 as "Part VIII" heads the PWD-885's page 3 |
| 4 | Erosion control | The PWD-885's page 5: a forced start |
| 5 | Predator control, supplemental water | The PWD-885's page 6: a forced start |
| 6 | Supplemental food | The PWD-885's page 7: it follows a full page |
| 7 | Supplemental shelter | The PWD-885's page 8: a forced start |
| 8 | Census | The PWD-885's page 9: a forced start |
| 9 | The end of census, Part V's box, the certification, the signature lines, TPWD's notice | Rows from TPWD's PDF; Part V's box by the height rule |

Pages 4 to 8 are certain. **Where page 1 ends is not.** By the height
rule its content runs to about 713 pt and "Part IV" heads page 2. If
Word did not add the border to Part II's and Part III's rows, it would
run to about 688 pt and the heading would stay on page 1, which moves
every row of pages 2 and 3 by about 22 pt. Only Word's own page of the
PWD-888 settles it (Q226).

**Drawing to the measurements.** Every text run (613) and filled shape
(4,746) of TPWD's ten PWD-885 pages was taken with its position and
drawn with `pdf` 3.13.1's plain canvas calls (`drawString`, `drawRect`,
`drawImage`) on fixed Letter pages: Liberation Sans in four faces at
the nominal sizes, the page numbers in Liberation Serif, the logo from
the Word file's PNG. Read back with `pdftotext -bbox` and compared with
TPWD's PDF:

| Measure | Result |
| --- | --- |
| Words on the same page as TPWD's | 1,698 of 1,698 |
| Where each word starts | Median 0.04 pt off; 99% within 0.33 pt; worst 0.51 pt |
| Where each word ends | Worst 0.65 pt, the last word of a 430 pt line |
| Baselines | Within 0.06 pt |
| Time and size | 265 ms; 95 KB for ten pages with five fonts |
| Page 1 as a picture at 110 dpi, laid over TPWD's | Of TPWD's 69,788 dark pixels, one has no dark pixel of the app's within one pixel |

The small differences are Word's: its PDF sets 11-point type at
10.98 pt and rounds each letter to the printer's grid. On pages 3, 5
and 10 the spike did not read every shape (1.2%, 1.3% and 7.9% of
TPWD's dark pixels had no counterpart; all the text did). Which shapes
is for S06-17.

**Not shown.** A row growing (6.7's rule involves nothing of `pdf`'s),
and the PWD-888's own pages 1, 2, 3 and 9 beside Word's.

## 6. The design

### 6.1 What the user does

For the analyst. The texts are suggestions; nothing stored depends on
them.

**Getting there.** "Annual report" opens from Home (for the year the
year selector shows) and from Property details' Annual report section.
The route names the property and the year (D25, D28: opening it selects
the property). The year list is the year selector's
(`selectableYears`), the current year included, since a report can be
reviewed in December. A future year is not offered.

**The report screen for a year** has four parts, top to bottom.

1. **"Before you build":** the advice list (6.10), each item with what
   to do. Empty when there is nothing to say.
2. **The form,** by part, as the PDF will print it (RPT-9):
   - Part I's lines, each with where it came from ("From property
     details") and a link to Property details;
   - Part II's seven boxes, each with the app's reading beside it ("Met",
     "In progress: 40 of 60 acres", "Unplanned work only");
   - Part III;
   - Part IV by activity. Items with work this year or an answer come
     first, open. The rest of the form is under each activity's "Not
     done this year (n)", closed, and any of it can be opened and
     checked;
   - Part V: what will be attached, and the note that the signature and
     date are left blank for signing.
   Every value shows its source: "From your log", "From the map", "From
   property details", "You wrote this", or "Copied from 2025".
3. **The package:** which sections it will have, how many photos and
   documents, about how big, and "Leave the form pages out" (P1's
   fallback).
4. **Built reports:** each with its date, plan version, app version,
   pages and size (RPT-5), and "Open", "Share", "Mark as filed" and
   "Delete". Then "Build PDF" and "Export CSV".

**Editing** (RPT-9). Tapping an item opens its editor: a form (D31,
D42) with the item's fields. A field shows the app's value until the
user types or checks; then "Use the app's value" puts it back. Save
writes only the fields that changed (D41), each as its own answer row.
Leaving with changes asks first.

**Starting from last year** (RPT-10). When the year has no answers and
an earlier year does, the screen offers "Start from 2025's answers".
Later, "Copy answers from 2025" in the menu fills only what is still
unanswered. Each copied answer shows "Copied from 2025" until the user
edits it or taps "Keep". Until then it gives way to a value the app has
for this year (D13-1). The advice list counts those not yet looked
at. What copies and what doesn't is in 6.6.

**Building.** "Build PDF" shows progress and "Stop". Leaving while it
builds asks first (D43: a build in progress is unsaved work). When it
finishes, the new report is at the top of the list. A failed or stopped
build leaves nothing.

**CSV.** "Export CSV" writes the year's entries and opens the share
sheet (6.9).

### 6.2 Schema v6

Two shared tables and one change to a local table. Names are permanent
(D6).

**`report_answers`**: what a person answered for one field of one year's
report.

| Column | Type | Role (D5) | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | `reportAnswerId(propertyId, year, fieldKey)`: `derivedId(['report_answers', propertyId, '<year>', fieldKey])` (D1). Two phones that answer the same field make the same row |
| `created_at`, `created_by` | | set once | |
| `updated_at`, `updated_by`, `deleted_at` | | shared | The app never deletes an answer; "Use the app's value" writes null (D27) |
| `property_id` | text, references `properties` | set once | D14 |
| `year` | integer | set once | The report's year |
| `field_key` | text | set once | The field's permanent key, such as `pwd888.part3.member` (6.4). CHECK: not blank. No list CHECK (D17) |
| `value` | text, nullable | shared | Null: no answer, the app's value applies. Empty: blank on purpose. A check box holds `yes` or `no`. A `choice` holds the key of one of its options as the form's file has it (`yes` or `no` for all eight of the PWD-888's), or is empty for neither box, on purpose. Anything else is the text. No CHECK. (Updated on 2026-12-08: the `choice` sentence, Q228; "What a value holds", below) |
| `copied_from_year` | integer, nullable | shared | Set by "Start from last year"; cleared when a person edits or keeps the answer |

- Merge group: `{value, copied_from_year}`, so a merge can't leave one
  phone's text marked as another's copy.
- No UNIQUE constraint (D8); the id makes a second row for a field
  impossible from this app.
- Index `report_answers_property_year` on `(property_id, year)`.
- History: `historyColumns: {'value'}`. An answer is a written, signed
  statement, and SYN-4 keeps the earlier value in the record's history.
- Rules for the registry (`RowRule`): the id is the derived one; a row
  whose `field_key` this build's form doesn't know, or whose `value`
  isn't one its field can hold, is kept, read as no answer and never
  rewritten (D16).

**What a value holds** (updated on 2026-12-08: Q228; a wire format, D6,
once v0.6.0 ships).

| The key is | `value` |
| --- | --- |
| A `check` field | `yes` or `no`. `no` is "not checked, on purpose" |
| A `choice` field | One option's key, exactly as the form's file spells it, or empty for "neither box, on purpose". Option keys are permanent like field keys: never renamed, reused or given a new meaning. The eight choices of the PWD-888 are Yes and No pairs with the keys `yes` and `no` |
| A `text` or `longText` field | The text; empty is "blank on purpose" |
| `pwd888.item_for.<catalogKey>.<itemKey>` (6.6) | `yes` or `no`, as a `check` |
| `package.document.<documentId>` (6.4) | `yes` or `no` |

- **Why the option's key and not its label or its place:** the label is
  TPWD's wording, which a revision can change, and the order of the
  boxes differs from field to field (water diversion's "Vegetated:"
  prints No first). `test/support/forms/pwd_888_keys_v1.txt` already
  pins each choice's option keys beside its key, so an option can only
  be added.
- **Why a `choice` may be empty:** a choice copies forward. "Use the
  app's value" writes null, and null is what "Copy answers from 2025"
  fills again; an owner who wants neither box this year needs a value
  that stays. It is what empty already means for a text. A build that
  doesn't know it reads it as no answer and prints the same thing:
  neither box (D16).
- A `check` is never empty: its "blank on purpose" is `no`.

**`reports`**: one row per PDF built (RPT-5).

| Column | Type | Role | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | UUID v4, made before the file is saved under it (as photos do) |
| `created_at`, `created_by` | | set once | When it was built and by whom: RPT-5's date |
| `updated_at`, `updated_by`, `deleted_at` | | shared | "Delete" is a soft delete (D3); the file goes later, by the sweep |
| `property_id` | text, references `properties` | set once | D14 |
| `year` | integer | set once | |
| `plan_version_id` | text, nullable, references `plan_versions` | set once | The version that counts for the year (`versionForYear`); null with no plan in effect |
| `app_version` | text | set once | `appVersion`. CHECK: not blank |
| `form_revision` | text, nullable | set once | The form's revision as its file gives it ("07/08"); null when the form pages were left out |
| `sections` | text | set once | A JSON list of section keys in the package, in order (6.5). CHECK `json_valid`; no list CHECK (D17) |
| `page_count` | integer | set once | CHECK > 0 |
| `size_bytes` | integer | set once | CHECK > 0 |
| `content_hash` | text | set once | SHA-256 in lowercase hex, 64 characters: with the id, the file's identity (D12) |
| `filed_on` | text, nullable | shared | A work date `YYYY-MM-DD` (D2): "Mark as filed". CHECK on the date's form. It is what a later Drive folder names "2026 Annual Report.pdf" when a year has several builds |
| `drive_file_id` | text, nullable | shared | As `photos.drive_file_id` |

- No merge groups, no UNIQUE, index `reports_property_year` on
  `(property_id, year)`. No history beyond the row.
- The file is `reports/<propertyId>/<id>.pdf`, built from ids (D12).
  What this phone holds of it is a `file_states` row of kind `report`.

**`file_states`** (local): the CHECK on `kind` that lists `photo` and
`document` becomes "not blank" (D17), so `report` and any later kind
need no rebuild.

**In code, with S06-1:** `FileKind.report` (extension `pdf`, folder
`reports`), `reports` added to `storedFileFolders`, `reportAnswerId` in
`core/domain/ids.dart`, both tables in the registry and in
`wire_names_test.dart`.

**What v6 leaves out, on purpose:** a row per year's report (there is
nothing to say about a year that an answer or a build doesn't say); the
worked-out form values (P3); a copy of the owner and tract details per
build (the PDF is the copy); a column for which documents go in (it is
a year's choice, so it is an answer, 6.4); anything for census.

### 6.3 The migration from schema v5

`_from5To6`, with the steps `map-history.md` section 11 lists for v5
(`make-migrations`, the generated schema test, a data test beside
`test/drift/app_database/migration_v4_to_v5_test.dart`):

1. Create `report_answers` and its index.
2. Create `reports` and its index.
3. Rebuild `file_states` with `TableMigration`, every value copied
   unchanged, for the changed CHECK.

No row is created and no existing value changes, so D9's "derives the
ids of rows it creates" has nothing to do. Sprint 6 has no other schema
change (D9: one per sprint); anything a Sprint 6 story finds it needs
stored joins `_from5To6` before S06-1 is merged.

(Updated on 2026-12-08: this paragraph replaces "An older app refuses a
v6 backup as 'made by a newer version' before it looks at a `reports/`
path", which was wrong; QA's round 1, observation 1.)

**An older app and a newer backup.** v0.5.0 calls a v6 backup that holds
a built report "damaged or unsafe". `prepareRestore` in
`core/data/backup_service.dart` runs `checkBackupListing` on the zip's
names before it reads the manifest, and that check refuses any name
`FileKey.tryParse` doesn't know (`isBackupEntryName` in
`core/domain/backup.dart`), so a `reports/…` path is refused as
`damaged` before `checkBackupManifest` ever compares the schema version.
A v6 backup with no report file gets the right answer, "made by a newer
version". v0.5.0 can't be changed: v0.6.0's release notes say that a
backup made with v0.6.0 is restored with v0.6.0 or later, and that an
older version may call it damaged.

From v0.6.0 a restore asks "is this from a newer version?" first (D56,
proposed; section 9, "Changes proposed on 2026-12-08"):

1. The zip's size against the limit; the listing.
2. The manifest and the database are there, else `notBackup`. The
   manifest's entry is a plain file listed once, else `damaged`.
3. The manifest is read with its own size limit
   (`manifestSizeLimit`) and parsed. Not a manifest: `damaged`.
4. **Its `format` and schema version are compared with this build's.
   Above either: `newerVersion`, and nothing else is judged.**
5. Only then the other names, kinds and sizes (the rest of
   `checkBackupListing`) and the manifest against the listing (the rest
   of `checkBackupManifest`).

Nothing is unpacked before step 5 passes, so no safety check is lost:
steps 2 to 4 read one entry of bounded size. A damaged or hostile zip
that claims a later version is told to update the app, which changes
nothing on the phone. The other half of the rule is the writer's:
**whatever a later version adds to what a backup may hold (a folder, a
kind of file, an entry) comes with a higher schema version or backup
`format`,** as v6 came with `reports/`. A test holds it: the set of
names `isBackupEntryName` takes is pinned per schema version.

### 6.4 The form as data

*Revised on 2026-12-08 for O62 and O63: the file gains the form's
measured page (`layout`) and names the logo.*

`app/assets/forms/pwd_888.json`, read by a parser in `core/catalog/`
(D13: `format`, `version`; the bundled file is the fallback if a
download ever replaces it). It has two halves under one `version`:
**what the form asks** (`parts`: items, fields, keys and fill rules)
and **what its page looks like** (`layout`: the measured page). The
logo is a second asset beside it,
`app/assets/forms/pwd_888_logo.png`.

```json
{
  "format": 1,
  "version": 1,
  "form": "pwd888",
  "number": "PWD 888-W7000",
  "revision": "07/08",
  "source": {
    "name": "Texas Parks and Wildlife Department: Wildlife Management Annual Report (PWD-888)",
    "url": "https://tpwd.texas.gov/publications/pwdforms/media/pwd_888_w7000_wildlife_management_appraisal_report.doc",
    "sha256": "9c7675501badc52a353ca15bf9110466c88c928f8f25019b7ce389bd0079ac96",
    "retrieved": "2026-12-07",
    "credit": "Information courtesy Texas Parks and Wildlife Department © 2008",
    "terms": "TPWD's copyright policy (https://tpwd.texas.gov/site/policies/copyright-policy, read 2026-12-07): noncommercial use with full credit; nothing sold without TPWD's written permission. Carried on the owner's decision O63 while TPWD's permission is looked into."
  },
  "logo": {
    "asset": "assets/forms/pwd_888_logo.png",
    "sha256": "cc5d2b8202ff4fb91cc7a75d5e5e30af82918537f994e26d84c30b668cb64a0b",
    "pixels": [669, 669],
    "from": "The picture inside the source file (its Data stream, byte 343), byte for byte",
    "credit": "Artwork courtesy Texas Parks and Wildlife Department © 2008"
  },
  "layout": {
    "page": { "width": 612, "height": 792, "top": 72, "bottom": 720 },
    "footer": [
      { "text": "PWD 888-W7000 (07/08)", "x": 72, "y": 744.96, "font": "Arial", "face": "regular", "size": 8 },
      { "pageNumber": true, "center": 306, "y": 748.68, "font": "Times New Roman", "face": "regular", "size": 12 },
      { "text": ".", "x": 72, "y": 754.2, "font": "Arial", "face": "regular", "size": 8 }
    ],
    "blocks": [
      {
        "id": "b314",
        "height": 14.88,
        "basis": "measured",
        "startsPage": false,
        "canSplit": false,
        "draw": [
          { "side": 52.86, "thickness": 2.22, "gray": 0 },
          { "side": 565.86, "thickness": 2.22, "gray": 0 },
          { "rule": [337.08, 548.64], "y": 0, "thickness": 0.24, "gray": 0, "hold": "top" },
          { "text": "Additional Information:", "x": 66.19, "y": 12.53,
            "font": "Arial", "face": "italic", "size": 11, "hold": "bottom" },
          { "blank": "pwd888.census.miscellaneous.additional", "x": 183.9, "y": 12.48, "width": 359.7,
            "font": "Arial", "face": "regular", "size": 11, "hold": "bottom", "room": 12.65 }
        ]
      }
    ]
  },
  "parts": [
    {
      "key": "part4.habitat",
      "activity": "habitatControl",
      "title": "1.  HABITAT CONTROL",
      "items": [
        {
          "key": "habitat.brush_management",
          "title": "Brush Management.",
          "catalogKeys": ["brush_management"],
          "fields": [
            { "key": "checked", "kind": "check", "fill": { "rule": "workLogged" } },
            { "key": "acres", "kind": "text", "label": "Acres to be treated:",
              "fill": { "rule": "loggedAmount", "unit": "acres" } },
            { "key": "mechanical", "kind": "check", "label": "Mechanical", "carry": true,
              "fields": [
                { "key": "grubber", "kind": "check", "label": "grubber", "carry": true }
              ] },
            { "key": "additional", "kind": "longText", "label": "Additional Information:",
              "carry": true, "fill": { "rule": "workSummary" } }
          ]
        }
      ]
    }
  ]
}
```

- **Keys.** A field's full key is the form, the item and the field,
  joined with dots: `pwd888.habitat.brush_management.mechanical.grubber`.
  Lowercase letters, digits, `_`, `-` and dots. A key is never renamed,
  reused or given a new meaning (D6). A new revision of the form adds
  keys and marks dropped ones; it never renumbers.
(Updated on 2026-12-08: the example's `layout` now uses the names
S06-17 built, with one real block; `room` is this pass's addition.)

- **Kinds:** `check` (one of the form's boxes), `text` (up to 200
  characters), `longText` (up to 2,000) and `choice` (one of several
  boxes, such as Yes or No). The kinds can grow: one this build doesn't
  know is shown as its label and left for the user (D16). (Updated on
  2026-12-08: a `choice` lists its `options`, each with a `key`, its
  `label` and its box; an answer stores the option's key, 6.2.)
- **`fill`** names one of a few rules the app knows (6.6). A rule this
  build doesn't know fills nothing.
- **`carry`** says whether "Start from last year" copies the answer.
- **`catalogKeys`** is the catalog-to-form mapping (P5).
- **Positions are data** (2026-12-08; this replaces "Structure, not
  positions"). `layout.blocks` lists the form from top to bottom. Each
  table row, and each paragraph outside a table, is a block, with:
  - its `height` on TPWD's blank page, in points, and whether that was
    `measured` from TPWD's PDF or `computed` by the height rule (5.7);
  - whether it `startsPage` (the four rows the Word file starts on a
    new page), whether it `canSplit` across a page end, and whether it
    stays with the next block (the Part headings);
  - what is drawn in it, each placed from the block's top left: a
    label (its text, where it starts, its baseline, its face and size),
    a blank (the field's key, where its answer starts, the width the
    answer may fill, its type), a box (the field's key, and for a
    `choice` which option it is; its corner and size), a rule, a side
    border, a shaded band, the logo;
  - for each drawn thing, whether it holds to the block's top or its
    bottom. Word's cells are mostly bottom-aligned, and this says what
    moves when a row grows (6.7).

  (Updated on 2026-12-08, from S06-17's measured file and this pass:)
  - **`hold` has four values:** `top`, `bottom`, `center` and
    `stretch`. `center` is Word's vertically centered cell: Part I's
    rows, 14 labels and 7 blanks. `stretch` is for a thing with a top
    end and a bottom end (an upright rule, a band): its top end keeps
    its distance from the block's top and its bottom end from the
    block's bottom. A `side` always stretches and carries no `hold`.
  - **An upright rule that runs the height of its block must say
    `stretch`.** Today the measuring script marks an upright rule `top`
    or `bottom` by where its middle is (`_hold_at` in
    `tool/forms/measure_page.py`), so 40 upright rules that run from
    just under their block's top to its bottom say `bottom`; 30 of
    them are the outer borders of 15 rows that hold a blank (b8 to b12
    of Part I among them), and two more in b303 run from 4.5 pt down to
    the bottom. Moved down with the row's bottom when the row grows,
    each would leave a gap in the form's border as tall as the growth.
    The blank form can't show this, so the reference table doesn't
    catch it. The script is to mark an upright rule `stretch` when its
    top end is in the block's top half and its bottom end in the bottom
    half (a band that runs its block's height is already marked so).
  - **A blank carries `room`:** the height, in points, its answer may
    take before the row has to grow (6.7, "answers"). It is the row's
    inner height less whatever else is in the blank's cell, which the
    measuring script's model of a row already works out (`inner` and
    each cell's `content` in `layout_row`, `tool/forms/word_model.py`).
    A layout without it is read as one line's pitch.
  - **A block may also carry** `keepWithNext` (six blocks),
    `spaceBefore` (one, b14: 12 pt) and `floating` (two rows, b4 and
    b322, with height 0). 6.7 says what each does.
  - **A label, a blank and a footer item name their type as Word
    does:** `font` is `Arial` or `Times New Roman`, `face` is
    `regular`, `bold`, `italic` or `boldItalic`, `size` is the nominal
    size in points. The app maps them to its bundled files (6.7).

  No page number and no position on a page is stored. Pages come from
  flowing the blocks (6.7), and the tests hold the result to TPWD's
  pages. The numbers in the example above are for illustration.
- **The wording** is in the file twice, for two readers. `layout` has
  every word the page prints, where it prints: the title lines, each
  part's instruction, every label, the certification sentence and
  TPWD's notice. `parts` has each item's and field's label as the
  review screen shows it. The field keys tie the two together.
- **The 29 one-point fields** of the Word file print nothing and are not
  in the file.
- **Tests on the bundled file:** it parses; keys are unique; every
  `catalogKeys` entry is a key in `practices.json`; the fields of
  `parts` account for the form's 280 boxes and 167 blanks (a `choice`
  takes one box for each option), and `layout` draws each of them
  exactly once and nothing else with a key; there are four page starts;
  the logo asset's bytes have the hash the file gives; the credit is in
  About (D39).

**How the page is measured** (2026-12-08; 5.7 has the evidence).

| Taken from | What it gives | Not used for |
| --- | --- | --- |
| TPWD's Word file, read from its bytes | The order and the wording; each table's columns; each row's stated minimum height; the borders and shading; each run's face and size; which field is a box and which a blank; which rows start a page, may split or stay with the next; the logo; the paper and margins | Where a line ends up on the page: Word works that out when it opens the file |
| TPWD's own PDF of the PWD-885 | For the 274 rows the two forms share: each row's height, each label's start and baseline, the boxes, the rules as drawn, the shading, the footer | The 14 rows only the PWD-888 has |
| The height rule of 5.7 | Those 14 rows, marked `computed` | — |
| LibreOffice's PDF of the PWD-888 | A cross-check of where labels start across the page, on lines with no box before them | Anything vertical, any box or rule, any page break |
| Word's own PDF of the PWD-888 (Q226), when it arrives | The 14 rows, which become `measured`; pages 1 to 3 and 9, checked end to end | — |

The measuring is done by scripts kept in `tool/forms/`, as
`tool/catalog/` and `tool/counties/` keep theirs. They fetch TPWD's
files by address, check each against its SHA-256 (section 2), and write
`docs/design/data/forms/pwd-888-measured.json`: every block with its
height, its basis and what is drawn in it. A generator then builds the
asset's `layout`, and the tests' reference table, from that file and
the hand-written list of fields. TPWD's files themselves are not
committed (O61); what is committed is the wording and the numbers taken
from them, and the logo (O63). A new revision of the form is a new
measurement and a new `version`.

**The logo** (2026-12-08, O63).

- **Where it comes from:** the picture inside TPWD's Word file, byte for
  byte (5.7). It is what the form itself prints: a black square with
  "TEXAS / PARKS & / WILDLIFE" in white. A logo from TPWD's website
  would be a different picture, in color, with terms of its own, and
  would not match the page.
- **How it ships:** as `assets/forms/pwd_888_logo.png`, unchanged, with
  its hash, its source and TPWD's terms in the form's file (D13, D39).
  A test checks the asset against the hash. About's data sources name
  the form "and TPWD's logo as the form prints it", with the credit
  lines, built from the file.
- **The credit lines.** TPWD's policy gives one for wording used
  verbatim ("Information courtesy Texas Parks and Wildlife Department ©"
  and a year) and one for graphics ("Artwork courtesy …"), each to be
  "appropriately placed" with what is reproduced. The file carries
  both, with the form's year, 2008; S06-2 checks the year against the
  policy's wording. Both print on the report's cover (6.10), so they
  travel with the PDF, and stand in About. The policy's text says
  nothing about logos or trademarks as such; whether the logo needs
  more than the credit is what the owner is asking TPWD (O63).
- **Where it is used:** on the form's first page, at the form's size
  and place (47.2 pt square, top left), and nowhere else: not in the
  app's screens, its icon, the cover page or About. A test scans for
  any other use of the asset.
- **If TPWD says no:** taking the `logo` entry out of the file leaves
  its place empty and moves nothing else. That is a data change.

**The file's names, format 1** (updated on 2026-12-08: QA's round 1,
observation 5). A downloaded file passes the same parser (D13), so every
name below is the file's format and is never renamed or given a new
meaning (D6); a later `version` may add names. Read from the bundled
file at `62bc55d`; "?" marks an optional name.

| Where | Names |
| --- | --- |
| The file | `format`, `version`, `form`, `number`, `revision`, `source`, `logo`?, `catalogNotOnForm`? (catalog practices with no item on the form), `layout`?, `parts` |
| `source` | `name`, `publisher`, `title`, `code` (About's row is built from these three), `url`, `sha256`, `retrieved`, `credit`, `terms` |
| `logo` | `asset`, `sha256`, `pixels`, `from`, `credit` |
| A part | `key`, `title`, `items`, `activity`? (one of the seven enum names), `note`? (an instruction TPWD prints with it) |
| An item | `key`, `title`, `catalogKeys`?, `fields`?, `note`? |
| A field | `key`, `kind`, `label`?, `group`? (TPWD's heading over a set of boxes, such as "Seeding Method:"), `wordField`? (its place among the Word file's 476 fields, which ties it to the page), `carry`?, `fill`?, `options` (a `choice` only), `fields`? (its details) |
| An option | `key`, `label`, `wordField` |
| `fill` | `rule`, and by rule `unit`, `number`, `featureType`, `activity`, `catalogKeys`, `scope` (6.6 lists the rules) |
| `layout` | `page` (`width`, `height`, `top`, `bottom`), `footer`, `blocks` |
| A footer item | `text` with `x`, or `pageNumber` with `center`; and `y`, `font`, `face`, `size` |
| A block | `id`, `height`, `basis` (`measured` or `computed`), `startsPage`, `canSplit`, `draw`, `keepWithNext`?, `spaceBefore`?, `floating`? |
| A drawn thing, by its first name | `text` (`x`, `y` its baseline, `font`, `face`, `size`, `hold`); `blank` (the field's full key; `x`, `y`, `width`, `font`, `face`, `size`, `hold`, `room`); `box` (the field's full key, `option`? for a `choice`; `x`, `y`, `width`, `height`, `line`, `hold`); `rule` (`[x0, x1]`; `y`, `thickness`, `gray`, `hold`); `side` (`x`; `thickness`, `gray`); `vrule` (`x`; `y` as `[top, bottom]`, `thickness`, `gray`, `hold`); `band` (`[x0, x1]`; `y` as `[top, bottom]`, `gray`, `hold`); `logo` (`[x, y, width, height]`; `basis`? when it differs from its block's) |

Reading it (D16), for S06-10, which adds the layout's types to the
parser: a property this build doesn't know is ignored; a drawn thing
whose first name it doesn't know is skipped; a `hold`, `font` or `face`
it doesn't know reads as `top`, `Arial` and `regular`; a block or a
known drawn thing without its required numbers makes the file
unreadable, and the bundled file is used (D13).

**Answers that aren't the form's fields** (updated on 2026-12-08: Q228,
and O68, which removed `package.include_form`):

- `package.document.<documentId>` (`yes` or `no`: whether a document
  goes into this year's package), under its own first segment.
- `pwd888.item_for.<catalogKey>.<itemKey>` (`yes` or `no`: whether the
  plan's practice with that catalog key belongs in that item this
  year; 6.6). It is about this form's items, so it sits under the
  form's segment. `item_for` is therefore reserved: the parser refuses
  a part or item whose key is, or starts with, `item_for`.

### 6.5 The model, and where the code lives

*Revised on 2026-12-08: the form's pages get a layout step of their own.*

```
rows ──► ReportInputs ──► buildYearReport ──► YearReport ──┬─► layoutForm ────► form pages ──┐
                                   │              │        │   (positioned lines, rules,     ├─► ReportRenderer ──► PDF
                                   │              │        │    boxes; fonts' widths in)     │
                                   │              │        └─► layoutReport ──► blocks ──────┘
                                   │              ├──► the review screen
                                   │              └──► entry columns ──► CSV text
                                   └── pure: year and today are passed in (D2, D37)
```

- **`ReportInputs`** is plain values read in one database transaction by
  a service: the property, its owners and accounts, the names of its
  counties, the saved plan versions and practices, the year's entries
  with their features, photos and documents, the done marks, the year's
  features and boundary (D37), the year's answers, the form and the
  catalog.
- **`buildYearReport(inputs, year:, today:)`** in
  `core/domain/report/` returns a `YearReport`: the filled form (every
  part, item and field with its value, its source, the app's value when
  an answer overrides it, and whether it was copied), the sections, and
  the advice list. It reuses `buildYearDashboard` and `classifyEntries`
  and reads no clock.
- **Sections** have permanent keys: `form`, `cover`, `summary`, `work`,
  `census`, `map`, `photos`, `documents`, `expenses`. A section with
  nothing behind it is not in the model, the index or the build's
  `sections` list. Census, the map and expenses are absent in Sprint 6.
  When census ships, the model gains the section and old `reports` rows
  still say truthfully what their file holds.
- **`layoutForm(form, values, fonts)`** (2026-12-08) returns the form's
  pages: for each page, the lines of text, rules, boxes, bands and the
  logo, each with its place in points. It takes the form's file, the
  filled form's value for each field and the fonts' widths as plain
  values, flows the form's blocks onto pages and grows a row whose
  answer is longer than its blank (6.7). It is pure, so "the page
  matches TPWD's" and "a long answer pushes the rest down" are tested
  without a PDF.
- **`FontMetrics`** (2026-12-08) is a small pure reader of a font
  file's own tables (`cmap`, `hmtx`, `head`): which characters the font
  has and how wide each is. `layoutForm` breaks lines with it, the
  printable-text function (6.7) takes its coverage from it, and a test
  holds its widths equal to what `pdf` measures, so what is laid out
  and what is drawn can't disagree. (Updated on 2026-12-08: it also
  reads `hhea`, which `hmtx` needs anyway, and gives **a line's pitch**:
  ascender less descender plus line gap, over the units per em, times
  the size. Read from the 2.1.5 files, that is 1.149902 em for the Sans
  and the Serif faces alike: 12.65 pt at 11 pt, 13.80 at 12 and 11.50
  at 10, the same numbers the measuring script uses for Arial and Times
  New Roman. So 6.7's "12.65 pt" is the font's own, not a constant in
  the layout, and the account number's lines are 13.80 pt apart.)
- **`layoutReport(report)`** returns the evidence sections as a flat
  list of blocks (a heading, a paragraph, an entry's line, a table row,
  a photo, a page break, a frame's start and end). It is pure, so what
  the PDF says is tested without a PDF.
- **`ReportRenderer`** is an interface in `core/report/`; its `pdf`
  implementation is in `core/report/pdf/`, and no file outside that
  folder imports `package:pdf` (the layers test gains the rule, as D21
  has for flutter_map). For the form's pages it only draws what
  `layoutForm` placed, with `pdf`'s plain canvas calls.
- **Layers (D10).** `core/domain/report/` (pure: the model, both layout
  steps and `FontMetrics`), `core/catalog/` (the form's file),
  `core/data/` (the two repositories and a
  `ReportService` for reading inputs, copying answers forward and
  recording a build), `core/report/` (the renderer), `features/reports/`
  (the screens). `core/domain/annual_report.dart` already holds the
  property's "report required" fields and keeps its name; the new code
  goes in the `report/` folder.

### 6.6 Working out the form

**A field's value** is the year's answer when there is one, else what
its `fill` rule gives, else blank. A check box with no answer and no
rule is unchecked.

**The fill rules** in Sprint 6. "The item's practices" are the plan
practices whose `catalogKey` is in the item's `catalogKeys`, and "their
work" is the year's live entries that `classifyEntries` counts toward
the year's practices or its retired ones (work done under the plan in
effect when it was done).

| Rule | Gives |
| --- | --- |
| `workLogged` | Checked when the item's practices have work in the year, or a done mark |
| `loggedAmount` (with a unit) | The year's total for the item's practices in that unit, as Home shows it |
| `workDates` | The dates of their work, in order, each once, ranges kept; "and n more" after ten |
| `workDate` (with a number) | The nth of those dates (the spotlight count's A, B and C) |
| `featureCount` (with a type) | How many features of that type were on the year's map (`featuresIn`, D37) |
| `workSummary` | "3 entries, 42.5 acres, Feb 3 to Mar 12, 2026. See Work by activity." |
| `property…`, `owners…`, `accounts`, `year` | Part I (section 7) |
| `anyChecked` | Part II: checked when any item of that activity, or any practice shown on its own line, is checked |

**The rules' names and parameters, as the file spells them** (updated on
2026-12-08: QA's round 1, observation 5; part of the file's format 1,
6.4). Seventeen rules; the count is how many fields of the bundled file
use each.

| `rule` | Parameters | Fields | For |
| --- | --- | --- | --- |
| `workLogged` | `catalogKeys`? (only these practices' work counts, not all of the item's) | 58, two with `catalogKeys` | Each item's own box; the food plots' "Cool season annual crops:" and "Warm season annual crops:" boxes |
| `loggedAmount` | `unit` (a `PracticeUnit` name: `acres`, `miles`, …) | 9 | Amounts |
| `workDates` | — | 8 | Date blanks |
| `workDate` | `number` (from 1) | 3 | The spotlight count's dates A, B and C |
| `featureCount` | `featureType` (a map feature type's stored name) | 1 | Number of feeders |
| `workSummary` | `scope`? (`activity`: every practice of the part's activity, not only the item's) | 42, one with `scope` | "Additional Information"; `predator.general.additional` takes the whole activity |
| `anyChecked` | `activity` (one of the seven enum names) | 7 | Part II |
| `year` | — | 1 | `part1.year` |
| `accounts` | — | 1 | `part1.account_number` |
| `ownerNames`, `ownerStreet`, `ownerCityStateZip`, `ownerPhone` | — | 1 each | Part I's owner lines |
| `propertyName`, `propertyCounty`, `propertyAdditionalCounties` | — | 1 each | Part I's tract lines |
| `attachments` | — | 1 | `part5.attachments` |

A rule this build doesn't know, or a known one whose parameter it can't
read, is kept by name and fills nothing (`_fill` in
`core/catalog/form_file.dart`).

**Part II follows Part IV,** so the form can't disagree with itself. An
activity's box is suggested checked when anything under it is checked,
by the app or by the user. The review screen shows the app's own
reading beside it (`ActivityState`: Met, In progress, Not started, Not
in plan), and advises when a checked activity isn't Met and when fewer
than three are checked. Unplanned work and work outside the plan's
years check nothing by themselves: they show as a hint ("Unplanned work
logged; it may not count until the plan is amended", PLN-11).
*Settled on 2026-12-08 (O64, Q223):* the box is ticked when work was
logged under the year's plan for the activity, whether the app reads it
as Met or In progress; the reading stands beside each box so the owner
can clear it; unplanned work alone ticks nothing. That is the rule
above, since an item's own box is checked by work logged under the
plan.

**A practice with no item on the form** (in the plan's own words, or one
of the two catalog practices of section 7) is printed under its
activity, after the form's items, on a line of its own: its box, its
description as the plan has it, its amount and dates, and "Not on
TPWD's list for this activity". It counts toward Part II like any item.
Nothing is hidden and nothing is forced into a box it doesn't belong
in.

**A practice that could go in several items** (four cases in section 7)
checks none of them by itself. Each candidate item shows "Your plan's
'Riparian and wetland management' may belong here" on the review
screen, the practice prints on its own line until the user checks one,
and the choice is an answer that copies forward.

(Updated on 2026-12-08: Q228 (b), where that choice is stored.)

- **One answer for each candidate item:**
  `pwd888.item_for.<catalogKey>.<itemKey>`, holding `yes` or `no` as a
  check box does, and marked `carry`. For example
  `pwd888.item_for.riparian_wetland_management.habitat.riparian_management`
  = `yes`. The third segment is the catalog key (catalog keys have no
  dots; a test holds that), and the rest is the item's key as the
  form's file has it.
- **Reading it:** a practice with several candidates is filled into
  every candidate answered `yes` (that item's `workLogged`,
  `workSummary` and any other rule count the practice's work), and is
  on a line of its own only while no candidate is answered `yes`. A
  candidate not answered `yes` keeps "may belong here". `no` and no
  answer read the same; `no` is "not here, on purpose", which a copy
  from last year doesn't fill again.
- **Why not one answer per practice holding one item's key** (Q228's
  recommendation, `pwd888.item_for.<catalogKey>` = an item's key):
  every one of the five practices spans several items by its own name.
  "Coyote and other predator management" has seven candidate species,
  "Grazing, burning or reseeding for forage" three items, "Riparian and
  wetland management" and "Nongame and protected species surveys" two
  each. With one item's key, the owner picks one species and ticks the
  others by hand, and an item's own box doesn't copy forward, so they
  are ticked again every year; and two phones that each place the
  practice overwrite each other. One answer per candidate has neither
  problem: several can be `yes`, each copies forward, and two people's
  choices for different items both survive (D50's own reason for one
  row per field). Nothing is counted twice: the candidate items' rules
  are their own box and, for four of them, the summary sentence; none
  has an amount or a date rule.
- **What is refused** (6.10): a key of this shape whose item this
  build's form doesn't have, or whose item doesn't list that catalog
  key in `catalogKeys`; a value other than `yes` or `no`. A row that
  arrives from another phone with such a key is kept and read as no
  answer (D16).
- **A pair whose practice the form lists in one item only is accepted,
  carried and never read** (updated on 2026-12-08 (round 3): Q233, QA's
  round 2, observation 10; no change to S06-4). For example
  `pwd888.item_for.brush_management.habitat.brush_management`. Whether a
  pair is valid asks one thing: does this build's form have that item,
  listing that catalog key? How many other items list the key is not
  part of it, for three reasons. Two phones with different revisions of
  the form (D13) would otherwise disagree about the same row. A revision
  that later lists the practice in a second item finds the answer
  already there, and it means what it says. And no screen offers such a
  pair (S06-9), so one only arrives from another build. What must hold
  is the reading: **an `item_for` answer is read only for a practice
  with several candidate items in this build's form.** A practice with
  one item fills that item as always, whatever the answer says, `no`
  included (S06-6 AC6).
- **"Put it here"** writes `yes` for that item. A chosen item offers
  the reverse, which writes `no`.

**Several practices in one item** (the two food plot practices; the
watering practices) add up: the item is checked when any has work, and
amounts are summed where the unit matches.

**What copies forward** (`carry`): Part III; the detail boxes and blanks
of Part IV (systems, methods, species, counts, mixtures); "Additional
Information"; the package's choices. **What doesn't:** Part I's
overrides, Part II's boxes, each item's own box, amounts and dates.
Those are the year's facts. (Updated on 2026-12-08: the `item_for`
answers copy forward too, for the pairs this build's form still has;
the certification's date, `certification.date`, doesn't.)

**Starting from last year** is one service call, through the write path
(D5, D11): for each live answer of the latest earlier year that has
any, whose field this build's form knows and marks `carry`, and whose
value isn't null, where this year has no row or a null value, it writes
the value with `copied_from_year`. It is idempotent, and two phones
that both do it make the same rows (the ids are derived). (Updated on
2026-12-23, S13-2: a field the app has a value for this year isn't
copied, so last year's answer never hides this year's work. "Additional
Information" still is: it is the person's own words.)

**The owner and tract lines for a past year.** They are today's. The
review screen says so when the year is past ("Owner and property
details are today's. Change a line here if it was different in 2024."),
and an answer on a Part I line holds for that year only.

### 6.7 The pages

*Revised on 2026-12-08 for O62 to O64: the form's pages, the type, the
order and the footers. The parts on photos, documents and size stand.*

**Paper and type.** US Letter, portrait, as the form is. Five font
files are bundled as assets and embedded as subsets: Liberation Sans
regular, bold, italic and bold italic, and Liberation Serif regular
(SIL OFL 1.1, version 2.1.5, about 2.0 MB for the five). The Sans faces
have Arial's widths and the Serif has Times New Roman's. O64 approved
Liberation Sans; Q224 named three files and 1.2 MB. The two more are
bold italic, which one line of the form uses, and Liberation Serif,
which prints only the form's page numbers, set by TPWD in Times New
Roman (section 10). Because the fonts ship with the app, a report
breaks its lines and pages the same way on every phone and in the
tests.

(Updated on 2026-12-08: the five files confirmed, and the two blanks
that are Times New Roman.)

- **The five,** read from the 2.1.5 files themselves:
  `LiberationSans-Regular.ttf` (410,820 bytes), `LiberationSans-Bold.ttf`
  (414,568), `LiberationSans-Italic.ttf` (415,920),
  `LiberationSans-BoldItalic.ttf` (409,108) and
  `LiberationSerif-Regular.ttf` (393,692): 2,044,108 bytes. Each file's
  own name table says "Version 2.1.5" and "Licensed under the SIL Open
  Font License, Version 1.1".
- **The license** asks that its text and the fonts' copyright lines
  ship with them (the Licenses page and the license file, S06-10), that
  the fonts are not sold by themselves, and that a changed font does
  not keep the Liberation name. The files ship unchanged. The license
  says it does not apply to a document made with the fonts, so the
  subsets inside a PDF carry no condition.
- **The mapping.** The layout names type as Word does (6.4). The app
  prints `Arial` in Liberation Sans and `Times New Roman` in Liberation
  Serif, and picks the file by `face`. The five cover every label, the
  footer and 166 of the 167 blanks.
- **The account number** (Times New Roman 12 pt regular) prints in
  Liberation Serif regular at 12 pt: Word's widths and Word's 13.80 pt
  between lines.
- **The year** (Times New Roman 10 pt bold) is the one blank the five
  don't cover: it needs Liberation Serif Bold (370,196 bytes, the same
  release and license). One rule covers it and any later gap: **a face
  the app doesn't bundle prints in its family's regular file.** With
  five files the year prints in Liberation Serif regular at 10 pt: the
  family Word uses, lighter than Word's bold. Q230 asks the owner
  whether to add the sixth file. Nothing stored and nothing in the
  form's file depends on the answer, because the layout says
  `Times New Roman`, `bold` either way; adding the file later is an
  asset, a line in the mapping and a line on the Licenses page.

**The form's pages: what "matches" means.** For a form with no answers:

| What | How close to TPWD's page |
| --- | --- |
| Pages | Nine, and every block starts on the page TPWD's has it on |
| A label | It starts within 0.5 pt across and its baseline is within 0.25 pt; every word of it is within 0.75 pt; the face and size are the same |
| A rule, a side border, a shaded band | Its ends and edges within 0.5 pt; its thickness within 0.1 pt; the same gray |
| A box | Its corners within 0.5 pt; its size within 0.25 pt |
| The logo | Its box within 0.5 pt; its pixels are the asset's (updated on 2026-12-08 (round 3); it said "its bytes are the asset's") |
| The footer | TPWD's three items, where TPWD's page has them |
| Nothing else | No mark on a form page that TPWD's page doesn't have |

(Updated on 2026-12-08 (round 3): the logo, S06-11's reading 3.) What
the row is for is that TPWD's picture is not redrawn, resampled or
recolored. "Its bytes" holds as far as the layout and the render job:
the bytes sent to the renderer are the asset's, with the hash the
form's file gives (6.4). In the PDF it can't hold, for any renderer: a
PDF has no PNG stream, so the file's signature, chunks and checksums
never go in, and the asset is a palette PNG, which would also need its
palette rewritten as a PDF color space. So the PDF holds **the asset's
pixels: the same 669 by 669, every pixel the same color, stored
without loss, drawn once, on page 1.** `pdf`'s `PdfImage.file` does
that (`lib/src/pdf/obj/image.dart`: it decodes the PNG and stores the
pixels Flate-compressed, with no resampling). It also writes a second
image, a soft mask, for every decoded picture
(`PdfRasterBase.fromImage` always asks for four channels); the asset
has no transparency (its chunks: a two-color palette, black and white,
and no `tRNS`), so the mask is opaque everywhere and changes nothing
on the page. Passing the PNG's own compressed data through would save
nothing a reader can see and cost a PNG reader and an image object of
the app's own; it is not recommended (section 12). S06-11 AC2 gains
the check.

Half a point is 0.18 mm. In the spike the worst word started 0.51 pt
off and no baseline was more than 0.06 pt off (5.7); the wider margin
for words inside a label allows for Word's rounding of each letter.

**The form's pages: how a test proves it.**

1. **The layout, without a PDF** (unit). `layoutForm` on the bundled
   form with no answers is compared with a reference table,
   `test/support/forms/pwd_888_reference.json`: every label, rule, box,
   band and the logo, page by page, at TPWD's positions. S06-17's
   generator makes the table from the measured file, and from Word's
   own PDF for the pages Q226 covers. There is one test for each row of
   the table above.
2. **The PDF, read back.** The built blank form's words are read from
   the PDF and held to the same tolerances; its fonts are the bundled
   ones and its pages Letter. QA does this with `pdftotext -bbox` and
   records it (S06-11); when S06-15 adds PDFium it becomes a test.
3. **By eye** (manual). A script lays each page of the app's blank form
   over the reference page in two colors. QA puts the nine pictures in
   its report, and the owner compares page 1 and one practice page with
   TPWD's form. Counting pixels is not a test: the reference PDF
   doesn't embed its fonts, so each machine draws it with what it has.
4. **What these can't prove** is that the reference is Word's page
   where no Word page exists: the 14 computed rows, and where pages 1
   to 3 and 9 break. The file marks them, the handoff lists them, and
   Q226's PDF closes them.

**The form's pages: answers.**

- An answer is set in its blank's own type, as typing into the Word
  file sets it: 11 pt regular; the year in 10 pt bold; Part V's box in
  11 pt bold. It starts where the blank starts, on the blank's
  baseline.
- A checked box prints an X in 8 pt, centered in the box. The box
  keeps its size and place.
- **An answer that fits its blank moves nothing.** A blank is as wide
  as its cell: from where it starts to the end of its rule.
- **An answer longer than its blank** wraps inside the blank's width.
  It breaks at spaces; a word wider than the blank breaks between
  letters; a line break the user typed starts a new line. Each added
  line makes the row taller by the line's pitch (12.65 pt for 11 pt
  type). Inside the row, what holds to the bottom (the label beside the
  blank, the rule under it) moves down with the row's bottom, as Word's
  bottom-aligned cells do; what holds to the top stays; the side
  borders stretch. Everything after the row moves down by the same
  amount. Nothing before it moves.
- The signature and date lines stay blank, for ink.

(Updated on 2026-12-08: how much a row grows and what moves in it,
centered cells and floating rows. This replaces "Each added line makes
the row taller by the line's pitch", which is true of 31 blanks in
167.)

**How much a row grows.** Word makes a row as tall as the greater of its
stated minimum and its tallest cell (5.7's height rule; against the 299
measured blocks it is off by 0.03 pt at the median and 1.44 pt at the
95th percentile). The same rule says what a second line does: the row
grows only by what no longer fits. By the measuring script's own model
of each row, 136 of the 167 blanks sit in a cell with more room than
one line:

| Blanks | Room beyond one line |
| --- | --- |
| 31 | None: the second line adds a full 12.65 pt |
| 49 | 3.1 pt (a row that states 15.75 pt and holds one 12.65 pt line) |
| 23 | 5.3 pt |
| 62 | Other amounts from 0.8 to 11.2 pt; Part I's seven are 4.6 to 9.6 pt |
| 1 | The year: its cell is 47.2 pt high beside the logo, four lines of 10 pt |
| 1 | Part V's box: 227.35 pt for its answer, 17 lines |

Rows will grow in a real report. The 42 "Additional Information" blanks
are 340 to 378 pt wide, and the app's own summary sentence ("3 entries,
42.5 acres, Feb 3 to Mar 12, 2026. See Work by activity.") is 323 pt in
Liberation Sans at 11 pt, so whatever an owner adds to it wraps. Two
account numbers with their counties ("R-0001 (Example County), R-0002
(Other County)") are 247 pt in Liberation Serif at 12 pt, in a blank
148 pt wide.

- Each blank carries its `room` (6.4). An answer of n lines needs n
  times its pitch (6.5).
- **A row grows by the most any of its blanks needs beyond its room:**
  `growth = max(0, n × pitch − room)`, the greatest over the row's
  blanks. An answer that fits its room moves nothing outside its cell.
- **Where things go.** Let `h` be 0 for `top`, ½ for `center` and 1 for
  `bottom`, and `extra = (n − 1) × pitch` for an answer of n lines.
  - A thing with no answer of its own (a label, a box, a rule) moves
    down by `h × growth`.
  - An answer's line i, from 0, has its baseline at the blank's
    baseline `+ h × (growth − extra) + i × pitch`.
  - A `stretch` thing and a `side` keep each end at its distance from
    the block's top and bottom.
  - Everything after the row moves down by `growth`. Nothing before it
    moves.
- **What that gives.** With room for one line only, `growth` equals
  `extra`: the first line stays on the blank's baseline and the rest
  run down, whatever the hold. In a bottom-held cell with spare room,
  the last line sits on the rule where the blank form's line sat and
  the earlier lines go up into the room. In a centered cell (Part I)
  the lines stay centered in the taller row, and the label beside them
  moves down by half the growth. Each is what Word's cell does.
- **Part V's box needs no rule of its own:** it is a top-held blank
  with 227.35 pt of room.
- **A floating row** (the account number's box, b4; the date's, b322)
  grows by the same rule. It takes no height in the flow, so its growth
  is added to the height of the block it floats beside, and what
  follows that block moves down by it.

**The form's pages: where a page ends.** The rules are the Word file's
(5.7):

1. The text area runs from 72 to 720 pt down the page.
2. The four rows the Word file starts on a new page always start one:
   "2. Erosion control", "3. Predator control", "6. Providing
   supplemental shelter" and "7. Census".
3. Otherwise a block goes on the current page when all of it fits, and
   starts the next page when it doesn't. A heading that stays with the
   next block moves with it.
4. A block that may split, and any block taller than a whole page, is
   divided between two of its lines, never inside a line. Its borders
   are drawn on both parts.
5. Every form page has TPWD's footer, and the page numbers run on.

With no long answer this gives TPWD's nine pages. A long answer under
habitat control pushes that section's last rows onto a page of their
own; erosion control still starts its page, so the form has ten pages
and every later page looks as before. A long answer on page 1 can move
where Part IV starts. The review screen says how many pages the form
will have when it isn't nine (6.10).

(Updated on 2026-12-08: what S06-17's `flowForm` added to the five
rules, each confirmed or amended here. `layoutForm` follows the same
seven, and for the blank form gives every block the page and top that
`flowForm` gives it.)

- **Rule 3, said in full: staying with the next block.** A block marked
  `keepWithNext` goes on the page its next block goes on, and a chain of
  them moves together. Six blocks carry it: the Part I, Part II and
  Part IV headings (b5, b14, b35), Part III's first row (b29), the
  shelter heading row (b226) and the form's last paragraph (b328),
  where it has nothing to act on. It is Word's rule and it reaches one
  block only: "Part I" stays with the empty paragraph under it, not
  with the table after that. A group never reaches across a forced page
  start. A group that would not fit on an empty page is flowed block by
  block.
- **Rule 3, also: a floating row** (b4, b322) stays with the block
  after it: on its page, its things placed from that block's top. It
  takes no height and is never divided, whatever its `canSplit` says.
- **6. Space before, at the top of a page.** A paragraph's
  `spaceBefore` is dropped when the paragraph starts a page because it
  did not fit: the block is that much shorter and its things sit that
  much higher. TPWD's PDF of the PWD-885 shows Word doing it ("Part IV"
  at the top of its page 2). Only b14 has one, 12 pt, and no page of
  the blank form starts with b14; it matters when Part I's answers push
  Part II onto page 2. `flowForm` drops it at any page top, the form's
  first block and a forced start included. No block of the PWD-888 is
  in either case and what Word does there has not been measured, so a
  revision of the form that has such a block measures it first.
- **7. No page is opened for nothing.** Blocks after the last block
  that draws anything are placed where the flow has them and never
  start a page. The form's page count is the page of the last block
  that draws.
  (Updated on 2026-12-08 (round 3): Q234, QA's round 2, observation
  13.) **Rule 7 comes before rule 2:** a block after the last one that
  draws doesn't start a page even when the form's file says it starts
  one. `layoutForm` is already built that way (`form_layout.dart`,
  "Rule 2, and rule 7": the forced start is skipped for a trailing
  block), and that is the flow the app prints with. `flowForm` applies
  the forced start first and so differs on a form no file has today:
  it only makes the reference table, and no block of the PWD-888 is in
  the case (b328 doesn't start a page), so the committed files stay
  as they are, byte for byte. It follows with one condition the next time the
  generator runs, S06-17 AC8 at the latest, so the two flows agree on
  every form before a second form file or a new revision is measured.
  A chain of `keepWithNext` blocks still never reaches across a forced
  start, trailing or not.

**Why rule 7, and what it could hide.** By rules 1 to 5 alone the blank
form has ten pages. Page 9's blocks run to 726.88 pt: TPWD's notice
ends at 713.08, and the form's last paragraph (b328: two one-point
fields and a paragraph mark, 13.8 pt high, printing nothing) does not
fit in the 6.92 pt left. Word gives such a paragraph a page of its own.
So either Word's blank PWD-888 has a tenth page with nothing on it but
the footer, or page 9's five computed blocks (b317 to b320 and b325:
Part V's heading and box, the empty paragraph under it, the
certification and the signature line, 344.4 pt together) are at least
6.88 pt taller than Word makes them. The nine pages Word stored in the
file are weak evidence for the second (S06-17's reading 3: the PWD-885's
file stores 1 page for its ten). Q226's PDF settles it.

The rule is right either way, and it is kept in `flowForm` and built
into `layoutForm` as the app's own rule, not as a patch for the
heights:

- **It can't move ink.** It acts only after the last block that draws,
  so no label, rule or box on any page depends on it.
- **A filled-in form needs it whatever Q226 shows.** One wrapped answer
  on the last page can leave the notice within 13.8 pt of the page's
  end, and nobody should print, number and file a sheet with only a
  footer on it.
- **The computed heights are not changed to make nine pages.** Nothing
  measured says which of the five is too tall, and D49 keeps guesses
  out of the numbers: a row that was worked out is marked, and changes
  only when a page of Word's measures it.
- **What it could hide stays visible.** The reference table keeps page
  9's `contentBottom` at 726.88, past 720, and S06-17 AC8 records what
  Word's page shows (section 9).

When Q226's PDF arrives:

- **Nine pages:** the five blocks are measured from it, page 9's blocks
  end inside 720, and the rule no longer acts on the blank form. It
  stays, for filled-in forms.
- **Ten pages, the tenth empty but for its footer:** the app's blank
  form still has nine, and that is one more entry under "Where
  'identical' does not hold". Q231 asks the owner now, so nothing waits
  for it.

**Where "identical" does not hold.** Listed here so that nobody finds
them later:

- **The typeface.** Liberation's letter shapes, not Arial's or Times
  New Roman's. The widths are the same, so the lines break the same.
  Arial can't be shipped.
- **To half a point, not exactly.** Word rounds each letter to its
  printer's grid.
- **A checked box.** In the Word file a box is a two-character text
  field with a border, and typing an X makes the box narrower and pulls
  the label after it 2.7 pt to the left. The app keeps the blank form's
  box and label. This is closer to TPWD's page than Word's own result.
- **Long answers.** Where an answer runs to several lines, the app's
  line ends can differ from Word's by a word when a line is nearly
  full.
- **The 14 computed rows and the breaks of pages 1 to 3,** until Q226.
  (Updated on 2026-12-08: S06-17 found 27 computed blocks, the 14 rows
  and 13 paragraphs around them whose words differ from the PWD-885's,
  and page 9's end is open too; see rule 7.)
- **The year's weight** (updated on 2026-12-08), if the owner keeps
  five font files (Q230): Word prints the year in Times New Roman bold;
  the app prints it in Liberation Serif regular.
- **A long account number** (updated on 2026-12-08). Its box floats
  beside the "Part I" line, 1.8 pt above Part I's table. When the
  number wraps, the app moves the table down by the box's whole growth;
  Word would use that 1.8 pt first.
- **An empty last page** (updated on 2026-12-08): the app never prints
  a form page with only a footer on it (rule 7). Whether Word's blank
  form has one is not known until Q226.
- **Screen readers.** The PDF is not tagged, and the 29 help-text
  fields of the Word file have no counterpart (section 12).

**The layout rule (D53).**

- The form's pages use none of `pdf`'s rows, columns, tables or page
  lists. `layoutForm` places every line itself, and a block taller than
  a page splits between lines, so the rule holds there by construction
  (2026-12-08). The rest of this list is for the evidence sections.
- Text a person can make long (an entry's notes, a caption) is a block
  of its own, a direct child of the page list with `overflow: span`,
  one block per paragraph.
- A row, a column or a table cell holds only values limited to 200
  characters or fewer.
- "Work by activity" is therefore not one wide table with a notes
  column. Each entry is a compact line (dates, practice, amount, map
  features, "Logged on site", "Entered late") with its notes as a
  paragraph under it and its thumbnails after.
- A frame that crosses a page is drawn by its blocks.
- Every `MultiPage` sets `maxPages`.
- One test builds a report with the longest allowed value in every
  field, the most owners and accounts the forms allow, and 500 entries.
  It must finish within a stated time, and every character of every
  answer must be on the laid-out pages.

**The renderer and `pdf`.** (Updated on 2026-12-08 (round 3): new.
S06-11's readings 2, 6 and 7, from `pdf` 3.13.1's source and the
renderer on the branch `wip/s06-11-pdf-renderer`. Reading 3 is in the
table above and reading 5 in 6.8.)

- **Widths: the app's font object writes them exactly.**
  `PdfTtfFont._buildType0` (`lib/src/pdf/obj/ttffont.dart`) writes each
  width in the `/W` array as `(advanceWidth * 1000.0).toInt()`.
  Liberation has 2,048 units to the em, so almost no width is a whole
  thousandth (556.15 is written 556), and a viewer moves by `/W`, not
  by the font program. Every line is then drawn shorter than
  `FontMetrics` measured it: 0.498 pt at the end of the form's longest
  label, which fails S06-11 AC3 and uses most of the 0.75 pt a word is
  allowed. The renderer's `ExactWidthTtfFont` (a `PdfTtfFont` whose
  `prepare()` rewrites `/W` from the same metrics, to five decimals) is
  **accepted, with its import of `pdf`'s unexported `PdfNum`.** The
  format allows any number in `/W`, and poppler reads them: in the
  spike, `pdftotext -bbox` puts the last word of a 60-character line
  at 11 pt 0.226 pt further right with exact widths than with `pdf`'s
  own. A phone's PDF app is S06-11 AC9's check, and PDFium is
  S06-15's test.
- **Why not place each word at its own position.** The cause stays:
  each word still drifts inside itself, and AC3 can't hold as written.
  It covers the form's pages only, while S06-12's text is laid out by
  `pdf`'s widgets, which measure with exact widths and would still
  write cut ones. And it nearly triples the text operators (1,366
  words for 491 lines) and either puts line splitting in the renderer or changes
  `PlacedText`, which S06-10 has built and tested. The font object
  fixes the cause once, for both.
- **One font object for each face in a document.** S06-12 gives `pdf`'s
  widgets the same objects the form's pages use: a `pw.Font` whose
  `buildFont` returns the document's font for that face (public, in
  `lib/src/widgets/font.dart`). Otherwise each face is embedded twice,
  once exact and once cut.
- **What a `pdf` upgrade can do, and what catches it.**

  | What changes in `pdf` | What happens | What catches it |
  | --- | --- | --- |
  | `PdfNum` or its file moves or changes | The app doesn't compile | `flutter analyze`, on the upgrade's own commit; minutes to fix |
  | `/W` is built somewhere else, at another time or in another shape | The override rewrites an object the file no longer uses, and the widths are cut again, silently | Only a test that reads `/W` and `/ToUnicode` **from the written file**. The held test reads `font.widthsObject` and `font.unicodeCMap`, `pdf`'s own objects, and would stay green; AC7's read-back could too, since 0.498 pt is inside 0.75. AC3 changes (section 9) |
  | `pdf` writes exact widths itself | The override is dead weight | A test that a plain `PdfTtfFont` still writes whole numbers; when it fails, the override goes |

  Two rules keep that small. **`package:pdf/src/` is imported by one
  file only,** `core/report/pdf/pdf_internals.dart`, which gives the
  rest what it needs (a number; a text string, 6.8); the layers test
  holds it beside S06-11 AC1's rule. **`pdf` moves to another version
  only in a commit of its own** that runs S06-11's tests and AC7's
  read-back again; the lock file pins it meanwhile. The cut widths are
  worth reporting to `pdf`'s author, which is the main session's or
  the owner's to do.
- **The fonts' names carry a subset tag** (correcting reading 6, which
  asked QA to read past `pdffonts`' "sub no"). The PDF format requires
  a subset's name to begin with a tag of six capital letters and a
  plus sign, different for different subsets in a file (ISO 32000-1,
  "Font Subsets"; cited from memory, as the standard isn't in the
  cloud session, and `pdffonts`' "sub" column reads exactly that tag).
  `pdf` writes the bare name. Viewers draw such a file
  correctly, but a program that merges, edits or spools PDFs may take
  an untagged font for the whole font and reuse it by name; two years'
  reports merged into one file would hold two different subsets called
  `LiberationSans`. A built report is kept as it is and never built
  again (6.8), so files built without tags stay without. The fix is
  public and small: `PdfTtfFont.fontName` is a getter that both
  `/BaseFont` entries and the descriptor's `/FontName` read, so the
  app's font class overrides it to give `ABCDEF+LiberationSans`. The
  tag is six capitals worked out from the font's own name and the
  characters drawn in it, once, so the five differ, two reports with
  different characters differ, and the same report gives the same
  names. In the spike `pdffonts` then says "sub yes" for each.
- **The producer** (reading 7) is confirmed. `PdfInfo`
  (`lib/src/pdf/obj/info.dart`) writes a producer it is given followed
  by its own address in brackets, and its address alone when given
  none. The renderer sets `/Producer` to the `/Creator` value through
  `info.params`, which is public, and AC6 holds it. `pdf` still writes
  its address once as a comment line of the file (`xref.dart`); that
  is not a property, it helps whoever examines a file, and it stays.
  The Licenses page lists `pdf` as it does every package.
- **Photos go in as their JPEG bytes** (`PdfImage.jpegStream`, 6.8),
  never through a decode: not `PdfImage.file`, and not
  `pw.MemoryImage`, which hands each picture to the `image` package to
  find its format. That keeps memory bounded, and it means `image`
  only ever reads the app's own logo (S06-12).

**Characters.** One pure function replaces a character the fonts lack
with "?" and returns what it replaced. Which characters a font has is
read from the font file itself by `FontMetrics` (6.5; 2026-12-08, in
place of a generated constant). The review screen's advice lists the
characters that won't print and where.

**The package's order** in Sprint 6, following RPT-2 as O64 changes it:

1. The form, complete. **It is signed here,** on its last page, where
   TPWD puts the certification (O64, Q222). There is no second
   signature page at the end of the package.
2. Cover and index: the property, county, accounts, acres, plan
   version or versions in effect in the year, the year, the owners, the
   date built, RPT-11's three sentences and what the form pages are
   (6.10), then the sections with their pages. The index names the
   page to sign ("Sign and date: page 9"). The PDF also carries the
   sections as bookmarks.
3. Summary: the 3-of-7 result and each activity's practices, planned
   against done, with retired practices as Home shows them.
4. Work by activity: counted work first, then retired, outside the
   plan's years and unplanned, each under its own heading.
5. Photo appendix.
6. Supporting documents.

Census, the map and expenses take their places between these when they
exist.

**The index** is laid out after the sections it lists and inserted
after the form, as the spike did. Attached PDFs' page counts are read
before the build so the index and "Page n of N" include them.

**Footers and page numbers** (2026-12-08). The form's pages have TPWD's
footer and nothing else: the form's number and revision, and the page
number alone. The form comes first, so its page numbers are also the
package's. From the cover on, each page has the app's footer: the
property, the year and "Page 12 of 38". With the form left out, the
cover is page 1.

**Photos.** The appendix has every photo with "Include in report" on
that belongs to the year: an entry's photos by the entry's year, a
feature's by the year the photo was taken. Each has its caption, date,
coordinates and "Taken in the app" or "From the gallery" (PHO-10).
Before the build, the report makes its own copies from the display
copies with `DisplayCopyMaker`: 1,280 px on the long edge at quality 75
for the appendix and 320 px for thumbnails, in the cache folder,
deleted afterwards. The originals and display copies are not touched.
A photo this phone doesn't hold (D12) prints as a box with its caption
and "This photo wasn't on the phone that built the report", and the
advice list counts them.

**Documents.** The documents of the year's entries are in by default;
the property's own documents are out until ticked for the year
(`package.document.<id>`). An image becomes a page, through the same
copy maker. A PDF is appended as its own pages by `pdfrx` (S06-15,
Sprint 6's last story; O64, Q225), or, until then and when it can't be
opened, listed with "Sent separately".
Word, ODT, RTF and text files can't be put in a PDF on the phone and
are listed the same way. The section always starts with the list:
name, kind, date, and the entry it belongs to.

**Size.** The package part of the screen estimates it from the photos'
count. After a build the list shows the real size, and above 20 MB the
advice says that many mail services refuse it.

**Not in the PDF:** form fields that can be typed into (the report is a
record to sign), a drawn signature, PDF/A and tags for screen readers
(section 12).

### 6.8 Building, keeping and sharing

**The build.**

1. Read `ReportInputs` in one transaction, and build the model, the
   form's pages and the sections' blocks (pure, fast).
2. On the main isolate, make the photo copies and count attached PDFs'
   pages (platform calls).
3. In a spawned isolate, render to a temporary file. `pdf` 3.13.1's
   changelog lists output-stream serialization and lazy JPEG streams
   for bounded memory; the spike didn't try them, so the renderer story
   uses them and its device check measures the result. "Stop" kills the
   isolate. A time limit kills it too and reports a failed build (P4's
   backstop).
4. Hash the file, move it into the file store under a new id, and in
   one transaction insert the `reports` row and the `file_states` row
   (D5). A build that fails or is stopped before this leaves no row,
   and its temporary file is deleted.

A late answer is used only while the screen that asked is current (D44,
D48): the screen's route is the token.

(Updated on 2026-12-11 (round 4): an insert that outlives the time
limit; QA's round 8, observation 25.) **Putting the attached pages in
is told to stop, as the render is.** Steps 3 and 4 promise that a build
which ends leaves nothing behind, and the render keeps the promise
because its isolate is killed. PDFium's insert runs in `pdfrx`'s own
worker, which the build can't kill, so today a time limit only stops
waiting for it: the insert goes on and may put `<id>.pages.pdf` into
`report-builds` after the build has cleaned up. The fix that fits is a
stop flag the adapter reads, not a sweep of the folder: the flag ends
the work and leaves no file, where a sweep leaves the file (the report
and up to 50 MB for each PDF) until the next build, which may be next
year, and has to be sure nothing is still writing there. The flag also
lets "Stop" end an insert at its next check; as built, "Stop" is read
only when the insert returns. The outline is in section 9, round 4. A
flag can't interrupt PDFium inside one call (`pdfrx_engine` says the
same of its own save token), so a slow insert may still run on; it then
ends without a file.

**The PDF's properties** (2026-12-08). The file says in its own
properties what no form page says: the title ("2026 Wildlife Management
Annual Report - Home Ranch"), the program that made it ("Wildlife Plan
Tracker 0.6.0") and the subject ("TPWD form PWD 888-W7000 (07/08),
filled in and printed by Wildlife Plan Tracker, with supporting
records. Not a TPWD publication."). No owner's name, address or account
number goes into the properties.

(Updated on 2026-12-08 (round 3): how the properties' text is written;
S06-11's reading 5.) `pdf` writes a property's text two ways
(`PdfString._string`, `lib/src/pdf/format/string.dart`), and each goes
wrong for a name a person can type. The spike built both and read them
with `pdfinfo`:

| The property's name has | `pdf` writes | A PDF app shows |
| --- | --- | --- |
| An emoji, or any character past U+FFFF: "Deer", a deer emoji (U+1F98C), "Ranch" | UTF-16, one code unit at a time, each half of the pair replaced by U+FFFD | "Deer �� Ranch" |
| A no-break space and nothing outside Latin-1, as pasted text often has | One byte per character | "Home€Ranch": a viewer reads such bytes as PDFDocEncoding, where that byte is the euro sign |

Neither touches a page, and the fix is not to clean the name: **the
renderer writes the title, creator, producer and subject itself,** each
as a PDF text string in UTF-16 after its byte order mark, with the
name's code units as they are (a pair stays a pair; a half without its
partner becomes U+FFFD). It needs `pdf`'s unexported `PdfString`, the
second and last thing `pdf_internals.dart` holds (6.7). With it
`pdfinfo` shows the deer and "Home Ranch". The form's pages are
not involved: they print "?" for a character the fonts lack, and the
review screen says so (6.7, "Characters"). Whether the title should
show the name as typed or as the page prints it is the owner's (Q235);
as typed is recommended, since the title is the file's own name for
itself and the share sheet's file name carries the name too.

(Updated on 2026-12-11 (round 4): the producer of a build with attached
PDFs' pages; QA's round 8, observation 22; S06-15's reading 4.) **A
build with attached PDFs' pages says "PDFium" as its producer, and that
stands.** When attached pages go in (S06-15), PDFium writes the whole
file again, and its page import sets `/Producer` to "PDFium". PDFium
has a call that reads a property (`FPDF_GetMetaText`, in `pdfium_dart`'s
bindings) and none that writes one. Everything else comes through:

| Property | A build with no attached pages | A build with attached pages in |
| --- | --- | --- |
| Title, subject, creation date | The renderer's | The same text, the title and subject still UTF-16 |
| Creator | "Wildlife Plan Tracker 0.6.0" | The same, still UTF-16 |
| Producer | "Wildlife Plan Tracker 0.6.0" | "PDFium" (PDFium's own six plain letters) |

Nothing of an attached PDF's own properties comes in (the spike's
attached files had a title and a producer of their own; neither is
anywhere in the built file), so "no owner's name" above still holds.

Why it is accepted, not fixed:

- **It is true, and it is what the two fields mean.** In a PDF the
  creator is the program a document comes from and the producer is the
  program that wrote the PDF's bytes. A page Chrome saves as a PDF
  names the browser as its creator and "Skia/PDF", its PDF library, as
  its producer. The app's name was put in the producer of a plain build
  in round 3 only to keep `pdf`'s address out of it (6.7, reading 7).
- **Hardly anyone sees it.** It is not on a page. A district gets
  paper or an attachment. A phone's PDF app shows the file's name or
  its title. A desktop reader shows the producer only in its
  properties window, beside the application, which still reads
  "Wildlife Plan Tracker 0.6.0". (This is how those apps are known to
  behave, not something this pass checked on a device; nothing rests on
  it.)
- **Nothing stored or read back depends on it.** The app never reads a
  PDF's properties. Its own record of what built a file is
  `reports.app_version` (D51). The hash is taken after the pages go in
  either way (D12). D55's "the PDF's properties say what the pages are
  too" is the subject and the creator, both kept. O70's UTF-16 rule is
  for text a person can type, and O71's for the title and subject;
  neither covers PDFium's own word.
- **The fix is worse than the flaw.** The fix would append an update to
  the file after PDFium's save: a new Info object, a one-entry table
  and a trailer with `/Prev`. The spike built it in Python and it
  works: 464 bytes on a small file, 1,263 on QA's 16-page one, and
  `pdfinfo` then gives the app as the producer. PDFium's full save, as
  the adapter calls it (`saveTo`, not incremental), wrote one classic
  table and trailer with no xref stream and no object stream in every
  case tried: a source with an xref stream (the renderer's kind, PDF
  1.5), a classic source (1.4), an attached PDF whose objects sit in an
  object stream behind an xref stream, and one with an incremental
  update and its own Info. QA's round 8 file, made from the real
  renderer's, has the same shape. But:
  1. It puts hand-written file structure on the end of the one file
     the owner signs and files, for a field nobody reads.
  2. **The readers at hand can't tell a right tail from a wrong one.**
     With the new table's offsets 3 and 40 bytes off, `pdfinfo` printed
     no warning and PDFium counted the pages: both repair a file
     silently. Only tests that check every offset against the bytes
     would hold it, and a strict reader (Acrobat's repair prompt, a
     portal's checker) can't run in CI.
  3. It rests on the shape of PDFium's output (a classic table, the
     Info object found through it, `/Producer(PDFium)` as written),
     which is true of 0.10.7 and promised by nobody. The code would
     have to leave the file alone when the shape is not the one it
     expects, and then the criteria need "or PDFium" all the same.
  4. It is a story, a QA round and a check in a desktop reader in the
     days before the release, where accepting it is wording and a
     test's name.

It can be revisited in any release: nothing stored depends on it, and a
report already built keeps the file it has (D51). If the owner ever
wants the app's name there, the story is: one pure function that makes
the update from the file's tail; the file left as it is, never a failed
build, when the tail isn't the expected shape; tests that read each
offset from the bytes; and a look in Acrobat. It is not recommended.

**Signing** (2026-12-08, O64). The report is signed once, in ink, on
the form's last page. The app draws no signature and adds no signature
page. The review screen and the index say which page to sign.

**Keeping.** A built report is never changed and never built over.
"Build PDF" again adds a row and a file. "Delete" soft-deletes the row;
the sweep removes the file 30 days later, as it does a photo's
(`deletedFileRetention`). Backups carry the files, since `reports` is
one of the store's folders. A restore brings them back with their rows.

**Opening and sharing** (RPT-3's share sheet half). "Open" hands the
file to `DocumentOpener`. "Share" copies it to the cache folder under a
readable name, "2026 Annual Report - Home Ranch.pdf", and calls
`ShareSheet.shareFile`; earlier copies there are deleted first, as
backup exports are. E-mail and print are the share sheet's targets.
Saving to the property's Reports folder in Drive is the sync sprint's:
the row has `drive_file_id`, and the file's Drive name is worked out
(D12): "2026 Annual Report.pdf" for the build marked filed, or the
latest when none is.

**"Mark as filed"** sets `filed_on` (today by default, not in the
future). It changes nothing else.

### 6.9 The CSV, and one list of columns

**One list per kind of record** in `core/domain/report/`: each column
has a permanent header, a type (text, number, date, instant, yes or no)
and one function from the record to its value. The CSV writer, the
report's "Work by activity" lines and, later, the Sheet's year tab
(SYN-8) are written from it; the PDF uses a subset of the same
columns, formatted for reading.

**Entries, version 1.** Headers and order are permanent (D6). A new
column is added at the end; none is renamed, moved or removed.

| # | Header | Type | Value |
| --- | --- | --- | --- |
| 1 | Start date | date | `YYYY-MM-DD` |
| 2 | End date | date | The same as the start for one day |
| 3 | Activity | text | "Habitat control", "Erosion control", "Predator control", "Supplemental water", "Supplemental food", "Supplemental shelter", "Census counts" (updated on 2026-12-08: the seven values written out; below) |
| 4 | Practice | text | The plan practice's description, or what was done for unplanned work |
| 5 | Plan status | text | Planned, Retired, Outside plan years, Unplanned (`classifyEntries`). The list can grow |
| 6 | Amount | number | |
| 7 | Unit | text | "acres", "miles", "each", "gallons", "hours", "head" |
| 8 | Hours | number | |
| 9 | Cost (USD) | number | Dollars with two decimals |
| 10 | Performed by | text | |
| 11 | Map features | text | Names, joined with "; " |
| 12 | Logged on site | yes or no | Blank when where it was logged wasn't recorded (LOG-14) |
| 13 | Logged latitude | number | As stored |
| 14 | Logged longitude | number | As stored |
| 15 | Logged accuracy (m) | number | |
| 16 | Notes | text | |
| 17 | Photos | number | How many |
| 18 | Documents | number | How many |
| 19 | Entered late | yes or no | LOG-8 (`isLate`) |
| 20 | Plan version | number | The version in effect on the start date; blank with none |
| 21 | Logged at (UTC) | instant | ISO-8601 with `Z` (D2) |
| 22 | Last changed at (UTC) | instant | |
| 23 | Entry ID | text | The row's UUID |

**The values of a column with a fixed list are permanent too** (updated
on 2026-12-08: QA's round 1, observation 6; an amendment to D54,
section 8). A spreadsheet built on one year's export filters and groups
on these words, and the Sheet (SYN-8) will be written by several phones
on different app versions, and later in different languages (NFR-13),
into one column. So Activity, Plan status, Unit and the yes or no
columns each write from a list of their own in
`core/domain/report/`: a value is never reworded or translated, and a
list only grows.

- **Activity** is the one column that doesn't yet: `entryColumns` takes
  `Activity.label`, the screens' label (`entry_columns.dart`, the
  `Activity` column). It gets its own seven constants, with today's
  words, "Census counts" included, so nothing a v0.6.0 export says
  changes. The first design's "Census" was shorthand, not a different
  value. A screen label can then be reworded without touching an
  export.
- **Plan status** already has its own (`ExportPlanStatus`), **Unit**
  writes the stored enum name (D6), and yes or no is "Yes" or "No".
- QA's test that pins the seven values stays as the pin and loses "(as
  built)" (T3).

Who logged an entry is left out for now: the app can only say "You" or
"Another user" until members exist (`userLabel` in
`core/domain/formatting.dart`). It is added at the end with USR-4.

**Rows:** the year's live entries, by start date, then when logged,
then id. A year with none gives the header alone.

**The file.**

- UTF-8 with a byte order mark, so Excel reads accents.
- CRLF line ends and RFC 4180 quoting: a cell with a comma, a quote, a
  line break or a leading or trailing space is quoted, and a quote is
  doubled.
- Numbers have a "." and no thousands separators; yes or no is "Yes" or
  "No"; nothing carries a unit in its cell.
- A text cell that starts with `=`, `+`, `-`, `@`, a tab or a carriage
  return gets an apostrophe in front, so a spreadsheet doesn't run it
  as a formula. Number, date and instant cells are written by the app
  and are not guarded, so a longitude stays a number. The guard is the
  CSV writer's alone: the Sheet is written as raw values and needs
  none.
- Named "2026 entries - Home Ranch.csv", written to the cache folder and
  handed to the share sheet.

**Census counts and harvest records** (the rest of RPT-4) have no rows
to export until census exists. The census design adds their two lists
under this rule, and the export then writes three files. Census work
logged as plain entries is in the entries file today.

### 6.10 What blocks and what advises (NFR-15)

**Blocks** (data validations, checked by the form and by the repository,
D11; a refused write is `WriteRefused` with the reason `invalid`, D45):

- an answer over its length (200 or 2,000 user-perceived characters);
- a check box or choice given a value it can't hold;
- a field key that isn't a well-formed key;
- an `item_for` answer whose item this build's form doesn't have, or
  whose item doesn't list that catalog key (updated on 2026-12-08, 6.6);
- a report year in the future, or a `filed_on` in the future.

**Advises**, in one list from one domain function, shown under "Before
you build" and never stopping "Build PDF":

- 3 of 7 isn't met for the year, with the rule's source;
- fewer than three boxes are checked in Part II, or a checked activity
  isn't Met;
- no plan was in effect for the year;
- a Part I line is empty (no owner, no account number, no county);
- the year is past and the owner and tract details are today's;
- answers copied from an earlier year haven't been looked at (how
  many);
- a practice may belong in one of several items;
- photos or documents aren't on this phone, or can't be put in the PDF;
- characters that won't print;
- the PDF is over 20 MB;
- answers longer than their blanks, when they change the form's length:
  "Three answers are longer than their blanks. The form will have 10
  pages, not 9." (2026-12-08);
- the form's revision: "These pages are the app's copy of TPWD's form
  PWD 888-W7000 (07/08), not TPWD's file. Check with your appraisal
  district that it accepts them."

A mismatch between related records is advice, never a block (O18).

**RPT-11, and what the form's pages say** (revised on 2026-12-08).

- **The line leaves the form's pages.** The first design printed "Laid
  out by Wildlife Plan Tracker from TPWD form PWD 888-W7000 (07/08).
  Not a TPWD publication." at the foot of each form page. O62 asks for
  pages that match TPWD's, and a line TPWD's page doesn't have breaks
  that. A form page now carries TPWD's footer and nothing of the app's.
- **It moves to the cover.** The cover page prints
  `importantParagraphs`' first three sentences (not affiliated with or
  endorsed by TPWD; no guarantee of approval; the owner is responsible
  for what is submitted), and under them: "Pages 1 to 9 are TPWD's form
  PWD 888-W7000 (07/08), filled in and printed by Wildlife Plan Tracker
  0.6.0. They are not a TPWD publication.", followed by TPWD's two
  credit lines from the form's file (6.4). Every report has a cover,
  with the form or without it, so RPT-11's "every report" holds. About
  has the three sentences already and gains TPWD's credit (6.4).
- **It is also in the PDF's properties** (6.8), which travel with the
  file when the pages are split up on paper.
- **The app never calls its copy official.** Its screens, the cover and
  the release notes say "TPWD's form PWD-888, printed by the app". The
  form is the owner's signed statement; the app only prints it.
- **What this gives up:** a form page separated from its cover shows no
  sign of the app. That is what the owner asked for, and it is what a
  form typed into TPWD's Word file looks like.
- **If TPWD asks for a notice** when the owner writes to it, the notice
  is one more item in the form file's `footer` list: a data change.

For context, how others handle it (the owner's question of 2026-12-07):
WildComply presents its output as "the official PWD-888 form";
TexasWildlifeExemption.com says it is "not affiliated with" TPWD or any
appraisal district; Bastrop CAD publishes its own fillable PDF copy of
the form with TPWD's footer. None of this settles what TPWD permits.

### 6.11 Ready for sync

| Rule | `report_answers` | `reports` |
| --- | --- | --- |
| D1 ids | UUID v5 from the property, the year and the field | UUID v4 |
| D5 one write path, registry roles | Yes; 6.2's roles | Yes; everything about the build is set once |
| D6 wire names | Table, columns, field keys and the values `yes` and `no` are permanent. (Updated on 2026-12-08: so are a `choice`'s option keys and the `pwd888.item_for.<catalogKey>.<itemKey>` and `package.document.<documentId>` key shapes, 6.2) | Table, columns and section keys are permanent |
| D8 CHECKs | Only "the key isn't blank". No UNIQUE | Sizes above 0, the hash's length, the date's form, valid JSON. No UNIQUE |
| D14 property | `property_id` | `property_id` |
| D16, D17 tolerant reading | Unknown keys and values are kept and never rewritten | Unknown section keys are kept |
| D41 a save changes only what changed | Each field is its own row, so it holds by construction; the item editor passes what it opened with | "Mark as filed" names one field |
| D3 deletes | Never deleted by the app | Soft delete; the file goes by the sweep |
| D12 files | — | The path is built from ids; what a phone holds is local |

For the sync design pass:

- A built report's file travels like a photo's original (PHO-6's
  queue).
- The roles table lets a Viewer "export reports", but a Viewer can't
  write to the Drive folder. So a Viewer's build must not need a shared
  row: the renderer returns a file, and recording it is a separate step
  that a Viewer skips. Nothing in v6 has to change for that.
- When a property is deleted, its answers and reports share its
  `deleted_at` (D3). No screen deletes a property yet.

### 6.12 Later features

| Feature | What it needs | Settled now by |
| --- | --- | --- |
| The map page (RPT-6, Next) | Drawn by the renderer itself: tiles read from the tile store and placed on the page, the scene's shapes and pictures as PDF vectors (map.md 3.6; `PdfGraphics.drawShape` takes the same path text). No screen. With no saved imagery and no signal it draws the shapes on a plain ground and says the imagery wasn't on the phone; the advice list offers "Save imagery" first (D20). It needs the fit as a pure function: review item L4, with L3, is built with this story and not in Sprint 6 | The `map` section key; D21, D37, D46 |
| Expenses (RPT-7, Next) | A table of `cost_cents` by activity | The `expenses` section key; the cost column |
| The plan summary PDF (RPT-8, Next) | The same blocks and renderer. It isn't a `reports` row: it can be built again any time | 6.5 |
| Census (section 5; CEN-*) | The census design adds its tables (v7), its section, its column lists and better fill rules for the form's part 7 (route length, counts). Stored answers don't change, since only what a person wrote is stored | D51, D52, D54 |
| The Reports folder in Drive (RPT-3, SYN-7) | Upload a `reports` file; name it from the row | `drive_file_id`, `filed_on`, D12 |
| The Activity Log Sheet (SYN-8, Next) | Write the column lists as raw values | D54 |
| Reading a filled-in plan (IMP-6, Next) | The PWD-885's Part VIII is the PWD-888's Part IV, table for table and row for row (5.7; corrected 2026-12-08). A form file for it, with the same `catalogKeys` and most of the same measurements, would let an import suggest plan practices | 6.4's shape |
| A new revision of the form | A data change: new keys, the revision, the hash, and a new measurement of its page (S06-17's scripts). Old reports keep their `form_revision` | D49 |
| Spanish (NFR-13, Later) | The app's own section titles are translated; the form's wording stays TPWD's. Liberation Sans covers Spanish | 6.7 |
| The Play Store (NFR, Later) | The owner is looking into TPWD's permission for the wording and the logo (O63); written permission is needed if the app is ever sold. If TPWD says no to the logo or asks for a notice, each is a data change (6.4, 6.10) | The terms in the form's file |

## 7. The form, field by field

Three sources: **the app** (worked out from rows, and shown for
review), **the year's answers** (`report_answers`), and **the user** on
paper. Any app value can be overridden by an answer. Keys are shown
without their `pwd888.` first segment.

*Revised on 2026-12-08: how a field prints, the count of fields, Part
II's order and the signature. No key and no source changed.*

**How a field prints** (6.7). A `check` field is one of the form's 280
boxes and prints an X when checked; a `choice` field has a box for
each option and prints an X in the chosen one. A `text` or `longText`
field is one of its 167 blanks and prints in the blank's own type, on
its rule; an answer longer than the blank makes the row taller. The
Word file's 29 one-point fields print nothing and have no key.

### The title, Part I and Part II

| Field on the form | Source | From |
| --- | --- | --- |
| "for the Year(s)" | The app | The report's year |
| Account Number | The app | The live `appraisal_accounts` in order, joined with ", "; each with its county's name when the property has more than one county |
| Owner's Name | The app | The live `property_owners` names in order, joined as `joinWithAnd` does |
| Current mailing address | The app | The first owner's `mailing_street` |
| City, town, post office, state and zip code | The app | The first owner's city, state and ZIP |
| Phone number | The app | The first owner's phone |
| Tract Name | The app | `properties.name` |
| Majority County | The app | `properties.county` |
| Additional Counties (if any) | The app | The names of `properties.additional_counties` |
| Part II: the seven activities | The app, from Part IV (`anyChecked`) | 6.6 |

Keys: `part1.year`, `part1.account_number`, `part1.owner_name`,
`part1.mailing_address`, `part1.city_state_zip`, `part1.phone`,
`part1.tract_name`, `part1.majority_county`,
`part1.additional_counties`, and Part II's seven in the form's order,
which puts census fourth: `part2.habitat_control`,
`part2.erosion_control`, `part2.predator_control`, `part2.census`,
`part2.supplemental_water`, `part2.supplemental_food`,
`part2.supplemental_shelter` (order corrected 2026-12-08).

The form has one owner's address; when owners have different ones, the
advice list says the others aren't on the form.

Two of these blanks are narrow on TPWD's page, and their answers will
often be longer (2026-12-08): the account number's rule is 158 pt wide,
about 28 characters, and the year's 108 pt. Several account numbers
with their counties wrap onto more lines and push Part I down, as they
would in Word.

### Part III and Part V

| Field | Source |
| --- | --- |
| Member of a wildlife property association? Yes or No (`part3.member`) | The year's answers; copies forward |
| Name of the co-op or association (`part3.association_name`) | The year's answers; copies forward |
| Part V: the attachments box (`part5.attachments`; a box 252 pt high on TPWD's page, in 11 pt bold) | The app: the package's sections with their counts ("Work by activity, 46 entries; Photos, 31; Supporting documents, 4") |
| The certification sentence and TPWD's notice | The form's wording |
| Signature, and Date | The user, in ink. Left blank. This is the report's one signature (O64): nothing after the form asks for another |

(Updated on 2026-12-08: QA's round 1, observation 4.) **The date has a
key and is still left for ink.** TPWD's Word file has a blank beside the
signature line ("Date signed", Word field 473), so it is one of the 167
blanks and the form's file keys it: `certification.date`, a `text` with
no rule, not carried. The review screen and the editor don't offer it:

- the app can't know the day the owner signs, a PDF is built before it
  is printed and signed, and a typed date that differs from the day of
  the ink signature is a wrong statement on a signed form;
- the owner accepted "The signature and date are left blank, for you to
  sign in ink." (O64, O67).

The key stays, as every key does (D6). The app uses it for one thing:
**the page to sign is the page that draws this blank,** not "the last
page", since a long answer can push TPWD's notice onto a page after the
signature. `layoutForm` returns the page each field is drawn on, and
"Sign and date: page 9" reads this one. The model leaves the date blank
whatever is stored, so the screen's "left blank" and the page can't
disagree (D52); an answer under this key that arrives from elsewhere (a
later version, another phone) is kept and not printed (D16). Offering
the date later is one more line in the editor and one line less in the
model, and changes nothing stored.

### Part IV

Every item has its own box (`…checked`, rule `workLogged`), and nearly
every item an "Additional Information" line (`…additional`, rule
`workSummary`, copies forward). The table lists the rest. "Answers" are
the year's answers, and they copy forward.

**1. Habitat control**

| Item (key) | Catalog practices | The app proposes | Answers |
| --- | --- | --- | --- |
| Grazing management (`habitat.grazing_management`) | `grazing_management` | — | The grazing system's five boxes; other system and its description |
| Prescribed Burning (`habitat.prescribed_burning`) | `prescribed_burning` | Acres (`loggedAmount`, acres); the burn date (`workDates`) | — |
| Range Enhancement (Range Reseeding) (`habitat.range_enhancement`) | `range_reseeding` | Acres; the date | Seeding method; mixture; fertilized; weed control |
| Brush Management (`habitat.brush_management`) | `brush_management` | Acres | Mechanical and its nine methods; chemical, kind and rate; design, width and length |
| Fence Modification (`habitat.fence_modification`) | `fence_modification` (catalog version 5, S06-16) | — | Target species; technique, gap widths and miles |
| Riparian management and enhancement (`habitat.riparian_management`) | `riparian_wetland_management` (may belong here) | — | Fencing; deferment and its season; vegetation and species |
| Wetland enhancement (`habitat.wetland_enhancement`) | `riparian_wetland_management` (may belong here) | — | Its four boxes |
| Habitat Protection for species of concern (`habitat.species_of_concern`) | `species_of_concern_habitat` | — | Its seven boxes |
| Prescribed Control of Native, Exotic and Feral Species (`habitat.prescribed_control`) | `exotic_invasive_control` | — | Vegetation or animal; species; method |
| Wildlife Restoration (`habitat.wildlife_restoration`) | `wildlife_restoration` | — | Habitat or wildlife; target species; method |

**2. Erosion control**

| Item (key) | Catalog practices | The app proposes | Answers |
| --- | --- | --- | --- |
| Pond construction and repair (`erosion.pond_construction`) | `pond_construction` | The date | Surface area; cubic yards; length of dam |
| Gully shaping (`erosion.gully_shaping`) | `gully_shaping` | Acres treated annually; the date | Total acres; seeding mix |
| Streamside, pond, and wetland revegetation (`erosion.revegetation`) | `bank_revegetation` | The date | Its seven techniques |
| Herbaceous and/or woody plant establishment on critical areas (`erosion.critical_areas`) | `critical_area_planting` | — | Its six boxes |
| Dike/Levee Construction/Management (`erosion.dike_levee`) | `dike_levee_management` | — | Its four boxes |
| Establish water diversion (`erosion.water_diversion`) | `water_diversion` | — | Type; slope; length; vegetated, native and crop |

**3. Predator control** (one block on the form, with one "Additional
Information" line)

| Item (key) | Catalog practices | The app proposes | Answers |
| --- | --- | --- | --- |
| Imported red fire ants (`predator.fire_ants`) | `fire_ant_control` | Its box | — |
| Control of cowbirds (`predator.cowbirds`) | `cowbird_control` | Its box | Method: trapping, shooting, baiting, scare tactics |
| Grackle/starling/house sparrow control (`predator.grackle_starling_sparrow`) | `grackle_starling_sparrow_control` | Its box | The same method boxes |
| Feral hogs (`predator.feral_hogs`) | `feral_hog_control` | Its box | Method: trapping, shooting, M-44, poison collars, other |
| Coyotes, Raccoon, Skunk, Bobcat, Mountain lion, Rat snakes, Feral cats/dogs (`predator.coyotes` …) | `predator_management`, `predator_control_pre_fawning` (may belong to any) | — | Which species; the same method boxes |

**4. Supplemental water**

| Item (key) | Catalog practices | The app proposes | Answers |
| --- | --- | --- | --- |
| Marsh/Wetland Restoration or Development (`water.marsh_wetland`) | `marsh_wetland_development` | The date | Its seven boxes |
| Well/trough/windmill overflow/other wildlife watering facilities (`water.watering_facilities`) | `troughs_and_drinkers`, `well_windmill_overflow`, `water_source_checks` | — | New well, depth and flow; windmill, pump, pipeline; modifications; distance between sources; the ten facility types and how many of each |
| Spring development and/or enhancement (`water.spring_development`) | `spring_development` | — | Its five boxes |

**5. Supplemental food**

| Item (key) | Catalog practices | The app proposes | Answers |
| --- | --- | --- | --- |
| Grazing management; Prescribed burning; Range enhancement (`food.grazing_management`, `food.prescribed_burning`, `food.range_enhancement`) | `forage_grazing_burning_reseeding` (may belong to any) | — | Which of the three |
| Food plots (`food.food_plots`) | `food_plots_warm_season` (also checks "Warm season annual crops"), `food_plots_cool_season` (also checks "Cool season annual crops") | Size (`loggedAmount`, acres, both practices) | Fenced; irrigated; what was planted in each of the four plantings |
| Feeders and mineral supplementation (`food.feeders_minerals`) | `feeders_and_minerals` | Number of feeders (`featureCount`, feeder) | Purpose; species; feed, mineral and feeder types; mineral dispensing and locations; year round, or when |
| Managing tame pasture, old fields and croplands (`food.tame_pasture`) | `tame_pasture_old_fields_cropland` | — | Its three boxes |
| Transition management of tame grass monocultures (`food.transition_management`) | `tame_grass_transition` (catalog version 5, S06-16) | — | Overseeding; species planted |

**6. Supplemental shelter**

| Item (key) | Catalog practices | The app proposes | Answers |
| --- | --- | --- | --- |
| Nest boxes (`shelter.nest_boxes`) | `nest_boxes` | A hint only: how many nest boxes were on the year's map | Target species; cavity type, bat boxes and raptor poles, with how many |
| Brush piles and slash retention (`shelter.brush_piles`) | `brush_piles_slash` | — | Slash or brush piles; number per acre |
| Fence line management (`shelter.fence_line`) | `fence_line_management` | Length (`loggedAmount`, miles) | Initial establishment; plant types |
| Hay meadow, pasture and cropland management for wildlife (`shelter.hay_meadow`) | `hay_meadow_pasture_cover` | Acres treated | Shelter establishment; vegetation; mixture; deferred mowing; mowing; no till |
| Half-cutting trees or shrubs (`shelter.half_cutting`) | `half_cutting` | Acreage | Number of half-cuts |
| Woody plant/shrub establishment (`shelter.woody_plant`) | `woody_cover_planting` | Acreage | Pattern and width; spacing; species |
| Natural cavity/snag development (`shelter.snags`) | `snags` | — | Species; size; number per acre |

**7. Census**

| Item (key) | Catalog practices | The app proposes | Answers |
| --- | --- | --- | --- |
| Spotlight counts (`census.spotlight`) | `spotlight_counts` | Dates A, B and C (`workDate` 1 to 3); later ones go in the summary | Targeted species; length and visibility of the route (from the survey once census exists) |
| Standardized incidental observations (`census.incidental`) | `incidental_observations` | Dates | Targeted species; observed from |
| Stand counts of deer (`census.stand_counts`) | `stand_counts` | Dates | Number of stands |
| Aerial Counts (`census.aerial`) | `aerial_counts` | — | Species; helicopter or fixed-wing; percent surveyed |
| Track counts (`census.track_counts`) | `track_scent_stations` | — | Its four boxes |
| Daylight deer herd/wildlife composition counts (`census.daylight_counts`) | `daylight_herd_composition` | — | Species |
| Harvest data collection/record keeping (`census.harvest_data`) | `harvest_records` | — | Deer or game birds; the five kinds of data |
| Browse utilization surveys (`census.browse_surveys`) | `browse_surveys` | — | — |
| Census of endangered, threatened, or protected wildlife (`census.protected_species`) | `nongame_species_surveys` (may belong here) | — | Species; method and dates |
| Census and monitoring of nongame wildlife species (`census.nongame`) | `nongame_species_surveys` (may belong here) | — | Species; method and dates |
| Miscellaneous Counts (`census.miscellaneous`) | `camera_survey` (also checks "Remote detection (i.e., cameras)") | — | Species; its other sixteen boxes |

### The gaps

| Gap | Which | How it is shown |
| --- | --- | --- |
| On the form, not in the catalog | None since catalog version 5 (S06-16, 2026-12-11), which added `fence_modification` and `tame_grass_transition`. Before it: Fence Modification; Transition management of tame grass monocultures | The user can check them and fill them in on the review screen |
| In the catalog, no item on the form | `forest_management`, `pond_tank_improvements` (the form's only pond item is under erosion control) | On a line of their own under their activity, marked "Not on TPWD's list for this activity" (6.6) |
| In the plan's own words (`catalogKey` null) | Any | The same line of their own |
| One catalog practice, several items | `riparian_wetland_management`; `forage_grazing_burning_reseeding`; `nongame_species_surveys`; `predator_management` and `predator_control_pre_fawning` | "May belong here" on each candidate; on its own line until the user puts it in one or more of them, each an `item_for` answer (6.6; updated on 2026-12-08, Q228) |
| Several catalog practices, one item | The two food plot practices; the three watering practices | Added up |
| The form's blanks say "to be" and "planned" (it shares its Part IV with the plan form) | Dates and amounts throughout | The app fills what was done in the year. The wording stays TPWD's |

By count (corrected on 2026-12-08 from the Word file): the form has 280
boxes and 167 blanks. The app proposes Part I's 9 blanks, Part II's 7
boxes, about 55 item boxes, about 20 amounts and dates, the 42
"Additional Information" lines and Part V's box. The rest, about 220
boxes and 95 blanks, are details only the owner knows, and most stay
the same from year to year, which is what RPT-10 is for. A plan with
eight practices touches eight or so items.

## 8. Proposed decisions

*Accepted by the owner on 2026-12-08 (O65) and recorded in `decisions.md`; Q226 answered yes (O66).*

All proposed on 2026-12-07. **D49, D52, D53 and D55 were revised on
2026-12-08 for O62 to O64;** D50, D51 and D54 are unchanged. None is
accepted yet. For `decisions.md`, under "From the reports design".

| # | Decision | Consequences |
| --- | --- | --- |
| D49 (proposed; revised 2026-12-08 for O62 and O63) | The PWD-888 in a report is drawn by the app from a bundled data file of the form. The file holds what the form asks (its parts, items and fields in TPWD's order and words, each with a permanent key) and what its page looks like (every row's measured height and what is drawn in it: labels, blanks, boxes, rules, shading, and the rows that start a page), with the form's number, revision, source, source hash and terms (D13, D39). **A form with no answers matches TPWD's page:** the same pages, every label within half a point, the same rules, boxes and footer, and nothing of the app's on a form page. **An answer longer than its blank** makes its row taller and moves what follows down, and pages end by the Word file's own rules, with its four section starts kept. The measurements come from TPWD's files (the Word file's structure, and a page Word itself laid out), never from another program's rendering; a row that had to be worked out is marked. TPWD's logo ships as the picture inside TPWD's Word file, unchanged, with its hash, source and terms, and is used only on the form's first page. TPWD's Word file is never shipped, filled or drawn over. The type is Liberation Sans and Serif, with Arial's and Times New Roman's widths. A checked box prints an X and keeps its size. The whole form is printed, practices not done included. The catalog-to-form mapping is in the form's file. A build can leave the form pages out. (P1, P5; replaces "the app's own spacing and page breaks" and "its logo is never used" of 2026-12-07) | The report builds offline with the approved package and looks like the form a district knows; a long answer is never cut off; a new revision is a new measurement and a data change; if TPWD refuses the logo or asks for a notice, that is a data change too; and a district that wants TPWD's own file still gets the evidence package. |
| D50 (proposed) | A year's answers are rows of `report_answers`: one per property, year and field key, with a UUID v5 id from the three. `value` is what changes, in one merge group with `copied_from_year`. No row, or null, means the app's value; empty means blank on purpose. Keys are permanent and have no list CHECK; a key or value this build doesn't know is kept, read as no answer and never rewritten (D16, D17). Starting from last year writes this year's rows through the write path, marked with the year they came from until a person edits or keeps them. A year's choices about the package are answers too. (P2; D27) | Two people's answers to different fields both survive, a form revision needs no migration, and copying on two phones makes the same rows. |
| D51 (proposed) | A report is worked out, never stored: by one pure function from today's rows and the year's answers, with the year and today passed in. Plan versions, places and the boundary answer for the year (D37); the owner and tract details are today's, and a year's answer can override any of their lines. What is kept is each built PDF: a `reports` row, set once (year, plan version, app version, form revision, sections, pages, size, hash), and its file, named by ids (D12), never changed and never built over. Building again adds a row. (P3; H7; RPT-5) | A late entry or a corrected place reaches the form; a better rule (census) needs no migration; what was filed can always be opened. |
| D52 (proposed; revised 2026-12-08) | One model sits between the data and the page: `YearReport` in `core/domain/report/`, holding the filled form and the sections by permanent key. The review screen, the PDF, the CSV and the tests read it. A section with nothing behind it is absent from the model, the index and the build's record. The page is a second pure step, in two halves: the form's pages as positioned lines, rules and boxes (`layoutForm`), and the evidence sections as a flat list of blocks (`layoutReport`). `pdf`'s types stay inside `core/report/pdf/`, behind a renderer interface, and the renderer only draws what the pure steps placed. (P4; D10, D21) | The screen and the PDF can't disagree, what a report says and where the form's ink goes are tested without a PDF, census adds a section without touching stored rows, and the package can change. |
| D53 (proposed; revised 2026-12-08) | Text whose length a person controls can always cross a page. On the form's pages the app's own layout breaks every answer into lines and places each line; a row taller than a page splits between lines; none of `pdf`'s rows, columns, tables or page lists is used there. In the evidence sections such text is a block of its own, never placed in a column, a row or a table cell unless a validated limit of 200 characters or fewer holds it. The fonts are bundled, and their widths and coverage are read from the font files themselves, so lines and pages break the same on every phone and in tests, and what is measured is what is drawn. A character the fonts lack is replaced visibly by one pure function, and the review screen says which. A build runs off the main isolate, can be stopped, and is stopped at a time limit. One test builds the longest allowed value of every field and finds every character of it on the pages. (P4, P7; both spikes) | No report hangs or loses letters because of what someone wrote, and a new section can't forget the rule without failing a test. |
| D54 (proposed) | Each kind of record that is exported has one list of columns in `core/domain/report/`: a permanent header, a type and one value function each. The CSV, the report's tables and the Activity Log Sheet are written from it. Headers and order are a wire format (D6): a column is only ever added at the end. The CSV is UTF-8 with a byte order mark, CRLF and RFC 4180 quoting, with ISO dates and plain numbers; its writer, and only it, puts an apostrophe before a text cell that starts with `=`, `+`, `-`, `@`, a tab or a carriage return. (P6) | A spreadsheet built on one year's export reads the next year's, and the Sheet and the report can't drift from the CSV. |
| D55 (proposed; revised 2026-12-08 for O62 and O64) | NFR-15 for reports: no compliance state and no missing evidence stops a build. What blocks is an answer's own form (its length, a value its field can't hold) and a year or filed date in the future. Everything else is advice in one list on the review screen, from one domain function. RPT-11's sentences are printed on the cover of every report and stand in About. The cover also says which pages are TPWD's form, that the app filled them in and printed them, and that they are not a TPWD publication, and it prints TPWD's credit lines; the PDF's properties say what the pages are too. The form's pages themselves carry nothing of the app's, and the app never calls its copy official. The report is signed once, on the form. (P9; O18; replaces "each form page says the app laid it out") | A user is never trapped the week a report is due, every later check has one place to go, and the form's pages match TPWD's without the app hiding what made them. |

**Proposed on 2026-12-08 by the design pass for Sprint 6's build**
(updated on 2026-12-08). One new decision and three amendments, none
accepted yet; D49 to D55 above stand as accepted. For `decisions.md`
once the owner accepts them.

| # | Decision | Consequences |
| --- | --- | --- |
| D56 (proposed) | A restore asks "is this backup from a newer version?" before it judges anything else. It checks only what it needs to read the manifest safely (the zip's size, that the manifest and the database are there, the manifest's own size limit), then compares the manifest's `format` and schema version with its own; above either, the backup is refused as made by a newer version, and no other entry's name, kind or size is looked at. In turn, whatever a later version adds to what a backup may hold (a folder, a kind of file, an entry) comes with a higher schema version or backup `format`. (6.3; QA's Sprint 6 round 1, observation 1; O15) | From v0.6.0 an older app always says the true thing about a newer backup, which O15's promise for v1.x needs. v0.5.0 can't be changed: it calls a v0.6.0 backup that holds a built report "damaged", and the release notes say so. |
| D50, amended | Add: "A `choice` stores the key of one of its options, or empty for neither. Which of several items of the form a plan practice belongs in is an answer for each candidate item, `pwd888.item_for.<catalogKey>.<itemKey>`, `yes` or `no`, copied forward like a detail box. Option keys and these key shapes are permanent." (6.2, 6.6; Q228) | A practice that spans several items is placed in each once and stays there next year; two people's placements for different items both survive. |
| D54, amended | Add: "The values of a column with a fixed list (Activity, Plan status, Unit, yes or no) are a wire format too: each column writes from its own list, a value is never reworded or translated, and a list only grows." (6.9; QA's observation 6) | A screen label can be reworded, and the app translated, without changing what an export or the Sheet says. |
| D49, amended | Add: "A row grows as Word's does: by what an answer needs beyond the room its cell has, which the form's file gives for each blank. Pages end by the Word file's rules, with one rule of the app's own: no page is opened for blocks at the form's end that draw nothing. A face of type the app doesn't bundle prints in its family's regular file." (6.4, 6.7; S06-17's readings) | A long answer moves the rest of the form by what Word would move it; the app never prints a form page with only a footer; the fonts can be five or six without a change to the form's file. |

**Proposed on 2026-12-08 by round 3** (updated on 2026-12-08
(round 3)). Two amendments, neither accepted yet (Q236). D52's holds
only while the renderer is `pdf`'s (section 10, the four packages);
D53's holds for any renderer.

| # | Decision | Consequences |
| --- | --- | --- |
| D52, amended | Add: "Where the renderer needs a part of `pdf` that `pdf` doesn't export, the import is in one file of `core/report/pdf/`, and each such use is held by a test that reads the built file, not `pdf`'s objects. `pdf` changes version only in a commit of its own that runs those tests and the read-back again." (6.7, "The renderer and `pdf`") | An upgrade can't quietly change what a report's file holds, and what to check when `pdf` moves is one file and its tests. |
| D53, amended | Add: "The width the PDF holds for each character is the font file's, exactly, on the form's pages and in the evidence sections alike, from one embedded subset for each face, named with a subset tag. The file's own properties are written as UTF-16 text." (6.7, 6.8; S06-11's readings 2, 5 and 6) | What is measured is what every viewer draws; a program that merges or prints reports can't mistake one subset for another; a property's name reads in a PDF app as it was typed. |

## 9. Proposed stories

For the analyst, who writes the Given/When/Then and the texts. Sprint 6
is the annual report and the CSV; its one schema change is S06-1 (D9).
Each story names what its criteria must pin and the decisions it rests
on.

### Sprint 6 at a glance

*Revised on 2026-12-08 for O62 to O64. S06-2, S06-10, S06-11, S06-12,
S06-14 and S06-15 changed; S06-17 is new; S06-6, S06-8 and S06-13 have
a criterion changed each. Developer 1 now has the data, the rules and
the screens, and Developer 2 the form's page and the PDF, so that the
measuring starts on the first day.*

| Step | Developer 1: data, rules, screens | Developer 2: the form's page, the PDF | Why this order |
| --- | --- | --- | --- |
| 1 | S06-1 Schema v6; then S06-3 Columns and CSV text | S06-2 The form's fields and wording, and the logo | S06-1 is alone in `database.dart` and the registry. S06-2 is a data file and needs nothing |
| 2 | S06-4 Answers: writes and "start from last year" | S06-17 The form's page, measured | S06-4 needs S06-1 and S06-2. S06-17 needs S06-2's list of fields and is the long job, so it starts early |
| 3 | S06-5 The year's report (model); then S06-7 Export CSV | S06-17 goes on; then S06-10 The form's pages: layout, growth, fonts | S06-5 needs S06-2 and S06-3; S06-7 is the first thing a user sees. S06-10 needs S06-17 and is pure; it is tested with values given by key, so it doesn't wait for S06-6 |
| 4 | S06-6 Working out the form | S06-11 The PDF: the form's pages | S06-6 needs S06-5. S06-11 adds `pdf` and needs S06-10 |
| 5 | S06-8 The report screen: review | S06-12 The PDF: the evidence sections | S06-8 needs S06-6. S06-12 needs S06-5 and S06-11's renderer |
| 6 | S06-9 Editing answers; then S06-13 Build, keep, open, share | S06-12 goes on | S06-9 needs S06-4 and S06-8. S06-13 needs S06-1, S06-8 and S06-11; it can start on a renderer that prints the form only |
| 7 | S06-14 Leave the form out; mark as filed (optional) | S06-15 Attached PDFs as pages (last; can slip) | Neither needs a schema change |

Nothing waits for an answer any more: Q221, Q224 and Q225 are answered
(O63, O64). S06-17 goes ahead without Q226 and marks what Q226 would
settle. S06-16 is data and fits anywhere. What can slip without a
schema change: S06-15, then S06-14, then S06-12's documents.

**If Sprint 6 runs long,** the first thing to give is not the match.
It is S06-15, then S06-14. A form that grows correctly but whose 14
computed rows are still unconfirmed can ship, with that said in the
release notes.

### S06-1 Schema v6: answers and built reports

Traces to RPT-5, RPT-10, D1, D5, D6, D8, D9, D12, D14, D17, D50, D51,
O15. Plumbing; nothing a user sees changes.

Criteria must pin:

1. The two tables of 6.2 with their CHECKs and indexes, and
   `file_states.kind` without its list CHECK, in the registry with
   6.2's roles, groups and rules; the registry and wire-name tests
   pass. `[unit]`
2. `_from5To6` (6.3): a schema 5 database with photos, documents and
   their `file_states` rows upgrades with every existing value
   unchanged and both new tables empty. The generated schema test for 5
   to 6 passes. `[unit]`
3. A schema 5 backup restores into the new build. `[unit]`
4. `reportAnswerId` gives the same id for the same property, year and
   key on any phone, a different one when any part differs, and is
   pinned by one known value. `[unit]`
5. `FileKind.report`: the path `reports/<propertyId>/<id>.pdf`,
   `tryParse` round trips it, and the backup and the sweep see the
   folder. A file no row names is swept after the grace period; a
   deleted report's file after 30 days. `[unit]`
6. Both repositories read tolerantly: an answer with an unknown key or
   a value its field can't hold is handed out as stored and never
   rewritten; a `reports` row with unknown section keys or unreadable
   `sections` is listed. `[unit]`

### S06-2 The PWD-888's fields and wording, and the logo

*Revised on 2026-12-08: Q221 is answered (O63), the counts are
corrected, and the logo is added. The page's measurements are S06-17.*

Traces to RPT-9, RPT-11, D13, D39, D49, O63.

Criteria must pin:

1. `assets/forms/pwd_888.json` holds every part, item and field of the
   form in its order (`parts`), with the wording, kinds, `carry`, `fill`
   and `catalogKeys` of section 7, and the source block of 6.4 with the
   source file's hash, TPWD's credit and its terms. `[unit]`
2. The parser reads it; a higher `format` is refused; an unknown kind
   or fill rule is read and left for the user; a file with no `logo`
   entry is read. `[unit]`
3. On the bundled file: every key is well formed and unique; every
   `catalogKeys` entry is in `practices.json`; every catalog practice is
   mapped or named in a list of those the form doesn't have; the
   fields account for all 280 boxes and 167 blanks (a `choice` takes
   one box for each option), and the Word file's 29 one-point fields
   have no key. `[unit]`
4. Each blank, box and option records its place among the Word file's
   476 fields (1 to 476), so S06-17 can tie what it measures to a key;
   no number is used twice and none of the 447 is left out. `[unit]`
5. `assets/forms/pwd_888_logo.png` is the picture inside TPWD's Word
   file, unchanged: its SHA-256 is the one in the file's `logo` entry
   (6.4). `[unit]`
6. No Dart file under `app/lib/` names the logo asset. Its path comes
   from the form's file, so only what draws the form can draw it.
   `[unit]`
7. A second reader checks the file against the form's text, line by
   line. `[manual]`
8. About's data sources list the form "and TPWD's logo as the form
   prints it", with TPWD's two credit lines (for the wording and for
   the artwork), built from the file. `[widget]`
9. TPWD's Word file is not in the repository. `[unit]` (a scan for
   `.doc` files, or a recorded check)

### S06-3 One list of columns, and the CSV's text

Traces to RPT-4, SYN-8, D2, D6, D54. Pure Dart.

Criteria must pin:

1. The 23 columns of 6.9, with their headers and order pinned by a
   test that says a column may only be added at the end. `[unit]`
2. Each column's value for an entry: one-day and ranged dates, each
   plan status, no amount, cents to dollars, several features, each
   "Logged on site" state, late entries. `[unit]`
3. The CSV text: the byte order mark, CRLF, quoting of commas, quotes,
   line breaks and edge spaces, plain numbers, ISO dates and instants,
   and the header alone for no rows. `[unit]`
4. The guard: a text cell starting with each of the six characters gets
   an apostrophe; a negative longitude doesn't. `[unit]`
5. Rows are ordered by start date, then when logged, then id. `[unit]`

### S06-4 Answers: writing them, and starting from last year

Traces to RPT-9, RPT-10, D5, D11, D41, D45, D50, D55, NFR-15.

Criteria must pin:

1. Writing an answer makes or updates the row with the derived id
   through the write path; writing the same value changes nothing;
   "Use the app's value" writes null and keeps the row. `[unit]`
2. The repository runs the form's validations (D11): length by kind,
   in user-perceived characters; a check or choice's values; a
   well-formed key; a year not in the future. A refusal is
   `WriteRefused` with `invalid` and writes nothing. `[unit]`
3. Saving several fields writes only those that differ from what the
   editor opened with (D41). `[unit]`
4. Editing or keeping a copied answer clears `copied_from_year` in the
   same write. `[unit]`
5. "Start from last year" (6.6): it takes the latest earlier year with
   answers; copies only `carry` fields this build knows, with non-null
   values, into fields with no answer; marks them; runs in one
   transaction; and run twice, or on two databases, gives the same
   rows. An unknown key isn't copied and isn't changed. `[unit]`
6. An answer's change of `value` is kept in `changes`. `[unit]`

### S06-5 The year's report: the model

Traces to RPT-1, RPT-2, D2, D37, D51, D52. Pure Dart.

Criteria must pin:

1. `buildYearReport` takes plain inputs, the year and today, and reads
   no clock or time zone (the domain's import test covers the folder).
   `[unit]`
2. The cover's facts: the accounts, acres, owners, the plan version
   that counts and every version in effect in the year. `[unit]`
3. The summary equals `buildYearDashboard` for the same inputs. `[unit]`
4. "Work by activity" has each live entry of the year once, under
   counted, retired, outside the plan's years or unplanned, with its
   features, "Logged on site" read from the boundary on the entry's
   date, "Entered late", and its photos. `[unit]`
5. The photo appendix has the photos of 6.7's rule and no others; a
   photo this phone doesn't hold is marked. `[unit]`
6. Documents: an entry's are in and the property's are out until
   answered; each is marked page, appended or listed. `[unit]`
7. Census, map and expenses are absent, and `sections` lists only what
   is there. With no plan in effect the report still builds. `[unit]`
8. A past year reads that year's plan, places and boundary, and
   today's owner and tract details. `[unit]`

### S06-6 Working out the form

Traces to RPT-9, PLN-11, NFR-15, D49 to D51, D55. Pure Dart.

Criteria must pin:

1. Part I from the rows, as section 7's table: several owners, several
   accounts in one county and in two, no owner, additional counties.
   `[unit]`
2. Each fill rule of 6.6, on entries that are counted, retired,
   unplanned and outside the plan's years, and with a done mark.
   `[unit]`
3. An answer wins over the app's value; null doesn't; empty prints
   blank; the model carries both the value and the app's. `[unit]`
4. Part II follows Part IV, including an item the user checked by hand,
   and can itself be overridden. By O64 (Q223): an activity whose
   planned work was logged is ticked whether its state is Met or In
   progress; unplanned work alone, and work outside the plan's years,
   tick nothing. `[unit]`
5. A practice with no item, and one in the plan's own words, are on a
   line of their own under their activity and count toward Part II.
   `[unit]`
6. A practice with several candidate items checks none, is on its own
   line until one is answered, and the candidates are marked. `[unit]`
7. Two practices in one item add up. `[unit]`
8. The advice list of 6.10, one test per item, each with its source or
   "Recommendation". `[unit]`
9. With the bundled form and catalog: every catalog practice lands in
   an item, a candidate list or a line of its own. `[unit]`

### S06-7 Export CSV

Traces to RPT-4, RPT-3, D54.

Criteria must pin:

1. "Export CSV" for a year writes S06-3's text for that year's live
   entries to the cache folder under 6.9's name and opens the share
   sheet with `text/csv`. `[widget]`
2. A property name with characters a file name can't hold gives a safe
   name. `[unit]`
3. An earlier export in the cache folder is deleted first. `[unit]`
4. A failed write shows a message and shares nothing. `[widget]`
5. The file opens in a spreadsheet app on the phone with accents and a
   note that starts with "=" shown as text. `[manual]`

### S06-8 The report screen: reviewing the year's form

Traces to RPT-9, RPT-11, NFR-5, NFR-15, D25, D28, D52, D55.

Criteria must pin:

1. The screen opens for a property and a year from Home and from
   Property details, and selects the property (D25). `[widget]`
2. The form shows by part as 6.1 describes: each value with its
   source; Part II with the app's reading; Part IV's items with work
   first and the rest reachable. `[widget]`
3. "Before you build" shows S06-6's advice and never disables
   anything. `[widget]`
4. A past year says the owner and tract details are today's. `[widget]`
5. No overflow and 48 dp targets at 320 dp wide and 200% text.
   `[widget]`
6. The screen updates when an entry or a property detail changes.
   `[widget]`
7. *Added on 2026-12-08.* Part V says the signature and date are left
   blank for ink and names the page to sign (O64). When answers make
   the form longer than TPWD's nine pages, the advice says how many
   pages it will have and how many answers are longer than their
   blanks (6.10; the count comes from S06-10's layout). `[widget]`

### S06-9 Editing answers, and "Start from last year"

Traces to RPT-9, RPT-10, NFR-14, D31, D41, D42, D48, D50.

Criteria must pin:

1. An item's editor shows its fields by kind, with the app's value
   where there is no answer, and validates as the user types (NFR-14).
   `[widget]`
2. Save writes only the changed fields and returns; leaving with
   changes asks first, through the form session (D42). `[widget]`
3. "Use the app's value" on a field with an answer. `[widget]`
4. "Start from 2025's answers" shows only when this year has no
   answers and an earlier year has; afterwards the copied answers show
   "Copied from 2025", "Keep" clears it, and the advice counts those
   left. `[widget]`
5. A refused write shows its message and keeps the editor open (D45).
   `[widget]`
6. A late answer after the screen was left changes nothing (D48).
   `[widget]`

### S06-10 The form's pages: layout, growth, fonts and characters

*Rewritten on 2026-12-08 for O62 and O64. It was "Pages: blocks, fonts
and characters"; the evidence sections' blocks moved to S06-12, and the
line "says the app laid it out" is gone (6.10).*

Traces to RPT-1, RPT-2, RPT-9, D49, D52, D53, O62, O64. Pure Dart, and
five font assets (6.7). Needs S06-17.

Criteria must pin:

1. `FontMetrics` reads a bundled font file's own tables: which
   characters it has and each one's width. Known widths of sample
   strings in each of the five files are pinned. `[unit]`
2. **The blank form matches.** `layoutForm` on the bundled form with no
   answers gives nine pages, and against the reference table of S06-17
   every row of 6.7's table holds, one test each: each block on its
   page; each label's start within 0.5 pt, its baseline within 0.25 pt
   and each of its words within 0.75 pt, in the same face and size;
   each rule, side border and band within 0.5 pt, with its thickness
   and gray; each box within 0.5 pt; the logo's box; TPWD's footer on
   every page. `[unit]`
3. **Nothing else is on a form page:** what `layoutForm` places on the
   blank form is the reference table's list, item for item, with no
   item added. `[unit]`
4. **An answer that fits moves nothing.** For every blank, a
   one-character answer leaves every other item of the form where the
   blank form has it; for every box, a check prints an X in 8 pt
   centered in it and moves nothing. `[unit]`
5. **An answer longer than its blank grows its row.** An answer one
   word too long adds exactly one line's pitch to its row; what holds
   to the row's bottom moves down by it, what holds to the top stays,
   the side borders reach the new bottom; every later block moves down
   by the same amount; no earlier block moves. Shown for a blank in a
   table row, for Part I's account number, and for Part V's box (which
   grows only past the lines it already holds). `[unit]`
6. **Wrapping:** at spaces; a word wider than the blank breaks between
   letters; a typed line break starts a line; no line is wider than
   its blank. `[unit]`
7. **Where a page ends** (6.7's five rules): the four section rows
   start a page whatever the answers; a block that doesn't fit moves
   whole, and a heading moves with the block it stays with; a block
   that may split, and one taller than a page, divide between lines
   with their borders on both parts; every page has the footer and the
   numbers run on. A long answer under habitat control gives ten pages
   with pages 4 on unchanged but for their numbers. `[unit]`
8. **The worst case** (D53): the longest allowed value in every field,
   with a typed line break after every character in one `longText`. It
   finishes within a stated time; every character of every answer is
   on the pages, in order; nothing is placed outside the text area but
   the footer. `[unit]`
9. The printable-text function replaces what the fonts lack with "?",
   reports what it replaced and leaves the rest alone, taking its
   coverage from `FontMetrics`. `[unit]`
10. The fonts' license is on the Licenses page, naming the five files
    (as O32 did for the icon set). `[widget]`
11. `layoutForm` and `FontMetrics` are in `core/domain/report/` and
    import nothing outside the domain (the layers test). `[unit]`

### S06-11 The PDF: the form's pages

*Revised on 2026-12-08: the renderer draws what S06-10 placed, and the
match is proved on the PDF too.*

Traces to RPT-1, RPT-2, RPT-9, RPT-11, D49, D52, D53, D55. Adds `pdf`
(approved); the packages it brings with it are recorded in the handoff.

Criteria must pin:

1. No file outside `core/report/pdf/` imports `package:pdf` (the
   layers test). `[unit]`
2. The form's pages are drawn item by item from `layoutForm`'s result,
   on fixed Letter pages, with none of `pdf`'s rows, columns, tables or
   page lists; the PDF has as many form pages as the layout, and its
   embedded fonts are the bundled files. `[unit]`
3. For sample strings in each face, the width `pdf` draws equals
   `FontMetrics`' width, so a line laid out to fit is drawn to fit.
   `[unit]`
4. The worst-case form of S06-10 renders within a stated time. `[unit]`
5. The render runs in a spawned isolate, "Stop" ends it, and a time
   limit ends it with a failed build. `[unit]`
6. The PDF's properties are 6.8's: the title, the app and its version,
   and the subject saying the pages are the app's print of TPWD's form;
   no owner's name, address or account number. `[unit]`
7. **Read back.** QA reads the built blank form with `pdftotext -bbox`
   and holds every word to the reference table within 6.7's
   tolerances, with a script kept in `tool/forms/`; the result is in
   the QA report. A filled form is read back for an owner's name with a
   curly apostrophe, an X in a checked box and an answer of three
   lines. `[manual]`, recorded; S06-15 makes it a test.
8. **By eye.** The script's nine overlay pictures (the app's blank page
   over the reference page, in two colors) are in the QA report, and
   the owner compares page 1 and one practice page with TPWD's form.
   `[manual]`
9. On the owner's phone: the form builds, opens in a PDF app and
   prints; time and peak memory are recorded. `[manual]`

### S06-12 The PDF: the evidence sections

*Revised on 2026-12-08: it now owns the sections' blocks, the cover's
statement and the footers.*

Traces to RPT-2, RPT-11, PHO-4, PHO-10, LOG-14, D52, D53, D55, O64.

Criteria must pin:

1. `layoutReport` gives the sections' blocks in 6.7's order. Every text
   a person can make long is a block of its own, one per paragraph; a
   test walks the block list of a worst-case report and fails on a
   row, column or cell holding more than 200 characters; every
   `MultiPage` sets `maxPages`. `[unit]`
2. Cover and index after the form, with the right page for each
   section; the index names the page to sign; bookmarks for the
   sections. The form's pages have TPWD's footer only; from the cover
   on, each page has the app's footer with "Page n of N". There is no
   signature page after the evidence (O64). `[unit]`
3. The cover prints RPT-11's three sentences from
   `importantParagraphs`, and under them which pages are TPWD's form,
   that the app filled them in and printed them, with its version, and
   that they are not a TPWD publication; then TPWD's two credit lines,
   from the form's file. No text of the app calls the form official.
   `[unit]`
4. Summary and "Work by activity" as S06-5's model has them; notes as
   paragraphs. `[unit]`
5. Photos: report copies of 1,280 px and 320 px are made with the copy
   maker and deleted after; a missing photo prints its box; the PDF's
   size is within 5% of the copies' total plus the photo-free PDF.
   `[unit]`
6. Documents: the list; an image as a page; a PDF and other types
   listed as "Sent separately". `[unit]`
7. A year with 500 entries and 60 photos builds on the owner's phone;
   time, memory and size are recorded. `[manual]`

### S06-13 Build, keep, open, share and delete

Traces to RPT-1, RPT-3, RPT-5, D3, D5, D12, D43, D44, D48, D51.

Criteria must pin:

1. "Build PDF" runs 6.8's steps; on success there is one new `reports`
   row with the year, the plan version that counts, `appVersion`, the
   form's revision, the sections, pages, size and hash, a `file_states`
   row, and the file at its path. `[unit]`
2. A stopped or failed build leaves no row and no file. `[unit]`
3. Building again adds a second row and file; the first is unchanged.
   `[unit]`
4. The list shows each build's date, plan version, app version, pages
   and size, newest first (RPT-5). `[widget]`
5. "Open" hands the file to the opener; "Share" shares a copy named
   "2026 Annual Report - Home Ranch.pdf" with `application/pdf`.
   `[widget]`
6. "Delete" asks, soft-deletes the row and leaves the file for the
   sweep. `[widget]`
7. Leaving while a build runs asks first; a notification's route asks
   too (D43). A build that finishes after the screen was left shows
   nothing there (D48). `[widget]`
8. A backup made after a build restores the row and the file. `[unit]`
9. The owner builds a real year, signs it on the form's last page, and
   shows it to their appraisal district beside TPWD's blank form (O62;
   Q220's safeguard). What the district says is recorded. `[manual]`

### S06-14 Leave the form out; mark as filed (optional)

Traces to RPT-2, RPT-3, RPT-11, D49, D51, D55.

Criteria must pin:

1. "Leave the form pages out" is the year's answer
   `package.include_form`; the build then starts at the cover, which is
   page 1, says it is an attachment to PWD-888 and still prints
   RPT-11's sentences, without TPWD's credit lines since nothing of
   TPWD's is printed; the index names no page to sign;
   `form_revision` is null and `sections` has no `form`. `[unit]`
   `[widget]` (revised 2026-12-08)
2. "Mark as filed" sets `filed_on`, today by default, never in the
   future; it can be cleared; the list shows it. `[widget]`

### S06-15 Attached PDFs as pages (Sprint 6's last story)

*Revised on 2026-12-08: planned, by O64 (Q225). It can still slip to
the next release; attached PDFs are then listed as "Sent separately".*

Traces to RPT-2 (section 8), PHO-5, F7, D10, O64. Adds `pdfrx`
(approved) and names its Dart half, `pdfrx_engine` (same publisher),
directly, as O29 did for the address lookup. Both sit behind an
interface in `core/platform/` (D10); the handoff records the versions
and what else they bring in.

Criteria must pin:

1. An attached PDF's pages follow the documents list, unchanged, and
   the index and "Page n of N" count them. `[unit]`
2. A PDF that is damaged or needs a password is listed as "Sent
   separately", and the build goes on. `[unit]`
3. The file is read as untrusted input: no path from a row, a size
   limit, and a failure never ends the build (F7). `[unit]`
4. Only the adapter in `core/platform/` imports `pdfrx` or
   `pdfrx_engine` (the layers test). `[unit]`
5. Whether PDFium loads under `flutter test` on the cloud machine and
   in CI is found out first and recorded. If it does, S06-11's
   read-back becomes a test: the built blank form's words, read with
   PDFium, are within 6.7's tolerances of the reference table. If it
   doesn't, the read-back stays QA's recorded check and the handoff
   says why. `[unit]` or recorded
6. The APK's size before and after is recorded in the handoff and the
   release notes. `[manual]`
7. CLAUDE.md's stack table names `pdfrx` and `pdfrx_engine` (the main
   session's edit). `[manual]`

### S06-16 The catalog: the form's two missing practices (data, optional)

Traces to IMP-3, D13. `practices.json` version 5 adds fence
modification (habitat control) and transition management of tame grass
monocultures (supplemental food), each checked against TPWD's
guidelines as `docs/catalog/practices-review.md` did, with new permanent
keys. The form's file then names them. Existing keys don't change.

### S06-17 The form's page, measured (new on 2026-12-08, for O62)

Traces to RPT-9, D13, D39, D49, O61, O62. Scripts and data; no app
code. Needs S06-2's list of fields. Goes ahead without Q226.

Criteria must pin:

1. `tool/forms/` holds the measuring scripts and a short README: they
   fetch TPWD's PWD-888 Word file, PWD-885 Word file and PWD-885 PDF by
   address, refuse a file whose SHA-256 isn't the one in section 2, and
   write the measured file. TPWD's files are not committed (O61).
   `[manual]`, recorded: the scripts are run from a clean checkout and
   give the committed file.
2. `docs/design/data/forms/pwd-888-measured.json` lists the form from
   top to bottom: every table row (288) and every paragraph outside a
   table as a block, with its height, whether it starts a page (four
   rows), may split, or stays with the next, and what is drawn in it
   with its place, face, size, thickness or gray, and what it holds to
   (6.4). Every one of the 280 boxes and 167 blanks is drawn once, tied
   to its key by its place among the Word file's fields. `[unit]`
3. Every block says where its numbers came from: `measured` (TPWD's
   PDF of the PWD-885, for a row the two Word files share, shown by
   comparing the two files' tables) or `computed` (the height rule of
   5.7). The handoff lists every `computed` block; the design expects
   Part II's nine rows, Part III's four, Part V's box, the title's two
   lines and the paragraphs between them. `[manual]`
4. Structure comes from the Word file's bytes, not from a conversion:
   the test pins the six page-break characters in four rows, the row
   and field counts, and the logo's hash. `[unit]`
5. Where a label starts across the page agrees with LibreOffice's PDF
   of the PWD-888 within 0.5 pt on every line with no box before the
   label; each difference is explained in the handoff. LibreOffice's
   PDF is the source of no number. `[manual]`
6. A generator in `tool/` writes the asset's `layout` and
   `test/support/forms/pwd_888_reference.json` from the measured file
   and S06-2's fields; a test fails when the committed files differ
   from what the generator gives. `[unit]`
7. Flowing the blocks by 6.7's rules gives nine pages, the count Word
   stored in TPWD's file. The handoff lists each page's first and last
   row, and how far page 1's content runs, which is the number Q226
   checks. `[unit]` and handoff
8. **When Q226's PDF arrives:** its SHA-256 is recorded, the 14
   computed rows are measured from it, the reference table's pages 1
   to 3 and 9 come from it, and any row of the 274 that differs by more
   than 0.5 pt is reported to the architect before anything is
   changed. Until then this criterion is open and the release notes
   say so. `[manual]`

### Changes proposed on 2026-12-08 (Sprint 6's build)

(Updated on 2026-12-08: new.) For the analyst to apply to
`docs/backlog/sprint-06.md`. All are Sprint 6: each fixes something
v0.6.0 would otherwise ship as a stored value, a file format or a
printed page. Story numbers S06-19 and S06-20 are the next free ones;
the analyst may renumber.

**S06-4 Answers** (Developer 1, being built; Q228 is answered)

- AC2: a `choice` takes the key of one of its options, **or empty**
  (neither box, on purpose). A `check` still takes only `yes` or `no`.
- AC2: the item for a practice with several candidates is **one answer
  for each candidate,** `pwd888.item_for.<catalogKey>.<itemKey>`,
  taking `yes` or `no`; refused as `invalid` when this build's form has
  no item `<itemKey>` or that item's `catalogKeys` doesn't hold
  `<catalogKey>`. This replaces the note's
  `pwd888.item_for.<catalogKey>` holding an item's key: the key gains
  the item, and the value becomes a check's.
- AC5: "Start from last year" copies `item_for` answers (`yes` and `no`
  alike) whose pair this build's form has.
- New: the form's parser refuses a part or item key that is, or starts
  with, `item_for` (`core/catalog/form_file.dart`, which S06-10 also
  changes for the layout's types: the two developers agree the order),
  and a test of the bundled catalog holds that no catalog key has a
  dot. `[unit]`

**S06-6 Working out the form**

- AC6, rewritten: given a practice whose catalog key is in several
  items' `catalogKeys` and no `item_for` answer of `yes`, then it checks
  none of them, is on a line of its own, and each candidate is marked
  with it; given `yes` for one or more candidates, then each of those
  items is filled from the practice's work (its box, its summary), the
  line of its own goes, and the candidates not answered `yes` stay
  marked; `no` reads as no answer; with two candidates answered `yes`,
  Part II's box is checked once. `[unit]`
- AC3: an empty `choice` prints neither box and shows as the user's.
- New: the model leaves `pwd888.certification.date` blank whatever is
  stored (section 7). `[unit]`

**S06-7 Export CSV**

- New: the Activity column writes from its own seven constants in
  `core/domain/report/entry_columns.dart` (today's words, "Census
  counts" included), not from `Activity.label`; QA's test that pins the
  seven values loses "(as built)" and "observation 6" (T3). `[unit]`
  S06-7's files gain `entry_columns.dart`.

**S06-8 The report screen**

- AC2, Part V: the `certification` item is not listed as fields; the
  screen shows the note that the signature and date are left for ink.
- AC8: "Sign and date: page n" names the page that draws
  `pwd888.certification.date`'s blank, from `layoutForm`, not the
  form's last page; shown with answers that leave only TPWD's notice
  on the form's last page. `[widget]`

**S06-9 Editing answers**

- AC1: a `choice` can be cleared: tapping the chosen option again shows
  neither, and Save writes empty; "Use the app's value" still writes
  null.
- AC7: "Put it here" writes `yes` to that item's `item_for` answer; a
  chosen item shows the practice's work and offers the reverse (the
  analyst's text), which writes `no`; putting the practice in a second
  candidate leaves the first.
- The editor doesn't offer the `certification` item.

**S06-10 The form's pages** (Developer 2, next)

- AC1: `FontMetrics` also reads `hhea` and gives a line's pitch; pinned:
  12.65 pt at 11 pt in each Sans face, 13.80 at 12 pt and 11.50 at
  10 pt in Serif. The mapping is tested: `Arial` to Liberation Sans,
  `Times New Roman` to Liberation Serif, and a face that isn't bundled
  to its family's regular file. The five files' sizes and hashes are
  recorded (2,044,108 bytes in all for 2.1.5).
- AC2: nine pages by 6.7's seven rules; the test also holds that page
  9's blocks end at 726.88 pt and that without rule 7 the blank form
  has ten pages (so the day Q226 changes the heights, the test says
  the rule has stopped acting).
- AC5, rewritten to 6.7's "How much a row grows": a row grows by
  `max(0, n × pitch − room)`, the greatest over its blanks, and things
  move by their `hold`. Shown, with the numbers taken from the layout's
  `room`, for: a blank with room for one line (the second line adds one
  pitch and the first line stays); a bottom-held blank with spare room
  (the row grows by less than a pitch and the last line sits on the
  rule); Part I's "Current mailing address" (centered: the label moves
  down by half the growth and the lines stay centered); the account
  number (floating, Serif at 12 pt: its growth is added to the "Part I"
  line's block and Part I's table moves down by it); the year (four
  lines fit before the title row grows); and Part V's box (17 lines
  move nothing, the 18th grows the box by what it needs). In each,
  every later block moves down by the growth and no earlier block
  moves. `[unit]`
- New: after any growth no border opens: each upright rule and side
  border that met the rules above and below it on the blank form still
  does. Shown on Part I's rows and one Part IV row with upright rules.
  `[unit]`
- AC7: add rule 3's chain and floating rows (a floating row is on its
  next block's page and is never divided); rule 6 (b14's 12 pt are
  dropped when a long Part I answer pushes "Part II" to the top of
  page 2, and kept otherwise); rule 7 (a filled-in form whose notice
  ends within 13.8 pt of 720 has no extra page; when the notice itself
  doesn't fit, it starts a page and the count includes it). `[unit]`
- New: `layoutForm` returns, beside the pages, the page each field is
  drawn on and which answers made a row grow (S06-8 AC8 and the advice
  read them). `[unit]`
- New: the parser reads `layout` into domain types with 6.4's
  tolerance (unknown properties ignored, an unknown drawn thing
  skipped, a block without its numbers makes the file unreadable).
  `[unit]`
- Notes: the handoff names the 27 `computed` blocks, not 14. If Q230
  is answered yes, a sixth file (Liberation Serif Bold, 370,196 bytes)
  is added with its hash, its line in the mapping and on the Licenses
  page, and the year's answer is pinned in it.

**S06-13 Build, keep, open, share and delete**

- No change. Its AC8 (a backup made after a build restores the row and
  the file) stands; the restore's order is S06-20's.

**S06-17 The form's page, measured** (Ready for QA)

- AC8, added to what Q226's PDF settles: record its page count, and
  where TPWD's notice ends on page 9. Nine pages: the five computed
  blocks of page 9 are measured from it. Ten: the architect is told
  before anything changes (6.7, rule 7; Q231).

**S06-19 The layout says how a row grows (new; data; Developer 2,
before S06-10's AC5)**

Traces to RPT-9, D13, D49, O62; design 6.4, 6.7. Scripts, the measured
file, the form file's `layout` and the reference table; no app code.
QA verifies it with S06-10.

1. Every one of the 167 blanks in the measured file and the layout has
   `room`, at least its line's pitch: the row's inner height less the
   rest of its cell's content, from the Word model
   (`word_model.layout_row`), moved for a `measured` block that takes
   height by its measured height less the model's (a floating row keeps
   the model's). Pinned: 31 blanks have room for one line only; Part
   V's box 227.35 pt; the year 47.2; the account number 18.0; Part I's
   seven between 17.25 and 22.25 (the model's numbers; a measured row's
   may differ by the height rule's error, 1.44 pt at the 95th
   percentile). `[unit]`
2. Every upright rule whose top end is in its block's top half and
   whose bottom end is in the bottom half is marked `stretch`: 44 of
   the 53, in 22 blocks. `[unit]`
3. The generator carries both, and the regenerated reference table
   places every item of the blank form where it did before. `[unit]`
4. The measuring's README says how `room` is worked out. `[manual]`

**S06-20 A restore asks "newer version?" first (new; either developer;
needs nothing)**

Traces to NFR (backup and restore), O15, D13, D56 (proposed); design
6.3. Files: `core/domain/backup.dart`, `core/data/backup_service.dart`
and their tests; no Sprint 6 story shares them.

1. Given a backup whose manifest has a schema version or a `format`
   above this build's, and an entry whose name this build doesn't know
   (a new folder, a new kind of file), when it is restored, then it is
   refused as made by a newer version, not as damaged. `[unit]`
2. Given a backup of this build's version with a name it doesn't know,
   an entry that isn't a plain file, a name listed twice or a size over
   the limit, then it is refused as before. `[unit]`
3. Given a zip with no manifest or no database, then "not a backup", as
   before; given a manifest over its size limit or that doesn't parse,
   then damaged, and nothing was unpacked in any refused case. `[unit]`
4. Given the folders a backup may hold, then a test pins them beside
   the schema version, and fails when a folder is added without a
   higher schema version or backup `format`. `[unit]`
5. The release notes for v0.6.0 say: "A backup made with v0.6.0 can
   only be restored with v0.6.0 or later; an older version may call it
   damaged. Update the app before restoring." `[manual]`

### Changes proposed on 2026-12-08 (round 3)

(Updated on 2026-12-08 (round 3): new.) For the analyst to apply to
`docs/backlog/sprint-06.md`. All are Sprint 6. The S06-11 and S06-12
changes apply once the owner approves the four packages; if not, see
section 10.

**Q233 and Q234** are closed: Q233 "No change"; Q234 "Yes, and
`layoutForm` already does".

**S06-4 Answers** (no code change)

- QA's test "QA S06-4 AC5 (round 2, as built, observation 10) …" in
  `report_service_test.dart` loses "(as built)" (T3). The developer's
  line in "S06-4 AC2, Q228 (b): an item_for answer is refused …" ("An
  item that is the practice's only one is a pair the form has")
  stands.

**S06-6 Working out the form** (`Todo`)

- AC6 gains: given an `item_for` answer, `yes` or `no`, for a practice
  whose catalog key is in one item's `catalogKeys` only, then the form
  is what it is without that answer: the practice fills its one item,
  and no item is marked "may belong here". `[unit]`

**S06-10 The form's pages** (`Ready for QA`; the code already does it)

- AC7, rule 7, gains: an empty block at the form's end that the form's
  file marks as starting a page opens no page, and the page count is
  still the page of the last block that draws (a small layout). QA may
  add the test in its round of S06-10. `[unit]`

**S06-17 The form's page, measured**

- AC7 gains, built with AC8 at the latest or with the next change to
  `tool/generate_form_layout.dart`: `flowForm` skips a forced page
  start for a block after the last one that draws, as `layoutForm`
  does (one condition); the generator still gives the committed
  `pwd_888.json` and `pwd_888_reference.json` byte for byte (AC6's
  test). The fixing change deletes QA's "QA S06-17 AC7 (round 2, as
  built, observation 13) …" in `generate_form_layout_qa_test.dart` and
  puts in its place a test that the block opens no page (T3). `[unit]`

**S06-11 The PDF: the form's pages** (blocked; these change the held
renderer and its tests)

- AC1 gains: and no file but `core/report/pdf/pdf_internals.dart`
  imports `package:pdf/src/`. That file holds the two things the
  renderer needs that `pdf` doesn't export: a number (for `/W`) and a
  text string (for the properties).
- AC2 gains, fonts: each embedded font is named, in both of its
  `/BaseFont` entries and its descriptor's `/FontName`, by the bundled
  file's PostScript name after a tag of six capital letters and a plus
  sign; the five tags differ; and the same job built twice gives the
  same names. It replaces the held test's "the base fonts are the five
  names".
- AC2 gains, logo: the PDF's logo is one picture, 669 by 669, drawn
  once; its pixels read from the file are the asset's, pixel for
  pixel; and its mask is opaque everywhere. It replaces 6.7's "its
  bytes are the asset's" for the PDF.
- AC3, rewritten: given sample strings in each of the five faces, when
  the file is built, then the widths **the file holds** (each font's
  `/W` array and `/ToUnicode` map, read from the file's bytes) give
  each string `FontMetrics`' width to within 0.001 pt at each size the
  form uses; and a plain `PdfTtfFont` of `pdf` still writes
  whole-number widths, in a test named for S06-11's reading 2 that
  says the app's override goes the day it fails. `[unit]`
- AC6 gains: the title, creator, producer and subject are written as
  UTF-16 text strings; a property's name with a no-break space reads
  back from the file as typed (as built it reads "€"), and so does one
  with a curly apostrophe. With an emoji it reads back as Q235 is
  answered: as typed, recommended.
- AC7's record gains `pdffonts`' lines for the blank form: the five
  fonts, embedded, "sub yes".
- Notes for the developer: the app's font class does both jobs (the
  exact `/W`, and `fontName` with the tag, worked out once from the
  font's name and the characters drawn; `crypto` is at hand for the
  hash). `pdf` changes version only in a commit of its own that runs
  this story's tests and AC7's read-back again. The handoff's reading
  6 ("QA shouldn't read it as whole fonts") is replaced by the tag.

**S06-12 The PDF: the evidence sections** (`Todo`)

- AC2 gains: the built package holds one font program for each bundled
  file drawn with, shared by the form's pages and the sections (five,
  or six with Q230, never ten), each with exact widths and its tag.
- Notes for the developer: `pdf`'s widgets get the document's own font
  objects through a `pw.Font` whose `buildFont` returns them. Photos
  go in with `PdfImage.jpegStream`, never `PdfImage.file` or
  `pw.MemoryImage` (6.7); AC5's size check already shows the bytes
  pass through.

**CLAUDE.md's stack table** (the main session's edit, if the owner
approves): `pdf`'s row names the four packages it brings and that the
app imports none of them.

### Changes proposed on 2026-12-11 (round 4)

(Updated on 2026-12-11 (round 4): new.) For the analyst to apply to
`docs/backlog/sprint-06.md`. All but the last are Sprint 6 and are
wording, plus one test's name and expectations; no app code changes.
The last is a later story. Nothing here needs the owner: the
producer's text was this design's (6.8), not an owner's decision, and
O70 and O71 stand as they are. The main session may say it in a
sentence of v0.6.0's release notes ("A report with attached PDFs'
pages names PDFium, which put the pages in, as its PDF producer; its
creator is still the app").

**Observation 22** is closed "No change": a build with attached PDFs'
pages says "PDFium" as its producer (6.8).

**"Texts and labels", "The PDF"**: the row "Its creator and producer"
becomes two rows.

| Where | Text | Source |
| --- | --- | --- |
| Its creator | "Wildlife Plan Tracker 0.6.0" (the version without the build number), in every build | Design 6.8 |
| Its producer | The creator's text, "Wildlife Plan Tracker 0.6.0", in a build with no attached PDFs' pages. "PDFium" when attached PDFs' pages are in (S06-15): PDFium then writes the file and names itself. It is PDFium's text, not the app's, and a test pins it, so a change shows on the commit that changes `pdfrx`'s version. (Updated on 2026-12-11: observation 22; design 6.8, round 4.) | Design 6.8 |

**S06-11 The PDF: the form's pages** (stays `Done`)

- AC6's first sentence gains, after "account number.": "In a build
  with attached PDFs' pages (S06-15 AC9) the title, creator, subject
  and creation date are the same and the producer is "PDFium" (design
  6.8, round 4; observation 22)."
- AC6's bullet "Written as UTF-16" begins "**The renderer writes** the
  title, creator, producer and subject as PDF text strings in UTF-16
  …" (was "The title, creator, producer and subject are written as …"),
  and gains at its end: "After PDFium's save (S06-15) the title,
  creator and subject are still UTF-16 text strings with the same
  text; the producer is then PDFium's own "PDFium"."

**S06-15 Attached PDFs as pages** (stays `Done`)

- A new criterion, AC9: "Given a build with attached PDFs' pages, then
  the file's title, creator, subject and creation date are the
  rendered file's, read from the file's bytes, the first three still
  UTF-16 text strings; its producer is "PDFium"; and no property holds
  anything from an attached PDF's own properties (its title, author or
  producer). [unit]" (Design 6.8, round 4; observation 22.)
- The test "S06-15 (as built, observation 22; the handoff's reading 4):
  with attached pages put in, the producer is "PDFium", not the app's"
  in `pdf_pages_pdfium_test.dart` becomes "S06-15 AC9 (observation 22):
  with attached pages put in, the producer is "PDFium" and the other
  properties are the rendered file's" (T3: closed "No change", so it
  loses "(as built)"), and its comment says what 6.8 decided. It gains
  AC9's other expectations: its attached PDF is given a title, an
  author and a producer of its own (`pw.Document(title:, author:,
  producer:)`), and none of the three texts is in the built file's
  properties; the title, creator, subject and creation date read back
  equal to the rendered file's. The spike saw this hold for an
  attached file's title and producer (its author sits in the same
  object, which PDFium doesn't copy), and `pdfinfo` shows QA's round 8
  file with the rendered file's title, creator, subject and date. QA's
  next report then lists 45 "(as built)" tests.
- In "QA round 8's observations 22 to 25", row 22's "Where it goes"
  becomes "**Closed, no change** (design 6.8, round 4): accepted, with
  S06-11 AC6, "Texts and labels" and S06-15 AC9 saying so", and row
  25's names the later story below. S06-15's Status line drops
  "observation 22 … before the release".

**Observation 25: a later story, optional** (after v0.6.0; the files
are `core/platform/pdf_pages.dart`, `core/data/report_attached_pdfs.dart`
and `core/data/report_build_service.dart`, with
`test/support/pdf_page_fakes.dart`). "An insert that is told to stop
leaves no file":

1. `PdfPages.insert` takes `bool Function()? stopped`, as
   `ReportPhotoCopies.make` does (S06-23). `PdfiumPdfPages.insert`
   reads it after each file is opened, in each chunk's write (or
   through `saveTo`'s `PdfDocumentSaveCancellationToken`) and last
   before the rename, with no `await` between that check and the
   rename. Stopped, it gives false and leaves neither the target nor
   its `.part`. `[unit]`, with PDFium.
2. `ReportAttachedPdfs.insert` sets the flag when its time limit
   passes, and deletes the target again when the adapter's future
   ends, not only at the limit (a rename may be in flight as the limit
   passes). Given a fake whose insert writes its target after the
   limit, then no `<id>.pages.pdf` is left once it ends, and the build
   is rendered again with the PDFs "Sent separately" as now. `[unit]`
3. The build passes "Stop" in as well (`() => build._stopped`): given
   "Stop" during an insert, then the insert ends at its next check and
   the build ends stopped with no file and no row. `[unit]`

No sweep of `report-builds` is asked for. One would also clear what a
build killed with the app leaves (S06-13's readings 3 to 5, closed "as
built": Android clears the cache), and if that is ever wanted it is a
story of its own that deletes by age, since the folder may hold a
running build's files.

### Also for the analyst

- `core/domain/annual_report.dart` keeps its name; new code is in
  `core/domain/report/`.
- CLAUDE.md's stack table: `pdf` moves out of "Later sprints" when
  S06-11 adds it, and `pdfrx` with `pdfrx_engine` when S06-15 does; the
  fonts and the logo are assets, not packages, and get a line each; the
  layout gains `core/report/`, `features/reports/`, `assets/forms/`,
  `assets/fonts/` and `tool/forms/`. That is the main session's edit.
- The texts of 6.1 and 6.10 are suggestions; nothing stored depends on
  them. One rule for every text (2026-12-08): the app's copy of the
  form is never called official.
- **S06-17's scripts** (2026-12-08). The spike's are a start: a reader
  of the Word file's bytes, a reader of a PDF's text and shapes, and
  the comparison (5.7; they are in the session's scratchpad under
  `rpt-rev/src/` and the main session has their paths). They are
  Python with pdfminer, because reading a PDF's rules and boxes needs
  a PDF reader and no approved Dart package has one. They run by hand
  when the form's revision changes, never in the app or in CI; the
  generator of S06-17's criterion 6 is Dart, like the map's. The
  recommendation is to commit them, so the measurement can be repeated;
  if the main session would rather keep Python out of the repository,
  only the measured file and a README of how it was made are
  committed, and S06-17's first criterion changes to say so.
- **Release notes for v0.6.0** say what 6.7 lists under "Where
  'identical' does not hold", in a sentence each.

## 10. For the owner

*Revised on 2026-12-08. Q220 to Q225 are answered (O62 to O64); each
keeps its text as asked, with the answer under it. One question is
new, Q226. After it comes what this revision decided from those
answers, for the owner to overturn.*

### Open

**Q226. Can you send a PDF of TPWD's blank form, made by Microsoft Word
itself?** Open TPWD's Word file in Word on a computer, type nothing,
and save it as a PDF (File, Save As, PDF). It takes a minute. Word
decides where each line and page break goes when it opens the file,
and no copy of Word is available to the team. Without it the app's
page is matched to TPWD's own PDF of the sister form, PWD-885, which
covers 274 of the form's 288 rows exactly; the other 14 rows (Parts
II, III and V) and the first three page breaks are worked out by rule
(5.7).
*Recommendation: yes. It is the only way to see Word's own page 1. The
build doesn't wait for it: S06-17 marks what it would settle, and the
numbers are corrected when it arrives. If you have no Word on a
computer, Word on a phone or on the web is second best; say which you
used. Bastrop CAD's PDF copy of the form may also serve if it was made
from TPWD's Word file, but its site can't be reached from the cloud
session, so you would have to download it.*

(Updated on 2026-12-08: Q226 is answered yes, O66; the PDF has not
arrived yet. Q230 to Q232 are new, from the design pass for Sprint 6's
build. Nothing being built waits for any of them.)

**Q230. Should the year on the form's first page print in bold, as Word
prints it?** In TPWD's Word file the blank after "for the Year(s)" is
set in Times New Roman bold. The five font files you approved (O65)
have Times New Roman's stand-in only in regular, so the app would print
"2026" there in the right typeface but lighter than Word does. A sixth
file, Liberation Serif Bold (0.37 MB, the same maker and license),
makes it bold.
*Recommendation: yes, add it. It is the same reasoning that added the
fifth file for the page numbers, and the year is on the first page of
every report. If you would rather stay at five, the difference is
listed in the release notes and nothing else changes; the file can be
added in any later version without touching stored data.*

**Q231. If Word's own PDF of the blank form (Q226) turns out to have a
tenth page with nothing on it but the footer, should the app print
that empty page too?** By the measurements so far, the last paragraph
of TPWD's file, which prints nothing, falls just past the end of page
9. Either Word puts it on an empty tenth page, or five rows of page 9
that had to be worked out are about 7 pt too tall; only your PDF will
say. The app is being built never to print a form page that has only a
footer on it.
*Recommendation: no, don't print it. A numbered sheet with nothing on
it helps nobody at the appraisal district, and a filled-in form needs
the same rule anyway. If your PDF has nine pages, the question goes
away and the five rows are corrected from it.*

**Q232. Accept D56 and the amendments to D49, D50 and D54 (section
8)?** In short: a restore says "made by a newer version" before it
calls a backup damaged (D56); a row of the form grows by what Word
would grow it, and the app prints no empty form page (D49); a practice
that fits several of TPWD's items can be put in more than one, and
stays there next year (D50); and the words an export writes in its
Activity and similar columns never change (D54).
*Recommendation: yes to all four.*

(Updated on 2026-12-08 (round 3): Q235 and Q236 are new; the analyst
may renumber them. The question the main session is asking about
`pdf`'s four packages gets the architect's recommendation here, and
what declining would mean.)

**Q235. When a property's name has an emoji in it, should the PDF's
title show the name as you typed it?** The title is what a PDF app
shows as the document's name; it is not printed on any page. The
form's pages can't print an emoji: they print "?" in its place, and
the review screen says so before the build. As built, the title would
show two "�" marks where the emoji is.
*Recommendation: yes, as typed, emoji and all. The other choice is
the title as the page prints it, with "?". Either way the two marks
go, and so does a second fault found on the way: a name with a
no-break space in it, as pasted text often has, would show "€" in the
title (6.8).*

**Q236. Accept the amendments to D52 and D53 (section 8)?** In short:
what the app uses from inside `pdf` sits in one file and is held by
tests that read the built PDF, and `pdf` is only upgraded on purpose
(D52); the PDF's letter widths are exactly the fonts', each font is
embedded once and named as the PDF format asks, and the file's
properties are written so that any name reads right (D53).
*Recommendation: yes to both.*

**The four packages `pdf` brings: barcode, qr, bidi and image.**
*Recommendation: approve them.* What was checked, in the pub cache:

- `pdf` and `printing` are on the approved list (CLAUDE.md).
  `pdf`'s `pubspec.yaml` requires the four whatever it is used for,
  and `printing` is built on `pdf`.
- All four are plain Dart: their sources have no native code, no
  plugin and no network call. `image` can read and write picture
  files when a caller asks it to; the app never asks. Their licenses
  are Apache 2.0 (barcode), a BSD-style text (qr) and MIT (bidi,
  image).
- The app imports none of them. In `pdf`, barcode and qr are reached
  only from its barcode widget, which the app never draws; bidi from
  its text handling for right-to-left scripts; image from the places
  that decode a picture. With photos passed as their JPEG bytes
  (6.7), image only ever reads the app's own logo.

**If you decline them: a PDF writer of the app's own.** It would live
in `core/report/pdf/` behind the same `ReportRenderer` (D52), so for
the form's pages nothing outside that folder changes. It is not
designed here; the sizes are estimates, not built.

- **What it must write:** the file's structure, straight to the file
  (objects, the cross-reference table, compression with `dart:io`);
  pages of text, filled rectangles and pictures; for each font a
  subset of the TrueType file (accented letters are built from parts,
  which a subset must follow), its font dictionaries, widths and the
  map back to text; JPEG photos as they are and the logo's PNG
  decoded; the properties; bookmarks.
- **How big:** about 1,300 to 1,500 lines with as many again of tests.
  For scale, `pdf`'s font reader and subset writer alone are 1,092
  lines, and its core without widgets 12,931.
- **S06-12 changes too.** The evidence sections are designed on
  `pdf`'s page lists (paragraphs that cross pages, the index inserted
  afterwards, "Page 12 of 38"). Without `pdf` they need a second
  layout of the app's own, perhaps 800 to 1,200 lines more, and D53's
  second half is rewritten. In stories: S06-11 built again and S06-12
  designed again, about three stories where there is one, and v0.6.0
  later by that much.
- **What it risks.** The font subset is where such writers go wrong,
  and a wrong one shows as missing or wrong letters in some viewers
  only; the tests here read with poppler, and with PDFium after
  S06-15, not with Acrobat or an appraisal district's printer. Every
  later need (the map page, links, a tagged PDF) is the app's to
  write. And the team maintains it for good, where `pdf` has years of
  use behind it.
- **A cheaper form of it:** embed the five fonts whole. The riskiest
  part goes, and every report grows by about 1.07 MB (the five files
  compressed, measured), against 80 KB for a blank form today.
- **What it would give:** no outside code between the report and its
  file, and none of the workarounds of 6.7 and 6.8. That is not
  enough to choose it over four plain-Dart packages.
- **Not recommended either way:** a cut-down copy of `pdf` kept in the
  repository, or empty stand-ins for the four through
  `dependency_overrides`. The first brings the same code in with
  nobody maintaining it; the second can break at any `pdf` release.

### Decided in this revision, for you to overturn

Each follows from your answers. Say so if you would rather not.

- **The line "Laid out by Wildlife Plan Tracker … Not a TPWD
  publication" leaves the form's pages** and moves to the cover and to
  the PDF's properties (6.10). A form page separated from its cover
  then shows no sign of the app, as you asked. If TPWD's reply on
  permission wants a notice on the form, adding one is a data change.
- **The logo is the picture inside TPWD's Word file,** unchanged, used
  only on the form's first page (6.4). If TPWD says no, it comes out
  by a data change and nothing else moves.
- **Five font files, about 2.0 MB, where Q224 said three and 1.2 MB**
  (6.7). The form has one line in bold italic, and TPWD sets its page
  numbers in Times New Roman, which needs Liberation Serif (same
  maker, same license). Without the Serif file the page numbers would
  print in Liberation Sans, the one visible difference it would make.
- **A checked box keeps its size** and shows an X in its middle. Word
  itself would shrink the box round the X (6.7).
- **TPWD's own files stay out of the repository** (O61): the Word
  files and PDFs used for measuring are fetched from TPWD and checked
  by hash. What is committed is the wording, the numbers and the logo
  (O63).
- **TPWD's credit lines print on the cover page,** for the wording
  and for the logo, since TPWD's policy wants each credit placed with
  what is reproduced and the form's pages carry nothing extra (6.4).
- **The app never calls its copy "official"** (6.10).

### Answered

**Q220. Is a faithful copy of TPWD's form acceptable as the report's
first pages?** The Comptroller's guidelines say an annual report "must
be completed on the form prescribed by TPWD". TPWD publishes the form
only as a Word document, which the app can't fill on a phone. The app
can print its own copy: the same title, parts, practices and words in
the same order, the whole form, with a line on each page saying it was
laid out by the app from PWD 888-W7000 (07/08) and isn't a TPWD
publication, and without TPWD's logo.
*Recommendation: yes, with two safeguards. A build can leave the form
pages out, for a district that wants TPWD's own file (you fill the Word
form from the review screen and attach the package). And you show your
own district the first report the app builds.*
**Answered on 2026-12-07 (O62):** yes, and closer than asked. Each page
is to match TPWD's page, in a type with Arial's widths, with the same
rules, boxes, spacing and page breaks, and an answer longer than its
blank pushes the rest down, as typing into TPWD's Word file does. This
replaced the design's own spacing and page breaks, and the line on each
page (6.7, 6.10, D49). Both safeguards stand (S06-14, S06-13).

**Q221. May the app carry the form's wording?** TPWD's copyright policy
allows noncommercial use with full credit, and asks for written
permission for anything sold. The app is free, and the repository is
public.
*Recommendation: yes. The wording ships as a data file with its source,
revision and TPWD's terms; About and each form page credit TPWD; the
Word file and the logo never ship. Before any Play Store release, or
any charge, write to TPWD for permission.*
**Answered on 2026-12-07 (O63):** yes, and the logo too, so the page
matches. The app is free and the PDF is made only for the landowner to
submit; the owner is looking into whether TPWD's permission is needed.
The form's file and the logo ship with TPWD's credit and terms, and
About credits TPWD (6.4, D49). The Word file still doesn't ship.

**Q222. Where is the report signed?** RPT-2 puts "Signature and
certification" last, after the evidence. TPWD's form has the
certification, signature and date on its own last page, right after
"Attach copies of supporting documentation".
*Recommendation: keep the form whole and sign it where the form has the
line. A district that separates the form from its attachments then
still has a signed form. The index names the signature's page, and the
package doesn't end with a second certification.*
**Answered on 2026-12-08 (O64):** yes, as recommended. RPT-2's closing
signature page goes (section 11).

**Q223. When does the app check an activity's box in Part II?** The
form says "Check the wildlife management practices implemented on the
property during the year". The app's 3-of-7 card calls an activity Met
only when a practice is Done.
*Recommendation: check the box when work was logged under the year's
plan for that activity, Met or In progress, and show the app's reading
beside each box so you can clear it. Checking only Met would leave off
an activity with 40 of 60 acres done. Unplanned work alone doesn't
check a box.*
**Answered on 2026-12-08 (O64):** yes, as recommended (6.6).

**Q224. Bundle Liberation Sans for the PDF?** The PDF package's
built-in font drops curly apostrophes and dashes silently. Liberation
Sans (Red Hat, SIL Open Font License 1.1) has Arial's measurements and
adds 1.2 MB.
*Recommendation: yes, with its license on the Licenses page.*
**Answered on 2026-12-08 (O64):** yes. Matching TPWD's page takes five
files and about 2.0 MB, not three and 1.2 MB (see "Decided in this
revision" above).

**Q225. Put attached PDFs into the report with `pdfrx`?** It is on the
approved list. It brings PDFium, 8 MB on the cloud machine and
unmeasured in the APK. Its Dart half, `pdfrx_engine` (same publisher),
would be named directly, as O29 allowed for the address lookup, and
would also let tests read a built PDF's text.
*Recommendation: yes, as Sprint 6's last story, with the APK's growth
recorded. Until then, and if you'd rather not, an attached PDF is
listed as "Sent separately".*
**Answered on 2026-12-08 (O64):** yes: `pdfrx`, with `pdfrx_engine`
named directly, as Sprint 6's last story (S06-15), the APK's growth
recorded, and "Sent separately" if it slips.

## 11. For the next requirements re-export

*Revised on 2026-12-08 for O62 to O64.*

- **Domain background and Sources:** the PWD-888 link should be the
  Word document; the `.pdf` address returns 404.
- **Reports and export:** replace "Whether TPWD's current PWD-888 PDF
  has fillable fields is still to be checked" with: TPWD publishes the
  PWD-888 only as a Word document (checked 2026-12-07). The app prints
  its own copy, whose pages match TPWD's and grow when an answer is
  longer than its blank (O62). It carries the form's wording and TPWD's
  logo with TPWD's credit (O63).
- **The package's order:** item 10, "Signature and certification: the
  form's certification page, for the owner to sign", goes (O64). Item 1
  becomes: "TPWD form PWD-888: filled in from the plan, the year's
  logged work and the year's answers, reviewed by the user before the
  PDF is built, and signed on its last page."
- **RPT-2** becomes: "The PDF is one submission package in the order
  above: the filled-in PWD-888 first, signed where the form has its
  certification, then the cover and index, the evidence sections and
  the supporting documents." The closing signature page is gone.
- **RPT-9:** "filled in from the plan, the year's logged work and the
  year's answers", and it gains: "The form's pages match TPWD's, page
  for page; an answer longer than its blank makes its row taller and
  moves the rest down."
- **RPT-11** needs no change. The cover carries its sentences in every
  report, with or without the form; the form's pages carry nothing of
  the app's (6.10).
- **RPT-4:** the census counts and harvest records files arrive with
  census.
- **IMP-6:** TPWD's PWD-885 PDF has no fillable fields (checked
  2026-12-07); the fillable version is the Word document. Its Part
  VIII is the PWD-888's Part IV, row for row (checked 2026-12-08).
- **Data model:** "Report" becomes `reports` (year, built at, plan
  version, app version, form revision, sections, pages, size, hash,
  filed on, Drive file) and "ReportAnswer" (`report_answers`: year,
  field key, value, copied from year).

## 12. Left for later, and not recommended

Left for later, because each is cheap then:

- **The map page, expenses and the plan summary PDF** (RPT-6 to RPT-8):
  6.12.
- **The owner's and tract's details by year** (H7). A year's answers
  cover the form. If acres by year are ever needed elsewhere, that is a
  table of its own.
- **Reporting a practice in the plan's own words under a form item
  for good.** Today it is a year's answer that copies forward; a field
  on the plan practice would be a plan change.
- **Saying whether a built report is out of date** (a hash of the model
  beside each build).
- **Who logged each entry,** in the CSV and the PDF, with members
  (USR-4).
- **A "Print" button** (`printing`), a signature drawn on the phone,
  PDF/A, and a tagged PDF for screen readers. The Word file's 29
  help-text fields for screen readers have no counterpart until the
  PDF is tagged (2026-12-08).
- **The PWD-885 as a second form file** (IMP-6). Most of its page is
  already measured, since the PWD-888 was measured from it (5.7;
  2026-12-08).
- **A limit on how long an answer may be for a narrow blank.** Today a
  200-character answer in a blank 30 pt wide prints as a tall, narrow
  column, as it would in Word, and the review screen says the form
  will be longer (2026-12-08).
- **Sharing the report together with the files that couldn't go in
  it.**
- **Stopping the report reminders once a year's report is filed**
  (SCH-7): `filed_on` is there for it.
- **A full-quality photo option.**

Not recommended:

- **Drawing answers over pictures of TPWD's pages** (5.5): a long
  answer can't push the rest down (O62).
- **LibreOffice's PDF as the page to match** (5.7; 2026-12-08). It sets
  the rows closer than Word and breaks the pages elsewhere.
- **Building the form's pages from `pdf`'s rows, columns and tables**
  (2026-12-08). They can't be held to another program's positions, and
  long text inside them never finishes (P4).
- **Shipping Arial or Times New Roman.** Their licenses don't allow
  it; Liberation has the same widths.
- **A logo from TPWD's website** in place of the form's own picture
  (6.4).
- **A second signature page** after the evidence (O64).
- **Calling the app's copy "the official form"** (6.10).
- **One row per report with its answers as JSON,** or a column per
  field (P2).
- **Storing the worked-out form** when a report is opened or built
  (P3).
- **Building a past year's report over the old file.** What was filed
  must stay openable.
- **One wide table for "Work by activity" with a notes column** (P4).
- **`pdf`'s built-in fonts** (P7).
- **A screenshot of the review screen or of a live map as the PDF.**
- **Fillable fields in the built PDF.** It is a record to sign.
- **Machine names as CSV headers.** The file is for a person with a
  spreadsheet; the headers are just as permanent either way.
- **Blocking a build until 3 of 7 is met** (NFR-15).
- **Refusing an `item_for` answer because its practice has one item
  on this revision of the form** (6.6; 2026-12-08, round 3).
- **Placing each word of the form at its own position** to hide
  `pdf`'s cut widths (6.7; 2026-12-08, round 3). The font object fixes
  the cause, for the evidence sections too.
- **Passing the logo's PNG data straight into the PDF** (6.7;
  2026-12-08, round 3). The pixels are what must match.
- **A PDF writer of the app's own,** unless the owner declines the
  packages `pdf` brings (section 10; 2026-12-08, round 3).
