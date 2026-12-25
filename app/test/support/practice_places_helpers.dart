// S15-7, S15-9: a property with places, and its plan as an import draft or
// saved, for tests of the "Places" of a practice.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'feature_helpers.dart';
import 'places_helpers.dart';

/// "Warm-season food plots", 8 acres.
PracticeFields foodPlots({
  String description = 'Warm-season food plots',
  double? target = 8,
  String? location,
}) => PracticeFields(
  activity: Activity.supplementalFood,
  description: description,
  unit: PracticeUnit.acres,
  targetAmount: target,
  location: location,
  catalogKey: 'food_plots_warm_season',
);

/// "Feeders and mineral supplements", 6 feeders.
PracticeFields feederPractice() => PracticeFields(
  activity: Activity.supplementalFood,
  description: 'Feeders and mineral supplements',
  unit: PracticeUnit.each,
  targetAmount: 6,
  catalogKey: 'feeders_and_minerals',
);

/// "Home Ranch" with a plan of [practices], and the places added to it.
class PlacesRanch {
  PlacesRanch._(this.map, this.property, this.version, this.practices);

  static Future<PlacesRanch> make(
    List<PracticeFields> practices, {
    bool saved = false,
  }) async {
    final map = FeatureTestApp();
    final property = await map.property('Home Ranch');
    final plans = map.app.plans;
    final draft = await plans.getOrCreateDraft(property.id);
    await plans.updateDraft(
      draft.id,
      PlanVersionsCompanion(
        startYear: const Value(2026),
        activities: Value([
          for (final activity in Activity.values)
            if (activity == Activity.supplementalFood ||
                practices.any((p) => p.activity == activity))
              activity,
        ]),
        importStep: const Value(4),
      ),
    );
    for (final practice in practices) {
      await plans.addPractice(draft.id, practice);
    }
    final version = saved ? await plans.activateDraft(draft.id) : draft;
    return PlacesRanch._(
      map,
      property,
      version,
      await plans.getPractices(version.id),
    );
  }

  final FeatureTestApp map;
  final Property property;

  /// The import draft, or version 1.
  final PlanVersion version;
  final List<PlannedPractice> practices;

  /// A food plot that shows 4.5 acres, or 2.0 when [small].
  Future<String> plot(String name, {bool small = false}) async =>
      (await map.add(
        property.id,
        name,
        squareArea(small ? 0.00087 : 0.00131),
      )).id;

  Future<String> feeder(String name) async =>
      (await map.feeder(property.id, name)).id;

  /// The places stored for the practice with [practiceKey].
  Future<Set<String>> placesOf(String practiceKey) async => {
    for (final row in await map.db.select(map.db.featurePractices).get())
      if (row.deletedAt == null && row.practiceKey == practiceKey)
        row.mapFeatureId,
  };

  Future<void> choose(String practiceKey, Iterable<String> ids) =>
      map.uses.setPlaces(property.id, practiceKey, ids);

  Future<List<MapFeature>> places() => map.db.select(map.db.mapFeatures).get();
  Future<List<PlanVersion>> versions() =>
      map.db.select(map.db.planVersions).get();
}

/// The "Places" row of the step's or the Plan screen's practice.
Finder placesRowOf(Finder practice) => find.descendant(
  of: practice,
  matching: find.byKey(const ValueKey('practice-places')),
);

/// The words in [row], in order.
List<String> rowTexts(WidgetTester tester, Finder row) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: row, matching: find.byType(Text)),
  ))
    text.data!,
];
