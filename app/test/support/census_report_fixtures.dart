// S07-13: the year's report with census records, from plain inputs: the
// bundled species file and references, census entries with their surveys
// and harvest records, spotlight routes with their shapes and
// measurements, and the report built from them (report_fixtures.dart's
// plan and form).
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/references.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart'
    show SymbolChoices;
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import 'placement_helpers.dart' show place;
import 'report_fixtures.dart';

/// The bundled species file (S07-2), read from disk.
final SpeciesCatalog bundledSpecies = parseSpeciesCatalog(
  File('assets/catalog/species.json').readAsStringSync(),
);

/// The bundled references (S07-3 AC17), as the report reads them.
final Map<String, ReportReference> bundledReportReferences = {
  for (final reference in parseReferences(
    File('assets/catalog/references.json').readAsStringSync(),
  ).references)
    reference.id: ReportReference(title: reference.title, url: reference.url),
};

/// White-tailed deer and feral hogs (the file's keys).
const whitetail = 'white_tailed_deer';
const muleDeer = 'mule_deer';
const feralHog = 'feral_hog';
const coyote = 'coyote';
const mourningDove = 'mourning_dove';

/// A count of white-tailed deer by class: bucks, does, fawns, unidentified.
Map<(String, String), int> deer(
  int bucks,
  int does,
  int fawns, [
  int unidentified = 0,
  String species = whitetail,
]) => {
  (species, CensusClassKeys.adultMale): bucks,
  (species, CensusClassKeys.adultFemale): does,
  (species, CensusClassKeys.young): fawns,
  (species, CensusClassKeys.unidentified): unidentified,
};

var _order = 0;

CensusRowStamps _stamps(String id, DateTime date, {DateTime? updatedAt}) {
  final at = date.add(Duration(hours: 22, seconds: _order++));
  return CensusRowStamps(
    id: id,
    createdAt: at,
    createdBy: 'local:test-user',
    updatedAt: updatedAt ?? at,
    updatedBy: 'local:test-user',
  );
}

/// A census entry [id] on [date], with [observers] and [notes]: under
/// [practice] when given, else unplanned.
ReportEntry censusEntry(
  String id,
  DateTime date, {
  String? observers,
  String? notes,
  Iterable<String> featureIds = const [],
  PlannedPracticeInfo? practice,
  DateTime? updatedAt,
}) {
  final created = date.add(Duration(hours: 23, seconds: _order++));
  return ReportEntry(
    info: EntryInfo(
      id: id,
      practiceKey: practice?.practiceKey,
      activity: Activity.census,
      startDate: date,
      description: practice == null ? 'Census $id' : null,
    ),
    loggedOn: date,
    createdAt: created,
    updatedAt: updatedAt ?? created,
    performedBy: observers,
    notes: notes,
    featureIds: featureIds,
  );
}

/// Entry [entryId]'s survey on [date] of [method] with [counts] by species
/// and class, linked to [featureIds].
ReportSurvey surveyOf(
  String entryId,
  DateTime date, {
  String method = CensusMethods.spotlight,
  Map<(String, String), int> counts = const {},
  Iterable<String> featureIds = const [],
  int? startMinute,
  int? endMinute,
  String? methodName,
  String? observedFrom,
  int? temperatureF,
  int? windMph,
  String? windDirection,
  int? cloudCoverPct,
  String? weatherNotes,
  DateTime? linesChangedAt,
  DateTime? updatedAt,
}) => ReportSurvey(
  linesChangedAt: linesChangedAt,
  survey: CensusSurveyInfo(
    stamps: _stamps('$entryId-survey', date, updatedAt: updatedAt),
    propertyId: 'property-1',
    logEntryId: entryId,
    method: method,
    methodName: methodName,
    startMinute: startMinute,
    endMinute: endMinute,
    observedFrom: observedFrom,
    temperatureF: temperatureF,
    windMph: windMph,
    windDirection: windDirection,
    cloudCoverPct: cloudCoverPct,
    weatherNotes: weatherNotes,
  ),
  date: date,
  featureIds: featureIds,
  totals: countTotals([
    for (final ((species, classKey), count) in [
      for (final e in counts.entries) (e.key, e.value),
    ])
      if (count > 0)
        CountLine(
          id: '$entryId-$species-$classKey',
          speciesKey: species,
          classKey: classKey,
          count: count,
        ),
  ]),
);

/// Entry [entryId]'s harvest record on [date]. [measuresJson], when given,
/// is the stored `measurements` text in place of [measures] (QA S07-28,
/// round 8: a value that isn't a number).
ReportHarvest harvestOf(
  String entryId,
  DateTime date, {
  String speciesKey = whitetail,
  int quantity = 1,
  String? sex,
  double? ageYears,
  String? ageClass,
  double? weightLb,
  String? weightKind,
  bool? lactating,
  Map<String, num> measures = const {},
  DateTime? updatedAt,
  String? measuresJson,
}) => ReportHarvest(
  harvest: HarvestInfo(
    stamps: _stamps('$entryId-harvest', date, updatedAt: updatedAt),
    propertyId: 'property-1',
    logEntryId: entryId,
    speciesKey: speciesKey,
    quantity: quantity,
    sex: sex,
    ageYears: ageYears,
    ageClass: ageClass,
    weightLb: weightLb,
    weightKind: weightKind,
    lactating: lactating,
    measurements: HarvestMeasurements.read(
      measuresJson ??
          '{${[for (final e in measures.entries) '"${e.key}": ${e.value}'].join(', ')}}',
    ),
  ),
  date: date,
);

/// A north-south line of [n] hundredths of a degree, numbered [shape] (a
/// different longitude for each number).
LineGeometry lineOf(int n, {int shape = 0}) => LineGeometry([
  GeoPoint(30.0, -98.5 - shape / 100),
  GeoPoint(30.0 + n / 100, -98.5 - shape / 100),
]);

/// A road [id] named [name], on the map from the beginning as [first] and
/// from each date of [changes] as its line.
ReportFeature routeFeature(
  String id, {
  String name = 'North Loop',
  LineGeometry? first,
  List<(DateTime, LineGeometry)> changes = const [],
  bool deleted = false,
}) {
  final shape = first ?? lineOf(10);
  return ReportFeature(
    MapFeatureInfo(
      id: id,
      type: MapFeatureType.road,
      name: name,
      geometry: changes.isEmpty ? shape : changes.last.$2,
      placements: [
        place('$id-p0', null, shape),
        for (final (i, (from, line)) in changes.indexed)
          place('$id-p${i + 1}', from, line, order: i + 1),
      ],
    ),
    deleted: deleted,
  );
}

/// A measurement [id] of a route: from [from] (null: the beginning), with
/// [acres] entered or [readings], and [miles] driven.
VisibilityMeasurement measurementOf(
  String id, {
  String? from,
  double? acres,
  String? readings,
  double? miles,
  int order = 0,
}) => VisibilityMeasurement(
  id: id,
  effectiveFrom: from,
  visibleAcres: acres,
  readingsText: readings,
  routeMiles: miles,
  createdAt: DateTime.utc(2020, 1, 1, 0, order),
);

/// The year's report for [year] (2026) built on [today] (Sep 15, 2026)
/// from these census inputs, with report_fixtures.dart's plan and form.
YearReport censusReportOf({
  List<ReportEntry> entries = const [],
  List<ReportSurvey> surveys = const [],
  List<ReportHarvest> harvests = const [],
  List<ReportFeature> features = const [],
  Map<String, List<VisibilityMeasurement>> measurements = const {},
  List<PropertySpeciesChoice> propertySpecies = const [],
  List<PlannedPracticeInfo> practices = const [],
  List<ReportPhoto> photos = const [],
  SpeciesCatalog? species,
  bool noSpeciesFile = false,
  int year = 2026,
  DateTime? today,
  List<BoxCheck> boxChecks = const [],
  Map<String, String?> boxTargets = const {},
  Map<String, Map<String, String>> details = const {},
  Map<String, String?> answers = const {},
  Map<String, int> copiedFrom = const {},
  FormDefinition? form,
}) => buildYearReport(
  censusInputsOf(
    boxChecks: boxChecks,
    boxTargets: boxTargets,
    details: details,
    answers: answers,
    copiedFrom: copiedFrom,
    form: form,
    entries: entries,
    surveys: surveys,
    harvests: harvests,
    features: features,
    measurements: measurements,
    propertySpecies: propertySpecies,
    practices: practices,
    photos: photos,
    species: noSpeciesFile ? null : species ?? bundledSpecies,
    year: year,
  ),
  year: year,
  today: today ?? reportToday,
);

/// [censusReportOf]'s inputs.
ReportInputs censusInputsOf({
  List<ReportEntry> entries = const [],
  List<ReportSurvey> surveys = const [],
  List<ReportHarvest> harvests = const [],
  List<ReportFeature> features = const [],
  Map<String, List<VisibilityMeasurement>> measurements = const {},
  List<PropertySpeciesChoice> propertySpecies = const [],
  List<PlannedPracticeInfo> practices = const [],
  List<ReportPhoto> photos = const [],
  SpeciesCatalog? species,
  int year = 2026,
  List<BoxCheck> boxChecks = const [],
  Map<String, String?> boxTargets = const {},
  Map<String, Map<String, String>> details = const {},
  Map<String, String?> answers = const {},
  Map<String, int> copiedFrom = const {},
  FormDefinition? form,
}) => ReportInputs(
  symbolChoices: SymbolChoices.none,
  year: year,
  property: const ReportProperty(id: 'property-1', name: 'Home Ranch'),
  owners: const [ReportOwner(name: 'Pat Smith')],
  plans: PropertyPlans(
    versions: [reportVersion],
    practicesByVersion: {'v1': practices},
  ),
  entries: entries,
  features: features,
  photos: photos,
  form: form ?? pwd888,
  answers: [
    for (final MapEntry(:key, :value) in answers.entries)
      ReportAnswerInfo(
        fieldKey: key,
        value: value,
        copiedFromYear: copiedFrom[key],
      ),
  ],
  surveys: surveys,
  harvests: harvests,
  measurements: measurements,
  species: species,
  propertySpecies: propertySpecies,
  references: bundledReportReferences,
  boxChecks: boxChecks,
  boxTargets: boxTargets,
  entryDetails: details,
  workDetails: details.isEmpty ? null : bundledWorkDetails,
);
