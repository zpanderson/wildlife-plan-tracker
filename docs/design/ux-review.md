# UX review of v0.7.1

Written by the UI/UX designer on 2026-12-21, on `sprint-08` (v0.7.1). It
reviews 50 screens (46 in light and dark, 4 first-run) with demo data at the Pixel's
size (393 × 851 dp). Screenshot names below are files made by the harness
`app/test/screenshots/screens_test.dart`; each exists as `-light.png` and
`-dark.png`:

```
cd app && UX_SHOTS_DIR=/tmp/ux flutter test test/screenshots/screens_test.dart
```

Limits: the shots use Roboto and blank map tiles, on the test renderer, not a
phone. Sunlight, gloves and reach are judged from the layouts, not measured
outdoors. Keyboards, the camera, the built PDF and loading and error states
were not captured.

## 1. For the owner

### 1.1 Verdict

The app is consistent and honest, and nothing is ugly. Its problems are
weight and order: screens say too much before they let you act, the main
button is often in the hardest corner to reach, and the same list or the same
citation repeats. The work below is mostly rearranging and trimming what is
already built. One finding is a plain bug (the tally, change 1).

### 1.2 The changes that would help most, by value over effort

| # | Change | Why | Size |
| --- | --- | --- | --- |
| 1 | **Fix the tally's top line in light mode.** | With the phone in light mode, "North Loop · 0 min · 8 white-tailed deer" is dark gray on black (contrast 2.3 to 1; `25-tally-light`). It is readable only when the phone is in dark mode. The line and the undo bar read the phone's theme, not the tally's. | S |
| 2 | **Put Save at the bottom of every form, full width.** | Save is small green text in the top right corner on every form (`12-log-form`, `42-feature-form`, `54-property-form`, `35-chore-new`). That is the farthest point from a thumb, the smallest target on the screen, and easy to miss in sun. The import flow already has a bottom bar (`81-import-step-2`); use it everywhere. | S |
| 3 | **Shorten the sources.** | Every piece of advice carries its full citation as two or three lines of bold underlined text, so the citation is louder than the advice. One report screen shows the same Tax Code citation five times (`60-report`); the count form shows the same appendix three times before "Start counting" (`14-log-count`). Show a short "Source" link that opens the full citation. | S |
| 4 | **Show each practice once on Home, and make every row do the same thing.** | Home lists the plan's practices under "Scheduled in November" and again under "Planned practices" (`01-home` to `03-home-end`): about four screens of scrolling for seven practices. The two lists look alike, but tapping a row logs work in the first and does nothing in the second. | M |
| 5 | **Put "Build PDF" where it can be found.** | On the report screen the button is at the very bottom, under the advice, all five parts of the form, "The package" and "Built reports" (`60-report` to `63-report-end`). Pin "Build PDF" to the bottom of the screen and fold the form review into its parts. | M |
| 6 | **Make the Log work form short.** | The plain form shows nine fields and two attachment sections in one column (`12-log-form`, `13-log-form-scrolled`). Most entries need the date, the amount and maybe a photo. Keep those, and move the rest under "More details", as the harvest form already does (`17-log-harvest`). | M |
| 7 | **Say what is counted, not "each".** | "4 of 4 each", "12 of 12 each", "2 each", "Amount … each" (`03-home-end`, `19-log-nest-boxes`, `20-entries`). This is Q280 from the nest box design; it shows on Home, the agenda, the plan, the entries list and the form, so it is worth doing across all of them at once. | S to M |
| 8 | **One calmer advice style, and stronger status colors.** | Advice comes in three looks: a gray info line, a cyan "Recommendation" box with a warning triangle, and helper text. The cyan belongs to nothing else in the app. "Done" and "In progress" chips are two pale greens that look alike at arm's length (`02-home-scrolled`). | M |

Changes 1 to 3 and the wording half of 7 are a first batch of about two to
three days. Changes 4 to 6 are the ones a user will feel most.

### 1.3 How many steps the common jobs take today

| Job | Today | After |
| --- | --- | --- |
| Log work on a planned practice | Home, "Log work", pick the practice, fill in, reach to the top right for Save: 4 taps and a scroll past seven optional fields | Tap the practice on Home, amount, Save under the thumb: 3 taps, no scroll |
| Check progress | Open the app: "2 of 7, 1 more needed" is at the top. Good. | Same, with less under it |
| Add a photo to today's work | Inside the form, a screen and a half down (`13-log-form-scrolled`) | In the first screen of the form |
| Build the report | Home, "Annual report", scroll to the end, "Build PDF" | Home, "Annual report", "Build PDF" |

## 2. Findings by screen

48 findings: 8 high, 25 medium, 15 low. High means it gets in the way of a
main job or can't be read; medium costs time or causes doubt; low is polish.

### Home (`01-home`, `02-home-scrolled`, `03-home-end`, `04-home-year-menu`, `05-home-menu`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| H1 | High | The practices are listed twice ("Scheduled in November", then "Planned practices"), each row three lines tall. With year-round practices the two lists are the same seven rows. | One list, grouped by activity. Mark rows that are due this month with a "Due now" chip and sort them first. Keep "See all in agenda" as the way to the months. |
| H2 | High | Rows in "Scheduled" open Log work; identical rows in "Planned practices" do nothing. | Every practice row opens Log work for that practice, with a chevron to show it. |
| H3 | Med | The top card spends three bold underlined lines on the Tax Code citation, directly under the answer. | "2 of 7 activities met. 1 more needed." then a small "Source" link. |
| H4 | Med | "In progress" on an activity row means "has work but not met", which reads like it might count. The seven rows have the same weight whether met or not. | Met rows: filled green check and bold. Others: "Started", "Not started", "Not in plan" in gray. Sort met first, or show three large pips for the 3-of-7. |
| H5 | Med | "Annual report" is a lone outlined button between two sections and scrolls away. It is also buried at the bottom of Property details (`52-property-details-scrolled`). | A row in the top card ("2026 annual report ›"), and a "Report" item in the overflow menu. |
| H6 | Med | "Done" and "In progress" chips are both pale green with dark green text; "Log work" covers the chips of the rows under it. | Done: filled dark green with a check. In progress: outlined, neutral. Add bottom padding to the list equal to the button's height plus 16. |
| H7 | Low | "Year-round" on every row is noise; a practice with a window is the exception. | Show the window only when there is one ("Nov to Jan"). |
| H8 | Low | The year menu opens with one year in it (`04-home-year-menu`). | Hide the year control until a second year exists, or show it as plain text. |

### Log work (`10-log-pick-practice`, `11-log-unplanned`, `12-log-form`, `13-log-form-scrolled`, `19-log-nest-boxes`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| L1 | High | Save is a text button in the top right corner. | A full-width filled "Save" in a bottom bar that stays above the keyboard. Keep the app bar for the title and back only. Applies to all forms. |
| L2 | High | Nine fields before photos; "Hours worked", "Cost", "Performed by", "Location on map", "Date range" and receipts are rarely needed but always shown. | First screen: date, amount, notes, "Add photos". Everything else under "More details", closed by default, open if any of it is filled. |
| L3 | Med | "Amount" is a label over an empty box with the unit at the far right; with "each" it reads "Amount … each". | Label the field with what is counted: "Acres cleared", "Hogs removed", "Boxes checked" (from the unit and practice; see U1). |
| L4 | Med | Labels sit inside some boxes and on the border of others in the same form (Date, Amount, Cost float; Hours worked, Performed by, Notes don't). | Always-floating labels on every field, so a form reads as one column of labels. |
| L5 | Med | "Pick a practice" gives no hint of what is behind or done, and "Recent" repeats five of the seven rows above their own groups. | Show "30 of 40 acres" as each row's second line. Limit "Recent" to three. |
| L6 | Low | "Performed by" and "Unplanned work" are office words. | "Who did it"; "Work that isn't in the plan". |
| L7 | Low | "Date range" is a switch between two boxes. | A text link under the date: "Took more than one day?" |

### Counts and harvest (`14-log-count` to `18-log-harvest-scrolled`, `25-tally`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| C1 | High | Tally, light mode: the top line is dark gray on black, 2.3 to 1. | Read the tally's own theme for the top line and undo bar. Add the light-mode case to the tally's contrast test. |
| C2 | High | On the count form, "Start counting" is below three blocks of advice with citations, at the bottom edge of the first screen. A user at the gate at dusk wants that button first. | Order: route, "Start counting", then observers, weather, and the TPWD rules in one closed "Counting rules" row. |
| C3 | Med | Tally: "Finish" is small text in the top right; the unlabeled round "+" at the bottom left adds a species; the top third of the screen is empty. | "Finish" as a wide outlined button in the bottom row beside "+ Species" (with the word). Use the empty space for taller tiles. |
| C4 | Med | Tally tile labels ("Buck") are small and gray above a large number. In the dark with a spotlight in the other hand the label is what you aim by. | Label at 22 sp, full white; number at 48 sp. |
| C5 | Med | The count form's weather is five stacked full-width boxes. | Temperature, wind and cloud in one row of three short fields; direction as eight chips; all under "Weather", closed until wanted. |
| C6 | Med | Harvest form: "Take photo" (large, tonal) and "Add photos" (outlined) sit one above the other and seem to do the same thing. | One "Photos" row with two equal buttons: "Camera" and "Gallery". |
| C7 | Low | "North Loop · 1.84 miles · No visible acres", then "Acres per deer needs the route's visible acres", then "Add visible acres" several lines lower. | One line under the route: "No visible acres yet. Add them" as the link. |

### Entries and Entry (`20-entries`, `21-entry-count`, `22-entry-count-scrolled`, `23-entry-harvest`, `24-entry-delete-dialog`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| E1 | Med | The list is undivided text: date, practice, activity and summary are four lines of similar size, and nothing shows a photo or receipt. | Month headers; practice name as the title; one gray line "Aug 12 · Census counts"; the summary; a small camera or paperclip mark with a count. |
| E2 | Med | The count's Entry screen prints "No visible acres for this route" four times and three long citations (`22-entry-count-scrolled`). | Say it once at the top with the "Add visible acres" link. Herd figures as a small table (count, season). Sources behind "Source" links. |
| E3 | Med | "Delete" in the dialog looks the same as "Cancel". | "Delete" in the error color. Same for every destructive dialog. |
| E4 | Low | "Plan version: Version 1", "Logged by … at 3:00 PM", "Where it was logged wasn't recorded" have the same weight as the work itself. | Move them into one small gray "Record details" block at the foot. |

### Plan, agenda, chores, reminders (`30-plan` to `35-chore-new`, `71-reminders`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| P1 | Med | "40 acres · Year-round · Once" (`30-plan`). "Year-round · Once" reads as a contradiction. | "40 acres a year". Show timing only when there is a window; show frequency only when it isn't once. |
| P2 | Med | The top card leads with "Target species: Not set", "Prepared by: Not set", "No document attached". | Hide unset rows; one "Add plan details" link. |
| P3 | Low | The agenda's November card is Home's list again (`33-agenda`). | After H1, the agenda is the only month view; no change needed beyond that. |
| P4 | Low | In Reminders and "Add chore", "Time 8:00 AM" is plain text with no sign it can be tapped. | A chevron or a clock icon at the right, as on the count form's time fields. |
| P5 | Low | "Only the monthly plan notification" above "Monthly plan notification". | One choice of three: "All reminders", "Monthly summary only", "None". |

### Map (`40-map`, `41-map-feature-sheet`, `42-feature-form`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| M1 | Med | Five controls stack up the right edge in two colors (pale zoom buttons, dark locate and home buttons, the "Add" button), covering about a third of the map's height. | Drop the zoom buttons by default (pinch works; keep them as a setting for gloves, see Q285). Locate and "Whole property" as two matching buttons; "Add" stays. |
| M2 | Med | The feature sheet's five actions wrap over three rows of pills; "Where it's been" doesn't say what it does. | "Log work here" full width. Under it one row of icon-and-word buttons: Edit, Move, History. "Remove" inside Edit. |
| M3 | Med | The sheet shows "30.75400, -98.67600" as a main fact and "No practice" as the first line. | Hide "No practice". Coordinates in small gray text at the foot, with a copy button. |
| M4 | Low | The two app bar icons (filter, legend) have no words. | Keep the icons, add a first-run hint, or move both into one "Layers" button on the map. |
| M5 | Low | The attribution is a two-line black bar across the map's foot. | One line, small, on a translucent strip; full text behind an "i". |

Not judged: imagery, feature labels and the drawing tools, which the blank
test map doesn't show.

### Properties and species (`50-properties` to `55-species`, `85-property-new`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| R1 | Med | Property details is three screens of label and value, about half of them "Not set" or "Unknown, check with your appraisal district". | Group into cards (Land, Appraisal district, Owners, Report, Documents, Map). Hide unset rows behind one "Add …" link per card. |
| R2 | Med | "Save imagery for offline use" and "Clear saved imagery" are at the bottom of Property details, though they belong to the map and cover every property. | Move to the Map's layers sheet. |
| R3 | Med | The property form is one long column with explanations as long as its fields (`54-property-form`). | The same cards as R1, one section per card, each with its own edit screen; or at least collapsible sections. |
| R4 | Low | Species: "Shown in pickers" and "Not shown". | "Species you count" and "Other species". |

### Annual report (`60-report` to `63-report-end`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| A1 | High | "Build PDF" is the last thing on a very long page. | A bottom bar with "Build PDF" (filled) and an overflow for "Export CSV". "Built reports" moves to the top once one exists. |
| A2 | High | "Before you build" opens with four cyan boxes that differ by one word ("Habitat control is checked in Part II, but the app reads it as In progress"), each with a three-line citation. The wording blames the user for a tick the app made. | One card: "4 activities are ticked on the form but not finished yet: Habitat control, Predator control, Census counts, Supplemental food. The form will show them as done. Untick any you won't finish." One "Source" link. |
| A3 | Med | "Edit in Property details" appears under eight fields of Part I (`61-report-scrolled`). | One "Edit in Property details" button for the part. Mark empty fields with "Missing" in the warning color. |
| A4 | Med | The form review is every field of five parts, open. | Each part a closed row with a status: "Part I · 4 of 9 filled", "Part II · 5 activities". Open on tap. |
| A5 | Low | "One answer is longer than its blank. The form will have 10 pages, not 9." | "One answer doesn't fit its box, so it continues on an extra page." |

### Import, backup, about, first run (`80-import-step-1`, `81-import-step-2`, `70-backup`, `72-about`, `90-empty-home` to `93-empty-properties`)

| # | Sev | Problem | Fix |
| --- | --- | --- | --- |
| I1 | Med | Step 1 lists file types in the body ("PDF, Word, OpenDocument, RTF or text … JPG, PNG, HEIC or TIFF"). | "Attach your plan so you can read it while you type it in. You can skip this." Types go in the picker's error, if any. |
| I2 | Low | First run: all four tabs show the same icon and "Add a property to get started", with no word on what the app does. | On Home only: the app's name, one sentence ("Track your wildlife plan and build the yearly report"), and three steps: add your property, enter your plan, log work. |
| I3 | Low | Backup's two explanations are set larger than its buttons. | Body text at the normal size; "Restore" gets the warning color, since it replaces everything. |

## 3. A light design system

The theme today is one seed color and Material defaults
(`core/app/app_theme.dart`, 22 lines). Padding is 24 in 35 places and 16 in
22. The proposal is to put these few rules in the theme and in
`core/widgets/`, so screens stop deciding for themselves.

### 3.1 Spacing

A 4-point scale with names: 4, 8, 12, 16, 24, 32.

- Screen edge: 16. Inside a card: 16. Between cards: 12. Between sections: 24.
- Between form fields: 12. Between a label line and its value: 4.
- Minimum touch target 48 × 48; primary actions 56 tall; tally tiles as now.

### 3.2 Type

Seven roles, all from the Material text theme, nothing below 14 sp:

| Role | Size and weight | Use |
| --- | --- | --- |
| Screen title | 22 regular | App bar |
| Figure | 32 medium | "2 of 7", tally numbers (48) |
| Section | 18 medium | "Photos", "Weather" |
| Row title | 16 medium | Practice, entry, property names |
| Body | 16 regular | Values, sentences |
| Secondary | 14 regular, gray | Activity, dates, helper text |
| Label | 14 medium | Buttons, chips, field labels |

Section headings are one color everywhere (today green on Home and "Pick a
practice", black on Plan and in forms). Underlined bold is used for nothing;
links are green, medium weight, not underlined.

### 3.3 Color roles

Keep the green seed. Add four fixed status roles to the theme, each as a
strong foreground on a tinted background, checked at 4.5 to 1 in both themes:

| Role | Use | Look |
| --- | --- | --- |
| Done | Met, Done | Dark green fill, white text, check icon |
| Progress | Started, In progress | Outline, neutral text |
| Advice | Recommendations, mismatches | Amber tint, "i" icon (not a warning triangle) |
| Problem | Validation errors, destructive actions | Material error red |

Status never rests on color alone: each has its icon or word. The cyan
(tertiary) container is retired. For sunlight, raise surface contrast: cards
white on the pale green background in light mode, with a 1 dp outline and no
shadow.

### 3.4 Shared components

| Component | Rule |
| --- | --- |
| Section card | Outlined, 12 radius, 16 padding, optional heading and one trailing action. Replaces the 55 hand-built cards. |
| List row | Title, one secondary line, optional trailing value or chip, chevron only if it opens something. Whole row is the target. |
| Primary action bar | Bottom bar with one filled full-width button (Save, Build PDF, Next), an optional text button to its left. Sits above the keyboard. |
| Advice banner | One widget with two sizes: a line (icon, sentence, "Source") and a card (title, sentences, "Source", optional action). Blocks never use it; validation stays on the field. |
| Status chip | The four roles above, one height (28), never tappable. |
| Empty state | Icon, one sentence, one button. Already consistent; keep. |
| More details | One expanding row, used by every form for its optional fields. |
| Confirm dialog | Title as a question, one sentence, "Cancel" and the verb; destructive verbs in red. |

## 4. Proposed stories, for the analyst

Named by intent. S is half a day or less, M about a day, L two to three.
Every story ends by running the screenshot harness and attaching before and
after shots of its screens.

**Batch 1: quick wins**

| Story | Size | Covers |
| --- | --- | --- |
| The tally reads its own theme | S | C1 |
| Save sits at the bottom of every form | S | L1 |
| Sources are a short link | S | H3, E2 (part), A2 (part), change 3 |
| Destructive buttons look destructive | S | E3, I3 |
| Plain words pass (labels and messages only, nothing stored) | S | L6, R4, A5, I1, P1, H7 |
| Units say what is counted | S to M | U1 below, L3; needs Q280 and Q283 |
| Home's list clears the Log work button; the year control hides when there is one year | S | H6 (padding), H8 |

**Batch 2: the main jobs**

| Story | Size | Covers |
| --- | --- | --- |
| Theme tokens: spacing, type, status colors, advice style | M | Section 3.1 to 3.3, H6, change 8 |
| Shared components: section card, list row, action bar, advice banner, more details | M | Section 3.4 |
| Home shows each practice once and every row logs work | M | H1, H2, H4, H5 |
| Log work form: essentials first | M | L2, L4, L7 |
| Report screen: Build PDF pinned, parts collapsed, one mismatch card | L | A1 to A4 |
| Count form: start first, rules and weather folded | M | C2, C5, C7 |
| Tally: Finish and Species in the bottom row, larger labels | S | C3, C4 |

**Batch 3: the rest**

| Story | Size | Covers |
| --- | --- | --- |
| Entries list with months and attachment marks; calmer Entry screen | M | E1, E2, E4 |
| Property details and form in cards | L | R1, R3, P2 |
| Map controls and feature sheet | M | M1 to M5, R2 |
| Pick a practice shows progress | S | L5 |
| Reminders as one choice; tappable times | S | P4, P5 |
| First-run welcome | S | I2 |

**U1 (units).** "each" is shown in at least five places. A display name per
practice, chosen from its catalog entry or typed in the plan ("boxes",
"counts", "troughs", "feeders"), falling back to "done" ("2 of 3 done"),
fixes all of them without changing the stored unit (D6).

## 5. Questions for the owner

| # | Question | Recommendation |
| --- | --- | --- |
| Q282 | Do the quick wins (batch 1) go out as v0.7.2 on their own, before the larger changes? | Yes. They are low risk and fix the tally bug. |
| Q283 | For "each": show a word per practice ("12 of 12 boxes"), or drop the unit ("12 of 12")? | A word per practice, falling back to "done". Fits with Q280. |
| Q284 | On Home, one practice list grouped by activity, with what is due this month marked and first? Or keep "Scheduled this month" as its own section and drop the full list to the Plan screen? | One grouped list. Fewer places to look. |
| Q285 | Keep the map's + and − zoom buttons? | Off by default, with a switch in the map's layers sheet for use with gloves. Tell me if you use them now. |
| Q286 | In sunlight, should light mode use white cards with outlines (more contrast, less "green") in place of today's pale green on pale green? | Yes. |
| Q287 | Should the tally (and a count in progress) stay dark even at midday, as now? | Yes: it is one less thing to change, and the large tiles read fine in sun. |
| Q288 | Advice color: amber for recommendations, with red kept for things that block a save? | Yes. It matches "rules advise, validations block". |
| Q289 | May the Log work form hide hours, cost, who did it, map location and receipts under "More details" by default? | Yes, and remember per phone if you leave it open. |
| Q290 | Before batch 2 is built, do you want mock-ups of Home, Log work and the report screen to approve? | Yes, for those three only; the rest follows the same parts. |
