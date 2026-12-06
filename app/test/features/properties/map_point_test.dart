// S03-29 AC19 to AC21: the property's map point on Property details, "Place
// on map" and "Use my current location".
// S05-21 AC3 (D45): the point's three writes ("Place on map"'s Save, "Use
// my current location" and "Remove") use the one rule: a refusal shows
// the message as before, and any other error surfaces.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart'
    show propertyRepositoryProvider;
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart'
    show mapPointSaveFailedMessage;

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

final placed = GeoPoint(30.75102, -98.67541);

Finder row() => find.byKey(const ValueKey('map-point-row'));
Finder inRow(Finder finder) => find.descendant(of: row(), matching: finder);
Finder placeButton() => find.byKey(const ValueKey('place-on-map-button'));
Finder locationButton() => find.byKey(const ValueKey('use-my-location-button'));
Finder removeButton() => find.byKey(const ValueKey('remove-map-point-button'));

String rowValue(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('map-point-value'))).data!;

String? rowSource(WidgetTester tester) {
  final source = find.byKey(const ValueKey('map-point-source'));
  return source.evaluate().isEmpty ? null : tester.widget<Text>(source).data;
}

Future<(FeatureTestApp, Property)> setUpApp(WidgetTester tester) async {
  useScreenSize(tester, height: 2000);
  final f = FeatureTestApp();
  final property = await f.property('Home Ranch');
  return (f, property);
}

Future<void> openDetails(WidgetTester tester, FeatureTestApp f) async {
  await f.pump(tester);
  await tapHomeMenu(tester, 'Property details');
  expect(find.byType(PropertyDetailsScreen), findsOneWidget);
  await tester.ensureVisible(row());
  await tester.pumpAndSettle();
}

Future<String?> storedPoint(FeatureTestApp f, String id) async =>
    (await f.app.properties.getById(id))!.mapPoint;

/// A location service that records the timeout it was given.
class RecordingLocationService implements LocationService {
  RecordingLocationService(this.result);

  final LocationResult result;
  final timeouts = <Duration>[];

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    timeouts.add(timeout);
    return result;
  }

  // QA round 14a: S03-19 (merged alongside) added `hasPermission` to the
  // interface; without it this file didn't compile (observation 290).
  @override
  Future<bool> hasPermission() async => result is LocationFound;
}

/// Properties whose map point writes throw [error] (S05-21 AC3).
class _ThrowingPoints extends PropertyRepository {
  _ThrowingPoints(super.db, {required super.clock, required this.error})
    : super(currentUserId: () async => 'local:test-user');

  final Object error;
  final writes = <String>[];

  @override
  Future<Property> setMapPoint(String propertyId, GeoPoint point) async {
    writes.add('set');
    throw error;
  }

  @override
  Future<Property> clearMapPoint(String propertyId) async {
    writes.add('clear');
    throw error;
  }

  @override
  Future<Property> clearAddressPoint(String propertyId) async {
    writes.add('clear address');
    throw error;
  }
}

/// [f] pumped with [properties] as the property repository, on Property
/// details' map point row.
Future<void> _openWith(
  WidgetTester tester,
  FeatureTestApp f,
  PropertyRepository properties,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(
          tiles: f.tiles,
          surface: f.surface,
          location: f.location,
        ),
        propertyRepositoryProvider.overrideWithValue(properties),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tapHomeMenu(tester, 'Property details');
  expect(find.byType(PropertyDetailsScreen), findsOneWidget);
  await tester.ensureVisible(row());
  await tester.pumpAndSettle();
}

/// A fix for "Use my current location" (S05-21 AC3).
const _fix = LocationFound(
  latitude: 30.600001,
  longitude: -98.400004,
  accuracyMeters: 8,
);

/// The errors a refused or failed write gives (S05-21 AC3).
final _refusals = <(String, Object Function())>[
  ('a WriteRefused', () => const WriteRefused(WriteRefusalReason.gone)),
  ('an Exception', () => Exception('disk full')),
  ('an ArgumentError', () => ArgumentError('refused')),
  ('a StateError', () => StateError('gone')),
];

void main() {
  group('S05-21 AC3: the map point\'s writes use the one rule', () {
    /// The three writes, each from Property details with a placed point.
    final writes = <(String, String, Future<void> Function(WidgetTester))>[
      (
        '"Place on map"\'s Save',
        'set',
        (tester) async {
          await tapVisible(tester, placeButton());
          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();
        },
      ),
      (
        '"Use my current location"',
        'set',
        (tester) async {
          await tapVisible(tester, locationButton());
        },
      ),
      (
        '"Remove"',
        'clear',
        (tester) async {
          await tapVisible(tester, removeButton());
        },
      ),
    ];

    for (final (what, write, tap) in writes) {
      for (final (name, error) in _refusals) {
        testWidgets('S05-21 AC3: $what refused with $name says "Couldn\'t '
            'save the point. Try again." as before; the point stays', (
          tester,
        ) async {
          final (f, property) = await setUpApp(tester);
          await f.app.properties.setMapPoint(property.id, placed);
          f.location.result = _fix;
          final properties = _ThrowingPoints(
            f.app.db,
            clock: f.app.clock,
            error: error(),
          );
          await _openWith(tester, f, properties);
          await tap(tester);

          expect(properties.writes, [write]);
          expect(tester.takeException(), isNull);
          expect(
            find.widgetWithText(SnackBar, mapPointSaveFailedMessage),
            findsOneWidget,
          );
          expect(
            await storedPoint(f, property.id),
            '{"type":"Point","coordinates":[-98.67541,30.75102]}',
          );
          if (write == 'set' && what.startsWith('"Place')) {
            // The screen stays, and its Save can be tapped again.
            expect(find.byType(PlaceOnMapScreen), findsOneWidget);
            expect(
              tester
                  .widget<FilledButton>(
                    find.widgetWithText(FilledButton, 'Save'),
                  )
                  .onPressed,
              isNotNull,
            );
          } else {
            expect(rowValue(tester), '30.75102, -98.67541');
          }
        });
      }

      testWidgets('S05-21 AC3: $what failing with an error that isn\'t a '
          'refusal (an UnsupportedError) surfaces, and says nothing', (
        tester,
      ) async {
        final (f, property) = await setUpApp(tester);
        await f.app.properties.setMapPoint(property.id, placed);
        f.location.result = _fix;
        final properties = _ThrowingPoints(
          f.app.db,
          clock: f.app.clock,
          error: UnsupportedError('a bug'),
        );
        await _openWith(tester, f, properties);
        final errors = <Object>[];
        await runZonedGuarded(
          () => tap(tester),
          (error, _) => errors.add(error),
        );
        await tester.pumpAndSettle();

        expect(properties.writes, [write]);
        expect(errors, [isUnsupportedError]);
        expect(find.text(mapPointSaveFailedMessage), findsNothing);
      });
    }

    testWidgets('S05-21 AC3: "Remove" of an address\'s point refused with a '
        'WriteRefused says the message too', (tester) async {
      final (f, created) = await setUpApp(tester);
      await f.app.properties.update(
        created.id,
        PropertyFields.of(created).copyWith(
          addressStreet: '1234 County Road 102',
          addressCity: 'Llano',
          addressState: 'TX',
          addressZip: '78643',
          addressPoint: placed,
        ),
      );
      final properties = _ThrowingPoints(
        f.app.db,
        clock: f.app.clock,
        error: const WriteRefused(WriteRefusalReason.changed),
      );
      await _openWith(tester, f, properties);
      await tapVisible(tester, removeButton());

      expect(properties.writes, ['clear address']);
      expect(tester.takeException(), isNull);
      expect(
        find.widgetWithText(SnackBar, mapPointSaveFailedMessage),
        findsOneWidget,
      );
    });
  });

  group('QA S05-21 (round 8): a bug in a write leaves the screen busy', () {
    // The developer's reading 2: an error that isn't a refusal surfaces
    // before `_locating` or `_saving` is reset. QA round 8 checked whether
    // the screen is then stuck: the row's buttons stay off until Property
    // details is opened again, and "Place on map" keeps Save off but its
    // "Cancel" still leaves (observation 44).
    testWidgets('QA S05-21 AC3 (round 8, as built, observation 44): after an '
        'UnsupportedError in "Use my current location", the row stays on '
        '"Finding your position…" with its buttons off until Property '
        'details opens again', (tester) async {
      final (f, property) = await setUpApp(tester);
      await f.app.properties.setMapPoint(property.id, placed);
      f.location.result = _fix;
      final properties = _ThrowingPoints(
        f.app.db,
        clock: f.app.clock,
        error: UnsupportedError('a bug'),
      );
      await _openWith(tester, f, properties);
      final errors = <Object>[];
      await runZonedGuarded(
        () => tapVisible(tester, locationButton()),
        (error, _) => errors.add(error),
      );
      await tester.pumpAndSettle();
      expect(errors, [isUnsupportedError]);

      ButtonStyleButton button(Finder finder) =>
          tester.widget<ButtonStyleButton>(finder);
      expect(inRow(find.text('Finding your position…')), findsOneWidget);
      expect(button(locationButton()).onPressed, isNull);
      expect(button(placeButton()).onPressed, isNull);
      expect(button(removeButton()).onPressed, isNull);

      // Back to Home and into Property details again: a new row, not busy.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapHomeMenu(tester, 'Property details');
      await tester.ensureVisible(row());
      await tester.pumpAndSettle();
      expect(inRow(find.text('Use my current location')), findsOneWidget);
      expect(button(locationButton()).onPressed, isNotNull);
      expect(button(removeButton()).onPressed, isNotNull);
    });

    testWidgets('QA S05-21 AC3 (round 8, as built, observation 44): after an '
        'UnsupportedError in "Place on map"\'s Save, Save stays off, and '
        '"Cancel" still goes back to Property details', (tester) async {
      final (f, property) = await setUpApp(tester);
      await f.app.properties.setMapPoint(property.id, placed);
      final properties = _ThrowingPoints(
        f.app.db,
        clock: f.app.clock,
        error: UnsupportedError('a bug'),
      );
      await _openWith(tester, f, properties);
      await tapVisible(tester, placeButton());
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
      }, (error, _) => errors.add(error));
      await tester.pumpAndSettle();
      expect(errors, [isUnsupportedError]);
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNull,
      );

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsNothing);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(
        await storedPoint(f, property.id),
        '{"type":"Point","coordinates":[-98.67541,30.75102]}',
      );
    });
  });

  group('S03-29 AC19: the "Place on map" row', () {
    testWidgets('S03-29 AC19: with neither a boundary nor a placed point: '
        '"Not placed", with "Place on map" and "Use my current location"', (
      tester,
    ) async {
      final (f, _) = await setUpApp(tester);
      await openDetails(tester, f);
      expect(inRow(find.text('Place on map')), findsNWidgets(2));
      expect(rowValue(tester), 'Not placed');
      expect(rowSource(tester), isNull);
      expect(placeButton(), findsOneWidget);
      expect(
        find.descendant(of: placeButton(), matching: find.text('Place on map')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: locationButton(),
          matching: find.text('Use my current location'),
        ),
        findsOneWidget,
      );
      expect(removeButton(), findsNothing);
    });

    testWidgets('S03-29 AC19: with a placed point and no boundary: its '
        'coordinates, "Placed on the map", and the three buttons', (
      tester,
    ) async {
      final (f, property) = await setUpApp(tester);
      await f.app.properties.setMapPoint(property.id, placed);
      await openDetails(tester, f);
      expect(rowValue(tester), '30.75102, -98.67541');
      expect(rowSource(tester), 'Placed on the map');
      expect(placeButton(), findsOneWidget);
      expect(locationButton(), findsOneWidget);
      expect(
        find.descendant(of: removeButton(), matching: find.text('Remove')),
        findsOneWidget,
      );
    });

    testWidgets('S03-29 AC19: with a boundary: the point inside it and "From '
        'the property boundary", with no buttons, whether or not a point was '
        'placed; after the boundary is deleted the placed point shows again', (
      tester,
    ) async {
      final (f, property) = await setUpApp(tester);
      await f.app.properties.setMapPoint(property.id, placed);
      await f.app.properties.setBoundary(property.id, rectangle);
      await openDetails(tester, f);
      expect(rowValue(tester), '30.00500, -97.99500');
      expect(rowSource(tester), 'From the property boundary');
      expect(placeButton(), findsNothing);
      expect(locationButton(), findsNothing);
      expect(removeButton(), findsNothing);

      // S03-12 AC7's delete.
      await f.app.properties.clearBoundary(property.id);
      await tester.pumpAndSettle();
      expect(rowValue(tester), '30.75102, -98.67541');
      expect(rowSource(tester), 'Placed on the map');
      expect(removeButton(), findsOneWidget);

      // With no placed point, the row reads "Not placed" after the delete.
      await f.app.properties.clearMapPoint(property.id);
      await f.app.properties.setBoundary(property.id, rectangle);
      await tester.pumpAndSettle();
      expect(rowSource(tester), 'From the property boundary');
      await f.app.properties.clearBoundary(property.id);
      await tester.pumpAndSettle();
      expect(rowValue(tester), 'Not placed');
    });

    testWidgets('S03-29 AC19 (D16): a stored point this version can\'t read '
        'is listed as such and kept; it can be replaced or removed', (
      tester,
    ) async {
      final (f, property) = await setUpApp(tester);
      const unreadable = '{"type":"Curve","coordinates":[]}';
      await f.db.customStatement(
        'UPDATE properties SET map_point = ? WHERE id = ?',
        [unreadable, property.id],
      );
      await openDetails(tester, f);
      expect(rowValue(tester), "Shape can't be shown in this version");
      expect(rowSource(tester), isNull);
      expect(placeButton(), findsOneWidget);
      expect(removeButton(), findsOneWidget);
      expect(await storedPoint(f, property.id), unreadable);
    });

    testWidgets('S03-29 AC19: "Remove" clears the placed point', (
      tester,
    ) async {
      final (f, property) = await setUpApp(tester);
      await f.app.properties.setMapPoint(property.id, placed);
      await openDetails(tester, f);
      await tapVisible(tester, removeButton());
      expect(await storedPoint(f, property.id), isNull);
      expect(rowValue(tester), 'Not placed');
      expect(removeButton(), findsNothing);
    });
  });

  group('S03-29 AC20: "Place on map"', () {
    testWidgets('S03-29 AC20: opens /properties/<id>/place-on-map with the '
        'map, a cross at its center and the hint; with nothing placed it '
        'starts where the Map tab starts (Texas)', (tester) async {
      final (f, property) = await setUpApp(tester);
      await openDetails(tester, f);
      await tapVisible(tester, placeButton());
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      final state = GoRouterState.of(
        tester.element(find.byType(PlaceOnMapScreen)),
      );
      expect(state.uri.path, '/properties/${property.id}/place-on-map');
      expect(appBarText('Place on map'), findsOneWidget);
      expect(
        find.text('Move the map to put the cross on your property'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('fake-map-surface')), findsOneWidget);
      final cross = find.byKey(const ValueKey('place-on-map-crosshair'));
      expect(cross, findsOneWidget);
      expect(
        tester.getCenter(cross),
        tester.getCenter(find.byKey(const ValueKey('fake-map-surface'))),
      );
      expect(f.surface.camera!.moves.first, CenterOn(texasCenter, texasZoom));
    });

    testWidgets('S03-29 AC20: it starts at the placed point, at zoom 17', (
      tester,
    ) async {
      final (f, property) = await setUpApp(tester);
      await f.app.properties.setMapPoint(property.id, placed);
      await openDetails(tester, f);
      await tapVisible(tester, placeButton());
      expect(f.surface.camera!.moves.first, CenterOn(placed, pointZoom));
    });

    testWidgets('S03-29 AC20: with features and no point, it starts where '
        'the Map tab does: fitted to the features, which it draws', (
      tester,
    ) async {
      final (f, property) = await setUpApp(tester);
      await f.add(property.id, 'Plot', rectangle);
      await openDetails(tester, f);
      await tapVisible(tester, placeButton());
      expect(f.surface.camera!.moves.first, FitToBounds(boundsOf(rectangle)));
      expect(f.surface.scene.areas, hasLength(1));
      // Nothing on it can be tapped, and taps don't place anything.
      expect(f.surface.surface.onFeatureTap, isNull);
      expect(f.surface.surface.onTap, isNull);
    });

    testWidgets('S03-29 AC20: "Save" stores the map\'s center and returns to '
        'Property details, which shows "Placed on the map"', (tester) async {
      final (f, property) = await setUpApp(tester);
      await openDetails(tester, f);
      await tapVisible(tester, placeButton());
      // The user pans the map.
      f.surface.camera!.apply(CenterOn(GeoPoint(30.51234, -98.43219), 15));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsNothing);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(
        await storedPoint(f, property.id),
        '{"type":"Point","coordinates":[-98.43219,30.51234]}',
      );
      await tester.ensureVisible(row());
      expect(rowValue(tester), '30.51234, -98.43219');
      expect(rowSource(tester), 'Placed on the map');
    });

    testWidgets('S03-29 AC20: closing the screen (Cancel, the back arrow or '
        'system Back) changes nothing', (tester) async {
      final (f, property) = await setUpApp(tester);
      await f.app.properties.setMapPoint(property.id, placed);
      await openDetails(tester, f);
      final before = await f.app.properties.getById(property.id);
      final closes = <Future<void> Function()>[
        () => tester.tap(find.widgetWithText(OutlinedButton, 'Cancel')),
        () => tester.tap(find.byType(BackButton)),
        () async {
          await tester.binding.handlePopRoute();
        },
      ];
      for (final close in closes) {
        await tapVisible(tester, placeButton());
        f.surface.camera!.apply(CenterOn(GeoPoint(30.1, -98.1), 15));
        await tester.pumpAndSettle();
        await close();
        await tester.pumpAndSettle();
        expect(find.byType(PlaceOnMapScreen), findsNothing);
        expect(find.byType(PropertyDetailsScreen), findsOneWidget);
        final after = await f.app.properties.getById(property.id);
        expect(after!.mapPoint, before!.mapPoint);
        expect(after.updatedAt, before.updatedAt);
      }
    });
  });

  group('S03-29 AC21: "Use my current location"', () {
    testWidgets('S03-29 AC21: asks for one fix with the 30-second timeout '
        'and stores it, with no warning within 100 ft', (tester) async {
      final (f, property) = await setUpApp(tester);
      f.location.result = const LocationFound(
        latitude: 30.600001,
        longitude: -98.400004,
        accuracyMeters: 8,
      );
      await openDetails(tester, f);
      await tapVisible(tester, locationButton());
      expect(f.location.calls, 1);
      expect(
        await storedPoint(f, property.id),
        '{"type":"Point","coordinates":[-98.400004,30.600001]}',
      );
      expect(rowValue(tester), '30.60000, -98.40000');
      expect(rowSource(tester), 'Placed on the map');
      expect(find.byKey(const ValueKey('map-point-accuracy')), findsNothing);
      expect(find.byType(FieldWarning), findsNothing);
    });

    testWidgets('S03-29 AC21: the request uses S03-9\'s 30-second timeout', (
      tester,
    ) async {
      useScreenSize(tester, height: 2000);
      final f = FeatureTestApp();
      await f.property('Home Ranch');
      final recording = RecordingLocationService(
        const LocationFound(latitude: 30, longitude: -98, accuracyMeters: 5),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...f.app.overrides,
            ...mapOverrides(tiles: f.tiles, surface: f.surface),
            locationServiceProvider.overrideWithValue(recording),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tapHomeMenu(tester, 'Property details');
      await tapVisible(tester, locationButton());
      expect(recording.timeouts, [const Duration(seconds: 30)]);
    });

    testWidgets('S03-29 AC21: a fix less accurate than 100 ft is still '
        'stored, and the row warns "Accurate to about 650 ft"', (tester) async {
      final (f, property) = await setUpApp(tester);
      f.location.result = const LocationFound(
        latitude: 30.6,
        longitude: -98.4,
        accuracyMeters: 198.12,
      );
      await openDetails(tester, f);
      await tapVisible(tester, locationButton());
      expect(await storedPoint(f, property.id), isNotNull);
      final warning = find.byKey(const ValueKey('map-point-accuracy'));
      expect(warning, findsOneWidget);
      expect(
        tester.widget<FieldWarning>(warning).message,
        'Accurate to about 650 ft',
      );
      // It is a warning: the buttons still work.
      expect(tester.widget<OutlinedButton>(placeButton()).enabled, isTrue);

      // Another point (from the map) drops the warning.
      await f.app.properties.setMapPoint(property.id, placed);
      await tester.pumpAndSettle();
      expect(warning, findsNothing);
    });

    for (final (name, result) in [
      ('refused', const LocationPermissionDenied()),
      ('refused for good', const LocationPermissionDeniedForever()),
      ('turned off', const LocationOff()),
      ('timed out', const LocationTimedOut()),
    ]) {
      testWidgets('S03-29 AC21: with location $name, "Couldn\'t get your '
          'location." shows and nothing changes', (tester) async {
        final (f, property) = await setUpApp(tester);
        await f.app.properties.setMapPoint(property.id, placed);
        f.location.result = result;
        await openDetails(tester, f);
        final before = await f.app.properties.getById(property.id);
        await tapVisible(tester, locationButton());
        expect(find.text("Couldn't get your location."), findsOneWidget);
        final after = await f.app.properties.getById(property.id);
        expect(after!.mapPoint, before!.mapPoint);
        expect(after.updatedAt, before.updatedAt);
        expect(rowValue(tester), '30.75102, -98.67541');
      });
    }
  });
}
