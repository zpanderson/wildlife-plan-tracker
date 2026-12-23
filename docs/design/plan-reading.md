# Reading a submitted plan to start the import and setup

Written by the architect on 2026-12-23, at commit `260e90d` (v0.8.1; schema
v8). It answers the owner's question of that day. Marks on outside facts:
READ (Google's own page), SNIPPET (Google's page through a search result),
REPORTED (third parties), UNKNOWN (not found; to be checked, not guessed).

## 1. For the owner

**Verdict.** Yes, the app can read your plan, and for a plan on TPWD's
form the best way needs neither OCR nor AI. TPWD's form is a Word file
with 556 blanks. When a plan is typed into that file, every answer and
every "X" sits in its own numbered blank, and the app can read them
exactly, with no network. I filled TPWD's blank form with 42 invented
answers and read back 42 of 42, with none of the other 514 blanks taken
for an answer; the coordinator read all 41 answers from a form filled in
Word. So the first release reads **the Word file** (`.doc` or `.docx`).

**OCR** (a scan or a photo) is a later step, and only if a test on a
phone passes. On made-up pages a ticked box could be told from an empty
one every time, even in a photo at an angle, but typed words came back
with mistakes, and nothing is known yet about handwriting.

**Gemini with your Google sign-in does not remove the problem.** As far
as could be found, signing in does not let an app spend the user's own
Gemini allowance (REPORTED): use counts against the app maker's project
(SNIPPET), so someone still pays and guards a key. The free routes let
Google use what is sent to improve its products, with human reviewers,
and say not to send personal information (SNIPPET); a plan holds names,
addresses and account numbers. I recommend no AI reader now (section 5).

**What you would see.** You attach the Word file. The app says "TPWD's
plan form (07/08): 41 answers found" and opens **Read from your plan**:
the property's details, the seven activities, the practices ticked and
the target species, each with the words as written and where they are on
the form. You untick what is wrong and tap "Use these". The wizard then
runs as today with those fields filled and marked "From your plan"; you
still pass every step and save at Review. Typing it all in works as now.

**What it can't fill.** The form has no blank for wildlife acres, how
often a practice is done or where, and only 15 of its 58 practice items
have a blank for an amount. Those are asked, with any "Additional
Information" sentence shown beside the question. The app never takes a
number out of a sentence: a blank is better than a wrong target.

## 2. What was tested (about an hour; public and invented data only)

TPWD's blank PWD-885 was fetched with `tool/forms/fetch_forms.py`.
LibreOffice 24.2, standing in for Word, filled it with 42 invented answers
(21 ticks, 21 texts) and saved `.doc`, `.docx` and PDF. RapidOCR stands in
for ML Kit. Scripts are in the session's scratch folder (`plan-reading/`).

| State of the form | How it reads | Measured | Ticks |
| --- | --- | --- | --- |
| A PDF with fillable fields (IMP-6) | It doesn't exist | TPWD's PDF has no form fields and no annotations (also `reports.md` section 11) | n/a |
| Typed into TPWD's Word file, `.doc` | Each field's own text, by its number, with `tool/forms/word_doc.py` | 42 of 42 exact; 0 of 514 empty fields read as filled; the blank form reads as empty. Coordinator: 41 of 41 on a copy filled in Word, longest answer 1,629 characters | Exact |
| The same, saved as `.docx` | The same fields in the XML (`w:fldChar`) | 42 of 42 exact, 0 false. Word's own `.docx` not tested | Exact |
| The same, saved as PDF | PDFium's text (already in the app, `core/platform/pdf_pages.dart`), lined up on the form's wording | First try: 34 of 42 exact, 8 left unsure, 0 wrong without a flag. On TPWD's own blank PDF, 5 of 512 empty fields read as filled, where a label wraps. Word's PDF not tested | The X is a text character before its label |
| Printed, then a clean scan (synthetic: answers drawn on TPWD's page image, 200 dpi) | OCR for words; ink inside each box for ticks | Typed values: 7 of 8. Boxes: 9 ticked against 29 empty, ink 0.19 to 0.31 against 0.00 | Separated, typed X and simulated pen ticks alike |
| A phone photo at an angle (synthetic: warped, shaded, blurred, JPEG, about 150 dpi) | The same, after lining the page up on the form's printed lines | Typed values: 4 of 8 exact; the other 4 had the right letters with spaces lost. Boxes: ink 0.31 to 0.42 against 0.00 | Separated |
| Handwritten answers | UNKNOWN | Not tested. ML Kit's pages don't mention handwriting (READ) | Pen ticks: as above, simulated only |

- **The boxes are text fields:** 556 `FORMTEXT` fields (312 boxes, 204
  blanks, 40 hidden help fields) and no `FORMCHECKBOX`. A tick is a
  character typed into a bordered field, printed *before* its label.
- **The form is protected** (`documentProtection edit="forms"`): Word lets
  a person type only in the fields unless protection is turned off.
- **The edition is old and stable:** TPWD's PDF is dated 2008-07-24 and
  prints "(07/08)"; the coordinator's 2018 copy has today's 556 fields.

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
   draft would make a misread value look typed, and each later reader
   would change the wizard again. *Change:* one type and one screen after
   Attach (6.2). Now: part of release 1. Later: every step, per reader.
2. **The form must be data, as the PWD-888 is.** `pwd_888.json` ties each
   field to its number in the Word file (`wordField`) and each item to
   catalog practices (`catalogKeys`), and the PWD-885's Part VIII is that
   form's Part IV row for row (`reports.md` section 11). A `pwd_885.json`
   costs a script; field numbers in Dart make an edition a code release.
3. **A field is found by its number, checked against the wording around
   it.** "The words before the field" puts each tick on the neighboring
   box. The file's shape is also the edition check (6.4).
4. **A new parser of untrusted files** takes the rules PDFs have
   (`pdf_pages.dart:96`): never throws, offsets checked, IMP-1's limits,
   a cap on unzipped XML, an isolate (`core/report/render_isolate.dart`).
5. **Two requirements describe what doesn't exist:** IMP-6's fillable
   PDF, and IMP-5's keywords (no practice in `practices.json` has any).

## 5. The readers compared

| Reader | What the landowner gets | Accuracy | Offline | Privacy | Cost and upkeep | What must be true first |
| --- | --- | --- | --- | --- | --- | --- |
| The form's own text: Word fields, then PDF text, by the form map | A checked draft of section 3's rows | Exact for Word files; PDF text needs positions (section 2) | Yes | Nothing leaves the phone | No package. A new edition is a data file | The plan is on TPWD's form and was typed |
| ML Kit OCR, plus ink in boxes (`google_mlkit_text_recognition`, approved; published by flutter-ml.dev, not Google; 1.0.3 of 2026-11-13) | The same draft from a scan or photo, more left unsure | Words with positions and confidence (READ). Handwriting UNKNOWN | Yes with the bundled model, about 4 MB per architecture (READ) | On the phone | APK size; a threshold to tune | A phone test passes (Q301) |
| Gemini Nano on the phone | At most: a number or months offered from one sentence | UNKNOWN | Yes | On the phone | Kotlin only, a fixed list of flagship phones, about 4,000 tokens, foreground (READ); no Flutter support stated | A reason to read sentences; a Kotlin channel |
| Gemini through Firebase AI Logic | A draft from any plan, free text too | UNKNOWN for these forms and for handwriting | No (NFR-2 allows it) | Free tier: content used to improve products, human review (SNIPPET). Paid: not used | No server. App Check is enforced, so a build with no attestation gets 403 (SNIPPET); the app is sideloaded today and the setup for that is UNKNOWN. Price UNKNOWN | Paid tier, App Check working for our builds, a privacy text, config kept out of the repository |
| Gemini with the user's sign-in, or their pasted key | The same | The same | No | Sign-in: use counts against our project (SNIPPET). Pasted free key: Google's free-tier terms, as above | No official way to spend a user's Gemini allowance; a per-user scope exists but apps wait for approval (REPORTED). A further scope is also a further item on Google's consent screen beside `drive.file` (`sync.md`) | Google opening that scope to apps like this one: UNKNOWN |
| Our server holding the key (IMP-9) | The same | The same | No | Paid terms; our server sees every plan | A server, a bill, limits per account, an operator | A reason the cheaper readers can't meet |

## 6. The design

### 6.1 What the person sees

1. **Attach** as today. With a Word file attached the step says "TPWD's
   plan form (07/08): 41 answers found. Review them", or "This Word file
   isn't a TPWD form the app knows. You can still type the plan in."
2. **Read from your plan** lists every value found, grouped as the
   wizard's steps are: the field, the value, the words as written, a tick
   and where from (the form's part, item and label, since a `.doc` has no
   pages until Word lays it out; a PDF or photo reader gives the page).
   Exact values that pass the field's own validation start ticked; the
   rest start unticked with why ("Total Acreage says 'about 200'").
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
  /// Never throws. Reads only [files]; notes say what it skipped.
  Future<PlanReading> read(List<PlanSourceFile> files);
}
// PlanReading: reader and version, form and edition (or none), values, notes.
// ReadValue: target (a wizard field or practice), value (parsed by that
//   field's validator), asWritten, source (document, part/item/label, page
//   if any), certainty: exact | read | suggested.
```

The wizard knows only `PlanReading`. "Word fields" is the first reader;
"PDF text", "OCR" and any AI reader are further ones, and a later one
never replaces an exact value. A reading is worked out again from the
attached file when needed and is not stored, so **there is no schema
change** (v9 and v10 stay free) and nothing new for backup or sync.

### 6.3 Accuracy we can defend

- **Measured per reader on a kept set** of invented filled forms: answers
  read exactly, left blank, and read wrong. The first two may trade;
  **wrong must be zero** for a reader's values to start ticked.
- **A tick** is X, x, a check mark, Y or Yes; other text in a box is
  shown as written and left unticked. **Numbers** come only from a blank
  holding a number and at most its unit ("40 acres", "1,250"); "about
  40", "40-60" and every sentence are shown, not parsed. **Names** must
  match one list entry exactly.
- **OCR and AI values** are never "exact": they start unticked unless a
  measured threshold says otherwise, and each shows its certainty.

### 6.4 Typed outside the fields, and other editions

Before reading, the reader compares the file with the form map: 556
fields and the wording between them. Where a part doesn't match (fields
deleted, another edition, a district's own form), nothing is read from it
and the screen says which. Text outside any field is listed under its
part as "Also written here", attached to no field; the PDF-text reader
(release 2) will place such text by position.

## 7. Last year's report, and consultant-written plans

**A PWD-888 from an earlier year** is read by the same reader: the same
kind of Word file (476 `FORMTEXT` fields), which `pwd_888.json` already
maps. It can offer the owner, account number, county, activities and
practices ticked. It can't give acres, ecoregion, species, plan years or
targets: it says what was done, not what was planned, so its amounts show
as "last year you reported", never as targets. Nearly free (S14-7).

**Consultant-written plans** are free text. For a typed PDF, PDFium gives
the text with no OCR, and the app could offer catalog practices whose
names appear, with the page (IMP-5): a pick list, no acres or timing.
Name matching must never run on a TPWD form: 18 of the 51 catalog names
are in its *blank* wording. Reading such plans properly needs AI.

## 8. Decisions to record

| ID | Context | Decision | Consequences |
| --- | --- | --- | --- |
| D94 | A misread target gives wrong progress | A reading is a suggestion. It reaches the draft only when the person has seen it and tapped "Use these", through the steps' own saves and validations. Typing stays available everywhere | Readers can't write to the database. NFR-15 holds unchanged |
| D95 | Better readers will come | One seam, `PlanReader` returning `PlanReading`; every value has a source and a certainty. A reading is recomputed, never stored | No schema change. A new reader touches no wizard code |
| D96 | A blank is better than a wrong value | A value starts ticked only if exact and valid. Numbers only from a number-only blank; names only on an exact list match; nothing from a part whose shape doesn't match the form map | Fewer fields filled; none filled wrongly without a flag |
| D97 | TPWD's forms change by edition | A form the app reads is a data file (`assets/forms/pwd_885.json`: edition, shape check, each field's number, kind, label and target), sharing `catalogKeys` with `pwd_888.json` | A new edition is data and a measurement, as D49 |
| D98 | A plan holds personal details | A plan's content leaves the phone only by the person's own action for that plan, with the destination named, and never to a service that may train on it or have people read it | Rules out free AI tiers. Any AI reader needs the owner's decision first |

## 9. Releases and stories

All after v0.9.0. Release 1 has no schema change and no new package.

**Release 1, "reads TPWD's Word file"** (about one sprint; called Sprint
14 here, to be renumbered if nest boxes or sync take that number):

| Story | Size | What |
| --- | --- | --- |
| S14-1 The PWD-885 as data | M | `pwd_885.json` from the Word file by a hand-run script in `tool/forms/` (Part VIII from `pwd_888.json`'s Part IV; Parts I to VII by hand, about 100 fields). A test pins 556 fields and each field's kind and label |
| S14-2 Word fields from a `.doc` | M | Pure Dart, about 300 lines: compound file, piece table, field results. Finding 4's rules. Tests on a small `.doc` of our own; TPWD's file is checked by hand, by hash (O61) |
| S14-3 The same from a `.docx` | S | `archive` (already used) and a narrow scan for `w:fldChar` and `w:t`; no XML package |
| S14-4 From answers to proposals | M | A pure function in `core/domain/plan_reading/`: section 3's rows and 6.3's rules, with the shape check of 6.4 |
| S14-5 "Read from your plan" and "Use these" | L | 6.1, with "From your plan" marks and the form's sentences beside a practice's fields |
| S14-6 Property details offered | S | Section 3's last row |
| S14-7 A PWD-888 as a starting point (optional) | S | Section 7 |

Acceptance: the invented filled form reads 42 of 42 with nothing wrong;
TPWD's blank reads as empty; a file that isn't the form changes nothing;
with no Word file attached every screen is as in v0.9.0.

**Release 2, "the form as a PDF":** a spike (S: the form with invented
answers saved as PDF from Word itself), then the reader (L) on PDFium's
character positions. **Release 3, "scans and photos":** only after Q301's
phone test; ML Kit words and ink in boxes (L). **No AI reader is
scheduled.**

**For the analyst.** IMP-6 becomes: "If the plan is on TPWD's form (PWD
885-W7000) as its Word file, the app reads the filled-in fields and
offers them as a draft to check; later, the same from its PDF." IMP-5
adds "needs keywords in the catalog; never applied to a TPWD form". IMP-8
adds D98's condition.

## 10. Questions for the owner

| ID | Question | Recommendation |
| --- | --- | --- |
| Q300 | Build release 1 (the Word file, no OCR, no AI) after v0.9.0, with D94 to D98? | Yes. It is exact, offline and private, and needs no schema change |
| Q301 | Will you run the phone test that decides OCR: print the blank form, fill one copy by hand and type one, with invented answers, and photograph both? | Yes, but only once release 1 is out and only if people ask to read paper plans |
| Q302 | AI reading: wait, or pay? | Wait. Sign-in doesn't shift the cost to the user, and the free routes let Google use a plan's personal details to improve its products. Revisit when a consultant's free-text plan must be read; then Firebase AI Logic on the paid tier is the first candidate |
| Q303 | Offer a prior year's PWD-888 as a starting point in release 1 (S14-7)? | Yes, as the optional last story, labeled as a report and with no targets |

## 11. Not verified

- Word's own `.docx` and PDF (LibreOffice made mine); a password on the
  form's protection; a form filled in Word on a phone or in Google Docs,
  which may drop the fields (6.4 would refuse it safely); other editions
  of the PWD-885 and districts' own forms.
- ML Kit, real handwriting and a real photo: my pages were synthetic, the
  OCR a stand-in, and only 38 boxes on two pages were measured.
- Every UNKNOWN in section 5: the per-user Gemini scope and its
  verification, prices, App Check for a sideloaded build, PDF input from
  the Flutter Firebase package.
