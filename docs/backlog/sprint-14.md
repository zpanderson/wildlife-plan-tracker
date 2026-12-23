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
| S14-1 TPWD's plan form (PWD-885) as data | L | §6.3; D97, D99 | Dev 5 | none | Ready for QA |
| S14-2 Word fields from `.doc` and `.docx` | M | §4 finding 4, 6.4 | Dev 6 | none | Ready for QA |
| S14-3 From answers to proposals | M | §3, 6.2, 6.4; D94 to D96 | Dev 5 | S14-1 | Ready for QA |
| S14-4 The card, the file lines, "Read from your plan" and "Use these" | L | §2, 6.1, texts below | Dev 7 | S14-3 | Ready for QA |
| S14-5 Test pages drawn from the data file | M | §6.7 | Dev 6 | S14-1 | Todo |
| S14-6 PDF text by place | L | §6.5; D100 | Dev 6 | S14-3, S14-5 | Todo |
| S14-7 Page pictures and the text recognizer | M | §6.6, 6.7; D98, O96 | Dev 6 | none (its notice is S14-4's) | Todo |
| S14-8 Reading a scan | L | §6.6; D101 | Dev 6 | S14-6, S14-7 | Todo |
| S14-9 What works, from the measurements | S | §2, 6.8 | Main session | all | Todo |

S14-1 to S14-4 are the Word path and can ship alone. If S14-8 misses its bar,
S14-7 and S14-8 stay out (§6.8).

## Texts (O95: "be clear to the user what the import is useful for and which formats actually work well")

**The card on the Attach step**, above the buttons. Always in view: **What the
app can read**, "If your plan is on TPWD's form (PWD 885), the app can read it
and fill in a draft for you to check." Opened, it adds:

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
| Scan or photo of a typed form | Basic. Every answer starts unchecked, for you to confirm. |
| Handwriting | Not tested. Plan to type it in. |
| Any other plan | Kept with your plan but not read. You type it in. |

Under the scan line: "Reading happens on your phone. It uses Google's text
recognition, which sends Google usage statistics but never your plan." About
says the same.

**Under each file:** "TPWD's plan form: 41 answers found" with **Review them**; "A
scan" with **Read this scan**; "Page 3 is too unclear to read. Retake it flat, in
good light, filling the frame."; "This isn't TPWD's plan form, so the app can't
read it. It's kept with your plan."; "This file couldn't be read. It may be
damaged or need a password. It's kept with your plan." None of them stops Next.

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

**S14-3** (Dev 5). `readPlan(form, answers, lists:, today:)` in `core/domain/plan_reading/plan_proposals.dart` gives a `PlanReading` (`plan_reading.dart`); `PlanAnswers.word(WordFieldsRead)` takes S14-2's fields. The seam is `core/reading/plan_reader.dart`.
- `plan_shape.dart` finds each part by its own wording. A test deletes each of the 556 fields in turn: only its part goes unread, and no other answer moves.
- By hand: TPWD's blank gives nothing, the PWD-888's Word file is another form, and the example copy gives what was typed.
- Different from §6.2: a `PlanReader` reads one file, not a list, because the Attach step has a line per file.
- Changed in S14-1's data: "Miscellaneous Counts" is the camera survey only when "Remote detection (i.e., cameras)" is ticked; otherwise it starts unticked.
- Assumed: one year fills start and end; the company fills "Prepared by"; practices of an activity not ticked in Part V start unticked; "3 acres" in a blank that prints no unit still starts unticked.
- Verify: `flutter test test/core/domain/plan_reading test/core/catalog`. Focused tests only. `word_fields.dart` is S14-2's, copied as it is.
- Not done: no provider and no reader wired up; that is S14-4.

**S14-4** (Dev 7). `reading_card.dart` and `plan_reading_screen.dart` in `features/import/`; rules in `core/domain/plan_reading/plan_offers.dart`, texts in `plan_reading_texts.dart`; the save in `core/data/plan_reading_service.dart` (one transaction, through the existing saves).
- A new reader joins `planReadersProvider` (`core/app/plan_reading_providers.dart`). Until then the card's PDF and scan rows say "Can't be read yet. Kept with your plan, and you type it in."; with a reader, the texts above show. No Google notice yet (D98).
- What is entered wins: a value starts ticked only where nothing is entered; a difference is shown unticked. New practices start ticked only in a draft with none. A plan's owner of another name is added by a tick, never swapped in.
- Practices under an activity that isn't chosen ask "Add this activity too?" first, and the save refuses them without it. "Use these" opens the Property step, as the form gives no wildlife acres. `PropertyStepValues.startYear` can now be null, for a plan with no year; the step still requires it.
- About credits the PWD-885 after the PWD-888 (Q304).
- Changed tests: the four About tests that list or measure its rows (one more row and link); two plan-files helpers use a taller screen, as each file has a line now. `TestApp` reads the plan form from disk; `test/support/plan_word_files.dart` makes filled forms.
- Verify: `flutter test test/features/import/plan_reading_test.dart test/core/domain/plan_reading test/core/reading test/core/data/plan_reading_service_test.dart`. Focused tests only, no full run; not tried on a phone or with a file saved by Word itself (Q305).
