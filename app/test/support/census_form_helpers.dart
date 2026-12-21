// S07-7: census in "Log work" and on the entry screens. A plan with census
// practices, the app pumped with a map of census parts (the built one, or a
// test's), and finders and steps for the row, the Other survey part, the
// counts table and the census rows as stored.
import 'dart:async';

import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_survey_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart'
    show stampTime;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/features/log/census/census_parts.dart';
import 'package:wildlife_plan_tracker/features/log/census/other_survey_part.dart';

import 'test_app.dart';

/// White-tailed deer's classes and a feral hog's, as the table stores them.
const deerBucks = (speciesKey: 'white_tailed_deer', classKey: 'adultMale');
const deerDoes = (speciesKey: 'white_tailed_deer', classKey: 'adultFemale');
const deerFawns = (speciesKey: 'white_tailed_deer', classKey: 'young');
const deerUnknown = (speciesKey: 'white_tailed_deer', classKey: 'unidentified');
const hogsUnknown = (speciesKey: 'feral_hog', classKey: 'unidentified');

/// A test-only map of parts (S07-7 AC2): "Spotlight counts" opens the
/// Other survey part.
final Map<CensusKind, CensusPartMaker> spotlightOpensOtherSurvey = {
  CensusKind.count: OtherSurveyPart.new,
  CensusKind.otherSurvey: OtherSurveyPart.new,
};

/// A test-only map with the Other survey part alone (S07-7 AC1, AC4): the
/// count is a kind not built. Until S07-8 this was the built map; S07-8
/// (2026-12-14) built the count, so the tests of a kind not built give
/// this map.
final Map<CensusKind, CensusPartMaker> otherSurveyOnly = {
  CensusKind.otherSurvey: OtherSurveyPart.new,
};

/// A census practice: [description] under Census, in [unit], from the
/// catalog entry [catalogKey] (null: typed by hand), with [window].
PracticeFields censusPractice(
  String description, {
  String? catalogKey,
  PracticeUnit unit = PracticeUnit.each,
  double? target,
  TimingWindow? window,
}) => PracticeFields(
  activity: Activity.census,
  description: description,
  unit: unit,
  targetAmount: target,
  catalogKey: catalogKey,
  window: window,
);

/// The census plan's practices, in order:
/// 0. Spotlight counts (`spotlight_counts`, 3 each)
/// 1. Camera survey (Census, typed by hand: no catalog key)
/// 2. Brush management (Habitat control, 60 acres)
List<PracticeFields> censusPractices() => [
  censusPractice('Spotlight counts', catalogKey: 'spotlight_counts', target: 3),
  censusPractice('Camera survey'),
  PracticeFields(
    activity: Activity.habitatControl,
    description: 'Brush management',
    unit: PracticeUnit.acres,
    targetAmount: 60,
  ),
];

/// "Home Ranch", current, with a plan of [practices] (default
/// [censusPractices]) from [startYear], at [now] (default Nov 28, 2026).
Future<(TestApp, Property, List<PlannedPractice>)> censusApp({
  List<PracticeFields>? practices,
  int startYear = 2026,
  int? endYear,
  DateTime? now,
}) async {
  final app = TestApp(now: now);
  final property = await app.addProperty('Home Ranch');
  await app.setLastProperty(property.id);
  final (_, added) = await app.addPlan(
    property.id,
    startYear: startYear,
    endYear: endYear,
    practices: practices ?? censusPractices(),
  );
  return (app, property, added);
}

/// The app's overrides with [parts] as the census parts, when given.
List<Override> censusOverrides(
  TestApp app, {
  Map<CensusKind, CensusPartMaker>? parts,
}) => [
  ...app.overrides,
  if (parts != null) censusPartsProvider.overrideWithValue(parts),
];

/// Pumps the whole app with [parts] as the census parts, and settles.
Future<void> pumpCensusApp(
  WidgetTester tester,
  TestApp app, {
  Map<CensusKind, CensusPartMaker>? parts,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: censusOverrides(app, parts: parts),
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The census write path over [app]'s database, as the app's.
CensusService censusServiceOf(TestApp app) => CensusService(
  db: app.db,
  entryService: EntryService(
    db: app.db,
    entries: app.entries,
    entryFeatures: EntryFeatureRepository(
      app.db,
      clock: app.clock,
      currentUserId: () async => 'local:test-user',
    ),
    documents: app.documents,
  ),
);

/// Logs another survey named [name] on [date] with [counts], under
/// [practice] (unplanned census work without one), through the census
/// write path. The clock moves on a second first.
Future<CensusRecord> logOtherSurvey(
  TestApp app,
  String propertyId, {
  PlannedPractice? practice,
  required DateTime date,
  String name = 'Stand count',
  Map<CountKey, int> counts = const {},
  double? amount,
  String? performedBy,
  String? description,
}) {
  app.now = app.now.add(const Duration(seconds: 1));
  return censusServiceOf(app).add(
    EntryFields(
      propertyId: propertyId,
      practiceKey: practice?.practiceKey,
      activity: Activity.census,
      startDate: date,
      amount: amount,
      unit: amount == null ? null : (practice?.unit ?? PracticeUnit.each),
      description: practice == null ? (description ?? 'Census survey') : null,
      performedBy: performedBy,
    ),
    SurveyFields(method: CensusMethods.custom, methodName: name),
    counts: counts,
  );
}

/// A survey of [method] for entry [entryId], written below the
/// repositories (another build's method, say).
Future<void> seedSurvey(
  TestApp app,
  String entryId, {
  required String method,
  String? name,
}) async {
  final entry = await (app.db.select(
    app.db.logEntries,
  )..where((e) => e.id.equals(entryId))).getSingle();
  await app.writer.insert(
    app.db.censusSurveys,
    CensusSurveysCompanion(
      id: Value(censusSurveyId(entryId)),
      propertyId: Value(entry.propertyId),
      logEntryId: Value(entryId),
      method: Value(method),
      methodName: Value(name),
    ),
    (at: stampTime(app.now), by: 'phone-2'),
  );
}

// ---------------------------------------------------------------------------
// Finders and steps

/// The row "Add counts or a harvest record".
Finder get censusRow => find.byKey(const ValueKey('census-add-row'));

/// The choice the row opens.
Finder get kindChoice => find.byKey(const ValueKey('census-kind-choice'));

/// The choice's option for [kind].
Finder kindOption(CensusKind kind) =>
    find.byKey(ValueKey('census-kind-${kind.name}'));

/// The Other survey part.
Finder get otherSurveyPart =>
    find.byKey(const ValueKey('census-part-otherSurvey'));

/// "Survey name".
Finder get surveyNameField => find.byKey(const ValueKey('survey-name'));

/// The counts table's cell of [key].
Finder countCell(CountKey key) =>
    find.byKey(ValueKey('count-cell-${key.speciesKey}-${key.classKey}'));

/// The text field inside [cell].
Finder textIn(Finder cell) =>
    find.descendant(of: cell, matching: find.byType(EditableText));

/// "More details".
Finder get moreDetails => find.byKey(const ValueKey('census-more-details'));

/// The app bar's Save.
Finder get saveButton => find.widgetWithText(FilledButton, 'Save');

/// Taps [finder], scrolled into view first, and settles.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Taps the row and picks "Other survey".
Future<void> addOtherSurvey(WidgetTester tester) async {
  await tapShown(tester, censusRow);
  await tester.tap(kindOption(CensusKind.otherSurvey));
  await tester.pumpAndSettle();
}

/// "Count another species", then [speciesKey] from the listed species.
Future<void> countSpecies(WidgetTester tester, String speciesKey) async {
  await tapShown(tester, find.byKey(const ValueKey('count-another-species')));
  await tester.tap(find.byKey(ValueKey('species-pick-$speciesKey')));
  await tester.pumpAndSettle();
}

/// Types [text] into the counts table's cell of [key].
Future<void> enterCount(WidgetTester tester, CountKey key, String text) async {
  await tester.ensureVisible(countCell(key));
  await tester.pumpAndSettle();
  await tester.enterText(textIn(countCell(key)), text);
  await tester.pumpAndSettle();
}

/// Taps Save and settles.
Future<void> tapSave(WidgetTester tester) async {
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// The rows as stored

/// Entry [entryId]'s surveys, deleted or not.
Future<List<CensusSurvey>> surveysOf(TestApp app, String entryId) =>
    (app.db.select(
      app.db.censusSurveys,
    )..where((s) => s.logEntryId.equals(entryId))).get();

/// Survey [surveyId]'s live lines added up by species and class.
Future<Map<CountKey, int>> countsOf(TestApp app, String surveyId) async {
  final lines = await (app.db.select(
    app.db.censusCounts,
  )..where((c) => c.surveyId.equals(surveyId) & c.deletedAt.isNull())).get();
  final counts = <CountKey, int>{};
  for (final line in lines) {
    final key = (speciesKey: line.speciesKey, classKey: line.classKey);
    counts[key] = (counts[key] ?? 0) + line.count;
  }
  return counts;
}

/// Every live entry, oldest first.
Future<List<LogEntry>> liveEntries(TestApp app) async {
  final rows = await (app.db.select(
    app.db.logEntries,
  )..where((e) => e.deletedAt.isNull())).get();
  return rows..sort((a, b) => a.createdAt.compareTo(b.createdAt));
}

/// Waits for [future] while the test's frames run.
Future<T> settle<T>(WidgetTester tester, Future<T> future) async {
  final done = Completer<T>();
  unawaited(future.then(done.complete, onError: done.completeError));
  while (!done.isCompleted) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  return done.future;
}

/// Census surveys that count the tiles' summary queries (S07-7 AC10).
class CountingSurveyRepository extends CensusSurveyRepository {
  CountingSurveyRepository(TestApp app)
    : super(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );

  /// The entry ids of each [watchSummaries] call, in order.
  final watched = <List<String>>[];

  /// How many times [getSummaries] ran.
  var reads = 0;

  @override
  Stream<Map<String, EntryCensusSummary>> watchSummaries(
    Iterable<String> entryIds,
  ) {
    watched.add([...entryIds]);
    return super.watchSummaries(entryIds);
  }

  @override
  Future<Map<String, EntryCensusSummary>> getSummaries(
    Iterable<String> entryIds,
  ) {
    reads++;
    return super.getSummaries(entryIds);
  }
}

/// The census write path over [app]'s database with [surveys].
CensusService censusServiceWith(TestApp app, CensusSurveyRepository surveys) =>
    CensusService(
      db: app.db,
      entryService: EntryService(
        db: app.db,
        entries: app.entries,
        entryFeatures: EntryFeatureRepository(
          app.db,
          clock: app.clock,
          currentUserId: () async => 'local:test-user',
        ),
        documents: app.documents,
        surveys: surveys,
      ),
    );

/// Logs [count] observations from a feeder through [census] (default the
/// app's write path), one a day back from Nov 28, 2026 (censusApp's
/// today) and over again after 300 days, so all in 2026, each with 2 bucks,
/// 5 does and 3 fawns (S07-10 AC6). Their entry ids, newest date first.
Future<List<String>> logObservations(
  TestApp app,
  String propertyId, {
  required int count,
  CensusService? census,
}) async {
  final service = census ?? censusServiceOf(app);
  final ids = <String>[];
  for (var i = 0; i < count; i++) {
    app.now = app.now.add(const Duration(seconds: 1));
    final record = await service.add(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 11, 28).subtract(Duration(days: i % 300)),
        description: 'Incidental observation',
      ),
      const SurveyFields(
        method: CensusMethods.incidental,
        observedFrom: ObservedFromWords.feeder,
      ),
      counts: const {deerBucks: 2, deerDoes: 5, deerFawns: 3},
    );
    ids.add(record.entry.id);
  }
  return ids;
}

/// An observation's tile line from [logObservations].
const observationTileLine = '10 white-tailed deer: 2 bucks, 5 does, 3 fawns';
