// S03-9: adding points (at my location, by long-press, at the crosshair) and
// the feature form, with the fake surface and a fake location service.
import 'dart:async';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/test_app.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// A location service whose answer the test gives, recording each call's
/// timeout.
class PendingLocationService extends FakeLocationService {
  final timeouts = <Duration>[];
  Completer<LocationResult>? _pending;

  /// Answers the request that is waiting.
  void answer(LocationResult result) => _pending!.complete(result);

  @override
  Future<LocationResult> currentPosition({Duration timeout = locationTimeout}) {
    calls++;
    timeouts.add(timeout);
    final pending = Completer<LocationResult>();
    _pending = pending;
    return pending.future;
  }
}

/// The app with the map's fakes.
class PointTestApp {
  PointTestApp();

  // S08-12 (2026-12-21): with "+" and "−", as these layouts were measured.
  final app = TestApp(mapZoomButtons: true);
  final tiles = FakeTileSource();
  final surface = FakeMapSurface();
  final location = PendingLocationService();

  late final features = MapFeatureRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  );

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

  Future<StoredMapFeature> addPoint(
    String propertyId,
    String name,
    GeoPoint point, {
    MapFeatureType type = MapFeatureType.feeder,
    Activity? activity = Activity.supplementalFood,
    String? practiceKey,
  }) => features.add(
    propertyId,
    MapFeatureFields(
      type: type,
      name: name,
      activity: activity,
      practiceKey: practiceKey,
      geometry: toGeoJson(PointGeometry(point)),
    ),
  );

  /// The stored features, oldest first, read with a plain query.
  Future<List<MapFeature>> stored() =>
      (app.db.select(app.db.mapFeatures)..orderBy([
            (f) => OrderingTerm.asc(f.createdAt),
            (f) => OrderingTerm.asc(f.id),
          ]))
          .get();
}

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> openMap(WidgetTester tester) async {
  await tester.tap(navTab('Map'));
  await tester.pumpAndSettle();
}

Finder get addFab => find.widgetWithText(FloatingActionButton, addLabel);

Future<void> openSheet(WidgetTester tester) async {
  await tester.tap(addFab);
  await tester.pumpAndSettle();
}

/// Taps "Point at my location" and lets the request start.
Future<void> pointAtMyLocation(WidgetTester tester) async {
  await openSheet(tester);
  await tester.tap(find.text(AddSheetTexts.pointAtMyLocation));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Answers the waiting request and lets the form open.
Future<void> answer(
  WidgetTester tester,
  PointTestApp map,
  LocationResult result,
) async {
  map.location.answer(result);
  await tester.pumpAndSettle();
}

Finder get typeField => find.byKey(const ValueKey('feature-type'));
Finder activityField() => find.byWidgetPredicate(
  (w) =>
      w is DropdownButtonFormField<String> &&
      (w.key as ValueKey<String>?)?.value.startsWith('feature-activity-') ==
          true,
);
Finder practiceField() => find.byWidgetPredicate(
  (w) =>
      w is DropdownButtonFormField<String> &&
      (w.key as ValueKey<String>?)?.value.startsWith('feature-practice-') ==
          true,
);
Finder get nameField => find.widgetWithText(TextFormField, 'Name');
Finder get notesField => find.byKey(const ValueKey('feature-notes'));

/// Opens [field]'s menu and picks [item].
Future<void> choose(WidgetTester tester, Finder field, String item) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  // S13-2 (2026-12-23): with 12 point types a short screen scrolls the open
  // menu, which builds only the items near the chosen one.
  if (find.text(item).evaluate().isEmpty) {
    final menu = find.byType(Scrollable).last;
    tester.state<ScrollableState>(menu).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(item), 96, scrollable: menu);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

/// The text a dropdown item shows.
String labelOf(Widget widget) => switch (widget) {
  Text(:final data) => data!,
  Row(:final children) || Column(:final children) =>
    children.map(_labelOrNull).firstWhere((label) => label != null)!,
  ProxyWidget(:final child) || Padding(child: final child?) => labelOf(child),
  _ => throw StateError('No label in $widget'),
};

String? _labelOrNull(Widget widget) {
  try {
    return labelOf(widget);
  } on StateError {
    return null;
  }
}

DropdownButton<Object?> _button(WidgetTester tester, Finder field) =>
    tester.widget<DropdownButton<Object?>>(
      find.descendant(
        of: field,
        matching: find.byWidgetPredicate((w) => w is DropdownButton),
      ),
    );

/// The labels [field] offers, in order.
Future<List<String>> menuLabels(WidgetTester tester, Finder field) async => [
  for (final item in _button(tester, field).items!) labelOf(item.child),
];

/// The label of [field]'s chosen item, or null with none.
String? selectedText(WidgetTester tester, Finder field) {
  final button = _button(tester, field);
  for (final item in button.items!) {
    if (item.value == button.value) return labelOf(item.child);
  }
  return null;
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, FeatureFormTexts.save));
  await tester.pumpAndSettle();
}

void main() {
  group('S03-9 AC1: "Add" and the "Add to the map" sheet', () {
    testWidgets('S03-9 AC1: the FAB "Add" opens "Add to the map" with the two '
        'ways to add a point and the long-press tip', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.pump(tester);
      await openMap(tester);

      expect(addFab, findsOneWidget);
      await openSheet(tester);
      expect(find.byType(AddToMapSheet), findsOneWidget);
      expect(find.text('Add to the map'), findsOneWidget);
      expect(find.text('Point at my location'), findsOneWidget);
      expect(find.text('Point at the center of the map'), findsOneWidget);
      expect(
        find.text('Or long-press the map to place a point there.'),
        findsOneWidget,
      );
      // The rows come in that order.
      expect(
        tester.getTopLeft(find.text('Point at my location')).dy,
        lessThan(
          tester.getTopLeft(find.text('Point at the center of the map')).dy,
        ),
      );
      expect(map.location.calls, 0);
    });

    testWidgets('S03-9 AC1: the empty map card\'s "Add a point" opens the '
        'same sheet', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      expect(find.text(emptyMapTitle), findsOneWidget);
      final button = find.widgetWithText(FilledButton, 'Add a point');
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(AddToMapSheet), findsOneWidget);
      expect(find.text('Point at my location'), findsOneWidget);
      expect(find.text('Point at the center of the map'), findsOneWidget);
    });
  });

  group('S03-9 AC2: Point at my location', () {
    testWidgets('S03-9 AC2: one request with a 30-second timeout, "Finding '
        'your position…" while it waits, then the form at the position '
        'with its accuracy', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      expect(find.byType(AddToMapSheet), findsNothing);
      expect(find.text('Finding your position…'), findsOneWidget);
      expect(map.location.calls, 1);
      expect(map.location.timeouts, [const Duration(seconds: 30)]);
      // While it waits, "Add" and "Go to my location" can't ask again.
      expect(tester.widget<FloatingActionButton>(addFab).onPressed, isNull);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.my_location),
            )
            .onPressed,
        isNull,
      );

      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 30.751024,
          longitude: -98.675413,
          accuracyMeters: 8,
        ),
      );
      expect(map.location.calls, 1);
      expect(find.text('Finding your position…'), findsNothing);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.75102, -98.67541'), findsOneWidget);
      expect(find.text('Accurate to about 26 ft'), findsOneWidget);
      expect(find.byType(FieldWarning), findsNothing);
    });

    testWidgets('S03-9 AC2: worse than 100 ft, the warning shows and saving '
        'is still allowed', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 30.751024,
          longitude: -98.675413,
          accuracyMeters: 48.77,
        ),
      );
      expect(find.text('Accurate to about 160 ft'), findsOneWidget);
      await tester.ensureVisible(find.byType(FieldWarning));
      expect(
        find.text(
          'Your position is only accurate to about 160 ft. Long-press the map '
          'to place the point exactly, or save it here anyway.',
        ),
        findsOneWidget,
      );

      await choose(tester, typeField, 'Feeder');
      await save(tester);
      expect(find.byType(FeatureFormScreen), findsNothing);
      final stored = await map.stored();
      expect(stored, hasLength(1));
      expect(
        stored.single.geometry,
        '{"type":"Point","coordinates":[-98.675413,30.751024]}',
      );
    });

    testWidgets('S03-9 AC2: exactly 100 ft shows no warning', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 30.75,
          longitude: -98.68,
          accuracyMeters: 30.48,
        ),
      );
      expect(find.text('Accurate to about 100 ft'), findsOneWidget);
      expect(find.byType(FieldWarning), findsNothing);
    });
  });

  group('S03-9 AC3: when no position is found', () {
    for (final (name, result, message) in [
      (
        'permission denied',
        const LocationPermissionDenied() as LocationResult,
        'Location is off for Wildlife Plan Tracker. Allow it in Android '
            'Settings, or long-press the map to place the point.',
      ),
      (
        'permission denied for good',
        const LocationPermissionDeniedForever(),
        'Location is off for Wildlife Plan Tracker. Allow it in Android '
            'Settings, or long-press the map to place the point.',
      ),
      (
        'location turned off',
        const LocationOff(),
        "Turn on location in Android's quick settings, or long-press the map "
            'to place the point.',
      ),
      (
        'a timeout',
        const LocationTimedOut(),
        "Couldn't find your position. Try again in the open, or long-press "
            'the map.',
      ),
    ]) {
      testWidgets('S03-9 AC3: $name shows its message in a snackbar, and '
          'nothing is saved', (tester) async {
        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);

        await pointAtMyLocation(tester);
        await answer(tester, map, result);
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text(message),
          ),
          findsOneWidget,
        );
        expect(find.byType(FeatureFormScreen), findsNothing);
        expect(find.text('Finding your position…'), findsNothing);
        expect(await map.stored(), isEmpty);
        expect(map.location.calls, 1);
      });
    }

    testWidgets('S03-9 AC3: no position is asked for at start-up or when the '
        'map opens, only when a point at my location is asked for', (
      tester,
    ) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.pump(tester);
      expect(map.location.calls, 0);
      await openMap(tester);
      expect(map.location.calls, 0);
      await openSheet(tester);
      expect(map.location.calls, 0);
      await tester.tap(find.text(AddSheetTexts.pointAtMyLocation));
      await tester.pump();
      expect(map.location.calls, 1);
      map.location.answer(const LocationTimedOut());
      await tester.pumpAndSettle();
    });
  });

  group('S03-9 AC4: long-press, and the point at the center of the map', () {
    testWidgets('S03-9 AC4: a long-press opens the form for a point there, '
        'with its coordinates and no accuracy line', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      map.surface.longPress(p(30.761234, -98.689876));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.76123, -98.68988'), findsOneWidget);
      expect(find.byKey(const ValueKey('feature-accuracy')), findsNothing);
      expect(find.textContaining('Accurate to about'), findsNothing);
      expect(map.location.calls, 0);

      await choose(tester, typeField, 'Gate');
      await save(tester);
      expect(
        (await map.stored()).single.geometry,
        '{"type":"Point","coordinates":[-98.689876,30.761234]}',
      );
    });

    testWidgets('S03-9 AC4: "Point at the center of the map" closes the sheet '
        'and shows the crosshair at the map\'s center, the bar and its 56 dp '
        'buttons; "Place point" opens the form at the camera\'s center', (
      tester,
    ) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.pump(tester);
      await openMap(tester);

      await openSheet(tester);
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      expect(find.byType(AddToMapSheet), findsNothing);

      final crosshair = find.byKey(const ValueKey('map-crosshair'));
      expect(crosshair, findsOneWidget);
      expect(
        tester.getCenter(crosshair),
        tester.getCenter(find.byKey(const ValueKey('fake-map-surface'))),
      );
      expect(
        find.text('Move the map to put the crosshair on the spot'),
        findsOneWidget,
      );
      final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
      final place = find.widgetWithText(FilledButton, 'Place point');
      expect(tester.getSize(cancel).height, 56);
      expect(tester.getSize(place).height, 56);
      // "Add" waits while the crosshair shows.
      expect(addFab, findsNothing);

      // The user pans the map: the camera's center moves.
      map.surface.camera!.center = p(30.7512314, -98.6754321);
      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(crosshair, findsNothing);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      // The camera's center, rounded by GeoPoint (S03-6 AC1).
      expect(find.text('30.75123, -98.67543'), findsOneWidget);
      expect(find.textContaining('Accurate to about'), findsNothing);

      await choose(tester, typeField, 'Nest box or bird house');
      await save(tester);
      expect(
        (await map.stored()).singleWhere((f) => f.type == 'nestBox').geometry,
        '{"type":"Point","coordinates":[-98.675432,30.751231]}',
      );
      expect(map.location.calls, 0);
    });

    testWidgets('S03-9 AC4: "Cancel" hides the crosshair and adds nothing', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await openSheet(tester);
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('map-crosshair')), findsNothing);
      expect(find.byType(CrosshairBar), findsNothing);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(addFab, findsOneWidget);
      expect(await map.stored(), isEmpty);
    });
  });

  group('S03-9 AC5: the feature form', () {
    testWidgets('S03-9 AC5, S04-8 AC1: "Type" lists the 12 point types; the '
        'name follows '
        'the type until edited; Activity is preset from the type', (
      tester,
    ) async {
      // A phone's height (411 x 914 dp): with S13-2's 12 point types, the
      // test's default 600 dp screen scrolls the open menu, so the items
      // far from the chosen one aren't built.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.addPoint(property.id, 'feeder 3', p(30.751, -98.68));
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();

      expect(await menuLabels(tester, typeField), [
        'Feeder',
        'Water source',
        'Nest box or bird house',
        'Bat house',
        'Raptor pole',
        'Blind or stand',
        'Game camera',
        'Photo point',
        'Gate',
        'Trap',
        'Erosion structure',
        'Other point',
      ]);
      expect(tester.widget<TextFormField>(nameField).controller!.text, '');

      await choose(tester, typeField, 'Feeder');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Feeder 4',
      );
      expect(selectedText(tester, activityField()), 'Supplemental food');

      await choose(tester, typeField, 'Game camera');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Camera 1',
      );
      expect(selectedText(tester, activityField()), 'Census counts');

      // A type with no suggested activity presets "No activity" (O10).
      await choose(tester, typeField, 'Gate');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Gate 1',
      );
      expect(selectedText(tester, activityField()), 'No activity');

      // Once the user edits the name, the type no longer changes it.
      await tester.enterText(nameField, 'North gate');
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'North gate',
      );
      expect(selectedText(tester, activityField()), 'Supplemental food');
    });

    // S04-7 (O26) moved "No activity" after the activities: with no plan,
    // the 7 activities, then "No activity".
    testWidgets('S03-9 AC5, S04-7 AC3: with no plan, Activity offers the 7 '
        'activities in their colors, then "No activity" with a gray '
        'swatch', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();

      expect(await menuLabels(tester, activityField()), [
        for (final activity in Activity.values) activity.label,
        'No activity',
      ]);
      await tester.tap(activityField());
      await tester.pumpAndSettle();
      Color swatchOf(String label) {
        final row = find.ancestor(
          of: find.text(label).last,
          matching: find.byType(Row),
        );
        final box = tester
            .widgetList<Container>(
              find.descendant(of: row.first, matching: find.byType(Container)),
            )
            .first;
        return (box.decoration! as BoxDecoration).color!;
      }

      expect(swatchOf('No activity'), const Color(0xFF9E9E9E));
      for (final activity in Activity.values) {
        expect(
          swatchOf(activity.label),
          Color(activityColor(activity)),
          reason: activity.label,
        );
      }
    });

    testWidgets('S03-9 AC5: Practice lists "None", then the practices of '
        "today's version under the activity that apply this year, in plan "
        'order; "No activity" offers only "None"; changing Activity clears a '
        'practice under another', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [
          practiceFields('Prescribed burning', Activity.habitatControl),
          practiceFields('Feeders', Activity.supplementalFood),
          practiceFields(
            'Brush sculpting (2025 only)',
            Activity.habitatControl,
            years: [2025],
          ),
          practiceFields('Food plots', Activity.supplementalFood),
          practiceFields('Brush management', Activity.habitatControl),
        ],
      );
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();

      // No type yet: "No activity", so only "None".
      expect(await menuLabels(tester, practiceField()), ['None']);

      await choose(tester, typeField, 'Feeder');
      expect(await menuLabels(tester, practiceField()), [
        'None',
        'Feeders',
        'Food plots',
      ]);
      expect(selectedText(tester, practiceField()), 'None');
      await choose(tester, practiceField(), 'Food plots');
      expect(selectedText(tester, practiceField()), 'Food plots');

      await choose(tester, activityField(), 'Habitat control');
      expect(selectedText(tester, practiceField()), 'None');
      expect(await menuLabels(tester, practiceField()), [
        'None',
        'Prescribed burning',
        'Brush management',
      ]);
      await choose(tester, practiceField(), 'Brush management');

      await choose(tester, activityField(), 'No activity');
      expect(await menuLabels(tester, practiceField()), ['None']);
      expect(selectedText(tester, practiceField()), 'None');

      await choose(tester, activityField(), 'Habitat control');
      await choose(tester, practiceField(), 'Prescribed burning');
      await save(tester);
      final stored = (await map.stored()).single;
      expect(stored.activity, Activity.habitatControl);
      expect(stored.practiceKey, isNotNull);
      expect(stored.type, 'feeder');
    });

    testWidgets("S03-9 AC5 (O18): a stored practice that isn't offered is "
        'listed last and selected, the field is highlighted with the advice, '
        'and Save keeps it', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      final (_, practices) = await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [
          practiceFields('Brush management', Activity.habitatControl),
          practiceFields(
            'Prescribed burning',
            Activity.habitatControl,
            years: [2025],
          ),
        ],
      );
      final burning = practices[1];
      final feature = await map.addPoint(
        property.id,
        'Burn camera',
        p(30.75, -98.68),
        type: MapFeatureType.photoPoint,
        activity: Activity.habitatControl,
        practiceKey: burning.practiceKey,
      );
      await map.pump(tester);
      await openMap(tester);
      Navigator.of(tester.element(find.byType(MapScreen))).push(
        MaterialPageRoute<String>(
          builder: (_) => FeatureFormScreen.edit(featureId: feature.id),
        ),
      );
      await tester.pumpAndSettle();

      expect(selectedText(tester, practiceField()), 'Prescribed burning');
      expect(await menuLabels(tester, practiceField()), [
        'None',
        'Brush management',
        'Prescribed burning',
      ]);
      const advice =
          "Prescribed burning isn't in this year's plan under Habitat "
          'control. The feature keeps it until you choose another practice, '
          'or none.';
      expect(find.text(advice), findsOneWidget);
      expect(find.text('Recommendation'), findsOneWidget);
      final decorator = tester.widget<InputDecorator>(
        find.descendant(
          of: practiceField(),
          matching: find.byType(InputDecorator),
        ),
      );
      final scheme = Theme.of(tester.element(practiceField())).colorScheme;
      expect(
        decorator.decoration.enabledBorder?.borderSide.color,
        scheme.tertiary,
      );

      await tester.enterText(notesField, 'Moved closer to the creek');
      await save(tester);
      final stored = (await map.stored()).single;
      expect(stored.practiceKey, burning.practiceKey);
      expect(stored.activity, Activity.habitatControl);
      expect(stored.notes, 'Moved closer to the creek');

      // Choosing an offered practice clears the advice.
      Navigator.of(tester.element(find.byType(MapScreen))).push(
        MaterialPageRoute<String>(
          builder: (_) => FeatureFormScreen.edit(featureId: feature.id),
        ),
      );
      await tester.pumpAndSettle();
      await choose(tester, practiceField(), 'Brush management');
      expect(find.text(advice), findsNothing);
    });

    testWidgets('S03-9 AC5: the section 1 rules show as the user types, and '
        'Save with no type shows "Choose a type" and saves nothing', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();

      await save(tester);
      expect(find.text('Choose a type'), findsOneWidget);
      expect(find.text('Enter a name'), findsOneWidget);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(await map.stored(), isEmpty);

      await choose(tester, typeField, 'Feeder');
      expect(find.text('Choose a type'), findsNothing);
      expect(find.text('Enter a name'), findsNothing);

      await tester.enterText(nameField, 'x' * 100);
      await tester.pump();
      expect(find.text('Use 100 characters or fewer'), findsNothing);
      await tester.enterText(nameField, 'x' * 101);
      await tester.pump();
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
      await tester.enterText(nameField, '   ');
      await tester.pump();
      expect(find.text('Enter a name'), findsOneWidget);
      await tester.enterText(nameField, 'Feeder by the tank');
      await tester.pump();

      await tester.enterText(notesField, 'n' * 2000);
      await tester.pump();
      expect(find.text('Use 2,000 characters or fewer'), findsNothing);
      await tester.enterText(notesField, 'n' * 2001);
      await tester.pump();
      expect(find.text('Use 2,000 characters or fewer'), findsOneWidget);
      await save(tester);
      expect(await map.stored(), isEmpty);

      await tester.enterText(notesField, '  Near the tank  ');
      await tester.pump();
      await save(tester);
      final stored = (await map.stored()).single;
      expect(stored.name, 'Feeder by the tank');
      expect(stored.notes, 'Near the tank');
    });
  });

  group('S03-9 AC6: saving', () {
    testWidgets('S03-9 AC6: Save stores the feature, it appears on the map '
        'with its icon on its activity\'s color, and the snackbar says '
        '"Feeder 4 added"', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 3', p(30.75, -98.68));
      await map.pump(tester);
      await openMap(tester);

      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await save(tester);

      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Feeder 4 added'),
        ),
        findsOneWidget,
      );
      final stored = (await map.stored()).singleWhere(
        (f) => f.name != 'Feeder 3',
      );
      expect(stored.propertyId, property.id);
      expect(stored.name, 'Feeder 4');
      expect(stored.type, 'feeder');
      expect(stored.activity, Activity.supplementalFood);
      expect(stored.practiceKey, isNull);
      expect(stored.notes, isNull);
      expect(stored.createdBy, startsWith('local:'));

      final point = map.surface.scene.points.singleWhere(
        (point) => point.featureId == stored.id,
      );
      expect(point.type, MapFeatureType.feeder);
      expect(point.point, p(30.76, -98.69));
      expect(point.color, activityColor(Activity.supplementalFood));
    });

    testWidgets('S03-9 AC6 (O10): a feature with no activity is gray on the '
        'map', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await choose(tester, activityField(), 'No activity');
      await save(tester);

      expect(find.text('Feeder 1 added'), findsOneWidget);
      final stored = (await map.stored()).single;
      expect(stored.propertyId, property.id);
      expect(stored.activity, isNull);
      final point = map.surface.scene.points.single;
      expect(point.color, noActivityColor);
      expect(point.color, 0xFF9E9E9E);
    });

    testWidgets('S03-9 AC6: closing the form without saving adds nothing', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      // Changed on 2026-12-04 (S04-22 AC2, AC5): with a type chosen the form
      // has a change, so Back now asks "Discard changes?"; "Discard" closes
      // it as Back did before.
      await pageBackDiscarding(tester);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(await map.stored(), isEmpty);
    });

    testWidgets('S03-9 AC6: a second tap on Save while the form closes adds '
        'nothing more', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      final saveButton = find.widgetWithText(
        FilledButton,
        FeatureFormTexts.save,
      );
      await tester.tap(saveButton);
      await tester.tap(saveButton, warnIfMissed: false);
      // The save is done and the form is closing: Save stays disabled.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        if (saveButton.evaluate().isNotEmpty) {
          expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);
          await tester.tap(saveButton, warnIfMissed: false);
        }
      }
      await tester.pumpAndSettle();
      expect(await map.stored(), hasLength(1));
      expect(find.text('Feeder 1 added'), findsOneWidget);
    });
  });

  group('S03-9 AC7: accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('S03-9 AC7: the form with sample data passes the guidelines '
          '(${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        await map.app.addPlan(
          property.id,
          practices: [practiceFields('Feeders', Activity.supplementalFood)],
        );
        await map.pump(tester);
        await openMap(tester);

        await pointAtMyLocation(tester);
        await answer(
          tester,
          map,
          const LocationFound(
            latitude: 30.751024,
            longitude: -98.675413,
            accuracyMeters: 48.77,
          ),
        );
        await choose(tester, typeField, 'Feeder');
        await choose(tester, practiceField(), 'Feeders');
        await tester.enterText(notesField, 'By the windmill');
        await tester.pumpAndSettle();
        expect(find.byType(FieldWarning), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-9 AC7: the form with a stored practice and its advice '
          'passes the guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        final (_, practices) = await map.app.addPlan(
          property.id,
          startYear: 2025,
          practices: [
            practiceFields(
              'Prescribed burning',
              Activity.habitatControl,
              years: [2025],
            ),
          ],
        );
        final feature = await map.addPoint(
          property.id,
          'Burn camera',
          p(30.75, -98.68),
          type: MapFeatureType.photoPoint,
          activity: Activity.habitatControl,
          practiceKey: practices.single.practiceKey,
        );
        await map.pump(tester);
        await openMap(tester);
        Navigator.of(tester.element(find.byType(MapScreen))).push(
          MaterialPageRoute<String>(
            builder: (_) => FeatureFormScreen.edit(featureId: feature.id),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining("isn't in this year's plan"),
          findsOneWidget,
        );

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-9 AC7: the "Add to the map" sheet passes the guidelines '
          '(${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
        await map.pump(tester);
        await openMap(tester);
        await openSheet(tester);
        expect(find.byType(AddToMapSheet), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-9 AC4/AC7: the crosshair bar, and the empty card with '
          '"Add a point", pass the guidelines (${brightness.name})', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);
        expect(find.text('Add a point'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await openSheet(tester);
        await tester.tap(find.text(AddSheetTexts.pointAtCenter));
        await tester.pumpAndSettle();
        expect(find.byType(CrosshairBar), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-9 AC2/AC7: "Finding your position…" passes the text '
          'contrast guideline (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);
        await pointAtMyLocation(tester);
        expect(find.text('Finding your position…'), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        map.location.answer(const LocationTimedOut());
        await tester.pumpAndSettle();
        semantics.dispose();
      });
    }
  });
}
