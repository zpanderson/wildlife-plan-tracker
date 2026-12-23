# Reading a submitted plan to start the import and setup

Written by the architect on 2026-12-23 (commit `260e90d`), revised the
same day for O95 and O96: one release, v0.10.0, with three readers (Word,
PDF, basic OCR) and no AI. Marks on outside facts: READ (Google's own
page), SNIPPET (Google's page through a search result), REPORTED (third
parties), UNKNOWN (not found; to be checked, not guessed).

## 1. For the owner

**What v0.10.0 does.** You attach your plan on TPWD's form and the app
offers a draft of the setup for you to check: the property's details, the
seven activities, the practices ticked and the target species, each with
the words as written and where they are on the form. You untick what is
wrong, tap "Use these", and the wizard runs as today with those fields
filled and marked "From your plan". Nothing is saved until Review, and
typing it all in still works.

**Which files work well.** The Word file is exact: the form has 556
numbered blanks, and all 304 invented answers in three test copies came
back whole, with no empty blank mistaken for an answer. A PDF saved from
the Word file reads nearly as well for ticks (none wrong in 161) and less
well for words when an answer wraps over lines. A scan or a photo is the
weakest: ticked boxes were told from empty ones every time on made-up
pages, typed words came back with mistakes, and handwriting is untested.
So everything read from a scan or photo starts unticked, and a page that
is too unclear is refused with a reason rather than guessed (6.6). The
Attach step says all this before you choose a file (section 2).

**What it can't fill.** The form has no blank for wildlife acres, how
often a practice is done or where, and only 15 of its 58 practice items
have a blank for an amount. Those are asked, with any "Additional
Information" sentence shown beside the question. The app never takes a
number out of a sentence: a blank is better than a wrong target.

**AI** stays out (O95). Signing in with Google does not let an app spend
the user's own Gemini allowance (REPORTED); use counts against the app
maker's project (SNIPPET), and the free routes let Google use what is
sent, with human review (SNIPPET). Section 5 keeps the comparison.

## 2. What works, by kind of file (for the Attach step's words)

All data is invented. TPWD's blank PWD-885 was fetched by
`tool/forms/fetch_forms.py` and filled by script through LibreOffice 24.2
(standing in for Word): set A, 42 plausible answers; sets B and C, 131
random answers each, with phrases too long for their blanks and two long
answers that push the form onto an eleventh page. Scripts are in the
session's scratch folder (`plan-reading/scripts/`). "Measured" means the
real reader's method on a real file of that kind; "simulated" means a
stand-in made the file or did the reading.

| Kind of file | Result | Mark |
| --- | --- | --- |
| `.doc`, typed into TPWD's Word file | 304 of 304 answers exact (A, B, C); 0 empty fields read as filled; the blank form reads as empty. Coordinator: 41 of 41 on a copy filled in Word | Measured (`tool/forms/word_doc.py`'s method) |
| `.docx` saved from it | 304 of 304, 0 false | Simulated: LibreOffice made the `.docx`; Word's own untested |
| PDF saved from it | A: 42 of 42. B and C together: ticks 108 of 140 exact, 32 left unread, 0 wrong; texts 78 of 122 exact, 26 shown unticked because they wrap (23 word for word), 16 unread, 2 wrong; 0 empty fields read as filled. TPWD's blank PDF: 0 filled, 13 unread | Simulated: LibreOffice made the PDFs (and lost part of a page in B and C); the reading is PDFium's, as in the app |
| A clean scan | Ticked against empty boxes: 9 against 29, all told apart. Typed values: 7 of 8 | Simulated: answers drawn on TPWD's page image; RapidOCR, not ML Kit |
| A photo at an angle | Boxes: all told apart. Typed values: 4 of 8, the other 4 with spaces lost | Simulated, as above, with a warp, shade and blur |
| Handwriting | Words: unknown. Pen ticks: read as ticks in the simulation | Untested. ML Kit's pages don't mention handwriting (READ) |
| A plan not on TPWD's form (or the PWD-888) | Nothing is read; the file stays attached. The PWD-888's PDF given to the plan reader: 0 fields filled, 509 refused | Measured for the PWD-888; a consultant's plan untested |

**Where the app says it.** On the Attach step, above the buttons, a card
"What reading a plan does": one line always shown ("If your plan is on
TPWD's form, the app can read it and fill in a draft for you to check"),
opening to this table in plain words, best kind first, each row marked as
measured or not. Under each attached file, one line says what happened:
"TPWD's plan form: 41 answers found. Review them"; "A scan: Read this
scan" (a button; OCR runs only when tapped); "Page 3 is too unclear to
read" with why; "Not a TPWD form the app knows" or "Couldn't be opened
(password or damaged)", each ending "kept as an attachment; you can type
the plan in". A file that can't be read never blocks Next (NFR-15).

## 3. What the form fills, field by field

| The app asks | On the PWD-885 | Filled? |
| --- | --- | --- |
| County (and with it the appraisal district) | Part I "Majority County" | Yes, when it matches one name in the county list; else shown as written and asked |
| Total acres | Part II "Total Acreage" | Yes, when the blank holds only a number |
| Wildlife acres | Not on the form | Asked |
| Ecoregion | Part II "Ecoregion" | Yes, when it matches TPWD's list |
| Plan years | "for the Year(s)" | One year or two; anything else shown and asked. "Ongoing" is never assumed |
| Target species | Part III: 7 boxes and 7 lists | Yes, as written |
| Preparer | Page 10: signatures (not readable), "Company" | Offered from "Company" if filled; "I prepared this myself" is never assumed |
| The seven activities | Part V: 7 boxes | Yes. A Part VIII tick under an activity not ticked in Part V is shown as a mismatch, not resolved (O18) |
| Practices | Part VIII: 58 items | 46 items name one catalog practice; 9 name two or three and the person picks; 3 are method rows. 49 of the 51 catalog practices can be reached |
| A practice's amount | A blank on 15 of the 58 items | Yes, when the blank is only a number in the practice's unit |
| Unit, timing window, frequency, years, location | Dates as free text on a few items; nothing else | Catalog defaults (IMP-3); the form's words shown beside them |
| Owner, mailing address, phone, tract name, account number, other counties, legal description, location, high fence (property details) | Parts I and II | Offered where the property's field is empty; a difference is shown, never overwritten |

## 4. Findings, ranked by the cost of fixing them later

1. **There is no place for a suggestion.** The wizard's steps edit the
   draft row itself (`wizard_draft.dart:10`,
   `plan_import_service.dart:306` to `:410`). A reader writing into the
   draft would make a misread value look typed. *Change:* one type and one
   screen after Attach (6.1, 6.2). Later: every step, once per reader.
2. **The form's data file serves three readers, so it holds places from
   the start** (6.3). Field numbers alone would have S14-1 redone for the
   PDF reader and again for OCR.
3. **A field is found by the wording around it, never by a fixed place.**
   Long answers push the form down (B and C grew to 11 pages), and in a
   Word file "the words before a field" put each tick on the neighboring
   box. So: by number in Word, checked against its label; by its label's
   found place in a PDF or picture.
4. **A PDF's text is not in reading order.** TPWD's own PDF holds 27 stray
   space characters at the head of page 1's text, each placed at a field;
   in the test PDFs a wrapped answer's lines came apart from their label,
   and PDFium gives U+FFFE for some hyphens. The reader works from each
   character's place (`pdfrx_engine`'s `loadText`, with its rectangles).
5. **New parsers of untrusted files** take the rules PDFs have
   (`pdf_pages.dart:96`): never throw, offsets checked, IMP-1's limits, a
   cap on unzipped XML and on rendered pixels, an isolate.
6. **Two requirements describe what doesn't exist:** IMP-6's fillable PDF
   (TPWD's PDF has no form fields), and IMP-5's keywords (no practice in
   `practices.json` has any).

## 5. The readers compared (AI left out by O95)

| Reader | What the landowner gets | Accuracy | Offline | Privacy | Cost and upkeep | What must be true first |
| --- | --- | --- | --- | --- | --- | --- |
| The form's own text: Word fields, then PDF text, by the form map | A checked draft of section 3's rows | Section 2 | Yes | Nothing leaves the phone | No package. A new edition is a data file | The plan is on TPWD's form and was typed |
| ML Kit OCR, plus ink in boxes (`google_mlkit_text_recognition` 1.0.3 and `google_mlkit_commons`, O96; published by flutter-ml.dev, not Google) | The same draft from a scan or photo, all unticked | Words with positions and confidence (READ). Handwriting UNKNOWN | Yes: the bundled model, about 4 MB per architecture (READ) | Pages stay on the phone; ML Kit sends Google usage statistics (D98) | APK size; thresholds to tune | 6.7's measurement passes |
| Gemini Nano on the phone | At most a number offered from one sentence | UNKNOWN | Yes | On the phone | Kotlin only, flagship phones, about 4,000 tokens (READ) | Not planned |
| Gemini through Firebase AI Logic | A draft from any plan, free text too | UNKNOWN | No | Free tier: content used, human review (SNIPPET). Paid: not used | No server; App Check enforced (SNIPPET), its setup for a sideloaded build UNKNOWN; price UNKNOWN | Paid tier, App Check, a privacy text |
| Gemini with the user's sign-in, or their pasted key | The same | The same | No | Sign-in: use counts against our project (SNIPPET). Pasted free key: free-tier terms | No official way to spend a user's allowance (REPORTED) | Google opening that to apps: UNKNOWN |
| Our server holding the key (IMP-9) | The same | The same | No | Our server sees every plan | A server, a bill, an operator | A reason the others can't meet |

## 6. The design

### 6.1 What the person sees

1. **Attach** as today, with section 2's card and a line per file.
2. **Read from your plan** lists every value found, grouped as the
   wizard's steps are: the field, the value, the words as written, a tick
   and where from (the form's part, item and label; a PDF or picture adds
   the page). Exact values that pass the field's own validation start
   ticked; the rest start unticked with why ("Total Acreage says 'about
   200'", "read from a photo").
3. **"Use these"** writes the ticked values through the steps' existing
   saves (`savePropertyStep`, `saveActivitiesStep`, the practice
   editor's), so the same validations block and the same advice shows.
   Nothing reaches the draft before this tap.
4. **The wizard** runs as today. A field still equal to what the plan
   says shows "From your plan"; a practice shows the form's words and any
   "Additional Information" beside its amount and months.

### 6.2 One seam

```dart
// core/reading/plan_reader.dart; results are pure Dart in
// core/domain/plan_reading/
abstract interface class PlanReader {
  /// Never throws. Reads only [files]; notes say what it skipped and why.
  Future<PlanReading> read(List<PlanSourceFile> files);
}
// PlanReading: reader and version, form and edition (or none), values, notes.
// ReadValue: target (a wizard field or practice), value (parsed by that
//   field's validator), asWritten, source (document, part/item/label, page
//   if any), certainty: exact | read | suggested.
```

The wizard knows only `PlanReading`. The readers are one list in one
provider: Word fields, PDF text, OCR. Each takes the files and pages the
one before left with a note ("no text on this page"), and a later reader
never replaces an exact value. A reading is worked out again from the
attached file when needed and is not stored, so **there is no schema
change** and nothing new for backup or sync.

### 6.3 The form's data file, `assets/forms/pwd_885.json`

Made once by hand-run scripts in `tool/forms/` from TPWD's Word file and
TPWD's PDF (by hash; neither is committed), in `pwd_888.json`'s style:

- **`form`**: number, edition "07/08", the footer's text, the title's
  words (how a PDF or picture is known to be this form and not the
  PWD-888), the two files' hashes, TPWD's credit.
- **`anchors`**: every printed run of the form's wording as PDFium reads
  TPWD's PDF: id, text, page, and its rectangle in points. About 500.
- **`fields`**: all 556 in Word order: number, kind (box, blank, hidden),
  key, label, part and item, and `target` (the wizard field, or the item
  and what the blank means, with its unit). For a PDF or picture each
  also has `anchor` (the wording it sits beside), `side` (left of it,
  right of it, under it), `place` (its rectangle on TPWD's page: the
  box, or the blank's rule) and so its offset from the anchor in units
  of the anchor's height.
- **`items`**: Part VIII's 58 items with `catalogKeys`, equal to
  `pwd_888.json`'s Part IV, pinned by a test.
- **`shape`**: 556, and a hash of the Word file's wording between fields.

Word uses numbers, labels and `shape`; PDF uses anchors, sides and
places; OCR uses the same plus each box's offset for the ink test.

### 6.4 Word fields (`.doc`, `.docx`)

Each field's text by its number, after the shape check. Where a part's
fields or wording differ (fields deleted, another edition), nothing is
read from that part and the screen says which. Text outside any field is
listed as "Also written here" and fills nothing. A tick is X, x, a check
mark, Y or Yes; other text in a box is shown and left unticked.

### 6.5 PDF text, by place

1. A page with almost no text is left for OCR. A document whose title
   and footer aren't the PWD-885's is not read.
2. **Find the form's wording.** Characters are grouped into lines by
   their places; each anchor is found by its own words, in the form's
   order, wherever its line now sits.
3. **Everything else on the page is an answer**, given to a field by the
   anchor beside it: a short piece in a box's offset left of its label
   is that box's; a piece on the side of an anchor where the form has a
   blank is that blank's. A wrapped answer usually starts *above* its
   label: a row's cells sit on its last line, and in Part I the label is
   centered beside the lines (S14-5). So its lines are found on both
   sides of the label's line, up to the next row's.
4. **What can't be placed fills nothing.** An anchor not found leaves the
   fields on both sides unread. A piece that fits no field is "Also
   written here" and leaves its neighbors unread. The form's own words
   are never an answer.
5. An answer over several lines is shown, never ticked, and never read
   as a number or a list name: a wrap can lose a space or a line.

The prototype (`align5.py`, text order plus places for boxes) gave
section 2's figures. Its two wrong values were wrapped answers whose
first line PDFium gave away from its label; rule 3 by place is what
S14-6 must add, and its bar is **no wrong value and no empty field
filled** on the kept set.

### 6.6 OCR: scanned PDFs and page photos

Runs only when the person taps "Read this scan". A scanned PDF's pages
are rendered through PDFium, one at a time, about 200 dpi; a photo is
used as it is. ML Kit's bundled Latin model gives lines and words with
corner points and confidence (READ). Then:

- **Anchors** are matched to the recognized lines (letters and digits
  only, a small edit distance for long ones). The page of the form is
  known from which anchors are found.
- **A page is too unclear, and nothing is read from it, when** fewer
  than 60% of that page's anchors are found, or their median height is
  under 14 pixels, or ML Kit's median confidence for them is under 0.6.
  The line says which, and what to do ("retake it flat, in good light,
  filling the frame").
- **Boxes:** each box is found from its own label's corner points and
  its offset, then the ink in its inner part is compared with the paper
  beside it: at most 0.04 is empty, at least 0.12 is ticked, between is
  "can't tell". A box whose label wasn't found is not read.
- **Blanks:** the recognized words in the blank's place beside its
  anchor, as written.
- **Everything starts unticked** (D96), with "read from a scan".

The three numbers and two ink levels are constants in one file, set from
6.7's runs; mine came from the simulation (empty 0.00, ticked 0.19 up).

### 6.7 Measuring ML Kit without a phone

CI already boots an emulator (`ci.yml:327` to `:384`: API 35, `x86_64`,
`google_apis`) for the report. The plugin uses
`com.google.mlkit:text-recognition:16.0.1`, the bundled model, so there
is nothing to download (its `android/build.gradle:49`). Google's page on
app size says ML Kit ships 32-bit and 64-bit libraries and names
`x86_64` (READ); the library file itself could not be listed from here,
so S14-7 starts with one page recognized on the emulator. The pages are
**drawn by the test from `pwd_885.json`** (S14-5) with invented answers,
flat and tilted, so no TPWD file is in the repository. The job prints
the figures per page; those are OCR's acceptance (S14-8) and section 2's
rows, still marked simulated pages. Handwriting stays untested.

### 6.8 Leaving OCR out

OCR is the last reader in the list and its own two stories. Its packages
are added in S14-7 and imported by one file in `core/platform/`. If S14-8
misses its bar, those two stories are not merged: Word and PDF ship, a
scan's line reads "A scan: not read yet", and the card says so. Nothing
else changes.

## 7. Not built

**Last year's PWD-888** (Q303, unanswered): the same Word reader could
offer owner, county, activities and practices from it, never targets.
**Consultant-written plans:** kept as attachments; nothing is read.
Matching catalog names is unsafe (18 of 51 are in TPWD's blank wording).

## 8. Decisions

D94 to D98 are accepted (O95). D98 is amended and three are new.

| ID | Context | Decision | Consequences |
| --- | --- | --- | --- |
| D94 | A misread target gives wrong progress | A reading is a suggestion. It reaches the draft only when the person has seen it and tapped "Use these", through the steps' own saves and validations | Readers can't write to the database |
| D95 | Better readers will come | One seam, `PlanReader` returning `PlanReading`; every value has a source and a certainty. A reading is recomputed, never stored | No schema change |
| D96 | A blank is better than a wrong value | A value starts ticked only if exact and valid. Numbers only from a number-only blank on one line; names only on an exact list match; nothing from a part whose shape doesn't match | Fewer fields filled; none wrongly without a flag |
| D97 | TPWD's forms change by edition | A form the app reads is a data file sharing `catalogKeys` with `pwd_888.json` | A new edition is data and a measurement |
| D98 (amended) | A plan holds personal details; ML Kit reports to Google | A plan's content never leaves the phone except by the person's own action with the destination named, and never to a service that may use it. ML Kit keeps pages and results on the phone but sends Google statistics on its use: the app says so on the Attach card's scan row and in About, and OCR runs only on a tap | The notice is text the tests pin |
| D99 | Three readers, one form | The form's data file holds anchors and each field's side and place (6.3), measured from TPWD's PDF | S14-1 is done once |
| D100 | Answers move down the page | In a PDF or picture a field is found by the wording beside it; what can't be placed fills nothing and leaves its neighbors unread | Unread fields, not wrong ones |
| D101 | OCR's quality is unknown | OCR ships only if CI's emulator run meets S14-8's bar; a page under 6.6's limits is refused; every OCR value starts unticked | The release doesn't wait for OCR |

## 9. Stories for Sprint 14 (v0.10.0)

Developer A: S14-1, S14-5, S14-6, S14-8. Developer B: S14-2, S14-3,
S14-4, S14-7, S14-9. **S14-1 to S14-4 are the Word path and ship alone.**

| Story | Size | Acceptance | After |
| --- | --- | --- | --- |
| S14-1 The PWD-885 as data (6.3) | L | A test pins 556 fields with kind and label, an anchor, side and place for every box and blank, and the 58 items' `catalogKeys`; rerunning the script on unchanged files changes nothing; a script makes invented filled copies for hand checks | none |
| S14-2 Word fields from `.doc` and `.docx` | M | Our own small form files read exactly; truncated, huge and non-Word files never throw; by hand: TPWD's blank reads 556 empty and three invented copies read every answer | none |
| S14-3 From answers to proposals (section 3, D96, 6.4's shape check) | M | A pure function: every row of section 3 has a test, with "about 200", a tick of "N/A", a county not in the list and a part with a field deleted | S14-1's keys |
| S14-4 The card, the file lines, "Read from your plan", "Use these", property details offered | L | Nothing reaches the draft before "Use these"; validations block as on the steps; "From your plan" clears on edit; with no readable file every screen is as in v0.9.0 | S14-3 |
| S14-5 Test pages drawn from the data file | M | The form's pages drawn from `pwd_885.json` with given answers, as a PDF with text and as pictures, flat or tilted, with long answers that push rows down | S14-1 |
| S14-6 PDF text by place (6.5) | L | On the drawn set and the blank: no wrong value, no empty field filled, the blank reads as empty; wrapped answers unticked; the PWD-888's PDF is refused; figures printed | S14-5, S14-3 |
| S14-7 Page pictures and the text recognizer | M | One file imports ML Kit; a recognized page on CI's emulator; scanned PDF pages rendered within a pixel cap; D98's notice shown and pinned | S14-4 |
| S14-8 OCR reader (6.6) | L | CI's emulator run on S14-5's pictures: no box read wrongly flat or tilted, at most 5% "can't tell" flat; typed one-line values at least 80% exact flat; a blurred page is refused; all values unticked | S14-6, S14-7 |
| S14-9 What works, from the measurements | S | The card's rows and the release notes carry S14-6's and S14-8's figures, each marked; if OCR missed its bar, 6.8's wording | all |

**For the analyst.** IMP-6 becomes: "If the plan is on TPWD's form (PWD
885-W7000), the app reads it from its Word file or its PDF, and from a
scan or photo as unticked suggestions, and offers a draft to check."
IMP-5 adds "needs keywords in the catalog; never applied to a TPWD
form". IMP-8 adds D98's condition.

## 10. For the owner to decide

| ID | Question | Recommendation |
| --- | --- | --- |
| Q304 | May the app carry the PWD-885's wording as data, as it carries the PWD-888's (O63)? | Yes; the readers need it to find answers. No logo is needed |
| Q305 | Will you save one invented, filled copy of TPWD's Word file as PDF and as `.docx` from Word itself? | Yes, before v0.10.0 ships. It turns two "simulated" rows into "measured"; nothing here can make Word's own files |
| Q306 | Read a scan only when "Read this scan" is tapped, not on attach? | Yes: it takes seconds a page, and ML Kit then runs only by choice |
| Q301 | A real photo and a handwritten page from a phone (invented answers)? | Optional. Without it the card says "not tested" for both |

## 11. Not verified

- Word's own `.docx` and PDF (Q305), and whether Word's PDF keeps an
  answer's characters near its label; forms filled in mobile Word or
  Google Docs; other editions of the PWD-885 and districts' own forms.
- ML Kit itself, on any page; that its library loads on the `x86_64`
  emulator; real handwriting and real photos.
- 6.5's rule 3 by place: the prototype placed boxes by place and blanks
  by text order, and had 2 wrong values in 262 stress answers.
- Every UNKNOWN in section 5.
