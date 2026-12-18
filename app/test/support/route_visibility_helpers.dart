// S07-6: a property with a spotlight route and its visible acres, the app
// pumped with the map's fakes, and the ways to the route's sheet, its
// "Visible acres" screen and its measurement editor.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/measurement_editor.dart';
import 'package:wildlife_plan_tracker/features/map/visible_acres_screen.dart';

import 'fake_map_surface.dart';
import 'feature_helpers.dart';

/// Meters in a degree of latitude on the app's sphere, near enough for a
/// line of about [routeLine]'s miles.
const _metersPerDegree = 110852.0;

/// A north-south line of about [miles] miles at [longitude].
LineGeometry routeLine(double miles, {double longitude = -98.5}) =>
    LineGeometry([
      GeoPoint(30.0, longitude),
      GeoPoint(30.0 + miles * metersPerMile / _metersPerDegree, longitude),
    ]);

/// A repository whose writes are all refused, as a broken database's are
/// (S07-6 AC5).
class RefusingVisibilityRepository extends RouteVisibilityRepository {
  RefusingVisibilityRepository(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  static Never _refuse() =>
      throw WriteRefused(WriteRefusalReason.invalid, 'refused for the test');

  @override
  Future<RouteVisibilityInfo> add({
    required String propertyId,
    required String featureId,
    required MeasurementFields fields,
  }) async => _refuse();

  @override
  Future<RouteVisibilityInfo> update(
    String id, {
    required MeasurementFields opened,
    required MeasurementFields now,
  }) async => _refuse();

  @override
  Future<void> softDelete(String id) async => _refuse();
}

/// "Home Ranch" with the spotlight route "North Loop" (about 7.4 miles),
/// on the app's test clock (Nov 28, 2026).
class RouteRanch {
  RouteRanch._(this.map);

  final FeatureTestApp map;
  late final Property property;
  late final StoredMapFeature route;

  /// The line "North Loop" was drawn with.
  static final northLoop = routeLine(7.42);

  AppDatabase get db => map.db;

  /// The route's measurements, written as the app writes them.
  late final measurements = RouteVisibilityRepository(
    map.db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );

  static Future<RouteRanch> make() async {
    final ranch = RouteRanch._(FeatureTestApp());
    ranch.property = await ranch.map.property('Home Ranch');
    ranch.route = await ranch.map.add(
      ranch.property.id,
      'North Loop',
      northLoop,
      type: MapFeatureType.spotlightRoute,
    );
    return ranch;
  }

  /// Adds a line of [type] named [name].
  Future<StoredMapFeature> addLine(
    String name, {
    MapFeatureType type = MapFeatureType.road,
    double miles = 3,
  }) => map.add(
    property.id,
    name,
    routeLine(miles, longitude: -98.4),
    type: type,
  );

  /// Adds a measurement to [featureId] (the route by default): from
  /// [from] (null: from the beginning).
  Future<RouteVisibilityInfo> measure(
    double acres, {
    DateTime? from,
    double? miles,
    String? notes,
    String? featureId,
  }) => measurements.add(
    propertyId: property.id,
    featureId: featureId ?? route.id,
    fields: MeasurementFields(
      effectiveFrom: from,
      visibleAcres: acres,
      routeMiles: miles,
      notes: notes,
    ),
  );

  /// The route's line redrawn from [from] ("It changed"), as a placement
  /// row of [shape].
  Future<void> redraw(String from, LineGeometry shape) => map.rawPlacement(
    'redrawn-$from',
    property.id,
    route.id,
    from: from,
    shape: toGeoJson(shape),
  );

  /// The route taken off the map from [from] ("No longer there").
  Future<void> takeOff(String from) =>
      map.rawPlacement('off-$from', property.id, route.id, from: from);

  /// Pumps the app with the map's fakes and [overrides].
  Future<void> pump(
    WidgetTester tester, {
    List<Override> overrides = const [],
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
          ...overrides,
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The override that refuses every measurement write (S07-6 AC5).
  Override get refusingWrites =>
      routeVisibilityRepositoryProvider.overrideWithValue(
        RefusingVisibilityRepository(db, clock: map.app.clock),
      );
}

/// The feature sheet, and [finder] in it.
Finder get featureSheet => find.byType(FeatureSheet);
Finder inFeatureSheet(Finder finder) =>
    find.descendant(of: featureSheet, matching: finder);

/// The sheet's visible acres line and its "Visible acres" button.
Finder get sheetAcresLine =>
    find.byKey(const ValueKey('feature-sheet-visible-acres'));
Finder get sheetAcresButton =>
    find.byKey(const ValueKey('feature-sheet-visible-acres-button'));

/// The text of the sheet's visible acres line.
String sheetAcresText(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: sheetAcresLine, matching: find.byType(Text)).first,
    )
    .data!;

/// Opens the Map tab and taps feature [id], so its sheet opens.
Future<void> openSheetOf(
  WidgetTester tester,
  FeatureTestApp map,
  String id,
) async {
  await openMapTab(tester);
  map.surface.tapFeature(id);
  await tester.pumpAndSettle();
}

/// Scrolls the sheet until [finder] shows, then taps it.
Future<void> tapInSheet(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: inFeatureSheet(find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The "Visible acres" screen and the measurement editor.
Finder get visibleAcresScreen => find.byType(VisibleAcresScreen);
Finder get measurementEditor => find.byType(MeasurementEditorScreen);

/// The editor's fields.
Finder get fromStartSwitch =>
    find.byKey(const ValueKey('measurement-from-start'));
Finder get measurementDate => find.byKey(const ValueKey('measurement-date'));
Finder get acresField => find.byKey(const ValueKey('measurement-acres'));
Finder get milesField => find.byKey(const ValueKey('measurement-miles'));
Finder get notesField => find.byKey(const ValueKey('measurement-notes'));
Finder get saveButton => find.byKey(const ValueKey('measurement-save'));
Finder get deleteButton => find.byKey(const ValueKey('measurement-delete'));

/// A measurement's row on the screen.
Finder measurementRow(String id) => find.byKey(ValueKey('measurement-$id'));

/// The text of [field]'s controller.
String fieldText(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .controller
    .text;
