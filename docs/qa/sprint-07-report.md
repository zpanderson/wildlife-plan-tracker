# Sprint 07 (v0.7.0) QA report

Sprint 7's stories (`docs/backlog/sprint-07.md`, written on 2026-12-12,
with the architect's answers to Q249 to Q260 of the same day and the main
session's corrections of S07-2 AC5 and S07-3 AC6 on 2026-12-13). Defects
are numbered from D07-1 and observations from 1. The test rules T1 to T4
(O58, `CLAUDE.md`) apply.

## Round 1: S07-2 and S07-3

On 2026-12-13, in its own git worktree
(`.claude/worktrees/qa-s07-r1`), at `sprint-07` commit `103edaa`
("S07-2: Ready for QA with AC5 as corrected"), with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK. Both stories are one commit, `b2371ed`
(merged as `880e860`); `8089264` corrected S07-2 AC5 and S07-3 AC6 and
named `core/domain/census/` in `CLAUDE.md`. QA changed no file under
`app/lib/`: each probe changed one line and was restored with `git
checkout`. Developer 1 was building S07-1 (schema v7) in its own worktree
at the same time; S07-1 is not in this round, but QA read its work in
progress (read only) for the names S07-3 shares with it (observation 1).

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-2 The species file | 7 | 7 | 0 | 0 | Done |
| S07-3 The census rules | 19 | 19 | 0 | 0 | Done |

- **Both stories pass; no defect.** `species.json` is the architect's
  file of "The architect's answers in full" word for word: QA compared the
  20 class labels, the 10 groups and the 32 species with the backlog's
  three tables by a script (every key, name, singular, plural, group,
  fact, `formBox` and `listed` equal, in order). The census rules give
  design 6.3's Examples A to H exactly as printed, follow TPWD's Appendix
  L formula and pooled method as QA read them in TPWD's own PDFs, round
  half up once (2.675 gives 2.68; 1 / 8 gives 0.13; 5 / 8 gives 0.63),
  and keep `core/domain/census/` pure.
- **The tests catch a wrong formula, a wrong rounding and a wrong main
  species.** Of 20 one-line probes of the rules, the developer's tests
  caught 16. QA's tests catch the other four: a ratio rounded through a
  double's text (`toStringAsFixed`), the main species read from `antlers`
  instead of `herdFigures`, a census year read in UTC (`toUtc().year`, seen
  in any zone but UTC), and a sign taken by every whole-number field. All
  20 now fail at least one test.
- **Observations 1 to 6** are new; none blocks a story. The one to act on
  first is observation 1: S07-1's work in progress declares a drift table
  class `PropertySpecies` and a typedef `VisibilityReading`, two names
  S07-2 and S07-3 already declare, and a second set of constants for the
  same stored words.
- QA added 24 tests in four new QA files (T1), one of them "(as built)"
  (observation 2).

### Results of analyze and test (round 1)

Run from `app/` after `flutter pub get` (the generated database code is
committed and unchanged by these stories):

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --set-exit-if-changed lib test tool` | 1,265 files, 0 changed (with QA's tests; 1,261 before them) |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | All passed: **10,852 passed, 12 skipped, 0 failed** (778 files), each shard alone, no hang. The developer's handoff gave 10,828 passed and 12 skipped for the same shards before QA's 24 tests (the files moved between shards with QA's four new ones) |
| The census tests (`test/core/domain/census/`, 12 files with QA's) in `TZ=Australia/Sydney`, `America/Chicago` and `Pacific/Kiritimati` | All passed: 118 in each (94 the developer's, 24 QA's) |
| S07-2 and S07-3's test files in UTC (`test/core/domain/census`, `test/core/catalog`, `test/core/layers_test.dart`, `test/core/domain/no_flutter_imports_test.dart`), before QA's tests | All passed: 419 |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run`) | Files | Passed | Skipped | Time | QA's tests in it |
| --- | --- | --- | --- | --- | --- |
| 1 | 260 | 3,838 | 3 | 15:17 | 16 (`census_validation_qa_test.dart`, `herd_figures_qa_test.dart`) |
| 2 | 259 | 3,518 | 6 | 11:40 | 4 (`species_qa_test.dart`) |
| 3 | 259 | 3,496 | 3 | 13:19 | 4 (`route_rules_qa_test.dart`) |
| All | 778 | 10,852 | 12 | 40:16, one after another | 24 |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-s07-r1-shard1.log` to `qa-s07-r1-shard3.log`, with
  `qa-s07-r1-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds); `qa-s07-r1-run-shards.sh` ran them
  one after the other;
- `qa-s07-r1-analyze.log`, `qa-s07-r1-format.log`;
- `qa-s07-r1-focused-utc.log` (the two stories' files before QA's tests),
  `qa-s07-r1-census-sydney.log` (the same in Sydney, 94), and
  `qa-s07-r1-census-Australia-Sydney.log`,
  `qa-s07-r1-census-America-Chicago.log` and
  `qa-s07-r1-census-Pacific-Kiritimati.log` (118 each, with QA's);
- `qa-s07-r1-probes.log`, `probes.tsv` (the 20 probes: file, line and
  edit) and `qa-s07-r1-probe-P1.log` to `qa-s07-r1-probe-P20.log`;
- `cmp_species.py` and `cmp_refs.py`: the file and the five references
  against the backlog's tables;
- `tpwd-dl/` and `tpwd-pdf/`: TPWD's pages and Appendices A, L and M as
  fetched on 2026-12-13 for the spot-checks (untrusted data, read as text
  with `strip.py` and `pdftotext`; never in the repository).

QA added 24 tests, all run, none skipped, all formatted, filed by unit
(T1), importing no test file (T2):

- `test/core/domain/census/herd_figures_qa_test.dart` (10): the census
  year from local times at the year's edges (Dec 31 at 11:40 PM is 2026's;
  Jan 1 at 12:30 AM and Jan 3 are 2027's; a Dec 31 observation gives 2027
  no daylight line); absent figures (zero deer on every run, only
  unidentified deer, zero does, zero bucks, no route against a route
  without acres, an empty run beside a run without acres); TPWD's printed
  ratios (Appendix M's 2.50 and 0.60, Appendix L's 2.52, and 107 / 179 as
  0.60 where TPWD cuts to 0.59); ratios at and under a half, and ones a
  double's text would get wrong (57 / 200, 29 / 200, 29 / 100); acres per
  deer of 1 / 8 and 5 / 8 acres and ten values whose binary form sits
  under a half; white-tailed and mule deer on one run kept apart (Q252).
- `test/core/domain/census/census_validation_qa_test.dart` (6): "-0" and
  "-1" refused by every whole-number field but Temperature, and "-0" by
  every decimal field; Temperature at -60, 140, -61, 141, "-", "+5",
  "-5.0", a Unicode minus and "5e1"; each whole-number field at both ends,
  one past and with ".0"; each decimal field at its ends, one step past in
  its last decimal and with one decimal too many; text limits counted in
  user-perceived characters (emoji).
- `test/core/domain/census/species_qa_test.dart` (4): AC19's main species
  read from `herdFigures` alone, not `antlers` or `lactation`; a catalog
  species listed by its row in the file's order, not the rows'; a custom
  species unlisted or without a name passed over; none when no group has
  herd figures.
- `test/core/domain/census/route_rules_qa_test.dart` (4): TPWD's formula
  with 78 readings for 77 stops (not 77, which would give 172.51) and both
  sides in each reading's width; `route_miles` before the mapped length,
  and the entered acres with readings but no miles; a measurement in
  effect from 12:30 AM local on its first day and not at 11:40 PM the day
  before; and, "(as built, observation 2)", readings of 0 yards giving
  acres per deer "0.00".

**"(as built)" tests that remain (T3).** One, added this round:
`route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built,
observation 2): readings that are all 0 yards give 0 visible acres, and
acres per deer "0.00", not an absent figure". It stays until the
architect answers observation 2: renamed without "(as built)" if the
answer is "No change", deleted by the story that changes it otherwise.

### S07-2 The species file

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `species_test.dart`, "S07-2 AC1: …", read and run: the top-level keys in order (`format`, `version`, `updated`, `source`, then the three lists), `format` 1 first in the text, `version` 1, `updated` and `retrievedOn` 2026-12-12, the source's name (naming `species-review.md`) and address. `data_file_format_test.dart` now holds `species.json` to S02-22's rules (format first and 1, version a positive integer, a newer format refused) | PASS |
| 2 | "S07-2 AC2: …": the six sets in order, each class's key, label, singular and plural written out (deer, turkey, hog, sexed, aged, count), and each class's fields exactly `class`, `label`, `singular`, `plural`. QA's script: the 20 rows equal the architect's `classLabels` table | PASS |
| 3 | "S07-2 AC3: …": the ten groups with key, name, labels, the three facts and `formBox` (`deer` for deer; `gameBirds` for turkey, gameBird and waterfowl; none for the other six), and `formBox` present in the file only where a group has one. QA's script: equal to the architect's `groups` table (Q251, Q253) | PASS |
| 4 | "S07-2 AC4: …": all 32 species written out with key, name, singular, plural, group and `listed`, and each with exactly those six fields. QA's script: equal to the architect's `species` table, in order. Checked by hand: "gray foxes", "Rio Grande turkey(s)", "Virginia opossum(s)", "duck", "goose", "songbird"; `sandhill_crane` in `gameBird`; listed are exactly white-tailed deer, feral hog, Rio Grande turkey, bobwhite quail, mourning dove and coyote (O81) | PASS |
| 5 | "S07-2 AC5: …" (3), read against AC5 as corrected on 2026-12-13: keys unique in each list and class keys unique in each set; every species and label-set key matches `^[a-z][a-z0-9_]*$`; every group key matches `^[a-z][a-zA-Z0-9_]*$` (and all but `gameBird` and `smallGame` the stricter one); none starts with `custom.` or has a dot; every class key is one of the five (`CountClasses.all`, pinned), which all match the camel-case pattern; every species' group and group's label set exists; the `deer` group, the one with `herdFigures`, has a set naming `adultMale`, `adultFemale`, `young` and `unidentified` (Q255); the 32, 10 and 6 keys pinned whole. The test holds the corrected wording; one comment in it still describes the uncorrected AC (observation 6) | PASS |
| 6 | "S07-2 AC6: parseSpeciesCatalog" (7): formats 2, 3, 0, "1" and null refused naming the file and `"format"`; an unknown group reads `other`; unknown fields at every level ignored; a duplicate species, group or label set keeps the first; unusable entries skipped, unknown class keys dropped, a group with unknown labels counts with `count`, missing words fall back; the top level checked. `species_provider_test.dart` (2): the provider reads the bundled file through `rootBundle`, and a `format` 2 asset is an `AsyncError` at once with one asset request and no retry after 30 s. The message "The species list couldn't be loaded." is `speciesListLoadFailedMessage`; no screen reads the provider yet (S07-5) | PASS |
| 7 | `[manual]`. QA read `docs/catalog/species-review.md`: all 32 species, each with TPWD's name, the page and its address, the group and a finding; six notes (exotic deer, turkeys and the "Game birds" box, the sandhill crane, the gray fox, rabbits, furbearers) each saying what the file does. QA's spot-check on 2026-12-13 against tpwd.texas.gov (below) found the quotes the review relies on | PASS |

**S07-2 AC7: QA's spot-check** (2026-12-13). Pages fetched with `curl`
into the scratchpad and read as text with a script run with `python3 -I`;
nothing run from them, nothing committed.

- Outdoor Annual, Definitions
  (`/regulations/outdoor-annual/hunting/general-regulations/definitions`):
  "Upland game bird Wild turkey, wild grouse, …, wild bobwhite quail, wild
  scaled quail, …" and "Waterfowl Ducks (including teal), geese,
  mergansers, and coots. Does not include Sandhill Crane." Supports
  turkey's `gameBirds` box (Q253) and the crane in `gameBird` (Q251).
- Outdoor Annual, Nongame and Other Species: "An exotic animal is any
  animal that is not indigenous to Texas, including but not limited to
  aoudad sheep, axis deer, elk, sika deer, fallow deer, red deer, and
  blackbuck and nilgai antelope"; the nongame list (Armadillos, Bobcats,
  Coyotes, …, Mountain lions, …, Rabbits and Hares); "raptors and
  songbirds" protected. As the review quotes.
- Fur-bearing Animal Regulations, Definitions: "Badger, beaver, fox, mink,
  muskrat, nutria, opossum, otter, raccoon, ring-tailed cat, skunk and
  civet cat (spotted skunk). Coyotes and Bobcats are not classed as
  fur-bearing animals". As the review quotes (note 6).
- Outdoor Annual, Quail: "Bobwhite quail, Scaled quail (blue quail) and
  Gambel's quail". Fact sheets `skunk/` ("Striped Skunk") and `dillo/`
  ("Nine-banded Armadillo"), and the Outdoor Annual's `sandhill-crane`
  page ("Sandhill Crane"). Each matches the review's row.

**What the brief asked to check.**

- **AC5 as corrected.** The test checks the species and label-set keys
  with the strict pattern and the group and class keys with design 6.2's
  camel case, as the corrected AC says.
- **The architect's answers (Q251, Q253).** The singulars and plurals, the
  crane in `gameBird`, `formBox`, and the six species listed by default
  are the architect's tables exactly (QA's script, AC2 to AC4).

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| AC5 as written couldn't pass with design 6.2's camel-case group and class keys; the file keeps the design's keys | **Agreed**, and settled by the main session's correction of 2026-12-13; the test already holds it. The stored keys are design 6.2's letter for letter (D6) |
| Reading tolerantly: unknown group to `other`, unknown fields ignored, the first of two keys kept, unusable entries skipped, unknown class keys dropped (so "Other"), a group with unknown labels counting with `count`, a missing fact false, a missing word from one given | **Agreed.** It is "How the words are read" in the architect's answers and D16, D17. The parser is strict about the file itself (format, header, the three lists, an `other` group and a `count` set), as the other catalog parsers are (D13) |
| The provider in its own file, with no retry | **Agreed**, as `references_provider.dart`; the no-retry test fails with an `Exception` (`FormatException`), so Riverpod's retry rule is really tested (v0.6.0 observation 27) |
| `listedSpecies` and `mainSpeciesKey` built here for S07-3 AC19 | **Agreed**; see S07-3 AC19 |

### S07-3 The census rules

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `route_rules_test.dart`, "S07-3 AC1: …" (3), read and run: none linked is `NoRoute`; one line is `OneRoute`, with linked points and areas ignored; two lines are `SeveralRoutes` with both ids | PASS |
| 2 | "S07-3 AC2: …" (3): the shape is `PlaceHistory.onDate`'s on the run's date (a later placement for a later year); the mapped length is `lengthMeters` of it; before the route was drawn and after it was taken down, no shape and no length | PASS |
| 3 | "S07-3 AC3: …" (5): the last live row in D35's order whose date is none or on or before the run's date (the same day applies); a row dated after doesn't; ties by created, then id, no date first; deleted rows and rows with neither acres nor readable readings ignored; readings read tolerantly. QA: the same-day rule with a local time at 12:30 AM and 11:40 PM. Probe P17 (`<` for `<=`) caught | PASS |
| 4 | "S07-3 AC4: …" (3): Example A, 78 readings totaling 4,744 yards over 7.7 miles, is 170.2974… and "170.30"; `route_miles` before the mapped length; readable readings before the entered acres, the entered acres before none. Read against TPWD's Appendix L (fetched 2026-12-13): "Total yards of visibilities / number of 1/10mile stops +1 X Number of miles X 1,760 / 4,840 = Visible Acres", example "4,744 / 77 + 1 X 7.7 X 1,760 / 4,840 = 170.29 ac." The code divides by the readings (stops + 1), each reading being left plus right. QA: 77 instead of 78 would give 172.51; probes P1 (stops) and P2 (one side) caught. Readings of 0 yards: observation 2 | PASS |
| 5 | `herd_figures_test.dart`, "S07-3 AC5: …" (9): B, the runs 15.00, 12.00, 15.56 and the season 1,260 / 90 = 14.00 (not 14.19); C, "1 : 2.57" and "0.61", 72 identified, the 18 in the 90; D, the empty run "No deer counted" and the season 60.00; E, 14.00 from 1 of 2 counts, ratios over both (1 : 2.08, 0.44), the run without a route "No route"; F, 420, 420, 380 by the measurement in effect, 1,220 / 83 = 14.70, next year 380; G, no ratio, 3 and 0 kept, no fawns per doe, zero fawns 0.00; H, the season is the run; Dec 31 in 2026 and Jan 3 in 2027. Every number checked by hand against design 6.3 and Appendix L's "1,260 acres … divided by 90 … = one deer per 14.00 acres". QA: the year's edges as local times in four zones, absent figures, and two deer species kept apart. Probes P11 (empty runs left out), P12 and P13 (ratios swapped or over identified deer) and P20 (all deer over some acres) caught | PASS |
| 6 | "S07-3 AC6: …" (3), against AC6 as corrected on 2026-12-13: ratios in whole-number arithmetic, `(200a + b) ~/ 2b` (1 / 8 "0.13", 5 / 8 "0.63", 36 / 14 257, 22 / 36 61); acres per deer from the double's shortest decimal text, half up (2.675 gives "2.68" through the figure too, 1.005 gives 101); the season from unrounded sums (22.22, not 25.00). No `toStringAsFixed` and no `(value * 100).round()` below 1e15 in the code. QA: halves and just-under-halves in both functions; probes P3 (truncate), P4 (through a double's text) and P5 (`(value * 100).round()`), P6 (no round up) caught | PASS |
| 7 | "S07-3 AC7: …" (2) and `census_line_test.dart`'s AC7 test: an unknown class (`yearling`, and `adult` on a deer) is in the species' total and acres per deer and in no ratio, labeled "Other" (", 2 other"); an unknown species is in the survey's total, in no species' figures, and reads "unknown species" | PASS |
| 8 | "S07-3 AC8: …" (2): the ratios over the runs and the year's observations (20 bucks, 48 does, 26 fawns: "1 : 2.40", "0.54"), another year's observation left out; density unchanged; absent with no observation in the year. Probe P14 caught | PASS |
| 9 | `census_kinds_test.dart`, "S07-3 AC9: …" (2): 22:40 to 00:50 is 130 minutes, 21:00 to 21:00 is 0, 23:59 to 00:00 is 1, 20:00 to 05:40 is 580; none without both. `herd_figures_test.dart`: a season's miles added, runs without miles adding nothing, none with no miles. Probe P18 caught. The minutes are values, so the count across midnight reads the same in every zone (all four runs) | PASS |
| 10 | `count_lines_test.dart`, "S07-3 AC10: …" (2): lines of a species and class add up, deleted lines add nothing; no lines, nothing counted | PASS |
| 11 | "S07-3 AC11: …" (7): the four examples exactly (10 adds a line of 2; 6 lowers the 3 to 1; 2 deletes the 3 and lowers the 5 to 2; 0 deletes both); no change, no write; newest by `created_at`, then id; deleted lines and lines of 0 left alone; a rise from no lines; a target below 0 refused. Probe P15 (oldest first) caught | PASS |
| 12 | `census_validation_test.dart` (22): every field of "Fields and their rules" with its message, at both ends, one step past each, with too many decimals and with text; Temperature takes "-" ("-60", "-0"; "-61", "--5", "- 5" refused); an end time earlier than the start valid (each time checked alone); a stored value checked by its text. QA's `census_validation_qa_test.dart` (6): no other field takes a sign ("-0" refused by all of them), every range's ends again, decimals one step past in their last place, characters not code units. Probe P16 (every field signed) caught by QA's test only | PASS |
| 13 | `census_kinds_test.dart`, "S07-3 AC13: …" (3): the three catalog keys give count, observation and harvest; any other key and null none; `spotlight`, `incidental`, `custom` and an unknown method give count, observation, other survey, other survey; a live harvest row the harvest; neither row, or only deleted ones, plain | PASS |
| 14 | "S07-3 AC14: …" (3): a live entry with a live spotlight survey and no end is in progress; no value (null or empty) none; no entry, a deleted entry, a plain entry, a deleted survey, an observation, another survey and a count with an end time all "clear". Probe P19 caught | PASS |
| 15 | `census_amount_test.dart` (4): 1 for a count, an observation or another survey under `each`; the number harvested under `head` or `each`; a count's miles under `miles`, half up to two decimals (2.675 gives 2.68); none otherwise | PASS |
| 16 | `census_line_test.dart` (12): "90 white-tailed deer: 14 bucks, 36 does, 22 fawns, 18 unidentified; 2 feral hogs; 1 coyote"; the singular after 1 ("1 buck", "1 coyote", "1 duck"); ties by name, a class of 0 left out; a one-class species as its total; ", 2 other"; a custom species as typed; "Nothing counted"; the harvest line "White-tailed deer · Buck · 3.5 years · 142 lb", "12 mourning doves", parts left out with their " · ", the sex as the species' label ("Gobbler", "Boar") or "Male" and "Female". Two unknown species: observation 3 | PASS |
| 17 | `assets/catalog/references.json`: version 2, `updated` 2026-12-12, version 1's three first and unchanged, then the five. QA's script: each id, title, address (with `B` and `P` written out, `#page=35`, `#page=3` and Appendix M's last `%20`), publisher and `retrievedOn` equal to the architect's table; longest title 133. `references_test.dart`'s S07-3 AC17 group (3) pins the same and every id in `ReferenceIds`. The v1 fixture (`test/core/catalog/fixtures/references_v1.json`) is byte for byte the file at `2363380`. The changed pins (`references_test.dart`, `references_qa_test.dart`, `data_file_format_test.dart`), read line by line: version 1's checks (version, `updated`, exactly the three, every link on `comptroller.texas.gov`, title 117, S02-22's hash) now read the fixture; the bundled file gains its own pins (version 2, first three unchanged, TPWD links on `tpwd.texas.gov`, 133); each change has a dated "S07-3 (2026-12-12)" comment; no assertion dropped. QA fetched Appendices A, L and M from their addresses: each is a PDF (HTTP 200) | PASS |
| 18 | `layers_test.dart`, "S07-3 AC18: …": the eight files of `core/domain/census/` checked by `domainViolations` (no Flutter, Drift or `dart:ui`, nothing outside `core/domain/`, no `DateTime.now()` or `toLocal()`), and the check proved on four breaks. QA read every import (only `dart:convert`, `package:intl` and `core/domain/` files) and found no `toUtc`, `timeZoneOffset`, `timeZoneName` or local `DateTime(…)` constructor either. The scan itself doesn't look for those: observation 5 | PASS |
| 19 | `species_test.dart` (domain), "S07-3 AC19: …" (5): white-tailed deer with no rows; mule deer when white-tailed is unlisted; the file's order over the rows'; custom species after the file's, by name; the file's first such species when no listed one qualifies; read from the group's fact (hogs given `herdFigures`). QA: `antlers` and `lactation` don't count; probes P7, P8 and P9 caught (P7 by QA's test only) | PASS |

**What the brief asked to check.**

- **Examples A to H against design 6.3 and TPWD's formula.** Each number
  as printed (AC4, AC5). TPWD's own figures were read in Appendix L as
  fetched on 2026-12-13: the formula, its example (170.29, which the app
  rounds to 170.30, design 5 and the release notes' point 3) and the
  pooled 14.00; Appendix M's "divide the number of identified does by the
  number of identified bucks" and its 2.50 and 0.60.
- **The rounding (AC6 as corrected).** 2.675 gives 2.68 through
  `hundredthsHalfUp` and through a figure of 10.7 acres over 4 deer; 1 / 8
  gives 0.13 and 5 / 8 gives 0.63, as ratios and as acres per deer.
- **The edge cases.** Zero deer (one run and every run), zero does, zero
  bucks, a single run (Example H), no route, no visible acres, unidentified
  deer only, an unknown class and species, two deer species, and the
  year's boundaries (Dec 31 at 11:40 PM, Jan 1 at 12:30 AM, Jan 3) as
  local times: all as the design says.
- **The validations at both ends and one past; only Temperature takes a
  "-".** AC12's tests and QA's; "-0" is 0 for Temperature and refused
  everywhere else.
- **Purity (AC18).** As above.
- **The probes** ("Probes", below): the tests catch a wrong formula, a
  wrong rounding and a wrong main species.
- **Other time zones.** The census tests, with QA's, pass in
  `Australia/Sydney`, `America/Chicago` and `Pacific/Kiritimati` (118
  each), and the census year probe (P10) fails in the first two, as it
  should.
- **The references (AC17).** As above.

**Probes.** Each changed one line of `app/lib/core/domain/census/`, ran
`flutter test test/core/domain/census` (in UTC; P10 also in Sydney and
Chicago) and was restored with `git checkout`. "Caught" names the files
with a failing test.

| # | The change | Caught by |
| --- | --- | --- |
| P1 | Readings divided by the stops (readings − 1) | `route_rules_test.dart` (2), QA's (2) |
| P2 | Half the width (one side) | `route_rules_test.dart` (2), QA's (2) |
| P3 | Ratios truncated, `(100a) ~/ b` | `herd_figures_test.dart` (1), QA's (3) |
| P4 | Ratios through `toStringAsFixed(2)` of the double | QA's `herd_figures_qa_test.dart` only (57 / 200, 29 / 200, 29 / 100) |
| P5 | Acres per deer by `(value * 100).round()` | `herd_figures_test.dart` (1), QA's (1) |
| P6 | Acres per deer never rounded up | five files (7 tests) |
| P7 | Main species by `antlers` instead of `herdFigures` | QA's `species_qa_test.dart` only (2) |
| P8 | Main species: the first listed, whatever its group | `species_test.dart` (3), QA's (3) |
| P9 | Main species: the listed species skipped | `species_test.dart` (2), QA's (2) |
| P10 | Census year as `date.toUtc().year` | QA's `herd_figures_qa_test.dart` only, in Sydney and Chicago (in UTC nothing can see it) |
| P11 | Runs with no deer leave their acres out | `herd_figures_test.dart` (1), QA's (3) |
| P12 | Bucks over does | `herd_figures_test.dart` (4), QA's (2) |
| P13 | Fawns over does and bucks | `herd_figures_test.dart` (4), QA's (1) |
| P14 | The observations left out of the daylight ratios | `herd_figures_test.dart` (1) |
| P15 | Lines lowered oldest first | `count_lines_test.dart` (4) |
| P16 | Every whole-number field takes a "-" | QA's `census_validation_qa_test.dart` only (1) |
| P17 | A measurement dated the run's day doesn't apply | `route_rules_test.dart` (1), QA's (1) |
| P18 | Run length as `(end − start).abs()` | `census_kinds_test.dart` (1) |
| P19 | A count with an end time still in progress | `census_kinds_test.dart` (1) |
| P20 | All the deer over the acres of some runs | `herd_figures_test.dart` (1), QA's (1) |

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. AC6's two sentences couldn't both hold; built `hundredthsHalfUp` on the shortest decimal text and `(200a + b) ~/ 2b` for ratios; `practice_progress.dart` unchanged | **Agreed**, and settled by the main session's correction of AC6 (2026-12-13). Design 6.3's "Rounding" still says "acres per deer as `practice_progress.dart` rounds hundredths": observation 4 |
| 2. A time out of range has no text in the field table; `countTimeError` returns "Enter a time of day" for the repository, no form shows it | **Agreed.** The picker can't make one (D11's second check only); the text follows the table's pattern and no story quotes another |
| 3. Temperature alone reads one "-": "-0" is 0, "--5" and "- 5" refused; empty optional fields valid; "Number harvested" empty is its range message; visible acres empty valid here | **Agreed**: the architect's note under "Fields and their rules". QA confirmed every other field, whole or decimal, refuses "-0". Whether the measurement editor requires acres is S07-6's (its AC) |
| 4. Acres from readings need miles (with readings and no miles, the entered acres, else none); "No route" when no run has a route, "No visible acres for this route" when one has a route but none has acres, then "No deer counted" | **Agreed.** It is rules 4 and 5 and design 6.3's three reasons; a run with a route and no measurement on its date is design 6.6's "a route with no measurement on its date". Readings of 0 yards: observation 2 |
| 5. The daylight ratios are present when the year has any incidental observation, whatever species it counted | **Agreed**: design 6.3 says "when the year has any". For a species the observations didn't count, the line repeats the spotlight ratios; whether S07-12 shows it then is S07-12's to word |
| 6. Classes the labels don't name as one "N other" at the end; a one-class or unknown species as its total; ties by name, then key | **Agreed** with "Texts and labels" (", 2 other"; "Songbirds: 12"). Observation 3 for a survey with two unknown species |
| Dependency on S07-1: the rules take their own plain values (`CountLine`, `VisibilityMeasurement`, `SurveyDetail`, `HarvestDetail`, `ActiveRunEntry`, `PropertySpecies`, `SpotlightRun`, `IncidentalObservation`), which S07-4 maps rows to; a clash with `census_records.dart` is renamed when both are imported | **Agreed in principle**, and the clash is real: S07-1's work in progress declares `PropertySpecies` (the drift table) and `VisibilityReading` (the same typedef as `route_rules.dart`'s), and its own constants for the stored words S07-2 and S07-3 name. Observation 1 |
| Not here: 6.6's advice (S07-6 on), `census.activeRun`'s key (S07-9), Q258's `measurements` rules (S07-4, S07-11) | **Agreed**, as the story's notes say |
| The census tests pass in `TZ=Australia/Sydney` (94) | **Confirmed**: 94 before QA's tests, 118 with them, in three zones besides UTC |

### Defects (round 1)

None.

### Observations (round 1)

1. **S07-1's names meet S07-2's and S07-3's (for S07-1 and S07-4; the
   main session when it merges S07-1).** Read only, in Developer 1's
   worktree (`dev-s07-1`), on 2026-12-13; it may change before S07-1 is
   handed off.
   - `core/data/tables/property_species.dart` declares the drift table
     `class PropertySpecies extends Table` (row class
     `PropertySpeciesRow`), and S07-2 declares the domain value
     `PropertySpecies` in `core/domain/census/species.dart`, which
     `core/catalog/species.dart` re-exports. Any file that imports both,
     such as `core/data/census_mappers.dart` or S07-4's
     `property_species_repository.dart`, gets an ambiguous name. One of the
     two needs a prefix, `hide` or a new name; renaming the domain value
     (for example `PropertySpeciesChoice`) is cheapest now, before S07-5
     and S07-9 use it.
   - S07-1's `core/domain/census/census_records.dart` declares `typedef
     VisibilityReading = ({num left, num right})`, the same typedef as
     `route_rules.dart`'s. Two declarations in one folder are an ambiguous
     import wherever both files are imported. One should be deleted and
     the other imported.
   - The stored words get a second set of constants: S07-1's
     `CensusMethods`, `CensusClassKeys` and `HarvestSexes` beside S07-3's
     `SurveyMethods` and `HarvestSex` and S07-2's `CountClasses`. Stored
     words are permanent (D6) and `wire_names_test.dart` pins them; one
     set, used by the mappers and the rules, keeps them from drifting.
     Suggest S07-4 (or S07-1, if it lands second) keeps one of each.
   - No clash: `CountLine` (S07-1's is `CensusCountLine`),
     `SurveyDetail` and `HarvestDetail` (S07-1's are `CensusSurveyInfo` and
     `HarvestInfo`), `VisibilityMeasurement` (`RouteVisibilityInfo`),
     `SpotlightRun`, `IncidentalObservation` and `ActiveRunEntry`.
2. **Readings of 0 yards give 0 visible acres and acres per deer "0.00"
   (for the architect).** A reading may be 0 ("Fields and their rules", 0
   to 999), so a measurement whose readings are all 0 is readable and
   says something: rule 5 gives 0 acres, and the run's acres per deer is
   "0.00" rather than absent. Entered acres can't be 0 (the field and S07-1's
   CHECK say over 0). Design 6.3 says the figure is absent "when no run
   has acres"; whether 0 acres is "no acres" isn't said. Nobody will mean
   it (a route along which no deer can be seen), but a half-entered
   readings list could start with zeros (Q260 writes stop by stop).
   Suggest reading 0 acres as no acres (absent, "No visible acres for this
   route"), or advice in S07-16. Pinned "(as built)" in
   `route_rules_qa_test.dart`.
3. **Two unknown species in one survey (for S07-7).** The tile's line
   gives each unknown key its own part: "3 unknown species; 2 unknown
   species". The Entry screen's text ("Unknown species: 3") has the same
   case. It happens only when rows arrive before their species (design
   6.10) or a later file's species meet this build. Suggest S07-7 add the
   unknown keys up into one part, or accept it.
4. **Design 6.3's "Rounding" still names `practice_progress.dart` (for the
   architect or the main session).** `docs/design/census.md`, "The
   figures", says acres per deer rounds "as `practice_progress.dart` rounds
   hundredths", which gives 2.67 for 2.675. The backlog's AC6 was corrected
   on 2026-12-13; the design should say the same, since later stories
   (S07-12, S07-13, S07-15) read it.
5. **The domain scan sees two of the time-zone reads (for a later
   story).** `test/support/import_rules.dart`'s `_domainBannedCalls`
   looks for `DateTime.now()` and `toLocal()` only. `toUtc()` on a local
   time, `timeZoneOffset`, `timeZoneName` and the local `DateTime(…)`
   constructor read the zone too. None is in `core/domain/census/` (QA read
   it), and QA's local-time tests catch a census year read in UTC in any
   zone but UTC (probe P10). Suggest the scan add `toUtc()`,
   `timeZoneOffset` and `timeZoneName`, with an allow-list for the
   domain's existing uses, when the next story touches it.
6. **A stale comment in `species_test.dart` (on touch).** The AC5 test's
   comment says "AC5's pattern, which AC3's two camel-case group keys break
   (the handoff names it for the analyst)". Since the correction of
   2026-12-13 they don't break it; the next story that changes the file
   can say "the strict pattern for the other group keys".

### For the owner (round 1)

Nothing to decide. The species list (O81) and Sprint 7's texts are still
for the owner's phone review before v0.7.0 ships ("Release conditions").
