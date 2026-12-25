// S03-10: the app with the map's fakes, map features of each kind, rows
// written below the repositories (an unknown type, a shape this version
// can't read, a crossing area), and links between entries and features.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_practice_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart'
    show FeatureSheet, FeatureSheetTexts;

import 'fake_map_surface.dart';
import 'test_app.dart';

GeoPoint gp(double lat, double lng) => GeoPoint(lat, lng);

/// S03-6 AC5's rectangle: 264.3 acres.
final rectangle = AreaGeometry([
  AreaPart([
    gp(30.00, -98.00),
    gp(30.00, -97.99),
    gp(30.01, -97.99),
    gp(30.01, -98.00),
  ]),
]);

/// S03-6 AC16's route: 5,111.06 m, "3.18 miles".
final route = LineGeometry([
  gp(30.00, -98.00),
  gp(30.02, -98.00),
  gp(30.02, -97.97),
]);

/// S03-6 AC4's bow-tie, written as a stored area (its edges cross).
const bowTieGeoJson =
    '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30.01],'
    '[-98,30.01],[-97.99,30],[-98,30]]]}';

/// A shape this version can't read (D16).
const collectionGeoJson = '{"type":"GeometryCollection","geometries":[]}';

/// The app with the map's fakes, for S03-10's screens. Its maps show "+"
/// and "−" unless [zoomButtons] is false (S08-12, 2026-12-21: see
/// `TestApp.mapZoomButtons`).
class FeatureTestApp {
  FeatureTestApp({
    DateTime? now,
    bool zoomButtons = true,
    bool moreDetailsOpen = true,
  }) : app = TestApp(
         now: now,
         mapZoomButtons: zoomButtons,
         moreDetailsOpen: moreDetailsOpen,
       );

  final TestApp app;
  final tiles = FakeTileSource();
  final surface = FakeMapSurface();
  final location = FakeLocationService();

  late final features = MapFeatureRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  );
  late final links = EntryFeatureRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  );

  /// What the places are used for (S15-4).
  late final uses = FeaturePracticeRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  );

  AppDatabase get db => app.db;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          ...mapOverrides(tiles: tiles, surface: surface, location: location),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<Property> property(String name) async {
    final property = await app.addProperty(name);
    await app.setLastProperty(property.id);
    return property;
  }

  Future<StoredMapFeature> add(
    String propertyId,
    String name,
    Geometry geometry, {
    MapFeatureType? type,
    Activity? activity,
    String? practiceKey,
    String? notes,
  }) async {
    final added = await features.add(
      propertyId,
      MapFeatureFields(
        type:
            type ??
            switch (geometry.kind) {
              GeometryKind.point => MapFeatureType.feeder,
              GeometryKind.line => MapFeatureType.spotlightRoute,
              GeometryKind.area => MapFeatureType.foodPlot,
            },
        name: name,
        geometry: toGeoJson(geometry),
        activity: activity,
        notes: notes,
      ),
    );
    if (practiceKey != null) {
      await uses.setPractices(propertyId, added.id, {practiceKey});
    }
    return added;
  }

  /// The practices feature [id] is used for (S15-4).
  Future<Set<String>> usedFor(String propertyId, String id) async =>
      (await uses.getForProperty(propertyId)).practicesOf(id);

  /// A feeder point under Supplemental food.
  Future<StoredMapFeature> feeder(
    String propertyId,
    String name, {
    GeoPoint? at,
    String? practiceKey,
    String? notes,
  }) => add(
    propertyId,
    name,
    PointGeometry(at ?? gp(30.75102, -98.67541)),
    activity: Activity.supplementalFood,
    practiceKey: practiceKey,
    notes: notes,
  );

  /// A row written by SQL, as another phone or a newer version could
  /// leave it.
  Future<void> raw(
    String id,
    String propertyId, {
    required String type,
    required String geometry,
    required String name,
    String? activity,
  }) => db.customStatement(
    'INSERT INTO map_features (id, created_at, created_by, updated_at, '
    'updated_by, property_id, type, geometry, name, activity) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      id,
      '2026-03-14T10:00:00.000Z',
      'other-user',
      '2026-03-14T10:00:00.000Z',
      'other-user',
      propertyId,
      type,
      geometry,
      name,
      activity,
    ],
  );

  /// A placement of feature [featureId] written by SQL (S05-3): from [from]
  /// (`YYYY-MM-DD`; null from the beginning), holding [shape] (GeoJSON
  /// text; null for "not there"), made at [createdAt]. The derived
  /// `map_features.geometry` isn't touched.
  Future<void> rawPlacement(
    String id,
    String propertyId,
    String featureId, {
    String? from,
    String? shape,
    String createdAt = '2026-03-14T11:00:00.000Z',
  }) => db.customStatement(
    'INSERT INTO map_feature_placements (id, created_at, created_by, '
    'updated_at, updated_by, deleted_at, property_id, map_feature_id, '
    'effective_from, geometry) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
    [
      id,
      createdAt,
      'other-user',
      createdAt,
      'other-user',
      propertyId,
      featureId,
      from,
      shape,
    ],
  );

  /// A boundary row of property [propertyId] written by SQL (S05-3): from
  /// [from] (null from the beginning), holding [outline] (GeoJSON text;
  /// null for no boundary). `properties.boundary` isn't touched.
  Future<void> rawBoundaryRow(
    String id,
    String propertyId, {
    String? from,
    String? outline,
    String createdAt = '2026-03-14T11:00:00.000Z',
  }) => db.customStatement(
    'INSERT INTO property_boundaries (id, created_at, created_by, '
    'updated_at, updated_by, deleted_at, property_id, effective_from, '
    'boundary) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
    [
      id,
      createdAt,
      'other-user',
      createdAt,
      'other-user',
      propertyId,
      from,
      outline,
    ],
  );

  /// The stored row of feature [id].
  Future<MapFeature> row(String id) =>
      (db.select(db.mapFeatures)..where((f) => f.id.equals(id))).getSingle();

  /// Entry [entryId]'s live links, as feature ids.
  Future<Set<String>> linked(String entryId) async =>
      (await links.featureIdsFor(entryId)).toSet();
}

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// A feature sheet's "Remove", which is inside "Edit" since S09-2 (M2):
/// "Edit", then the form's "Remove", which closes the form and opens the
/// sheet's "Remove Feeder 4?" (S05-5).
///
/// [settle] lets the frames run between the taps; by default until the
/// app is idle, which a photo still being prepared never is.
Future<void> removeFromSheet(
  WidgetTester tester, {
  Future<void> Function()? settle,
}) async {
  final idle = settle ?? () => tester.pumpAndSettle();
  final edit = find.descendant(
    of: find.byType(FeatureSheet),
    matching: find.text(FeatureSheetTexts.edit),
  );
  // Built only once scrolled to: a long name at large text pushes the
  // sheet's buttons below its first view.
  await tester.scrollUntilVisible(
    edit,
    100,
    scrollable: find
        .descendant(
          of: find.byType(FeatureSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await idle();
  await tester.tap(edit);
  await idle();
  final remove = find.byKey(const ValueKey('feature-form-remove'));
  await tester.ensureVisible(remove);
  await idle();
  await tester.tap(remove);
  await idle();
}

/// The property map's "Layers" button (S09-1, M4), which opens the sheet
/// of its filters, legend, zoom buttons and saved imagery.
Finder get mapLayersButton => find.byKey(const ValueKey('map-layers'));

/// Shows the legend over the property map: "Layers", then "Legend"
/// (S09-1, M4: the app bar's "Legend" button was retired).
Future<void> openLegendFromLayers(WidgetTester tester) async {
  await tester.tap(mapLayersButton);
  await tester.pumpAndSettle();
  final row = find.byKey(const ValueKey('map-open-legend'));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Whether "Legend" in the property map's "Layers" can be tapped; the
/// sheet is opened and closed again (S09-1).
Future<bool> legendRowEnabled(WidgetTester tester) async {
  await tester.tap(mapLayersButton);
  await tester.pumpAndSettle();
  final row = find.byKey(const ValueKey('map-open-legend'));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  final enabled = tester.widget<ListTile>(row).enabled;
  Navigator.of(tester.element(row)).pop();
  await tester.pumpAndSettle();
  return enabled;
}

Future<void> openMapTab(WidgetTester tester) async {
  await tester.tap(navTab('Map'));
  await tester.pumpAndSettle();
}

/// Opens [location] with the app's router.
Future<void> goTo(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(Navigator).first)).go(location);
  await tester.pumpAndSettle();
}

/// Pushes [location] with the app's router.
Future<void> pushTo(WidgetTester tester, String location) async {
  unawaited(
    GoRouter.of(tester.element(find.byType(Navigator).first)).push(location),
  );
  await tester.pumpAndSettle();
}

/// In the open date picker, enters [date] by typing it, and taps OK
/// (S05-11's form; the picker's "Switch to input").
Future<void> enterPickerDate(WidgetTester tester, DateTime date) async {
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  final mm = date.month.toString().padLeft(2, '0');
  final dd = date.day.toString().padLeft(2, '0');
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    '$mm/$dd/${date.year}',
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// S05-5 AC3: "Delete" in "Remove Feeder 4?", the box the feature sheet's
/// "Remove" opens: the box closes and today's "Delete Feeder 4?" dialog
/// shows.
Future<void> chooseDeleteInRemoveBox(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('remove-delete')));
  await tester.pumpAndSettle();
}
