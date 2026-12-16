/// The year's census in the report (S07-13; RPT-2 section 5, CEN-4; D37,
/// D51, D52, D60, D65; census design 6.7): the spotlight counts with
/// their routes and the herd figures, this year's and last year's; the
/// incidental observations with the ratios with daylight observations;
/// the other surveys; the harvest records with their totals; and the
/// census advice that applies to the year.
///
/// Worked out by [buildCensusSection] from the report's inputs with S07-3's
/// functions, which it calls and never copies (design 6.3): a run's route
/// (`runRouteOf`), its shape and length on its date (`mappedLengthMetersOn`,
/// D37), the measurement then in effect (`measurementInEffect`, D61), its
/// miles and acres (`runAcres`), and the figures (`herdFigures`,
/// `seasonFigures`). Nothing is stored (D51): a past year rebuilt today
/// reads that year's shapes and measurements.
library;

import '../advice.dart';
import '../census/census_advice.dart';
import '../census/census_kinds.dart';
import '../census/census_line.dart' show harvestSexLabel;
import '../census/census_records.dart';
import '../census/count_lines.dart' show SurveyTotals;
import '../census/count_runs.dart' show RunOnRoute, linkedShapes;
import '../census/figure_texts.dart' show HerdFigureTexts;
import '../census/harvest.dart'
    show ageClassLabel, harvestNumberText, weightKindLabel;
import '../census/herd_figures.dart';
import '../census/route_rules.dart';
import '../census/species.dart';
import '../formatting.dart' show formatDate, formatTimeOfDay;
import '../map/geometry.dart' show GeometryKind;
import '../map/map_views.dart' show featureHistory;
import 'report_inputs.dart';

/// The section's words (the backlog's "Texts and labels", "The report, the
/// form and the CSVs").
abstract final class CensusReportTexts {
  /// The section's title and bookmark.
  static const title = 'Census';

  /// Its parts.
  static const spotlight = 'Spotlight counts';
  static const observations = 'Incidental observations';
  static const otherSurveys = 'Other surveys';
  static const harvests = 'Harvest records';

  /// The part with the advice that applies (design 6.7's fifth part).
  static const advice = 'Advice';

  /// The runs' table: its headers around the species' class columns.
  static const date = 'Date';
  static const time = 'Time';
  static const total = 'Total';
  static const acresPerDeer = 'Acres per deer';

  /// The season's row; last year's is "2025 season".
  static const season = 'Season';
  static String seasonOf(int year) => '$year season';

  /// The observations' table.
  static const observedFrom = 'Observed from';
  static const species = 'Species';

  /// The harvest table's headers (design 6.7's columns).
  static const harvestHeaders = [
    'Date',
    'Species',
    'Number',
    'Sex',
    'Age',
    'Weight',
    'Points',
    'Spread',
    'Hunter',
  ];

  /// "Totals: 4 white-tailed deer (1 buck, 3 does); 12 mourning doves".
  static const totals = 'Totals';

  /// The end of a census entry's line in "Work by activity" (design 6.7).
  static const seeCensus = 'See Census.';

  /// A run's details under the tables.
  static const observers = 'Observers';
  static const weather = 'Weather';
  static const weatherNotes = 'Weather notes';
  static const otherSpecies = 'Other species';

  /// An advice's source, printed under it.
  static const source = 'Source';
  static const basedOn = 'Based on';
  static const recommendation = 'Recommendation';
}

/// A survey of the section with its entry: this year's have their entry
/// (its observers and notes); last year's runs are read for their figures
/// only.
final class CensusSurveyRecord {
  const CensusSurveyRecord(this.survey, {this.entry});

  final ReportSurvey survey;

  /// The survey's entry, for this year's; null for last year's.
  final ReportEntry? entry;

  /// What the survey's method makes it (a method this build doesn't know
  /// is another survey, design 6.2).
  CensusKind get kind => surveyKindOf(survey.survey.method);

  DateTime get date => survey.date;
  String get entryId => survey.entryId;
  CensusSurveyInfo get row => survey.survey;

  /// The entry's "Performed by": the observers.
  String? get observers => entry?.performedBy;
  String? get notes => entry?.notes;
}

/// A spotlight run, read with S07-3's rules: its route (rule 1), the
/// route's name, and its miles and visible acres on its date (rules 2 to
/// 5), as [run] for the figures.
final class CensusRun {
  CensusRun({
    required this.record,
    required this.route,
    Iterable<String> routeNames = const [],
    required this.acres,
  }) : routeNames = List.unmodifiable(routeNames);

  final CensusSurveyRecord record;
  final RunRoute route;

  /// The names of the lines its entry names: one for its route, several
  /// when it names several, none with no route.
  final List<String> routeNames;
  final RunAcres acres;

  /// The run as the figures read it.
  SpotlightRun get run => SpotlightRun(
    date: record.date,
    hasRoute: route is OneRoute,
    totals: record.survey.totals,
    visibleAcres: acres.visibleAcres,
    miles: acres.miles,
  );
}

/// A route's line in the section: its name, and its miles and visible
/// acres as one or more runs read them (one line for each measurement the
/// year's runs used).
final class CensusRouteLine {
  const CensusRouteLine({
    required this.featureId,
    required this.name,
    required this.acres,
  });

  final String featureId;
  final String name;
  final RunAcres acres;
}

/// A deer species' figures (D60; Q252: one species, one set of figures):
/// each of the year's runs, the season, and last year's season when last
/// year has spotlight counts (AC8).
final class CensusSpeciesFigures {
  CensusSpeciesFigures({
    required this.species,
    required Iterable<HerdFigures> runs,
    required this.season,
    this.lastYear,
  }) : runs = List.unmodifiable(runs);

  final SpeciesInfo species;

  /// Each run's own figures, in [CensusSection.runs]' order.
  final List<HerdFigures> runs;

  /// The season's: the year's runs, and the ratios with the year's
  /// observations (`seasonFigures`).
  final SeasonFigures season;

  /// Last year's spotlight figures, or null when last year has no
  /// spotlight count.
  final HerdFigures? lastYear;

  String get speciesKey => species.key;
}

/// A harvest record of the year with its entry and species.
final class CensusHarvestRecord {
  const CensusHarvestRecord({
    required this.harvest,
    required this.entry,
    required this.species,
  });

  final ReportHarvest harvest;
  final ReportEntry entry;
  final SpeciesInfo species;

  HarvestInfo get row => harvest.harvest;
  DateTime get date => harvest.date;

  /// The entry's "Performed by": the hunter.
  String? get hunter => entry.performedBy;
}

/// One species' harvest, added up: the numbers harvested, and of them the
/// males and females recorded.
final class CensusHarvestTotal {
  const CensusHarvestTotal({
    required this.species,
    required this.quantity,
    required this.males,
    required this.females,
  });

  final SpeciesInfo species;
  final int quantity;
  final int males;
  final int females;
}

/// The year's census (S07-13 AC2): present in the report when the year
/// has a live survey or harvest record.
final class CensusSection {
  CensusSection({
    required this.year,
    required this.catalog,
    required Map<String, PropertySpeciesChoice> custom,
    required Iterable<CensusRun> runs,
    required Iterable<CensusRun> lastYearRuns,
    required Iterable<CensusRouteLine> routes,
    required Iterable<CensusSpeciesFigures> deer,
    required Iterable<CensusSurveyRecord> observations,
    required Iterable<SpeciesInfo> daylightSpecies,
    required Iterable<CensusSurveyRecord> otherSurveys,
    required Iterable<CensusHarvestRecord> harvests,
    required Iterable<CensusHarvestTotal> harvestTotals,
    required Iterable<Advice> advice,
    required Map<String, ReportReference> references,
  }) : custom = Map.unmodifiable(custom),
       runs = List.unmodifiable(runs),
       lastYearRuns = List.unmodifiable(lastYearRuns),
       routes = List.unmodifiable(routes),
       deer = List.unmodifiable(deer),
       observations = List.unmodifiable(observations),
       daylightSpecies = List.unmodifiable(daylightSpecies),
       otherSurveys = List.unmodifiable(otherSurveys),
       harvests = List.unmodifiable(harvests),
       harvestTotals = List.unmodifiable(harvestTotals),
       advice = List.unmodifiable(advice),
       references = Map.unmodifiable(references);

  final int year;

  /// The species file the names come from, and the property's own species
  /// by key.
  final SpeciesCatalog catalog;
  final Map<String, PropertySpeciesChoice> custom;

  /// The year's spotlight counts, by date, then when logged, then id.
  final List<CensusRun> runs;

  /// Last year's, in the same order (AC8).
  final List<CensusRun> lastYearRuns;

  /// The routes of the year's runs, by name, each with a line for each
  /// measurement its runs read.
  final List<CensusRouteLine> routes;

  /// The deer species of the year's runs (each counted, most first; or the
  /// main species when none was), each with its figures.
  final List<CensusSpeciesFigures> deer;

  /// The year's incidental observations, by date.
  final List<CensusSurveyRecord> observations;

  /// The deer species whose ratios with daylight observations are shown
  /// (the year has observations): [deer]'s, then any other deer species
  /// the observations counted.
  final List<SpeciesInfo> daylightSpecies;

  /// The year's other surveys (a custom survey, or a method this build
  /// doesn't know), by date.
  final List<CensusSurveyRecord> otherSurveys;

  /// The year's harvest records, by date.
  final List<CensusHarvestRecord> harvests;

  /// The harvest by species, most first.
  final List<CensusHarvestTotal> harvestTotals;

  /// The census advice that applies to the year (AC9; design 6.6), each
  /// with its source; none stops a build (D55).
  final List<Advice> advice;

  /// The sources the advice cites, by reference id.
  final Map<String, ReportReference> references;

  /// The year's season miles (TPWD's 15 miles).
  double? get seasonMiles => seasonMilesOf(runs);

  /// Last year's season miles.
  double? get lastYearMiles => seasonMilesOf(lastYearRuns);

  /// [speciesKey] as the file and the property's rows name it.
  SpeciesInfo speciesOf(String speciesKey) =>
      resolveSpecies(speciesKey, catalog, custom: custom);

  /// [speciesKey]'s season figures for the year (`seasonFigures` over the
  /// runs and observations of both years): what S07-12's season block
  /// shows for the same rows (AC5).
  SeasonFigures seasonOf(String speciesKey) => seasonFigures(
    runs: [
      for (final run in [...runs, ...lastYearRuns]) run.run,
    ],
    observations: [
      for (final observation in observations)
        IncidentalObservation(
          date: observation.date,
          totals: observation.survey.totals,
        ),
    ],
    speciesKey: speciesKey,
    year: year,
  );

  /// The entries of the year's census records: their lines in "Work by
  /// activity" end "See Census." (AC7).
  Set<String> get entryIds => {
    for (final run in runs) run.record.entryId,
    for (final record in [...observations, ...otherSurveys]) record.entryId,
    for (final record in harvests) record.harvest.entryId,
  };
}

/// [runs]' miles added up (`seasonMiles`).
double? seasonMilesOf(Iterable<CensusRun> runs) =>
    seasonMiles([for (final run in runs) run.run]);

/// A species file with only the `other` group, for a report built when
/// the species file couldn't be loaded: every catalog key then reads as
/// "Unknown species" and no group has herd figures.
final _noSpeciesFile = SpeciesCatalog(
  version: 0,
  updated: DateTime.utc(1970),
  sourceName: '',
  sourceUrl: '',
  retrievedOn: DateTime.utc(1970),
  classLabels: const [],
  groups: const [
    SpeciesGroup(key: SpeciesGroups.other, name: 'Other', labels: 'count'),
  ],
  species: const [],
);

/// The census section of [inputs]' [year] (S07-13 AC2), or null when the
/// year has no live survey and no live harvest record (D52). [entries] are
/// the year's live entries by id: a record whose entry isn't among them is
/// left out.
CensusSection? buildCensusSection(
  ReportInputs inputs, {
  required int year,
  required Map<String, ReportEntry> entries,
}) {
  final yearSurveys = [
    for (final survey in inputs.surveys)
      if (!survey.survey.isDeleted &&
          censusYearOf(survey.date) == year &&
          entries.containsKey(survey.entryId))
        CensusSurveyRecord(survey, entry: entries[survey.entryId]),
  ]..sort(_bySurvey);
  final yearHarvests = [
    for (final harvest in inputs.harvests)
      if (!harvest.harvest.isDeleted &&
          censusYearOf(harvest.date) == year &&
          entries.containsKey(harvest.entryId))
        harvest,
  ];
  if (yearSurveys.isEmpty && yearHarvests.isEmpty) return null;

  final catalog = inputs.species ?? _noSpeciesFile;
  final custom = {for (final row in inputs.propertySpecies) row.key: row};
  SpeciesInfo speciesOf(String key) =>
      resolveSpecies(key, catalog, custom: custom);
  bool isDeer(String key) => speciesOf(key).group?.herdFigures ?? false;

  // The runs, read with S07-3's rules (design 6.3, rules 1 to 5).
  final features = {
    for (final feature in inputs.features) feature.info.id: feature.info,
  };
  final measurements = inputs.measurements;
  CensusRun runOf(CensusSurveyRecord record) {
    final kinds = {
      for (final id in record.survey.featureIds)
        if (features[id] case final feature?) id: feature.kind,
    };
    final route = runRouteOf(linkedShapes(record.survey.featureIds, kinds));
    final names = [
      for (final id in record.survey.featureIds)
        if (kinds[id] == GeometryKind.line) features[id]!.name,
    ];
    final acres = switch (route) {
      OneRoute(:final featureId) => runAcres(
        measurementInEffect(measurements[featureId] ?? const [], record.date),
        mappedLengthMeters: mappedLengthMetersOn(
          featureHistory(features[featureId]!),
          record.date,
        ),
      ),
      _ => const RunAcres(),
    };
    return CensusRun(
      record: record,
      route: route,
      routeNames: names,
      acres: acres,
    );
  }

  final runs = [
    for (final record in yearSurveys)
      if (record.kind == CensusKind.count) runOf(record),
  ];
  final lastYearRuns = [
    for (final record in [
      for (final survey in inputs.surveys)
        if (!survey.survey.isDeleted &&
            censusYearOf(survey.date) == year - 1 &&
            surveyKindOf(survey.survey.method) == CensusKind.count)
          CensusSurveyRecord(survey),
    ]..sort(_bySurvey))
      runOf(record),
  ];
  final observations = [
    for (final record in yearSurveys)
      if (record.kind == CensusKind.observation) record,
  ];
  final otherSurveys = [
    for (final record in yearSurveys)
      if (record.kind == CensusKind.otherSurvey) record,
  ];

  // The routes: one line for each measurement the year's runs read.
  final routeLines = <String, CensusRouteLine>{};
  for (final run in runs) {
    if (run.route case OneRoute(:final featureId)) {
      final key = '$featureId ${run.acres.measurement?.id}';
      routeLines.putIfAbsent(
        key,
        () => CensusRouteLine(
          featureId: featureId,
          name: features[featureId]!.name,
          acres: run.acres,
        ),
      );
    }
  }
  final routes = routeLines.values.toList()
    ..sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (byName != 0) return byName;
      final byId = a.featureId.compareTo(b.featureId);
      if (byId != 0) return byId;
      final am = a.acres.measurement;
      final bm = b.acres.measurement;
      if (am == null || bm == null) return am == null ? -1 : 1;
      return compareMeasurements(am, bm);
    });

  // The figures (D60), for each deer species counted, or the main species.
  final allRuns = [
    for (final run in [...runs, ...lastYearRuns]) run.run,
  ];
  final allObservations = [
    for (final record in observations)
      IncidentalObservation(date: record.date, totals: record.survey.totals),
  ];
  final counted = <String, int>{};
  for (final run in runs) {
    final totals = run.record.survey.totals;
    for (final key in totals.speciesKeys) {
      final total = totals.speciesTotal(key);
      if (total > 0 && isDeer(key)) {
        counted[key] = (counted[key] ?? 0) + total;
      }
    }
  }
  final main = mainSpeciesKey(catalog, inputs.propertySpecies);
  final deerKeys = runs.isEmpty
      ? const <String>[]
      : counted.isEmpty
      ? [?main]
      : _mostFirst(counted, speciesOf);
  SeasonFigures seasonOf(String key) => seasonFigures(
    runs: allRuns,
    observations: allObservations,
    speciesKey: key,
    year: year,
  );
  final deer = [
    for (final key in deerKeys)
      CensusSpeciesFigures(
        species: speciesOf(key),
        runs: [
          for (final run in runs) herdFigures([run.run], key),
        ],
        season: seasonOf(key),
        lastYear: lastYearRuns.isEmpty
            ? null
            : seasonFigures(
                runs: allRuns,
                speciesKey: key,
                year: year - 1,
              ).spotlight,
      ),
  ];
  final observedDeer = <String, int>{};
  for (final record in observations) {
    final totals = record.survey.totals;
    for (final key in totals.speciesKeys) {
      final total = totals.speciesTotal(key);
      if (total > 0 && isDeer(key) && !deerKeys.contains(key)) {
        observedDeer[key] = (observedDeer[key] ?? 0) + total;
      }
    }
  }
  final daylightSpecies = observations.isEmpty
      ? const <SpeciesInfo>[]
      : [
          for (final key in [
            ...deerKeys,
            ..._mostFirst(observedDeer, speciesOf),
          ])
            speciesOf(key),
        ];

  // The harvest records, by date, and their totals.
  final harvests = [
    for (final harvest in yearHarvests)
      CensusHarvestRecord(
        harvest: harvest,
        entry: entries[harvest.entryId]!,
        species: speciesOf(harvest.harvest.speciesKey),
      ),
  ]..sort(_byHarvest);
  final byKey = <String, ({int quantity, int males, int females})>{};
  for (final record in harvests) {
    final row = record.row;
    final now = byKey[row.speciesKey] ?? (quantity: 0, males: 0, females: 0);
    byKey[row.speciesKey] = (
      quantity: now.quantity + row.quantity,
      males: now.males + (row.sex == HarvestSexes.male ? row.quantity : 0),
      females:
          now.females + (row.sex == HarvestSexes.female ? row.quantity : 0),
    );
  }
  final harvestTotals = [
    for (final key in _mostFirst({
      for (final MapEntry(:key, :value) in byKey.entries) key: value.quantity,
    }, speciesOf))
      CensusHarvestTotal(
        species: speciesOf(key),
        quantity: byKey[key]!.quantity,
        males: byKey[key]!.males,
        females: byKey[key]!.females,
      ),
  ];

  return CensusSection(
    year: year,
    catalog: catalog,
    custom: custom,
    runs: runs,
    lastYearRuns: lastYearRuns,
    routes: routes,
    deer: deer,
    observations: observations,
    daylightSpecies: daylightSpecies,
    otherSurveys: otherSurveys,
    harvests: harvests,
    harvestTotals: harvestTotals,
    advice: _advice(
      runs: runs,
      deer: deer,
      observations: observations,
      harvests: harvests,
      isDeer: isDeer,
    ),
    references: inputs.references,
  );
}

/// The census advice that applies to the year (AC9; design 6.6), in the
/// table's order: the counts' minimum, two counts of one route on one
/// date, the deer identified for the ratios, the methods for deer, and the
/// deer harvested without their data. TPWD's note on small acreages is
/// beside each acres per deer figure, not here.
List<Advice> _advice({
  required List<CensusRun> runs,
  required List<CensusSpeciesFigures> deer,
  required List<CensusSurveyRecord> observations,
  required List<CensusHarvestRecord> harvests,
  required bool Function(String key) isDeer,
}) {
  final onRoutes = <RunOnRoute>[
    for (final run in runs)
      (entryId: run.record.entryId, date: run.record.date, route: run.route),
  ];
  final sameRoute = <Advice>[];
  final seen = <String>{};
  for (final run in runs) {
    if (run.route case OneRoute(:final featureId)) {
      final day = run.record.date;
      if (!seen.add('$featureId ${day.year}-${day.month}-${day.day}')) {
        continue;
      }
      if (sameRouteSameDateAdvice(
            entryId: run.record.entryId,
            routeId: featureId,
            routeName: run.routeNames.single,
            date: day,
            others: onRoutes,
          )
          case final advice?) {
        sameRoute.add(advice);
      }
    }
  }
  var deerWithoutData = 0;
  for (final record in harvests) {
    final row = record.row;
    if (harvestDataAdvice(
          group: record.species.group,
          sex: row.sex,
          ageYears: row.ageYears,
          weightLb: row.weightLb,
          measures: row.measurements.numbers,
        ) !=
        null) {
      deerWithoutData += row.quantity;
    }
  }
  return [
    ?seasonCountsAdvice(runs: runs.length, miles: seasonMilesOf(runs)),
    ...sameRoute,
    for (final figures in deer)
      ?identifiedDeerAdvice(
        counted: figures.species.counted,
        identified: figures.season.spotlight.ratios.identified,
      ),
    ?deerMethodsAdvice(
      spotlight: runs.isNotEmpty,
      observations: observations.any(
        (record) => record.survey.totals.speciesKeys.any(
          (key) => isDeer(key) && record.survey.totals.speciesTotal(key) > 0,
        ),
      ),
      harvest: harvests.any((record) => isDeer(record.row.speciesKey)),
    ),
    ?harvestDataCountAdvice(deerWithoutData),
  ];
}

/// [counts]' keys, most first, then by name, then by key.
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

/// By date, then when the entry was logged, then the entry's id.
int _bySurvey(CensusSurveyRecord a, CensusSurveyRecord b) {
  final byDate = a.date.compareTo(b.date);
  if (byDate != 0) return byDate;
  final aLogged = a.entry?.createdAt ?? a.row.stamps.createdAt;
  final bLogged = b.entry?.createdAt ?? b.row.stamps.createdAt;
  final byLogged = aLogged.compareTo(bLogged);
  return byLogged != 0 ? byLogged : a.entryId.compareTo(b.entryId);
}

int _byHarvest(CensusHarvestRecord a, CensusHarvestRecord b) {
  final byDate = a.date.compareTo(b.date);
  if (byDate != 0) return byDate;
  final byLogged = a.entry.createdAt.compareTo(b.entry.createdAt);
  return byLogged != 0
      ? byLogged
      : a.harvest.entryId.compareTo(b.harvest.entryId);
}

// ---------------------------------------------------------------- the texts

/// The class columns of [species]' tables: its label set's classes, in the
/// set's order; none for a species with one class (a plain count) or an
/// unknown one, whose total says it all.
List<ClassLabel> censusClassColumns(SpeciesInfo species) {
  final classes = species.labels?.classes ?? const <ClassLabel>[];
  return classes.length < 2 ? const [] : classes;
}

/// [text] with its first letter capitalized: "Bucks".
String capitalizedFirst(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

/// A run's time in its table: "9:42 PM to 11:52 PM" (after midnight, "10:40
/// PM to 12:50 AM", O78); "9:42 PM" with only a start; "to 11:52 PM" with
/// only an end; empty with neither.
String runTimeText(int? startMinute, int? endMinute) =>
    switch ((startMinute, endMinute)) {
      (final start?, final end?) =>
        '${formatTimeOfDay(start)} to ${formatTimeOfDay(end)}',
      (final start?, null) => formatTimeOfDay(start),
      (null, final end?) => 'to ${formatTimeOfDay(end)}',
      _ => '',
    };

/// A run's line under the tables: "Aug 12, 2026 · North Loop"; "No route"
/// with none; with several, their names ("North Loop, Creek Road").
String runLineText(CensusRun run) => [
  formatDate(run.record.date),
  run.routeNames.isEmpty ? HerdFigureTexts.noRoute : run.routeNames.join(', '),
].join(' · ');

/// A harvest record's row (design 6.7's columns): date, species, number,
/// sex ("Buck", "Doe", "Male"), age ("3.5 years", else its age class),
/// weight ("142 lb, field dressed"), points ("4 left, 4 right"), inside
/// spread ("16.25 in"), hunter. A part not recorded is empty; a word this
/// build doesn't know is left out of the table (the record keeps it).
List<String> harvestRowCells(CensusHarvestRecord record) {
  final row = record.row;
  final measures = row.measurements;
  final left = measures[HarvestMeasureKeys.pointsLeft];
  final right = measures[HarvestMeasureKeys.pointsRight];
  final spread = measures[HarvestMeasureKeys.insideSpreadIn];
  return [
    formatDate(record.date),
    record.species.name,
    '${row.quantity}',
    harvestSexLabel(record.species, row.sex) ?? '',
    switch ((row.ageYears, row.knownAgeClass)) {
      (final years?, _) =>
        '${harvestNumberText(years, 1)} ${years == 1 ? 'year' : 'years'}',
      (null, final word?) => ageClassLabel(word),
      _ => '',
    },
    [
      if (row.weightLb case final pounds?) '${harvestNumberText(pounds, 1)} lb',
      if (row.knownWeightKind case final word? when row.weightLb != null)
        weightKindLabel(word).toLowerCase(),
    ].join(', '),
    [
      if (left != null) '${harvestNumberText(left, 0)} left',
      if (right != null) '${harvestNumberText(right, 0)} right',
    ].join(', '),
    spread == null ? '' : '${harvestNumberText(spread, 3)} in',
    record.hunter?.trim() ?? '',
  ];
}

/// "4 white-tailed deer (1 buck, 3 does)", "12 mourning doves": a
/// species' harvest with the sexes recorded, in its labels' words (else
/// "male" and "female").
String harvestTotalText(CensusHarvestTotal total) {
  final species = total.species;
  String counted(String classKey, String word, int count) =>
      species.labels?.labelFor(classKey)?.counted(count) ??
      '$count $word${count == 1 ? '' : 's'}';
  final sexes = [
    if (total.males > 0)
      counted(CensusClassKeys.adultMale, 'male', total.males),
    if (total.females > 0)
      counted(CensusClassKeys.adultFemale, 'female', total.females),
  ];
  final all = species.counted(total.quantity);
  return sexes.isEmpty ? all : '$all (${sexes.join(', ')})';
}

/// "Totals: 4 white-tailed deer (1 buck, 3 does); 12 mourning doves".
String harvestTotalsText(Iterable<CensusHarvestTotal> totals) =>
    '${CensusReportTexts.totals}: '
    '${[for (final total in totals) harvestTotalText(total)].join('; ')}';

/// "Other species: 2 feral hogs; 1 coyote": the species of [totals] that
/// have no table of their own ([shown]), most first; null with none.
String? otherSpeciesText(
  SurveyTotals totals,
  Set<String> shown,
  SpeciesInfo Function(String key) speciesOf,
) {
  final counts = {
    for (final key in totals.speciesKeys)
      if (!shown.contains(key) && totals.speciesTotal(key) > 0)
        key: totals.speciesTotal(key),
  };
  if (counts.isEmpty) return null;
  return '${CensusReportTexts.otherSpecies}: '
      '${[for (final key in _mostFirst(counts, speciesOf)) speciesOf(key).counted(counts[key]!)].join('; ')}';
}

/// An advice's source line: "Source: <title>" (sourced) or "Based on:
/// <title>" (a Recommendation with a source), then the address; null for
/// a note, or a reference [references] doesn't have.
String? adviceSourceText(
  Advice advice,
  Map<String, ReportReference> references,
) {
  final prefix = switch (advice.kind) {
    AdviceKind.sourced => CensusReportTexts.source,
    AdviceKind.recommendation => CensusReportTexts.basedOn,
    AdviceKind.note => null,
  };
  if (prefix == null) return null;
  final (title, url) = switch ((advice.link, advice.referenceId)) {
    (final link?, _) => (link.title, link.url),
    (null, final id?) => (references[id]?.title, references[id]?.url),
    _ => (null, null),
  };
  if (title == null) return null;
  return '$prefix: $title${url == null ? '' : ' ($url)'}';
}

/// An advice's text as the report prints it: a Recommendation starts
/// "Recommendation: ".
String adviceText(Advice advice) => advice.kind == AdviceKind.recommendation
    ? '${CensusReportTexts.recommendation}: ${advice.text}'
    : advice.text;
