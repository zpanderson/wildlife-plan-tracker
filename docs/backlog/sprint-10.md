# Sprint 10: Log work asks for what the report needs (v0.8.0)

Source: O89 and O90 in `docs/design/decisions.md`; the design is
`docs/design/log-details.md` ("§" is its section; D84 to D88). Section 5 is
the table of what every practice is asked.

**How a story is done.** Its acceptance in §9, as amended below, has a passing
test named after it (T1). Read only the sections your story cites. Texts are
§6.7's and §6.8's, in the app's plain words. The handoff is at most 8 lines.
Focused tests only (UTC, plus Chicago and Sydney for anything that reads or
prints a date); CI runs the full suite.

**What O90 changes in §9.** S10-10 is in this release, so nothing is staged:
- `work_details.json` version 1 holds all 91 per-job questions of §5, with
  `riparian`, `forage`, `nongame` and `predator.species`;
- form file version 3 has every rule of §5, `placeBy` (§6.5) included, and all
  205 fields a job fills lose `carry`. There is no version 4.

## Stories

| Story | Size | Reads | Who | Status |
| --- | --- | --- | --- | --- |
| S10-1 Schema v8: `entry_details`, its repository, its writes inside the entry's transaction (plain and census), delete and restore, the registry | M | §6.1, 6.10, 6.11 | Dev 1 | Ready for QA |
| S10-2 The questions file, its parser and the pure functions over it | M | §5, 6.2 | Dev 2 | Ready for QA |
| S10-3 The form worked out from details, with an entry's answer placing its work (S10-10) and amounts never added across practices | L | §4 F2, F3, F6; §5; 6.3 to 6.6 | Dev 2, after S10-1 and S10-2 | Ready for QA |
| S10-4 Log work asks: the plain form, each census form, and Edit entry | L | §6.7, 6.10 | Dev 1, after S10-1 and S10-2 | Ready for QA |
| S10-5 Details on the Entry screen | S | §6.9 | Dev 1 | Ready for QA |
| S10-6 The review marks what is missing, "Add details" lists the entries to finish, and "Start from last year" stays while it would copy something | M | §4 F4, F5; 6.8 | Dev 2, after S10-3 | Ready for QA |

**The seam between the two developers.** An entry's details are a
`Map<String, String>` from detail key (`food_plot.crops`) to stored value
(§6.1's formats), null answers left out. S10-1 gives
`EntryDetailRepository.watchForEntry(entryId)` and `forEntries(entryIds)`
(a map by entry id). S10-2 gives, in `core/domain/details/`, the set for a
catalog key, which questions show for given answers, reading and writing a
stored value by kind, and an answer's text for display. Neither story imports
the other.

**The owner's case, end to end (S10-6's manual check, and QA's first probe).**
2 acres of warm-season and 2 acres of cool-season food plots, logged without
details as v0.7.3 leaves them. The review marks both crop lines, "Fenced" and
"Irrigated". "Add details" leads to both entries. Once answered, the built PDF
prints §6.6's "After" column, with "Size: 2".

## What replaces Sprint 6's criteria (O89, O90)

Sprint 6's file stays as it was accepted. From v0.8.0, these win:

| Criterion | Now |
| --- | --- |
| S06-6 AC7, amounts over several practices | Never added across practices. Two practices on one amount line print "10 acres; 5 acres"; "Size:" is the larger season's acres until one is typed (§6.6) |
| S06-6 AC2 and its texts, the summary | One sentence per practice with work, then "See Work by activity." once (§6.3) |
| S06-6 AC6, a practice that fits several items | An entry's own answer places it; `item_for` places the rest (§6.5) |
| S06-6 AC8, the advice | One more line, with "Add details": the count of missing lines, or, when none is missing, a quiet note of the entries that could say more (§6.8) |
| S06-8 AC2, "Missing" | Also in Part IV, on an empty line of work that was logged (§6.8) |
| S06-9 AC4, "Start from last year" | Offered while it would copy at least one line, whatever the year already holds (§4 F5). Lines a job fills don't copy (§4 F6) |

## Out of scope (v0.8.1)

- S10-7, the "About …" row on Log work: until then the "Missing" marks lead to
  the setup lines on the review.
- S10-8, "Same as last time?".
- S10-9, details in Work by activity and the CSV.
- A typed count word for hand-entered practices, nest boxes, sync.

## Handoffs

**S10-2** (Dev 2). `assets/catalog/work_details.json` version 1: 38 sets, 91 questions, 48 `yearFirst` lines.
`core/catalog/work_details_file.dart` parses it, `workDetailsProvider` loads it, and `core/domain/details/`
holds the model (`work_details.dart`), one stored value (`detail_values.dart`) and an entry's answers (`entry_answers.dart`).
Verify: `flutter test test/core/catalog/work_details_*_test.dart test/core/domain/details test/core/catalog/data_file_format_test.dart`.
Keys are pinned in `test/support/forms/work_details_keys_v1.txt`; they match §5's table (checked by script).
Decided: set keys and `about` words for the sets asked only year lines, and labels where §5 has none or two alike
("Gap width, folded-up bottom" and "Gap width, replaced sections"). A save keeps a hidden answer when a newer option may reveal it.
Nothing calls this yet: S10-3 and S10-4 do. §5's fields against the form's rules are S10-3's cross-file test.

**S10-3** (Dev 2). The form's job lines are filled from what each entry says (`detail_fill_rules.dart`, `form_values.dart`;
`pwd_888.json` version 3: 205 lines with rules and no `carry`, 14 `placeBy`), and an entry's answer places its work (D87).
Amounts are never added across practices; "Size" is the largest. The year's answer still wins; without details the form prints as in v0.7.3 but for those sums.
Wiring: `readInputs` reads `EntryDetailRepository.forEntries`; the review and the build are both given `workDetailsProvider`'s file; `entryDetails` is in `reportTables`.
Verify: `form_details_test`, `detail_fill_rules_test`, `form_sources_test`, and `report_providers_test` ("S10-3").
Decided (accepted): two practices on one amount line print "10 acres; 5 acres"; a done mark asks for no place once every entry said where.

**S10-6** (Dev 2). `core/domain/report/missing_details.dart` finds the missing lines and the entries to finish; the review shows "Missing" in Part IV
and "Add details" under the advice, which opens the new page "Missing details" (`missing_details_screen.dart`; its rows open Edit entry and the item's editor). Nothing stops a build.
"Start from last year" shows while a copy would fill a field (`ReportService.yearToStartFrom`); its line has new words, and `yearHasAnswers` and its test are gone.
Verify: `missing_details_test`, `missing_details_screen_test`, and `report_providers_test` ("S10-6": the owner's food plots, read back from the built PDF).
Decided: a question's boxes count as one line; "Method of control:" is marked though the work is placed under another item; a done mark with no entry marks nothing;
a line a person typed or blanked on the review is settled, so its question isn't asked for again. Once one entry fills a line its mark goes, though another entry may still be unanswered.
Then the advice becomes a note, "1 entry could say more about the work.", with the same "Add details" (coordinator, 2026-12-22, O89); it stays for work with no answer to give.
For QA: answering on Edit entry itself (S10-4's questions) by tapping through; the tests save through the repository. For the analyst: S06-6 AC8, S06-8 AC2 and S06-9 AC4 change as design section 9 says.

### S10-1 (Dev 1, 2026-12-22)

- **Built.** Schema 8: `entry_details`, its indexes (`entry_details_entry`, `entry_details_property`), `from7To8`, `entryDetailId`, the registry entry, and `core/domain/details/detail_values.dart` (each kind's one written form and 6.10's checks).
- **Writing.** `EntryService.add` and `update`, and `CensusService.add`, `start` and `update`, take `detailChanges: DetailChanges(opened, now, kinds)`. A key absent from `now` is left as stored; null or blank clears. Delete and restore take the details along.
- **Reading.** `entryDetailRepositoryProvider`: `watchForEntry(id)` and `forEntries(ids)` (an empty map for an entry with none). Values come as stored, unreadable ones too.
- **Assumed.** `kinds` is passed beside the map, because 6.10's checks need each question's kind and the seam's map has none; a changed answer with no kind is refused. Numbers lose needless zeros (`2.50` is stored `2.5`). The row class is `EntryDetailRow`, as `EntryDetail` was taken.
- **For S10-3.** Add `db.entryDetails` to `reportTables` (`report_providers.dart`), or the review won't refresh when an answer changes.
- **Verify.** `migration_v7_to_v8_test.dart` (a v7 file with entries; stopped at each statement; a v0.7.3 backup restored), `entry_detail_repository_test.dart`, `detail_values_test.dart`. 1,381 focused tests pass in UTC, with every schema-version pin moved to 8; the full suite was not run.

### S10-4 (Dev 1, 2026-12-22)

- **Built.** `features/log/detail_questions.dart`: the answers' controller, the questions' view and the checklist sheet. `entry_form_screen.dart` puts them on the plain form and Edit entry; census parts get a `details` slot, and folded questions lead their "More details".
- **Layout.** A question's words are above its control, not in the field's border, where large text would cut them. A checklist tap counts at once; "Done" only closes the sheet.
- **A changed practice.** The form has no practice picker, so an entry's questions change only when the plan's practice gets another catalog key. Answers to the old questions are then not asked, written or cleared, and still show on the Entry screen.
- **Assumed.** Text typed in a question that is hidden again doesn't make Back ask, since Save wouldn't keep it. If the questions file can't be read, the form opens without questions.
- **Cleanup.** `core/domain/details/detail_values.dart` is now the one definition of stored values; it gained `storedDetailValue` and `mergeDetailChoices`, and nothing it had changed.
- **Note.** No census practice that opens its own form (spotlight, incidental, harvest) has questions in version 1, so the census tests use a test set. Aerial and other counts are asked on the plain form.
- **Verify.** `detail_questions_test.dart`, and the guard's "A job question's checklist" row.

### S10-5 (Dev 1, 2026-12-22)

- **Built.** `entry_screen.dart`: "Details" under Notes, each answered question with its answer in the file's order, then "1 answer from a newer version of the app" (or "2 answers …"); nothing for an entry with none.
- **Assumed.** A list with one unknown option shows the options it knows and counts in that line. A hidden answer isn't shown.
- **Verify.** The S10-5 group in `entry_screen_test.dart`.

## Open questions

None.
