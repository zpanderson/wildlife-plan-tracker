// S05-8: the property boundary by date. A ranch whose boundary was first
// drawn on an earlier day (so today's changes ask), the boundary's sheet
// and boxes, its "Edit shape" and the finders of each answer.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart' show boundaryId;
import 'package:wildlife_plan_tracker/features/map/boundary_change_box.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';

import 'fake_map_surface.dart';
import 'feature_helpers.dart';

/// S03-6 AC5's rectangle, 264.3 acres: the boundary's first outline.
final ranchOutline = rectangle;

/// The east half of [ranchOutline]: what is left after a sale.
final soldOutline = AreaGeometry([
  AreaPart([
    gp(30.00, -97.995),
    gp(30.00, -97.99),
    gp(30.01, -97.99),
    gp(30.01, -97.995),
  ]),
]);

/// Writes property [propertyId]'s first boundary row (the derived id)
/// holding [outline], created at [createdAt], and derives
/// `properties.boundary`: a boundary first drawn on that day.
Future<void> boundaryDrawnOn(
  FeatureTestApp map,
  String propertyId, {
  AreaGeometry? outline,
  String createdAt = '2026-03-14T15:00:00.000Z',
}) async {
  await map.rawBoundaryRow(
    firstBoundaryId(propertyId),
    propertyId,
    outline: toGeoJson(outline ?? ranchOutline),
    createdAt: createdAt,
  );
  await map.app.properties.deriveBoundary(propertyId);
}

/// Property [propertyId]'s live boundary rows, read.
Future<PlaceHistory> boundaryRowsOf(
  FeatureTestApp map,
  String propertyId,
) async => PlaceHistory(await map.app.properties.getBoundaryRows(propertyId));

/// The stored `properties.boundary` of [propertyId].
Future<String?> storedBoundaryOf(FeatureTestApp map, String propertyId) async =>
    (await (map.db.select(
      map.db.properties,
    )..where((p) => p.id.equals(propertyId))).getSingle()).boundary;

/// The property [propertyId] as stored.
Future<Property> storedPropertyOf(FeatureTestApp map, String propertyId) =>
    (map.db.select(
      map.db.properties,
    )..where((p) => p.id.equals(propertyId))).getSingle();

Finder get boundarySheetFinder => find.byType(BoundarySheet);

/// The boundary sheet's button [label].
Finder boundarySheetButton(String label) => find.ancestor(
  of: find.descendant(of: boundarySheetFinder, matching: find.text(label)),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

/// Taps the boundary's outline: its sheet opens.
Future<void> openBoundarySheet(WidgetTester tester, FeatureTestApp map) async {
  map.surface.tapBoundary();
  await tester.pumpAndSettle();
  expect(boundarySheetFinder, findsOneWidget);
}

/// Taps the boundary sheet's [label].
Future<void> tapBoundarySheet(WidgetTester tester, String label) async {
  await tester.ensureVisible(boundarySheetButton(label));
  await tester.pumpAndSettle();
  await tester.tap(boundarySheetButton(label));
  await tester.pumpAndSettle();
}

/// "Edit shape" on the boundary's sheet, its first corner dragged to
/// [to], and the bar's Save tapped.
Future<void> editBoundaryAndSave(
  WidgetTester tester,
  FeatureTestApp map, {
  GeoPoint? to,
}) async {
  await openBoundarySheet(tester, map);
  await tapBoundarySheet(tester, BoundaryTexts.editShape);
  map.surface.dragVertex(boundaryId, 0, [to ?? gp(29.999, -98.001)]);
  await tester.pumpAndSettle();
  await tapEditBarSave(tester);
}

/// The shape-edit bar's Save.
Future<void> tapEditBarSave(WidgetTester tester) async {
  final save = find.ancestor(
    of: find.descendant(
      of: find.byKey(const ValueKey('shape-edit-bar')),
      matching: find.text('Save'),
    ),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}

Finder get boundarySaveBox => find.byType(BoundarySaveDialog);
Finder get boundaryDeleteBox => find.byType(BoundaryDeleteDialog);
Finder get boundaryYearAddBox => find.byType(BoundaryYearAddDialog);

/// The boxes' widget keyed [key] (an answer, a line, "Change date").
Finder boxKey(String key) => find.byKey(ValueKey(key));

/// The text of the widget keyed [key].
String boxText(WidgetTester tester, String key) =>
    tester.widget<Text>(boxKey(key)).data!;

/// "Remove it from every year" in "Delete the property boundary?" (S05-8
/// AC2), which removes every row, as the box's "Delete" did before.
Finder get removeFromEveryYear => boxKey('boundary-remove-every-year');

/// The boundary's place writes (`PropertyRepository.boundaryPlaces`):
/// each counted in [writes]; while [gate] is set, each waits for it; with
/// [error] set, each throws it, writing nothing.
class GatedBoundaryPlaces extends BoundaryPlaceWrites {
  GatedBoundaryPlaces(super.properties);

  /// The writes asked for, held or refused ones included.
  var writes = 0;

  /// While set, each write waits for it.
  Completer<void>? gate;

  /// While set, each write throws it.
  Object? error;

  @override
  Future<List<Placement>> change(
    String parentId,
    ShownDates? shown,
    List<Placement> Function(PlaceChange c) rowsAfter,
  ) async {
    writes++;
    final waiting = gate;
    if (waiting != null) await waiting.future;
    final refusal = error;
    if (refusal != null) throw refusal;
    return super.change(parentId, shown, rowsAfter);
  }
}

/// A property repository whose boundary place writes are
/// [GatedBoundaryPlaces], and whose `clearBoundary` and `setBoundary`
/// throw [clearError] and [setError] while they are set (counted in
/// [clears] and [sets]).
class GatedBoundaryProperties extends PropertyRepository {
  GatedBoundaryProperties(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  late final _gated = GatedBoundaryPlaces(this);

  @override
  GatedBoundaryPlaces get boundaryPlaces => _gated;

  Object? clearError;
  var clears = 0;

  @override
  Future<Property> clearBoundary(String propertyId) async {
    clears++;
    final error = clearError;
    if (error != null) throw error;
    return super.clearBoundary(propertyId);
  }

  Object? setError;
  var sets = 0;

  @override
  Future<Property> setBoundary(String propertyId, AreaGeometry area) async {
    sets++;
    final error = setError;
    if (error != null) throw error;
    return super.setBoundary(propertyId, area);
  }
}

/// Pumps [map]'s app with [properties] as its property repository and
/// opens the Map tab.
Future<void> pumpWithProperties(
  WidgetTester tester,
  FeatureTestApp map,
  PropertyRepository properties,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(
          tiles: map.tiles,
          surface: map.surface,
          location: map.location,
        ),
        propertyRepositoryProvider.overrideWithValue(properties),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
}

/// Taps [finder], scrolled into view, and settles.
Future<void> tapBox(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
