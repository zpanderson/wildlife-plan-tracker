// S05-3: the year's map. A property whose features and boundary moved,
// came and went over the years (rows written below the repositories, as
// S05-1's tests write them), the app pumped with a filter store that can
// refuse, and the finders of the year's card, the filter sheet's switch and
// the feature and boundary sheets.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart'
    show mapFeatureRepositoryProvider, mapFilterStoreProvider;
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';

import 'fake_map_surface.dart';
import 'feature_helpers.dart';
import 'test_app.dart';

/// A filter store whose saves are refused (an [Exception]) while [refuse]
/// is set, as a full disk would (S04-34 AC6).
class RefusingFilterStore extends MapFilterStore {
  RefusingFilterStore(super.settings);

  var refuse = false;

  @override
  Future<void> save(String propertyId, MapFilter filter) async {
    if (refuse) throw Exception('refused');
    await super.save(propertyId, filter);
  }
}

/// Feeder 1's places: from the beginning, and from Jun 14, 2024.
final feeder1Before = gp(30.751, -98.675);
final feeder1After = gp(30.761, -98.665);

/// Boundaries: until 2023, and from Jan 1, 2024 (today's).
final boundaryBefore = AreaGeometry([
  AreaPart([
    gp(30.70, -98.70),
    gp(30.70, -98.60),
    gp(30.80, -98.60),
    gp(30.80, -98.70),
  ]),
]);
final boundaryNow = AreaGeometry([
  AreaPart([
    gp(30.70, -98.70),
    gp(30.70, -98.65),
    gp(30.80, -98.65),
    gp(30.80, -98.70),
  ]),
]);

/// Hilltop Ranch, current, with a plan from 2023 (so "Filters" offers 2023
/// to 2026; today is Nov 28, 2026), and four feeders:
/// - Feeder 1, moved on Jun 14, 2024, with work logged in 2023;
/// - Feeder 2, taken down on Mar 1, 2024;
/// - Feeder 3, put in on May 1, 2025;
/// - Feeder 4, taken down on Apr 1, 2026 (this year).
///
/// With [boundary], the boundary changed on Jan 1, 2024: [boundaryBefore]
/// before, [boundaryNow] after (today's).
class YearRanch {
  YearRanch._(this.map, this.property, this.ids);

  final FeatureTestApp map;
  final Property property;

  /// The feeders' ids, by name.
  final Map<String, String> ids;

  String get f1 => ids['Feeder 1']!;
  String get f2 => ids['Feeder 2']!;
  String get f3 => ids['Feeder 3']!;
  String get f4 => ids['Feeder 4']!;

  static Future<YearRanch> make({bool boundary = false}) async {
    final map = FeatureTestApp();
    final property = await map.property('Hilltop Ranch');
    final (_, practices) = await map.app.addPlan(
      property.id,
      startYear: 2023,
      // S12-2: counted each time, so no places give its amount and the form
      // keeps "Location on map".
      practices: [
        practiceFields(
          'Fill feeders',
          Activity.supplementalFood,
          unit: PracticeUnit.each,
        ),
      ],
    );
    final ids = <String, String>{};
    for (final (name, at) in [
      ('Feeder 1', feeder1Before),
      ('Feeder 2', gp(30.741, -98.665)),
      ('Feeder 3', gp(30.731, -98.655)),
      ('Feeder 4', gp(30.721, -98.645)),
    ]) {
      ids[name] = (await map.feeder(property.id, name, at: at)).info.id;
    }
    await map.rawPlacement(
      'p1-moved',
      property.id,
      ids['Feeder 1']!,
      from: '2024-06-14',
      shape: toGeoJson(PointGeometry(feeder1After)),
    );
    await map.rawPlacement(
      'p2-gone',
      property.id,
      ids['Feeder 2']!,
      from: '2024-03-01',
    );
    await map.db.customStatement(
      "UPDATE map_feature_placements SET effective_from = '2025-05-01' "
      'WHERE map_feature_id = ?',
      [ids['Feeder 3']!],
    );
    await map.rawPlacement(
      'p4-gone',
      property.id,
      ids['Feeder 4']!,
      from: '2026-04-01',
    );
    final entry = await map.app.logWork(
      propertyId: property.id,
      practice: practices.first,
      date: DateTime.utc(2023, 7, 1),
    );
    await map.links.setFeatures(entry.id, [ids['Feeder 1']!]);
    if (boundary) {
      await map.rawBoundaryRow(
        'b-before',
        property.id,
        outline: toGeoJson(boundaryBefore),
      );
      await map.rawBoundaryRow(
        'b-now',
        property.id,
        from: '2024-01-01',
        outline: toGeoJson(boundaryNow),
      );
      await map.db.customStatement(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        [toGeoJson(boundaryNow), property.id],
      );
    }
    return YearRanch._(map, property, ids);
  }

  /// Saves [filter] for the ranch, as the sheet would.
  Future<void> saveFilter(MapFilter filter) =>
      MapFilterStore(map.app.settings).save(property.id, filter);

  /// The filter stored for the ranch.
  Future<MapFilter> storedFilter() =>
      MapFilterStore(map.app.settings).load(property.id);

  /// Pumps the app with [store] as the filter store and [features] as the
  /// feature repository, and opens the Map tab.
  Future<void> open(
    WidgetTester tester, {
    MapFilterStore? store,
    MapFeatureRepository? features,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...map.app.overrides,
          ...mapOverrides(
            tiles: map.tiles,
            surface: map.surface,
            location: map.location,
          ),
          if (store != null) mapFilterStoreProvider.overrideWithValue(store),
          if (features != null)
            mapFeatureRepositoryProvider.overrideWithValue(features),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openMapTab(tester);
  }

  /// The ids the map draws.
  Set<String> get drawn => map.surface.scene.featureIds.toSet();

  /// Where the map draws point [id], or null.
  GeoPoint? pointOf(String id) {
    for (final point in map.surface.scene.points) {
      if (point.featureId == id) return point.point;
    }
    return null;
  }

  /// The boundary's outline the map draws, or null.
  List<GeoPoint>? get boundaryDrawn {
    final List<SceneArea> boundary = map.surface.scene.boundary;
    return boundary.isEmpty ? null : boundary.first.parts.first.outer;
  }
}

Finder get yearCard => find.byKey(const ValueKey('map-year-card'));
Finder get yearCardShowToday =>
    find.byKey(const ValueKey('map-year-card-show-today'));
Finder get yearCardClear => find.byKey(const ValueKey('map-year-card-clear'));
Finder get filterBar => find.byKey(const ValueKey('map-filter-bar'));

/// "Layers", which holds the filters (S09-1, M4).
Finder get filtersButton => find.byKey(const ValueKey('map-layers'));
Finder get filtersSheet => find.byType(MapFiltersSheet);
Finder yearChip(int? year) =>
    find.byKey(ValueKey('filter-year-${year ?? 'any'}'));
Finder get onlyWithWorkSwitch =>
    find.byKey(const ValueKey('filter-only-with-work'));

/// The switch of "Only features with work logged" (S05-3 AC2).
Switch switchShown(WidgetTester tester) => tester.widget<Switch>(
  find.descendant(of: onlyWithWorkSwitch, matching: find.byType(Switch)),
);

Finder get featureSheet => find.byType(FeatureSheet);
Finder inFeatureSheet(Finder finder) =>
    find.descendant(of: featureSheet, matching: finder);

/// The feature sheet's button [label].
Finder featureSheetButton(String label) => inFeatureSheet(
  find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);
Finder get placeLineFinder =>
    find.byKey(const ValueKey('feature-sheet-place-line'));

Finder get boundarySheet => find.byType(BoundarySheet);
Finder inBoundarySheet(Finder finder) =>
    find.descendant(of: boundarySheet, matching: finder);

/// Whether [button] (a `ButtonStyleButton`) can be tapped.
bool enabled(WidgetTester tester, Finder button) =>
    tester.widget<ButtonStyleButton>(button).enabled;

Future<void> openFiltersSheet(WidgetTester tester) async {
  await tester.tap(filtersButton);
  await tester.pumpAndSettle();
}

/// Taps [target] in the filter sheet, scrolled into view.
Future<void> tapInSheet(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> closeFiltersSheet(WidgetTester tester) async {
  Navigator.of(tester.element(filtersSheet)).pop();
  await tester.pumpAndSettle();
}

/// Closes the feature sheet.
Future<void> closeFeatureSheet(WidgetTester tester) async {
  Navigator.of(tester.element(featureSheet)).pop();
  await tester.pumpAndSettle();
}
