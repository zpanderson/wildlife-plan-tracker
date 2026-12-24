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
