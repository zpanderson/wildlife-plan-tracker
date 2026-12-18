// S07-11: harvest records. "Home Ranch" with a plan of harvest practices, a
// stand, a feeder and a food plot on its map, the app pumped with the map's
// fakes and a fake camera, harvest records logged through the census write
// path, and finders for the harvest's part of the Log work form.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import 'census_form_helpers.dart';
import 'feature_helpers.dart';
import 'photo_widget_helpers.dart';
import 'test_app.dart';
import 'test_dates.dart';

/// The harvest plan's practices, in order:
/// 0. Harvest records (`harvest_records`, 10 head, Nov–Jan)
/// 1. Camera survey (Census, typed by hand: no catalog key)
/// 2. Dove harvest (`harvest_records`, in hours: neither head nor each)
List<PracticeFields> harvestPractices() => [
  censusPractice(
    'Harvest records',
    catalogKey: 'harvest_records',
    unit: PracticeUnit.head,
    target: 10,
    window: TimingWindow(11, 1),
  ),
  censusPractice('Camera survey'),
  censusPractice(
    'Dove harvest',
    catalogKey: 'harvest_records',
    unit: PracticeUnit.hours,
  ),
];

/// "Home Ranch", current, on a clock at 3 PM local time on Nov 28, 2026
/// (today is Nov 28 in every zone; `test_dates.dart`) unless [now] is
/// given, with a plan of [harvestPractices] from 2026 and, on its map, the
/// stand "Stand 3", the feeder "North feeder" and the food plot "South
/// plot", each under the plan's "Harvest records".
class HarvestRanch {
  HarvestRanch._(this.photos);

  final PhotoTestApp photos;
  late final Property property;
  late final List<PlannedPractice> practices;
  late final StoredMapFeature stand;
  late final StoredMapFeature feeder;
  late final StoredMapFeature foodPlot;

  FeatureTestApp get map => photos.map;
  TestApp get app => photos.app;
  AppDatabase get db => photos.db;

  /// "Harvest records".
  PlannedPractice get harvest => practices[0];

  static Future<HarvestRanch> make({
    DateTime? now,
    List<PracticeFields>? practices,
  }) async {
    final ranch = HarvestRanch._(
      PhotoTestApp(now: now ?? localMoment(2026, 11, 28)),
    );
    ranch.property = await ranch.map.property('Home Ranch');
    final (_, added) = await ranch.app.addPlan(
      ranch.property.id,
      practices: practices ?? harvestPractices(),
    );
    ranch.practices = added;
    Future<StoredMapFeature> place(
      String name,
      Geometry geometry,
      MapFeatureType type,
    ) => ranch.map.add(
      ranch.property.id,
      name,
      geometry,
      type: type,
      activity: Activity.census,
      practiceKey: added[0].practiceKey,
    );
    ranch.stand = await place(
      'Stand 3',
      PointGeometry(gp(30.01, -98.01)),
      MapFeatureType.blindOrStand,
    );
    ranch.feeder = await place(
      'North feeder',
      PointGeometry(gp(30.02, -98.02)),
      MapFeatureType.feeder,
    );
    ranch.foodPlot = await place(
      'South plot',
      AreaGeometry.ring([
        gp(30.00, -98.00),
        gp(30.00, -98.01),
        gp(30.01, -98.01),
        gp(30.00, -98.00),
      ]),
      MapFeatureType.foodPlot,
    );
    return ranch;
  }

  /// Pumps the whole app with the map's fakes and the fake camera.
  Future<void> pump(WidgetTester tester) => photos.pump(tester);

  /// Logs a harvest record of [fields] on [date] (default Nov 14, 2026)
  /// under [practice] (default "Harvest records"; unplanned with
  /// [unplanned]) through the census write path, the hunter [hunter]. The
  /// clock moves on a second first.
  Future<CensusRecord> logHarvest(
    HarvestFields fields, {
    DateTime? date,
    PlannedPractice? practice,
    bool unplanned = false,
    String? hunter,
    double? amount,
    Iterable<String> featureIds = const [],
  }) {
    app.now = app.now.add(const Duration(seconds: 1));
    final planned = unplanned ? null : (practice ?? harvest);
    return censusServiceOf(app).add(
      EntryFields(
        propertyId: property.id,
        practiceKey: planned?.practiceKey,
        activity: Activity.census,
        startDate: date ?? DateTime.utc(2026, 11, 14),
        amount: amount,
        unit: amount == null ? null : (planned?.unit ?? PracticeUnit.head),
        description: planned == null ? 'Harvest record' : null,
        performedBy: hunter,
      ),
      fields,
      featureIds: featureIds,
    );
  }

  /// Entry [entryId]'s harvest records, deleted or not.
  Future<List<HarvestRecord>> recordsOf(String entryId) => (db.select(
    db.harvestRecords,
  )..where((h) => h.logEntryId.equals(entryId))).get();

  /// Entry [entryId]'s one harvest record.
  Future<HarvestRecord> recordOf(String entryId) async =>
      (await recordsOf(entryId)).single;
}

// ---------------------------------------------------------------------------
// Finders and steps

/// The harvest's part (its "Species" and sex chips).
Finder get harvestPart => find.byKey(const ValueKey('census-part-harvest'));

/// "Species".
Finder get speciesField => find.byKey(const ValueKey('harvest-species'));

/// The text "Species" shows.
String speciesText(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey('harvest-species-name')))
    .data!;

/// The sex chip of [sex] (`male` or `female`).
Finder sexChip(String sex) => find.byKey(ValueKey('harvest-sex-$sex'));

/// The label of the sex chip of [sex].
String sexChipLabel(WidgetTester tester, String sex) =>
    (tester.widget<ChoiceChip>(sexChip(sex)).label as Text).data!;

/// "Take photo".
Finder get takePhotoButton => find.byKey(const ValueKey('harvest-take-photo'));

/// The harvest's fields under "More details".
Finder get harvestDetails => find.byKey(const ValueKey('harvest-details'));

/// The text field of a harvest field: `harvest-age`, `harvest-weight`,
/// `harvest-quantity`, or `harvest-measure-<key>`.
Finder harvestField(String key) => find.byKey(ValueKey(key));

/// The measure field of [measureKey].
Finder measureField(String measureKey) =>
    harvestField('harvest-measure-$measureKey');

/// A choice chip: `harvest-age-class-adult`, `harvest-weight-kind-live`,
/// `harvest-lactating-true`.
Finder choiceChip(String key) => find.byKey(ValueKey(key));

/// The advice on a deer without its age, weight or antler data.
Finder get harvestAdvice => find.byKey(const ValueKey('harvest-data-advice'));

/// The text of a text field found by [finder].
String fieldText(WidgetTester tester, Finder finder) => tester
    .widget<EditableText>(
      find.descendant(of: finder, matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// Opens "More details" when it is closed.
Future<void> openMoreDetails(WidgetTester tester) async {
  final fields = find.byKey(
    const ValueKey('census-more-details-fields'),
    skipOffstage: false,
  );
  final open = tester.widget<Visibility>(
    find
        .ancestor(
          of: fields,
          matching: find.byType(Visibility, skipOffstage: false),
        )
        .first,
  );
  if (open.visible) return;
  await tapShown(tester, moreDetails);
}

/// Types [text] into the field [finder], scrolled into view first.
Future<void> typeInto(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

/// The error under the text field [finder], or null.
String? fieldError(WidgetTester tester, Finder finder) => tester
    .widget<TextField>(
      find.descendant(of: finder, matching: find.byType(TextField)),
    )
    .decoration
    ?.errorText;
