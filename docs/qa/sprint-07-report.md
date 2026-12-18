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

## Round 4: S07-6 and S07-7

On 2026-12-14 and 2026-12-15, in its own git worktree
(`.claude/worktrees/qa-s07-r4`), detached at `sprint-07` commit `a3368c1`
("Merge QA Sprint 7 round 3 into sprint-07"), with Flutter at
`/opt/flutter` and no Android SDK. S07-6 is `a5c3394` (merged as
`273b77b`), S07-7 is `620a035` (merged as `876f551`), and the analyst's
readings are `33b0c5a`. `sprint-07` has since moved on (S07-20 and S07-21
merged); this round verifies S07-6 and S07-7 as merged at `a3368c1`. QA
changed no file under `app/lib/`: each probe changed one line and was
restored with `git checkout` (`git status` showed `app/lib/` clean after
the probes; one probe's change, left behind when the container
restarted, was restored the same way before anything else ran). Two
developers were building S07-8, S07-20 and S07-21 on the same machine.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-6 Routes and visible acres (CEN-3) | 10 | 9 | 1 (AC1) | 0 | Failed QA (D07-3) |
| S07-7 Census in "Log work" and on the entry screens | 13 | 13 | 0 | 0 | Done |

- **S07-6 fails on one clause of AC1 (D07-3, minor).** When a spotlight
  route's measurements can't be read, its sheet shows no line and no
  message, though AC1 (and the developer's reading 6) says "This feature
  couldn't be loaded.". The screen and the editor do say it. Everything
  else holds: the sheet's line on today's map, a past year's, a map on a
  date and a link with a date; the screen, the editor, the delete box, the
  discard question, refused and failed writes, both pieces of advice at
  their edges, a route deleted or taken off, a redrawn route, 320 dp at
  200% text, and D48's check after every wait.
- **QA round 2's observation 7 is handled.** A stored date that isn't a
  real date (`2026-02-30`) shows as stored on the sheet ("400.00 visible
  acres, from 2026-02-30"), in its row ("From 2026-02-30 · 400.00 visible
  acres"), in the delete box and in the editor (switch off, "2026-02-30"
  in the date field), never as "from the beginning"; a Save of another
  field keeps it as stored, and the route-changed advice compares it by
  its text. Turning "From the beginning" on for it is still a silent
  no-op: that is reading 8's gap, S07-20's to fix, and not held against
  S07-6.
- **S07-7 is Done; no defect.** The form is chosen at the route (new work
  by `censusFormFor`, "Edit entry" by `censusKindOf`, a kind not built
  giving the plain form) on all five ways to `/log/new`; the session asks
  after a change to any field, counts and an added species included; Save
  goes through `CensusService` with the values the form opened with, keeps
  the form on a refused or failed write, and is one-shot; the row shows
  only while the entry has no detail row; the new `_applyDetail` case adds
  the detail row in the entry's transaction and rolls back with it; the
  Entry screen's part, the delete question and "Undo"; one summaries query
  per list; 320 dp at 200% text, light and dark; progress, Late,
  Unplanned and the 3 of 7; the layers and the scans. The plain Log work
  form is as it was (below).
- **QA round 1's observation 3 is closed** by S07-7: two species this
  build doesn't know add up into one part, "5 unknown species" on the tile
  and "Unknown species: 5" on the Entry screen (`census_line_test.dart`'s
  "S07-7 (QA round 1's observation 3)" group, read and run; probe Q7 fails
  it). The analyst had accepted two parts for v0.7.0; one part is what
  "Texts and labels" shows, so "Out of scope for v0.7.0" can drop the
  item.
- **Observations 16 and 17** are new; neither blocks a story.
- **Of 28 one-line probes, all 28 fail at least one test**; QA's new tests
  are the only ones that catch 3 of them, and catch 11 more beside the
  developer's (below).
- QA added 45 tests (T1): six new QA files, and new groups in
  `census_service_qa_test.dart` and `entry_form_screen_qa_test.dart`.
  One is skipped until D07-3 is fixed; one is "(as built, observation
  17)".

### Results of analyze and test (round 4)

Run from `app/` after `flutter pub get`, with `TMPDIR` on disk (the
session's scratchpad, not `/dev/shm`). `df -h /` before the shards: 38 GB
free.

| Check | Result |
| --- | --- |
| `dart run build_runner build --delete-conflicting-outputs` | Wrote nothing new: `git status` unchanged afterwards, before QA's tests and again with them |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --set-exit-if-changed lib test tool` | 1,348 files, 0 changed (with QA's tests) |
| The stories' test files (`focused.txt`: `test/core/domain/census`, `test/features/log/census` and 18 files) | Before QA's tests, in UTC: 681 passed. With them: **734 passed, 1 skipped** in UTC and **734 passed, 1 skipped** in `TZ=America/Chicago`, none failed. The skip is D07-3's test |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | All passed: **11,331 passed, 13 skipped, 0 failed** (824 files), each shard alone, no hang, with `TMPDIR` on disk. The 13 skips are round 1's 12 and D07-3's test. Other agents' tests ran on the machine at the same time; one earlier probe run was cut short when the container restarted and was run again |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run`) | Files | Passed | Skipped | Failed | Time | QA's round 4 files in it |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 275 | 3,878 | 0 | 0 | 28:59 | `census_service_qa_test.dart` (5 more tests), `entries_screen_qa_test.dart` |
| 2 | 275 | 3,585 | 2 | 0 | 25:45 | `measurement_editor_qa_test.dart`, `visible_acres_screen_qa_test.dart` |
| 3 | 274 | 3,868 | 11 | 0 | 20:07 | `census_advice_qa_test.dart`, `visible_acres_qa_test.dart`, `entry_form_screen_qa_test.dart` (7 more tests), `feature_sheet_qa_test.dart` (D07-3's skip) |
| All | 824 | 11,331 | 13 | 0 | 74:51, one after another | 6 new files and 12 tests in two QA files, 45 tests |

The developers' handoffs counted on other commits (S07-6 at `c9d143f`,
S07-7 before QA round 3's merge), and the shards move files as files are
added, so only the totals compare.

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/r4/`):
`shard1.log` to `shard3.log` with `shardk-files.txt`, `.start`, `.end`
and `.exit` for each, run one after the other by `run-shards.sh`;
`analyze.log`, `analyze3.log`, `format.log`, `format2.log`, `codegen.log`,
`codegen2.log`; `focused-utc-pre.log`, `focused-utc.log`,
`focused-chicago.log`; `probes.py`, `probes.out`, `probes3.out` and
`probes/<id>.log` and `.failed` for each probe.

QA added 45 tests, all formatted, filed by unit (T1), importing no test
file (T2; the helpers are `test/support/`'s):

- `test/core/domain/census/visible_acres_qa_test.dart` (7): a stored date
  that isn't a real date in the sheet's line, the row (with and without
  acres), the delete question, and newest first (by its text, between Feb
  28 and Mar 1); a later year's map reads today, a map on Dec 31 reads Dec
  31, today with a time of day reads the day; a measurement from Jan 1
  isn't in effect on Dec 31.
- `test/core/domain/census/census_advice_qa_test.dart` (6): miles below
  0, NaN or infinite and a line of no finite length advise nothing; the
  map's line rounded half up as shown (7.414 against 7.30 advises, 7.404
  doesn't); changed Jan 1, 2027 after a measurement from Dec 31, 2026
  advises, one from Jan 1 doesn't; a later measurement that says nothing
  isn't the latest; a stored date that isn't a real date compared by its
  text; shapes this build can't read compared by their stored text.
- `test/features/map/feature_sheet_qa_test.dart` (6, one skipped): the
  sheet's line for `2026-02-30`; a link with a date to a route that stood
  the same then opens today's sheet and reads today, and to a route
  redrawn since reads that date's measurement; Dec 31 before a
  measurement from Jan 1; "The route changed on …" on a map on a date
  before the change; measurements that can't be read (D07-3, skipped).
- `test/features/map/visible_acres_screen_qa_test.dart` (6):
  measurements, and the route, that can't be read; a line this build
  can't read (name and rows, no "The map's line is …", no miles advice);
  a point reached by a typed link (name, no line, Save refused "The
  measurement couldn't be saved.", nothing written); only the measurement
  in effect today is compared with the line; a measurement after a redraw
  is compared with the redrawn line, and the route-changed advice goes.
- `test/features/map/measurement_editor_qa_test.dart` (6): a link to a
  deleted measurement, or to none, opens as "This measurement was
  deleted."; measurements that can't be read, in "Edit measurement" and
  "Add a measurement"; `2026-02-30` kept by a Save of the notes, and a
  Save with nothing changed writes nothing; a failed (not refused) Save
  and delete keep the editor with its values; two taps of Save, the second
  while the write waits, add one measurement.
- `test/core/data/census_service_qa_test.dart` (5 more): the row's
  survey, added by `update` to a saved plain entry, when its insert or
  its counts' insert fails (a SQLite trigger, not a refusal) rolls back
  the entry's changed fields, the survey and the counts; a harvest record
  likewise, then written with the entry's change once the trigger is gone;
  unplanned work of another activity changed to Census gains its survey in
  the same update; no change on either side writes nothing.
- `test/features/log/entry_form_screen_qa_test.dart` (7 more): the kind's
  choice left by a tap outside or by Back adds nothing and leaves the form
  unchanged (Back leaves without asking); "Edit entry" of unplanned work
  changed to Census shows the row and saves its survey with the entry,
  "What was done" kept; a count emptied on "Edit entry" brings its sum to
  0 and keeps the others; "Survey name" counts user-perceived characters
  (100 emoji taken, 101 refused); the plain Log work form's fields in
  their order before S07-7, "Date range" with its two dates, Save through
  `EntryService` with no survey; the row's Save on "Edit entry" closes the
  form once, back to the Entry screen with its survey (observation 16);
  and observation 17's "(as built)" test.
- `test/features/log/entries_screen_qa_test.dart` (2): the Entries list
  keeps its rows and its scroll position, with no spinner, when a plain
  entry, or a census entry, is added while it shows (observation 16).

**"(as built)" tests that remain (T3).** Two:

- `route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built,
  observation 2): …" (readings of 0 yards give 0 acres), unchanged. It
  stays until the architect answers Q261.
- `entry_form_screen_qa_test.dart`, "QA S07-7 AC7 (round 4, as built,
  observation 17): …" (a census entry stored with a date range loses its
  end date on "Edit entry"). It stays until observation 17 is decided;
  the story that fixes it deletes it.

### S07-6 Routes and visible acres (CEN-3)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `feature_sheet_visible_acres_test.dart`'s AC1 tests, read and run (no measurement; today's map; from the beginning; a past year's map on its last day; the map on an earlier date; a line saved while the sheet is open; the button opens the screen over the sheet; a road only once measured; a point and an area never); `visible_acres_test.dart`'s AC1 tests (the texts, `routeDateShown` on today's, a date's, a past and the current year's map and a route taken down in the year). QA: `2026-02-30` on the sheet; a link with a date reads today when the route stood the same, the date when it was redrawn since; Dec 31 before a measurement from Jan 1; a later year's map reads today. **Measurements that can't be read: the sheet shows no line and no message (D07-3).** Probes P1, P8 and P12 caught | **FAIL** (D07-3) |
| 2 | `visible_acres_screen_test.dart`'s AC2 tests (none yet; newest first with miles, notes and "In effect now"; `2026-02-30`; readings from another phone; a row and "Add a measurement" open the editor); `visible_acres_test.dart`'s. QA: measurements, and the route, that can't be read say "This feature couldn't be loaded." on the screen and in the editor; a line this build can't read shows no "The map's line is …"; a point by a typed link shows its name, no line, and its Save is refused. Probes P9 and P10 caught | PASS |
| 3 | `measurement_editor_test.dart`'s AC3 tests (the first: the switch on, the derived id; a later one: off, with today; the date picked up to today; every field checked as typed with "Fields and their rules"' errors, empty acres "Enter acres greater than 0", nothing written while one shows). QA: two taps of Save add one measurement. Probe P6 caught | PASS |
| 4 | `measurement_editor_test.dart`'s AC4 tests (the values; D41 against another phone's acres; both delete texts, "Cancel", the soft delete; readings kept); `visible_acres_screen_test.dart`'s observation 7 test (the switch off, "2026-02-30" in the field, the delete text). QA: "This measurement was deleted." for a deleted measurement or no measurement; `2026-02-30` kept by a Save of the notes; a Save with nothing changed writes nothing. Probes P7 and P11 caught. Turning "From the beginning" on for `2026-02-30` writes nothing (reading 8; S07-20's) | PASS |
| 5 | `measurement_editor_test.dart`'s AC5 tests (Back asks with a change, not without; a refused Save and a refused delete keep the editor; the route deleted meanwhile). QA: a failed (an `Exception`, not refused) Save and delete say "The measurement couldn't be saved." and "… deleted." and keep the editor with its values | PASS |
| 6 | `census_advice_test.dart` (0.10 and 0.11 mile either way; 7.30 against 7.40 and 7.41; the same day and the day before; from the beginning; "On the property since" and "It's back" aren't changes; the latest of two changes; a deleted measurement doesn't count) and the screen's and the sheet's AC6 tests. QA: the guards, rounding as shown, the year boundary, a measurement that says nothing, a date that isn't a real date, shapes this build can't read; only the measurement in effect today is compared; after a redraw the redrawn line; the sheet's advice on a map on a date. Neither blocks: "Add a measurement" still opens. Probes P2 to P5 and P12 caught | PASS |
| 7 | `visible_acres_screen_test.dart`'s AC7 tests: deleted by the feature service and from the sheet's "Remove", "Delete" (measurements soft-deleted, "This feature was deleted."); "No longer there" keeps them, measured as it last stood, and the map on a date before reads them | PASS |
| 8 | `visible_acres_test.dart`'s AC8 tests (each date its own shape and measurement; the screen's length is today's shape; a route no longer there, as it last stood); the screen's redraw test | PASS |
| 9 | The sheet's, the screen's and the editor's AC9 tests at 320 dp and 2.0x text: no overflow, buttons wrapping, every button, row and switch at least 48 dp | PASS |
| 10 | `measurement_editor_test.dart`'s AC10 tests (S05-18's scan on both files, none exempt, a check taken away fails it); the three routes and the delete box on `system_bar_surfaces.dart`'s list (`system_bar_guard_test.dart`, `system_bar_scan_test.dart`). QA read every wait: the date picker, the delete box and the delete each `ask()` first and check `asked.still` after. Probe P11 caught | PASS |

**The developer's readings.** All eight were settled by the analyst on
2026-12-14 and are now the criteria; QA agrees with each as settled. The
one place the build doesn't do what a reading says is reading 6's sheet
text (D07-3).

### S07-7 Census in "Log work" and on the entry screens

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `census_form_test.dart`'s AC1 group (a built kind opens its part with no row; a kind not built, a practice typed by hand and unplanned work open the row; "Edit entry" follows the rows, not the practice; a detail row of a kind not built edits as the plain form with no row, its activity kept Census). QA read `_openCensus`: new work by `censusFormFor(planned.catalogKey)`, edit by `EntryCensus.kind` (`censusKindOf`), a kind with no maker giving the plain form. Probes Q2 and Q8 caught | PASS |
| 2 | `census_paths_test.dart` (5): "Pick a practice", Home's "Scheduled in December" and "Overdue practices", the Agenda, a chore notification with v0.6.0's route, and "Log work here" on a spotlight route with the route as its place, each under the test-only map in which `spotlight_counts` opens the Other survey part | PASS |
| 3 | `census_form_test.dart`'s AC3 test (a plain entry under "Spotlight counts", even where the map opens a part, edits as the plain form with the row; saving changes its fields and adds no survey) | PASS |
| 4 | `census_form_test.dart`'s AC4 group (where the row shows and hides; the choice and "Cancel"; the map's kinds in order; a saved entry's named kind added without asking; activity and "Date range" once a kind is added; observation 9). QA: the choice left by a tap outside or Back adds nothing and changes nothing; unplanned work changed to Census on "Edit entry" shows the row and saves its survey in the same Save. Probes Q2 and Q8 caught | PASS |
| 5 | `census_form_test.dart`'s AC5 group (the name proposed once and kept; empty for unplanned work and required; over 100 refused; one row a species from the picker, one field a class; 0 to 9,999 as typed, empty is 0; sums as stored; "Unknown species" and "Other"). QA: 100 user-perceived characters taken, 101 refused. Probe Q9 caught. No test pins "More species" as the bundled list | PASS |
| 6 | `census_form_test.dart`'s AC6 group (part first, one "Date", "Observers", the fold closed; open with a value; "Counts as" proposed once; "Census survey" proposed; an error under the closed fold opens it on Save); `census_texts_test.dart`. Probes Q11 and Q15 caught | PASS |
| 7 | `census_form_test.dart`'s AC7 group (11 tests: through `CensusService`, "Entry saved"; D41 with another phone's lines and another writer's notes; the entry alone writes no census row; the row on a saved plain entry in one Save; refused and failed Saves keep the form; the discard question after a count, a kind, a species; one-shot Save on a double tap and while the write waits); `census_service_test.dart`'s "S07-7 AC4, AC7" group. QA: the new `_applyDetail` case rolls back the entry's fields, the survey and the counts when an insert fails (a trigger, not a refusal), for a harvest record too; a count emptied on "Edit entry"; the row's Save closes the form once. Probes Q1, Q3, Q4, Q5 and Q9 caught | PASS |
| 8 | `census_entry_view_test.dart`'s AC8 group (heading, name, counts most first; "Unknown species" and "Other"; "Nothing counted"; a method this build doesn't know reads "Other survey"; a plain entry shows none; the part follows the counts); `census_line_test.dart`'s AC8 and observation 3 groups. Probe Q7 caught | PASS |
| 9 | `census_entry_view_test.dart`'s AC9 group ("Its counts are deleted with it."; "Its counts and 2 photos …"; "Its harvest details …"; a plain entry as before; "Undo" restores the entry with its census rows, a line undone earlier staying deleted); `photo_item_test.dart`. Probes Q10 and Q12 caught | PASS |
| 10 | `entry_tile_test.dart` (4: Entries, Home, a feature's "Log entries" across two years, a line that follows a tap; each counts `watchSummaries` calls: one for the list, no `getSummaries`); `census_providers_test.dart`'s AC10 group; `entry_list_test.dart`. QA: the list keeps its rows and place when an entry comes while it shows. Probes Q6 (keys compared by identity: the list reloads without end) and Q14 caught | PASS |
| 11 | `census_form_test.dart`'s and `census_entry_view_test.dart`'s AC11 tests, light and dark, 320 dp and 2.0x text: the table scrolls sideways, no field squeezed or overflowing, fields and buttons at least 48 dp | PASS |
| 12 | `census_progress_test.dart` (6): "2 of 3 each" then Done; Census one activity of the 3 of 7; "Late"; "Unplanned" not counting; unplanned work from the form; a year the plan doesn't cover gets the existing advice | PASS |
| 13 | `census_scan_test.dart` (no `features/census/`; the parts import `core/` and `features/log/` only; the choice on the guard's list; every wait in `features/log/census/` checked); `test/core/layers_test.dart`; the system bar guard and scan. QA read `entry_screen.dart`'s and the form's new waits: each `ask()` first, `asked.still` after | PASS |

**What the brief asked to check.**

- **The form chosen at the route:** AC1 and AC2 above.
- **The one session (D42):** the part's inputs join the form's as one
  `FormInput` with the part as a listenable; the counts table gives its
  rows and each non-empty cell's text. A count, a species added, a kind
  added and the name each ask; a choice left without a kind doesn't.
  Probes Q4 and Q5 show the tests depend on both.
- **Saves:** AC7 above. `_openedEntry` is read from the form's own values
  as it opens (as shown, so a value the form can't show differently isn't
  rewritten), with the stored fields as the fallback. One exception is
  observation 17.
- **Observation 9:** the row shows only while `widget.census?.kind` is
  null (Q2 caught), and Save is one-shot through `FormSession.save`'s
  phase (the developer's double-tap and held-write tests).
- **`CensusService._applyDetail`'s new case:** `(null, added)` runs
  `_addDetail` inside `update`'s one `db.transaction`, after the entry's
  fields and links; QA's trigger tests show a failing survey, counts or
  harvest insert leaves the entry, its `changes` rows and every census
  table as they were. Swallowing the error there (Q1) fails three tests.
- **The Entry screen's part and the delete question with "Undo":** AC8
  and AC9 above.
- **AC10:** above.
- **320 dp at 200% text, light and dark:** AC11 above.
- **AC12 and AC13:** above.
- **`entry_form_screen.dart`'s refactor.** QA compared the build before
  (`620a035~1`) and after, ignoring whitespace: the plain form's fields
  are the same widgets, with the same validators, keys and callbacks, in
  the same order (heading or Activity and "What was done", "Date", "Date
  range", the range's two dates, "Amount", "Hours worked", "Cost",
  "Performed by", "Notes", "Location on map", "Photos", "Receipts and
  documents"). `_entryFields` builds the same `EntryFields` the old
  `_write` built for new and edited work, and a form without a part saves
  through `EntryService.add` or `update` as before. The only plain-form
  changes: the Activity dropdown is locked while the entry has a detail
  row, and `_inputs()` ends with a `null` for no part. No existing test
  was weakened or removed: under `test/`, S07-7's diff only adds lines,
  except one comment line in `census_providers_test.dart`. Swapping "Amount" and "Hours
  worked" (Q13) is caught only by QA's new order test; the existing log
  form tests don't pin the order.
- **Known and not a defect:** S07-21's "More species": no S07-7 test pins
  the fold as bundled-only (the counts table tests pick listed species).

**Probes.** Each changed one line of `app/lib/`, ran the files named (the
developer's and QA's for that unit), and was restored with `git checkout`.

| # | The change | Caught by |
| --- | --- | --- |
| P1 | A stored date that isn't a real date reads "the beginning" | `visible_acres_test.dart`, `visible_acres_screen_test.dart`, QA's unit (3) and sheet tests |
| P2 | Miles 0.10 apart advise | `census_advice_test.dart` (2), the screen's test, QA's unit test |
| P3 | A measurement on the change's day advises | `census_advice_test.dart`, the sheet's test, QA's unit test |
| P4 | Every later place counts as a change of shape | `census_advice_test.dart`, QA's unit test |
| P5 | Every row compared with today's line | The screen's test, QA's screen test |
| P6 | "From the beginning" on for every new measurement | `measurement_editor_test.dart` (2) |
| P7 | A date that isn't a real date replaced by today in the editor | QA's editor test, the screen's observation 7 test |
| P8 | The sheet reads today on every map | The sheet's tests (2), QA's sheet tests (2) |
| P9 | The screen ignores the measurements' error | QA's screen test only |
| P10 | The editor ignores the measurements' error | QA's editor test only |
| P11 | The delete box's answer used without the route check | The AC10 scan |
| P12 | The route-changed advice only on a year's map | The sheet's test, QA's sheet test |
| Q1 | `_applyDetail`'s new case swallows a failed insert | `census_service_test.dart`, QA's service tests (2) |
| Q2 | The row shows on an entry with a detail row | `census_form_test.dart` (2) |
| Q3 | A census edit's opened entry is the entry now | `census_form_test.dart` (2), QA's form test |
| Q4 | The part's inputs leave the session | `census_form_test.dart` (2) |
| Q5 | The cells' text leaves the session | `census_form_test.dart` |
| Q6 | The lines' key compared by identity | `entry_tile_test.dart`, `census_providers_test.dart`, QA's list tests |
| Q7 | Unknown species not added up | `census_line_test.dart` |
| Q8 | A saved entry's named kind asked, a new one's added | `census_form_test.dart` |
| Q9 | The survey name not proposed | `census_form_test.dart` (8) |
| Q10 | The delete question doesn't name the counts | `census_entry_view_test.dart` (3) |
| Q11 | An error under the closed fold doesn't open it | `census_form_test.dart` |
| Q12 | "Its counts and 1 photo is deleted with it." | `photo_item_test.dart` |
| Q13 | The plain form's "Hours worked" before "Amount" | QA's form test only |
| Q14 | Every entry's id in the lines' query | `census_providers_test.dart` (2) |
| Q15 | The proposed amount opens the fold | `census_form_test.dart` (4) |
| Q16 | A species already in the table added again | `census_form_test.dart` (2) |

QA's tests are the only ones that catch P9, P10 and Q13, and they also
catch P1, P2, P3, P4, P5, P7, P8, P12, Q1, Q3 and Q6.

**The developer's readings (none settled yet).**

| Reading | Verdict |
| --- | --- |
| 1. "The census part comes first": after the heading; for unplanned work after "Activity" and "What was done", "Activity" locked to Census | **Agreed.** For unplanned work "Activity" is what makes the form a census form, and the row and the part sit in one place in both cases |
| 2. "More details" opens for a value of the user's; the proposed amount isn't one | **Agreed.** Otherwise every survey under an "each" practice would open the fold for the "1" the form itself wrote. On "Edit entry" an amount equal to the proposal reads as the form's; nothing is lost, as the fold keeps its fields built and opens on an error (Q15 shows the tests depend on it) |
| 3. A kind the practice names but isn't built is "a census practice without a kind" | **Agreed**, as long as S07-8, S07-10 and S07-11 each add their line to `builtCensusParts` (each repeats AC2) |
| 4. "Edit entry" of a detail row of a kind not built is the plain form without the row, activity locked, Save through `EntryService`, the detail row left | **Agreed.** It is D57's split (the entry owns its fields) and keeps observation 9's rule; the Entry screen still shows the record's heading and counts |
| 5. AC10's query covers the list's census-activity entries, plain ones included; a list with none reads nothing; unreadable lines leave the list without them; the Entry screen's and the table's existing messages | **Agreed.** A plain census entry can gain a detail row, so it must be in the query (Q14 shows the tests pin it). Hiding the list for want of its lines would be worse than showing it without them |
| 6. Home's "Recent entries" and the Entries tab share one query; a feature's "Log entries" is one query across years | **Agreed**; the tile tests count one `watchSummaries` call in each case |
| 7. The Entry screen: classes of 0 left out; a several-class species with one counted shows its total ("Feral hog: 2 sows (2)"); the harvest part is its heading and its tile line until S07-11 | **Agreed.** "Texts and labels"' "a species with one class" is a one-class label set ("Songbirds: 12"), not one class counted |
| 8. QA round 1's observation 3 done | **Agreed**, confirmed above |
| 9. "Observers" on the census form only; the Entry screen keeps "Performed by" and "Amount" | **Agreed** for now: "Texts and labels" names the form only. It belongs on the owner's review of Sprint 7's texts on the phone |
| 10. Cells 132 dp times the text size; "12.0" refused by its message, not a keyboard filter | **Agreed.** "Fields and their rules" says a whole-number field refuses "12.0"'s point with "Enter a whole number from …"; a filter would hide the reason. The AC11 tests show the cells keep their width at 200% |

### Defects (round 4)

**D07-3 (S07-6, minor): a spotlight route whose measurements can't be
read shows no line and no message on its sheet.**

- Steps: QA's skipped test `feature_sheet_qa_test.dart`, "QA S07-6 AC1
  (round 4, D07-3): a spotlight route whose measurements can't be read
  says "This feature couldn't be loaded." on its sheet" (a
  `RouteVisibilityRepository` whose `watchMeasurementsFor` errors; open
  the route's sheet on the Map tab). Remove its `skip: true` to run it.
- Expected (AC1, and the developer's reading 6, "This feature couldn't be
  loaded." (the sheet's, when the route or its measurements can't be
  read)): the sheet says "This feature couldn't be loaded.", in the
  visible acres line or in place of the sheet.
- Actual: `_routeAcres` reads `ref.watch(routeMeasurementsProvider(…))
  .value`, which is null on an error, so a spotlight route gets
  `_RouteAcres(line: null)`: no line, no message, and the "Visible acres"
  button still shows, as while loading. A line of another type shows
  neither. The screen and the editor do show the message (QA's tests).
- Found by the test above; the developer's tests cover the screen's and
  the editor's messages, but not the sheet's.

### Observations (round 4)

16. **A list or "Edit entry" can drop to its loading state when a census
    entry or a survey comes (S07-7; low; a phone check).**
    `entryRowsProvider` and `featureEntryRowsProvider` return a bare
    `AsyncLoading` while `censusLinesProvider`'s key (the list's census
    entry ids) is new, and `entryCensusProvider` does the same while a
    new survey's `surveyLinesProvider` loads; by the code, `EditEntryScreen`
    then shows its spinner in place of the form. In the tests the first value
    comes before the next frame, so QA's tests see no spinner: the
    Entries list keeps its rows and its scroll position when a census
    entry is added, and the row's Save on "Edit entry" closes the form
    once. On the phone, drift's queries run on their own isolate, so for
    a frame the Entries tab, Home's "Recent entries" or a feature's "Log
    entries" may show a spinner, or lose its scroll position, after a
    census entry is saved, deleted or brought back with "Undo"; and a
    survey added to an entry by another writer while its "Edit entry" is
    open would rebuild the form, losing what was typed (not reachable
    before sync). Suggested: keep the previous lines while new ones load
    (`copyWithPrevious`, or watching the lines without returning loading
    once the list has rows). For S07-8's developer or a later clean-up;
    phone check below.
17. **A census entry stored with a date range loses its end date on "Edit
    entry" (S07-7; low; for the analyst).** The census form has one
    date, and `_setPart` turns "Date range" off as the form opens, after
    `_openCensus` read the values the form opened with. So a Save of any
    other field writes the end date as the start date (QA's "(as built,
    observation 17)" test: Aug 1 to Aug 5 becomes Aug 1 to Aug 1 when only
    the notes change), which D41 says a Save doesn't do. This build's
    forms don't write such an entry: the row hides while "Date range" is
    on, and no census form sends a range. But `CensusService.add` and
    `addDetail` don't refuse one, and a restored backup or a later sync
    could bring one in. Suggested: read the opened values after the part
    is set, or keep the stored end date when the form has one date; or
    have the census write path refuse a range (a validation, "date ranges
    crossing Dec 31" being one already).

### For the owner (round 4)

Nothing to decide. Two phone checks join the sprint file's list:

- Observation 16: on the phone, with a few screens of entries in the
  Entries tab, scroll down, open a census entry, delete it and tap "Undo";
  then log another survey from the tab. Does the list flash a spinner or
  jump to the top?
- S07-6 on the phone, as its handoff asks: draw a spotlight route, open
  its sheet, "Visible acres", "Add a measurement" (no criterion of S07-6
  needs a device; this is the texts' review, O67's pattern).

## Round 5: S07-8, S07-10, S07-20 and S07-21

On 2026-12-15 and 2026-12-16, in its own git worktree
(`.claude/worktrees/qa-s07-r5`), detached at `sprint-07` commit `9415200`
("Merge QA Sprint 7 round 4 into sprint-07"), with Flutter at
`/opt/flutter` and no Android SDK. S07-20 and S07-21 are `89f778b` (merged as `a4b3d21`), S07-8 is `4a152e0` (merged as
`47ae3ef`) and S07-10 is `57a5d7a` (merged as `5071c1c`, where the main
session kept both stories' lines in `census_parts.dart` and both hooks in
`entry_form_screen.dart`). QA changed no file under `app/lib/`: each probe
changed one line (one probe three, to confirm D07-4's cause) and was
restored with `git checkout`; `git status --short app/lib` was empty after
them. Two developers were building S07-9 and S07-11 (with D07-3's fix) on
the same machine.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-8 The count's form (CEN-1, CEN-3) | 11 | 9 | 2 (AC2, AC3) | 0 | Failed QA (D07-4, D07-5) |
| S07-10 Observations (CEN-1) | 6 | 6 | 0 | 0 | Done |
| S07-20 A measurement's unreadable date can be replaced | 5 | 5 | 0 | 0 | Done |
| S07-21 The picker's "More species" lists unlisted custom species | 5 | 5 | 0 | 0 | Done |

- **S07-8 fails on one clause each of AC2 and AC3 (D07-5 and D07-4, both
  minor).** D07-5: on new unplanned census work whose "Location on map"
  already names a line, the row's "Spotlight count" adds the last count's
  route beside it, so "Route" reads "Creek Road, North Loop" with "This
  count names two routes. Remove one."; the proposal's own comment says it
  proposes a route only "when the form names none". D07-4: "Edit entry" of
  a count removes a link another writer added while the form was open,
  whether the user changes the route or only the notes: the census Save
  gives `CensusService.update` the edit screen's current links as the
  links the form "opened" with, so the new link reads as removed by the
  user (D41). On one phone nothing adds a link to an entry while its
  "Edit entry" is open, so a user meets it only once sync lands. The code
  is S07-7's census Save; AC3 is where a criterion says it ("the entry's
  other features stay (D41)"). Everything else holds: the five paths and
  the row; the form's order and its proposals otherwise; the picker's
  lines with their miles and visible acres on the count's date; times
  past midnight and
  "10:40 PM to 12:50 AM (2 h 10 min)" in UTC and `TZ=America/Chicago`;
  each field's rule; every piece of advice at its edges, none blocking
  Save; the Entry screen's part and the map link on the run's date;
  counts saved as differences with a tally's lines kept; "Counts as"
  proposed once; a date moved to another year; 320 dp at 200% text, light
  and dark.
- **S07-10 is Done; no defect.** "Observed from" is proposed once from a
  feeder, a food plot or a blind or stand, on a new observation (and the
  row on a saved plain entry), never on "Edit entry"; the proposal isn't a
  change; a stored word this build doesn't know is shown as stored and
  kept; the Entry screen's line comes before the counts; the 500 entries
  are read with one query and the list is lazy.
- **S07-20 is Done; no defect.** "From the beginning" on for
  `2026-02-30` writes NULL with its history; a picked date writes it; a
  Save of the acres, miles or notes keeps the text and checks no date; the
  three cases are told apart; nothing writes a text that isn't a real
  date. QA added another writer's change while the editor was open (D41
  holds both ways).
- **S07-21 is Done; no defect.** "More species" is "Not shown", key for
  key; QA round 3's two changed assertions were changed only as far as
  S07-21 requires; a custom species turned off is picked in a count's
  form and saved under its own key, its one row listed again. QA round
  3's observation 13 is closed.
- **The merge holds.** Each part's proposals run once, in order: a
  count's route and observers (`part.propose()`), then the features told
  to the part (`_tellPartFeatures()`), then the amount, so "Counts as"
  follows the proposed route's miles; an observation's "Observed from"
  follows its features (at `_setPart`, after "Location on map", and when
  the features load), never on "Edit entry". D07-5 is the count's
  proposal itself, not the order. The two tests the main session changed
  check what they say (below).
- **Observations 18 to 20** are new; none blocks a story.
- **Of 15 one-line probes, 14 fail at least one test** (below); the
  fifteenth can't be caught through the app. QA's new tests are the only
  ones that catch three of them.
- QA added 39 tests (T1): five new QA files and new groups in four QA
  files. Three are skipped until their defect is fixed (D07-4's two,
  D07-5's one); two are "(as built, observation 18)" and "(as built,
  observation 19)".

### Results of analyze and test (round 5)

Run from `app/` after `flutter pub get`, with `TMPDIR` on disk (the
session's scratchpad, not `/dev/shm`). `df -h /` before the shards: 37 GB
free.

| Check | Result |
| --- | --- |
| `dart run build_runner build --delete-conflicting-outputs` | Wrote nothing new: `git status` unchanged afterwards |
| `flutter analyze` | No issues found! (before QA's tests, and again with them) |
| `dart format --set-exit-if-changed lib test tool` | 1,369 files, 0 changed (with QA's tests) |
| The stories' test files (`qa-s07-r5-focused.txt`: `test/features/log/census`, `test/core/domain/census` and 23 files) | Before QA's tests, in UTC: 891 (the run reported 894 passed: it loaded QA's three new tests in `census_advice_qa_test.dart`, written while it ran). With them: **927 passed, 3 skipped** in UTC and **927 passed, 3 skipped** in `TZ=America/Chicago`, none failed. The skips are D07-4's two tests and D07-5's one |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | All passed: **11,489 passed, 16 skipped, 0 failed** (835 files), each shard alone, with `TMPDIR` on disk. The 16 skips are the 13 before this round (round 1's 12 and D07-3's) and QA's three (D07-4's two, D07-5's one). Shards 1 and 2 ran on 2026-12-15; the session was then cut off by a usage limit while shard 3 ran. On 2026-12-16 shard 3 ran again on the same tree (nothing under `app/` changed after shard 1 started). Its first rerun had one test time out at 30 s (`restore_reminders_qa_round8_test.dart`, S03-5, with another agent's shard running beside it) and was then stopped by the session's time limit; its second ran whole and passed (`qa-s07-r5-shard3-cut.log`, `qa-s07-r5-shard3-killed.log`, `qa-s07-r5-shard3.log`) |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run -- --concurrency=2`) | Files | Passed | Skipped | Failed | Time | QA's round 5 files in it |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 279 | 3,586 | 5 | 0 | 24:51 | `route_visibility_repository_qa_test.dart` (3 more), `count_view_qa_test.dart`, `measurement_editor_qa_test.dart` (1 more) |
| 2 | 278 | 3,949 | 7 | 0 | 19:04 | `count_texts_qa_test.dart`, `species_picker_qa_test.dart` (1 more), `route_field_qa_test.dart` (D07-4's two skips) |
| 3 | 278 | 3,954 | 4 | 0 | 25:42 | `census_advice_qa_test.dart` (3 more), `count_part_qa_test.dart` (D07-5's skip), `observation_part_qa_test.dart` |
| All | 835 | 11,489 | 16 | 0 | 69:37, one after another | 5 new files and 8 tests in four QA files, 39 tests |

The developers' handoffs counted on other commits, and the shards move
files as files are added, so only the totals compare.

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):
`qa-s07-r5-analyze.log`, `qa-s07-r5-analyze2.log`,
`qa-s07-r5-format.log`, `qa-s07-r5-format2.log`, `qa-s07-r5-codegen.log`,
`qa-s07-r5-focused.txt`, `qa-s07-r5-focused-utc-pre.log`,
`qa-s07-r5-focused-utc.log`, `qa-s07-r5-focused-chicago.log`,
`qa-s07-r5-new-utc.log` (QA's first run, with three failures: two of
QA's own setup, fixed, and D07-4), `qa-s07-r5-new-utc2.log`,
`qa-s07-r5-new-json.log` (the count of QA's tests),
`qa-s07-r5-d07-4-unskipped.log`, `qa-s07-r5-d07-4-probe.log`,
`qa-s07-r5-shard1.log` to `qa-s07-r5-shard3.log` with
`qa-s07-r5-shardk-files.txt`, `.start`, `.end` and `.exit` for each, run
one after the other by `r5/run-shards.sh`; and `r5/probes.py`,
`r5/probes.out`, `r5/probes-r15b.out` (R15 again, with QA's test) and
`r5/probes/<id>.log`.

QA added 39 tests (36 run, 3 skipped), all formatted, filed by unit
(T1), importing no test file (T2; the helpers are `test/support/`'s):

- `test/features/log/census/route_field_qa_test.dart` (7, two skipped):
  a route redrawn and measured from Sep 1 reads its new miles and acres
  on Nov 28 and its old miles with "No visible acres" on Aug 12, in the
  picker and in "Route", whose advice and "Add visible acres" follow the
  date moved, and Save isn't blocked; a deleted line, and a line put on
  the map after the count's date, aren't offered; D07-4's two tests (a
  route changed, and the notes alone, with a link another writer added);
  choosing the route the count already has is no change; the picker and
  "Route" with a long name at 320 dp and 200% text, light and dark.
- `test/features/log/census/count_part_qa_test.dart` (7, one skipped):
  "Performed by" typed before the row adds a count stays as "Observers";
  D07-5's test; the discard question after a start time, an end time, a
  wind direction or a route alone, and none for a time set and cleared; "Log work here" on a feeder
  under "Spotlight miles" (the last route joins, "Counts as" 7.7 from its
  miles, nothing asked on leaving, Save links both); "Edit entry" and the
  row on a saved plain entry propose no route and no observers; the
  route's advice ("Two counts …", "The route changed …", "This count names
  two routes …") never blocks Save; and observation 18's "(as built)"
  test.
- `test/features/log/census/count_view_qa_test.dart` (4): a count on Aug
  12 reads the route's old miles and asks for acres, one on Nov 20 the new
  miles and none; "The route changed on …" on a count of Sep 1, not Aug
  31; "11:59 PM to 12:00 AM (1 min)"; observation 19's "(as built)" test.
- `test/features/log/census/observation_part_qa_test.dart` (7): unplanned
  work with a feeder chosen before the row adds the observation ("Feeder"
  and "Incidental observation" proposed once; a cleared place not proposed
  again); "Log work here" on a feeder ("Feeder", "Counts as" 1, nothing
  asked, Save); a known place cleared on "Edit entry" saved as none and
  its line gone; a stored word kept when a chip is tapped twice; the Entry
  screen's line for each of the five places, before the counts; the form
  at 320 dp and 200% text, light and dark.
- `test/core/domain/census/count_texts_qa_test.dart` (6): midnight and
  noon, 11:59 PM to 12:00 AM, an end a minute before the start (23 h 59
  min), "Ended 12:50 AM"; the weather line at 0, below zero and the
  ranges' tops, a blank direction; route rows with no miles, 0 acres and
  miles that aren't finite.
- `test/core/domain/census/census_advice_qa_test.dart` (3 more): "Two
  counts …" across years, Dec 31 and Jan 1, a time of day, Feb 29; the
  length at 6 h, 6 h 1 min (across midnight too), 0 min and 23 h 59 min;
  the wind and cloud at 0 and at their tops, the sources.
- `test/core/data/route_visibility_repository_qa_test.dart` (3 more,
  S07-20): "From the beginning" saved while another writer changed the
  acres; a kept unreadable date doesn't overwrite another writer's date;
  `2099-02-30` kept without a date error while a real future date is
  refused.
- `test/features/map/measurement_editor_qa_test.dart` (1 more, S07-20):
  the switch on asks on Back, on and off asks nothing, on and saved
  replaces the date and leaves the other measurement as it was.
- `test/core/widgets/species_picker_qa_test.dart` (1 more, S07-21): in a
  count's form, "Red stag" (turned off) picked from "More species",
  counted and saved under its own key, its one row listed again.

**"(as built)" tests that remain (T3).** Four:

- `route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built,
  observation 2): …", unchanged. Q261 is answered: S07-16 changes the rule
  and deletes the test.
- `entry_form_screen_qa_test.dart`, "QA S07-7 AC7 (round 4, as built,
  observation 17): …", unchanged. It stays until observation 17 is
  decided.
- New: `count_part_qa_test.dart`, "QA S07-8 AC9 (round 5, as built,
  observation 18): …". It stays until observation 18 is decided; closed
  "No change", it loses "(as built)".
- New: `count_view_qa_test.dart`, "QA S07-8 AC6, AC7 (round 5, as built,
  observation 19): …". Likewise for observation 19.

Two S07-21 test names say "(changed by S07-21)"; they aren't "(as built)"
tests and T3 doesn't apply to them.

### S07-8 The count's form (CEN-1, CEN-3)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `census_paths_test.dart`'s "S07-8 AC1" group (6), read and run: "Pick a practice", Home's "Scheduled in December" and "Overdue practices", the Agenda, a chore notification with v0.6.0's route, "Log work here" on a spotlight route (the route as "Route"), each with the built parts; the row offering "Spotlight count", "Observation", "Other survey" in that order. QA read `_openCensus`: new work by `censusFormFor`, the count's maker in `builtCensusParts` | PASS |
| 2 | `count_form_test.dart`'s AC2 group (5): the order top to bottom, the date (Nov 28), the last count's route and observers, the two rules' texts, nothing else filled in, no discard question for the proposals; "Log work here" on a line and on a point; nothing to propose; a last route off the map that day; the form keeps what it opened with. QA: "Log work here" on a feeder under a miles practice; "Edit entry" and the row on a saved plain entry propose nothing; "Performed by" typed before the row adds a count stays as "Observers". **A line chosen in "Location on map" before the row adds a count gets the last count's route beside it (D07-5).** Probes R2 and R15 (R15 caught only by QA's test) | **FAIL** (D07-5) |
| 3 | `count_form_test.dart`'s AC3 group (3), `count_runs_test.dart`, the repository's "S07-8" group, `count_texts_test.dart`. QA: the rows' miles and acres on the count's date for a route redrawn and measured since, "Route" following a date moved, a deleted line and a line not yet on the map not offered, the same route chosen again is no change, 320 dp at 200% text. **A link another writer added while "Edit entry" is open is removed by the Save (D07-4).** Probes R7, R12, R13 | **FAIL** (D07-4) |
| 4 | `count_form_test.dart`'s AC4 group (2: 10:40 PM to 12:50 AM with "Ends after midnight", stored 1360 and 50 on Nov 28, the Entry screen's line; times emptied); `count_texts_test.dart`. Run in UTC and `TZ=America/Chicago`. QA: midnight, noon, 1 min and 23 h 59 min, "11:59 PM to 12:00 AM (1 min)" on the Entry screen; a time alone is a change, set and cleared none. Probe R1 | PASS |
| 5 | `count_form_test.dart`'s AC5 group (3: each field at both ends and one past, "72.0", "ten", 201 characters; the ten words and Save; "NNW" kept). QA: the weather line's edges | PASS |
| 6 | `census_advice_test.dart`'s S07-8 groups (14), `count_form_test.dart`'s AC6 group (5), `count_view_test.dart`'s AC6 group (2). QA: "Two counts …" across years, Dec 31 and Jan 1, Feb 29 and with a time of day; the length at 6 h and 6 h 1 min across midnight, 0 min, 23 h 59 min; wind and cloud at 0 and the tops; the acres advice and "Add visible acres" following the count's date on the form and the Entry screen; "The route changed on …" on the Entry screen before and after; Save not blocked by the route's advice either. Probe R8 | PASS |
| 7 | `count_view_test.dart`'s AC7 group (3: the lines; the route's link opens the map on Aug 12 with the visit card and the sheet; "No route", "Started 9:42 PM", "Wind calm", "Nothing counted"). QA: the route's miles on the count's date; a deleted route reads "North Loop (deleted)" and opens nothing (observation 19). Probe R9 | PASS |
| 8 | `count_form_test.dart`'s AC8 test (bucks 3 + a tap + 2 from the form = 6, lines 1, 2 and 3; does 5 + a tap, untouched by the form) | PASS |
| 9 | `count_form_test.dart`'s AC9 group (4). QA: 7.7 from the route "Log work here" joined; observation 18 (the proposed miles stay when the route is changed). Probe R6 | PASS |
| 10 | `count_form_test.dart`'s AC10 test (moved to 2025, "plan-year-advice" shows, saved Aug 12, 2025, census year 2025, survey kept). S07-12 isn't built, so the season itself is S07-12's to show | PASS |
| 11 | `count_form_test.dart`'s AC11 tests (light and dark: the table scrolls sideways, cells keep their width, eleven fields at least 48 dp and 280 dp wide, no cut text, the discard question after a species and after the weather alone). QA: the picker and "Route" with a long name at 320 dp and 200%; the discard question after a time, a direction or a route alone | PASS |

**What the brief asked to check.**

- **The route picker's lines and their visible acres on the count's
  date:** AC3 above. `routeChoices` lists live lines whose history has a
  place on the date, spotlight routes first, then by name; each row reads
  its route's measurements and works out the miles and acres for the
  count's date (`routeAcresOn`).
- **Changing the route changes only that link (D41):** `withRoute` keeps
  points and areas and replaces lines only, and the census Save sends the
  links added and removed. Within one phone that holds (the developer's
  tests and QA's same-route test). With another writer, it doesn't
  (D07-4).
- **Times past midnight:** AC4 above; the story's files and QA's pass in
  UTC and in `TZ=America/Chicago` (the clock is 3 PM local, so today is
  Nov 28 in both, and the count stays on the night it started).
- **Every advice at its edges, never blocking:** AC6 above.
- **Counts as differences with a tally's lines kept:** AC8 above.
- **"Counts as" proposed once:** AC9 above, and observation 18.
- **320 dp at 200% text:** AC11 above.
- **The merge.** `census_parts.dart` has both lines (`count`,
  `observation`), and `builtKinds` offers them in `censusKindsInOrder`'s
  order. In `entry_form_screen.dart`, `_setPart` runs `part.propose()`
  (new records only), then `_tellPartFeatures()`, then the amount: QA's
  "Log work here" on a feeder test shows "Counts as" following the route
  the count's proposal adds (7.7), and R2 (proposals on edit instead of
  new) fails 9 tests. `_opened = true` comes after `_openCensus()` and the
  `listenManual`, so a part's proposals in `initState` change the form's
  values without `setState`. `_setPart`'s `_tellPartFeatures()` is the call
  that proposes on a new form (R3, which takes it away, fails 10 tests):
  a new census form waits for the count's proposals, which read the map's
  features, so they are loaded when the part is set. The `listenManual`
  covers features that load later (the row on "Edit entry") and changes
  to them. The main session's two test changes: `census_form_test.dart`'s "S07-7 AC4, S07-10 AC1 …" pumps the
  map without the count plus the observation and expects "Observation"
  and "Other survey" offered, the count and harvest not; and
  `census_paths_test.dart`'s "S07-8 AC1 …" expects `['Spotlight count',
  'Observation', 'Other survey']` with the built map. Both are right, and
  together they pin the order and the kinds. S07-10's own change to S07-7
  AC1's "kind not built" test was superseded by S07-8's (the map without
  the count), which checks the same thing.

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. The order (Date, Route, Observers, the rules, the table, the times, the weather, Notes, Photos, "More details"); no "Location on map" on a count, its points and areas kept and listed on the Entry screen | **Agreed.** Design 6.1: "on a count 'Location on map' reads 'Route' and takes one line". A point that "Log work here" or an older entry linked can't be seen or removed on the count's form; the Entry screen lists it. Worth the owner's look on the phone |
| 2. The last count by its survey's `created_at`, then entry id; its route only when it is one live line on the map that day; "Log work here" on a line names it, on a point the last route joins; proposals read before the form shows and kept; none on "Edit entry" or for unplanned work changed to Census | **Agreed**, and the build should do what it says: a line the form already names, from "Location on map" on unplanned work, is "the route", and the last count's shouldn't join it (D07-5). QA's tests confirm "Edit entry" and the row on a saved plain entry propose no route and no observers (an old entry shouldn't take tonight's crew), while an observation's row on a saved plain entry does propose its place from that entry's own features: the difference is right |
| 3. AC9 in miles: proposed when the part is added, and again when a route is chosen while "Counts as" is empty, on a new count only; a typed value stays | **Agreed as far as it goes**: a proposed value that the user never touched doesn't follow a later route change (observation 18) |
| 4. The acres advice with one route and no acres on the date; several routes only their own advice; "Add visible acres" over the form or the Entry screen | **Agreed**, except for a deleted route (observation 19) |
| 5. "The route changed on …" on a count dated on or after the change | **Agreed** (design 6.5). QA's Entry screen test shows Aug 31 quiet and Sep 1 advised |
| 6. "3 counts of North Loop on Aug 12. …"; a count with several routes matches none | **Agreed** |
| 7. Texts not in "Texts and labels" | **Agreed**, for the analyst to add and the owner to review: the clear buttons' tooltips, "None", "Ended 11:52 PM", "7 h", "0 min", "North Loop · No visible acres" with no miles, "Wind calm" and "Wind 6 mph variable" (the picker says "Calm" and "Variable"), and one the reading leaves out: the picker's title "Route" (`CountTexts.chooseRoute`) |
| 8. Wind and cloud advice only for a value in range | **Agreed**: out of range, the error alone says what to fix |
| 9. AC10 tested as the date and census year | **Agreed** until S07-12 shows the season |
| 10. The count's own Entry screen part, its counts read as S07-7's | **Agreed** |

### S07-10 Observations (CEN-1)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `observation_part_test.dart`'s AC1 group (6: "Pick a practice", Home's two rows, the Agenda, a chore notification with v0.6.0's route, "Log work here" on a stand, the row offering "Observation"); `census_form_test.dart`'s "S07-7 AC4, S07-10 AC1 …" and `census_paths_test.dart`'s "S07-8 AC1 …" as merged | PASS |
| 2 | `observation_part_test.dart`'s AC2 group (3: the fields, Save with its feature, place and counts, "Edit entry" with its place and the discard question); `observation_test.dart`. QA: the chips at 320 dp and 200% text, light and dark (wrapped, at least 48 dp, none cut). The order is S07-7's frame (observation 20) | PASS |
| 3 | `observation_part_test.dart`'s AC3 group (10) and `observation_test.dart` (2). QA: a feeder chosen before the row adds the observation; a cleared place not proposed again after "Location on map" is reopened; "Log work here" on a feeder. Probes R3 and R4 (R5 can't be caught through the app) | PASS |
| 4 | `census_entry_view_test.dart`'s "S07-10 AC4" group (2), `observation_part_test.dart`'s AC4 group (2), `observation_test.dart`. QA: each of the five places' lines, before the counts; a known place cleared and saved as none, its line gone; an unknown word kept when a chip is tapped twice, and no discard question then | PASS |
| 5 | `observation_part_test.dart`'s AC5 group (3: "Incidental observation" proposed and kept when typed; "Counts as" 1 for `each`; blank for `hours`). QA: both proposed together with "Observed from" when the row adds the observation to unplanned work | PASS |
| 6 | `entry_tile_test.dart`'s "S07-10 AC6" (widget: one `watchSummaries` call with the 500 ids, no `getSummaries`, fewer than 100 tiles built, within 1 s) and `census_providers_test.dart`'s (unit: every row carries its line, one query). Passed in each run here (UTC, Chicago, its shard) | PASS |

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. AC6's limit: no Entries list test has one; NFR-3's 1 s, with the list lazy | **The reading holds.** QA searched `test/` too: no test of a list has a time limit (`Stopwatch` appears only in tests of other things: start-up, the map, imagery, reports, migrations, the network check, address lookup; the one NFR-3 test of a screen, S03-8's, checks the Map tab is built only when opened, not a time). The strong evidence is the one query and the lazy list; the 1 s is a host's wall-clock time, not a phone's, and can only flag a gross regression. A phone check is listed below |
| 2. Proposed once, on new observations (and the row on a saved plain entry), never on "Edit entry" or again | **Agreed**; QA's tests confirm it after the merge |
| 3. Different places propose nothing | **Agreed** |
| 4. The proposal isn't a change | **Agreed** (as S07-7's reading 2 for the amount) |
| 5. Cleared by tapping the selected chip; an unknown word kept unless a place is chosen | **Agreed.** So an unknown word can't be cleared to "not recorded" from the form, only replaced; that is D16 and D41's side, and no v0.7.0 phone stores one |
| 6. No line when none is recorded; the line before the counts | **Agreed** |

### S07-20 A measurement's unreadable date can be replaced

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The repository's "S07-20 AC1" (one update, NULL, `effective_from: "2026-02-30" -> null`); the editor's "S07-20 AC1" (the row "From the beginning · 400.00 visible acres"). QA: the same while another writer changed the acres (their 450 kept, only the date written, the first measurement's derived id kept); the switch on asks on Back, on and off doesn't, and saved leaves the other measurement untouched. Probe R10 | PASS |
| 2 | The editor's "S07-20 AC2" (Sep 1, 2026 picked, '2026-09-01', "From Sep 1, 2026 · 400.00 visible acres") and the unit "S07-20 AC2 (unit)" with its history line | PASS |
| 3 | The repository's "S07-20 AC3" (acres, miles, notes: no `effective_from` column, the text kept, no date line, an unchanged Save writes nothing); the editor's three AC3 tests and the switch on and off. QA: a kept text doesn't overwrite another writer's date (Mar 1 stays); `2099-02-30` kept with no date error | PASS |
| 4 | The repository's two AC4 tests (five forms, every pair, `changedColumnsFrom` equal to `changesFrom`'s keys; the three cases from a row; `add` and `update` refused `invalid`, nothing written, one unreadable text to another refused too). QA: a real future date still refused after a kept one. Probe R14 | PASS |
| 5 | S07-6's and S07-4's tests unchanged and passing: the commit's test diff only adds lines, except two header comments; "S07-6 AC2 (QA observation 7)" and QA round 4's editor and screen tests pass | PASS |

**The analyst's checks** (the readings' S07-6 row 8, and the story's
notes): the silent no-op is gone (AC1's widget test fails on the code
before, as the developer checked; QA's probe R10 fails it and QA's
editor test); showing
and keeping such a date is unchanged (QA round 4's tests pass); the rules
check only the changed columns (`refuseInvalid(…, columns:)`), so a kept
text never trips "Date can't be in the future"; no schema change, no new
text, no test renamed. The developer's reading (an `unreadableDate`
holding a real date's text is refused, not normalized) is **agreed**:
only `MeasurementFields.opened` sets it, from a row's text that isn't a
real date.

### S07-21 The picker's "More species" lists unlisted custom species

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `species_picker_test.dart`'s "S07-21 AC1" (the fold equals the screen's "Not shown" key for key, the bundled rest, "Emu", "Red stag", "Add a species" last; names without kind; "Bison" with the listed). QA: in a count's form, "Red stag" is not with the listed and is in the fold. Probe R11 | PASS |
| 2 | "S07-21 AC2" (the same row id and key written `listed` 1, no row added, "Red stag" returned, then among the listed). QA: picked from the count's form, counted, saved under its key; the property has one species row, the same id, listed | PASS |
| 3 | "S07-21 AC3" (refused and failed: the message, the picker stays, the row stays off, a retry returns it) | PASS |
| 4 | `species_list_test.dart`'s "S07-21 AC4" group (the bundled file with no rows and rows of every kind; an empty file; every species listed; 200 seeded catalogs). `moreSpecies` is `notShown` itself | PASS |
| 5 | "S07-21 AC5" (light, dark: 320 dp at 200%, a long custom name, the guidelines, rows at least 48 dp, nothing cut) | PASS |

**The analyst's checks** (the story's notes and "For S07-7's QA"): a
custom row shows its name as typed, without its kind; no new text, route
or schema change; S07-5's two tests that pinned the bundled-only fold
changed with a dated "S07-21 (2026-12-14)" comment and their other
assertions kept; no S07-7 test pinned the fold (QA round 4).

**QA round 3's two changed assertions.** Compared with `f8aa9f9`, QA's
four files differ only in those two tests (and one header comment):

- `species_picker_qa_test.dart`: the one expectation that the species
  turned off is in no row became "it is in exactly one row,
  `species-more-<key>`"; the second half ("Add a species" with the same
  name advises it, adds a second species with a new key, leaves the
  first off) is unchanged.
- `species_list_qa_test.dart`: the expectation that no custom key is in
  `moreSpecies` became `['custom.e', 'custom.d']` (by name, as
  `notShown`); the `shown` and `notShown` checks are unchanged.

Both are exactly what S07-21 requires; nothing else was weakened.
`species_box_qa_test.dart` and `species_screen_qa_test.dart` are
unchanged.

**Probes.** Each changed one line of `app/lib/`, ran the files named in
`r5/probes.py` (the developer's and QA's for that unit) in UTC, and was
restored with `git checkout`.

| # | The change | Caught by |
| --- | --- | --- |
| R1 | "Ends after midnight" for a later end instead of an earlier one | `count_texts_test.dart` (2), `count_form_test.dart`'s AC4 test, QA's text tests (2) |
| R2 | A part's proposals on "Edit entry" instead of on new records | `count_form_test.dart` (6), QA's part tests (3) |
| R3 | `_setPart` doesn't tell the part its features | `observation_part_test.dart` (8), QA's observation tests (2) |
| R4 | An observation proposes "Observed from" on "Edit entry" too | `observation_part_test.dart` |
| R5 | An observation's inputs count the proposed place | None: equivalent in the app. A new census form waits for the count's proposals, which read the map's features, so the place is proposed before D42's snapshot; on "Edit entry" the row adding a kind is itself a change |
| R6 | A route chosen replaces a typed "Counts as" | `count_form_test.dart`'s AC9 test, QA's observation 18 test |
| R7 | Choosing a route drops the entry's points and areas | `count_form_test.dart` (2), QA's same-route test |
| R8 | "Two counts …" ignores the year | QA's advice test only |
| R9 | A deleted route's line opens the map | QA's Entry screen test only |
| R10 | "From the beginning" on keeps the unreadable text | `measurement_editor_test.dart`'s S07-20 AC1, QA's editor test |
| R11 | "More species" back to the bundled list alone | 11 of the developer's tests, QA's round 3 tests (2) and round 5 test |
| R12 | The picker lists every line, on the map that day or not | `count_form_test.dart`'s AC3 test, QA's picker test |
| R13 | The picker's rows read Nov 28 whatever the count's date | `count_form_test.dart`'s AC3 test, QA's date test |
| R14 | An unreadable date isn't an error, so `add` and `update` write it | The repository's S07-20 AC4 tests (2) |
| R15 | The last count's observers replace typed ones | QA's "Performed by" test only (first run: none, which led to it) |

QA's tests are the only ones that catch R8, R9 and R15, and they also
catch R1, R2, R3, R6, R7, R10, R11, R12 and R13. R5 is the one that no
test can catch through the app (above).

### Defects (round 5)

**D07-4 (S07-8, minor): "Edit entry" of a census entry removes a link
another writer added while the form was open.**

- Steps: QA's two skipped tests in `route_field_qa_test.dart`, "QA S07-8
  AC3 (round 5, D07-4): …" (a count of North Loop and a feeder; while its
  "Edit entry" is open, another writer links a second feeder; choose
  Creek Road and Save, or change only the notes and Save). Remove their
  `skip: true` to run them.
- Expected (AC3, D41: "a list (… an entry's features) is saved as what
  was added, changed and removed since it opened"): the second feeder's
  link stays; only North Loop's link goes when the route is changed, and
  nothing is unlinked when only the notes change.
- Actual: the second feeder is unlinked in both cases. `_writeCensus`
  gives `CensusService.update` `opened.featureIds: widget.featureIds`,
  and `EditEntryScreen` rebuilds `_EntryForm` with the links as they are
  now (`entryLinkedFeaturesProvider`), so the "opened" links include the
  new one, which the form's own links don't: it reads as removed. QA's
  probe that kept the links the form opened with in `initState` (three
  lines, restored) makes both tests pass.
- Reach: not on one phone today (nothing links a feature to an entry
  while its "Edit entry" is open); with sync, a Save on one phone undoes
  another phone's link. It is S07-7's census Save, so observations and
  other surveys have it too; S07-8 AC3 is the criterion that states it.
- Found by QA's tests above; the developer's D41 tests cover counts and
  notes from another writer, not links.

**D07-5 (S07-8, minor): a count added to new unplanned work whose
"Location on map" already names a line gets the last count's route
beside it.**

- Steps: QA's skipped test in `count_part_qa_test.dart`, "QA S07-8 AC2
  (round 5, D07-5): …": the property's last count was on North Loop;
  "Unplanned work", "Census", "Location on map", Creek Road, "Done"; then
  "Add counts or a harvest record", "Spotlight count". Remove its `skip:
  true` to run it.
- Expected (AC2: "the route (the property's last count's route, or the
  line "Log work here" named)" is filled in; `CountPart.propose`'s own
  comment: "its route when the form names none"; the developer's reading
  2: the last count's route joins a point or an area): "Route" is Creek
  Road, the line the user chose.
- Actual: "Route" reads "Creek Road, North Loop", with "This count names
  two routes. Remove one."; saved as it stands, the count has two routes
  and so no route of its own (rule 1), and no acres per deer. `propose()` adds the proposed
  route whenever the form's features don't contain it, without asking
  whether they already hold a line. The user can remove one in the
  picker, and the advice says so; nothing is lost.
- Found by QA's test above. A planned count from "Log work here" on a
  line isn't affected (the named line is the proposal).

### Observations (round 5)

18. **"Counts as" keeps the first route's miles when the route is changed
    on a new count (S07-8 AC9; low; for the analyst).** Under a practice
    counted in miles, a new count proposed on North Loop gets "Counts as"
    7.7; choosing Creek Road (4.1 miles) leaves 7.7, under the closed
    "More details", and the count adds 7.7 miles toward the practice
    (QA's "(as built, observation 18)" test). That follows D57 and AC9's
    "proposed once", and the developer's reading 3 re-proposes only when
    the field is empty. But the 7.7 was the form's, not the user's (S07-7's
    reading 2 treats it so for the fold and the discard question), and it
    is no longer "the run's miles". Suggested: while "Counts as" still
    holds the value the form proposed, a route chosen proposes again; a
    typed value stays. The analyst decides; if no change, the test loses
    "(as built)".
19. **A count whose route was deleted offers "Add visible acres", which
    opens "This feature was deleted." (S07-8 AC6, AC7; low; for the
    analyst).** A deleted route's measurements go with it (D38), so its
    counts ask for visible acres on the form and the Entry screen, with a
    button to a screen that can't add them. The route's line itself reads
    "North Loop (deleted)" and opens nothing, as it should. Suggested: no
    "Add visible acres" (and perhaps no acres advice) for a deleted route.
    QA's "(as built, observation 19)" test pins it.
20. **An observation's "Location on map" sits below "Observers" and the
    notes, far from "Observed from" (S07-10 AC2; low; the owner's phone
    review).** The observation uses S07-7's frame: the part ("Observed
    from" and the counts table) first, then the date, "Observers", notes,
    "Location on map", photos. AC2 lists the fields without an order and
    S07-7 AC6 puts the part first, so this passes. Design 6.1 lists
    "Observed from" and "location on the map" together, and the place is
    proposed from the location; the owner may want them side by side, as
    a count's "Route" is placed by `CountPart.layout`.

### For the owner (round 5)

Nothing to decide. Two phone checks join the sprint file's list:

- S07-8, as its handoff asks: "Log work", "Spotlight counts", choose a
  route, type the table and the times 10:40 PM to 12:50 AM, Save, open
  the entry. Does the order of the form read well (and observation 20's
  for an observation)?
- S07-10 AC6: with a year of a few hundred entries, the Entries tab opens
  and scrolls without a pause.

## Round 6: S07-9, S07-11, and the retest of S07-6 (D07-3)

On 2026-12-16, in its own git worktree (`.claude/worktrees/qa-s07-r6`),
detached at `sprint-07` commit `85eac47` ("Merge QA Sprint 7 round 5
into sprint-07"), with Flutter at `/opt/flutter` and no Android SDK.
S07-9 is `fe2e090` (built on `47ae3ef`, merged as `1223f4b`); S07-11 and
D07-3's fix are `953cdb6` (built on `9415200`, merged as `2f2cd3b`, where
the main session kept both sides of `census_providers_test.dart` and
`entry_tile_test.dart`, and in `entry_form_screen.dart` S07-9's "Start
counting" block with S07-11's `_moreHasError`). QA changed no file under
`app/lib/`: each of 15 probes changed one line and was restored with
`git checkout`; `git status --short app/lib` was empty after them. Two
developers and the main session shared the machine.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-9 The tally | 18 | 17 | 0 | 1 (AC17) | Done |
| S07-11 Harvest records (CEN-6) | 12 | 12 | 0 | 0 | Done |
| S07-6 Routes and visible acres (CEN-3), retest of D07-3 | 1 (AC1) | 1 | 0 | 0 | Done |

- **S07-9 is Done; no defect.** "Start counting" is three taps from Home
  and saves the count with its start time and position, then puts the
  tally in the form's place; a tap shows at once, is one line, never
  counts twice (a slow write, a write that answers after its line is
  read back, a held tap that fails after a later one was written, "Undo"
  of a tap still on its way and the tally left before it ends: QA's
  tests); one `SUM` a tap (AC18); a stale `census.activeRun` is cleared
  only while it still names that entry, also when another count is
  started between the read and the clear (QA's test); a restore clears
  it (QA's test through `DeviceIdentity.renew`, the app's
  `afterRestore`); the tally route and its two dialogs are on the system
  bar guard's list; a count from 10:40 PM to 12:50 AM stays on Nov 28 in
  UTC, `America/Chicago` and `Australia/Sydney`. AC15's Android half
  (`MainActivity.kt`) was read, not compiled: it is the CI build of
  `2f2cd3b` (the main session) and the phone check. AC17 is the owner's
  phone check.
- **S07-11 is Done; no defect.** No species name is in the code (only in
  doc comments): the fields follow the group's `antlers` and `lactation`
  facts and the sex. Measures are written by key: a key this build
  doesn't know, and a known key stored as text (`"inside_spread_in":
  "wide"`), are kept until the field is typed in (QA's test); points are
  JSON integers. AC9's advice shows its source, "Source: Appendix A:
  Census …", on the form and the Entry screen. A harvest at 11:55 PM on
  Dec 31, 2026 is dated Dec 31 under version 1 and in 2026; one at 12:05
  AM on Jan 1, 2027 is dated Jan 1 under version 2 (from Jan 1, 2027),
  in 2027's progress and entries, in all three zones. The four taps from
  Home run on a 393 × 851 dp screen with no scrolling.
- **S07-6 is Done: D07-3 is fixed.** The sheet's visible acres line says
  "This feature couldn't be loaded." and "Visible acres" goes when the
  measurements can't be read, also when they become unreadable after the
  line showed (QA's new test); the rest of the sheet stays. QA round 4's
  test runs unskipped and passes.
- **The merges hold.** "Start counting" and Save both open "More
  details" for an error there: a count's "Counts as", and a harvest's own
  fields (an antler measure, the weight) and the entry's fields it puts
  there ("Hunter"); a hidden antler field's error doesn't block (QA's
  tests). In one Entries list the count in progress carries "In
  progress" with its counts line, and a harvest of the same night its
  harvest line and no chip. `census_parts.dart` builds the four kinds,
  with the count's and the harvest's proposals.
- **D07-4 (S07-8, open) reaches "Start counting" on "Edit entry" too**
  (Q249): `_saveStarted` sends `opened.featureIds: widget.featureIds`,
  as the census Save does. QA added a skipped test so D07-4's fix covers
  it; no new defect.
- **Observations 21 to 23** are new; none blocks a story. 21 and 22 are
  the tally's undo bar; 23 is S07-10's form test, which failed in
  `Australia/Sydney` only (its clock, not the app), fixed by QA.
- **Of 15 one-line probes, 13 fail at least one test** (below); the other
  two are equivalent in the app. QA's new tests are the only ones that
  catch five of them.
- QA added 20 tests (T1): four new QA files and six more tests in two QA
  files. One is skipped (D07-4's, above); three are "(as built)"
  (observations 21 and 22).

### Results of analyze and test (round 6)

Run from `app/` after `flutter pub get`, with `TMPDIR` on disk (the
session's scratchpad).

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found! (before QA's tests, and again with them) |
| `dart format --set-exit-if-changed lib test tool` | 1,389 files, 0 changed (with QA's tests) |
| `build_runner` | Not needed: no table or generated file changed in `fe2e090` or `953cdb6` |
| The stories' test files (`qa-s07-r6-focused.txt`: 62 files, `test/features/log/census`, `test/core/domain/census` and the files the two commits touched) | Before QA's tests, in UTC: **626 passed, 3 skipped**. With them: in UTC **676 passed, 3 skipped, 1 failed**: QA's own first observation 22 test, which relied on the order of two lines sharing the test clock's created time (fixed: the clock moves on before the tap; then 5 runs of it pass); in `TZ=America/Chicago` **677 passed, 3 skipped**; in `TZ=Australia/Sydney` **676 passed, 3 skipped, 1 failed**: S07-10 AC2's form test, whose clock is 3 PM UTC, Nov 29 in Sydney (observation 23; QA fixed its clock). The three files QA changed afterwards (`entry_form_screen_qa_test.dart` with D07-4's test, `tally_screen_qa_test.dart`, `observation_part_test.dart`) then ran again in UTC and Sydney: **47 passed, 1 skipped** each. The skips are D07-4's two (round 5) and D07-5's one, and D07-4's new one |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | All passed: **11,647 passed, 16 skipped, 0 failed** (845 files), each shard alone, started only with at least 6 GB available, `TMPDIR` on disk. The 16 skips are round 1's 12, D07-4's two and D07-5's one (round 5), and D07-4's new one (round 6); D07-3's skip is gone (its test runs and passes) |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run -- --concurrency=2`) | Files | Passed | Skipped | Failed | Time | QA's round 6 files in it |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 282 | 3,873 | 7 | 0 | 26:04 | none |
| 2 | 282 | 3,784 | 1 | 0 | 24:40 | `tally_screen_qa_test.dart`, `census_providers_qa_test.dart`, `entry_tile_qa_test.dart` |
| 3 | 281 | 3,990 | 8 | 0 | 23:41 | `entry_form_screen_qa_test.dart` (5 more, D07-4's new skip), `harvest_part_qa_test.dart`, `feature_sheet_qa_test.dart` (1 more), `observation_part_test.dart` (its clock) |
| All | 845 | 11,647 | 16 | 0 | 74:25, one after another | 4 new files and 6 tests in two QA files, 20 tests |

The developers' handoffs counted on other commits, and the shards move
files as files are added, so only the totals compare.

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):
`qa-s07-r6-analyze.log`, `qa-s07-r6-analyze2.log`, `qa-s07-r6-format.log`,
`qa-s07-r6-focused.txt`, `qa-s07-r6-focused-utc-pre.log` (before QA's
tests), `qa-s07-r6-focused-utc.log`, `qa-s07-r6-focused-america-chicago.log`,
`qa-s07-r6-focused-australia-sydney.log`, `qa-s07-r6-rerun-utc.log`,
`qa-s07-r6-rerun-australia-sydney.log`, `qa-s07-r6-d07-4-unskipped.log`
(D07-4's new test, unskipped, fails), `qa-s07-r6-shard1.log` to
`qa-s07-r6-shard3.log` with `qa-s07-r6-shardk-files.txt`, `.start`,
`.end` and `.exit` for each, run one after the other by
`r6/run-shards.sh`; and `r6/probes.py`, `r6/probes.out` and
`r6/probes/<id>.log`. (`qa-s07-r6-focused-wrongpaths.log` is a first
run QA stopped: its file list had the wrong prefix.)

QA added 20 tests (19 run, 1 skipped), all formatted, filed by unit
(T1), importing no test file (T2; the helpers are `test/support/`'s):

- `test/features/log/census/tally_screen_qa_test.dart` (7, new): a tap
  whose line is read back before its write answers shows 1, before and
  after the answer, and the next tap 2; of three taps, the second (held)
  fails after the third was written: only it steps back, the bar keeps
  naming the third, "Undo" then names the first, and the next tap counts
  from what is stored; "Undo" of a tap still on its way, then Back before
  the write ends: the line is written and then removed, and the tally
  opened again shows 0; a tap still on its way when the tally is left is
  written and shown when it opens again, with no message; observation
  21's "(as built)" test; observation 22's two "(as built)" tests.
- `test/core/app/census_providers_qa_test.dart` (2, new): a value naming
  a deleted count, cleared just as another count is started (the
  settings' `removeValue` finds the new value): the new count stays named
  and is the count in progress; a restore's `DeviceIdentity.renew`
  clears a count in progress the restored database names, and leaves the
  count as it was.
- `test/features/log/entry_form_screen_qa_test.dart` (5 more): "Start
  counting" with "-1" in "Counts as" under a closed "More details" opens
  it with the error, saves nothing and opens no tally, then starts once
  fixed; Save of a count with "abc" there opens it too; a harvest's
  "Hunter" of 101 characters under the closed fold: Save opens it with
  "Use 100 characters or fewer"; a buck's "Antler points, left" of 99
  under the closed fold: Save opens it, and with "Doe" the hidden field
  doesn't block and writes `{}`; D07-4's skipped test for "Start
  counting" on "Edit entry".
- `test/features/log/census/harvest_part_qa_test.dart` (4, new): 11:55
  PM on Dec 31, 2026 and 12:05 AM on Jan 1, 2027, each from Home with
  version 2 from Jan 1, 2027 (the date, the version, "2 of 10 head" and
  "1 of 10 head", the year's entries); `"inside_spread_in": "wide"` shown
  as stored on the Entry screen, kept by a Save of the age and the points
  (`"points_left":4`), replaced by 16.5 once typed, `beard_length_in`
  kept throughout; AC9's advice with "Source: Appendix A: Census …" on the
  Entry screen and the form, and none for a buck with a gross score.
- `test/core/widgets/entry_tile_qa_test.dart` (1, new): the count in
  progress and a harvest of the same night in the Entries list (the chip,
  "3 white-tailed deer: 3 does; 2 feral hogs", "White-tailed deer · Buck
  · 3.5 years · 142 lb", the banner on Entries).
- `test/features/map/feature_sheet_qa_test.dart` (1 more): D07-3's
  retest with measurements that become unreadable after the line showed.

QA also changed one developer test, with a dated comment and nothing
weakened: `observation_part_test.dart`'s "S07-10 AC2: it shows the date
(today), …" now runs on `localMoment(2026, 11, 28)` (3 PM local) in place
of the default 3 PM UTC (observation 23).

**"(as built)" tests that remain (T3).** Seven:

- `route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built,
  observation 2): …", unchanged (S07-16 changes the rule and deletes it).
- `entry_form_screen_qa_test.dart`, "QA S07-7 AC7 (round 4, as built,
  observation 17): …", unchanged, until observation 17 is decided.
- `count_part_qa_test.dart`, "QA S07-8 AC9 (round 5, as built,
  observation 18): …", unchanged, until observation 18 is decided.
- `count_view_qa_test.dart`, "QA S07-8 AC6, AC7 (round 5, as built,
  observation 19): …", unchanged, until observation 19 is decided.
- New: `tally_screen_qa_test.dart`, "QA S07-9 AC4, AC6 (round 6, as
  built, observation 21): …", until observation 21 is decided.
- New: `tally_screen_qa_test.dart`, the two "QA S07-9 AC4, AC5 (round 6,
  as built, observation 22): …" tests, until observation 22 is decided.

### S07-9 The tally

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `count_form_test.dart`'s "S07-9 AC1" group (7), read and run: three real taps from Home ("Log work", "Spotlight counts", "Start counting"), the button under the date, route, observers and TPWD's rules, the entry and survey saved with 3:00 PM and the fake position, `census.activeRun` set, Back from the tally to Home with no discard question; a typed start time kept with the observers; a validation error saves nothing; a refused write says "The entry couldn't be saved."; shown only today with no end time; Q249 on a saved count (D41 kept another writer's weather notes, no position, `activeRun` moved, the count it named untouched, Back to the Entry screen); "Continue counting" keeps the start. QA: "Start counting" with an error in "Counts as" under the closed fold opens it and saves nothing (probe P6 caught only by it). QA read `replaceWithTally`: from "Pick a practice" and "Unplanned work" it pops those steps, from "Edit entry" only the form, from a form with nothing under it it replaces | PASS |
| 2 | `tally_screen_test.dart`'s AC2 group (5): dark on a light phone from `darkTheme` on black, Home under it light; `ScreenAwake` off by Back, "Finish", a `go`, the tree disposed, another screen over it (on again when it shows), kept on under its own dialogs and picker. Probe P11 (its own dialogs let the screen sleep) caught by two | PASS |
| 3 | `tally_screen_test.dart`'s AC3 group (4) and `tally_test.dart`'s ledger (8): labels from the label set, a corner tap, 1 before the write, one line, `HapticFeedback.lightImpact`, ten quick taps make ten lines and 10, a failed write steps back with "That tap couldn't be saved.". QA: the four "never counts twice" tests above (P5 caught only by QA's) | PASS |
| 4 | `tally_screen_test.dart`'s AC4 group (2), `tally_test.dart` (1 and the ledger's undo tests). QA: "Undo" of a tap on its way when the tally is left; observations 21 and 22 | PASS |
| 5 | `tally_screen_test.dart`'s AC5 test: "Doe" labeled, opens with 11, 10000 refused as typed with "Enter a whole number from 0 to 9,999" and "Set" off, 20 writes a line of 9, "Cancel" writes nothing; `tally_test.dart` | PASS |
| 6 | `tally_screen_test.dart`'s AC6 group (3): "Feral hog 2", "Mule deer 1", no chip for the main species, a tap writes `unidentified`; Q255's chip "Set the count" from the total, 2 refused "from 3 to 9,999", 4 writes 1 to `unidentified`; "+" with its tooltip, the picker, "Coyote 1", "+" stays last | PASS |
| 7 | `tally_screen_test.dart`'s AC7 group (2), `tally_test.dart` (2), and the midnight test ("2 h 10 min · 0 white-tailed deer") | PASS |
| 8 | `tally_screen_test.dart`'s AC8 tests (light and dark phones): 320 dp at 200% text, no exception, each button at least 72 dp and the same size as at 100%, in the lower two thirds, the chips inside the body, the top line scrolls (a long route name), tap target guidelines | PASS |
| 9 | `tally_screen_test.dart`'s AC9 group (4): asks once with "The end time is saved as 3:00 PM. …", "Keep counting" changes nothing; end time 3:52 PM stored, `activeRun` cleared, the Entry screen under the form, the form closed unsaved leaves the Entry screen, "2:00 PM to 3:52 PM (1 h 52 min)"; the form saves the wind and leaves the Entry screen; "Delete entry" then offers "Undo" in the app's messenger and it brings the entry and survey back | PASS |
| 10 | `tally_screen_test.dart`'s AC10 group (2): Back and opened again; the tree replaced (the app closed) and the count found from Home. QA: a tap still on its way when the tally is left is written and shown again | PASS |
| 11 | `count_banner_test.dart`'s AC11 group (5) and `tally_test.dart` (5): the text with the route, without it, with another property's name, with an earlier date; none with no count in progress; in the tab's own Scaffold, a tab's message still shows. QA: the banner on Entries beside a harvest's tile | PASS |
| 12 | `count_form_test.dart`'s AC12 test: "Count in progress · Creek Road · started 2:00 PM" above the date on a new count's form; "Start counting" still starts a second count and moves `activeRun` | PASS |
| 13 | `entry_tile_test.dart`'s AC13 test (Entries and "Recent entries", not on a finished or another open count) and `entry_screen_test.dart`'s ("Continue counting" first). QA: the chip beside a harvest's tile in one list | PASS |
| 14 | `count_banner_test.dart`'s AC14 group (3), `census_providers_test.dart`'s (6), `local_settings_repository_test.dart` (2): deleted, finished in its form, nothing live, a plain entry, another kind, `removeValue` only while it still holds the value, no tally opened at start. QA: the race above (probe P2, `remove` in place of `removeValue`, caught only by it); a restore clears it (P3 caught by the developer's two list tests and QA's) | PASS |
| 15 | `screen_awake_test.dart` (5): one method `keepScreenOn` with `on` on `com.wildlifeplantracker.app/screen_awake`, errors and a missing channel swallowed, the fake, the Kotlin read for the same names, no permission or package in the manifest or `pubspec.yaml`. Manual: QA read the `MainActivity.kt` diff (above in the handoff): a second `MethodChannel` beside `disk_space`, `notImplemented` for any other method, an error for a missing `on`, `window.addFlags`/`clearFlags(FLAG_KEEP_SCREEN_ON)`; `AndroidManifest.xml` and `pubspec.yaml` unchanged. Not compiled here (no Android SDK): its Android half is the CI build of `2f2cd3b` (the main session) and phone check 4 below | PASS (Android half: CI build and phone check) |
| 16 | `tally_screen_test.dart`'s AC16 tests: D48's scan of `lib/features/log/census` (no problem, no exemption), the tally (at least 8 waits), the banner and the form's six new methods; the guard's list holds the route `'/log/:entryId/tally'` (opened by "Start counting") and the two dialogs (`_finish`, `_setCount`) | PASS |
| 17 | The owner's phone check (below and in the sprint file's "Phone checks") | Needs device (a phone, one hand, the screen's timeout, the lock and the app closed) |
| 18 | `census_count_repository_test.dart`'s AC18 group (3): 300 live and 2 deleted lines, a `QueryInterceptor` sees one `SUM` and no read over one row, one insert; 9,999 taken and the next refused `invalid`, deleted lines adding nothing; `setCount` unchanged. Probe P1 (the old `_total`) caught by it | PASS |

**What the brief asked to check.**

- **AC18, one `SUM` a tap:** `addTap` reads `_liveTotal` (a `selectOnly`
  with `count.sum()` over the pair's live lines) and inserts one line;
  `setCount`, `applyChange` and `addCounts` still read the lines. P1
  fails the AC18 test.
- **A tap never counts twice:** `TallyLedger` keeps each tap by the line
  id it made, removes it from the taps on their way once its line is
  read (`observe`), and `shown` skips a tap whose line is in the lines
  read. QA's four tests drive the screen through each order of write,
  answer, read-back, failure, "Undo" and leaving. P4 (no skip in `shown`)
  is caught by the ledger's unit test only: on the screen `observe` always
  runs before `shown`, so it is equivalent there. P5 (an "Undo" on its
  way when the tally has gone isn't finished) is caught only by QA's.
- **The stale value cleared only while it names that entry:**
  `countInProgressProvider` calls `removeValue(key, entryId)`, an update
  `WHERE key = ? AND value = ? AND deleted_at IS NULL`; the tally's
  "Finish" does the same. QA's race test.
- **`clearedByRestore` and the backup:** the key is last in the list, and
  `DeviceIdentity.renew` (the app's `afterRestore`) removes every key in
  it, so a restored database names no count in progress (QA's test). The
  backup itself is the whole database (`VACUUM INTO`), `local_settings`
  included, so a backup made mid-count carries the value, as it carries
  the other per-phone settings; the restore clears it (Q97, S04-21). The
  developer's round trip shows a source with none.
- **The system bar list:** `system_bar_surfaces.dart` opens the tally
  through "Start counting" and lists both dialogs; the guard runs them in
  the shards.
- **10:40 PM to 12:50 AM:** the developer's test (start at 10:40 PM on
  Nov 28, the clock moved to 12:50 AM, "2 h 10 min", "started Nov 28,
  10:40 PM", end 50, the entry on Nov 28) passed in UTC,
  `America/Chicago` and `Australia/Sydney` (the focused runs).
- **The Kotlin channel:** read, not compiled; AC15 above.
- **The theme:** `lib/core/app/app_theme.dart` holds `buildAppTheme`,
  `lightTheme` and `darkTheme`; `app.dart` re-exports it; the tally
  imports `core/app/app_theme.dart`, not `app.dart` (D10);
  `layers_test.dart` passes.

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. The tally's title "Spotlight count" | **Agreed**, for the analyst to add to "Texts and labels" |
| 2. "+" counts the species picked once; the main species goes to "Unidentified" | **Agreed** |
| 3. A failed "Undo" says "The count couldn't be saved." | **Agreed**; observation 22 is where a user meets it without a failure |
| 4. Kept on under its own dialogs and the picker; another screen over it lets it sleep | **Agreed** |
| 5. The species picker opens in the phone's theme | **Agreed**; worth the owner's look at night (phone check) |
| 6. "Finish" stores the time the question named | **Agreed** |
| 7. "Undo" of a deletion after "Finish" shows in the app's messenger | **Agreed** |
| 8. "Undo" of a deleted count doesn't make it the count in progress again | **Agreed**: "Continue counting" on its Entry screen is one tap |
| 9. The banner on a new count's form only | **Agreed** (AC12 says "a new count's form") |
| 10. A stale value cleared when read, not at start-up | **Agreed** (AC14: "The app doesn't open the tally by itself") |

### S07-11 Harvest records (CEN-6)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `harvest_part_test.dart`'s AC1 group (6): "Pick a practice", Home's "Scheduled in December" and "Overdue practices", the Agenda, a chore notification with v0.6.0's route, "Log work here" on a stand, the row offering "Harvest record"; `census_paths_test.dart` and `census_form_test.dart` as changed (QA read the two changes: "Harvest record" now expected fourth and offered; nothing else changed) | PASS |
| 2 | `harvest_part_test.dart`'s AC2 group (3) and `harvest_test.dart`: the fields in order, "Buck" and "Doe", today, the 72 dp "Take photo"; the last harvest's species ("Boar", "Sow"); four real taps from Home on 1080 × 2340 px at 2.75 (393 × 851 dp), no `ensureVisible`, saving white-tailed deer, male, 1 head, `{}`. QA read that a missed tap would fail it (the sex is checked) | PASS |
| 3 | `harvest_part_test.dart`'s AC3 group (5), `harvest_test.dart` (2): the order with the last hunter and "Counts as" 1; "Lactating" for a doe, neither for a hog; every field at its edges with "Fields and their rules"' errors; an error under the closed fold opens it; "Edit entry" opens it for a value. QA: "Hunter" and an antler field under the closed fold open it on Save (P7, P8 caught only by QA's) | PASS |
| 4 | `harvest_part_test.dart`'s AC4 group (2), `harvest_test.dart` (1): antler data hidden by "Doe" kept, not written, shown again; "Lactating" hidden by another species kept; a new record's hidden fields not written. QA: a hidden antler field's error doesn't block. P12 caught | PASS |
| 5 | `harvest_part_test.dart`'s AC5 group (2), `harvest_test.dart` (4): one changed, one cleared (key removed), one new, `beard_length_in` kept and shown as stored; measures as opened ("16" for 16.0) write nothing. QA: a known key stored as text kept until typed in, points as JSON integers (P10, which rebuilds the object from numbers only, caught by two developer tests and QA's) | PASS |
| 6 | `harvest_part_test.dart`'s AC6 test: the fake camera at once, no sheet, "1 photo", saved with `include_in_report` on | PASS |
| 7 | `harvest_part_test.dart`'s AC7 test: a feeder, a food plot and a stand each the record's one link and its "Location on map"; the stand's sheet lists "White-tailed deer · Buck" | PASS |
| 8 | `census_entry_view_test.dart`'s AC8 tests (2) and `harvest_test.dart` (4): every line of "Texts and labels", the tile line, "Number harvested: 12" and "12 mourning doves". QA: the tile line beside the count in progress | PASS |
| 9 | `census_advice_test.dart` (3, sourced to `tpwd_guidelines_epxt_appendix_a_census`), `harvest_part_test.dart` (2), `census_entry_view_test.dart` (1). QA: "Source: Appendix A: Census (Edwards Plateau and Cross Timbers & Prairies)" with the advice on the form and the Entry screen, none for a buck with its age, weight and a gross score. P14 (any group advised) caught by three | PASS |
| 10 | `harvest_part_test.dart`'s AC10 group (4): "Harvest record" proposed and kept; "Counts as" follows the number in head until typed; `each` proposed, `hours` not; "Edit entry" proposes nothing | PASS |
| 11 | `harvest_part_test.dart`'s AC11 group (2): the picker with "More species"; "Choose a species" with nothing proposed, gone once picked | PASS |
| 12 | `census_progress_test.dart`'s AC12 test (8 PM on Jan 3, 2027, version 2, "1 of 10 head", 2027's entries, its tile). QA: 11:55 PM on Dec 31, 2026 (version 1, 2026) and 12:05 AM on Jan 1, 2027 (version 2, 2027), in UTC, `America/Chicago` and `Australia/Sydney` | PASS |

**What the brief asked to check.**

- **No species name in code:** `grep -niE` for "white", "deer'",
  "turkey", "hog", "dove", "mule" in `harvest.dart`, `harvest_part.dart`,
  `census_advice.dart`, `census_entry_view.dart` and the repository finds
  doc comments only. The sex chips read the label set's adult male and
  female, the fields the group's `antlers` and `lactation`, AC9 the
  group's `herdFigures`, the default species `mainSpeciesKey`.
- **Measures by key, unknown keys kept:** `measuresChangedFrom` sends
  only changed keys (null where cleared); `applyMeasureChanges` starts
  from the stored object and sets or removes those keys. QA's "wide"
  test and P10.
- **AC9's advice with its source:** AC9 above.
- **AC12's dates near midnight and plan versions:** AC12 above.
- **Four taps on 393 × 851 dp:** AC2 above.

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. "Else white-tailed deer" is the main species; the last harvest by `created_at`, its hunter the entry's "Performed by"; proposed only on a new record, not a change | **Agreed** (P15, the species proposed over one chosen, is equivalent: `propose()` runs only on a new record, whose species is empty) |
| 2. "Hunter", "Location on map", "Notes" in "More details"; "Photos" under "Take photo"; the fold opens on "Edit entry" for a value | **Agreed** |
| 3. AC9's "deer", "age", "antler data"; a doe or no sex needs age and weight | **Agreed** |
| 4. "Counts as" follows the number while empty or as proposed | **Agreed** (unlike a count's miles, observation 18) |
| 5. "Number harvested: N" only above 1; unknown values in JSON | **Agreed** |
| 6. A field hidden and shown again shows what was typed; a hidden field's change counts for the discard question | **Agreed** |
| 7. A stored number written only when its text changes | **Agreed** (D41) |
| 8. "Take photo" opens the camera at once; "Add photos" still offers the gallery | **Agreed** |

### S07-6 retest: D07-3

| AC | Evidence | Result |
| --- | --- | --- |
| 1 (D07-3's clause) | `_routeAcres` returns `_RouteAcres.unreadable()` when the measurements' provider has an error, and the sheet's "Visible acres" button goes. QA round 4's test, unskipped, passes; the developer's "S07-6 AC1 (D07-3)" test (a spotlight route and a road); QA's new test, measurements unreadable after the line showed ("420.00 visible acres, from the beginning", then the message, the button gone, "North Loop" still there). Probe P9 fails all three. The developer's reading (any line, a road too, says it) is **agreed**: whether a road has a measurement can't be known | PASS |

D07-3 is closed. S07-6's other criteria passed in round 4 and its code
changed only in `_routeAcres` and the button's condition; S07-6 is Done.

**Probes.** Each changed one line of `app/lib/`, ran the files named in
`r6/probes.py` in UTC, and was restored with `git checkout`.

| # | The change | Caught by |
| --- | --- | --- |
| P1 | `addTap` reads the old `_total` (every line) | `census_count_repository_test.dart`'s AC18 test |
| P2 | The provider clears with `remove` in place of `removeValue` | QA's race test only |
| P3 | `censusActiveRun` out of `clearedByRestore` | The developer's two list tests, QA's restore test |
| P4 | `TallyLedger.shown` adds a tap whose line was read | `tally_test.dart`'s read-back test (equivalent on the screen: `observe` runs first) |
| P5 | An "Undo" on its way when the tally has gone isn't finished | QA's Back test only |
| P6 | "Start counting" doesn't open "More details" | QA's "Counts as" test only |
| P7 | `_moreHasError` leaves out the part's entry fields | QA's "Hunter" test only |
| P8 | A harvest's antler errors don't count for the fold | QA's antler test only |
| P9 | The sheet treats unreadable measurements as loading | QA round 4's test, the developer's D07-3 test, QA's new test |
| P10 | `applyMeasureChanges` keeps only number values | `harvest_test.dart`, `harvest_record_repository_test.dart`, QA's "wide" test |
| P11 | Its own dialogs let the screen sleep | `tally_screen_test.dart`'s AC2 tests (2) |
| P12 | "Lactating" written when hidden | `harvest_part_test.dart`'s AC4 test |
| P13 | The chip for an entry of any activity | None: equivalent (only a spotlight survey's entry is ever the count in progress) |
| P14 | AC9's advice for any group | Three developer tests |
| P15 | The harvest's proposed species over one chosen | None: equivalent (`propose()` runs only on a new record) |

QA's tests are the only ones that catch P2, P5, P6, P7 and P8, and they
also catch P3, P9 and P10.

### Defects (round 6)

None new. D07-4 (S07-8, round 5, open) also reaches "Start counting" on
"Edit entry" of a saved count (S07-9 AC1, Q249): `_saveStarted` gives
`CensusService.update` `opened.featureIds: widget.featureIds`, as the
census Save does. QA's skipped test in `entry_form_screen_qa_test.dart`,
"QA S07-8 AC3 (round 6, D07-4): "Start counting" on "Edit entry" of a
saved count keeps a link another writer added while the form was open",
fails on this build (the south feeder's link is removed) and should run
once D07-4 is fixed. D07-5 is unchanged.

### Observations (round 6)

21. **After a chip's tap the undo bar shows the species' unidentified
    count, not the chip's total (S07-9 AC4, AC6; low; for the analyst).**
    With 3 boars and 2 unidentified feral hogs, the chip reads "Feral hog
    5"; a tap makes it "Feral hog 6" and the bar "Feral hog · 3" (the
    class's count after the tap, under the species' name). AC4's "the
    count after the tap" reads as the class's; beside a chip that names
    the species' total, the user may read "3" as wrong. Suggested: the
    chip's number ("Feral hog · 6") for a chip's tap. QA's "(as built,
    observation 21)" test pins it.
22. **"Set the count" leaves the undo bar naming the last tap (S07-9
    AC4, AC5; low; for the analyst).** After a Doe tap (12), a long press
    setting Doe to 5 leaves the bar at "Doe · 12" beside "Doe 5". Its
    "Undo" then either says "The count couldn't be saved." (the set
    lowered the newest lines first and so removed the tap's line) or
    removes the tap that the set raised past (20 becomes 19). Nothing is
    lost or silently wrong: the number shows what is stored. Suggested: a
    Set clears the bar (or the taps of that class), so "Undo" never
    reaches behind a Set. QA's two "(as built, observation 22)" tests pin
    both cases.

23. **S07-10 AC2's form test depends on the zone (S07-10; low; fixed by
    QA).** `observation_part_test.dart`'s "S07-10 AC2: it shows the date
    (today), …" ran on `censusApp`'s default clock, 3 PM UTC on Nov 28,
    and expected "Nov 28, 2026"; in `Australia/Sydney` that moment is Nov
    29, so the test failed there (the app was right: it shows the local
    date). Round 5 ran the story's files in UTC and `America/Chicago`
    only. QA gave the test `localMoment(2026, 11, 28)`, as the sprint's
    other census tests do; it passes in all three zones. Other tests on
    `censusApp`'s default clock may expect a UTC date in the same way; a
    run of the census folder in `Australia/Sydney` found no other.

### For the owner (round 6)

Nothing to decide. The phone checks for these stories (already on the
sprint file's "Phone checks" list as S07-9 AC17 and "A harvest record
entered in the field"):

1. S07-9 AC17, the developer's four steps: a 30-minute count at night
   with one hand (all four buttons, a chip, "Undo", a long press, "Finish");
   the app swiped away and the phone locked mid-count, then "Count in
   progress · …" on Home and "Continue" with the same counts; the time
   from a tap to the number, also after a few hundred taps; the screen
   staying on past the phone's timeout with the tally showing, and
   sleeping as usual after Back or "Finish" (this is also AC15's Android
   half).
2. At night: the species picker opened from "+" is in the phone's theme,
   not dark (reading 5). Is that bright enough to matter?
3. S07-11: "Log work", "Harvest records", "Buck", "Save" (four taps);
   then "Take photo"; then "Log work here" on a stand.

## Round 7: S07-12, S07-13, and the retest of S07-8 (D07-4, D07-5)

On 2026-12-17, in its own git worktree (`.claude/worktrees/qa-s07-r7`),
detached at `sprint-07` commit `153874b` ("Merge the D07-4 and D07-5
fixes into sprint-07"), with Flutter at `/opt/flutter` and no Android
SDK. S07-13 is `a8ca2f8` (merged as `daf04d1`); S07-12 is `a6c1d33`,
merged with the unification of the two stories as `750487e` and into
`sprint-07` as `2eac358`, after the analyst's round 2 readings
(`99b6334`); D07-4's and D07-5's fix is `92d81f5` (merged as `153874b`).
QA changed no file under `app/lib/`: each of 12 probes changed one place
and was restored with `git checkout`; `git status --short app/lib` was
empty after each and after them all. Two developers shared the machine.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-8 The count's form (CEN-1, CEN-3), retest of D07-4 and D07-5 | 11 (AC2 and AC3 rechecked in full) | 11 | 0 | 0 | Done |
| S07-12 The herd figures on the count's entry (CEN-4) | 6 | 6 | 0 | 0 | Done |
| S07-13 Census in the report | 12 | 10 | 1 (AC3) | 1 (AC12) | Failed QA (D07-6) |

- **S07-8 is Done: D07-4 and D07-5 are fixed.** The census Save and
  "Start counting" on a saved count give `CensusService.update` the links
  the form opened with (`_openedFeatureIds`, set once in `initState`), so
  a link another writer adds while "Edit entry" is open stays, for a
  count, an observation and another survey (QA's new test), and a link
  the user takes off still goes (the observation's and QA's tests; a
  route changed before "Start counting" too). A line already named on
  the form is the count's route alone, with the observers still proposed
  (a road and a feeder; the last count's own route, once); a point or an
  area still takes the last count's route, and "Log work here" on a
  feeder still gives "Counts as" 7.7 from it. AC2 and AC3 pass in full.
  The plain entry's Save that Developer 1 left unchanged is observation
  24, for the analyst, not a defect against S07-8.
- **S07-12 is Done; no defect.** The count's own block and the season's
  read one provider, `censusSeasonProvider`, which reads rows and calls
  `seasonRunOf` and `censusSeason` (S07-3's functions inside); only a
  count's Entry screen builds it (Home, Entries, an observation's Entry
  screen and a count's "Edit entry" don't: the developer's test and
  QA's). While the season loads neither block shows; when it can't be
  read, "The herd figures couldn't be loaded." and no season (QA's two
  new tests). A count from 11:40 PM on Dec 31 to 12:50 AM is in its
  start's season in UTC, `America/Chicago` and `Australia/Sydney`.
- **S07-13 fails AC3 on one clause (D07-6, minor).** AC3, as the analyst
  made it exact on 2026-12-16 and as "Texts and labels" has it, gives a
  count naming several routes the line "Aug 11, 2026 · North Loop, Creek
  Road". At the merge the report's line took the Entry screen's "No
  route" (rule difference 3 of the "Unified at the merge" note), and the
  developer's layout test was changed to expect it. The report is the
  only place that line is printed, and the section prints no advice
  naming the routes, so the district can't tell which roads were driven.
  Everything else holds: the inputs of two years; the section absent
  with no live record (D52), now also checked in the laid-out index and
  on the work lines; the five parts; a past year's shapes and
  measurements; one season for the screen and the report (AC5, also at
  QA's edges); D53's cells, now with each field's own text; "See
  Census."; last year beside this year's counts only; the advice in the
  section and in "Before you build" before the photos' note, none an
  error; AC10's assert; AC11's build. If the analyst would rather change
  AC3 to "No route", D07-6 closes with no code change and its test is
  deleted.
- **The unification lost no rule, and one edge test (restored by QA).**
  Of S07-13's removed tests, one edge wasn't carried: a species whose
  labels have no buck or doe. The report and the screen now read the
  file's "other" there ("2 other, 1 other") where S07-13 read "2 males, 1
  female"; no herd figures group of the bundled file has such labels, so
  nobody sees it today (observation 27, an "(as built)" test). Of the
  five rule differences, 1, 2 and 4 follow the analyst's rulings or the
  design, 3 doesn't (D07-6), and 5 has no rule (observation 26).
- **Observations 24 to 27** are new; none blocks a story.
- **Of 12 one-line probes, 12 fail at least one test** (R11 only after
  QA's new layout test: the worst case's census fields shared one text).
  QA's tests are the only ones that catch R1, R10 and R11.
- QA added 19 tests (T1): five new QA files and seven more tests in
  three QA files. One is skipped (D07-6's); three are "(as built)" (observations
  24, 26 and 27). QA also lengthened two waits that failed once each in
  a loaded run, one at the coordinator's request (below).

### Results of analyze and test (round 7)

Run from `app/` after `flutter pub get`, with `TMPDIR` on disk (the
session's scratchpad). Each focused or shard run started only with at
least 6 GB available (`free -g`).

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found! (before QA's tests, and again with them) |
| `dart format --set-exit-if-changed lib test tool` | 1,405 files, 0 changed (with QA's tests) |
| `build_runner` | Not needed: no table or generated file changed in `a8ca2f8`, `a6c1d33`, `750487e` or `92d81f5` |
| The stories' test files (`qa-s07-r7-focused.txt`: 92 files, `test/features/log/census`, `test/core/domain/census`, `test/core/domain/report`, `test/features/reports` and the census, report and provider files) | Before QA's tests, in UTC (87 files): **1,154 passed, 3 failed**. Two failed at the run's start, while 87 files were loading and another agent's shard ran: QA round 6's `census_providers_qa_test.dart` (its wait for the count in progress, 1 s) and `report_providers_test.dart`'s S06-5 test (a fixed 30 ms before reading the report, which S07-13 made wait for the species file, the references and five more tables). Both passed alone; QA made both wait until loaded, at most 5 s (below). The third was `entry_form_screen_qa_test.dart`, which QA was editing while the run loaded it. With QA's tests: in UTC (91 files: `report_layout_qa_test.dart` was written after the run started) **1,190 passed, 1 skipped**, and that file alone in UTC 1 passed; in `TZ=America/Chicago` (92 files) **1,191 passed, 1 skipped**; in `TZ=Australia/Sydney` **1,191 passed, 1 skipped**; none failed. The skip is D07-6's |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | All passed: **11,760 passed, 13 skipped, 0 failed** (855 files), each shard alone, started only with at least 6 GB available, `TMPDIR` on disk. The 13 skips are round 1's 12 and D07-6's; D07-4's three and D07-5's one are gone (their tests run and pass). `r7/run-all.sh` (the probes, the three focused runs, then the shards) was stopped while shard 1 ran, so the job's two-hour limit wouldn't cut shard 3; shard 1 ran on to its end (its exit read from its log) and `r7/run-shards-2-3.sh` then ran shards 2 and 3. After shard 2, QA made `census_providers_qa_test.dart`'s `inProgress` stop on an error too (the coordinator's request, below); that file then passed alone three times (`qa-s07-r7-census-providers-qa-1.log` to `-3.log`) |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run -- --concurrency=2`) | Files | Passed | Skipped | Failed | Time | QA's round 7 files in it |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 285 | 3,981 | 4 | 0 | 28:01 | `census_section_qa_test.dart` (D07-6's skip), `count_part_qa_test.dart` (3 more), `entry_form_screen_qa_test.dart` (3 more) |
| 2 | 285 | 3,982 | 4 | 0 | 23:48 | `report_advice_qa_test.dart`, `report_layout_qa_test.dart`, `census_providers_qa_test.dart` (1 more, and its wait) |
| 3 | 285 | 3,797 | 5 | 0 | 26:47 | `herd_texts_qa_test.dart`, `herd_figures_view_qa_test.dart`, `report_providers_test.dart` (its wait) |
| All | 855 | 11,760 | 13 | 0 | 78:36, one after another | 5 new files and 7 tests in three QA files, 19 tests |

The developers' handoffs counted on other commits, and the shards move
files as files are added, so only the totals compare.

**S07-13 AC11's build, as run here:** built in 1,752 to 3,183 ms over this round's five runs of it (1,752 ms in the UTC focused run, 2,733 ms in shard 1, 3,183 ms in the first run with another agent's shard beside it), always 49 pages and 16,147,173 bytes. The handoff recorded
2,344 ms, 49 pages and 16,147,173 bytes; the pages and bytes are the
same, the time within the 3-minute render limit, the size under the 20
MB mail limit.

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):
`qa-s07-r7-pubget.log`, `qa-s07-r7-analyze.log`,
`qa-s07-r7-analyze2.log`, `qa-s07-r7-format.log`,
`qa-s07-r7-format2.log`, `qa-s07-r7-focused-pre.txt` and
`qa-s07-r7-focused.txt`, `qa-s07-r7-focused-utc-pre.log` (before QA's
tests), `qa-s07-r7-focused-utc.log`,
`qa-s07-r7-focused-america-chicago.log`,
`qa-s07-r7-focused-australia-sydney.log`, `qa-s07-r7-new-units.log`,
`qa-s07-r7-new-widgets.log`, `qa-s07-r7-new-report.log`,
`qa-s07-r7-rerun-report-providers.log`, `qa-s07-r7-d07-6-unskipped.log`
(D07-6's test, unskipped, fails), `qa-s07-r7-shard1.log` to
`qa-s07-r7-shard3.log` with `qa-s07-r7-shardk-files.txt`, `.free`,
`.start`, `.end` and `.exit` for each, run one after the other by
`r7/run-all.sh` (with the probes and the three focused runs); and
`r7/probes.py`, `r7/probes.out` and `r7/probes/<id>.log`.

QA added 19 tests (18 run, 1 skipped), all formatted, filed by unit
(T1), importing no test file (T2; the helpers are `test/support/`'s):

- `test/features/log/entry_form_screen_qa_test.dart` (3 more): D07-4 on
  another survey ("Edit entry" with a feeder and Ranch Road; another
  writer links the south feeder; the user takes Ranch Road off and
  changes the notes: the feeder and the south feeder stay, Ranch Road
  goes, the counts stay); "Start counting" on a saved count with its
  route changed to Creek Road (Creek Road linked, North Loop gone, the
  feeder and the other writer's feeder kept); observation 24's "(as
  built)" test.
- `test/features/log/census/count_part_qa_test.dart` (3 more): D07-5
  with a road and a feeder chosen first (the road alone, the observers
  proposed, no "two routes", Save links both); the last count's own
  route chosen first (once); a food plot chosen first (the last route
  joins it, the observers proposed).
- `test/features/log/census/herd_figures_view_qa_test.dart` (3, new):
  the year's records can't be read ("The herd figures couldn't be
  loaded.", no season, the count's part stays); they never answer
  (neither block, the count's part stays); an observation's Entry screen
  and a count's "Edit entry" build no `censusSeasonProvider`, the
  count's Entry screen builds it for (property, 2026).
- `test/core/app/census_providers_qa_test.dart` (1 more): S07-13 AC5 at
  the edges, on one database: an undone tap, a custom species of kind
  "Deer" counted on two counts, Creek Road's measurement deleted, Old
  Road deleted as `FeatureService` deletes (its measurements with it,
  its links kept), a deleted entry, a count from 11:40 PM on Dec 31 to
  12:50 AM, two counts of North Loop on one date, an observation and a
  harvest; for 2025, 2026 and 2027 the provider's season and the
  report's are the same, each count's own figures in the report's
  tables are the Entry screen's, and the advice agrees. Its round 6
  helper `inProgress` waits up to 5 s (above).
- `test/core/domain/census/herd_texts_qa_test.dart` (3, new):
  observation 27's "(as built)" test (and a check that every herd
  figures group of the bundled file names a buck and a doe); one buck
  and one doe in the singular; a custom species of kind "Deer" in the
  deer words.
- `test/core/domain/report/census_section_qa_test.dart` (4, new): D52
  with a plain census entry, a deleted survey and a deleted harvest
  record (no section in the model, the sections, the laid-out sections
  or the index, no "Census" heading, no "See Census."); D07-6's skipped
  test; observation 26's "(as built)" test; AC8's reading 12 (a 2027
  report with 2026's count from Dec 31 and its own harvest has no
  spotlight part and no "2026 season").
- `test/core/domain/report/report_advice_qa_test.dart` (1, new): a 2026
  report reviewed in 2027 with a photo not on the phone: the past year's
  note, then the four census pieces in the section's order, each
  sourced, then the photo's note; no error.
- `test/core/domain/report/report_layout_qa_test.dart` (1, new): D53
  with each census field at its longest and its own text: every cell 100
  characters or fewer, the hunter its cell whole, the route, both
  observers, the survey's name, the custom species, both lines of the
  weather notes, the stored place of 150 (a paragraph after its row,
  not a cell) and the notes found whole.

QA also hardened two waits, each with a dated comment and nothing it
checks weakened:

- QA round 6's `test/core/app/census_providers_qa_test.dart`, the helper
  `inProgress` of "QA S07-9 AC14 (round 6): a value naming a deleted
  count, read just as another count is started, …": it waited about 1 s
  and then called `requireValue` on `countInProgressProvider`, which was
  still loading under load (it failed in QA's first focused run, in probe
  R9's run, and once in a developer's shard 2, the coordinator reported;
  it passed alone each time). It now waits for a value or an error, up to
  5 s, before and after its 50 ms settle (at the coordinator's request
  too). The file passed in shard 2 and alone three times after the last
  change.
- The developer's `test/core/app/report_providers_test.dart`: its
  `listen` read the report after a fixed 30 ms, and the first report now
  also waits for the species file, the references and five more tables
  (S07-13); it failed once in QA's first focused run and passed alone.
  `listen` now also waits for the first value or error, up to 5 s.

**"(as built)" tests that remain (T3).** Ten in Sprint 7:

- `route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built,
  observation 2): …": S07-16 changes the rule and deletes it (Q261).
- `entry_form_screen_qa_test.dart`, "QA S07-7 AC7 (round 4, as built,
  observation 17): …": S07-25 deletes it.
- `count_part_qa_test.dart`, "QA S07-8 AC9 (round 5, as built,
  observation 18): …": S07-23 deletes it.
- `count_view_qa_test.dart`, "QA S07-8 AC6, AC7 (round 5, as built,
  observation 19): …": S07-24 deletes it.
- `tally_screen_qa_test.dart`, "QA S07-9 AC4, AC6 (round 6, as built,
  observation 21): …" and the two "QA S07-9 AC4, AC5 (round 6, as built,
  observation 22): …": S07-26 deletes them.
- New: `entry_form_screen_qa_test.dart`, "QA S07-8 AC3 (round 7, as
  built, observation 24): …", until observation 24 is decided.
- New: `census_section_qa_test.dart`, "QA S07-13 AC3 (round 7, as
  built, observation 26): …", until observation 26 is decided.
- New: `herd_texts_qa_test.dart`, "QA S07-13 AC3 (round 7, as built,
  observation 27): …", until observation 27 is decided.

### S07-8 retest: D07-4 and D07-5

| AC | Evidence | Result |
| --- | --- | --- |
| 2 (in full) | `count_form_test.dart`'s AC2 group (5) and its "D07-5" test (a road in "Location on map" is the route, the observers proposed, Save links the road alone); QA round 5's D07-5 test, unskipped, passes; round 5's other AC2 tests ("Log work here" on a feeder under "Spotlight miles": North Loop joins, "Counts as" 7.7, Save links both; "Edit entry" and the row on a saved plain entry propose nothing; "Performed by" typed first stays). QA round 7: a road and a feeder (the road alone, observers proposed, both linked); the last count's own route chosen first (once); a food plot (the last route joins, observers proposed). QA read `propose()`: the observers are proposed before the route; the route is skipped only when the form's features hold one of the property's lines (`lineIds`, deleted ones included), else added when on the map on the date; "Counts as" takes that route's miles when it is added or already on the form, none when another line is. Probes R3 (the line check out) and R4 (any feature stops the route) each fail three tests. Ran in UTC, `America/Chicago` and `Australia/Sydney` | PASS |
| 3 (in full) | `count_form_test.dart`'s AC3 group (3), `count_runs_test.dart`, the repository's S07-8 group, `count_texts_test.dart`; QA round 5's `route_field_qa_test.dart` (the rows on the count's date, a redrawn and remeasured route, the same route chosen again, 320 dp at 200%), and its two D07-4 tests, unskipped, pass; QA round 6's "Start counting" test, unskipped, passes; `observation_part_test.dart`'s D07-4 test (an observation: the other writer's link stays, the one the user took off goes, the counts stay). QA round 7: another survey (the same, through `OtherSurveyPart`); "Start counting" with the route changed. QA read the fix: `_openedFeatureIds = Set.unmodifiable(widget.featureIds)` once in `initState`, and both census writes (`_writeCensus`, `_saveStarted`) give it as `opened.featureIds`; no other "opened" use of `widget.featureIds` remains. Probe R1 (`_saveStarted` back to `widget.featureIds`) fails QA's two "Start counting" tests only; R2 (`_writeCensus` back) fails four (QA round 5's two, the developer's observation test, QA round 7's other survey) | PASS |

S07-8's other criteria passed in round 5; the fix changed only the
proposal's line check and the opened links, and the story's files pass
in the three zones. S07-8 is Done.

**What the brief asked to check.**

- **Census Save and "Start counting" keep a link added meanwhile, for
  counts, observations and other surveys; removing a link still removes
  it:** AC3 above. A harvest record saves through the same
  `_writeCensus`, so it is covered by the same line.
- **A plain entry's Save:** `EntryService.update` still compares the
  form's links with the stored ones and writes the form's set whole, so
  a link another writer added while a plain entry's "Edit entry" was
  open is removed by its Save (QA's "(as built)" test). Observation 24,
  for the analyst; not a defect against S07-8, whose criteria are the
  census form's.
- **With a line already named, the route is that line alone and the
  observers are still proposed; "Log work here" on a feeder still brings
  in the last route with "Counts as" 7.7:** AC2 above.

### S07-12 The herd figures on the count's entry (CEN-4)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `herd_figures_view_test.dart`'s AC1 group (3: under the counts, the route with 7.70 miles and 420.00 visible acres, "Entered, in effect from the beginning", the figures and the note; "From 78 visibility readings, measured Jul 20, 2026"; each deer species most first, no hog, the main species when none), `herd_texts_test.dart` (every line and absence, a date that isn't a real date), `census_season_test.dart`'s "a count read with its route" (5, Example A) and "which species" (4). QA: one buck and one doe; a custom species of kind "Deer" (reading 3); observation 27. QA read `herdRouteLine` ("No route" for none and several, reading 1), `acresSourceLine` (readings named only with miles, reading 2) | PASS |
| 2 | `season_view_test.dart`'s AC2 group (3) and "320 dp and 200% text" (2, light and dark), `census_advice_test.dart`'s S07-12 groups (each rule at its edges: 1, 2, 3 and 0 counts; 14.99, 14.994, 14.995, 15.00, 15.01 miles; 99, 100, 101, 72, 1, 0 identified; the eight method sets; two counts of one route), `census_season_test.dart`'s "the season's advice" (3). QA: while loading neither block shows; unreadable, "The herd figures couldn't be loaded." and no season (readings 10, 11). The note shows only beside a present acres per deer figure (the views' `isPresent` checks; the tests' "no note without a figure"). Probes R6 (the 100 identified over the counts alone) fails three tests, R7 (any year's harvest for the methods) one | PASS |
| 3 | `census_providers_test.dart`'s AC3 group (3: S07-3's functions' figures for the same rows; it follows a count added and a date moved; an `Exception` when the records can't be read), `herd_figures_view_test.dart`'s AC3 test (a `ProviderObserver` sees nothing built on Home and Entries with the count's tile on both, and (property, 2026) on the count's Entry screen), the repository's S07-12 group (2). QA: nothing built on an observation's Entry screen or a count's "Edit entry". QA read the provider: it gathers the rows (the counts of the two years, the features with deleted ones, each line's measurements, the dated summaries, the species list) and calls `seasonRunOf` and `censusSeason`; it filters years and maps rows, works out no figure. `censusSeasonProvider` has two readers, `HerdFiguresView` and `SeasonView`, placed only in `CountView` (a count's Entry screen part); no line on Home (O83). Probe R8 (last year's records not read) fails four tests | PASS |
| 4 | `census_season_test.dart`'s "design 6.3's examples through the season" (7: B and C, D, E, F, G, H, two routes), `herd_figures_view_test.dart`'s AC4 (1), `season_view_test.dart`'s AC4 (4, with the count from 11:40 PM on Dec 31 to 12:50 AM in its start's year). Ran in UTC, `America/Chicago` and `Australia/Sydney` | PASS |
| 5 | `herd_figures_view_test.dart`'s AC5 test (an observation, another survey and a harvest record: no block, no "Herd figures"). QA: and no provider built for an observation | PASS |
| 6 | `herd_figures_view_test.dart`'s AC6 test (the count moved from 2026 to 2025 while its Entry screen shows: "2025 season · 2 counts · 15.40 miles"); the season view shows nothing for a count not among the season's (reading 11). Probe R12 (the views given a fixed 2026 in place of the count's date) fails it | PASS |

**What the brief asked to check.**

- **Home and Entries don't build `censusSeasonProvider`:** AC3 above.
- **A count from 11:40 PM on Dec 31 to 12:50 AM stays in its start
  date's season, in UTC, Chicago and Sydney:** `season_view_test.dart`'s
  AC4 test (the Entry screen), `census_section_test.dart`'s AC2 test and
  `report_service_test.dart`'s AC1 test (the report, through the
  database), and QA's AC5 edge test (both, on one database: the Dec 31
  count is 2026's last run and one of 2027's last year's) passed in each
  zone's focused run. The date is stored as the entry's calendar date
  and read with `censusYearOf`, with no clock or zone read.

**The developer's readings.** The analyst settled all twelve on
2026-12-16 (accepted, into AC1, AC2, AC3 and AC6). QA agrees with each as
built; reading 5's rule is the one the report now shares (below), and
reading 12's second read of the features is accepted for v0.7.0.

### S07-13 Census in the report

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_service_test.dart`'s "S07-13 AC1" test, read and run: two years' surveys through the census write path with dates, live links and live lines' sums (an undone tap adds nothing), a count of Dec 31 that crossed midnight, harvest records, a deleted measurement left out, the property's own species, the species file and references as given; nothing of 2024, of a deleted entry or another property; 2027's report reads 2026's count as last year's. QA read `_readCensus`: four queries and the species rows; the measurements are every live row of the property's routes, as the screen reads them | PASS |
| 2 | `census_section_test.dart`'s AC2 group (4: the section after the work in the model and the sections; a harvest record alone; absent with a census entry with no record, a deleted survey, last year's count, a record whose entry isn't the year's; Dec 31 and Jan 3 in their years) and the AC3 test with the species file not loaded ("Unknown species", no figure). QA: D52 through the layout (no section, no index line, no "Census" heading, no "See Census.") with a plain census entry, a deleted survey and a deleted harvest record | PASS |
| 3 | `report_layout_test.dart`'s AC3 group (3), `census_section_test.dart`'s AC3 group (6) and "the section's texts" (2), `herd_texts_test.dart`'s S07-13 group (2). QA: a count's line with two routes (D07-6); the counts of one night (observation 26). **A count naming several routes reads "Aug 11, 2026 · No route" where AC3 and "Texts and labels" say "North Loop, Creek Road" (D07-6).** The rest of AC3's exact text matches: the runs' tables per deer species with plural columns, "Time" in its three forms and empty on the season rows, the season's heading, three lines, last year's line and the note with its source; each count's lines and labels; the route lines per measurement; the observations' tables per label set with singular columns, the own line with observers, notes or nothing counted, the daylight ratios per species; "Other survey" with no name; the harvest table's cells, totals in the species' words, notes under "Jan 10, 2026 · White-tailed deer"; "Advice" with "Source: …" and "Based on: …" | **FAIL** (D07-6) |
| 4 | `census_section_test.dart`'s AC4 test (the route redrawn and remeasured on Jun 1, 2027: 2026's report built in 2027 reads the 2026 line and 420 acres, 2027's the new line and 380). A deleted route reads "North Loop (deleted)" with its line's miles and no acres (reading 9; QA's AC5 edge test, with Old Road deleted as the app deletes) | PASS |
| 5 | `census_providers_test.dart`'s "S07-13 AC5" test (one database; 2026 and 2025; the same counts, routes, miles, acres, figures, last year's, daylight ratios, identified and advice). QA: at the edges above, for 2025, 2026 and 2027, with each count's own figures in the report's tables compared to the Entry screen's `runFigures`. Probe R9 (the report reads no measurements) fails eight tests, R8 four | PASS |
| 6 | `report_layout_test.dart`'s AC6 test on the worst case with census (every census cell 100 characters or fewer; the 150-character place after its row; the texts on the pages) and S06-12 AC1's worst case. **Gap found and closed by QA:** the worst case gives every entry the same 100-character "Performed by", so a "Hunter" cell cut to 50 characters still found its text in a count's "Observers" line (probe R11 passed every developer test). QA's `report_layout_qa_test.dart` gives each field its own text and finds each whole; R11 fails it. `_table` moves any cell over 100 user-perceived characters to a paragraph after its row, whichever field it is | PASS |
| 7 | `report_layout_test.dart`'s AC7 test ("Aug 12, 2026 · Census e1 · North Loop · See Census.", a census entry with no record without it, the harvest's thumbnails under its line), `census_section_test.dart`'s AC7 test (the model's mark; the photo in the work and the appendix). QA: no "See Census." when the records are deleted | PASS |
| 8 | `census_section_test.dart`'s AC8 test (14.48, 1 : 2.80, 0.57, 15.40 miles; none without last year's counts), the "2025 season" row and line in AC3's layout test. QA: reading 12, last year's counts with none of this year's give no spotlight part | PASS |
| 9 | `census_section_test.dart`'s AC9 group (2), `census_advice_test.dart`'s S07-12 groups and "S07-13 AC9" (the harvest count: 3, 1, 0), `report_advice_test.dart`'s AC9 group (2: in "Before you build" with their sources before the revision note, no error level; none without census). QA: after the earlier items and before the photos' note, each sourced (D55: advice, never a block; "Build PDF" is enabled by the form's pages alone, `report_screen.dart`). Probe R10 (census after the photos) fails QA's test only. The 100 identified counts the spotlight counts and observations together, one function for the screen and the report (analyst's ruling) | PASS |
| 10 | `report_layout_test.dart`'s AC10 scan: the one assert in `_ReportLayouter.run` comes after the footers' `_p(…, repeat: true)`; QA read it at lines 640 to 656. Probe R5 (the assert moved back before the footers) fails it | PASS |
| 11 | `report_build_service_test.dart`'s AC11 test: 50 harvest records with a stored photo each, read by `readInputs` and built by `pdf`'s renderer, asserted within `renderTimeLimit` (3 min) and under `mailSizeLimitBytes` (20 MB). Here: 1,752 to 3,183 ms, 49 pages, 16,147,173 bytes in each of five runs. The handoff's record (2,344 ms, 49 pages, 16,147,173 bytes) matches in pages and bytes | PASS |
| 12 | The owner's phone check (phone check 15) | Needs device (a phone, a built PDF, looking at the pages) |

**What the brief asked to check.**

- **D52, the section absent with no records:** AC2 above.
- **D53, cells of 100 characters or fewer, and the longest-value test
  finding every character:** AC6 above, with the gap QA closed.
- **AC7 "See Census.", AC10 the assert's place, AC11 time and size:**
  above.
- **AC9, the advice in "Before you build" with sources, never stopping a
  build (D55):** AC9 above.

**The developer's readings.** The analyst settled all twelve on
2026-12-16 (reading 6 changed into S07-28, reading 8's 100 identified
changed to S07-12's rule). QA agrees with each as now built, except
reading 2 as built after the merge: the line names no route for several
(D07-6).

### The unification of S07-12 and S07-13 (`750487e`)

**Nothing lost.** QA compared S07-13's removed `figure_texts_test.dart`
(8 tests) and its removed "S07-13 AC9" advice group (5) with what is now
in `herd_texts_test.dart`, `census_advice_test.dart`,
`census_season_test.dart` and `census_section_test.dart`. Every rule and
edge is there (the counts' minimum at 0, 1, 2, 3 and 4 counts and 14.99
to 15.01 miles; 99, 100 and 101 identified; the eight method sets; the
harvest count; the figures' absences; the season's heading with one
count and no miles; last year's line; the daylight line's forms; where
the acres come from, a date that isn't a real date, one reading), but
one: a species without buck or doe labels, whose words changed
(observation 27; QA restored the edge as an "(as built)" test). S07-12's
tests weren't changed at the merge beyond two comment lines.

**The report calls S07-3's functions (design 6.3, "never copied").**
`buildCensusSection` reads each count with `seasonRunOf` (`runRouteOf`,
`linkedShapes`, `featureHistory`, `mappedLengthMetersOn`,
`measurementInEffect`, `runAcres`) and the season with `censusSeason`
(`seasonFigures`, `herdFigures`, `seasonMiles`, the season's advice);
each run's table figures are `herdFigures([run], species)`; the
species not in the season use `seasonFigures`; the harvest's data is
S07-11's `harvestDataAdvice`. A search of `census_section.dart`,
`census_season.dart`, `herd_texts.dart`, the provider, the two views and
the layout for divisions, rounding and the acres' constants found none.
The layout adds the class columns' counts for the "Season" rows, which
isn't a 6.3 figure.

**The five rule differences** ("Unified at the merge", S07-13):

| # | Difference | Kept | Verdict |
| --- | --- | --- | --- |
| 1 | The 100 identified: spotlight counts alone, or with the observations | S07-12's (with them) | **Matches** the analyst's ruling (S07-12 reading 5, S07-13 reading 8 changed; gap 25; AC9's "Changed"). The report says 81 where it said 72 (QA round 7: probe R6 fails three tests) |
| 2 | The advice's order | S07-12's: counts, identified, methods, two counts of one route; the report adds the harvest count last | **No rule against it.** Design 6.6's table isn't an order, S07-12 AC2 lists the season's advice in the kept order, and S07-13 AC9 lists which advice applies, not its order. The developer's test that said "in that order" was changed to the kept order, with a dated comment |
| 3 | A count naming several routes: the names, or "No route" | S07-12's ("No route") | **Doesn't match** S07-13 AC3 (analyst, reading 2) and "Texts and labels" (the report's "Each count's lines": "several, 'North Loop, Creek Road'"). S07-12's reading 1 is about the Entry screen's herd block, where the count's own part above it names the lines with "This count names two routes."; the report has no such line. D07-6 |
| 4 | The daylight line without a ratio of bucks to does | S07-12's ("0 bucks, 4 does; 0.50 fawns per doe") | **Matches** S07-12 AC2's text (reading 9). S07-13 AC3 says nothing of the case; S07-13's reading 4, also accepted, read it the other way ("one ratio absent is left out"). Observation 25, for the analyst to mark that half of S07-13's reading 4 superseded |
| 5 | The counts' order within a day: by when logged, or by entry id | S07-12's (entry id) | **No rule** either way (AC3 and design 6.7 say "one row per run"). Entry ids are random, so two counts of one night can read in either order, the 11 PM one first. Observation 26 |

A deleted route now reads "North Loop (deleted)" in the report, as on
the Entry screen; S07-13 AC4 (reading 9) reads a count's route "as the
count's Entry screen reads it", so QA agrees.

**Probes.** Each changed one place of `app/lib/`, ran the files named in
`r7/probes.py` in UTC, and was restored with `git checkout`.

| # | The change | Caught by |
| --- | --- | --- |
| R1 | `_saveStarted` ("Start counting" on a saved count) gives `widget.featureIds` as opened | QA round 6's and round 7's "Start counting" tests only |
| R2 | `_writeCensus` (the census Save) gives `widget.featureIds` as opened | QA round 5's two, `observation_part_test.dart`'s D07-4 test, QA round 7's other survey (4) |
| R3 | `propose()` without the line check (D07-5 back) | `count_form_test.dart`'s D07-5 test, QA round 5's, QA round 7's road (3) |
| R4 | `propose()` adds no route beside any feature (a point or an area too) | `count_form_test.dart`'s AC2 "Log work here" test, QA round 5's feeder, QA round 7's food plot (3) |
| R5 | AC10's assert back before the footers' `_p` | `report_layout_test.dart`'s AC10 scan |
| R6 | The 100 identified over the spotlight counts alone | `census_season_test.dart`, `report_layout_test.dart`'s AC3, `season_view_test.dart`'s AC2 (3) |
| R7 | The methods count a deer harvest of any year | `census_season_test.dart`'s methods test |
| R8 | The provider reads this year's records only | `census_providers_test.dart` (2), `season_view_test.dart`, QA's AC5 edges (4) |
| R9 | The report's counts read no measurements | `census_section_test.dart` (5), `report_layout_test.dart`'s AC3, `census_providers_test.dart`'s AC5, QA's AC5 edges (8) |
| R10 | The census advice after the photos' note | QA's `report_advice_qa_test.dart` only |
| R11 | The harvest table's "Hunter" cut to 50 characters | QA's new `report_layout_qa_test.dart` only (it passed every developer test: the worst case's fields share one text; `r7/probes-r11b.log`, run again after QA's test was written) |
| R12 | The two views read a fixed 2026 in place of the count's date | `herd_figures_view_test.dart`'s AC6 test |

QA's tests are the only ones that catch R1, R10 and R11, and they also
catch R2, R3, R4, R8 and R9. In R9's run QA round 6's
`census_providers_qa_test.dart` helper also failed, from its short wait
(fixed, above), not from the probe.

### Defects (round 7)

**D07-6 (S07-13, minor): a count naming several routes reads "No route"
on its line in the report.**

- Steps: QA's skipped test in `census_section_qa_test.dart`, "QA S07-13
  AC3 (round 7, D07-6): …": a 2026 report with a count on Aug 10 with no
  route and one on Aug 11 linked to North Loop and Creek Road. Remove its
  `skip:` to run it (`qa-s07-r7-d07-6-unskipped.log`).
- Expected (S07-13 AC3, analyst 2026-12-16, reading 2; "Texts and
  labels", the report: "Aug 12, 2026 · North Loop" ("No route"; several,
  "North Loop, Creek Road")): "Aug 11, 2026 · North Loop, Creek Road".
- Actual: "Aug 11, 2026 · No route". `runLineText` prints
  `run.routeName ?? HerdTexts.noRoute`, and `seasonRunOf` names a route
  only for one. The merge changed the developer's layout test to expect
  "No route" (rule difference 3, for the analyst). The count's acres per
  deer correctly reads "No route" in the table (rule 1); only the line's
  names are lost, and nothing else in the section names that count's
  roads.
- Fix: the line names the count's lines when it has several (the
  entry's linked lines, deleted ones as "(deleted)"), as AC3 says; or,
  if the analyst prefers "No route", AC3 and "Texts and labels" change,
  D07-6 closes with no code change and QA's test is deleted.

### Observations (round 7)

24. **A plain entry's Save removes a link another writer added while its
    "Edit entry" was open (S07-8 AC3's D41 clause, outside census; low;
    for the analyst).** D07-4's fix covered the census writes only, as
    Developer 1 noted. `EntryService.update` compares the form's links
    with the stored ones and, when they differ, writes the form's set
    whole (`setFeatures`), so another writer's new link goes. One phone
    can't do this today (only sync could). QA's "(as built, observation
    24)" test in `entry_form_screen_qa_test.dart` pins it. Suggested: the
    plain Save sends the links added and removed since the form opened,
    as the census Save now does; for the sync sprint, or a story of its
    own (D41).
25. **Two accepted readings disagreed on the daylight line without a
    ratio of bucks to does (S07-12 AC2, S07-13 AC3; low; for the
    analyst).** S07-12's reading 9 (in AC2's text) shows the two counts
    ("0 bucks, 4 does; 0.50 fawns per doe"); S07-13's reading 4 (accepted
    too) left the absent ratio out ("0.50 fawns per doe"). The merge kept
    S07-12's for both, which is right for one function and matches the
    only AC text. Suggested: mark that half of S07-13's reading 4
    superseded, so the next reader doesn't take the report's line for a
    defect.
26. **Two counts of one night read in their entry ids' order, which is
    random (S07-12 AC2, S07-13 AC3; low; for the analyst).** The season
    orders its counts by date, then entry id (UUIDs), and the report's
    rows and lines follow it, so a count from 11:00 PM can come before
    one from 9:00 PM that was also logged first; the report's
    observations and harvest records of one day read in the order
    logged. No criterion orders them. QA's "(as built, observation 26)"
    test pins it. Suggested: by date, then start time (none last), then
    when logged, then entry id, in `censusSeason`, so the screen and the
    report keep one order.
27. **A species without buck or doe labels reads "2 other, 1 other" in
    the ratios' lines (S07-12 AC1, S07-13 AC3; low; for the analyst).**
    S07-13's removed `figure_texts.dart` fell back to "male" and
    "female" (as the report's harvest totals still do: "4 males"); the
    kept `herd_texts.dart` uses the species file's own label for a class
    the set lacks, "other". Every herd figures group of the bundled file
    uses the deer labels (QA's test checks it), so no screen or report
    shows it today; a later species file with such a group would. QA's
    "(as built, observation 27)" test in `herd_texts_qa_test.dart` pins
    it. Suggested: fall back to "male" and "female" as the harvest totals
    do, or close it "No change" while the file has no such group.

### For the owner (round 7)

Nothing to decide (D07-6 and observations 24 to 27 are the analyst's).
The phone checks for these stories are already on the sprint file's
list: 3 (the count's form and "10:40 PM to 12:50 AM (2 h 10 min)"), 5
(three counts of one route: "Herd figures" and "2026 season · 3 counts ·
…"), and 15 (S07-13 AC12: a report with census in it, built and looked
at; with D07-6 open, a count with two routes reads "No route" on its
line).

## Round 8: S07-26, S07-28 and S07-14

On 2026-12-17, in its own git worktree (`.claude/worktrees/qa-s07-r8`),
detached at `sprint-07` commit `7f899a5` ("Merge QA Sprint 7 round 7 into
sprint-07"), with Flutter at `/opt/flutter` and no Android SDK. S07-26 is
`aa529ca` (merged as `8cabec2`); S07-28 and S07-14 are one commit,
`38b219f` (merged as `a4f311c`). QA changed no file under `app/lib/`:
each of 12 probes changed one place and was restored with `git checkout`
(two were run again, below); `git status --short app/lib` was empty after
each and after them all. Two developers shared the machine.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S07-26 The tally's undo bar after a chip's tap and after "Set the count" | 6 | 6 | 0 | 0 | Done |
| S07-28 The harvest record's other measures in the report | 5 | 5 | 0 | 0 | Done |
| S07-14 The form's census items | 7 | 7 | 0 | 0 | Done |

- **S07-26 is Done; no defect.** A chip's tap names the chip's number
  ("Feral hog · 6"), a button's its class's ("Doe · 12"), "+" the chip's
  too (QA: a species new to the tally, "Coyote · 1"). A successful "Set
  the count" takes out the taps of the pair it set that were in the
  history when "Set" was tapped; a failed one leaves the history whole.
  QA round 6's four ordering tests pass unchanged (the diff touches the
  file's header comment and deletes the two observation groups only), and
  the three "(as built, observation 21/22)" tests are gone (AC6). The
  check after the set's write is a `_Mounted` token, and both D48 scans
  pass; with it taken out, they fail (probe Q2). QA found two races
  around a set and a tap, each needing a tap within the set's write or a
  tap's write still on its way when "Set" is tapped (observations 28 and
  29, low; three "(as built)" tests). Neither breaks an AC: a tap made
  while a set writes, whose line is written after the set's, stays
  undoable to the set number (QA's test).
- **S07-28 is Done; no defect.** Under the record's line ("Jan 10, 2026 ·
  White-tailed deer") one paragraph, then the notes, never a cell; the
  table's headers are unchanged. The words are `harvestRecordLines`' own
  (`harvestRecordLineParts`), so the block says "Main beam left: 18.5 in"
  where AC1's example says "Main beam, left: 18.5 in": the rule (the Entry
  screen's words, never copied) is built, the example isn't (observation
  30, for the analyst; not failed on the comma). D53: QA's longest-value
  test gives each beam, base, the gross score, the unknown age class,
  weight type and key (100 characters, no spaces) and a value stored as
  300 characters of text their own text, and finds the block whole as one
  paragraph between its record's line and its notes, in no cell. A
  rendered 120-character key with no spaces wraps on the page and every
  character reads back with PDFium (a scratch check, not kept).
- **S07-14 is Done; no defect.** The file is version 2, format 1, with
  23 census `fill` entries and nothing else changed (QA's own structural
  diff against `2eac358`, and the developer's hash, which QA recomputed
  from v0.6.0's own bundled file). v0.6.0's own parser (its `app/` at
  `2e184b2`, run here) reads version 2: the 23 rules kept by name and
  known to none, 34 known. The six rules read only the item's records;
  unplanned work fills nothing (O64), also at the year's edges. AC5's
  note and D49's tests, the PDFium read-back included, pass. Harvest
  species print most first where the "Texts and labels" example has the
  deer first (observation 31), and AC5's note says "counts" for every
  item (observation 32); both for the analyst.
- **Of 12 one-line probes, 12 fail at least one test** (Q7 and Q12 after
  a rerun: Q7's first form didn't compile, and Q12 passed every test
  until QA's AC5 test gained another item's carried blank). QA's tests
  are the only ones that catch Q1, Q3 and Q12.
- QA added 17 tests (T1): one new QA file and 11 tests in three QA files;
  three are "(as built)" (observations 28 and 29). No test is skipped
  for this round; no defect was found.

### Results of analyze and test (round 8)

Run from `app/` after `flutter pub get`, with `TMPDIR` on disk (the
session's scratchpad). Each focused or shard run started only with at
least 6 GB available (`free -g`).

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found! before QA's tests. With them, the first run found one info in QA's own test (`prefer_single_quotes`, `tally_screen_qa_test.dart`), fixed before shard 2 loaded that file; run again after the shards: No issues found! |
| `dart format --set-exit-if-changed lib test tool` | 1,408 files, 0 changed (with QA's tests, before and after the shards) |
| `build_runner` | Not needed: no table or generated file changed in `aa529ca` or `38b219f` |
| The stories' test files (21 paths, `qa-s07-r8-focused-*.log`: the tally's three files and the census scan, the census section, layout, harvest, entry view, fill rules, advice, answer rules and form values files with their QA files, `test/core/catalog`, the form layout files and both PDF renderer files) | Before QA's tests, in UTC (36 files): **540 passed**. With QA's tests (45 files): in UTC **602 passed, 1 skipped**; in `TZ=America/Chicago` **602 passed, 1 skipped**; in `TZ=Australia/Sydney` **602 passed, 1 skipped**; none failed. The skip is D07-6's (round 7, S07-13) |
| v0.6.0 reads version 2 (S07-14 AC3) | v0.6.0's `app/` (`2e184b2`, from `git archive`) in the scratchpad, with a scratch test that parses this round's `pwd_888.json` with v0.6.0's `parseFormDefinition`: version 2, 23 fills kept by name and unknown, 34 known; v0.6.0's 17 rule names are this build's first 17. A second scratch test there hashes v0.6.0's own file without `version` to the developer's pin `ae34bce5…` (`qa-s07-r8-v060-reads-v2.log`, `qa-s07-r8-v060-v1-hash.log`) |
| `flutter test`, the committed shards one at a time (T4), with QA's tests | All passed: **11,807 passed, 13 skipped, 0 failed** (857 files), each shard alone, started only with at least 6 GB available, `TMPDIR` on disk. The 13 skips are round 1's 12 and D07-6's, as in round 7 |

| Shard (`dart run tool/test_shards.dart --shard k --of 3 --run -- --concurrency=2`) | Files | Passed | Skipped | Failed | Time | QA's round 8 files in it |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 286 | 3,931 | 5 | 0 | 28:40 | `census_fill_rules_qa_test.dart` (new), `report_layout_qa_test.dart` (1 more) |
| 2 | 286 | 3,912 | 1 | 0 | 22:52 | `tally_screen_qa_test.dart` (7 more) |
| 3 | 285 | 3,964 | 7 | 0 | 15:12 | `census_section_qa_test.dart` (3 more) |
| All | 857 | 11,807 | 13 | 0 | 66:44, one after another | 1 new file and 11 tests in three QA files, 17 tests |

The developers' handoffs counted on other commits, and the shards move
files as files are added, so only the totals compare. The handoff's
shard 2 failure (QA round 6's `census_providers_qa_test.dart`, its
`inProgress` wait) was on a branch built on `2eac358`, before round 7's
fix of that wait (5 s, merged in `7f899a5`); here it passed in shard 2, beside the other files, with no change.

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):
`qa-s07-r8-analyze.log`, `qa-s07-r8-analyze2.log`, `qa-s07-r8-analyze3.log`,
`qa-s07-r8-format.log`, `qa-s07-r8-format2.log`,
`qa-s07-r8-focused-utc-pre.log` (before QA's tests),
`qa-s07-r8-focused-utc.log`, `qa-s07-r8-focused-america-chicago.log`,
`qa-s07-r8-focused-australia-sydney.log` (each with `.free`),
`qa-s07-r8-d49-pdf.log`, `qa-s07-r8-v060-reads-v2.log`,
`qa-s07-r8-v060-v1-hash.log`, `qa-s07-r8-shard1.log` to
`qa-s07-r8-shard3.log` with `-files.txt`, `.free`, `.start`, `.end` and
`.exit` for each, run one after the other by `r8/shards.sh`; and
`r8/probes.py`, `r8/probes.out` and `r8/probes/<id>.log`.

QA added 17 tests, all formatted, filed by unit (T1), importing no test
file (T2; the helpers are `test/support/`'s):

- `test/features/log/census/tally_screen_qa_test.dart` (7 more, group
  "QA S07-26 (round 8)"): a tap made while a set writes, its line written
  after the set's (it stays; "Undo" leaves 5); observation 28's "(as
  built)" test (the bar "Doe · 13" beside 6); observation 29's two "(as
  built)" tests (the tap's line written before the set's: its "Undo" is
  refused; a tap still on its way at "Set": 5 reads 6 with no "Undo");
  the tally left while a set writes (stored, nothing said or thrown, 5
  and no bar when opened again); a chip's set leaves the main species'
  "Unidentified" taps (same class, another species); "+" picking a
  species new to the tally ("Coyote · 1").
- `test/core/domain/report/census_section_qa_test.dart` (3 more, group
  "QA S07-28 (round 8)"): known measures stored as text and a gross score
  of 0 (reading 3); the age and weight lines exactly when the row leaves
  part out (reading 2); the row's own parts never repeated, "Lactating:
  No" alone.
- `test/core/domain/report/report_layout_qa_test.dart` (1 more): S07-28
  AC5 with each field its own text (above).
- `test/core/domain/report/census_fill_rules_qa_test.dart` (6, new): a
  count on Dec 31 crossing midnight in 2026's form, one on Jan 1 in
  2027's; a planned entry whose survey was deleted (`workSummary`) beside
  unplanned counts, and no plan (nothing fills); a route measured again
  with other miles and acres, a count with two routes and one with none;
  a deleted route beside another; two species this build doesn't know
  ("Unknown species" once); AC5's notes in the form's order with their
  years, `censusSummary`'s `workSummary` fallback as the app's value, and
  none for a copied box, a blank with no app value, or another item's
  `workSummary` blank (reading 7).

Two helpers gained an optional parameter each, with a dated comment:
`test/support/tally_helpers.dart`'s `HeldCensus.setGate` (a "Set the
count" held at its start) and `test/support/census_report_fixtures.dart`'s
`harvestOf(measuresJson:)` (a stored `measurements` text, for values that
aren't numbers).

**"(as built)" tests that remain (T3).** Ten in Sprint 7:

- `route_rules_qa_test.dart`, "QA S07-3 AC4 (round 1, as built,
  observation 2): …": S07-16 changes the rule and deletes it (Q261).
- `entry_form_screen_qa_test.dart`, "QA S07-7 AC7 (round 4, as built,
  observation 17): …": S07-25 deletes it.
- `count_part_qa_test.dart`, "QA S07-8 AC9 (round 5, as built,
  observation 18): …": S07-23 deletes it.
- `count_view_qa_test.dart`, "QA S07-8 AC6, AC7 (round 5, as built,
  observation 19): …": S07-24 deletes it.
- `entry_form_screen_qa_test.dart`, "QA S07-8 AC3 (round 7, as built,
  observation 24): …", until observation 24 is decided.
- `census_section_qa_test.dart`, "QA S07-13 AC3 (round 7, as built,
  observation 26): …", until observation 26 is decided.
- `herd_texts_qa_test.dart`, "QA S07-13 AC3 (round 7, as built,
  observation 27): …", until observation 27 is decided.
- New: `tally_screen_qa_test.dart`, "QA S07-26 AC1, AC3 (round 8, as
  built, observation 28): …", until observation 28 is decided.
- New: `tally_screen_qa_test.dart`, the two "QA S07-26 AC3 (round 8, as
  built, observation 29): …", until observation 29 is decided.

Gone: QA round 6's three "(as built, observation 21/22)" tests, deleted
by S07-26 (AC6).

### S07-26 The tally's undo bar after a chip's tap and after "Set the count"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `tally_test.dart`'s "S07-26 AC1" (`undoBarCount`: 3 boars, 2 unidentified hogs and the tap give 6; a Doe tap 12); `tally_screen_test.dart`'s "S07-26 AC1" (2: "Feral hog 6" and "Feral hog · 6 · Undo", then "Doe · 12"; "+" picking feral hog). QA: "+" picking a species new to the tally, "Coyote · 1". QA read `_tap`: the chip and "+" (a species other than the main one) pass `chip: true`; "+" picking the main species stays the "Unidentified" button's tap. Probe Q5 (a chip names its class's count) fails five tests | PASS |
| 2 | `tally_screen_test.dart`'s "S07-26 AC2" (Doe, chip, chip; "Undo" twice: the chip 7, 6, 5 and the bar "Feral hog · 6" then "Doe · 12") | PASS |
| 3 | `tally_screen_test.dart`'s "S07-26 AC3" (3: Doe, Buck, Doe, set Doe to 5: "Buck · 1", its "Undo" leaves 5 and hides the bar, no refusal; a set lowering below the tap's newest line hides the bar; a set raising to 20 hides it and a tap after it undoes to 20) and "S07-26 AC3 (reading)" (the number shown writes nothing and still takes the taps out; "Cancel" keeps them). QA: a tap made while the set writes, its line written after the set's, stays and its "Undo" leaves 5 (probe Q3, which takes out the pair's taps made during the write too, fails it and observation 28's and 29's tests); the tally left while the set writes (probe Q2 fails it and both D48 scans); the two races (observations 28 and 29). QA read `_setCount`: `setOver` is read when "Set" is tapped, after the dialog; the set's write is awaited; the taps are removed only after a written set, under a `_Mounted` check | PASS |
| 4 | `tally_screen_test.dart`'s "S07-26 AC4" (Doe, chip, chip, the chip set to 4: "Doe · 12", its "Undo" leaves the hogs at 4 and hides the bar). QA: a chip's set leaves the main species' "Unidentified" taps, the same class key; probe Q1 (taps taken out by class only) fails QA's test only | PASS |
| 5 | `tally_screen_test.dart`'s "S07-26 AC5" (a chip's and a button's failed set each say "The count couldn't be saved.", the bar still "Doe · 12"; "Undo" then reaches both taps). Probe Q4 (a failed set takes the taps out) fails it | PASS |
| 6 | The diff of `tally_screen_qa_test.dart` in `aa529ca`: the header comment and the deletion of the two groups holding the three "(as built, observation 21/22)" tests; nothing else. No test in `app/test` names observation 21 or 22 of this sprint (searched). QA round 6's four ordering tests pass unchanged in all three zones | PASS |

**What the brief asked to check.**

- **QA round 6's four ordering tests:** unchanged and passing (AC6).
- **The three "(as built)" tests gone (T3):** AC6.
- **A tap never counts twice (S07-9 AC3):** `TallyLedger` is unchanged
  (`aa529ca` touches `tally.dart` only to add `undoBarCount`); round 6's
  tests pass; in each of QA's race tests the stored counts show the tap's
  line written once (and `HeldCensus.taps` is 2 in the first).
- **A tap made while "Set the count" writes stays undoable:** yes when its
  line is written after the set's, which is the order drift's one
  connection gives a tap made after the set's transaction began (QA's
  test). When the tap's line is written first (a tap within the set's
  first few milliseconds, before its transaction opens) the set lowers
  that line, and the tap's "Undo" is refused (observation 29).
- **A failed set leaves the history as it was:** AC5.
- **The D48 scan passes; the after-write check is a mounted token:**
  `census_scan_test.dart` (S07-7 AC13) and `tally_screen_test.dart`'s
  S07-9 AC16 scan pass; `alive` is `_Mounted(this)`, as `_writeTap`'s
  and `_undoLine`'s are.

**The developer's readings.** QA agrees with both: "Set" with the number
shown confirms the count and takes the taps out ("Cancel" keeps them);
a set takes out only its own pair's taps.

### S07-28 The harvest record's other measures in the report

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `census_section_test.dart`'s "S07-28 AC1" (the five measures in the Entry screen's order, each a line of `harvestRecordLines`); `report_layout_test.dart`'s S07-28 test (a paragraph under "Jan 10, 2026 · White-tailed deer", before "Shot at Stand 3.", never a cell; the headers unchanged); `harvest_test.dart`'s S07-28 group (the parts give the same lines in the same order). QA: the block's paragraph sits right after its own record's line and right before its notes, with two records of one day. The words are "Main beam left: 18.5 in" where AC1's example says "Main beam, left: 18.5 in" (observation 30): AC1's rule and its notes ("the Entry screen's words", "never copied") are met. Probes Q6 (the right base left out) and Q8 (the block after the notes) fail three and two tests | PASS |
| 2 | `census_section_test.dart`'s "S07-28 AC2" ("Lactating: Yes" and "No"); the layout test's doe. QA: "Lactating: No" alone | PASS |
| 3 | `census_section_test.dart`'s "S07-28 AC3" ("Age: subadult · Weight: 142 lb, hanging · beard_length_in: 10.5"; an age class beside the years; a weight type with no weight). QA: a known measure stored as text (`inside_spread_in: "wide"`, `main_beam_left_in: "long"`) as stored, after the known lines, and the spread's cell then empty; each age and weight case on both sides of reading 2's rule | PASS |
| 4 | `census_section_test.dart`'s "S07-28 AC4" (a buck the row holds whole, a bag of doves, a known age class alone); the layout test (the dove's record has no line). QA: number, sex, points and spread never repeated. Probe Q7 (the points repeated) fails five tests | PASS |
| 5 | `report_layout_test.dart`'s S07-13 AC6 worst case, which gained a 100-character unknown key and checks each record's block is a paragraph of the section. **Gap found and closed by QA,** as in round 7: the worst case gives every inch measure "99.999", and the test checks the block by `contains` on four parts and finds the function's own result among the paragraphs, so a block missing one beam or base still passes it (probe Q6 fails it only through AC1's tests). QA's test gives every field of the block its own text, expects the block letter for letter, and finds it whole between its line and its notes, in no cell, every cell 100 characters or fewer. A key of 120 characters with no spaces, rendered and read back with PDFium, wraps onto a second line with every character | PASS |

**What the brief asked to check.**

- **Developer reading 1, AC1's rule or its example:** observation 30.
- **The block under the record's line and before its notes, never in a
  cell; the headers unchanged:** AC1, AC4 and AC5 above.
- **D53 with the block's own text:** AC5 above.

**The developer's readings.** Reading 1 is observation 30. QA agrees
with readings 2 (the age or weight line when the row's cell leaves part
of it out; tested on both sides) and 3 (a known measure stored as text
prints as stored; tested).

### S07-14 The form's census items

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `census_fill_rules_test.dart` (12: Example B, several routes, a second deer species, O64's unplanned and another item's records, the observations' places, the harvest's boxes, an empty set) and `form_file_test.dart`'s "S07-14 AC1" (each rule and its parameter read; a missing one fills nothing). QA read `census_fill_rules.dart`: the figures are `herdFigures`, `HerdRatios.of` and `seasonMiles` over the item's runs or observations; the words are `harvestTotalText` and `visibleAcresText`; no division or rounding of its own. `_records(practices)` takes the entries `_entriesOf` gives each practice, the ones `workLogged` counts. QA: Dec 31 and Jan 1 in their years; a deleted survey under the practice; unplanned beside planned plain entries; no plan; a route remeasured, two routes on one count, no route, a deleted route; species this build doesn't know. Probes Q9 (every census record), Q10 (one route always named) and Q11 (`age` from years only) fail four, seven and one tests | PASS |
| 2 | `pwd_888_bundled_test.dart`'s "S07-14 AC2" (2: version 2, format 1, the 23 fields listed with their rules and parameters, the dates `workDate` and `workDates`; the file without the census rules hashes as version 1). QA: a structural diff of the decoded files at `2eac358` and now finds 24 differences, the 23 fills and `version`; `parts` otherwise and `layout` are equal. The pinned hash equals v0.6.0's own file hashed the same way (scratch test above) | PASS |
| 3 | `form_file_test.dart`'s "S07-14 AC3" (version 2 read with the first 17 rules: parses, the 23 kept by name, unknown); `census_fill_rules_test.dart`'s "S07-14 AC3" (the census fields print blank, the rest fills). QA ran v0.6.0's own parser on the file (above): it parses, 23 unknown kept, 34 known | PASS |
| 4 | `census_fill_rules_test.dart`'s "S07-14 AC4" (2: plain entries give "2 entries, Aug 12 to Aug 26, 2026. See Work by activity."; the year's answer wins, the app's value beside it). QA: a planned entry whose survey was deleted reads as a plain entry; with no census record in the year at all, the same | PASS |
| 5 | `report_advice_test.dart`'s "S07-14 AC5" (one note for the copied blank that differs; none for one that agrees, one not copied, a box, a blank the app has nothing for; after the copied answers' note). QA: three notes in the form's order with their own years, `censusSummary`'s `workSummary` sentence as the app's value, none for another item's `workSummary` blank (reading 7). Probe Q12 (a note for every carried field) passed every test until QA's test gained that blank | PASS |
| 6 | `form_layout_test.dart`, `form_layout_qa_test.dart`, `pdf_report_renderer_test.dart` and `pdf_report_renderer_pdfium_test.dart` unchanged since `2eac358` (`git diff` empty) and passing in the three zones; the PDFium test reads the built blank form's words back against TPWD's table ("within design 6.7's tolerances … and nothing else is on its Letter pages") | PASS |
| 7 | `census_fill_rules_test.dart`'s AC7 tests (Example B's four strings; several routes by name; "2 observations, 96 white-tailed deer identified: …"; "5 records: 12 mourning doves, 4 white-tailed deer (1 buck, 3 does). See Census."; "Deer" and "Game birds" by the groups' form boxes, a feral hog neither). The harvest's species are most first, as the section's totals are; the "Texts and labels" example lists the deer first (observation 31) | PASS |

**What the brief asked to check.**

- **AC2: the 23 fill entries; the hash without the census rules;
  `parts` and `layout` unchanged:** AC2 above.
- **AC3: v0.6.0's rules read version 2, the unknown rules kept, the
  fields blank:** AC3 above, with v0.6.0's own code.
- **AC1, AC4, AC7: S07-3's functions over the item's records only; O64:**
  AC1 above.
- **AC5: the copied-answer note:** AC5 above; observation 32.
- **AC6: D49's tests, the PDFium read-back included:** AC6 above.

**The developer's readings.** QA agrees with each:

1. The four "Species" blanks are the aerial, protected species, nongame
   and miscellaneous counts' (the only other census items with a species
   blank in the file), their "Additional Information" still
   `workSummary`.
2. `censusSpecies`: most first, "Unknown species" once (QA's test), no
   harvest species.
3. `routeLength` and `routeVisibility`: tested at the edges above. A
   deleted route is named "North Loop (deleted)" beside another, as the
   section names it.
4. Two deer species (Q252): the second has its own sentence; for the
   analyst to accept the words.
5. The harvest's order: observation 31.
6. `harvestHas`: as read; `weight` needs a weight (a weight type alone
   doesn't check it).
7. AC5's note for the four census blanks only, never a box: QA's test
   pins it; its words, observation 32.
8. v0.6.0 reading version 2 prints the three summaries blank where it
   printed `workSummary`: confirmed with v0.6.0's parser. It can happen
   only if a newer form file reached an older build, and today the file
   is only the bundled asset (no download exists, design 6.4).

### Probes (round 8)

Each changed one place of `app/lib/`, ran the files named in
`r8/probes.py` in UTC, and was restored with `git checkout`.

| # | The change | Caught by |
| --- | --- | --- |
| Q1 | A set takes out the taps of its class in any species | QA's chip-set test only |
| Q2 | No mounted check after the set's write | `census_scan_test.dart`'s S07-7 AC13 scan, `tally_screen_test.dart`'s S07-9 AC16 scan, QA's "tally left" test (3) |
| Q3 | A set takes out every tap of its pair, those made during its write too | QA's three race tests only |
| Q4 | A failed set takes the taps out too | `tally_screen_test.dart`'s S07-26 AC5 |
| Q5 | A chip's tap names its class's count | `tally_test.dart`'s and `tally_screen_test.dart`'s AC1, AC2 and AC4 tests (5) |
| Q6 | The block leaves out the right base | `census_section_test.dart`'s AC1, `report_layout_test.dart`'s S07-28 test, QA's D53 test (3) |
| Q7 | The block repeats the points (run again: the first form didn't compile) | `census_section_test.dart`'s AC1 and AC4, `report_layout_test.dart`'s S07-13 AC3 and S07-28 tests, QA's AC4 test (5) |
| Q8 | The block after the notes | `report_layout_test.dart`'s S07-28 test, QA's D53 test (2) |
| Q9 | An item's records are every census record, unplanned too | `census_fill_rules_test.dart`'s O64 test, `report_advice_test.dart`'s AC5, QA's two (4) |
| Q10 | One route with one value is still named | Seven tests: the developer's four, QA's three |
| Q11 | `harvestHas` `age` from the years only | `census_fill_rules_test.dart`'s hog test |
| Q12 | AC5's note for every carried field with an app value | QA's AC5 test only (run again after the test gained another item's `workSummary` blank; it passed every test before) |

### Defects (round 8)

None. No test is skipped for this round.

### Observations (round 8)

28. **The bar of a tap made while "Set the count" writes names the number
    shown at the tap (S07-26 AC1, AC3; low; for the analyst).** A Doe
    tap made after "Set" (Doe at 12, set to 5) but before the set's
    write lands reads "Doe · 13", and keeps saying it beside the button's
    6 once the set is written. Its "Undo" is right (6 to 5). It needs a
    tap within the set's write, milliseconds on the phone. QA's "(as
    built, observation 28)" test pins it. Suggested: none for v0.7.0, or
    the bar reads the tap's number again when its pair's lines change.
29. **Two races leave "Undo" wrong around a set (S07-26 AC3, S07-9 AC5;
    low; for the analyst).** The set brings the stored lines to the
    number typed (`setCount`, absolute), not by the difference from what
    is shown, and takes out the pair's taps that were in the history
    when "Set" was tapped. (a) A tap whose line is written after "Set"
    was tapped but before the set's transaction opens is lowered by the
    set (it is the newest line), stays in the history, and its "Undo" is
    refused: "The count couldn't be saved." (observation 22's first case,
    in a window of milliseconds). (b) A tap still on its way when "Set"
    is tapped is taken out of the history, then its line lands on the
    set number: Doe set to 5 reads 6, with no "Undo". Before S07-26 its
    "Undo" brought 5 back. (b) needs a tap's write to take the whole of
    the long press, the typing and "Set", which a phone's local write
    doesn't. QA's two "(as built, observation 29)" tests pin them.
    Suggested: "Set" waits until no tap of its pair is on its way, then
    writes, and takes out the taps whose lines it saw; or it writes the
    difference from what it showed (S07-9 AC5's "writes the difference").
30. **AC1's example and the Entry screen's words differ (S07-28 AC1,
    "Texts and labels"; low; for the analyst; the developer's reading
    1).** AC1 and the "Texts and labels" row say "Main beam, left: 18.5
    in · …"; AC1's rule, its notes ("the words come from
    `harvestRecordLines`, never copied") and S07-11 AC8 give the Entry
    screen's "Main beam left: 18.5 in", which the build prints, the same
    words as the CSV's headers (design 6.8). QA reads the rule as the
    criterion and passed AC1. Suggested: correct the example and the
    "Texts and labels" row to the Entry screen's words; if the commas are
    wanted, change S07-11's `lineLabel`s, so the screen and the report
    change together (the CSV's headers are design 6.8's and stay).
31. **The harvest's species print most first, where two "Texts and
    labels" examples list the deer first (S07-14 AC7, S07-13 AC3; low;
    for the analyst; S07-14's reading 5).** `censusSummary` gives "5
    records: 12 mourning doves, 4 white-tailed deer (1 buck, 3 does). See
    Census." and the section's totals "Totals: 12 mourning doves; 2
    white-tailed deer (1 buck, 1 doe)" (S07-13's tests), one function,
    most first; the
    examples ("6 records: 4 white-tailed deer (1 buck, 3 does), 12
    mourning doves." and "Totals: 4 white-tailed deer …; 12 mourning
    doves") read as deer first, and design 6.7's too. Suggested: mark the
    order most first in both rows (no code change), or decide deer first
    for both, in `harvestTotalsOf`.
32. **AC5's note says "counts" for every item (S07-14 AC5; low; for the
    analyst; S07-14's reading 7).** For the harvest's "Additional
    Information" it reads "This year's counts give "5 records: …"", and
    where `censusSummary` falls back to `workSummary` it reads "This
    year's counts give "1 entry, Jan 10, 2026. See Work by activity."".
    The words are AC5's and design 6.7's, and the note is advice. QA's
    AC5 test pins the fallback's note. Suggested: "This year's records
    give …", or keep AC5's words for the owner's text review.

### For the owner (round 8)

Nothing to decide (observations 28 to 32 are the analyst's). The phone
checks for these stories are on the sprint file's list: 6 (S07-9 AC17's
count, with a chip and a long press: the bar after a chip's tap names
the chip's number, and after a set it names no tap of the pair set) and
15 (S07-13 AC12's report: a buck's main beams and bases under its row,
S07-28). For S07-14, QA suggests adding to check 15: look at the form's
census items in the same PDF (Part IV, "Spotlight counts", "Incidental
observations" and "Harvest data collection").

## Round 9: S07-15, S07-13 (D07-6), S07-23, S07-24, S07-25, S07-29

QA, 2026-12-18, on `db13bf1`. All six **Done**; no defect; observations 17 to 20 close (their "(as built)" tests are gone, diff read). No new observation.

- **S07-15 (Done).** AC1: `census_columns_test.dart` "S07-15 AC1" (27 headers and types compared by QA with design 6.8, letter for letter; rows and order) and QA's new `census_columns_qa_test.dart` (same date: logged first wins over id; lines all 0 give the one empty row; "Last changed at" with no lines changed). AC2: `harvest_columns_test.dart` "S07-15 AC2" (28 headers checked against 6.8) and QA's harvest order by when logged. AC3: both files' "S07-15 AC3". AC4: both files and `report_service_test.dart` "S07-15 AC4". AC5: both files' "S07-15 AC5" (`=`, `-`, `+`, `@` guarded). AC6: `report_screen_test.dart` and `csv_export_test.dart` "S07-15 AC6" (fake share sheet; diff read: one file through `shareFile`, several through `shareFiles`, all or none written).
- **S07-13 (Done, D07-6 retest).** AC3: "QA S07-13 AC3 (round 7, D07-6)" in `census_section_qa_test.dart` runs unskipped and passes ("Aug 11, 2026 · North Loop, Creek Road"). The other ACs as in round 7; AC12 stays Needs device (owner's list).
- **S07-23 (Done).** AC1, AC5: `count_form_test.dart` "S07-23 AC1, AC5". AC2: "S07-23 AC2", and QA's new "QA S07-23 AC2, AC4 (round 9)" in `count_part_qa_test.dart` (a value the user emptied isn't filled by a date move; a route chosen then proposes). AC3, AC4, AC6: their "S07-23" tests. AC7: observation 18's test deleted (diff).
- **S07-24 (Done).** AC1: `count_form_test.dart` "S07-24 AC1". AC2, AC4: `count_view_test.dart` "S07-24". AC3: `census_advice_test.dart` "S07-24 AC3" (`offersAddVisibleAcres`, diff read in both callers). AC5: observation 19's test deleted (diff).
- **S07-25 (Done).** AC1 to AC4: `census_form_test.dart` "S07-25" (8: Aug 5 kept for each kind and `changes` naming `notes` alone; Aug 2 to Aug 2; Start and Continue counting; the Entry screen's range). AC5: observation 17's test deleted (diff).
- **S07-29 (Done).** AC1, AC2: `observation_part_test.dart` "S07-29" (fields' tops in order, new and "Edit entry"; under 40 px from the chips; a feeder proposes and saves "Feeder").

**Probes (3).** Two on S07-15's rows (same-day order, all-zero lines, harvest order) and one on S07-23's rule (an emptied "Counts as" and a moved date); all three behaved as the ACs say and are kept as the QA tests above.

**Sydney triage.** The 7 failures in `TZ=Australia/Sydney` are all test clocks, no app bug (no D07-7). Each test's clock was a UTC moment (3 PM, 6 PM or the fake camera's 20:42 UTC) that is already the next day in Sydney; the app reads today in local time (`localToday`: `clock().toLocal()`), and every failure was the app showing the local date one day after the test's UTC one. Fixed, each with a dated "QA round 9" comment: `log_work_test.dart` (S01-11 AC4, AC5, AC6), `log_work_qa_test.dart` (QA S01-11 AC11 AC12), `log_form_today_qa_test.dart` (QA S03-24 AC4 D03-41, go route), `entry_screen_qa_test.dart` (QA S02-14 AC6) with `localMoment`; `entry_documents_test.dart` (S03-18 AC1) reads the receipt name's date in local time, as it already read the time (the clock is the shared fake's). The five files pass in UTC, Chicago and Sydney (83 or 84 each).

**Analyze and test (focused, no shards; `-- --concurrency=2`).** `flutter analyze`: no issues. `dart format --set-exit-if-changed lib test tool`: 0 changed. `test/features/log`, `test/core/domain/report`, `test/features/reports`, `test/core/domain/census` and `report_service_test.dart`: UTC 1,571 passed, 1 skipped (run started before QA's 3 new tests, which then passed in UTC on their own); `America/Chicago` 1,575 passed; `Australia/Sydney` 1,574 passed, 1 skipped (the skips are existing, zone-dependent). Import scans (`test_imports_test.dart`, `test_imports_qa_test.dart`) pass.

**"(as built)" tests that remain (T3).** Seven: observation 2 (Q261, S07-16), 24, 26, 27, 28 and the two of 29, as round 8 lists them; those of 17, 18 and 19 are gone.
