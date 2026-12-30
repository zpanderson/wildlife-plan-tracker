/// The year's nest boxes in the report (S17-8; D51, D52, D65; nest box
/// design 5.7): the season's figures, a row for each box and the rounds by
/// date. Worked out by [buildNestBoxSection] with the functions a round's
/// Entry screen uses (`nestBoxSeason`), never again here. Pure.
library;

import '../census/nest_box_check.dart';
import '../census/nest_box_rules.dart';
import '../census/nest_box_texts.dart';
import '../census/species_list.dart';
import '../formatting.dart' show formatNumber;
import '../map/feature_details.dart' show featureNameWithState;
import 'report_inputs.dart';

/// The section's words.
abstract final class NestBoxReportTexts {
  /// The section's title and bookmark.
  static const title = 'Nest boxes';

  /// Its parts, after the season's figures.
  static const boxes = 'Box by box';
  static const rounds = 'Rounds';

  static const _nesting = ['Nests', 'Eggs', 'Young', 'Fledged', 'Failed'];
  static const speciesHeaders = ['Species', 'Boxes', ..._nesting];
  static const boxHeaders = ['Box', 'For', 'Checks', 'Species', ..._nesting];

  /// What was found with no species recorded.
  static const speciesNotKnown = 'Not known';

  /// Under the tables (D81).
  static const estimate =
      'Eggs and young are the most seen at one check of each nest. Young '
      'fledged are an estimate: the last count before they left.';

  static const observers = 'Observers';

  /// The end of a round's line in "Work by activity".
  static const seeNestBoxes = 'See Nest boxes.';
}

/// One box's check in a round.
final class NestBoxRoundCheck {
  const NestBoxRoundCheck(this.check, this.box, {this.deleted = false});

  final BoxCheck check;
  final NestBox box;

  /// Whether the box is deleted: the round still lists it, and no season
  /// figure counts it (design 5.8).
  final bool deleted;

  BoxFinding get finding => check.finding;

  /// "Box 7", "Box 7 (deleted)".
  String get boxName => featureNameWithState(box.name, deleted: deleted);
}

/// One round: an entry of the year with its checks, in the boxes' order.
final class NestBoxRound {
  NestBoxRound(this.entry, Iterable<NestBoxRoundCheck> checks)
    : checks = List.unmodifiable(checks);

  final ReportEntry entry;
  final List<NestBoxRoundCheck> checks;

  String get entryId => entry.id;
  DateTime get date => entry.info.startDate;
}

/// The year's nest boxes: in the report when the year has a check.
final class NestBoxSection {
  NestBoxSection({
    required this.season,
    required Iterable<NestBoxRound> rounds,
    required this.speciesList,
  }) : rounds = List.unmodifiable(rounds);

  final NestBoxSeason season;

  /// By date, then when logged, then the entry's id.
  final List<NestBoxRound> rounds;

  /// The species file with the property's rows, which names the species.
  final PropertySpeciesList speciesList;

  /// The entries whose line in "Work by activity" ends "See Nest boxes.".
  Set<String> get entryIds => {for (final round in rounds) round.entryId};
}

/// The boxes on [year]'s map, with the species each is for.
List<NestBox> reportBoxes(ReportInputs inputs, int year) => boxesInYear(
  [
    for (final feature in inputs.features)
      if (!feature.deleted) feature.info,
  ],
  year,
  targets: inputs.boxTargets,
);

/// [YearReport.boxTargetNames] of [boxes], whose stored targets are
/// [stored]. Bat houses alone, which are for bats unsaid, name nothing.
Iterable<String> reportBoxTargetNames(
  List<NestBox> boxes,
  Map<String, String?> stored,
  PropertySpeciesList species,
) {
  final names = <String>{};
  for (final box in boxes) {
    final key = box.targetKey;
    if (key == null || !species.info(key).known) return const [];
    names.add(species.info(key).name);
  }
  return boxes.any((box) => stored[box.id] != null) ? names : const [];
}

/// The nest box section of [inputs]' [year], or null when the year has no
/// check. [entries] are the year's live entries by id, and [boxes] the
/// year's ([reportBoxes]). A check whose entry or place isn't there is left
/// out.
NestBoxSection? buildNestBoxSection(
  ReportInputs inputs, {
  required int year,
  required Map<String, ReportEntry> entries,
  required List<NestBox> boxes,
  required PropertySpeciesList species,
}) {
  final places = {
    for (final feature in inputs.features) feature.info.id: feature,
  };
  final byEntry = <String, List<NestBoxRoundCheck>>{};
  for (final check in inputs.boxChecks) {
    final place = places[check.featureId];
    if (place == null || !entries.containsKey(check.entryId)) continue;
    (byEntry[check.entryId] ??= []).add(
      NestBoxRoundCheck(
        check,
        NestBox(
          id: place.info.id,
          name: place.info.name,
          type: place.info.type,
          storedTarget: inputs.boxTargets[place.info.id],
        ),
        deleted: place.deleted,
      ),
    );
  }
  if (byEntry.isEmpty) return null;
  return NestBoxSection(
    season: nestBoxSeason(
      year: year,
      boxes: boxes,
      checks: [
        for (final checks in byEntry.values)
          for (final check in checks) check.check,
      ],
      species: species,
    ),
    rounds: [
      for (final MapEntry(key: id, value: checks) in byEntry.entries)
        NestBoxRound(
          entries[id]!,
          checks..sort((a, b) {
            final byBox = compareBoxes(a.box, b.box);
            return byBox != 0 ? byBox : compareChecks(a.check, b.check);
          }),
        ),
    ]..sort(_byRound),
    speciesList: species,
  );
}

int _byRound(NestBoxRound a, NestBoxRound b) {
  final byDate = a.date.compareTo(b.date);
  if (byDate != 0) return byDate;
  final byLogged = a.entry.createdAt.compareTo(b.entry.createdAt);
  return byLogged != 0 ? byLogged : a.entryId.compareTo(b.entryId);
}

// ---------------------------------------------------------------- the texts

/// A species' row under [NestBoxReportTexts.speciesHeaders].
List<String> nestBoxSpeciesCells(
  SpeciesSeason season,
  PropertySpeciesList species,
) => [
  switch (season.speciesKey) {
    final key? => species.info(key).name,
    null => NestBoxReportTexts.speciesNotKnown,
  },
  formatNumber(season.boxes),
  ..._nestingCells(season.nesting),
];

/// A box's row under [NestBoxReportTexts.boxHeaders]. A box nobody checked
/// has its name, its species and 0 checks.
List<String> nestBoxCells(BoxSeason season, PropertySpeciesList species) => [
  season.box.name,
  switch (season.box.targetKey) {
    final key? => species.info(key).name,
    null => '',
  },
  formatNumber(season.checks.length),
  {for (final key in season.speciesKeys) species.info(key).name}.join(', '),
  if (season.isChecked)
    ..._nestingCells(season.nesting)
  else
    for (final _ in NestBoxReportTexts._nesting) '',
];

/// Nests, eggs, young, fledged and failed; a number nobody counted is empty.
List<String> _nestingCells(NestingFigures nesting) {
  String counted(int? n) => n == null ? '' : formatNumber(n);
  return [
    counted(nesting.attempts.length),
    counted(nesting.eggs),
    counted(nesting.young),
    if (nesting.fledgedYoung case final n?)
      'about ${formatNumber(n)}'
    else
      nesting.fledged > 0 ? 'Yes' : '',
    counted(nesting.failed),
  ];
}

/// A round's boxes, a line each with its notes: "Box 7: Eastern bluebird ·
/// 4 eggs · Repaired". Empty ones with nothing done or noted share the last
/// line: "Empty: Box 1, Box 3".
List<({String text, String? notes})> nestBoxRoundLines(
  NestBoxRound round,
  PropertySpeciesList species,
) {
  final empty = <String>[];
  final lines = <({String text, String? notes})>[];
  for (final check in round.checks) {
    final finding = check.finding;
    final notes = finding.notes?.trim() ?? '';
    if (finding.isEmpty && finding.actions.isEmpty && notes.isEmpty) {
      empty.add(check.boxName);
      continue;
    }
    lines.add((
      text: [
        '${check.boxName}: ${boxFindingText(finding, species)}',
        for (final action in finding.actions) boxActionLabel(action),
      ].join(' · '),
      notes: notes.isEmpty ? null : notes,
    ));
  }
  return [
    ...lines,
    if (empty.isNotEmpty)
      (
        text: '${boxStatusLabel(BoxStatuses.empty)}: ${empty.join(', ')}',
        notes: null,
      ),
  ];
}
