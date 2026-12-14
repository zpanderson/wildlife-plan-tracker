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

## Round 2: S07-1, S07-4 and S07-17

On 2026-12-13, in its own git worktree
(`.claude/worktrees/qa-s07-r2`), at `sprint-07` commit `c9d143f`
("Merge S07-17 into sprint-07"), with Flutter 3.50.1 at `/opt/flutter`
and no Android SDK. The stories are `8ef4a15` (S07-1, merged as
`47d99b8`), `53d04b1` (S07-4, merged as `5c85d80`) and `b490ee6`
(S07-17, merged as `c9d143f`); `e9db419` is the main session's rename in
round 1's `species_qa_test.dart`. QA changed no file under `app/lib/`:
each probe changed one line and was restored with `git checkout`. A
developer was building S07-5 at the same time in its own worktree.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-1 Schema v7: the five census tables | 12 | 11 | 0 | 1 (AC12) | Done |
| S07-4 Saving, deleting and restoring a census record | 12 | 11 | 1 (AC11: D07-2) | 0 | Failed QA (D07-2 minor) |
| S07-17 Tolerant reads of `documents.size_bytes` | 3 | 3 | 0 | 0 | Failed QA (D07-1 minor; the definition of done) |

- **S07-1 is Done.** Every table, column, type, default, foreign key,
  CHECK and index is design 6.2's and 6.9's, the thirteen number CHECKs
  are Q250's (the architect's five wordings letter for letter, `count` to
  1,000,000,000), and the ten wind words are Q254's. QA probed every
  CHECK with raw SQL beyond AC6's cases (numbers as text, whole REALs,
  blobs, NaN, 2^63 − 1, '1e999', full-width digits): each did what its
  wording says. A v6 database and a v6 backup upgrade byte for byte; the
  upgraded schema equals a fresh one. The derived ids equal Python's
  `uuid5`. AC12 (v0.7.0 over v0.6.0 on the phone) is on the owner's list.
- **S07-4 fails on one minor defect, D07-2.** `HarvestRecordRepository
  .update` and `RouteVisibilityRepository.update` build their JSON
  (`jsonEncode`) before they run the rules, so a measure or a reading
  that isn't a finite number throws a `JsonUnsupportedObjectError`
  instead of `WriteRefused` `invalid` (AC11). Nothing is written (the
  transaction rolls back, as QA checked, through `CensusService.update`
  too), and no form can give such a number; the add paths refuse it
  correctly. Everything else holds: one transaction per save, taps as
  lines with undo and the 9,999 limit, D3's delete and restore, the
  one-query summaries, the feature's new restore, the history. Of 24
  one-line probes of its code, the developer's tests caught 18; QA's
  tests catch five more, and one changes nothing (P4).
- **S07-17 fails on one minor defect, D07-1.** Its three criteria pass:
  every read of `documents` (and the sweep, the backfill and the report)
  goes through one tolerant reader, and QA's twelve more raw values each
  read as their bytes or null. But the committed v7 schema dump,
  `drift_schemas/app_database/drift_schema_v7.json`, was written by
  S07-1 before S07-17 gave `size_bytes` its converter, so `dart run
  drift_dev make-migrations` now exits 255 ("A schema for version 7 …
  already exists and differs from the current schema"). Regenerating it
  changes five lines of that file and nothing else. The table's SQL is
  unchanged, and there is no new schema version.
- **Observations 7 to 12** are new; none blocks a story.
- QA added 30 tests in nine new QA files (T1), three of them skipped
  with their defect's ID; none is "(as built)". Round 1's 24 QA tests
  still pass, `species_qa_test.dart` with the main session's rename
  (`e9db419`: eight `PropertySpecies(` to `PropertySpeciesChoice(`, nothing
  else, which QA checked by diff).

### Results of analyze and test (round 2)

Run from `app/` after `flutter pub get`.

| Check | Result |
| --- | --- |
| `dart run build_runner build --delete-conflicting-outputs` | Wrote nothing new: `git status` clean afterwards (before QA's tests) |
| `dart run drift_dev make-migrations` | **Exit 255**: the committed v7 dump differs from the current schema (D07-1). With the dump deleted and made again, only `drift_schema_v7.json` changes (five lines: `size_bytes`' `type_converter`); `database.steps.dart` and the generated schema tests don't. QA restored the file with `git checkout` |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --set-exit-if-changed lib test tool` | 1,300 files, 0 changed (with QA's tests; 1,291 before them) |
| The stories' test files with QA's (`qa-s07-r2-focused-files.txt`: 25 files and `test/core/domain/census`) in UTC and in `TZ=America/Chicago` | All passed in both: 381 passed, 3 skipped (QA's D07-1 and D07-2 tests) |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | **11,004 passed, 15 skipped, 4 failed** (797 files), each shard alone, no hang. The 4 failures are `restore_kill_round6a_qa_test.dart`'s, an artifact of the run's temporary folder in memory (observation 12): the file alone with its temporary folder on disk passes (6 passed), and with it in `/dev/shm` fails the same 4. With that file counted as passing, every test passes; the 15 skips are round 1's 12 and QA's 3 (D07-1, D07-2) |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run`) | Files | Passed | Skipped | Failed | Time | QA's round 2 files in it |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 266 | 3,326 | 7 | 4 (`restore_kill_round6a_qa_test.dart`, observation 12) | 15:50 | `census_mappers_qa_test.dart`, `feature_service_qa_test.dart`, `stored_size_bytes_qa_test.dart` |
| 2 | 266 | 3,949 | 4 | 0 | 16:17 | `census_count_repository_qa_test.dart`, `census_survey_repository_qa_test.dart`, `harvest_record_repository_qa_test.dart`, `migration_v6_to_v7_qa_test.dart` |
| 3 | 265 | 3,729 | 4 | 0 | 14:38 | `census_service_qa_test.dart`, `route_visibility_repository_qa_test.dart` |
| All | 797 | 11,004 | 15 | 4 | 46:45, one after another | 9 files, 30 tests |

The developer's handoffs gave, before QA's tests and with other file
splits, 10,908 (S07-17) and 10,945 (S07-4) passed; the shards move files
as QA's nine are added, so only the totals compare.

**The disk.** The cloud machine's disk had 0.2 to 0.3 GB free during
this round (shared by every worktree), and QA's first run of the
stories' files in Chicago time stopped with "No space left on device"
while compiling. QA stopped that run by its PIDs and ran everything
after it, the shards included, with `TMPDIR` in `/dev/shm` (memory),
which the compiler's files then used instead. That made one existing
test file fail (observation 12); QA ran it again on disk once space was
free (0.85 GB the next day): 6 passed. The main session may want
to clear old agent worktrees (`.claude/worktrees/agent-*`, 38 GB with the
others) before the next runs.

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-s07-r2-shard1.log` to `qa-s07-r2-shard3.log`, with
  `qa-s07-r2-shardk-files.txt`, `.start` and `.end` for each shard;
  `qa-s07-r2-run-shards.sh` ran them one after the other;
- `qa-s07-r2-analyze.log`, `qa-s07-r2-format.log`,
  `qa-s07-r2-codegen.log`, `qa-s07-r2-make-migrations.log` (the exit 255)
  and `qa-s07-r2-dump/` (the committed and the current dumps);
- `qa-s07-r2-focused-utc.log` (before QA's last tests: 377 passed, 3
  skipped), `qa-s07-r2-focused-utc2.log` and
  `qa-s07-r2-focused-chicago.log` (381 and 3 each);
- `qa-s07-r2-probes.tsv`, `qa-s07-r2-probes.log` and
  `qa-s07-r2-probe-P1.log` to `-P24.log`; the retest of the five that
  survived, `qa-s07-r2-probes-retest.tsv` and `.log`;
- `qa-s07-r2-restore-kill-tmp.log` and `qa-s07-r2-restore-kill-shm.log`
  (observation 12).

QA added 30 tests (27 run, 3 skipped with their defect's ID), all
formatted, filed by unit (T1), importing no test file (T2):

- `test/drift/app_database/migration_v6_to_v7_qa_test.dart` (8, one
  skipped): the architect's five CHECK wordings letter for letter; INTEGER
  columns with '12', ' 12 ', 5.0, −0.0, '1000000000' taken as integers and
  '1.5', '1e3x', a blob, 1,000,000,001, 2^63 − 1, −1, '−1', NaN (bound as
  NULL) and NULL refused by `count`, and every survey column one past
  each end, as text, as a fraction, as a blob and −∞; REAL columns with
  '5.5', 0, '1000' and 5e−324 taken and 'abc', '', '1e999', a blob, a value
  just past the top (as a number and as text) and −1 refused, 0, −0.0 and
  '0' refused where the range is over 0; the open lists taking any word
  ('cameraTrap', 'treeStand', 'NNE', 'Calm', 'yearling', 'hogDressed',
  'reptile') and `sex` refusing 'Male', 'MALE', ' male', 'male ', 'm';
  `effective_from` taking '2026-02-30', '0000-00-00' and '9999-99-99' (the
  shape only) and refusing full-width digits, spaces, '2026-09-1',
  '+2026-09-01' and 20260901; `measurements` an object whatever its
  values, `readings` any valid JSON; the upgraded file's CREATE statements
  against a fresh one's; and, skipped with D07-1, the v7 dump recording
  `size_bytes`' converter.
- `test/core/data/census_mappers_qa_test.dart` (1): rows of a later build
  written raw (an unknown method, `observed_from`, wind word, class, age
  class, weight kind, group and species; '1290' and '7' as text in
  INTEGER columns; a count of 1,000,000,000; measures of 1e999, "eight",
  −2 and null; eight unreadable or odd reading lists; '2026-02-30'; a
  custom key with no name) read through `surveyFor`, `getSurvey`,
  `linesFor`, `recordFor`, `measurementsFor`, `speciesFor` and
  `getSummaries` with nothing thrown and every word kept.
- `test/core/data/census_service_qa_test.dart` (4): a count of 10,000 in
  `add` after the entry and the survey are written leaves no row; an
  update whose survey was deleted elsewhere is `gone` with the entry's
  changed notes and links rolled back; an entry's observers stored over
  100 characters never stop a Save of its notes and the survey's
  temperature; `start` without a start minute, counts on a harvest and a
  changed method are `ArgumentError`s writing nothing.
- `test/core/data/census_count_repository_qa_test.dart` (4): a tap to
  9,999 taken and the next refused; "Set the count" at 9,999, 0, 10,000
  and −1; a Save that would pass 9,999 with another phone's lines
  refused, one landing on 9,999 taken; an undo twice, and an undo or a
  tap after the entry's delete, `gone`.
- `test/core/data/census_survey_repository_qa_test.dart` (3): the one
  query leaves out a deleted entry, a survey deleted apart from its live
  entry, a deleted harvest record, a plain entry and an unknown id, gives
  a survey whose lines were all undone empty totals, sums unknown keys;
  a live survey or harvest record whose entry is deleted is not there;
  1,500 entries in one SELECT (past SQLite's 999 variables) and an empty
  list.
- `test/core/data/harvest_record_repository_qa_test.dart` (4, one
  skipped): a measure of ±∞ or NaN refused on an add; on an update
  (skipped, D07-2); an age or a weight of NaN or ∞ refused, never stored
  as NULL; a Save of the age class alone or the weight kind alone writes
  its whole group over another writer's age and weight.
- `test/core/data/route_visibility_repository_qa_test.dart` (4, one
  skipped): readings, acres or miles of NaN or ∞ refused on an add; acres
  or miles on an update; readings on an update (skipped, D07-2); after
  the first measurement is deleted the next is a UUID v4.
- `test/core/data/feature_service_qa_test.dart` (1): a measurement
  deleted before its route stays deleted when the route is restored; a
  second restore, and the restore of an older delete, bring nothing back.
- `test/core/data/stored_size_bytes_qa_test.dart` (1): twelve more raw
  values (' 12 ', '0x10', '−0', −0.0, 'Infinity', 1e20, −2^63, 2^63 − 1,
  NaN, an empty blob, '12abc', Arabic-Indic digits), each checked with
  `typeof` as stored, then read through `getById`, `watchForProperty`,
  `allIncludingDeleted` (the sweep's read), `withoutContentHash` (the
  backfill's), `documentsFor` and `watchItemsForEntry`: the bytes for a
  whole number of zero or more (12, 0, 0, 2^63 − 1), null otherwise, the
  row intact and the stored value unchanged.

**"(as built)" tests that remain (T3).** One, from round 1, unchanged:
`route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built,
observation 2): …" (readings of 0 yards give 0 acres). It stays until the
architect answers observation 2. Round 2 adds none.

### S07-1 Schema v7: the five census tables

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `migration_v6_to_v7_test.dart`, "S07-1 AC1 to AC4: a fresh database is version 7, …", read and run: `PRAGMA table_info` gives every column's type, NOT NULL and default (the common six and `property_id`, `log_entry_id`, `method` NOT NULL; the ten others NULL), `foreign_key_list` the two keys, the table's SQL exactly its CHECKs (method not blank and the five number CHECKs, so no list CHECK), no UNIQUE, and the two indexes with their columns. QA read `tables/census_surveys.dart` against design 6.2's table and AC1. QA: `method`, `observed_from` and `wind_direction` take any word | PASS |
| 2 | Same test: `count` INTEGER NOT NULL, the two keys not blank, the index `census_counts_survey` on `survey_id`, foreign keys to `properties` and `census_surveys`. QA: `class_key` 'yearling' and `species_key` 'custom.not-a-uuid' taken; spaces, tabs and line breaks refused | PASS |
| 3 | Same test, and "S07-1 AC3: a harvest record with no quantity and no measurements takes 1 and {}". QA: `sex` refuses 'Male', 'MALE', ' male', 'male ', 'm'; `measurements` refuses '[{}]', '"{}"', '{', '{}{}', 'NaN' and takes an object of any values | PASS |
| 4 | Same test. `effective_from`'s CHECK is the placements' and the boundaries' GLOB, character for character (QA compared `map_feature_placements.dart` and `property_boundaries.dart`). QA: other shapes refused, '2026-02-30' taken (reading 4) | PASS |
| 5 | "S07-1 AC5 (D63): …": thirteen number columns, each named by exactly one CHECK that states its type and range, every CHECK one column; "S07-1 AC5: the ranges …" pins each range. QA: the architect's five wordings (Q250) are in `sqlite_master` letter for letter, and the thirteen ranges equal Q250's table as QA read the table files | PASS |
| 6 | "S07-1 AC6: each CHECK, one test each" (22, one per CHECK: text, a fraction, both sides out of range, ±∞, blanks, invalid JSON, a JSON array, other date shapes refused; NULL and both ends taken; each stored as its type) and "S07-1 AC6: the cases cover every CHECK of the five tables once". QA's raw probes, above, found no CHECK that takes what its wording refuses | PASS |
| 7 | `table_registry_test.dart` and `wire_names_test.dart`, read and run. QA read the five `TableSpec`s against AC7 and design 6.2: set once exactly `id`, `created_*`, `property_id`, `log_entry_id`, `survey_id`, `map_feature_id`, `method`, `census_counts.species_key` and `class_key`, `property_species.species_key` (`harvest_records.species_key` shared, as 6.2 says); groups `{age_years, age_class}`, `{weight_lb, weight_kind}`, `{visible_acres, readings, route_miles}`; history on for `census_surveys` and `harvest_records`, `count` alone for lines, the date and the three measurement columns for `route_visibility` (not `notes`), none for `property_species`; and 6.2's rules each as a `RowRule` (derived ids, the entry's property, activity `census`, one of the two, the entry's and the survey's `deleted_at`, a line of the same property, the ignored measurement, a custom key has a name, never deleted). The ten wind words are Q254's, in order; every list matches its constants; no CHECK lists a word but `sex`. Probe P23 (history off) caught | PASS |
| 8 | `ids_test.dart`, "S07-1 AC8: …" (5). QA computed the nine pinned values again with Python 3's `uuid.uuid5` in the app's namespace with the netstring name (`derivedIdName`): all equal | PASS |
| 9 | `census_mappers_test.dart` (S07-1 AC9, 8) and `census_records_test.dart` (5). QA's raw-SQL rows through every repository read, above. The developer's readings 1 and 2 hold: a reading list with a negative, an infinite or a third number reads as "no readings", a measure of 1e999 or text as "not recorded", both kept | PASS |
| 10 | "S07-1 AC10: …" (4): a v6 file with a row or more in each of its 21 tables upgrades byte for byte (storage class and hex), the five tables empty, `foreign_key_check` and `integrity_check` pass, drift's `migrateAndValidate` for 6 to 7, `schemaShape` equal to a fresh one's, the CHECKs hold on the upgraded file. QA read `_from6To7`: five tables and seven indexes from `Schema7`, nothing else. QA: the upgraded file's 12 new objects have a fresh database's CREATE statements (spaces and quotes aside: drift's snapshot writes `properties(id)` and `PRIMARY KEY(id)`), and every v6 object's statement is unchanged | PASS |
| 11 | "S07-1 AC11: a schema 6 backup is upgraded through from6To7 …" (a real v6 zip restored, every row and file as it was) and `backup_test.dart`'s "S07-1 AC11: a schema 7 manifest checked by an app whose newest schema is 6 …" (refused as newer; this build reads 6 and 7; `format` 1) | PASS |
| 12 | `[manual]`: v0.7.0 over v0.6.0 on the owner's phone | Needs device (owner's list) |

**What the brief asked to check.**

- **The CHECKs probed directly** (text, fractions, out of range, both
  ends, NULL): the developer's 22 CHECK tests and QA's raw probes, above. Three
  things they show: SQLite's INTEGER affinity stores '12' and ' 12 ' as
  12 and 5.0 as 5, so the CHECK sees an integer (reading 3); NaN is bound
  as NULL, so a nullable number column takes it as NULL and `count`
  refuses it; and a blob passes a TEXT key's CHECK (observation 11).
- **The version pins** (6 to 7) in 17 test files, read in `8ef4a15`:
  each is the version, with a dated "S07-1 (2026-12-12)" comment;
  "newer" became 8; the recheck test's 12 statements became 13 (one more
  `user_version` write). QA counted each file's removed and added
  `expect`s and tests: equal in every one, so no assertion was dropped
  (`row_writer_test.dart` and `table_registry_test.dart` gain the census
  tables).

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. Readings with a negative or infinite yard count read as "no readings" (6.2 says "pairs of numbers") | **Agreed.** A yard count below 0 or infinite isn't a reading, and rule 5 would give nonsense acres from it. It is read, kept and never rewritten (D16), and S07-16 writes only valid stops (Q260) |
| 2. A measure is a number only when finite; `true`, text, null, lists and 1e999 are "not recorded" and kept | **Agreed.** SQLite's `json_valid` takes `1e999`, which Dart decodes as infinity; reading it as "not recorded" is 6.2's row for "a value that isn't a number" |
| 3. INTEGER columns accept text like '12' | **Agreed, and harmless.** SQLite stores it as the integer 12 before the CHECK runs (QA: `typeof` is `integer`), so nothing distinguishable is stored. '1.5' and '1e3x' stay text or REAL and are refused |
| 4. `effective_from` accepts '2026-02-30' | **Agreed.** AC4 asks for the placements' date shape, which is the same GLOB. The mapper keeps the text, `RouteVisibilityInfo.effectiveFrom` reads it as null with `unreadableDate` set, and the rules compare the stored text, so it sorts between Feb 28 and Mar 1. One reading for S07-6: observation 7 |
| The stored words in `census_records.dart` as the one list | **Agreed**, and done by S07-4 (below) |

### S07-4 Saving, deleting and restoring a census record

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `census_service_test.dart`, "S07-4 AC1" (4), read and run: the entry through `EntryService.add` (activity `census`, the logged position and time), the survey with its derived id and the entry's property, the links, a UUID v4 line per count above zero, photos and documents; a harvest record; refused values write nothing; a later throw rolls back. QA read `add`: one `db.transaction` around `EntryService.add` and the detail row. QA: a count of 10,000 refused after the entry and survey are written leaves nothing. Probe P1 (no transaction) caught | PASS |
| 2 | "S07-4 AC2" (5): the derived id, no entry field changed (history and row), the other kind and another method refused (`invalid`), a plain entry refused, a deleted entry `gone`, an existing derived row read and updated. Probes P15 (activity not checked), P22 (method not checked) and P24 (the other kind not checked) caught. Reading 1, below | PASS |
| 3 | "S07-4 AC3" (6) and the harvest and measurement repositories' AC3 tests. QA: a stored entry value out of shape never stops a Save of another field; a Save of the age class or weight kind alone writes its whole group; an update whose survey was deleted elsewhere is `gone` with the entry's changed fields rolled back. Probes P13 (the survey written whole), P14 (the entry written whole), P16 (all entry rules run), P17 and P26 (a group not written whole) caught, the last three by QA's tests only | PASS |
| 4 | "S07-4 AC4" (2): another phone's lines kept and added; a fall against the lines as stored, never below zero. QA: a Save that would take the pair past 9,999 with another phone's lines refused, one landing on 9,999 taken. Probes P6 (no floor at zero) and P7 (the form's number written as the total) caught | PASS |
| 5 | "S07-4 AC5" (4) and `census_count_repository_test.dart`'s tap test. QA read `addTap`: one insert in a transaction after reading the survey and the pair's lines. QA: 9,999 by a tap, then refused; "Set the count" at both ends and one past each; an undo twice, or after the entry's delete, `gone`. Probes P2 (undo writes nothing) and P5 (no limit on a tap) caught. Reading 2, below | PASS |
| 6 | `entry_service_test.dart`, "S07-4 AC6" (3): one `deleted_at` for the entry, survey, live lines, photos and documents; restore brings back exactly those (the undone line keeps its own time); delete, restore twice for a survey and for a harvest; an earlier delete's restore after a second brings nothing back. Probes P3 (lines not restored), P20 (survey not restored) and P21 (harvest not deleted) caught. P4 (every line of the survey deleted, undone ones too) changes nothing: `RowWriter.softDelete` skips a deleted row, so an undone line keeps its time | PASS |
| 7 | `census_survey_repository_test.dart`, "S07-4 AC7" (2): every total and harvest summary from live rows, one SELECT (counted with a `QueryInterceptor`), a stream that reruns on a tap. QA read the query: one `UNION ALL` over surveys with their live lines and harvest records, both joined to live entries, ids as one JSON list. QA: 1,500 entries in one SELECT; what is left out (above); a live detail row of a deleted entry not there. No screen reads lines (`lib/features/` names none of the census repositories). Probes P8 (deleted lines summed) caught; P9 and P25 (deleted entries' rows) caught by QA's test only | PASS |
| 8 | `feature_service_test.dart`, "S07-4 AC8" (2): the route's measurements take its `deleted_at` and its restore brings them back; "No longer there" leaves them live. QA: a measurement deleted before the route stays deleted; a second restore brings nothing. Probes P10 and P11 caught | PASS |
| 9 | `route_visibility_repository_test.dart` (4): the first measurement's derived id, later ones UUID v4, add, update (D41, the group whole), soft delete, a feature that isn't a line of the property refused, a deleted route `gone`. QA: after the first is deleted, the next is a UUID v4. Probe P12 (always the derived id) caught. Reading 3, below | PASS |
| 10 | `property_species_repository_test.dart` (4): listed 1 and 0 on the derived id, never deleted; a custom species `custom.` and a UUID v4, its name and group, listed 1; a rename writes name and group only; no name, a name over 60 and renaming a catalog species refused | PASS |
| 11 | Each repository's AC11 test and `census_service_test.dart`'s "S07-4 AC11" (2: the amount never rewritten; a stored value out of range never stops a Save of another field). **D07-2:** a measure or a reading that isn't a finite number is refused as `invalid` on an add, but on an update `HarvestRecordRepository.update` and `RouteVisibilityRepository.update` throw a `JsonUnsupportedObjectError` (QA's two skipped tests) | **FAIL** (D07-2) |
| 12 | One test each in the survey, harvest, count and visibility repositories' files: each changed shared field, a line's `count`, a measurement's date and values (not its notes) in `changes`. Probe P23 caught | PASS |

**What the brief asked to check.**

- **One transaction per save.** `add`, `addDetail`, `update` and each
  repository write are one `db.transaction`; QA's probes P1 and the
  rolled-back update show it.
- **Taps as count lines.** The difference, undo, and 9,999 at the edge:
  AC4 and AC5 above.
- **Delete and restore with the entry (D3)**, and **the feature's new
  restore** with its measurements: AC6 and AC8 above.
- **The one-query summaries:** AC7 above.
- **History rows:** AC12 above.
- **The clean-up.** The stored words have one home: `lib/` declares each
  word, `VisibilityReading` and `readVisibilityReadings` once, in
  `census_records.dart` (QA searched `lib/`); `route_rules.dart` re-exports
  the two, and the one it deleted read readings the same way. The domain
  value is `PropertySpeciesChoice`; the table class `PropertySpecies`
  keeps the stored name `property_species`. Round 1's 24 QA tests pass.
- **The probes**, below.

**Probes.** Each changed one line of `app/lib/core/data/`, ran the files
named and was restored with `git checkout`. P1 to P24 ran first; the five
that survived were run again (P9, P16, P17) or added (P25, P26) after QA's
last tests.

| # | The change | Caught by |
| --- | --- | --- |
| P1 | `CensusService.add` without its transaction | `census_service_test.dart` (1), QA's (1) |
| P2 | `undoTap` writes nothing | `census_service_test.dart`, `entry_service_test.dart`, QA's count test (1 each) |
| P3 | A restore brings back no line | `entry_service_test.dart` (2) |
| P4 | An entry's delete takes every line, undone ones too | None: equivalent (`RowWriter.softDelete` skips a deleted row) |
| P5 | A tap has no limit | `census_count_repository_test.dart`, `census_service_test.dart`, QA's (1 each) |
| P6 | A Save's fall below zero not stopped at zero | `census_service_test.dart` (1) |
| P7 | A Save writes the form's number as the total | `census_service_test.dart` (2), `census_count_repository_test.dart` (1), QA's (1) |
| P8 | The summaries add deleted lines | `census_survey_repository_test.dart` (1), QA's (1) |
| P9 | The summaries read surveys of deleted entries | QA's `census_survey_repository_qa_test.dart` only |
| P10 | A feature's restore leaves its measurements deleted | `feature_service_test.dart` (1), QA's (1) |
| P11 | A feature's delete leaves its measurements live | `feature_service_test.dart` (1), QA's (1) |
| P12 | Every measurement takes the derived id | `route_visibility_repository_test.dart` (1), QA's (1) |
| P13 | A survey's update writes every field the form shows | `census_service_test.dart` (2) |
| P14 | The entry's update writes every field the form shows | `census_service_test.dart` (1) |
| P15 | A detail row on an entry that isn't `census` | `census_service_test.dart` (1) |
| P16 | Every entry rule runs on a Save, not only the changed fields' | QA's `census_service_qa_test.dart` only |
| P17 | The age class alone doesn't write the age group | QA's `harvest_record_repository_qa_test.dart` only |
| P18 | The converter reads −1 (the unknown sentinel) as a size | `stored_size_bytes_test.dart`, QA's, `report_service_test.dart` (2) |
| P19 | `size_bytes` read as drift's int | `stored_size_bytes_test.dart`, QA's, `report_service_test.dart` (2) |
| P20 | An entry's restore leaves its survey deleted | `entry_service_test.dart` (2) |
| P21 | An entry's delete leaves its harvest record live | `entry_service_test.dart` (1) |
| P22 | A survey of another method on the entry taken | `census_service_test.dart` (1) |
| P23 | `census_surveys`' history off | `table_registry_test.dart` (2), `census_survey_repository_test.dart` (1) |
| P24 | A detail row of the other kind taken | `census_service_test.dart` (1) |
| P25 | The summaries read harvest records of deleted entries | QA's `census_survey_repository_qa_test.dart` only |
| P26 | The weight kind alone doesn't write the weight group | QA's `harvest_record_repository_qa_test.dart` only |

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. AC2 read two ways: another kind or another method refused; the same method's or a harvest record's derived row is that row, updated as an edit from empty values, brought back if deleted, its counts added | **Agreed.** Design 6.10's row "two phones make 'the' survey for one entry … One row" and D58's lines that add. Its consequence for the screen: observation 9 |
| 2. AC5's "count out of range": a tap or a Save that would take a pair's total past 9,999 refused; a Save below zero stops at zero | **Agreed.** It is gap 14 and design 6.4's "stops at zero" |
| 3. AC9's "first measurement": the derived id when no row has it, deleted or not; after a delete, a UUID v4 | **Agreed.** A boundary has one "first" row a property keeps; a route has many dated measurements, and a deleted first row is a measurement the user removed, not the route's only row. Two phones first measuring the same route still make one row |
| 4. AC8's restore: `FeatureService.restore(featureId, deletedAt)` is new, no screen calls it | **Agreed.** AC8 asks for it and D3 is the pattern (`EntryService.restore`); it brings back the feature, its placements, photos and measurements that share the stamp, and nothing deleted before (QA's test) |
| 5. A measurement's and a line's deletes aren't in `changes`; the survey's and the harvest record's are | **Agreed**: the registry (S07-1 AC7, design 6.2's history) keeps only those columns for those two tables |
| 6. A custom species' kind isn't checked against the file's groups; an unknown group reads `other` | **Agreed**: "Fields and their rules" has no such rule, the group is an open list (D17), and S07-2 reads an unknown group as `other` |

### S07-17 Tolerant reads of `documents.size_bytes`

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `stored_size_bytes_test.dart`, "S07-17 AC1" (6), read and run: 'abc', '', 1.5, −1 and a blob written raw (`typeof` checked), read through `getById`, `watchForProperty`, `withoutContentHash`, `allIncludingDeleted`, `documentsFor`, `watchById` and `watchDocumentsFor` as the row with `sizeBytes` null and nothing else changed, the stored value unchanged; a receipt's entry lists and `setKind` works. QA: twelve more values, above | PASS |
| 2 | "S07-17 AC2" (2): `ContentHashBackfill.run` fills all five, `FileSweep.run` keeps their files and deletes an orphan. QA read both: they read through `withoutContentHash` and `allIncludingDeleted`, which QA's twelve values went through too | PASS |
| 3 | "S07-17 AC3" (5): `readStoredSizeBytes` moved to `converters.dart` with its S06-25 test; the column's custom type and converter; `pragma_table_info` still INTEGER; type plus converter read what `readStoredSizeBytes` reads; whole numbers read as themselves; a scan of `lib/`. QA: `documents.size_bytes` is named in `lib/` only by the table, the registry, the generated code and `converters.dart` (QA searched; the photos' and reports' own `size_bytes` aside); `report_service.dart` reads it with `readWithConverter`. Probes P18 and P19 caught | PASS |
| Definition of done | "Generated code is up to date": `drift_schema_v7.json` doesn't record the converter, and `make-migrations` exits 255 (D07-1) | FAIL (D07-1) |

**What the brief asked to check.**

- **The table's SQL is unchanged and there is no new schema version.**
  The CREATE statement holds `"size_bytes" INTEGER NULL` as before (the
  developer's AC3 test, and QA's comparison of the v7 dump's and the
  current dump's SQL: only the `type_converter` entry differs);
  `schemaVersion` is 7 and no step was added.
- **Writes.** The converter writes a value unchanged and the custom type
  binds it as an integer, so a size is stored as before; no write path
  rewrites a stored value it read (the developer's `setKind` test).

**The developer's notes.** The whole-`double` branch kept, with a comment
that SQLite never reaches it: agreed (the story left it to the
developer). The sentinel −1 for "unknown", turned into null by the
converter: agreed, since a custom type's `read` must return a value; a
stored −1 and the sentinel both read as null, as AC1 asks.

### Defects (round 2)

| ID | Story | Severity | Steps or failing test | Expected | Actual |
| --- | --- | --- | --- | --- | --- |
| D07-1 | S07-17 (definition of done) | minor | From `app/`: `dart run drift_dev make-migrations`. QA's skipped test: `QA S07-17 (round 2, D07-1): the committed v7 schema dump is today's: …` (`test/drift/app_database/migration_v6_to_v7_qa_test.dart`) | The committed v7 dump is the current schema, so `make-migrations` exits 0 with no change, as after S06's and S07-1's | Exit 255: "A schema for version 7 of the app_database database already exists and differs from the current schema". `b490ee6` gave `documents.size_bytes` a converter after S07-1 wrote `drift_schema_v7.json`; the dump lacks its `type_converter`. Fix (v7 is unreleased): delete `app/drift_schemas/app_database/drift_schema_v7.json`, run `dart run drift_dev make-migrations` (only that file changes, five lines), and drop the test's `skip` |
| D07-2 | S07-4 AC11 | minor | QA's skipped tests `QA S07-4 AC11 (round 2, D07-2): a measure that is not a finite number is refused as invalid on an update, …` (`harvest_record_repository_qa_test.dart`) and `QA S07-4 AC11 (round 2, D07-2): readings that are not finite numbers are refused as invalid on an update, …` (`route_visibility_repository_qa_test.dart`): an update whose `measurements` holds ∞ or NaN, or whose readings hold one | `WriteRefused` with the reason `invalid`, writing nothing, as the add paths do | A `JsonUnsupportedObjectError` from `jsonEncode`: `HarvestRecordRepository._changes` calls `applyMeasureChanges` before `refuseInvalid`, and `RouteVisibilityRepository.update` calls `MeasurementFields.changesFrom` (which encodes the readings) before `refuseInvalid`. Nothing is written (the transaction rolls back; QA checked the row, its history and, through `CensusService.update`, the entry's changed notes). Fix: run the rules first in both updates, and drop the tests' `skip` |

### Observations (round 2)

7. **`RouteVisibilityInfo.effectiveFrom` is null for two things (for
   S07-6).** It is null when the row holds from the beginning and when its
   stored date isn't a real date ('2026-02-30', which the CHECK's shape
   takes); `unreadableDate` tells them apart, and the rules read the
   stored text (`toMeasurement`). A measurement's row that labels "From
   the beginning" by `effectiveFrom == null` would mislabel a bad date;
   S07-6 should read `effectiveFromText` or `unreadableDate`.
8. **A tap reads every line of its pair (for S07-9, low).** `addTap`
   checks the 9,999 limit by reading all the pair's live lines and adding
   them in Dart, then makes its one insert. At a few hundred taps that is
   a few hundred rows a tap; a `SUM` would read one. Design risk 2 asks
   for one insert, which it is; S07-9's timing on the phone will say
   whether it matters.
9. **Adding a detail row twice adds its counts twice (for S07-7).** By
   reading 1, `addDetail` on an entry whose survey exists updates the
   survey and adds the given counts as new lines. Across phones that is
   D58's intent; on one phone a double tap of "Add counts or a harvest
   record"'s Save would double the counts. S07-7 should show the row only
   while the entry has no detail row and make its Save one-shot.
10. **`schemaShape` doesn't compare CHECKs (for a later story that
    touches it).** `AppDatabase.schemaShape` lists columns, keys and
    indexes but not the tables' SQL, so "the upgraded schema equals a
    fresh one" by `schemaShape` alone would miss a CHECK lost in an
    upgrade. S07-1's test checks the CHECKs separately, and QA's compares
    the CREATE statements (spaces and quotes aside); a later migration
    story could add the normalized table SQL to `schemaShape`.
11. **A blob passes a TEXT key's CHECK (for the sync design pass, with
    v0.6.0 observation 3).** `length(trim(x, …)) > 0` and the date GLOB
    read a blob's bytes, so `census_counts.species_key` takes `X'41'`
    (QA's test), as every TEXT column in the schema would. Drift reads a
    TEXT column as a `String`. Only a hand-edited backup or a merge could
    store one; whether the sync pass refuses or reads such values is the
    same question S07-17's notes leave to it.

12. **`backup_support.dart`'s `files()` depends on the folder's listing
    order (for a later story that touches it).** It builds a map in
    `listSync` order, and `restore_kill_round6a_qa_test.dart` compares
    such maps by their `toString()`. On ext4 two copies of a folder list
    alike; on tmpfs (`/dev/shm`) a copy lists in another order, so four of
    that file's six tests report "files other" and fail although the files
    are the same. Shown both ways in this round
    (`qa-s07-r2-restore-kill-tmp.log`: 6 passed; `-shm.log`: 4 failed).
    Suggest sorting the paths in `files()`, or comparing the maps with
    `equals`, when the file is next touched. No app code is involved.

### For the owner (round 2)

Nothing to decide. For the owner's list: S07-1 AC12, installing v0.7.0
over v0.6.0 with its data and checking that every property, plan,
entry, feature, photo, document and built report is there as before. It
is already in the sprint file's "Phone checks". The cloud machine's disk
was full during this round (above); the main session may want to free
space before the next agents run.

## Round 3: S07-5, and the retests of S07-4 (D07-2) and S07-17 (D07-1)

On 2026-12-14, in its own git worktree
(`.claude/worktrees/qa-s07-r3`), detached at `sprint-07` commit `f710e8f`
("Merge D07-1 and D07-2 fixes into sprint-07"), with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK. S07-5 is `59e53f9` (merged as
`c615ab5`); the two fixes are `2d3bc9b` (merged as `f710e8f`). QA changed
no file under `app/lib/`: each probe changed one line and was restored
with `git checkout` (`git status` showed `app/lib/` clean after the
probes). Two developers were building S07-6 and S07-7 on the same machine
in their own worktrees.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-5 The species list (CEN-7) | 10 | 10 | 0 | 0 | Done |
| S07-4 Saving, deleting and restoring a census record (retest D07-2) | 12 | 12 | 0 | 0 | Done |
| S07-17 Tolerant reads of `documents.size_bytes` (retest D07-1) | 3 and the definition of done | 3 | 0 | 0 | Done |

- **S07-5 is Done; no defect.** The row, the screen, the box and the
  picker do what AC1 to AC10 say, with the texts of "Texts and labels"
  word for word. The picker's order, "More species", "Add a species" from
  the picker, and the property's own species turned off hold, as do the
  box's discard guard (Cancel, system Back, a tap outside, on "Add a
  species" and on "Edit species"), D41's write-on-change against another
  writer, the same-name advice that never blocks, the 60-character limit
  in user-perceived characters, and the key `custom.` and a UUID v4. At
  320 dp and 200% text, light and dark, nothing overflows or is cut, a
  60-character name with no space included, and every row and switch is
  at least 48 dp. Late answers and an unreadable species file or species
  rows do what AC9 and AC10 say. QA agrees with all six readings.
- **D07-1 is fixed.** `dart run drift_dev make-migrations` exits 0 and
  writes nothing; with `drift_schema_v7.json` deleted and made again, the
  new file is byte for byte the committed one, and it differs from the
  dump before the fix only by `size_bytes`' `type_converter` (five lines).
  S07-17 is Done.
- **D07-2 is fixed.** Both updates refuse NaN and ±∞ as `WriteRefused`
  `invalid`, writing nothing, in their one transaction per save.
  `MeasurementFields.changedColumnsFrom`'s key agrees with the readings'
  JSON for every value QA tried (below). No other census write path
  encodes before its rules. S07-4 is Done.
- **Of 18 one-line probes, all 18 now fail a test**; QA's new tests are
  the only ones that catch 8 of them (below).
- **Observations 13 to 15** are new; none blocks a story.
- QA added 23 tests (T1): four new QA files for S07-5's units and two
  tests in `route_visibility_repository_qa_test.dart`; none is "(as
  built)", none skipped.

### Results of analyze and test (round 3)

Run from `app/` after `flutter pub get`, with `TMPDIR` on disk (the
session's scratchpad, not `/dev/shm`; observation 12). `df -h /` before
the shards: 37 GB free.

| Check | Result |
| --- | --- |
| `dart run build_runner build --delete-conflicting-outputs` | Wrote nothing new: `git status` clean afterwards, before QA's tests and again with them |
| `dart run drift_dev make-migrations` | Exit 0, nothing written (D07-1's retest, below) |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --set-exit-if-changed lib test tool` | 1,316 files, 0 changed (with QA's tests) |
| The stories' test files (`qa-s07-r3-focused-files.txt`: 25 files and `test/core/domain/census`, `test/core/catalog`) | Before QA's tests, in UTC: 944 passed. With them: **967 passed** in UTC and **967 passed** in `TZ=America/Chicago`, none skipped, none failed |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | All passed: **11,112 passed, 12 skipped, 0 failed** (806 files), each shard alone, no hang, with `TMPDIR` on disk (so observation 12's four failures don't occur). The 12 skips are round 1's; QA's three D07 tests of round 2 now run. Other agents' tests ran on the machine at the same time (load average 11 to 14), which made each shard about twice round 2's time |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run`) | Files | Passed | Skipped | Failed | Time | QA's round 3 files in it |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 269 | 3,637 | 6 | 0 | 31:03 | `species_picker_qa_test.dart`, `species_screen_qa_test.dart`, `route_visibility_repository_qa_test.dart` (2 more tests) |
| 2 | 269 | 3,660 | 2 | 0 | 27:58 | `species_box_qa_test.dart`, `species_list_qa_test.dart` |
| 3 | 268 | 3,815 | 4 | 0 | 27:00 | None |
| All | 806 | 11,112 | 12 | 0 | 86:01, one after another | 4 new files and 2 tests, 23 tests |

The developers' handoffs counted on other commits (S07-5 at `59e53f9`,
before the fixes; the fixes at `2d3bc9b`, without S07-5), and the shards
move files as files are added, so only the totals compare.

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-s07-r3-shard1.log` to `qa-s07-r3-shard3.log`, with
  `qa-s07-r3-shardk-files.txt`, `.start` and `.end` for each shard;
  `qa-s07-r3-run-shards.sh` ran them one after the other;
- `qa-s07-r3-analyze.log`, `qa-s07-r3-format.log`,
  `qa-s07-r3-codegen.log` and `-codegen2.log`,
  `qa-s07-r3-make-migrations.log` and `-make-migrations-fresh.log`, and
  `qa-s07-r3-dump/` (`committed.json`, `fresh.json`, `before-fix.json`);
- `qa-s07-r3-focused-utc-pre.log` (before QA's tests),
  `qa-s07-r3-focused-utc.log` and `qa-s07-r3-focused-chicago.log`;
- `qa-s07-r3-probes.py`, `qa-s07-r3-probes.tsv` and
  `qa-s07-r3-probe-<id>.log` for each probe.

QA added 23 tests, all formatted, filed by unit (T1), importing no test
file (T2; the shared helpers are `test/support/`'s):

- `test/core/widgets/species_box_qa_test.dart` (8): a name of 60
  user-perceived characters that is 270 UTF-16 code units (an emoji with
  a skin tone, a flag, an e with a combining accent and a family, by
  turns) taken and saved as typed, 61 refused as typed and on "Add",
  spaces around 60 not counted; a kind another writer saved while "Edit
  species" was open survives a Save of the name, and a name survives a
  Save of the kind (D41); "Save" with nothing changed, or with spaces
  around the same name, writes nothing; "Edit species" with a change asks
  on system Back and "Discard" writes nothing; a name typed and taken back
  is no change; the name of the property's own species that is turned
  off is advised and "Add" still adds a second species with its own key;
  with the species file unreadable, the box says so and "Add" does
  nothing.
- `test/core/widgets/species_picker_qa_test.dart` (5): a catalog species
  turned off is under "More species", and picking it writes the same row
  (the derived id, no second row) and returns it, then shows in its
  file's place; the property's own species turned off is in neither part,
  and "Add a species" with its name advises it and returns a new species;
  with every bundled species listed there is no "More species"; while a
  "More species" write is held, no other species can be picked; species
  rows that can't be read say "The species list couldn't be loaded."
- `test/core/domain/census/species_list_qa_test.dart` (3): a custom row
  with no name and a key the file doesn't know are in neither part and
  not counted, a row with no `listed` takes the file's default (a custom
  one listed), an unknown kind reads "Other"; two custom species of one
  name both listed, by name without case and then by key; the advice
  trims tabs and line breaks, names a catalog species that isn't shown,
  ignores a nameless row, and compares inner spaces as they are.
- `test/features/properties/species_screen_qa_test.dart` (5): a
  60-character name with no space ("W" 60 times) at 320 dp and 200% text,
  light and dark, wraps on the screen (on and off), in the picker and in
  "Edit species" with no overflow or cut text, rows and switches at least
  48 dp, the guidelines met; species rows that can't be read make the
  screen and Property details' row say "The species list couldn't be
  loaded."
- `test/core/data/route_visibility_repository_qa_test.dart` (2 more):
  `changedColumnsFrom` names the readings exactly when their JSON
  differs, over 43 reading lists (1,849 pairs: 0, 0.0, −0.0, 5 and 5.0, 60
  and 60.0, 1e20, 1e21, 1e−7, 0.1 + 0.2 and 0.3, 5e−324, the largest
  double, 2^53 as an int and a double, 2^53 + 1, 123456789012345678, each
  left and right, and lists of other lengths and orders); an update whose
  form opened and stays with the same infinite reading writes nothing and
  throws nothing, and with the acres changed too is refused `invalid`,
  writing nothing.

**"(as built)" tests that remain (T3).** One, from round 1, unchanged:
`route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built, observation
2): …" (readings of 0 yards give 0 acres). It stays until the architect
answers observation 2. Rounds 2 and 3 add none.

### S07-5 The species list (CEN-7)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `species_screen_test.dart`, "S07-5 AC1: after "Map icons", built like it, …", read and run: the row right under "Map icons" (no more than its 12 dp padding between), one button read "Species\n6 listed", at least 48 dp, "7 listed" and "1 listed" as rows change, opening `SpeciesScreen` at `/properties/<id>/species`; the `AppRoutes.species` test; `species_list_test.dart`'s AC1 tests; `census_providers_test.dart` (the one provider, per property). QA read `species_row.dart` beside `map_icons_row.dart`: the same padding, `MergeSemantics` and button, `InkWell` and radius, 48 dp minimum, label and summary styles and chevron; it differs only in showing no summary while loading and the load message on an error (reading 5). QA: a nameless custom row and a key the file doesn't know are not counted | PASS |
| 2 | `species_screen_test.dart`'s AC2 tests (both parts' order, a switch on every row, kinds on custom rows; switching a catalog species off and on, another on, a custom one off, rows written, none deleted) and `species_list_test.dart`'s. QA: two custom species of one name, the sort without case, rows with no `listed`; a 60-character name switched off and on at large text. Probes S11, S12 and S17 caught | PASS |
| 3 | `species_box_test.dart`'s AC3 tests (fields, the nine kinds and "Other" by default, "Enter a name" and "Use 60 characters or fewer" as typed, a trimmed name, `custom.` and a UUID v4, "Edit species" with "Save" changing name and kind only, the key kept, an unknown stored kind kept) and `species_screen_test.dart`'s (from the screen; a catalog species can't be edited). QA: 60 user-perceived characters of 270 code units taken, 61 refused (the limit is `characterCount`, the `characters` package, as `maxLengthError` reads it); D41 against another writer, and a Save that changed nothing writes nothing. Probes S1, S2, S5 and S14 caught | PASS |
| 4 | `species_box_test.dart`'s AC4 tests (a catalog name trimmed and without case, a custom name; "Recommendation"; "Add" still saves) and `species_list_test.dart`'s. QA: a turned-off custom species' name advised and a second species added; tabs and line breaks trimmed; a catalog species that isn't shown advised. Probes S6 and S7 caught | PASS |
| 5 | `species_box_test.dart`'s AC5 tests (unchanged Cancel closes at once; with a change, Cancel, system Back and a tap outside each ask "Discard changes?", "Keep editing" keeps the text, "Discard" writes nothing; a kind change alone asks; a refused and a failed write say "The species list couldn't be saved." over the box, which keeps name and kind and can save again) and `species_screen_test.dart`'s (a refused or failed switch). QA: the same on "Edit species"; a name typed and taken back is no change. Probe S3 caught | PASS |
| 6 | `species_picker_test.dart`'s AC6 tests, opened with no form (the order, the fold, the rest of the bundled list in file order, custom species by name with their kind, unlisted ones absent, a listed pick writing nothing, a "More species" pick listed and returned, refused and failed writes, Back). QA: a catalog species turned off picked again writes its one row; a custom species turned off is in neither part (reading 3); no "More species" when every bundled species is listed; a second pick while the write is held is ignored. Probes S8 and S9 caught | PASS |
| 7 | `species_picker_test.dart`'s AC7 tests ("Add" returns the new species, picked and listed; the box left without adding keeps the picker). QA: from the picker, a name already used is advised and the new species is returned | PASS |
| 8 | AC8 tests in the box, picker and screen files, light and dark (320 dp, 2.0x text, Roboto: no overflow or cut text, rows, switches and buttons at least 48 dp, the tap-target, label and contrast guidelines) and the system bar guard's four views of the three surfaces (`system_bar_guard_test.dart`). QA: a 60-character name with no space wraps (more than one line, inside 320 dp) on the screen, in the picker and in "Edit species", light and dark | PASS |
| 9 | `species_screen_test.dart`'s AC9 tests (the screen, and the row, which still opens the screen), `species_picker_test.dart`'s, `census_providers_test.dart`'s. QA: the species rows that can't be read give the same message on the picker, the screen and the row; the box says it too with "Add" disabled. Probe S16 caught | PASS |
| 10 | `species_screen_test.dart`'s AC10 tests: S05-18's scan on the three files (no problem, no exemption, at least three waits) and the three scan keys on the guard's list; `system_bar_scan_test.dart` passes and its "taking any surface off the list makes it fail" covers the three new rows; late answers in the box (a write that answers after a page covers it closes nothing), the picker (a "More species" write or failure that answers after a page covers it returns and says nothing; the write is kept) and the screen (a failed switch after the screen was left says nothing). QA read every wait in the three files: each `ask()` before the wait, `asked.still` after it, before a pop, a snack bar or a return value. Probes S4 and S11 caught | PASS |

**What the brief asked to check.**

- **The picker** (S07-7 to S07-11 build on it): AC6 and AC7 above. Its
  contract for the forms: `SpeciesPicker.open(context, propertyId:)`
  returns a `SpeciesInfo` or null (Back), lists a "More species" pick
  before returning it, and never returns a turned-off custom species
  (observation 13).
- **The box:** the discard guard, D41, the advice, the limit in
  user-perceived characters and the key, AC3 to AC5 above. The name is
  trimmed when stored (`addCustom` and `rename`) and when compared, and
  "Save" sends a field only when it differs, so another phone's change
  to the other field survives.
- **320 dp at 200% text, light and dark:** AC8 above.
- **Late answers (D48):** AC10 above.
- **The species file can't be loaded (AC9):** above, with the rows too.
- **`form_session_qa_test.dart`'s list.** The commit adds one line and
  its comment, `lib/core/widgets/species_box.dart`, to the pinned list of
  files that make a `FormSession`; nothing else in the file changed (QA
  read the diff). Every check in its loop runs on the box, and the box
  meets each: one `FormSession(`, given to its `DiscardGuard(` as
  `session: _session`, `_session.dispose();`, no `endOfFrame`, and
  `_session.leave();` followed by `if (!asked.still) return;`, not an
  `await`. No check was weakened. The test's name still says "seven"
  forms; there are eight (observation 14).
- **Test support.** `test_app.dart` reads `assets/catalog/species.json`
  from disk as it already reads the practice catalog and the references
  (`diskCatalog`, `diskReferences`): from `app/`, the folder `flutter
  test` runs in, lazily, only in a test that shows the species list (the
  override is a function the provider calls). Before S07-5 no surface read
  the species file, so no older test's outcome depends on it; a test that
  shows Property details now reads the file and, were it unreadable, would
  show the load message in one row rather than fail. The tests that name
  the bundled file's contents (the six defaults, "Mule deer", the kinds)
  pin what S07-2 AC4 and O81 already pin; the developer's order checks
  derive the rest of the list from the file. One support row depends on
  the file's defaults: the guard's picker row finds `species-more-mule_deer`,
  so if the owner's review (O81) lists mule deer by default, that row's
  finder changes with it. Not fragile beyond that.

**Probes.** Each changed one line of `app/lib/`, ran the files named
(the developer's and QA's for that unit), and was restored with `git
checkout`.

| # | The change | Caught by |
| --- | --- | --- |
| S1 | "Save" always writes the kind | QA's box test (2) only |
| S2 | "Save" compares the untrimmed name with the stored one | QA's box test only |
| S3 | The box's session doesn't watch the kind | `species_box_test.dart`, QA's (1 each) |
| S4 | The box pops without the route check | `species_box_test.dart` only |
| S5 | The name's limit in UTF-16 code units | QA's box test only |
| S6 | The advice doesn't trim the name typed | `species_box_test.dart`, `species_list_test.dart`, QA's |
| S7 | The advice skips turned-off species | `species_list_test.dart`, QA's box and picker tests |
| S8 | "More species" includes the property's own turned-off species | `species_list_test.dart`, `species_picker_test.dart`, QA's (2) |
| S9 | A listed species can be picked while a "More species" write is held | QA's picker test only |
| S11 | The screen's failed switch says so without the route check | `species_screen_test.dart` (2) |
| S12 | Custom species sorted with case | QA's list test only |
| S14 | `addCustom` stores the name untrimmed | `property_species_repository_test.dart`, `species_box_test.dart`, QA's |
| S16 | The list ignores the rows' error (loads forever) | QA's picker and screen tests only |
| S17 | A catalog species' switch shrinks to its own size | `species_screen_test.dart` (2) |
| R1 | The harvest update leaves `measurements` out of the rules' columns | QA's round 2 D07-2 test |
| R2 | The readings' key reads every number as a double | QA's round 3 key test only |
| R3 | The readings' key drops the comma between left and right | QA's round 3 key test only |
| R4 | The visibility update finds its columns by encoding again (the code before the fix) | QA's round 2 D07-2 test and round 3's infinite-reading test |

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. "Kind (the file's groups by name)": each group by its name, in the file's order ("Other" last) | **Agreed.** "By name" says what is shown, not the order; the file's order is the one "Texts and labels" lists and puts "Other" last, where a fallback belongs |
| 2. "More species" a fold, closed when the picker opens | **Agreed.** AC6's order holds when it is open, the field's list stays short (design 6.1's reason for the picker), and the fold says it is expanded or not to a screen reader (`Semantics(expanded:)`) |
| 3. The picker's "More species" is the bundled list only; a turned-off custom species isn't in the picker | **Agreed**: AC6 and design 6.1 say "the rest of the bundled list". Its consequence in the field is observation 13 |
| 4. The screen's "Add a species" under "Shown in pickers", before "Not shown" | **Agreed**: a new species lands in that part, so the button sits where its result shows |
| 5. Property details' row: only its label while loading; "The species list couldn't be loaded." on an error | **Agreed.** It is the row's version of AC9, and QA's test shows it for unreadable rows too; the row still opens the screen |
| 6. AC4 against every species of the property, shown or not, catalog or custom, naming the other as shown | **Agreed.** A turned-off species still names counts (D59), so a second one of its name is worth the advice. Compared trimmed and without case, as AC4 says; spaces inside a name are compared as they are ("Red  stag" isn't advised against "Red stag"), which AC4 doesn't ask for and nothing stored depends on |

### S07-4 retest: D07-2

| AC | Evidence | Result |
| --- | --- | --- |
| 11 | QA's round 2 tests, no longer skipped, run and pass: `harvest_record_repository_qa_test.dart`'s and `route_visibility_repository_qa_test.dart`'s "QA S07-4 AC11 (round 2, D07-2): …" (±∞ and NaN as a measure, and as a reading, each refused `invalid` on an update; the row, its measures and its `updatedAt` unchanged). QA's round 3 tests above. The developer's new test, "S07-4 AC11 (D07-2): the columns an update checks are the ones it writes, …" | PASS |

The other eleven criteria passed in round 2 and their tests still pass.

- **The fix as read.** `HarvestRecordRepository._changes` runs
  `refuseInvalid(now.errors(), …)` on the changed columns, with
  `measurements` when a measure changed, before `applyMeasureChanges`
  encodes; `RouteVisibilityRepository.update` runs it on
  `changedColumnsFrom(opened)` before `changesFrom` encodes. Both still
  read the row, check and write inside one `db.transaction`; nothing else
  in either method moved.
- **`changedColumnsFrom` and its key.** `changesFrom` is now built on
  `changedColumnsFrom`, so the two can't disagree about which columns.
  What could disagree is the key with the JSON it replaced. It can't, for
  finite numbers: `dart:convert` writes a finite number as its
  `toString()`, and the key joins the same `toString()`s with `,` and `;`,
  which no number's text contains, so two keys are equal exactly when the
  two JSON texts are. -0.0 is "-0.0" in both (so 0 to -0.0 is a change in
  both), 5 and 5.0 differ in both, 1e21 is "1e+21", 5e-324 "5e-324", and
  2^53 + 1 as an int is exact; QA's test checks 1,849 pairs. A NaN or an
  infinity gives "NaN" or "Infinity" in the key where JSON throws: the
  same on both sides is no change (nothing is written), and otherwise the
  rules refuse it. The acres and the miles compare as doubles, where -0.0
  equals 0.0, but both fields refuse 0, so that difference can't reach a
  write. Probes R2 and R3 show the test catches a key that loses either
  property.
- **No other census write path encodes before its rules.** QA read each:
  `HarvestRecordRepository.addForEntry` runs `refuseInvalid` on every
  field before `fields.values` (its `jsonEncode`) and before `_changes`
  for another phone's row; `RouteVisibilityRepository.add` before
  `fields.values`; `CensusSurveyRepository` encodes nothing a user gives
  (its one `jsonEncode` is the summaries' list of ids, a read);
  `CensusCountRepository` checks its whole numbers before its inserts;
  `PropertySpeciesRepository` encodes nothing; `CensusService`'s `add`,
  `start`, `addDetail` and `update` write through these. No `jsonEncode`
  in `lib/core/data/` runs on a census value before its rule.

### S07-17 retest: D07-1

| Check | Evidence | Result |
| --- | --- | --- |
| Definition of done ("Generated code is up to date") | `dart run drift_dev make-migrations` exits 0 and `git status` stays clean. With `drift_schema_v7.json` deleted and made again, the new file is byte for byte the committed one (`cmp`), and against the file before the fix (`2df2601`) it differs only by `size_bytes`' `type_converter` (`const StoredSizeBytesConverter()`, `int?`; five lines). Between `2df2601` and `f710e8f`, `database.steps.dart`, `database.g.dart` and the generated schema tests are unchanged. QA's round 2 test "QA S07-17 (round 2, D07-1): the committed v7 schema dump is today's: …" runs, no longer skipped, and passes | PASS |

AC1 to AC3 passed in round 2 and their tests still pass. AC12 of S07-1
stays on the owner's list.

### Defects (round 3)

None.

### Observations (round 3)

13. **A custom species turned off can't be picked in the field (for the
    owner's review of the species list, O81, and S07-7).** By AC6 and
    reading 3, the picker's "More species" is the bundled list only. A
    user who turns off "Ringtail" on the screen and later counts one
    finds it nowhere in the picker; "Add a species" with its name shows
    AC4's advice but adds a second "Ringtail" with its own key, so its
    counts split between two species (QA's picker test shows it). Turning
    it on again on the screen is the way, and nothing is lost. If the
    owner wants it, "More species" could also list the property's own
    turned-off species after the bundled ones; it would change AC6 and
    design 6.1's wording, not the data.
14. **`form_session_qa_test.dart`'s test name says "seven" forms (on
    touch).** "QA S06-9 (round 4): every form in lib/ that makes a
    FormSession (seven, …)" pins eight files since S07-5. Its checks are
    whole; only the name is stale. Rename it when the file is next
    touched (T1's merge on touch).
15. **Two members of `PropertySpeciesList` are used only by tests (low,
    for S07-7 or a later clean-up).** `isListed` and `info` have no caller
    in `lib/` yet, and `sameNamed` is public though only `sameNameAdvice`
    calls it. S07-7's counts table may use the first two; if not, they
    could go.

### For the owner (round 3)

Nothing to decide. Observation 13 is for the phone review of the species
list (O81) already on the sprint file's "Phone checks": whether a custom
species turned off should still be offered under "More species". No new
phone check: S07-5's criteria are all widget tests, and the review of the
list and its texts on the phone is already listed. S07-1 AC12 stays on
the list.
