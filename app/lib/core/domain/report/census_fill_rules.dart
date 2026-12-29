/// The PWD-888's census items filled from the year's records (S07-14;
/// RPT-9, D50, D65, O64; census design 6.7, "The form's part 7"; the
/// backlog's "Texts and labels"): the six fill rules `censusSpecies`,
/// `routeLength`, `routeVisibility`, `censusSummary`, `observedFrom` and
/// `harvestHas`.
///
/// Each reads "the item's records": the year's census records (the
/// report's Census section, S07-13) whose entry counts toward the item's
/// practices, the same entries `workLogged` counts. Unplanned census work
/// fills nothing by itself (O64). The figures are S07-3's functions
/// (`herdFigures`, `HerdRatios.of`, `seasonMiles`), the words the
/// section's and the Entry screen's; nothing is worked out again. Pure.
library;

import '../census/census_records.dart' show HarvestMeasureKeys;
import '../census/count_lines.dart' show SurveyTotals;
import '../census/herd_figures.dart';
import '../census/nest_box_rules.dart' show speciesInMostBoxes;
import '../census/species.dart' show FormBoxes, SpeciesInfo;
import '../census/species_list.dart' show PropertySpeciesList;
import '../census/visible_acres.dart' show visibleAcresText;
import '../formatting.dart' show formatMonthDay, formatNumber;
import 'census_section.dart';
import 'fill_rules.dart' show workDatesShown;
import 'nest_box_section.dart';

/// The census records behind one item of the form: those of the year's
/// Census and Nest boxes sections whose entry is among the item's entries.
final class CensusItemRecords {
  CensusItemRecords(
    this._census,
    Set<String> entryIds, {
    NestBoxSection? nestBoxes,
  }) : runs = [
         for (final run in _census?.runs ?? const <CensusRun>[])
           if (entryIds.contains(run.record.entryId)) run,
       ],
       observations = [
         for (final record
             in _census?.observations ?? const <CensusSurveyRecord>[])
           if (entryIds.contains(record.entryId)) record,
       ],
       otherSurveys = [
         for (final record
             in _census?.otherSurveys ?? const <CensusSurveyRecord>[])
           if (entryIds.contains(record.entryId)) record,
       ],
       harvests = [
         for (final record
             in _census?.harvests ?? const <CensusHarvestRecord>[])
           if (entryIds.contains(record.harvest.entryId)) record,
       ],
       rounds = [
         for (final round in nestBoxes?.rounds ?? const <NestBoxRound>[])
           if (entryIds.contains(round.entryId)) round,
       ],
       _boxSpecies = nestBoxes?.speciesList;

  /// No census record: the year has none.
  static final none = CensusItemRecords(null, const {});

  final CensusSection? _census;
  final PropertySpeciesList? _boxSpecies;

  /// The year's Census section; read only when [isEmpty] is false.
  CensusSection get census => _census!;

  final List<CensusRun> runs;
  final List<CensusSurveyRecord> observations;
  final List<CensusSurveyRecord> otherSurveys;
  final List<CensusHarvestRecord> harvests;

  /// The nest box rounds (S17-8; N5), by date.
  final List<NestBoxRound> rounds;

  /// Whether no count, observation, survey or harvest record is behind the
  /// item; [rounds] are apart.
  bool get isEmpty =>
      runs.isEmpty &&
      observations.isEmpty &&
      otherSurveys.isEmpty &&
      harvests.isEmpty;

  /// Every survey of the item: its counts, observations and other surveys.
  Iterable<CensusSurveyRecord> get surveys => [
    for (final run in runs) run.record,
    ...observations,
    ...otherSurveys,
  ];
}

/// [counts]' keys, most first, then by [speciesOf]'s name, then by key.
List<String> _mostFirst(
  Map<String, int> counts,
  SpeciesInfo Function(String key) speciesOf,
) => counts.keys.toList()
  ..sort((a, b) {
    final byCount = counts[b]!.compareTo(counts[a]!);
    if (byCount != 0) return byCount;
    final byName = speciesOf(a).name
        .toLowerCase()
        .compareTo(speciesOf(b).name.toLowerCase());
    return byName != 0 ? byName : a.compareTo(b);
  });

/// `censusSpecies`: the species the item's surveys counted (above 0),
/// most counted first, then those its nest box checks found, in most boxes
/// first (S17-8), by their names, each once: "White-tailed deer, Feral
/// hog". Empty with none.
String censusSpeciesText(CensusItemRecords records) {
  final counted = <String, int>{};
  for (final survey in records.surveys) {
    final totals = survey.survey.totals;
    for (final key in totals.speciesKeys) {
      final total = totals.speciesTotal(key);
      if (total > 0) counted[key] = (counted[key] ?? 0) + total;
    }
  }
  return {
    if (counted.isNotEmpty)
      for (final key in _mostFirst(counted, records.census.speciesOf))
        records.census.speciesOf(key).name,
    if (records._boxSpecies case final species?)
      for (final key in speciesInMostBoxes([
        for (final round in records.rounds)
          for (final check in round.checks) check.check,
      ], species))
        species.info(key).name,
  }.join(', ');
}

/// `detailEach`'s `with` `nestBoxChecks` (S17-8): the dates of the item's
/// nest box rounds, each once, "Nest box checks: Mar 3, Mar 17, Apr 2", with
/// "and 3 more" after [workDatesShown] as `workDates` has it. Empty with
/// none.
String nestBoxCheckDatesText(CensusItemRecords records) {
  final dates = {
    for (final round in records.rounds) formatMonthDay(round.date),
  };
  if (dates.isEmpty) return '';
  final more = dates.length - workDatesShown;
  return 'Nest box checks: ${dates.take(workDatesShown).join(', ')}'
      '${more > 0 ? ' and $more more' : ''}';
}

/// The item's routes, each with the distinct values [valueOf] gives its
/// counts: one value of one route alone ("7.70 miles"); otherwise each
/// with its route's name, routes in the order of their first count:
/// "North Loop 7.70 miles; Creek Road 4.10 miles". Empty with none.
String _byRoute(
  CensusItemRecords records,
  String? Function(CensusRun run) valueOf,
) {
  final byName = <String, List<String>>{};
  for (final run in records.runs) {
    final name = run.routeName;
    final value = valueOf(run);
    if (name == null || value == null) continue;
    final values = byName.putIfAbsent(name, () => []);
    if (!values.contains(value)) values.add(value);
  }
  if (byName.isEmpty) return '';
  if (byName.length == 1 && byName.values.single.length == 1) {
    return byName.values.single.single;
  }
  return [
    for (final MapEntry(key: name, value: values) in byName.entries)
      for (final value in values) '$name $value',
  ].join('; ');
}

/// `routeLength`: the item's counts' route miles (S07-3 rule 4: the
/// measurement's miles, else the map's line that day): "7.70 miles"; with
/// several routes, or a route measured again with other miles, each by
/// name: "North Loop 7.70 miles; Creek Road 4.10 miles".
String routeLengthText(CensusItemRecords records) => _byRoute(records, (run) {
  final miles = run.acres.miles;
  return miles == null ? null : '${twoDecimalsText(miles)} miles';
});

/// `routeVisibility`: the item's counts' visible acres (rule 5): "420.00
/// visible acres"; with several, each by name: "North Loop 420.00 visible
/// acres; Creek Road 180.00 visible acres".
String routeVisibilityText(CensusItemRecords records) =>
    _byRoute(records, (run) {
      final acres = run.acres.visibleAcres;
      return acres == null ? null : visibleAcresText(acres);
    });

/// "3 counts" ("1 count"), "14 observations", "6 records".
String _counted(int n, String one, String many) =>
    '${formatNumber(n)} ${n == 1 ? one : many}';

/// The figures' parts of a deer species ("14.00 acres per deer"; "bucks
/// to does 1 : 2.57"; "0.61 fawns per doe"), an absent figure left out.
List<String> _figureParts(HerdRatios ratios, {HerdFigures? figures}) => [
  if (figures?.acresPerDeer.text case final acres?)
    figures!.acresFromSomeRuns
        ? '$acres acres per deer (from ${figures.runsWithAcres} of '
              '${figures.runCount} counts)'
        : '$acres acres per deer',
  if (ratios.bucksToDoesText case final ratio?) 'bucks to does $ratio',
  if (ratios.fawnsPerDoe case final fawns?) '${fawns.text} fawns per doe',
];

/// A species' part: "90 white-tailed deer: 14.00 acres per deer; …", or
/// the count alone with no figure.
String _speciesPart(String counted, List<String> figures) =>
    figures.isEmpty ? counted : '$counted: ${figures.join('; ')}';

/// The deer species of [totals] (a group with herd figures) counted above
/// 0, most first.
List<String> _deerOf(Iterable<SurveyTotals> totals, CensusSection census) {
  final counted = <String, int>{};
  for (final survey in totals) {
    for (final key in survey.speciesKeys) {
      final total = survey.speciesTotal(key);
      if (total > 0 && (census.speciesOf(key).group?.herdFigures ?? false)) {
        counted[key] = (counted[key] ?? 0) + total;
      }
    }
  }
  return _mostFirst(counted, census.speciesOf);
}

/// The counts' sentence: "3 counts, 23.10 miles, 1,260.00 visible acres,
/// 90 white-tailed deer: 14.00 acres per deer; bucks to does 1 : 2.57;
/// 0.61 fawns per doe." A second deer species has a sentence of its own
/// ("12 mule deer: …."). The miles and acres are left out when no count
/// has them.
String _countsSentence(CensusItemRecords records) {
  final census = records.census;
  final runs = [for (final run in records.runs) run.run];
  final species = _deerOf([for (final run in runs) run.totals], census);
  final figures = [for (final key in species) herdFigures(runs, key)];
  final miles = seasonMiles(runs);
  // The runs' visible acres added up don't depend on the species (D60).
  final withAcres = figures.firstOrNull ?? herdFigures(runs, '');
  final head = [
    _counted(runs.length, 'count', 'counts'),
    if (miles != null) '${twoDecimalsText(miles)} miles',
    if (withAcres.runsWithAcres > 0)
      visibleAcresText(withAcres.acresPerDeer.acres),
  ];
  final parts = [
    for (final (i, key) in species.indexed)
      _speciesPart(
        census.speciesOf(key).counted(figures[i].deer),
        _figureParts(figures[i].ratios, figures: figures[i]),
      ),
  ];
  if (parts.isEmpty) return '${head.join(', ')}.';
  return [
    '${[...head, parts.first].join(', ')}.',
    for (final part in parts.skip(1)) '$part.',
  ].join(' ');
}

/// The observations' sentence: "14 observations, 96 white-tailed deer
/// identified: bucks to does 1 : 2.40; 0.58 fawns per doe." A second deer
/// species has a sentence of its own.
String _observationsSentence(CensusItemRecords records) {
  final census = records.census;
  final totals = [
    for (final record in records.observations) record.survey.totals,
  ];
  final species = _deerOf(totals, census);
  final parts = [
    for (final key in species)
      () {
        final ratios = HerdRatios.of(totals, key);
        return _speciesPart(
          '${census.speciesOf(key).counted(ratios.identified)} identified',
          _figureParts(ratios),
        );
      }(),
  ];
  final head = _counted(
    records.observations.length,
    'observation',
    'observations',
  );
  if (parts.isEmpty) return '$head.';
  return [
    '$head, ${parts.first}.',
    for (final part in parts.skip(1)) '$part.',
  ].join(' ');
}

/// The harvest's sentence: "6 records: 4 white-tailed deer (1 buck, 3
/// does), 12 mourning doves." (the section's totals' words).
String _harvestSentence(CensusItemRecords records) {
  final totals = [
    for (final total in harvestTotalsOf(
      records.harvests,
      records.census.speciesOf,
    ))
      harvestTotalText(total),
  ];
  return '${_counted(records.harvests.length, 'record', 'records')}: '
      '${totals.join(', ')}.';
}

/// `censusSummary`: the item's records summed up, a sentence for each kind
/// it has (counts, observations, harvest records, other surveys), then
/// "See Census.": "3 counts, 23.10 miles, 1,260.00 visible acres, 90
/// white-tailed deer: 14.00 acres per deer; bucks to does 1 : 2.57; 0.61
/// fawns per doe. See Census." Null with no census record behind the item:
/// the rule then gives `workSummary`'s sentence (S07-14 AC4).
String? censusSummaryText(CensusItemRecords records) {
  if (records.isEmpty) return null;
  return [
    if (records.runs.isNotEmpty) _countsSentence(records),
    if (records.observations.isNotEmpty) _observationsSentence(records),
    if (records.harvests.isNotEmpty) _harvestSentence(records),
    if (records.otherSurveys.isNotEmpty)
      '${_counted(records.otherSurveys.length, 'other survey', 'other surveys')}.',
    CensusReportTexts.seeCensus,
  ].join(' ');
}

/// `observedFrom` with [from]: whether one of the item's observations was
/// made from there (its stored `observed_from` word).
bool observedFromChecked(CensusItemRecords records, String from) =>
    records.observations.any((record) => record.row.observedFrom == from);

/// `harvestHas` with [what]: whether one of the item's harvest records
/// has it: `deer` or `gameBirds`, its species' group's form box (S07-2,
/// Q253); `age` (years or an age class), `weight`, `sex`, `antlerData`
/// (any antler measure) or `harvestDate` (every record has its date). A
/// [what] this build doesn't know checks nothing.
bool harvestHasChecked(CensusItemRecords records, String what) =>
    records.harvests.any((record) {
      final row = record.row;
      return switch (what) {
        'deer' => record.species.group?.formBox == FormBoxes.deer,
        'gameBirds' => record.species.group?.formBox == FormBoxes.gameBirds,
        'age' => row.ageYears != null || row.ageClass != null,
        'weight' => row.weightLb != null,
        'sex' => row.sex != null,
        'antlerData' => HarvestMeasureKeys.all.any(
          (key) => row.measurements[key] != null,
        ),
        'harvestDate' => true,
        _ => false,
      };
    });
