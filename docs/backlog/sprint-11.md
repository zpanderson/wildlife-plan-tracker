# Sprint 11: the rest of Log work's details (v0.8.1)

Source: O89, O90 and the owner's "Build" (2026-12-23); the design is
`docs/design/log-details.md` ("§" is its section). These are its S10-7, S10-8
and S10-9. No schema change, and no stored name, form file or questions file
key changes (D6).

**How a story is done.** As in Sprint 10: the acceptance below has a passing
test named after its story (T1); read only the sections cited; the handoff is
at most 8 lines; focused tests only (UTC, plus Chicago and Sydney for anything
that reads or prints a date). CI runs the full suite.

## Stories

| Story | Size | Reads | Who | Status |
| --- | --- | --- | --- | --- |
| S11-1 "About your …" on Log work (S10-7) | M | §6.7 | Dev 1 | Todo |
| S11-2 "Same as last time?" (S10-8) | S | §6.7 | Dev 1 | Todo |
| S11-3 Details in Work by activity and the CSV (S10-9) | M | §6.9 | Dev 2 | Ready for QA |

### S11-1 "About your …" on Log work

1. A practice whose set has `yearFirst` lines shows one row under Photos, on
   the plain form, the census forms and Edit entry: "About your food plots in
   2026 · 1 of 3 answered". The year is the entry's, and follows its date.
   A practice without them shows no row. [widget]
2. It opens the item's editor for that year, with the `yearFirst` lines on top
   in the questions file's order and words, and the rest under "All of TPWD's
   lines". Opened from the review, the editor has the same order. [widget]
3. The editor saves on its own Save. The entry form under it keeps everything
   typed, and the row's count is right on return. [widget]
4. When the year has no answer for the item and an earlier year has, the
   editor offers "Use 2025's answers", for this item only. [widget]
5. The five practices asked nothing about a job (feeders, grazing, nest boxes,
   stand counts, water source checks) get the row too. [widget]

### S11-2 "Same as last time?"

1. "Last time" is the latest earlier entry of the same practice, by its date,
   that has an answer this build can read. Deleted entries don't count. [unit]
2. One line above the first question names its date and answers, with "Use
   these". It shows only while this entry has no answer, on Log work and on
   Edit entry. Nothing is ever filled in unasked. [widget]
3. "Use these" fills every question from that entry, opens "More details" when
   a folded one was filled, and counts as a change for the discard question.
   The amount, date and notes are never copied. [widget]

### S11-3 Details in Work by activity and the CSV

1. In the PDF's Work by activity, an entry with answers has a block of its own
   under its line: "What did you plant?: Milo, cowpeas." It is never a table
   cell, wraps, and crosses a page (D53). An entry with none prints as in
   v0.8.0. [unit]
2. The Entries CSV has one new last column, `Details`, with the same text;
   every earlier column keeps its place and words (D54). Quotes, commas and
   line breaks are escaped as in other columns. [unit]
3. The block and the column show what the Entry screen shows, from the same
   function: hidden answers left out, an unreadable one as its one line.
   [unit]

## Out of scope

A typed count word for hand-entered practices, nest boxes, sync.

## Handoffs

**S11-3** (2026-12-23). `EntryAnswers` in `core/domain/details/entry_answers.dart`
is the one source for the Entry screen (looks as before), the PDF and the CSV.
The report's block sits under the entry's line, above its notes; `Details` is
column 24. The census counts and harvest exports are unchanged. Wording: a label
that ends in "?" takes no colon ("What did you plant? Milo, cowpeas."), so it
differs from AC1's example, as the coordinator allowed; others do ("Herbicide:
Remedy."). Five S06-3 column pins now include `Details`. To verify: the `S11-3:`
tests in `entry_answers`, `entry_columns`, `csv_text`, `report_layout`, `pdf_report_sections`.

## Open questions

None.
