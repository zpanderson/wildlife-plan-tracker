/// The year's census in the report (S07-13; RPT-2 section 5, CEN-4; D37,
/// D51, D52, D60, D65; census design 6.7): the spotlight counts with
/// their routes and the herd figures, this year's and last year's; the
/// incidental observations with the ratios with daylight observations;
/// the other surveys; the harvest records with their totals; and the
/// census advice that applies to the year.
///
/// Worked out by [buildCensusSection] from the report's inputs through the
/// same path as a count's Entry screen (S07-12; AC5): each count is read
/// by `seasonRunOf` (S07-3's rules 1 to 5: its route, its shape and length
/// on its date, D37, the measurement then in effect, D61, its miles and
/// acres) and the season by `censusSeason` (S07-3's `seasonFigures` and
/// `herdFigures`, and the season's advice). Nothing is worked out again
/// here, and nothing is stored (D51): a past year rebuilt today reads that
/// year's shapes and measurements.
library;

import '../advice.dart';
import '../census/census_advice.dart';
import '../census/census_kinds.dart';
import '../census/census_line.dart' show harvestSexLabel;
import '../census/census_records.dart';
import '../census/census_season.dart';
import '../census/count_lines.dart' show SurveyTotals;
import '../census/count_runs.dart' show LoggedRun;
import '../census/harvest.dart'
    show
        HarvestLineKind,
        ageClassLabel,
        harvestNumberText,
        harvestRecordLineParts,
        weightKindLabel;
import '../census/herd_figures.dart';
import '../census/herd_texts.dart' show HerdTexts;
import '../census/route_rules.dart';
import '../census/species.dart';
import '../census/species_list.dart';
import '../formatting.dart' show formatDate, formatTimeOfDay;
import '../map/feature_details.dart' show NamedFeature, featureNameWithState;
import '../map/geometry.dart' show GeometryKind;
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

/// A spotlight count of the section: its survey and entry, and the count
/// as `seasonRunOf` reads it (S07-12; S07-3's rules 1 to 5): its route,
/// the route's name, and its miles and visible acres on its date.
final class CensusRun {
  CensusRun({
    required this.record,
    required this.season,
    Iterable<String> routeNames = const [],
  }) : routeNames = List.unmodifiable(routeNames);

  final CensusSurveyRecord record;

  /// The names of the lines its entry names, in the order linked, a
  /// deleted one as "North Loop (deleted)": one for its route, several
  /// when it names several (which give no single route, rule 1), none with
  /// no route. The report's line names them all (S07-13 AC3; D07-6).
  final List<String> routeNames;

  /// The count as the season reads it (the Entry screen's, AC5).
  final SeasonRun season;

  /// Its route (rule 1).
  RunRoute get route => season.route;

  /// Its one route's name ("North Loop", "North Loop (deleted)"); null
  /// without one route.
  String? get routeName => season.routeName;

  /// Its miles, visible acres and the measurement they come from.
  RunAcres get acres => season.acres;

  /// The run as the figures read it.
  SpotlightRun get run => season.run;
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

/// A deer species' table (D60; Q252: one species, one set of figures):
/// each of the year's runs, and the season's figures as `censusSeason`
/// gives them (the year's, with daylight observations, and last year's,
/// AC8).
final class CensusSpeciesFigures {
  CensusSpeciesFigures({
    required this.seasonSpecies,
    required Iterable<HerdFigures> runs,
  }) : runs = List.unmodifiable(runs);

  /// The species' season, as the Entry screen shows it (AC5).
  final SeasonSpecies seasonSpecies;

  /// Each run's own figures, in [CensusSection.runs]' order.
  final List<HerdFigures> runs;

  SpeciesInfo get species => seasonSpecies.species;
  String get speciesKey => species.key;

  /// The season's: the year's runs, and the ratios with the year's
  /// observations.
  SeasonFigures get season => seasonSpecies.figures;

  /// Last year's spotlight figures, or null when last year has no
  /// spotlight count.
  HerdFigures? get lastYear => seasonSpecies.lastYear;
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
    required this.speciesList,
    required this.season,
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
  }) : runs = List.unmodifiable(runs),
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

  /// The species file with the property's rows, which names the species.
  final PropertySpeciesList speciesList;

  /// The year's season as `censusSeason` works it out: what a count's
  /// Entry screen shows for the same rows (S07-12; AC5).
  final CensusSeason season;

  /// The species file the names come from, and the property's own species
  /// by key.
  SpeciesCatalog get catalog => speciesList.catalog;
  Map<String, PropertySpeciesChoice> get custom => speciesList.rows;

  /// The year's spotlight counts in the season's order (by date, then
  /// entry id).
  final List<CensusRun> runs;

  /// Last year's, in the same order (AC8).
  final List<CensusRun> lastYearRuns;

  /// The routes of the year's runs, by name, each with a line for each
  /// measurement its runs read.
  final List<CensusRouteLine> routes;

  /// The season's deer species (each counted, most first; or the main
  /// species when none was), each with its runs' figures.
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

  /// The census advice that applies to the year (AC9; design 6.6): the
  /// season's ([CensusSeason.advice]), then the deer harvested without
  /// their data; none stops a build (D55).
  final List<Advice> advice;

  /// The sources the advice cites, by reference id.
  final Map<String, ReportReference> references;

  /// The year's season miles (TPWD's 15 miles).
  double? get seasonMiles => season.miles;

  /// Last year's season miles.
  double? get lastYearMiles => seasonMilesOf(lastYearRuns);

  /// [speciesKey] as the file and the property's rows name it.
  SpeciesInfo speciesOf(String speciesKey) => speciesList.info(speciesKey);

  /// [speciesKey]'s season figures for the year: the season's for one of
  /// its deer species ([CensusSeason.species]); for another,
  /// `seasonFigures` over the same runs and observations (a deer species
  /// only the observations counted).
  SeasonFigures seasonOf(String speciesKey) {
    for (final species in season.species) {
      if (species.species.key == speciesKey) return species.figures;
    }
    return seasonFigures(
      runs: [for (final run in runs) run.run],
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
  }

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

/// The species file with the property's rows, as the report names species;
/// without the file, each reads as "Unknown species".
PropertySpeciesList reportSpeciesList(ReportInputs inputs) =>
    PropertySpeciesList.of(
      inputs.species ?? _noSpeciesFile,
      inputs.propertySpecies,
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

  final speciesList = reportSpeciesList(inputs);
  SpeciesInfo speciesOf(String key) => speciesList.info(key);
  bool isDeer(String key) => speciesOf(key).group?.herdFigures ?? false;

  // The counts of the year and the year before, read as the Entry screen
  // reads them (`seasonRunOf`, S07-12): the property's features, deleted
  // ones included, and the routes' live measurements.
  final features = <String, NamedFeature>{
    for (final feature in inputs.features)
      feature.info.id: (info: feature.info, deleted: feature.deleted),
  };
  CensusRun runOf(CensusSurveyRecord record) => CensusRun(
    record: record,
    routeNames: [
      for (final id in record.survey.featureIds)
        if (features[id] case final feature?
            when feature.info.kind == GeometryKind.line)
          featureNameWithState(feature.info.name, deleted: feature.deleted),
    ],
    season: seasonRunOf(
      LoggedRun(
        entryId: record.entryId,
        date: record.date,
        createdAt: record.row.stamps.createdAt,
        observers: record.observers,
        featureIds: {...record.survey.featureIds},
      ),
      totals: record.survey.totals,
      features: features,
      measurements: inputs.measurements,
    ),
  );
  final yearRuns = {
    for (final record in yearSurveys)
      if (record.kind == CensusKind.count) record.entryId: runOf(record),
  };
  final lastYearRuns = [
    for (final survey in inputs.surveys)
      if (!survey.survey.isDeleted &&
          censusYearOf(survey.date) == year - 1 &&
          surveyKindOf(survey.survey.method) == CensusKind.count)
        runOf(CensusSurveyRecord(survey)),
  ]..sort(_byRun);
  final observations = [
    for (final record in yearSurveys)
      if (record.kind == CensusKind.observation) record,
  ];
  final otherSurveys = [
    for (final record in yearSurveys)
      if (record.kind == CensusKind.otherSurvey) record,
  ];

  // The season, as the Entry screen works it out (AC5).
  final season = censusSeason(
    year: year,
    runs: [
      for (final run in [...yearRuns.values, ...lastYearRuns]) run.season,
    ],
    observations: [
      for (final record in observations)
        IncidentalObservation(date: record.date, totals: record.survey.totals),
    ],
    harvests: [
      for (final harvest in yearHarvests)
        (date: harvest.date, speciesKey: harvest.harvest.speciesKey),
    ],
    species: speciesList,
  );
  final runs = [for (final run in season.runs) yearRuns[run.entryId]!];

  // The routes: one line for each measurement the year's runs read.
  final routeLines = <String, CensusRouteLine>{};
  for (final run in runs) {
    if ((run.route, run.routeName) case (
      OneRoute(:final featureId),
      final name?,
    )) {
      routeLines.putIfAbsent(
        '$featureId ${run.acres.measurement?.id}',
        () =>
            CensusRouteLine(featureId: featureId, name: name, acres: run.acres),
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

  // Each deer species' table: the season's figures, and each run's own.
  final deer = [
    for (final species in season.species)
      CensusSpeciesFigures(
        seasonSpecies: species,
        runs: [
          for (final run in runs) herdFigures([run.run], species.species.key),
        ],
      ),
  ];
  final shownKeys = {for (final species in season.species) species.species.key};
  final observedDeer = <String, int>{};
  for (final record in observations) {
    final totals = record.survey.totals;
    for (final key in totals.speciesKeys) {
      final total = totals.speciesTotal(key);
      if (total > 0 && isDeer(key) && !shownKeys.contains(key)) {
        observedDeer[key] = (observedDeer[key] ?? 0) + total;
      }
    }
  }
  final daylightSpecies = observations.isEmpty
      ? const <SpeciesInfo>[]
      : [
          for (final species in season.species) species.species,
          for (final key in _mostFirst(observedDeer, speciesOf)) speciesOf(key),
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
  final harvestTotals = harvestTotalsOf(harvests, speciesOf);

  // The deer harvested without their data (S07-11's rule, counted).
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

  return CensusSection(
    year: year,
    speciesList: speciesList,
    season: season,
    runs: runs,
    lastYearRuns: lastYearRuns,
    routes: routes,
    deer: deer,
    observations: observations,
    daylightSpecies: daylightSpecies,
    otherSurveys: otherSurveys,
    harvests: harvests,
    harvestTotals: harvestTotals,
    advice: [...season.advice, ?harvestDataCountAdvice(deerWithoutData)],
    references: inputs.references,
  );
}

/// [harvests] by species (S07-13 AC3; S07-14's `censusSummary`): the
/// numbers harvested and of them the males and females recorded, most
/// first, then by name.
List<CensusHarvestTotal> harvestTotalsOf(
  Iterable<CensusHarvestRecord> harvests,
  SpeciesInfo Function(String key) speciesOf,
) {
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
  return [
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

/// The season's order (`censusSeason`): by date, then entry id.
int _byRun(CensusRun a, CensusRun b) {
  final byDate = a.record.date.compareTo(b.record.date);
  return byDate != 0 ? byDate : a.record.entryId.compareTo(b.record.entryId);
}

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

/// A run's line under the tables (S07-13 AC3, the analyst's reading 2):
/// "Aug 12, 2026 · North Loop" (a route since deleted, "North Loop
/// (deleted)"); "No route" with none; with several, their names in the
/// order linked: "North Loop, Creek Road" (D07-6). The Entry screen's herd
/// figures say "No route" for several (S07-12's reading 1); this line
/// names what the count names.
String runLineText(CensusRun run) => [
  formatDate(run.record.date),
  run.routeNames.isEmpty ? HerdTexts.noRoute : run.routeNames.join(', '),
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

/// What a harvest record holds that its table row doesn't (S07-28; D16,
/// D53), as one block under the row, before the record's notes: the
/// Entry screen's lines (`harvestRecordLineParts`, S07-11 AC8), in its
/// order, joined with " · ": the main beams, the base circumferences and
/// the gross score ("Main beam left: 18.5 in"); "Lactating: Yes"; the
/// measures this build doesn't know or can't read, as stored
/// ("beard_length_in: 10.5"); and the age or weight line when the row's
/// cell can't hold it all: an age class beside the years, or one this
/// build doesn't know ("Age: subadult"); a weight type with no weight, or
/// one this build doesn't know ("Weight: 142 lb, hanging"). Null when
/// there is none of these.
String? harvestOtherMeasuresText(CensusHarvestRecord record) {
  final row = record.row;
  final parts = [
    for (final line in harvestRecordLineParts(row, record.species))
      if (switch (line.kind) {
        HarvestLineKind.age =>
          row.ageClass != null &&
              (row.ageYears != null || row.knownAgeClass == null),
        HarvestLineKind.weight =>
          row.weightKind != null &&
              (row.weightLb == null || row.knownWeightKind == null),
        HarvestLineKind.measure =>
          line.key != HarvestMeasureKeys.insideSpreadIn,
        HarvestLineKind.lactating || HarvestLineKind.asStored => true,
        HarvestLineKind.species ||
        HarvestLineKind.points ||
        HarvestLineKind.quantity => false,
      })
        line.text,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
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
