// S07-8: the count's form. "Home Ranch" with a plan of spotlight practices,
// two spotlight routes, a road and a feeder on its map, the app pumped with
// the map's fakes, counts logged through the census write path, a route
// deleted as the map deletes it (S07-24), and finders
// for the count's part of the form and of the Entry screen.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/log/census/census_parts.dart';

import 'census_form_helpers.dart';
import 'fake_map_surface.dart';
import 'feature_helpers.dart';
import 'route_visibility_helpers.dart';
import 'test_dates.dart';
import 'test_app.dart';

/// "Home Ranch", current, on a clock at 3 PM local time on Nov 28, 2026 (so
/// today is Nov 28 in every zone; `test_dates.dart`), with:
/// - a plan of 0. "Spotlight counts" (3 each), 1. "Spotlight miles" (15
///   miles), both `spotlight_counts`, and 2. "Camera survey" (Census, typed
///   by hand);
/// - the spotlight routes "North Loop" (about 7.42 miles on the map; its
///   measurement from the beginning says 420 visible acres over 7.70
///   miles) and "Creek Road" (about 4.1 miles, not measured), the road
///   "Ranch Road" (3 miles) and the feeder "North feeder".
class CountRanch {
  CountRanch._(this.map);

  final FeatureTestApp map;
  late final Property property;
  late final List<PlannedPractice> practices;
  late final StoredMapFeature northLoop;
  late final StoredMapFeature creekRoad;
  late final StoredMapFeature ranchRoad;
  late final StoredMapFeature feeder;

  /// The routes' measurements, written as the app writes them.
  late final _measurements = RouteVisibilityRepository(
    map.db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );

  TestApp get app => map.app;
  AppDatabase get db => map.db;

  PlannedPractice get spotlight => practices[0];
  PlannedPractice get spotlightMiles => practices[1];
  PlannedPractice get camera => practices[2];

  /// The plan starts in [startYear].
  static Future<CountRanch> make({
    DateTime? now,
    int startYear = 2026,
    bool moreDetailsOpen = true,
  }) async {
    final ranch = CountRanch._(
      FeatureTestApp(
        now: now ?? localMoment(2026, 11, 28),
        moreDetailsOpen: moreDetailsOpen,
      ),
    );
    ranch.property = await ranch.map.property('Home Ranch');
    final (_, practices) = await ranch.app.addPlan(
      ranch.property.id,
      startYear: startYear,
      practices: [
        censusPractice(
          'Spotlight counts',
          catalogKey: 'spotlight_counts',
          target: 3,
        ),
        censusPractice(
          'Spotlight miles',
          catalogKey: 'spotlight_counts',
          unit: PracticeUnit.miles,
          target: 15,
        ),
        censusPractice('Camera survey'),
      ],
    );
    ranch.practices = practices;
    ranch.northLoop = await ranch.map.add(
      ranch.property.id,
      'North Loop',
      routeLine(7.42),
      type: MapFeatureType.spotlightRoute,
    );
    ranch.creekRoad = await ranch.map.add(
      ranch.property.id,
      'Creek Road',
      routeLine(4.1, longitude: -98.3),
      type: MapFeatureType.spotlightRoute,
    );
    ranch.ranchRoad = await ranch.map.add(
      ranch.property.id,
      'Ranch Road',
      routeLine(3, longitude: -98.4),
      type: MapFeatureType.road,
    );
    ranch.feeder = await ranch.map.feeder(ranch.property.id, 'North feeder');
    await ranch.measure(420, miles: 7.7, featureId: ranch.northLoop.id);
    return ranch;
  }

  /// Adds a measurement of [acres] to line [featureId], from [from] (null:
  /// from the beginning), with [miles] driven.
  Future<RouteVisibilityInfo> measure(
    double acres, {
    required String featureId,
    DateTime? from,
    double? miles,
  }) => _measurements.add(
    propertyId: property.id,
    featureId: featureId,
    fields: MeasurementFields(
      effectiveFrom: from,
      visibleAcres: acres,
      routeMiles: miles,
    ),
  );

  /// The app's overrides with the map's fakes, [parts] as the census
  /// parts when given, and [extra].
  List<Override> overrides({
    Map<CensusKind, CensusPartMaker>? parts,
    List<Override> extra = const [],
  }) => [
    ...censusOverrides(app, parts: parts),
    ...mapOverrides(
      tiles: map.tiles,
      surface: map.surface,
      location: map.location,
    ),
    ...extra,
  ];

  /// Pumps the whole app, and settles.
  Future<void> pump(
    WidgetTester tester, {
    Map<CensusKind, CensusPartMaker>? parts,
    List<Override> extra = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(parts: parts, extra: extra),
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Logs a spotlight count on [date] under [practice] (default
  /// "Spotlight counts"), naming [featureIds], through the census write
  /// path. The clock moves on a second first.
  Future<CensusRecord> logCount({
    required DateTime date,
    PlannedPractice? practice,
    Set<String> featureIds = const {},
    String? observers,
    int? startMinute,
    int? endMinute,
    int? temperatureF,
    int? windMph,
    String? windDirection,
    int? cloudCoverPct,
    String? weatherNotes,
    Map<CountKey, int> counts = const {},
    double? amount = 1,
  }) {
    app.now = app.now.add(const Duration(seconds: 1));
    final planned = practice ?? spotlight;
    return censusServiceOf(app).add(
      EntryFields(
        propertyId: property.id,
        practiceKey: planned.practiceKey,
        activity: Activity.census,
        startDate: date,
        amount: amount,
        unit: amount == null ? null : planned.unit,
        performedBy: observers,
      ),
      SurveyFields(
        method: CensusMethods.spotlight,
        startMinute: startMinute,
        endMinute: endMinute,
        temperatureF: temperatureF,
        windMph: windMph,
        windDirection: windDirection,
        cloudCoverPct: cloudCoverPct,
        weatherNotes: weatherNotes,
      ),
      featureIds: featureIds,
      counts: counts,
    );
  }
}

// ---------------------------------------------------------------------------
// Finders

/// The count's own fields: the counting rules, the table, times, weather.
Finder get countPart => find.byKey(const ValueKey('census-part-count'));

/// "Route", and the text it shows.
Finder get routeField => find.byKey(const ValueKey('count-route-field'));
String routeText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('count-route-text'))).data!;

/// The advice under "Route".
Finder get routeAdvice => find.byKey(const ValueKey('count-route-advice'));

/// The route picker, its "No route" and its row of [featureId].
Finder get routePicker => find.byKey(const ValueKey('count-route-picker'));
Finder get noRouteChoice => find.byKey(const ValueKey('route-choice-none'));
Finder routeChoice(String featureId) =>
    find.byKey(ValueKey('route-choice-$featureId'));

/// The text of the picker's row [finder].
String choiceText(WidgetTester tester, Finder finder) =>
    (tester.widget<ListTile>(finder).title! as Text).data!;

/// "Add visible acres".
Finder get addVisibleAcres =>
    find.byKey(const ValueKey('count-add-visible-acres'));

/// "Start time" and "End time".
Finder get startTimeField => find.byKey(const ValueKey('count-start-time'));
Finder get endTimeField => find.byKey(const ValueKey('count-end-time'));

/// The text a time field shows ('' when empty).
String timeText(WidgetTester tester, Finder field) => tester
    .widget<Text>(
      find.descendant(
        of: field,
        matching: find.byKey(const ValueKey('count-time-text')),
      ),
    )
    .data!;

/// The weather fields.
Finder get temperatureField => find.byKey(const ValueKey('count-temperature'));
Finder get windField => find.byKey(const ValueKey('count-wind'));
Finder get windDirectionField =>
    find.byKey(const ValueKey('count-wind-direction'));
Finder get cloudField => find.byKey(const ValueKey('count-cloud-cover'));
Finder get weatherNotesField =>
    find.byKey(const ValueKey('count-weather-notes'));

/// Types [text] into the text field [finder], scrolled into view first.
Future<void> typeInto(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(of: finder, matching: find.byType(EditableText)),
    text,
  );
  await tester.pumpAndSettle();
}

/// Opens the route picker and chooses [choice].
Future<void> chooseRoute(WidgetTester tester, Finder choice) async {
  await tapShown(tester, routeField);
  await tester.tap(choice);
  await tester.pumpAndSettle();
}

/// Picks [hour]:[minute] in the time picker of [field], typing it in the
/// picker's input mode.
Future<void> pickTime(
  WidgetTester tester,
  Finder field,
  int hour,
  int minute,
) async {
  await tapShown(tester, field);
  // The dial's switch to typing.
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final inputs = find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(TextField),
  );
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  await tester.enterText(inputs.at(0), '$hour12');
  await tester.enterText(inputs.at(1), minute.toString().padLeft(2, '0'));
  await tester.tap(find.text(hour < 12 ? 'AM' : 'PM').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Deletes map feature [featureId] of [ranch] as the map's "Delete" does
/// (`FeatureService.softDelete`): its photos and, for a route, its
/// measurements go with it (D38) (S07-24).
Future<void> deleteRoute(CountRanch ranch, String featureId) async {
  await FeatureService(
    db: ranch.db,
    features: ranch.map.features,
    photos: PhotoRepository(
      ranch.db,
      clock: ranch.app.clock,
      currentUserId: () async => 'local:test-user',
    ),
  ).softDelete(featureId);
}

/// Entry [entryId]'s live links, as feature ids.
Future<Set<String>> linksOf(CountRanch ranch, String entryId) =>
    ranch.map.linked(entryId);
