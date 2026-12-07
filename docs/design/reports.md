# The annual report (the PWD-888 package) and CSV export

Written by the architect on 2026-12-07, at `sprint-05` commit `c70cae0`
(schema v5; v0.5.0 not yet released). It is the design pass that
[map-history.md](map-history.md) section 11 asked for ("The report and CSV
design pass, beside Sprint 5"; O54, Q212), and it must be accepted before
the analyst writes any report or CSV story for Sprint 6. It covers RPT-1 to
RPT-5 and RPT-9 to RPT-11 (MVP), and says how RPT-6 to RPT-8, census,
Drive and the Activity Log Sheet (SYN-8) attach later.

It builds on [decisions.md](decisions.md) (D1 to D48, O1 to O61), the
[foundations review](foundations-review.md), the
[review of v0.4.0](review-v0.4.0.md), [map.md](map.md) and
[map-history.md](map-history.md). Everything here is proposed until the
owner accepts it.

References name a file and what to search for, not line numbers. The
document quotes TPWD's form only as far as it must to name a field; the
form's full wording is not in the repository yet (O61, question Q221).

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

**The chosen approach for the form: lay it out afresh.** TPWD publishes
the PWD-888 only as a Word 97 document. There is no PDF of it, fillable
or otherwise (section 2). No approved package can fill a Word file or
turn one into a PDF on a phone, and `pdf` can't open an existing PDF. So
the app prints its own copy of the form, from a bundled data file that
holds the form's parts, items and wording in TPWD's order. The spike
(section 5) shows it works: check boxes, wrapped answers, an answer that
runs on for pages, a page index, 40 photos, in well under a second on the
cloud machine. Drawing answers over pictures of TPWD's pages also works
offline, but it cuts long answers off, and it ships TPWD's logo.

The nine points of map-history.md section 11, in short:

| # | Point | Answer | Where |
| --- | --- | --- | --- |
| 1 | Storage, schema v6 | Two shared tables: `report_answers` (one row per property, year and form field, D27's shape) and `reports` (one row per PDF built). `file_states.kind` loses its list CHECK | 6.2, 6.3 |
| 2 | Live or frozen (H7) | Live until built; each built PDF is kept as built. Only what a person wrote is stored. A year's answer can override any owner or tract line | 6.6, D51 |
| 3 | How the form gets into the PDF | Laid out afresh from a data file with the form's revision and terms. The whole form is printed. No TPWD file or logo ships | 5, 6.4, D49 |
| 4 | One model | `YearReport`, a pure function of rows, year and today, then a flat list of page blocks. `pdf` stays behind an interface. A section with nothing behind it is absent | 6.5, D52 |
| 5 | One list of columns | Per kind of record, permanent headers, added to only at the end. CSV: UTF-8 with BOM, CRLF, RFC 4180, a guard on text cells | 6.9, D54 |
| 6 | The map page | Not in the MVP (RPT-6 is Next). Later it is drawn by the report from the scene and the tile store, with no screen. Review item L4 waits with it | 6.12 |
| 7 | Photos and documents | 1,280 px copies of the photos marked "Include in report"; the PDF is as big as its photos. Images of documents become pages; attached PDFs are appended by `pdfrx`, or listed. Built off the main isolate, with a stop | 6.7, 6.8 |
| 8 | Where a report lives before Drive | In the file store under its row id, in backups, out through the share sheet with a readable name. An old report is kept; building again adds one | 6.8 |
| 9 | What blocks and what advises | Nothing about compliance or evidence blocks a build. One advice list on the review screen. RPT-11's sentences are on the cover and in About | 6.10, D55 |

**What I couldn't settle, and the owner must** (section 10): whether a
faithful copy of the form is acceptable where the Comptroller's
guidelines say the report "must be completed on the form prescribed by
TPWD"; and whether the app may carry the form's wording under TPWD's
copyright policy.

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
- The form is 9 pages with 476 fields, by LibreOffice's reading of the
  Word file: 194 blanks and 282 check boxes. 41 of the blanks are
  "Additional Information" lines.
- LibreOffice's PDF of it is not TPWD's page: it draws the check boxes as
  broken marks and has no form fields.

**TPWD's terms.** Its copyright policy
(`https://tpwd.texas.gov/site/policies/copyright-policy`, read
2026-12-07) says: "No part of this work may be copied, reproduced, or
translated in any form or medium without the prior written consent of
Texas Parks Wildlife Department except where specifically noted", that
nothing may be sold without written permission, and that information
"can be used for 'noncommercial and/or educational' usage as long as …
the agency is given full credit", with the credit line "Information
courtesy Texas Parks and Wildlife Department ©" and the year. I am not a
lawyer; question Q221 puts it to the owner.

**The rule on the form.** The Comptroller's guidelines (96-354, July
2023, from an earlier download) say: "If an annual report is required,
it must be completed on the form prescribed by TPWD and signed by the
property owner or their agent." Its footnotes cite 34 TAC §9.2003; I
didn't read the rule's own text.

**The spike** (section 5), in a scratch worktree at `c70cae0`, since
removed: `pdf` 3.13.1 (published 2026-09-19, publisher nfet.net) and
`pdfrx` 3.5.0 (2026-12-07, espresso3389.jp), Flutter 3.50.1, Dart
3.14.0, on the cloud machine (4 cores).

**Not checked.** Nothing ran on a phone: build times, memory and the
size PDFium adds to the APK are for the stories' device checks.
Whether an appraisal district accepts the copy can't be known from
here. The photos in the spike were synthetic and compress worse than
real ones.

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
| P1 | The form can only be laid out afresh, and its wording is someone else's | Every report already filed looks different from the next; the form's text has to be pulled out of code |
| P2 | A year's answers must be rows, one per field | A change of wire format after sync, and lost answers when two people edit |
| P3 | Only what a person wrote may be stored; the built PDF is the frozen copy | Stored copies of worked-out values go stale and must be migrated when a rule improves (census, the map) |
| P4 | `pdf` never finishes when long text sits inside a column or a table cell | A report that hangs on one user's long note, found in the field |
| P5 | The catalog and the form don't line up | The form's boxes stay empty for most plans, or the mapping is scattered through code |
| P6 | Headers and columns become permanent the day someone keeps a CSV | A renamed column breaks a spreadsheet someone built on it, and the Sheet (SYN-8) |
| P7 | A character the PDF font lacks is dropped without a word | A signed report with letters missing |
| P8 | The store and the local file table know two kinds of file | A rebuild of a local table, and reports missing from backups |
| P9 | The PDF is exactly as big as its photos | Reports too big to e-mail |

### P1. The form can only be laid out afresh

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
| A. Lay the form out afresh with `pdf`, from a data file of its parts and wording | Yes (spike) | The form's title, parts, items and words in TPWD's order, real check marks, typed answers that wrap and run on, a line saying which revision it follows. Not TPWD's page: the type and the page breaks differ, and there is no logo | **Chosen** |
| B. Draw answers over pictures of the form's pages, made ahead of time | Yes (spike) | TPWD's page, logo included, with answers at fixed spots. An answer longer than its blank is cut off or must go to an added page. Nine page pictures add 1.7 MB to the app. Someone must export clean pages from Word at each revision, since LibreOffice's are wrong | Not recommended |
| C. Fill TPWD's Word file | No. Nothing approved writes Word 97 fields, and nothing turns Word into PDF on a phone | — | Not possible |
| D. The user fills TPWD's file by hand and the app makes only the evidence | Yes | TPWD's own form, then the app's package | **Kept as a fallback:** a build can leave the form pages out |

**Why it matters.** RPT-2 puts the filled-in form first, and the
Comptroller's guidelines say the report "must be completed on the form
prescribed by TPWD". A copy is a copy, however faithful; whether a
district takes it is that district's call (Q220). The design keeps the
risk small: the copy follows the form line for line, says what it is,
and can be left out.

**Recommendation.** D49. The form is a bundled data file
(`assets/forms/pwd_888.json`, 6.4) with permanent keys, the form's
number and revision, its source, the source file's hash and TPWD's
terms (D13, D39). The app prints the whole form, practices not done
included, so a reviewer finds every line where the form has it.

**Cost now or later.** Now: one data file and one renderer. Later: if
answers were drawn over page pictures first, moving to a fresh layout
would change how every later report looks, and the wording would have to
be typed in then anyway.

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

### P5. The catalog and the form don't line up

**What.** `practices.json` has 49 practices with `key`, `activity`,
`name`, defaults and references, and nothing about the form (the
foundations review's 5.6: the mapping is "added by the reports pass").
Section 7 lines them up: 42 catalog practices have one place on the
form (a few share an item), five could go in several items, two have
none, and two of the form's practices aren't in the catalog. A practice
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

**Recommendation.** D53: bundled fonts (Q224), and one pure function
that replaces what the font can't print with a visible mark and tells
the review screen.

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
worktree with `pdf` and `pdfrx` added.

### 5.1 The form laid out afresh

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

**What a reviewer at an appraisal district would see.** A Letter page
titled as TPWD's is, "Wildlife Management Annual Report for the Year(s)
2026", with "Part I. Owner Information" to "Part V" in the form's order
and words, each practice with its box, the answers typed on rules, and
the certification and signature lines where the form has them. At the
foot of each form page: "Laid out by Wildlife Plan Tracker from TPWD
form PWD 888-W7000 (07/08). Not a TPWD publication." and "Page 1 of
38". No TPWD logo. Someone who knows the form will find every line; the
page breaks and the typeface (Liberation Sans, which has Arial's
measurements) are not the Word file's.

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
  with TPWD (RPT-11).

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
edits it or taps "Keep". The advice list counts those not yet looked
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
| `value` | text, nullable | shared | Null: no answer, the app's value applies. Empty: blank on purpose. A check box holds `yes` or `no`. Anything else is the text. No CHECK |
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

An older app refuses a v6 backup as "made by a newer version" before it
looks at a `reports/` path: `checkBackupManifest` in
`core/domain/backup.dart` compares the schema version first.

### 6.4 The form as data

`app/assets/forms/pwd_888.json`, read by a parser in `core/catalog/`
(D13: `format`, `version`; the bundled file is the fallback if a
download ever replaces it).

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
    "license": "© Texas Parks and Wildlife Department. Used with credit under its copyright policy (noncommercial use); see Q221."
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
- **Kinds:** `check`, `text` (one line, up to 200 characters), `longText`
  (up to 2,000) and `choice` (one of several boxes, such as Yes or No).
  The kinds can grow: one this build doesn't know is shown as its label
  and left for the user (D16).
- **Structure, not positions.** The file says what the form has and in
  what order; the renderer decides the layout from the kinds (boxes in
  a row that wraps, a text on a rule, nested fields indented). No
  coordinates.
- **`fill`** names one of a few rules the app knows (6.6). A rule this
  build doesn't know fills nothing.
- **`carry`** says whether "Start from last year" copies the answer.
- **`catalogKeys`** is the catalog-to-form mapping (P5).
- **The wording** that isn't a field is in the file too: the title
  lines, each part's instruction, the certification sentence and TPWD's
  notice at the foot of the form.
- **Tests on the bundled file:** it parses; keys are unique; every
  `catalogKeys` entry is a key in `practices.json`; the counts of fields
  match the form's 194 blanks and 282 boxes, or the test names the
  difference; the credit is in About (D39).

**Answers that aren't the form's** share the table under their own
first segment: `package.include_form` (`no` leaves the form pages out)
and `package.document.<documentId>` (`yes` or `no`: whether a document
goes into this year's package).

### 6.5 The model, and where the code lives

```
rows ──► ReportInputs ──► buildYearReport ──► YearReport ──► layoutReport ──► blocks ──► ReportRenderer ──► PDF
                                   │              │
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
- **`layoutReport(report)`** returns the page as a flat list of blocks
  (a heading, a row of boxes, a field on a rule, a paragraph, a table
  row, a photo, a page break, a frame's start and end). It is pure, so
  what the PDF says is tested without a PDF.
- **`ReportRenderer`** is an interface in `core/report/`; its `pdf`
  implementation is in `core/report/pdf/`, and no file outside that
  folder imports `package:pdf` (the layers test gains the rule, as D21
  has for flutter_map).
- **Layers (D10).** `core/domain/report/` (pure), `core/catalog/` (the
  form's file), `core/data/` (the two repositories and a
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

**Part II follows Part IV,** so the form can't disagree with itself. An
activity's box is suggested checked when anything under it is checked,
by the app or by the user. The review screen shows the app's own
reading beside it (`ActivityState`: Met, In progress, Not started, Not
in plan), and advises when a checked activity isn't Met and when fewer
than three are checked. Unplanned work and work outside the plan's
years check nothing by themselves: they show as a hint ("Unplanned work
logged; it may not count until the plan is amended", PLN-11). Q223 asks
the owner whether "In progress" should check the box.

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

**Several practices in one item** (the two food plot practices; the
watering practices) add up: the item is checked when any has work, and
amounts are summed where the unit matches.

**What copies forward** (`carry`): Part III; the detail boxes and blanks
of Part IV (systems, methods, species, counts, mixtures); "Additional
Information"; the package's choices. **What doesn't:** Part I's
overrides, Part II's boxes, each item's own box, amounts and dates.
Those are the year's facts.

**Starting from last year** is one service call, through the write path
(D5, D11): for each live answer of the latest earlier year that has
any, whose field this build's form knows and marks `carry`, and whose
value isn't null, where this year has no row or a null value, it writes
the value with `copied_from_year`. It is idempotent, and two phones
that both do it make the same rows (the ids are derived).

**The owner and tract lines for a past year.** They are today's. The
review screen says so when the year is past ("Owner and property
details are today's. Change a line here if it was different in 2024."),
and an answer on a Part I line holds for that year only.

### 6.7 The pages

**Paper and type.** US Letter, portrait, as the form is. Liberation
Sans regular, bold and italic (SIL OFL 1.1, version 2.1.5, 1.24 MB for
the three), bundled as assets and embedded as subsets (Q224). They have
Arial's measurements. Because the fonts ship with the app, a report
breaks its pages the same way on every phone and in the tests.

**The layout rule (D53).**

- Text a person can make long (a `longText` answer, an entry's notes, a
  caption) is a block of its own, a direct child of the page list with
  `overflow: span`, one block per paragraph.
- A row, a column or a table cell holds only values limited to 200
  characters or fewer.
- "Work by activity" is therefore not one wide table with a notes
  column. Each entry is a compact line (dates, practice, amount, map
  features, "Logged on site", "Entered late") with its notes as a
  paragraph under it and its thumbnails after.
- A frame that crosses a page is drawn by its blocks.
- Every `MultiPage` sets `maxPages`.
- One test builds a report with the longest allowed value in every
  field, the most owners and accounts the forms allow, and 500 entries,
  and it must finish within a stated time.

**Characters.** One pure function replaces a character the fonts lack
with "?" and returns what it replaced. The set of characters the fonts
cover is a generated constant, checked by a test against the font
files. The review screen's advice lists the characters that won't print
and where.

**The package's order** in Sprint 6, following RPT-2:

1. The form, complete, Part V included (Q222).
2. Cover and index: the property, county, accounts, acres, plan
   version or versions in effect in the year, the year, the owners, the
   date built, RPT-11's three sentences, then the sections with their
   pages. The PDF also carries the sections as bookmarks.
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
copy maker. A PDF is appended as its own pages by `pdfrx` (S06-15), or,
until then and when it can't be opened, listed with "Sent separately".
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

1. Read `ReportInputs` in one transaction, and build the model and the
   blocks (pure, fast).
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
| 3 | Activity | text | "Habitat control" … "Census" |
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
- the form's revision: "Laid out from TPWD's PWD 888-W7000 (07/08).
  Check with your appraisal district that it accepts this copy."

A mismatch between related records is advice, never a block (O18).

**RPT-11.** The cover page prints `importantParagraphs`' first three
sentences (not affiliated with or endorsed by TPWD; no guarantee of
approval; the owner is responsible for what is submitted). About has
them already. Each form page carries the line that the app laid it out
and that it isn't a TPWD publication.

### 6.11 Ready for sync

| Rule | `report_answers` | `reports` |
| --- | --- | --- |
| D1 ids | UUID v5 from the property, the year and the field | UUID v4 |
| D5 one write path, registry roles | Yes; 6.2's roles | Yes; everything about the build is set once |
| D6 wire names | Table, columns, field keys and the values `yes` and `no` are permanent | Table, columns and section keys are permanent |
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
| Reading a filled-in plan (IMP-6, Next) | The PWD-885 lists nearly the same practices as the PWD-888 (42 and 41 "Additional Information" lines). A form file for it, with the same `catalogKeys` idea, would let an import suggest plan practices | 6.4's shape |
| A new revision of the form | A data change: new keys, the revision, the hash. Old reports keep their `form_revision` | D49 |
| Spanish (NFR-13, Later) | The app's own section titles are translated; the form's wording stays TPWD's. Liberation Sans covers Spanish | 6.7 |
| The Play Store (NFR, Later) | Written permission from TPWD if the app is ever sold (Q221) | The terms in the form's file |

## 7. The form, field by field

Three sources: **the app** (worked out from rows, and shown for
review), **the year's answers** (`report_answers`), and **the user** on
paper. Any app value can be overridden by an answer. Keys are shown
without their `pwd888.` first segment.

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
`part1.additional_counties`, and `part2.habitat_control` to
`part2.census` in the form's order.

The form has one owner's address; when owners have different ones, the
advice list says the others aren't on the form.

### Part III and Part V

| Field | Source |
| --- | --- |
| Member of a wildlife property association? Yes or No (`part3.member`) | The year's answers; copies forward |
| Name of the co-op or association (`part3.association_name`) | The year's answers; copies forward |
| Part V: the attachments box | The app: the package's sections with their counts ("Work by activity, 46 entries; Photos, 31; Supporting documents, 4") |
| The certification sentence and TPWD's notice | The form's wording |
| Signature, and Date | The user, in ink. Left blank |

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
| Fence Modification (`habitat.fence_modification`) | none | — | Target species; technique, gap widths and miles |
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
| Transition management of tame grass monocultures (`food.transition_management`) | none | — | Overseeding; species planted |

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
| On the form, not in the catalog | Fence Modification; Transition management of tame grass monocultures | The user can check them and fill them in on the review screen. S06-16 proposes adding both to the catalog |
| In the catalog, no item on the form | `forest_management`, `pond_tank_improvements` (the form's only pond item is under erosion control) | On a line of their own under their activity, marked "Not on TPWD's list for this activity" (6.6) |
| In the plan's own words (`catalogKey` null) | Any | The same line of their own |
| One catalog practice, several items | `riparian_wetland_management`; `forage_grazing_burning_reseeding`; `nongame_species_surveys`; `predator_management` and `predator_control_pre_fawning` | "May belong here" on each candidate; on its own line until the user checks one (6.6) |
| Several catalog practices, one item | The two food plot practices; the three watering practices | Added up |
| The form's blanks say "to be" and "planned" (it shares its Part IV with the plan form) | Dates and amounts throughout | The app fills what was done in the year. The wording stays TPWD's |

By count: of the form's 476 fields the app proposes Part I's 9 blanks,
Part II's 7 boxes, about 55 item boxes, about 20 amounts and dates and
the 41 "Additional Information" lines. The rest, about 220 boxes and 125
blanks, are details only the owner knows, and most stay the same from
year to year, which is what RPT-10 is for. A plan with eight practices
touches eight or so items.

## 8. Proposed decisions

All proposed on 2026-12-07; none is accepted. For `decisions.md`, under
"From the reports design".

| # | Decision | Consequences |
| --- | --- | --- |
| D49 (proposed) | The PWD-888 in a report is laid out by the app from a bundled data file of the form: its parts, items and fields in TPWD's order and words, each with a permanent key, with the form's number, revision, source, source hash and terms (D13, D39). TPWD's file is never shipped, filled or drawn over, and its logo is never used. The whole form is printed, practices not done included. Every form page says which revision it follows and that the app laid it out. The catalog-to-form mapping is in the form's file. A build can leave the form pages out. (P1, P5) | The report builds offline with the approved package, long answers run on, a new revision is a data change, and a district that wants TPWD's own file still gets the evidence package. |
| D50 (proposed) | A year's answers are rows of `report_answers`: one per property, year and field key, with a UUID v5 id from the three. `value` is what changes, in one merge group with `copied_from_year`. No row, or null, means the app's value; empty means blank on purpose. Keys are permanent and have no list CHECK; a key or value this build doesn't know is kept, read as no answer and never rewritten (D16, D17). Starting from last year writes this year's rows through the write path, marked with the year they came from until a person edits or keeps them. A year's choices about the package are answers too. (P2; D27) | Two people's answers to different fields both survive, a form revision needs no migration, and copying on two phones makes the same rows. |
| D51 (proposed) | A report is worked out, never stored: by one pure function from today's rows and the year's answers, with the year and today passed in. Plan versions, places and the boundary answer for the year (D37); the owner and tract details are today's, and a year's answer can override any of their lines. What is kept is each built PDF: a `reports` row, set once (year, plan version, app version, form revision, sections, pages, size, hash), and its file, named by ids (D12), never changed and never built over. Building again adds a row. (P3; H7; RPT-5) | A late entry or a corrected place reaches the form; a better rule (census) needs no migration; what was filed can always be opened. |
| D52 (proposed) | One model sits between the data and the page: `YearReport` in `core/domain/report/`, holding the filled form and the sections by permanent key. The review screen, the PDF, the CSV and the tests read it. A section with nothing behind it is absent from the model, the index and the build's record. The page is a second pure step, a flat list of blocks. `pdf`'s types stay inside `core/report/pdf/`, behind a renderer interface. (P4; D10, D21) | The screen and the PDF can't disagree, what a report says is tested without a PDF, census adds a section without touching stored rows, and the package can change. |
| D53 (proposed) | Text whose length a person controls is a block of its own that can break across pages. It is never placed in a column, a row or a table cell unless a validated limit of 200 characters or fewer holds it. The fonts are bundled, so pages break the same on every phone and in tests. A character the fonts lack is replaced visibly by one pure function, and the review screen says which. A build runs off the main isolate, can be stopped, and is stopped at a time limit. One test builds the longest allowed value of every field. (P4, P7; the spike) | No report hangs or loses letters because of what someone wrote, and a new section can't forget the rule without failing a test. |
| D54 (proposed) | Each kind of record that is exported has one list of columns in `core/domain/report/`: a permanent header, a type and one value function each. The CSV, the report's tables and the Activity Log Sheet are written from it. Headers and order are a wire format (D6): a column is only ever added at the end. The CSV is UTF-8 with a byte order mark, CRLF and RFC 4180 quoting, with ISO dates and plain numbers; its writer, and only it, puts an apostrophe before a text cell that starts with `=`, `+`, `-`, `@`, a tab or a carriage return. (P6) | A spreadsheet built on one year's export reads the next year's, and the Sheet and the report can't drift from the CSV. |
| D55 (proposed) | NFR-15 for reports: no compliance state and no missing evidence stops a build. What blocks is an answer's own form (its length, a value its field can't hold) and a year or filed date in the future. Everything else is advice in one list on the review screen, from one domain function. RPT-11's sentences are printed on the cover and stand in About, and each form page says the app laid it out. (P9; O18) | A user is never trapped the week a report is due, and every later check has one place to go. |

## 9. Proposed stories

For the analyst, who writes the Given/When/Then and the texts. Sprint 6
is the annual report and the CSV; its one schema change is S06-1 (D9).
Each story names what its criteria must pin and the decisions it rests
on.

### Sprint 6 at a glance

| Step | Developer 1 | Developer 2 | Why this order |
| --- | --- | --- | --- |
| 1 | S06-1 Schema v6 | S06-2 The form as data; then S06-3 Columns and CSV text | S06-1 is alone in `database.dart` and the registry. S06-2 and S06-3 are a data file and pure Dart |
| 2 | S06-4 Answers: writes and "start from last year" | S06-5 The year's report (model) | S06-4 needs S06-1 and S06-2. S06-5 needs S06-2 and S06-3 |
| 3 | S06-7 Export CSV | S06-6 Working out the form | S06-7 is the first thing a user sees; it needs S06-3 and S06-5. S06-6 needs S06-5 |
| 4 | S06-8 The report screen: review | S06-10 Pages: blocks, fonts, characters | S06-8 needs S06-6. S06-10 needs S06-6 and is pure |
| 5 | S06-9 Editing answers | S06-11 The PDF: the form's pages | S06-9 needs S06-4 and S06-8. S06-11 adds `pdf` and needs S06-10 |
| 6 | S06-13 Build, keep, open, share | S06-12 The PDF: the evidence sections | S06-13 needs S06-1, S06-8 and S06-11; it can start on a renderer that prints the form only |
| 7 | S06-14 Leave the form out; mark as filed (optional) | S06-15 Attached PDFs as pages (can slip) | Neither needs a schema change |

S06-2 waits for Q221, S06-10 for Q224 and S06-15 for Q225. S06-16 is
data and fits anywhere. What can slip without a schema change: S06-15,
then S06-14, then S06-12's documents.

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

### S06-2 The PWD-888 as a data file

Traces to RPT-9, D13, D39, D49. Waits for Q221.

Criteria must pin:

1. `assets/forms/pwd_888.json` holds every part, item and field of the
   form in its order, with the wording, kinds, `carry`, `fill` and
   `catalogKeys` of section 7, and the source block of 6.4 with the
   source file's hash. `[unit]`
2. The parser reads it; a higher `format` is refused; an unknown kind
   or fill rule is read and left for the user. `[unit]`
3. On the bundled file: every key is well formed and unique; every
   `catalogKeys` entry is in `practices.json`; every catalog practice is
   mapped or named in a list of those the form doesn't have; the counts
   of boxes and blanks match the form's 282 and 194, or the test states
   each difference. `[unit]`
4. A second reader checks the file against the form's text, line by
   line. `[manual]`
5. About's data sources list the form with TPWD's credit, built from
   the file. `[widget]`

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
   and can itself be overridden (the rule Q223 settles). `[unit]`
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

### S06-10 Pages: blocks, fonts and characters

Traces to RPT-1, RPT-2, D52, D53. Waits for Q224. Pure Dart, and three
font assets.

Criteria must pin:

1. `layoutReport` gives the form's blocks in the form's order with its
   wording, then the sections' blocks in 6.7's order. `[unit]`
2. Every text a person can make long is a block of its own, one per
   paragraph; a test walks the block list of a worst-case report and
   fails on a row, column or cell holding more than 200 characters.
   `[unit]`
3. The printable-text function replaces what the fonts lack with "?",
   reports what it replaced, and leaves the rest alone; its coverage
   constant equals the font files' own tables. `[unit]`
4. The fonts' license is on the Licenses page (as O32 did for the icon
   set). `[widget]`
5. Each form page's foot line names the form's number and revision
   from the file, and says the app laid it out. `[unit]`

### S06-11 The PDF: the form's pages

Traces to RPT-1, RPT-2, RPT-9, D49, D52, D53. Adds `pdf` (approved);
the packages it brings with it are recorded in the handoff.

Criteria must pin:

1. No file outside `core/report/pdf/` imports `package:pdf` (the
   layers test). `[unit]`
2. A report with short answers renders; the page count is stated and
   stable. `[unit]`
3. The worst-case report of S06-10 renders within a stated time, with
   every `MultiPage`'s `maxPages` set. `[unit]`
4. The render runs in a spawned isolate, "Stop" ends it, and a time
   limit ends it with a failed build. `[unit]`
5. What the PDF says: the block tests of S06-10 stand for it; one
   check reads a rendered form back and finds an owner's name with a
   curly apostrophe, a checked item and the foot line (with PDFium if
   Q225 allows, otherwise by hand with a PDF reader). `[unit]` or
   `[manual]`
6. On the owner's phone: the form builds, opens in a PDF app and
   prints; time and peak memory are recorded. `[manual]`

### S06-12 The PDF: the evidence sections

Traces to RPT-2, RPT-11, PHO-4, PHO-10, LOG-14, D52, D53.

Criteria must pin:

1. Cover and index after the form, with the right page for each
   section and "Page n of N" on every page; bookmarks for the
   sections. `[unit]`
2. The cover prints RPT-11's three sentences from
   `importantParagraphs`. `[unit]`
3. Summary and "Work by activity" as S06-5's model has them; notes as
   paragraphs. `[unit]`
4. Photos: report copies of 1,280 px and 320 px are made with the copy
   maker and deleted after; a missing photo prints its box; the PDF's
   size is within 5% of the copies' total plus the photo-free PDF.
   `[unit]`
5. Documents: the list; an image as a page; a PDF and other types
   listed as "Sent separately". `[unit]`
6. A year with 500 entries and 60 photos builds on the owner's phone;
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
9. The owner builds a real year, signs it, and shows it to their
   appraisal district (Q220). `[manual]`

### S06-14 Leave the form out; mark as filed (optional)

Traces to RPT-2, RPT-3, D49, D51.

Criteria must pin:

1. "Leave the form pages out" is the year's answer
   `package.include_form`; the build then starts at the cover, which
   says it is an attachment to PWD-888; `form_revision` is null and
   `sections` has no `form`. `[unit]` `[widget]`
2. "Mark as filed" sets `filed_on`, today by default, never in the
   future; it can be cleared; the list shows it. `[widget]`

### S06-15 Attached PDFs as pages (can slip)

Traces to RPT-2 (section 8), PHO-5, F7. Waits for Q225. Adds `pdfrx`
(approved), behind an interface in `core/platform/` (D10).

Criteria must pin:

1. An attached PDF's pages follow the documents list, unchanged, and
   the index and "Page n of N" count them. `[unit]`
2. A PDF that is damaged or needs a password is listed as "Sent
   separately", and the build goes on. `[unit]`
3. The file is read as untrusted input: no path from a row, a size
   limit, and a failure never ends the build (F7). `[unit]`
4. The APK's size before and after is recorded. `[manual]`

### S06-16 The catalog: the form's two missing practices (data, optional)

Traces to IMP-3, D13. `practices.json` version 5 adds fence
modification (habitat control) and transition management of tame grass
monocultures (supplemental food), each checked against TPWD's
guidelines as `docs/catalog/practices-review.md` did, with new permanent
keys. The form's file then names them. Existing keys don't change.

### Also for the analyst

- `core/domain/annual_report.dart` keeps its name; new code is in
  `core/domain/report/`.
- CLAUDE.md's stack table: `pdf` moves out of "Later sprints" when
  S06-11 adds it; the layout gains `core/report/`, `features/reports/`,
  `assets/forms/` and `assets/fonts/`. That is the main session's edit.
- The texts of 6.1 and 6.10 are suggestions; nothing stored depends on
  them.

## 10. For the owner

Asked one at a time. Each has a recommendation.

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

**Q221. May the app carry the form's wording?** TPWD's copyright policy
allows noncommercial use with full credit, and asks for written
permission for anything sold. The app is free, and the repository is
public.
*Recommendation: yes. The wording ships as a data file with its source,
revision and TPWD's terms; About and each form page credit TPWD; the
Word file and the logo never ship. Before any Play Store release, or
any charge, write to TPWD for permission.*

**Q222. Where is the report signed?** RPT-2 puts "Signature and
certification" last, after the evidence. TPWD's form has the
certification, signature and date on its own last page, right after
"Attach copies of supporting documentation".
*Recommendation: keep the form whole and sign it where the form has the
line. A district that separates the form from its attachments then
still has a signed form. The index names the signature's page, and the
package doesn't end with a second certification.*

**Q223. When does the app check an activity's box in Part II?** The
form says "Check the wildlife management practices implemented on the
property during the year". The app's 3-of-7 card calls an activity Met
only when a practice is Done.
*Recommendation: check the box when work was logged under the year's
plan for that activity, Met or In progress, and show the app's reading
beside each box so you can clear it. Checking only Met would leave off
an activity with 40 of 60 acres done. Unplanned work alone doesn't
check a box.*

**Q224. Bundle Liberation Sans for the PDF?** The PDF package's
built-in font drops curly apostrophes and dashes silently. Liberation
Sans (Red Hat, SIL Open Font License 1.1) has Arial's measurements and
adds 1.2 MB.
*Recommendation: yes, with its license on the Licenses page.*

**Q225. Put attached PDFs into the report with `pdfrx`?** It is on the
approved list. It brings PDFium, 8 MB on the cloud machine and
unmeasured in the APK. Its Dart half, `pdfrx_engine` (same publisher),
would be named directly, as O29 allowed for the address lookup, and
would also let tests read a built PDF's text.
*Recommendation: yes, as Sprint 6's last story, with the APK's growth
recorded. Until then, and if you'd rather not, an attached PDF is
listed as "Sent separately".*

## 11. For the next requirements re-export

- **Domain background and Sources:** the PWD-888 link should be the
  Word document; the `.pdf` address returns 404.
- **Reports and export:** replace "Whether TPWD's current PWD-888 PDF
  has fillable fields is still to be checked" with: TPWD publishes the
  PWD-888 only as a Word document (checked 2026-12-07); the app prints
  its own copy of the form.
- **RPT-2, item 10,** as Q222 is answered.
- **RPT-4:** the census counts and harvest records files arrive with
  census.
- **RPT-9:** "filled in from the plan, the year's logged work and the
  year's answers".
- **IMP-6:** TPWD's PWD-885 PDF has no fillable fields (checked
  2026-12-07); the fillable version is the Word document.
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
  PDF/A, and a tagged PDF for screen readers.
- **Sharing the report together with the files that couldn't go in
  it.**
- **Stopping the report reminders once a year's report is filed**
  (SCH-7): `filed_on` is there for it.
- **A full-quality photo option.**

Not recommended:

- **Drawing answers over pictures of TPWD's pages** (5.5).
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
