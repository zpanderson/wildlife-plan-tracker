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
| S08-1 Theme tokens: spacing, type, color roles, status colors, amber advice; white outlined cards in light mode | M | 3.1 to 3.3, H6, change 8, Q286, Q288 | Dev 1 | Ready for QA |
| S08-2 Shared components: section card, list row, bottom action bar with Save, advice banner, "More details" (remembered per phone) | M | 3.4, L1, Q289 | Dev 1 | Ready for QA |
| S08-3 The tally reads its own theme; Finish and Species in the bottom row; larger labels; stays dark | S | C1, C3, C4, Q287 | Dev 1 | Ready for QA |
| S08-4 Log work form: essentials first, the rest under "More details" | M | L2, L4, L7, Q289 | Dev 1, after S08-2 | Todo |
| S08-5 Count form: start first, rules and weather folded | M | C2, C5, C7 | Dev 1, after S08-2 | Todo |
| S08-6 Sources are a short link | S | H3, E2 (part), A2 (part), change 3 | Dev 2 | Todo |
| S08-7 Destructive buttons look destructive | S | E3, I3 | Dev 2 | Todo |
| S08-8 Plain words (labels and messages only) | S | L6, R4, A5, I1, P1, H7 | Dev 2 | Todo |
| S08-9 Units say what is counted ("12 of 12 boxes", else "done"), including the report PDF's "1 each" | S to M | U1, L3, Q280, Q283 | Dev 2 | Todo |
| S08-10 Home: each practice once, grouped by activity, due this month first, every row logs work; the list clears Log work; the year control hides with one year | M | H1, H2, H4, H5, H6, H8, Q284 | Dev 2, after S08-1 and S08-2 | Todo |
| S08-11 Report screen: Build PDF pinned, parts collapsed, one mismatch card | L | A1 to A4 | Dev 2, after S08-2 | Todo |
| S08-12 Map: + and − off by default, a switch in the layers sheet | S | Q285 | Dev 2 | Todo |


**Handoffs (Developer 1, 2026-12-21).** Shots: before `/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/ux-before-1/`, after `.../scratchpad/ux-after-1/` (harness, both themes).

- **S08-1:** `core/app/app_theme.dart`: `AppSpace` (4 to 32, named gaps, 48 and 56 dp), type roles as `ThemeData` getters (`sectionText`, `rowTitleText`, `secondaryText`, ...; bodySmall, labelMedium, labelSmall raised to 14 sp), `AppStatusColors` (done dark green, progress outline, advice amber, problem red), the scheme's tertiary roles replaced by the amber (cyan gone), white outlined cards in light mode. Error-level advice is amber with its own icon; caution advice shows a filled "i" (`adviceCautionIcon`) instead of the triangle; `StatusPill` done is filled with a check, progress outlined. Contrast pinned in `test/core/app/app_theme_test.dart` (done 7.9 and 5.1, advice 9.7 and 8.3, amber text 6.2 and 10.1 to 1). Tests that named `Icons.warning_amber`, the red coverage box or the exact seed scheme were updated with dated comments.
- **S08-2:** `core/widgets/`: `SectionCard`, `ListRow`, `BottomActionBar` (give it to `Scaffold.bottomNavigationBar`; it rides above the keyboard, snack bars show above it), `AdviceBanner.line` and `.card` (a `source` widget slot for S08-6), `MoreDetails` and `RememberedMoreDetails` (local setting `moreDetails.<form>` via `MoreDetailsStore`, kept by a restore). Save moved to the bar on all seven forms (log work, chore, feature, visible acres, property, practice, report answers); the census "More details" and the reminders' notifications-off card use the shared widgets. The shell's tabs take no tap while a screen above opens or closes (`app.dart`), so a second tap on Save can't switch the tab (`add_point_test` S03-9 AC6 pins it). About 95 test files changed: Save found as a `FilledButton`, the room above the keyboard now ends at the bar, and a few scroll steps for the taller 14 sp lines; each with a dated comment, no assertion dropped. Tests: `test/core/widgets/shared_components_test.dart`.
- **S08-3:** the body reads `tallyTheme` through a Builder and its dialogs are wrapped in it (C1: top line 12.4 to 1 on black in a light phone, was 2.3); tally text is full white; labels 22 sp, numbers 48 sp (C4); "+ Species" and a wider "Finish" are outlined in the bottom row, and other species' chips sit above the tiles (C3). The tiles are not taller: S07-9 AC8 (D47) pins them to the lower two thirds, so the bottom row took the old chip row's place. Tests: the `S08-3` group in `tally_screen_test.dart`.

Batch 3 of the review waits for the next UX pass.
