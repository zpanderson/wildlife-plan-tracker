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
| S10-1 Schema v8: `entry_details`, its repository, its writes inside the entry's transaction (plain and census), delete and restore, the registry | M | §6.1, 6.10, 6.11 | Dev 1 | Todo |
| S10-2 The questions file, its parser and the pure functions over it | M | §5, 6.2 | Dev 2 | Todo |
| S10-3 The form worked out from details, with an entry's answer placing its work (S10-10) and amounts never added across practices | L | §4 F2, F3, F6; §5; 6.3 to 6.6 | Dev 2, after S10-1 and S10-2 | Todo |
| S10-4 Log work asks: the plain form, each census form, and Edit entry | L | §6.7, 6.10 | Dev 1, after S10-1 and S10-2 | Todo |
| S10-5 Details on the Entry screen | S | §6.9 | Dev 1 | Todo |
| S10-6 The review marks what is missing, "Add details" lists the entries to finish, and "Start from last year" stays while it would copy something | M | §4 F4, F5; 6.8 | Dev 2, after S10-3 | Todo |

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

## Out of scope (v0.8.1)

- S10-7, the "About …" row on Log work: until then the "Missing" marks lead to
  the setup lines on the review.
- S10-8, "Same as last time?".
- S10-9, details in Work by activity and the CSV.
- A typed count word for hand-entered practices, nest boxes, sync.

## Handoffs

## Open questions

None.
