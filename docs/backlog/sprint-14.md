# Sprint 14: read a plan from Word, PDF or a scan (v0.10.0)

Source: O95, O96, O98; the design is `docs/design/plan-reading.md` ("§" is its
section; D94 to D101). No schema change. No AI reader.

**How a story is done.** As in Sprint 13: its acceptance in the design's
section 9 has a passing test named after the story here (T1); read only the
sections cited; the handoff is at most 8 lines; focused tests only. CI runs the
full suite.

**Private data.** Tests, pictures and hand checks use invented answers. TPWD's
files are fetched by `tool/forms/fetch_forms.py` and never committed.

| Story | Size | Reads | Who | After | Status |
| --- | --- | --- | --- | --- | --- |
| S14-1 TPWD's plan form (PWD-885) as data | L | §6.3; D97, D99 | Dev 5 | none | Done |
| S14-2 Word fields from `.doc` and `.docx` | M | §4 finding 4, 6.4 | Dev 6 | none | Done |
| S14-3 From answers to proposals | M | §3, 6.2, 6.4; D94 to D96 | Dev 5 | S14-1 | Done |
| S14-4 The card, the file lines, "From your plan" and "Use these" | L | §2, 6.1, texts below | Dev 7 | S14-3 | Done |
| S14-5 Test pages drawn from the data file | M | §6.7 | Dev 6 | S14-1 | Done |
| S14-6 PDF text by place | L | §6.5; D100 | Dev 8 | S14-3, S14-5 | Done |
| S14-7 Page pictures and the text recognizer | M | §6.6, 6.7; D98, O96 | Dev 6 | none (its notice is S14-4's) | Done |
| S14-8 Reading a scan | L | §6.6; D101 | Dev 6 | S14-6, S14-7 | Done (D14-8 open, minor) |
| S14-9 What works, from the measurements | S | §2, 6.8 | Main session | all | Done |
| S14-10 A note when the map has fewer than last year's answer | S | D13-1; NFR-15 | Main session | none | Done |

S14-1 to S14-4 are the Word path and can ship alone. If S14-8 misses its bar,
S14-7 and S14-8 stay out (§6.8). **2026-12-23 (O98):** v0.10.0 ships the Word
and PDF path; S14-7 and S14-8 stay on `sprint-14-scan` for the next version.
**2026-12-24:** v0.10.1 fixes D14-3 (a scanner's hidden words read as typed).

## Texts (O95: "be clear to the user what the import is useful for and which formats actually work well")

**The Attach step's first line**, with no file yet: "Attach your plan to keep it
at hand while you enter it. You can skip this."

**The card on the Attach step**, above the buttons. Always in view: **What the
app can read**, "If your plan is on TPWD's form (PWD 885), the app can read it
and fill in a draft for you to check. A Word file works best." Opened, it adds:

- **Fills in for you:** "Your county, acres, target species, activities and
  practices. Nothing is used until you've checked it."
- **You still enter:** "Wildlife acres, how often you do each practice, and most
  targets. The form doesn't ask for them."
- **How well each kind of file works**, best first. S14-9 settles each line from
  the measurements; until then:

| File | Line |
| --- | --- |
| Word file (.doc or .docx) | Works best. Answers typed into the form are read exactly. |
| PDF saved from the Word file | Works for most answers. Check each one; some may be left out. |
| Scan or photo of a typed form | Basic. Short typed answers mostly come out right, long ones often don't. Every answer starts unticked, for you to check. |
| Handwriting | Not tested. Plan to type it in. |
| Any other plan | Kept with your plan but not read. You type it in. |

Under the scan line, and always in view over every button that reads a scan or
photos (D14-4): "Reading happens on your phone. It uses Google's text
recognition, which sends Google usage statistics but never your plan." About
says the same.

**Under each file:** "TPWD's plan form: 41 answers found" with **Review them**; "A
scan" with **Read this scan**; "A page photo" with **Read this photo**; "Reading
page 3 of 10…" with **Stop**, which keeps the pages read: "6 pages aren't read
yet." with **Read the other 6 pages**; "This page couldn't be read. If
it's a page of TPWD's plan form, turn it the right way up and add it again."; "Page 3 is too unclear to read. Retake it flat, in
good light, filling the frame."; "Page 3 couldn't be read. If it's a page of
TPWD's plan form, retake it flat, in good light, filling the frame.", when it has
some of the form's wording but can't be placed; "This isn't TPWD's plan form, so the app can't
read it. It's kept with your plan."; "This file couldn't be read. It may be
damaged or need a password. It's kept with your plan."; "TPWD's plan form: its
answers couldn't be read. It's kept with your plan." with **Review them**, when
there are only words the app couldn't place. None of them stops Next.

**Two or more page photos** are read together, from one card above the files: "10
page photos. The app reads them together, in any order." with **Read these 10
photos**; "Reading photo 4 of 10…" with **Stop**; then the plan's one line, with
"IMG_2.jpg" is too unclear to read. Retake it flat, in good light, filling the
frame." and **Review them**. After a retake or an added photo: "1 photo isn't read
yet." with **Read 1 more photo**. Under a photo, only what is to be done about it:
"Too unclear to read. Replace it with a new photo.", "Couldn't be read. If it's a
page of the form, turn it the right way up and add it again.", "Not a page of TPWD's plan
form", "Couldn't be read" or "Not read yet". Where two photos of a page differ:
"Two photos of this page give different answers. Check it against your plan."

**The bottom of the step.** While a file has answers nobody has looked at, the
filled button is **Review 41 answers** (the first such file's), with **Next** as a
text button. Next, while a scan or photo hasn't been read, stopped or gone on
without, it is **Read this scan**, **Read this photo** or **Read these 10
photos**, under the Google notice. With large text on a small screen that button
and the notice stay under the file. Otherwise Next is the filled button. In **Edit
plan**, scans and photos the saved plan has already leave Next filled, with their
read button under them.

**The screen, "From your plan".** First, never folded, **Couldn't be read**: "The app
couldn't tell where these belong. Check that part of your plan and enter them
yourself.", each with its words and its part of the form; and "Only some of "Part
V. …" could be read in this file. Check that part of your plan and enter what is
missing yourself." Last, folded, **Also written on your plan**: what was read but
the app has no field for. Words such as "None known", "see above" or "TBD" start
unticked: "These words may not be an answer."

## Decided for the owner (O98)

- **Q304.** The app carries the PWD-885's wording as data, credited to TPWD, as
  O63 allows for the PWD-888. No logo.
- **Q306.** A scan is read only when "Read this scan" is tapped.

## Open questions

- **Q305** (owner). One invented filled copy saved from Word itself as `.docx` and
  PDF. Nothing here can make Word's own files, and the card's PDF line depends on
  it. Needed before S14-9.
- **Q301** (owner, optional). A photo of a printed typed page and of a handwritten
  one, with invented answers.

## Handoffs

**S14-6, joined** (main session). `PdfPlanReader` is in `planReadersProvider`, loading the form and lists only for a PDF with text, so the card's PDF row and the file lines now speak for PDFs. A PDF of pictures says "This PDF is a picture of the pages, so the app can't read it yet." Where a line of the form could be two practices, the screen says to pick one and add another in the Practices step.

**S14-10** (main session). QA's observation on v0.9.0: with 10 nest boxes copied from last year and 1 on the map, the form says 1 and nothing said so. `_fewerOnMap` in `report_advice.dart` gives one note a line, only when the map has fewer, never a block. Verify: the test named `S14-10`; by hand, copy last year's answers, add one box to the map and open the report.

**S14-1** (Dev 5). `app/assets/forms/pwd_885.json` (204,776 bytes): 556 fields (312 boxes, 204 blanks, 40 one-point), 540 anchors, 58 items. Model `core/domain/plan_reading/plan_form.dart`, parser `core/catalog/plan_form_file.dart`, `planFormProvider`.
- Scripts in `tool/forms/`: `measure_pwd885.py` (rerun on freshly fetched files: same bytes), `show_pwd885.py`, `fill_pwd885.py`; how to run them is in its README.
- By eye: all ten pages with anchors and places drawn on them. No label was wrong; anchors cut at bold or italic words were joined.
- Different from §6.3: a fourth side, `over` (547, 551 to 553, label under the line), and `shape` also holds the wording, so a part can be checked alone.
- Different from §3: 13 items have an amount, not 15. Left out as not the practice's own: pond, brush piles and snags per acre, stands, route length, raptor poles.
- Assumed: "Size:" (349), "Length:" (408) and "Acreage or length" (444) don't print a unit (`unitOnForm` false), so they should start unticked.
- Verify: `flutter test test/core/catalog test/core/domain/plan_reading`. Focused tests only; no full run. No package or schema change.
- Not done: no screen credits the PWD-885 yet (Q304); that belongs with S14-4.

**S14-2** (Dev 6)
- `readWordFile(path)` (isolate) and `readWordBytes(bytes)` in `core/reading/word_fields_reader.dart` never throw. They give `WordFieldsRead` or `WordNotRead(reason)`, in `core/domain/plan_reading/word_fields.dart`; the parsers are in `core/reading/word/`.
- Fields count from 1, as `pwd_885.json`'s `n`. Wording comes tidied (runs of white space are one space or line break), alike from both formats; all 557 pieces equal S14-1's draft `shape.wording` once line breaks are spaces.
- Also read, beyond `word_doc.py`: text deleted under tracked changes is left out, Wingdings check marks are read, and an embedded Word document is ignored.
- By hand: TPWD's blank gives 556 empty; the three filled copies give 42, 131 and 131 answers, all exact, `.doc` and `.docx`, each file under 0.2 s here. `truth.json` skips fields 2 and 547 (LibreOffice's floating frames), so its numbers are shifted.
- Verify: `flutter test test/core/reading` (30 tests). LibreOffice wrote `test/support/word/`, from an invented form.
- Not read: Word's own check box and drop-down fields (the form has none), headers, footers and text boxes. Not checked: a `.docx` saved by Word itself (Q305).

**S14-7** (Dev 6)
- `PageTextRecognizer.recognize(picture)` in `core/platform/page_text_recognizer.dart`, the one file that imports ML Kit, gives `PageTextRead(lines)` or `PageTextNotRead(error)`. Each page opens and closes a recognizer; a page over a minute isn't read. The fake is `test/support/page_text_fakes.dart`.
- `pdfPage(path, number)` (PDFium, 200 dpi) and `photo(path)` in `core/platform/page_pictures.dart` and `pdf_pages.dart` give one page's pixels, or a reason. Nothing keeps a page. The types are in `core/domain/plan_reading/scanned_page.dart`.
- A page has at most 8 million pixels, so a 12-megapixel photo is shrunk by about a fifth each way. ML Kit's plugin would open a photo whole in Android's memory, and running out there closes the app.
- R8 needed rules: `android/app/proguard-rules.pro`. `minSdk` stays 24. Only `google_mlkit_text_recognition` is named in `pubspec.yaml`; `google_mlkit_commons` comes with it.
- CI's emulator job gains three steps after the report's: build the test, `integration_test/text_recognition_test.dart`, and an unsigned release build for R8. They run when the report fails too.
- Not checked: ML Kit itself, on anything, until CI runs; and ML Kit inside a release build, which CI only compiles.
- To take out: those files and tests, `pdfPage`, the package, the rules file, the three steps and their checks in `ci_workflow_test.dart` and `layers_test.dart`.

**S14-3** (Dev 5). `readPlan(form, answers, lists:, today:)` in `core/domain/plan_reading/plan_proposals.dart` gives a `PlanReading` (`plan_reading.dart`); `PlanAnswers.word(WordFieldsRead)` takes S14-2's fields. The seam is `core/reading/plan_reader.dart`.
- `plan_shape.dart` finds each part by its own wording. A test deletes each of the 556 fields in turn: only its part goes unread, and no other answer moves.
- By hand: TPWD's blank gives nothing, the PWD-888's Word file is another form, and the example copy gives what was typed.
- Different from §6.2: a `PlanReader` reads one file, not a list, because the Attach step has a line per file.
- Changed in S14-1's data: "Miscellaneous Counts" is the camera survey only when "Remote detection (i.e., cameras)" is ticked; otherwise it starts unticked.
- Assumed: one year fills start and end; the company fills "Prepared by"; practices of an activity not ticked in Part V start unticked; "3 acres" in a blank that prints no unit still starts unticked.
- Verify: `flutter test test/core/domain/plan_reading test/core/catalog`. Focused tests only. `word_fields.dart` is S14-2's, copied as it is.
- Not done: no provider and no reader wired up; that is S14-4.

**S14-5** (Dev 6). Test support only, in `app/test/support/plan_pages/`: `layOutPlan(form, answers by key, fonts)` gives `PlanPages`, whose `answers` has each answer with its lines, pages and places; then `planPagesPdf(pages, order:)` and `planPagePicture(pages, number, dpi:, tilt:, shade:, blur:)`.
- Rows follow TPWD's Word file: cells sit on their row's last line, so a wrapped answer starts above its label (Part I's are centered, so its label is between lines); rows move whole; there are no page breaks.
- `PlanTextOrder.byCell` (default) is LibreOffice's order, the one behind the two wrong answers; `byLine` mixes the lines of a row's answers. Empty fields hold en spaces, as in the real files.
- By hand: with the 131 answers of `made2` and of `made3`, 30 of 31 wrapped answers break at the same words as in LibreOffice's PDFs, and both run to 11 pages; the other is on the part of a page LibreOffice lost.
- Verify: `flutter test test/core/reading/plan_pages_test.dart` (19 tests). Not drawn, as the data file lacks them: logo, frames, gray headings, italics. No handwriting, and no PDF saved by Word was compared.

**S14-6** (Dev 8). `PdfPlanReader(form:, lists:, today:, text:)` in `core/reading/pdf_plan_reader.dart`; S14-4 gives it `ref.watch(pdfTextProvider)`. The finding is in `core/domain/plan_reading/`: `plan_text_answers.dart`, `plan_row_finder.dart`, `plan_form_rows.dart`, `page_lines.dart`, `page_text.dart`; every tolerance, with its reason, is in `plan_text_limits.dart`.
- Drawn set (8 sets, both orders): 3,688 exact, 358 to check, 0 unread, 0 wrong; the blank is empty; the app's PWD-888 is refused.
- By hand, LibreOffice's PDFs, exact / to check / unread / wrong: `made` 41/0/1/0, `made2` 100/13/18/0, `made3` 100/15/16/0; five more fills (652 answers) 546/72/34/0. TPWD's own blank: nothing read, nothing unread. TPWD's PWD-888: refused. The unread are around what LibreOffice lost or cut at a page's end.
- Changed in S14-3's code: a PDF answer over several lines gives no number or list name (§6.5, 5), and a part with no field read is in `partsNotRead`. In `pdf_pages.dart`: `PdfText`, beside `PdfPages`.
- Not as S14-5 says: in LibreOffice a cut row's answer can go on under its label, and so did the row of "Length of dam" in mid-page. Such rows are left unread.
- Verify: `flutter test test/core/domain/plan_reading test/core/reading test/core/platform/pdf_pages_pdfium_test.dart`. An 11-page file takes about 0.25 s here, off the main isolate.
- Not checked: a PDF saved by Word, or a phone. Answers added as PDF comments aren't in a page's text, so such a file reads as empty. `PlanReading` can't say that part of a part went unread.

**S14-4** (Dev 7). `reading_card.dart` and `plan_reading_screen.dart` in `features/import/`; rules in `core/domain/plan_reading/plan_offers.dart`, texts in `plan_reading_texts.dart`; the save in `core/data/plan_reading_service.dart` (one transaction, through the existing saves).
- A new reader joins `planReadersProvider` (`core/app/plan_reading_providers.dart`). Until then the card's PDF and scan rows say "Can't be read yet. Kept with your plan, and you type it in."; with a reader, the texts above show. No Google notice yet (D98).
- What is entered wins: a value starts ticked only where nothing is entered; a difference is shown unticked. New practices start ticked only in a draft with none. A plan's owner of another name is added by a tick, never swapped in.
- Practices under an activity that isn't chosen ask "Add this activity too?" first, and the save refuses them without it. "Use these" opens the Property step, as the form gives no wildlife acres. `PropertyStepValues.startYear` can now be null, for a plan with no year; the step still requires it.
- About credits the PWD-885 after the PWD-888 (Q304).
- Changed tests: the four About tests that list or measure its rows (one more row and link); two plan-files helpers use a taller screen, as each file has a line now. `TestApp` reads the plan form from disk; `test/support/plan_word_files.dart` makes filled forms.
- Verify: `flutter test test/features/import/plan_reading_test.dart test/core/domain/plan_reading test/core/reading test/core/data/plan_reading_service_test.dart`. Focused tests only, no full run; not tried on a phone or with a file saved by Word itself (Q305).

**S14-3 and S14-4, after QA round 1** (Dev 7)
- D14-1: `mayNotAnswer` in `plan_ticks.dart`, with the words in one list. It holds back any text value and every name in a list; under a practice's line it neither picks the practice nor proposes one. A species that is only "N/A" or "none" can't be ticked at all.
- D14-2: `PlanReading.unplaced` (words in no field's place, with their part) and `partsPartlyRead`, worked out in `readPlan` from any reader's missing fields and loose text, so the scan reader has nothing to add. In a Word file only the answers of a part that wasn't read are unplaced; a note typed outside the fields stays in `alsoWritten`.
- That a file was looked at is kept on the phone by document (`planReading.reviewed.<id>` in `local_settings`; no schema change), so a replaced file is asked about again.
- Changed tests: QA's two "(as built)" ones are now the fixes'; in `plan_proposals_test`, a deleted field's answers are in `unplaced`; the first line's and the card's words.
- Verify: `flutter test test/core/domain/plan_reading test/core/reading test/features/import`. No full run, and no PDF from outside the drawn set was read again.

**S14-8** (Dev 6). "Read this scan" (`ScanReader`, `core/reading/scan_reader.dart`) pictures a page, recognizes it and places it in an isolate, one page at a time. The finding is in `core/domain/plan_reading/`: `plan_scan_answers.dart`, `scan_row_finder.dart`, `scan_boxes.dart`, `scan_page_words.dart`; every number is in `scan_limits.dart`. S14-6's placing of answers moved to `plan_answer_reader.dart`, which both readers use; the PDF figures are unchanged.
- Figures, right / can't tell / wrong. The numbers were set on seed 801; seed 802 was first read after they were frozen.

| Pages | Boxes | One-line values |
| --- | --- | --- |
| 801 (tuned), flat | 309 / 3 / 0 | 59 / 1 / 1 |
| 801 (tuned), tilted | 140 / 1 / 0 | 29 / 0 / 1 |
| 802 (checked), flat | 161 / 1 / 0 | 20 / 2 / 0 |
| 802 (checked), tilted | 109 / 0 / 0 | 18 / 2 / 0 |

- Wrong one-line values: "Llano" read "LIano", "7/4/2027" read "714/2027". Wrapped answers are weaker (20 of 31 exact on these pages). Blur of 0.8 and more is refused.
- After 802, only what a page that isn't read is called was changed (the PWD-888, the back of a page, few words); both seeds' figures stayed the same.
- Different from §6.6: a page's confidence must be 0.78, not 0.6; a page with over 40% of its boxes untold is refused too; a box is looked for by its border near its label; a blank with ink but no words counts as unread, not empty; "NIA" alone is taken as "N/A".
- Texts added to the sprint file's: "This page is too unclear…" for a photo; "Page 2 doesn't look like TPWD's plan form, so it wasn't read."; "Page 4 couldn't be read."; "Reading page 3 of 10…" with **Stop**. A scan is kept in memory until the app closes, never stored (D95).
- `mayNotAnswer`: "etc." alone, and answers that start with "call" or "ask".
- Fixtures: `test/core/domain/plan_reading/fixtures/scan_recordings.txt` (352 KB), all 37 recorded pages without what the reader doesn't use; the pictures are drawn again by the test.
- Changed tests: S14-4's that pinned "can't read it yet" for scans, and About's list (one more paragraph).
- Verify: `flutter test test/core/domain/plan_reading/plan_scan_answers_test.dart test/core/reading test/features/import/plan_reading_test.dart`. CI's emulator job reads 30 pages of answers the reader hasn't seen, and fails if the bar isn't held.
- Not checked: a page that was printed and scanned or photographed, creased or curved paper, handwriting, a phone (Q301). A TIFF says it can't be read.

**S14-8, page photos** (Dev 6). `joinPhotos` (`plan_scan_answers.dart`) orders photos by the rows on them and makes photos of one page one: each answer from the clearer photo that has it (the recognizer's median confidence), and "check it" where they differ in more than capitals or spaces.
`photoPagesProvider` keeps each photo's page in memory by its stored copy, so only new photos are read, and one the phone failed at again. `planSourcesProvider` gives the step and the wizard one reading for all photos. The file lines moved from `reading_card.dart` to `file_reading.dart`.
Verify: `plan_scan_answers_test.dart`, `scan_reader_test.dart`, `plan_reading_test.dart`; pictures `s14-shots/scan-photo*`.
Assumed: an unclear photo stays named, even when a clear one of its page is there, until it is replaced or removed, since its page isn't known.
A PDF that v0.10.1 calls a scan offers "Read this scan" (tested on all four of `ScannedAs`).

**S14-8, after the emulator's run on 803 and 804** (Dev 6). It failed the bar: 803's page 4 was called another form. The page's size came only from long labels with no box before them, since a tick pulls a label; that page has none, nor does any page of 22 rows that starts at one of 14 of the form's rows. Now every long label counts, and the middle of them is right (within 2% on slices of 40% of every flat recorded page).

| Pages | Boxes, before | Boxes, after | One-line, before | One-line, after |
| --- | --- | --- | --- | --- |
| 801 and 802, all | as above | the same | as above | the same |
| 803, flat | 278 / 34 / 0 | 312 / 0 / 0 | 62 / 8 / 1 | 68 / 1 / 2 |
| 803, tilted | 119 / 34 / 0 | 153 / 0 / 0 | 25 / 8 / 0 | 31 / 1 / 1 |
| 804, flat | 106 / 0 / 0 | the same | 15 / 0 / 0 | the same |
| 804, tilted | 104 / 1 / 0 | the same | 16 / 2 / 1 | 17 / 1 / 1 |

- A page is only called another form when it has fewer than 3 of the form's long labels (its own pages have 14 or more), or the PWD-888's number or title. Between, it "couldn't be read" (`PlanPageProblem.unsure`).
- The PWD-888's number is now found with a speck under it, which had let its page 1 be read. **Its pages 2 to 8 have the plan form's own wording: photographed without the foot, they are read as the plan's**, every answer unticked.
- All 67 recordings are fixtures. The emulator now reads seeds 805 and 806, which the reader hasn't been run on.

**S14-8, QA's round 3** (Dev 6): D14-5, D14-6 and its three confusing spots.
- D14-5: `scanTurn` finds which of the four ways the words run; no clear way (under 70% of their length) is `PlanPageProblem.turned`. Recorded pages turned by hand read as upright ones do. The emulator reads four turned pages of seeds 807 and 808, which the reader hasn't been run on, and prints what ML Kit gave ("S14-8 turned"); until then nobody knows how it gives turned words.
- D14-6: the progress and Stop come into view when reading starts. The step's main button reads the first unread scan or photos (`_waiting`, `attach_step.dart`); Stop or Next makes Next the main one again until the app closes (`scansPassedProvider`).
- Stop on a PDF keeps its pages, in memory like all scan readings, and reading goes on at the next page; answers from then on are asked about again.
- Verify: `plan_scan_answers_test.dart`, `plan_reading_test.dart`, `file_reading_qa_test.dart`, `scan_reader_qa_test.dart`; pictures `s14-shots/scan-fix-*`.
