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
| S08-1 Theme tokens: spacing, type, color roles, status colors, amber advice; white outlined cards in light mode | M | 3.1 to 3.3, H6, change 8, Q286, Q288 | Dev 1 | Done |
| S08-2 Shared components: section card, list row, bottom action bar with Save, advice banner, "More details" (remembered per phone) | M | 3.4, L1, Q289 | Dev 1 | Done |
| S08-3 The tally reads its own theme; Finish and Species in the bottom row; larger labels; stays dark | S | C1, C3, C4, Q287 | Dev 1 | Done |
| S08-4 Log work form: essentials first, the rest under "More details" | M | L2, L4, L7, Q289 | Dev 1, after S08-2 | Done |
| S08-5 Count form: start first, rules and weather folded | M | C2, C5, C7 | Dev 1, after S08-2 | Done |
| S08-6 Sources are a short link | S | H3, E2 (part), A2 (part), change 3 | Dev 2 | Done |
| S08-7 Destructive buttons look destructive | S | E3, I3 | Dev 2 | Done |
| S08-8 Plain words (labels and messages only) | S | L6, R4, A5, I1, P1, H7 | Dev 2 | Done |
| S08-9 Units say what is counted ("12 of 12 boxes", else "done"), including the report PDF's "1 each" | S to M | U1, L3, Q280, Q283 | Dev 2 | Failed QA (D08-1) |
| S08-10 Home: each practice once, grouped by activity, due this month first, every row logs work; the list clears Log work; the year control hides with one year | M | H1, H2, H4, H5, H6, H8, Q284 | Dev 2, after S08-1 and S08-2 | Ready for QA |
| S08-11 Report screen: Build PDF pinned, parts collapsed, one mismatch card | L | A1 to A4 | Dev 2, after S08-2 | Ready for QA |
| S08-12 Map: + and − off by default, a switch in the layers sheet | S | Q285 | Dev 2 | Done |


**Handoffs (Developer 2, 2026-12-21; screenshots: `UX_SHOTS_DIR` run of `screens_test.dart`, after shots in the scratchpad `ux-after-2`).**

- **S08-6:** every source is one short "Source" link (`SourceLink` in `core/widgets/advice_view.dart`, also for the 3-of-7 card's `ReferenceLink`); its tooltip is the full citation, and a tap opens a sheet with the citation, the host and "Open source" (offline still reads the citation). Medium weight, not underlined. Tests: `advice_view_test` S08-6 group, `advice_sources_test` H3, `report_screen_test` change 3; old finders moved to `test/support/source_links.dart`. Shots: `01-home`, `14-log-count`, `22-entry-count-scrolled`, `60-report`. The 3-of-7 card's state label now wraps (half the row at most): with the shorter card it overflowed at 2x text.
- **S08-7:** `core/widgets/destructive.dart` (error color, text and outlined). On every delete, remove, discard, clear and replace dialog verb, and on Delete practice, Delete boundary, Delete measurement, Remove (feature, change, map point), the PDF row's Delete and Backup's "Restore from a backup" (I3; its two explanations are body size now). Tests: `destructive_test`, `built_reports_test` and `backup_screen_test` S08-7. Shots: `24-entry-delete-dialog`, `70-backup`. The tally's dialogs are untouched (Developer 1).
- **S08-8:** labels only, no stored word: "Who did it" (L6), "Work that isn't in the plan" (L6; row subtitle "Pick the activity it was for"), "Species you count" and "Other species" (R4), the long-answer note (A5, keeps the page count), import step 1 (I1; types stay in the picker's error), the plan's "40 acres a year" with the window and frequency only when they say something (P1), and no "Year-round" on Home's and the agenda's rows (H7). Pinned tests updated with dated comments. Shots: `01-home`, `12-log-form`, `30-plan`, `55-species`, `80-import-step-1`.
- **S08-9:** `CountWord` and `amountWord` (`core/domain/count_word.dart`); `practices.json` version 6 adds an optional `countWord` to the 21 `each` practices (bad or missing reads as absent; v5 kept as a test fixture). Home, the agenda, the plan, the entries, the form's suffix, the report's work lines (census entries now "1 count", from their record) and the form's per-practice amounts read "12 of 12 boxes", else "done". Not stored (D6). Reminders' text still reads "done" for `each` (the reminder sync has no catalog). Tests: `count_word_test`, `catalog_test` S08-9. Shots: `03-home-end` ("2 of 3 counts"; the demo's other practices are typed by hand, so they read "done"), `19-log-nest-boxes`, `20-entries`, `30-plan`.
- **S08-12:** "+" and "−" are off until "Zoom buttons" is turned on in "Map layers" (`map.zoomButtons` in `local_settings`, per phone, no schema change). The property map gets a "Map layers" app bar button whose sheet has only that switch (no county lines, O44); the overview's sheet has both. Map tests that measure the full button stack run with `TestApp(mapZoomButtons: true)`; the default is pinned in `zoom_buttons_test`. Shots: `40-map`.
- **S08-10:** Home has one practice list grouped by activity (`core/domain/home_practices.dart`): in today's year "Overdue" (with "Window ended …") and "Due now" chips, those first in their group and their groups first; year-round practices are never "Due now" (H7). "Scheduled in …" and "Overdue practices" are gone from Home (the agenda keeps them; "See all in agenda" heads the list). Every row opens Log work in the shown year, with a chevron (H2). The 3-of-7 card puts met activities first, bold with a filled check, others gray with "Started" for in progress (H4), and ends with a "2026 annual report" row; the menu has "Report" (H5). The list's foot clears Log work (H6); one year is plain text (H8). The S02-18 tests of the old sections were rewritten to the list (dated comments). Tests: `home_practices_test`, `dashboard_test` S08-10, `schedule_sections_test` S08-10. Shots: `01-home` to `04-home-year-menu`.
- **S08-11:** "Build PDF" and "Export CSV" are pinned in a `BottomActionBar` ("Building the PDF…" and "Stop" take its place while building); "Built reports" is always the first section (kept there while loading, failed or empty, so nothing jumps). The Part II mismatches are one Recommendation naming the unfinished ticks, with one source (A2). Each part is a closed row with its status ("5 of 9 filled", "1 activity"), kept open by the screen once opened (A4); Part I has one "Edit in Property details" and "Missing" on empty lines (A3). Test helper `showInReview` opens the parts first. Tests: `report_review_test`, `report_advice_test`, `form_review_test`, `report_screen_test` S08-11. Shots: `60-report` to `63-report-end`.


**Handoffs (Developer 1, 2026-12-21).** Shots: before `/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/ux-before-1/`, after `.../scratchpad/ux-after-1/` (harness, both themes).

- **S08-1:** `core/app/app_theme.dart`: `AppSpace` (4 to 32, named gaps, 48 and 56 dp), type roles as `ThemeData` getters (`sectionText`, `rowTitleText`, `secondaryText`, ...; bodySmall, labelMedium, labelSmall raised to 14 sp), `AppStatusColors` (done dark green, progress outline, advice amber, problem red), the scheme's tertiary roles replaced by the amber (cyan gone), white outlined cards in light mode. Error-level advice is amber with its own icon; caution advice shows a filled "i" (`adviceCautionIcon`) instead of the triangle; `StatusPill` done is filled with a check, progress outlined. Contrast pinned in `test/core/app/app_theme_test.dart` (done 7.9 and 5.1, advice 9.7 and 8.3, amber text 6.2 and 10.1 to 1). Tests that named `Icons.warning_amber`, the red coverage box or the exact seed scheme were updated with dated comments.
- **S08-2:** `core/widgets/`: `SectionCard`, `ListRow`, `BottomActionBar` (give it to `Scaffold.bottomNavigationBar`; it rides above the keyboard, snack bars show above it), `AdviceBanner.line` and `.card` (a `source` widget slot for S08-6), `MoreDetails` and `RememberedMoreDetails` (local setting `moreDetails.<form>` via `MoreDetailsStore`, kept by a restore). Save moved to the bar on all seven forms (log work, chore, feature, visible acres, property, practice, report answers); the census "More details" and the reminders' notifications-off card use the shared widgets. The shell's tabs take no tap while a screen above opens or closes (`app.dart`), so a second tap on Save can't switch the tab (`add_point_test` S03-9 AC6 pins it). About 95 test files changed: Save found as a `FilledButton`, the room above the keyboard now ends at the bar, and a few scroll steps for the taller 14 sp lines; each with a dated comment, no assertion dropped. Tests: `test/core/widgets/shared_components_test.dart`.
- **S08-3:** the body reads `tallyTheme` through a Builder and its dialogs are wrapped in it (C1: top line 12.4 to 1 on black in a light phone, was 2.3); tally text is full white; labels 22 sp, numbers 48 sp (C4); "+ Species" and a wider "Finish" are outlined in the bottom row, and other species' chips sit above the tiles (C3). The tiles are not taller: S07-9 AC8 (D47) pins them to the lower two thirds, so the bottom row took the old chip row's place. Tests: the `S08-3` group in `tally_screen_test.dart`.
- **S08-4:** plain Log work form: date, "Took more than one day?" link (L7; "Just one day" undoes it; key `date-range-toggle`), amount, notes, photos, then `RememberedMoreDetails` (`moreDetails.logWork`) with hours, cost, who did it, location and receipts: closed by default, opened when one holds a value, kept open while one has an error (L2, Q289); every label floats (L4). The "Amount" label stays (L3 is S08-9's). Census forms keep their own fold. Tests: `log_work_folds_test.dart`; `TestApp(moreDetailsOpen:)` defaults to open for older field tests (like `mapZoomButtons`), the harness uses the app's default.
- **S08-5:** count form: date, route, "Start counting", observers, table, times, then "Weather" and "Counting rules" folds (C2). Weather: temperature, wind and cloud in one row when wide enough, stacked on narrow or large text; direction as chips (ten stored words, not eight: Calm and Variable stay, D6) (C5). A live route without acres shows one line "No visible acres yet. Add them" in place of the sentence and button (C7); a deleted route keeps the old advice. Tests: `count_form_folds_test.dart`; order tests updated with dated comments.

Batch 3 of the review waits for the next UX pass.
