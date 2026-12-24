# Sprint 14 QA report (v0.10.0)

## Round 1: S14-1 to S14-6 and S14-10 (2026-12-23, commit 471cfe9)

S14-1, S14-2, S14-5, S14-6, S14-10: **Done**. S14-3: **Failed QA** (D14-1, major).
S14-4: **Failed QA** (D14-2, major). Reading a scan (S14-7, S14-8) wasn't part of this round.

| Criterion (design section 9) | Evidence | Result |
| --- | --- | --- |
| S14-1 556 fields, places, 58 items' keys | `plan_form_file_test`, `plan_form_test` | PASS |
| S14-1 The script rerun changes nothing; it makes filled copies | `measure_pwd885.py` on TPWD's files: same bytes. 18 copies made with `fill_pwd885.py`'s functions | PASS |
| S14-2 Files read exactly, TPWD's blank as empty; bad ones never throw | `word_fields_reader_test`, QA 1 and 3: `.doc` and `.docx` agree in 18 copies | PASS |
| S14-3 Every row of section 3 | `plan_proposals_test`, `plan_shape_test`, `plan_ticks_test` | PASS |
| S14-3 A value starts ticked only if exact and valid (D96) | QA 1, `plan_proposals_qa_test` | **FAIL** (D14-1) |
| S14-4 Nothing before "Use these"; validations block; "From your plan" clears | `plan_reading_test`, `plan_offers_test`, `plan_reading_service_test`, QA 2 | PASS |
| S14-4 With no readable file, the steps are as before | `plan_reading_test`, `plan_files_test` | PASS |
| S14-4 The card and the lines are true and clear (O95) | `plan_reading_test`, pictures | **FAIL** (D14-2) |
| S14-5 The form's pages drawn, long answers included | `plan_pages_test` | PASS |
| S14-6 No wrong value, no empty field filled; the blank is empty; the PWD-888 is refused | `plan_text_answers_test`, `pdf_plan_reader_test`, QA 1 | PASS |
| S14-6 A PDF saved by Word itself | Q305: nothing here makes one | Needs device |
| S14-10 One note when the map has fewer | `report_advice_test` | PASS |

### QA's probes
1. **Never a wrong tick.** 12 Word sets of awkward answers, 24 drawn PDFs, and 18 copies of TPWD's
   form through LibreOffice. Left unticked, with a reason: "approx. 200", "200 +/-", "40/yr", two
   counties, "N/A", both high fence boxes. Right: "1,250 ac", "2025 - 2030", accents. No value in a
   PDF differed from the Word file's. Wrong: D14-1. An X in the wrong box can't be told.
2. **"Use these"** (`plan_reading_screen_qa_test`). Over a full draft nothing starts ticked; with
   every tick used, lists grow once and a second time has nothing to use; a save that fails at the
   last practice changes nothing, and the retry works. The finished plan reads right on Home: 3 of
   7 covered, "0 of 40 acres", then "1 of 7" with work logged.
3. **Bad files** (21, real readers). Cut, scrambled, empty, password, 60 MB, two zip bombs, each
   format under the other's name, 200 dense pages, pictures, the PWD-888: each has its line, none
   throws, the slowest took 1.8 s. Next works after any of them.

### Defects
- **D14-1** (S14-3, major). Words that give no value start ticked. Steps: in the Word form type "None
  known" at "Identified species of concern", "see above" at "Owner's Name" and "See attached" at
  "Account Number"; attach it; Review them. Expected: unticked, as "N/A" is. Actual: ticked "Target
  species: None known", "Owner: see above" and "Appraisal account number: See attached", and "Use these"
  saves them. Also "same as above", "TBD", "unknown", "no phone", "N/A, none" (two species), and "none
  planned" under cool-season crops, which ticks that practice. PDFs too. Test: "(as built)" in
  `plan_proposals_qa_test`.
- **D14-2** (S14-4, major). An answer a PDF's reader couldn't place is listed, folded, under "The app has
  no place for these, so they aren't used". Steps: in Part V type X at Habitat control and "N/A" at
  Erosion control; save as PDF; Review them. Expected: in view, that habitat control couldn't be read, so
  enter it. Actual: the activity is missing, "X Habitat control" is in that list, and nothing says some
  answers weren't read. Test: "(as built)" in `plan_reading_screen_qa_test`.

### What would confuse a landowner (no defect; pictures `s14-shots/qa-*`)
- The first line, "Attach your plan so you can read it while you type it in", says the opposite of the card.
- That Word works best is only seen once the card is opened. (At 320 dp and 2.0x all else reads well.)
- After "41 answers found", the big button is Next, which uses none of them and says nothing.

Odd, but by design: where Part V's row wasn't read, its practices start ticked and "Add this activity
too?" is asked. "2025" alone is a plan that ends in 2025.

### Runs
275 focused tests passed (Chicago), with QA's 6. `flutter analyze` and `dart format`: clean. Not run
here: the full suite (CI run 51460642707, unfinished when this was written). "(as built)": D14-1, D14-2.

## Round 2: D14-1 and D14-2 retested (2026-12-23, commit 27b8cbd)

**Both fixed. S14-3 and S14-4: Done.** The three confusing spots are fixed too.
- **D14-1.** Round 1's steps, typed into TPWD's form and read as Word and as PDF: none starts ticked, and
  "none planned" picks no practice. Real answers still start ticked: "Nathan Seeley", "Notrees, TX", "N. Main
  St", "NA12345", "Nongame birds", "Northfork" (`plan_proposals_qa_test`). A real one that begins with such a
  word ("No. 12 Ranch Road", "Below the dam on CR 3") starts unticked, with the reason, as designed.
- **D14-2.** The same PDF now says first, in view, that only some of Part V could be read, with "X Habitat
  control" under it. "Also written on your plan" no longer holds it.
- **The review button.** With two files looked at and one replaced, it asks about the new one, with its own
  count, then is Next again (`plan_reading_screen_qa_test`). Whole at 320 dp and 2.0x (`s14-shots/qa-r2-*`).

**Release notes: two claims are wrong as written.**
1. "If last year's form said 10 nest boxes and only 1 is on your map, the report screen says so": only
   after "Start from 2025's answers" has copied them. With nothing copied, there is no note.
2. "Some answers may be left out, mostly long ones": in 21 PDFs from LibreOffice, 225 of 2,010 answers of 25
   characters or fewer were left out, and 2 of 23 longer ones. The causes seen were words such as "N/A" in a
   box and rows at a page's end.

Would be noticed, no defect: "etc." in a species list still starts ticked as a species, as do "call Ann" and
"unlisted" as a phone. All nine ordinary plans saved by LibreOffice say only some of Habitat control could be read, even with
no answer missing, because of a row at a page's end; TPWD's own PDF, which Word made, doesn't.

Ran: 212 focused tests (Chicago), all passed; `flutter analyze` and `dart format` clean. The full suite is
CI's (run 51465683700, unfinished when this was written). "(as built)" tests: none remain.

## D14-3: a scanner's hidden words read as typed (2026-12-24, found after v0.10.0)

**Major; fixed in v0.10.1.** Found by Developer 6 while building S14-8, not by QA's rounds.

- **Steps:** attach a PDF of the PWD-885 whose pages are strips, patches or a picture inside margins, with the
  scanner's own words unseen on top. **Expected:** a scan, with nothing ticked. **Actual in v0.10.0:** read as
  typed, so "LIano" for "Llano" started ticked. Only a page that is one picture over at least 80% was caught.
- **Fix:** a page is also a picture when more than half its letters are on pictures (`PdfiumPdfPages`,
  `PlanTextLimits.lettersOnPictures`).
- **Evidence:** `pdf_plan_reader_test` (four ways to store a page; fails without the fix) and
  `pdf_pages_pdfium_test`. By hand, 287 PDFs read before and after: the 38 scanned ones became scans, and the
  other 249 gave the same outcome and count, in the same time.
- **Not tested:** a PDF from a real copier or scanning app; hidden words over outlines instead of pictures.

Also in v0.10.1: "etc." alone and answers that start with "call" or "ask" start unticked (`plan_ticks_test`).

## Round 3: scans, S14-7 to S14-9 (2026-12-24, commit 957467e, for v0.11.0)

Two QA agents; the first was stopped before it reported, and its tests are built on here.
**S14-7: Done. S14-8: Done, with two minor defects open. S14-9: Failed QA (D14-7, one line of the release notes).**

| Story | Checked | Evidence | Result |
| --- | --- | --- | --- |
| S14-7 | ML Kit reads a page on Android | CI run 51480020458, emulator | PASS |
| S14-7 | Scanned, empty, cut, locked and enormous files, and a PDF of 40 pages: read, or refused with a true line | `scan_reader_qa_test`, 7 tests | PASS |
| S14-7 | A photo with an EXIF turn is read as an upright one | By hand, real picture code on the host: pages 2 and 4 as JPEGs with orientations 1, 3, 6 and 8, at 3.7 and 11.6 megapixels; all 16 gave the upright page's number of answers. Kept test: `page_pictures_test`, orientation 6 | PASS |
| S14-7 | Google's notice (D14-4) over the button: one scan, one photo, ten photos, "Read 1 more photo" | `file_reading_qa_test`: at 393 dp, and at 320 dp with 2.0x text, all of it is on the screen with the button; pictures `s14-shots/qa-scan-*` | PASS |
| S14-8 | The bar, on 30 pages the reader hadn't seen | Same CI run, right / can't tell / wrong: boxes 913/2/0, one-line values 159/9/1; both blurred pages refused | PASS |
| S14-8 | Photos in any order, twice, unclear, of another form; removed, replaced and added in mid-read; beside a Word file; only what is ticked is used | `file_reading_qa_test` | PASS |
| S14-9 | The card and About against the code and the figures | Read; button names, rows and limits match | PASS |
| S14-9 | The release notes | Read, claim by claim | FAIL, D14-7 |

### Defects
- **D14-4** (S14-7, major; found in this round, **fixed in 957467e**). Steps: attach a scan or a photo and tap
  "Read this scan". Expected: Google's usage statistics are mentioned first. Actual: only on the opened card.
- **D14-5** (S14-8, minor). A page that is upside down or sideways in its picture, with no EXIF turn, gets a wrong
  reason. A phone held flat over a page, or a page fed the wrong way, can do this. Steps: read page 1 upside down.
  Expected: read, or "turn it the right way up". Actual: "This isn't TPWD's plan form, so the app can't read it."
  Of 52 recorded pages turned by hand, upside down: 20 said that, 25 said to retake it in good light, 7 said the
  answers couldn't be read. Sideways, 77 of 104 were read, 58 of them with fewer answers. No box came out wrong.
  This assumes ML Kit gives turned words as it gives upright ones, which wasn't tried. Test: "(as built)" in
  `scan_reader_qa_test`.
- **D14-6** (S14-8, minor). At 320 dp and 2.0x text, tapping "Read these 10 photos" or "Read 1 more photo" seems to
  do nothing. Expected: the progress and Stop in view. Actual: the card shrinks to above the view, and only the
  files show until one scrolls up. A single scan or photo is fine, as is 393 dp up to 2.0x. The notice made the card
  taller. Test: "(as built)" in `file_reading_qa_test`.
- **D14-7** (S14-9, major: a privacy claim). The release notes say "Your plan is read on your phone and is never sent
  anywhere." Steps: use answers from a plan on a phone with Android's backup on. Actual: the answers are in the
  database, which Android backs up to the person's Google account (`data_extraction_rules.xml`, O4). The attached
  file isn't backed up. Say instead: "Your plan is read on your phone. Reading it sends your plan to no one."

**Not shown, so better reworded:** "about 10 seconds a page". The emulator took 5 to 10 seconds in ML Kit alone; no
phone was timed. "Usually a few seconds a page" isn't measured either; "It can take a minute or two" is safer.

### What would confuse a landowner (no defect)
- "Or take photos of the pages": the app has no camera here. "Choose page photos" opens the file picker, so the
  photos have to be taken first, and a retake is File options, Replace. Nothing says so.
- With a scan or photos attached and not read, the big button is Next. "Read this scan" is a small link, so it is easy
  to go on with nothing read.
- One photo is called "A scan", and its button says "Read this scan".
- Stop on a scanned PDF drops the pages already read; on photos it keeps them.

### Runs
`file_reading_qa_test` (17), `scan_reader_qa_test` (8) and `page_pictures_test` (8) pass; `flutter analyze` and
`dart format` are clean. The full suite is CI's (run 51495595901, unfinished when this was written). "(as built)":
D14-5, D14-6, both open.

**Not tested:** paper from a real scanner or camera, creased or curved pages, handwriting, ML Kit on a phone or on a
turned page, how long a page takes on a phone, and a PDF saved by Word itself (Q305).

## Round 4: round 3's fixes retested (2026-12-24, commit 33db382)

**S14-7, S14-8 and S14-9: Done. D14-5, D14-6 and D14-7 are fixed. One new minor defect, D14-8, since fixed.**

- **D14-5: fixed.** Page 1 turned a quarter, a half and three quarters gives the upright page's answers
  (`scan_reader_qa_test`), and so do three other recorded pages (`plan_scan_answers_test`). CI run 51501708780, real ML Kit on
  four unseen turned pages: boxes 180 right, 1 can't tell, 0 wrong; one-line values 21 right, 2 can't tell, 2 wrong.
- **D14-6: fixed.** At 320 dp, with 1.0x and 2.0x text, the page being read and Stop come into view from either
  button (`file_reading_qa_test`).
- **D14-7: fixed.** The notes say that reading sends the plan to no one, and that Android's backup includes the
  answers used. Both match the code. No wrong claim in the other changed lines.
- **The main button**, in Import plan and Edit plan (`file_reading_qa_test`, two tests named "round 4"): a scan with
  photos, one photo read and one not, after Stop, a review, Next and Back, and a file replaced. It was right each
  time, and the whole Google notice was right above every button that reads.
- **D14-8** (S14-8, minor, new with D14-5's fix). A page that isn't the form, with words in two directions, is said
  to be turned. Steps: scan a plan with a map attached whose names run along roads and fences. Expected: "Page 11
  doesn't look like TPWD's plan form, so it wasn't read." Actual: "Page 11 looks turned. Turn it the right way up and
  add it again.", which can't help. A developer test pins this for few words on purpose. Seen with invented words, not a real map. Test: "(as built)" in
  `scan_reader_qa_test`.
  **Fixed** by the main session: both now say "Page 11 couldn't be read. If it's a page of TPWD's plan form, turn it the
  right way up and add it again." The test is renamed and holds the text.

Ran: 130 focused tests in five files, all passed; `flutter analyze` clean. The full suite is CI's (run 51505643192,
unfinished when this was written). "(as built)": none left from this round. Not tested: as in round 3, but for turned pages, which
the emulator has now read.
