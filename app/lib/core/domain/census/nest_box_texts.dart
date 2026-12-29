/// The words of nest box checks (S17-3; nest box design 5.4, 5.6 and 5.7):
/// what a finding, a round and a box's year read as, and the advice. What
/// blocks is in `census_validation.dart` with the other fields.
library;

import '../advice.dart';
import '../formatting.dart';
import '../map/placements.dart' show calendarDate;
import 'nest_box_check.dart';
import 'nest_box_rules.dart';
import 'species_list.dart';

/// A round's name, on its tile and its form.
const nestBoxCheckLabel = 'Nest box check';

/// A box the round went to with nothing recorded.
const boxNotCheckedLabel = 'Not checked';

/// "Whose?" when nobody knows.
const speciesNotSureLabel = 'Not sure';

/// A status' button; the stored word for one this build doesn't know.
String boxStatusLabel(String status) => switch (status) {
  BoxStatuses.empty => 'Empty',
  BoxStatuses.nest => 'Nest',
  BoxStatuses.eggs => 'Eggs',
  BoxStatuses.young => 'Young',
  BoxStatuses.fledged => 'Fledged',
  BoxStatuses.failed => 'Failed',
  BoxStatuses.roost => 'Roosting',
  _ => status,
};

/// An action's button; the stored word for one this build doesn't know.
String boxActionLabel(String action) => switch (action) {
  BoxActions.cleaned => 'Cleaned out',
  BoxActions.removedNest => 'Removed nest',
  BoxActions.repaired => 'Repaired',
  BoxActions.removedPests => 'Removed wasps or ants',
  _ => action,
};

/// What the box's occupant is to it; null when it isn't known, and for a
/// bird no law protects, whose advice says it. "Species", not "bird": bats
/// and squirrels use boxes too.
String? boxOccupantText(BoxOccupant occupant, {required bool hasTarget}) =>
    switch (occupant) {
      BoxOccupant.target => 'The species this box is for',
      BoxOccupant.native when hasTarget =>
        'A native species, not the one this box is for',
      BoxOccupant.native => 'A native species',
      BoxOccupant.unprotected || BoxOccupant.unknown => null,
    };

/// What was found, in a line: "Eastern bluebird · 4 eggs", "Eggs" with no
/// species or number, "Empty", "Bats · Roosting · 40 adults".
String boxFindingText(BoxFinding finding, PropertySpeciesList species) {
  final label = boxStatusLabel(finding.status);
  if (finding.isEmpty) return label;
  final counts = [
    if (finding.adults case final n?) _counted(n, 'adult', 'adults'),
    if (finding.eggs case final n?) _counted(n, 'egg', 'eggs'),
    if (finding.young case final n?) _counted(n, 'young', 'young'),
  ];
  // "4 eggs" says "Eggs" already.
  final said = switch (finding.status) {
    BoxStatuses.eggs => finding.eggs != null,
    BoxStatuses.young => finding.young != null,
    _ => false,
  };
  return [
    if (finding.speciesKey case final key?) species.info(key).name,
    if (!said) label,
    ...counts,
  ].join(' · ');
}

/// A round's line: "Nest box check · 12 boxes · 5 in use · 1 house sparrow".
/// The last part is the boxes with a bird no law protects, one part for each
/// species. [checks] are the round's.
String nestBoxRoundLine(
  Iterable<BoxCheck> checks,
  PropertySpeciesList species,
) {
  final boxes = {for (final check in checks) check.featureId};
  final used = {
    for (final check in checks)
      if (!check.finding.isEmpty) check.featureId,
  };
  return [
    nestBoxCheckLabel,
    boxes.isEmpty ? 'no boxes checked' : _counted(boxes.length, 'box', 'boxes'),
    if (boxes.isNotEmpty)
      used.isEmpty ? 'none in use' : '${formatNumber(used.length)} in use',
    for (final bird in species.catalog.species)
      if (bird.unprotectedBird)
        if ({
              for (final check in checks)
                if (speciesFound(check.finding) == bird.key) check.featureId,
            }
            case final found when found.isNotEmpty)
          _counted(found.length, bird.singular, bird.plural),
  ].join(' · ');
}

/// A box's year: "6 checks · Eastern bluebird · 2 nests · 9 eggs · 8 young ·
/// about 7 fledged"; null when it wasn't checked. A number nobody counted is
/// left out.
String? boxYearLine(BoxSeason season, PropertySpeciesList species) {
  if (!season.isChecked) return null;
  return [
    _counted(season.checks.length, 'check', 'checks'),
    if (!season.isUsed) 'empty',
    // Two keys this build can't name are one "Unknown species".
    ...{for (final key in season.speciesKeys) species.info(key).name},
    ..._nestingParts(season.nesting),
  ].join(' · ');
}

/// A species' year in the property's boxes: "3 boxes · 2 nests · 9 eggs ·
/// 8 young · about 7 fledged" (S17-7).
String speciesYearLine(SpeciesSeason season) => [
  _counted(season.boxes, 'box', 'boxes'),
  ..._nestingParts(season.nesting),
].join(' · ');

List<String> _nestingParts(NestingFigures nesting) {
  final nests = nesting.attempts.length;
  return [
    if (nests > 0) _counted(nests, 'nest', 'nests'),
    if (nesting.eggs case final n?) _counted(n, 'egg', 'eggs'),
    if (nesting.young case final n?) _counted(n, 'young', 'young'),
    if (nesting.fledgedYoung case final n?)
      'about ${formatNumber(n)} fledged'
    else if (nesting.fledged > 0)
      'fledged',
    if (nesting.failed > 0) '${formatNumber(nesting.failed)} failed',
  ];
}

/// "Last check Mar 14: Eastern bluebird · 4 eggs"; with its year when that
/// isn't [year], the one being looked at (S17-7).
String lastBoxCheckLine(
  BoxCheck check,
  PropertySpeciesList species, {
  required int year,
}) {
  final date = check.date.year == year
      ? formatMonthDay(check.date)
      : formatDate(check.date);
  return 'Last check $date: ${boxFindingText(check.finding, species)}';
}

/// The season's figures for the property, each with its label (design 5.4):
/// on the round and in the year's report. The boxes used by the species they
/// are for are left out when no box says.
List<({String label, String value})> nestBoxSeasonFigures(
  NestBoxSeason season,
) => [
  (label: 'Boxes', value: formatNumber(season.boxes.length)),
  (label: 'Boxes checked', value: formatNumber(season.boxesChecked)),
  (label: 'Rounds', value: formatNumber(season.rounds)),
  (label: 'Checks', value: formatNumber(season.checks)),
  (label: 'Boxes used', value: formatNumber(season.boxesUsed)),
  if (season.boxesWithTarget > 0)
    (
      label: 'Boxes used by the species they are for',
      value:
          '${formatNumber(season.boxesUsedByTarget)} of '
          '${formatNumber(season.boxesWithTarget)}',
    ),
  (
    label: 'Boxes with house sparrows or starlings',
    value: formatNumber(season.boxesWithUnprotectedBird),
  ),
  (label: 'Nests removed', value: formatNumber(season.nestsRemoved)),
];

String _counted(int n, String one, String other) =>
    '${formatNumber(n)} ${n == 1 ? one : other}';

// ---------------------------------------------------------------------------
// Advice (design 5.6). None of it stops a save.

/// "Protected Birds" and "Unprotected Birds" are on this page.
const _outdoorAnnual = AdviceLink(
  title: 'TPWD Outdoor Annual: Nongame and Other Species',
  url:
      'https://tpwd.texas.gov/regulations/outdoor-annual/hunting/'
      'nongame-and-other-species',
);

/// On "Removed nest" when the species is protected or isn't known.
const removedNestAdvice = Advice.sourced(
  'Native birds, their nests and eggs are protected by law. TPWD lists house '
  'sparrows and European starlings among the few birds that are not.',
  level: AdviceLevel.caution,
  link: _outdoorAnnual,
);

/// On a house sparrow or a starling in a box.
const unprotectedBirdAdvice = Advice.sourced(
  'House sparrows and starlings take nest sites from native birds. Their '
  'nests and eggs may be removed.',
  level: AdviceLevel.caution,
  link: _outdoorAnnual,
);

/// On an empty box that still has a species or numbers, which a merge can
/// leave (O18).
const emptyBoxNumbersAdvice = Advice.recommendation(
  "This box is marked empty, so its species and numbers aren't counted.",
);

/// The advice on one [finding].
List<Advice> boxFindingAdvice(BoxFinding finding, PropertySpeciesList species) {
  final unprotected = isUnprotectedBird(speciesFound(finding), species);
  return [
    if (unprotected) unprotectedBirdAdvice,
    if (!unprotected && finding.actions.contains(BoxActions.removedNest))
      removedNestAdvice,
    if (finding.isEmpty &&
        (finding.speciesKey != null ||
            finding.adults != null ||
            finding.eggs != null ||
            finding.young != null))
      emptyBoxNumbersAdvice,
  ];
}

/// "Box 7 was checked twice on Mar 3. If that was one check, delete one."
/// when other rounds than [entryId] (null: not saved yet) checked [box] on
/// [date]. A box not on the map that day has `entryFeaturesAdvice`, as every
/// place does.
Advice? sameBoxSameDateAdvice({
  required NestBox box,
  required DateTime date,
  required String? entryId,
  required Iterable<BoxCheck> checks,
}) {
  final day = calendarDate(date);
  final others = {
    for (final check in checks)
      if (check.featureId == box.id &&
          check.entryId != entryId &&
          calendarDate(check.date) == day)
        check.entryId,
  };
  if (others.isEmpty) return null;
  final times = others.length == 1 ? 'twice' : '${others.length + 1} times';
  return Advice.recommendation(
    '${box.name} was checked $times on ${formatMonthDay(date)}. If that was '
    'one check, delete ${others.length == 1 ? 'one' : 'the others'}.',
  );
}
