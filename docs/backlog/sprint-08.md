# Sprint 8: usability and looks (v0.7.2)

Source: `docs/design/ux-review.md` (UX review of v0.7.1), O86 and O87 in
`docs/design/decisions.md`. Batches 1 and 2 of the review's section 4, as
one release. New features pause (O86). Nothing stored changes in this
sprint: no schema change, no stored word changes (D6).

**How a story is done (lean, set by the main session on 2026-12-21 at the
owner's request for fewer tokens on process).** Each story lists the
review's finding ids it covers. It is done when each finding is fixed as
the review describes it (or as O87 decides), with a widget test where the
behavior can be pinned, and with before and after screenshots from
`app/test/screenshots/screens_test.dart` (run with `UX_SHOTS_DIR`) named in
a handoff of 8 lines at most. QA checks each finding against the
screenshots and tests in one lean round.

## Stories

Developer 1 builds the foundation first; Developer 2 starts with the text
stories, which need no shared component, then takes the screens once the
foundation is merged.

| Story | Size | Covers (ux-review.md) | Who | Status |
| --- | --- | --- | --- | --- |
| S08-1 Theme tokens: spacing, type, color roles, status colors, amber advice; white outlined cards in light mode | M | 3.1 to 3.3, H6, change 8, Q286, Q288 | Dev 1 | Todo |
| S08-2 Shared components: section card, list row, bottom action bar with Save, advice banner, "More details" (remembered per phone) | M | 3.4, L1, Q289 | Dev 1 | Todo |
| S08-3 The tally reads its own theme; Finish and Species in the bottom row; larger labels; stays dark | S | C1, C3, C4, Q287 | Dev 1 | Todo |
| S08-4 Log work form: essentials first, the rest under "More details" | M | L2, L4, L7, Q289 | Dev 1, after S08-2 | Todo |
| S08-5 Count form: start first, rules and weather folded | M | C2, C5, C7 | Dev 1, after S08-2 | Todo |
| S08-6 Sources are a short link | S | H3, E2 (part), A2 (part), change 3 | Dev 2 | Todo |
| S08-7 Destructive buttons look destructive | S | E3, I3 | Dev 2 | Todo |
| S08-8 Plain words (labels and messages only) | S | L6, R4, A5, I1, P1, H7 | Dev 2 | Todo |
| S08-9 Units say what is counted ("12 of 12 boxes", else "done"), including the report PDF's "1 each" | S to M | U1, L3, Q280, Q283 | Dev 2 | Todo |
| S08-10 Home: each practice once, grouped by activity, due this month first, every row logs work; the list clears Log work; the year control hides with one year | M | H1, H2, H4, H5, H6, H8, Q284 | Dev 2, after S08-1 and S08-2 | Todo |
| S08-11 Report screen: Build PDF pinned, parts collapsed, one mismatch card | L | A1 to A4 | Dev 2, after S08-2 | Todo |
| S08-12 Map: + and − off by default, a switch in the layers sheet | S | Q285 | Dev 2 | Todo |

Batch 3 of the review waits for the next UX pass.
