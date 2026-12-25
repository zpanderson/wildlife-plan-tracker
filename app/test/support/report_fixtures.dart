// The year's report built from plain inputs, for S06-6's tests of the form
// worked out and the advice (core/domain/report/form_values.dart,
// fill_rules.dart, report_advice.dart): one plan version from 2025, the
// bundled form, and entries, done marks, answers, owners and accounts as a
// test gives them.
//
// Imports only `lib/` and packages (T2).
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_file.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/counted_once.dart'
    show PickedPlaces;
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/place_uses.dart'
    show PlaceUses;
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart'
    show SymbolChoices;
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import 'placement_helpers.dart';

/// The bundled PWD-888, read from disk.
final FormDefinition pwd888 = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

/// The bundled questions file, read from disk (S10-3).
final WorkDetails bundledWorkDetails = parseWorkDetails(
  File('assets/catalog/work_details.json').readAsStringSync(),
);

/// Today in the tests: Sep 15, 2026, a local calendar date.
final reportToday = DateTime.utc(2026, 9, 15);

/// Version 1 of the plan: active from Jan 1, 2025, ongoing.
final reportVersion = PlanVersionInfo(
  id: 'v1',
  versionNumber: 1,
  status: PlanVersionStatus.active,
  effectiveFrom: DateTime.utc(2025),
  startYear: 2025,
);

/// A plan practice [key] under [activity], picked from the catalog's
/// [catalogKey] (null: in the plan's own words).
PlannedPracticeInfo planPractice(
  String key,
  Activity activity, {
  String? catalogKey,
  String? description,
  PracticeUnit unit = PracticeUnit.acres,
  double? target,
  List<int> years = const [],
  int order = 0,
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: description ?? 'Practice $key',
  unit: unit,
  targetAmount: target,
  years: years,
  catalogKey: catalogKey,
  sortOrder: order,
);

var _minute = 0;

/// An entry [id] from [start] (to [end]) for the practice [practice], or
/// unplanned work under [activity].
ReportEntry workEntry(
  String id,
  DateTime start, {
  PlannedPracticeInfo? practice,
  Activity? activity,
  DateTime? end,
  double? amount,
  PracticeUnit? unit,
  Iterable<String> featureIds = const [],
  String? notes,
}) {
  final created = start.add(Duration(hours: 15, minutes: _minute++));
  return ReportEntry(
    info: EntryInfo(
      id: id,
      practiceKey: practice?.practiceKey,
      activity: practice?.activity ?? activity!,
      startDate: start,
      endDate: end,
      amount: amount,
      unit: amount == null ? null : unit ?? practice?.unit,
      description: practice == null ? 'Work $id' : null,
    ),
    loggedOn: start,
    createdAt: created,
    updatedAt: created,
    notes: notes,
    featureIds: featureIds,
  );
}

/// The longest answers a brush entry can have, told apart by [n]: every
/// question shown, each text its full 200 characters (S11-3).
Map<String, String> longAnswers(int n) {
  String full(String what) =>
      ('$n $what of the mix ' * 20).substring(0, 199).trimRight();
  return {
    'brush.method': '["grubber","dozer","other","chemical"]',
    'brush.other_method': full('Tractor'),
    'brush.herbicide': full('Remedy'),
    'brush.rate': full('Pints'),
    'brush.pattern': 'strips',
    'brush.strip_width': full('Wide'),
    'brush.strip_length': full('Long'),
  };
}

/// A feature [id] of [type], numbered [n], on the map from the beginning.
ReportFeature mapFeature(String id, MapFeatureType type, int n) =>
    ReportFeature(
      MapFeatureInfo(
        id: id,
        type: type,
        name: 'Feature $id',
        geometry: spot(n),
        placements: [place('$id-p', null, spot(n))],
      ),
    );

/// The year's report for [year] (2026) and [today], from these inputs:
/// [practices] in [reportVersion], or [plans] when given. [details] are the
/// entries' stored answers, by entry id and detail key, read with the
/// bundled questions file unless [withQuestions] is false.
YearReport reportOf({
  List<PlannedPracticeInfo> practices = const [],
  bool withPlan = true,
  PropertyPlans? plans,
  List<ReportEntry> entries = const [],
  List<CompletionInfo> completions = const [],
  Map<String, String?> answers = const {},
  Map<String, int> copiedFrom = const {},
  List<ReportOwner> owners = const [ReportOwner(name: 'Pat Smith')],
  List<ReportAccount> accounts = const [ReportAccount(number: 'R-0001')],
  String? county = 'Llano County',
  List<String> additionalCounties = const [],
  List<ReportFeature> features = const [],
  Map<String, PickedPlaces> pickedPlaces = const {},
  PlaceUses placeUses = PlaceUses.none,
  Map<String, String> catalogNames = const {},
  BoundaryReading boundary = const BoundaryReading.none(),
  SymbolChoices symbolChoices = SymbolChoices.none,
  List<ReportPhoto> photos = const [],
  List<ReportDocument> documents = const [],
  Map<String, Map<String, String>> details = const {},
  bool withQuestions = true,
  FormDefinition? form,
  int year = 2026,
  DateTime? today,
}) => buildYearReport(
  ReportInputs(
    year: year,
    property: ReportProperty(
      id: 'property-1',
      name: 'Home Ranch',
      county: county,
      additionalCounties: additionalCounties,
      totalAcres: 640,
    ),
    owners: owners,
    accounts: accounts,
    plans:
        plans ??
        PropertyPlans(
          versions: withPlan ? [reportVersion] : const [],
          practicesByVersion: withPlan ? {'v1': practices} : const {},
        ),
    entries: entries,
    completions: completions,
    features: features,
    pickedPlaces: pickedPlaces,
    placeUses: placeUses,
    catalogNames: catalogNames,
    boundary: boundary,
    symbolChoices: symbolChoices,
    photos: photos,
    documents: documents,
    answers: [
      for (final MapEntry(key: key, value: value) in answers.entries)
        ReportAnswerInfo(
          fieldKey: key,
          value: value,
          copiedFromYear: copiedFrom[key],
        ),
    ],
    form: form ?? pwd888,
    entryDetails: details,
    workDetails: withQuestions ? bundledWorkDetails : null,
  ),
  year: year,
  today: today ?? reportToday,
);
