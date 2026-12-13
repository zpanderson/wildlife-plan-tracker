// S07-4: a database with the census write path (CensusService over
// EntryService, the five census repositories, FeatureService), and the
// entries, routes and rows its tests start from.
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart'
    show PreparedDocument;
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_species_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../core/data/data_test_helpers.dart';

/// White-tailed deer's bucks and does, feral hogs (S07-2's keys).
const bucks = (speciesKey: 'white_tailed_deer', classKey: 'adultMale');
const does = (speciesKey: 'white_tailed_deer', classKey: 'adultFemale');
const fawns = (speciesKey: 'white_tailed_deer', classKey: 'young');
const hogs = (speciesKey: 'feral_hog', classKey: 'unidentified');

/// A spotlight count's survey, started at 9:10 PM.
const spotlight = SurveyFields(
  method: CensusMethods.spotlight,
  startMinute: 21 * 60 + 10,
  temperatureF: 78,
  windMph: 6,
  windDirection: 'S',
  cloudCoverPct: 20,
);

/// A deer's harvest record.
const buck = HarvestFields(
  speciesKey: 'white_tailed_deer',
  sex: HarvestSexes.male,
  ageYears: 3.5,
  weightLb: 142,
  measurements: {
    HarvestMeasureKeys.pointsLeft: 5,
    HarvestMeasureKeys.insideSpreadIn: 16.25,
  },
);

/// A prepared receipt for [propertyId].
PreparedDocument receipt(String propertyId) => PreparedDocument(
  id: newId(),
  propertyId: propertyId,
  kind: DocumentKind.receipt,
  fileName: 'Tags.pdf',
  mimeType: 'application/pdf',
  sizeBytes: 120000,
  contentHash: 'e' * 64,
);

/// [TestData] with the census write path, on Sep 1, 2026 at noon UTC, on
/// [db] (an in-memory database by default).
class CensusData {
  CensusData([AppDatabase? db]) : data = TestData(db) {
    data.stamps.now = DateTime.utc(2026, 9, 1, 12);
  }

  final TestData data;
  AppDatabase get db => data.db;
  TestStamps get stamps => data.stamps;

  late final features = MapFeatureRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final links = EntryFeatureRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final entryService = EntryService(
    db: db,
    entries: data.entries,
    entryFeatures: links,
    documents: data.documents,
  );
  late final census = CensusService(db: db, entryService: entryService);
  late final featureService = FeatureService(
    db: db,
    features: features,
    photos: entryService.photos,
  );
  late final species = PropertySpeciesRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final recorder = ChangeRecorder(db);

  /// Moves the clock on by a second, so the next write has its own time.
  void tick() => stamps.advance(const Duration(seconds: 1));

  Future<String> property([String name = 'Home Ranch']) async =>
      (await data.property(name)).id;

  /// An unplanned census entry's fields on [date] (Aug 12, 2026).
  EntryFields countEntry(
    String propertyId, {
    DateTime? date,
    Activity activity = Activity.census,
    double? amount,
    String? performedBy = 'Ana',
    String? notes,
  }) => EntryFields(
    propertyId: propertyId,
    activity: activity,
    startDate: date ?? DateTime.utc(2026, 8, 12),
    description: 'Spotlight count',
    amount: amount,
    unit: amount == null ? null : PracticeUnit.each,
    performedBy: performedBy,
    notes: notes,
  );

  /// A line feature (a road) of [propertyId].
  Future<String> route(String propertyId, [String name = 'North Loop']) async =>
      (await features.add(
        propertyId,
        MapFeatureFields(
          type: MapFeatureType.road,
          geometry: toGeoJson(
            LineGeometry([
              GeoPoint(30.00, -98.00),
              GeoPoint(30.02, -98.00),
              GeoPoint(30.02, -97.97),
            ]),
          ),
          name: name,
        ),
      )).id;

  /// A point feature (a feeder) of [propertyId].
  Future<String> feeder(String propertyId, [String name = 'Feeder 4']) async =>
      (await features.add(
        propertyId,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98.67))),
          name: name,
          activity: Activity.supplementalFood,
        ),
      )).id;

  /// Every line of survey [surveyId], deleted or not, oldest first.
  Future<List<CensusCount>> allLines(String surveyId) =>
      (db.select(db.censusCounts)
            ..where((c) => c.surveyId.equals(surveyId))
            ..orderBy([(c) => OrderingTerm.asc(c.createdAt)]))
          .get();

  /// Survey [id]'s row as stored, deleted or not.
  Future<CensusSurvey> surveyRow(String id) =>
      (db.select(db.censusSurveys)..where((s) => s.id.equals(id))).getSingle();

  /// Entry [id]'s row as stored, deleted or not.
  Future<LogEntry> entryRow(String id) =>
      (db.select(db.logEntries)..where((e) => e.id.equals(id))).getSingle();

  /// A line written below the repositories, as another phone's arrives.
  Future<CensusCount> otherPhonesLine(
    String surveyId,
    CountKey key,
    int count,
  ) async {
    final survey = await surveyRow(surveyId);
    return data.writer.insert(
      db.censusCounts,
      CensusCountsCompanion(
        propertyId: Value(survey.propertyId),
        surveyId: Value(surveyId),
        speciesKey: Value(key.speciesKey),
        classKey: Value(key.classKey),
        count: Value(count),
      ),
      (at: stampTime(stamps.now), by: 'phone-2'),
    );
  }

  /// The `changes` rows of [table] (oldest first), as `field: old -> new`.
  Future<List<String>> history(String table, String rowId) async => [
    for (final c in await recorder.changesFor(table, rowId))
      '${c.field}: ${c.oldValue} -> ${c.newValue}',
  ];

  /// Rows of [table] as raw SQL sees them, deleted or not.
  Future<int> rawCount(String table, [String where = '1']) =>
      data.rawCount(table, where);

  Future<void> close() => data.close();
}
