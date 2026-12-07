// S04-30: a position found while the Map tab isn't showing (AC1, AC2), the
// new-feature route's `accuracy` from a hand-made link (AC3) and the
// drawing's own warning for a rough fix (AC4); with the fake surface and a
// location service whose answer the test gives.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';

import 'add_point_test.dart'
    show PointTestApp, navTab, openMap, p, pointAtMyLocation;
import 'draw_shapes_test.dart'
    show barButton, barText, drawingBar, startDrawing;

const goodFix = LocationFound(
  latitude: 30.751024,
  longitude: -98.675413,
  accuracyMeters: 8,
);

const roughFix = LocationFound(
  latitude: 30.751024,
  longitude: -98.675413,
  accuracyMeters: 48.77,
);

Finder get finding => find.text(findingPositionText);

/// Switches to tab [label] while a position is being found.
Future<void> switchTab(WidgetTester tester, String label) async {
  await tester.tap(navTab(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// Answers the waiting request and lets what follows happen.
Future<void> answerWith(
  WidgetTester tester,
  PointTestApp map,
  LocationResult result,
) async {
  map.location.answer(result);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

/// Nothing opened and nothing said: no feature form, no "Move … here?", no
/// snack bar.
void expectNothingShown() {
  expect(find.byType(FeatureFormScreen), findsNothing);
  expect(find.textContaining('here?'), findsNothing);
  expect(find.byType(SnackBar), findsNothing);
}

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first));

void main() {
  group('S04-30 AC1: a fix that comes while the map isn\'t showing', () {
    testWidgets('S04-30 AC1: after switching tab, "Point at my location"\'s '
        'fix opens no form and shows no message; nothing is saved and back '
        'on the Map tab no "Finding" state remains', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      expect(finding, findsOneWidget);
      await switchTab(tester, 'Home');
      await answerWith(tester, map, goodFix);

      expectNothingShown();
      expect(await map.stored(), isEmpty);

      await openMap(tester);
      expectNothingShown();
      expect(finding, findsNothing);
      expect(
        find.widgetWithText(FloatingActionButton, addLabel),
        findsOneWidget,
      );
      // The FAB works again: nothing is left waiting.
      expect(
        tester
            .widget<FloatingActionButton>(
              find.widgetWithText(FloatingActionButton, addLabel),
            )
            .onPressed,
        isNotNull,
      );
      expect(await map.stored(), isEmpty);
    });

    for (final result in const <LocationResult>[
      LocationTimedOut(),
      LocationOff(),
      LocationPermissionDenied(),
    ]) {
      testWidgets('S04-30 AC1: after switching tab, no fix '
          '(${result.runtimeType}) shows no message, there or back on the '
          'Map tab', (tester) async {
        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);

        await pointAtMyLocation(tester);
        await switchTab(tester, 'Entries');
        await answerWith(tester, map, result);
        expectNothingShown();
        await openMap(tester);
        expectNothingShown();
        expect(finding, findsNothing);
      });
    }

    testWidgets('S04-30 AC1: with a screen pushed over the map, the fix opens '
        'no form and shows no message, then or when the screen closes', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      unawaited(routerOf(tester).push(AppRoutes.about));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(AboutScreen), findsOneWidget);

      await answerWith(tester, map, roughFix);
      expectNothingShown();
      expect(find.byType(AboutScreen), findsOneWidget);

      routerOf(tester).pop();
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsNothing);
      expectNothingShown();
      expect(finding, findsNothing);
      expect(await map.stored(), isEmpty);
    });

    testWidgets('S04-30 AC1: with a sheet open over the map, the fix opens no '
        'form', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      final feeder = await map.addPoint(
        property.id,
        'Feeder 1',
        p(30.75, -98.68),
      );
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      map.surface.tapFeature(feeder.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(FeatureSheet), findsOneWidget);

      await answerWith(tester, map, goodFix);
      expectNothingShown();
      expect(find.byType(FeatureSheet), findsOneWidget);

      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
      expectNothingShown();
      expect(finding, findsNothing);
      expect(await map.stored(), hasLength(1));
    });

    testWidgets('S04-30 AC1: while drawing, "Add my position"\'s fix after '
        'switching tab adds no point and shows no message', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      await startDrawing(tester, 'Line');

      await tester.tap(barButton('Add my position'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(finding, findsOneWidget);
      await switchTab(tester, 'Home');
      await answerWith(tester, map, goodFix);
      expectNothingShown();

      await openMap(tester);
      expectNothingShown();
      expect(finding, findsNothing);
      // The drawing goes on, with no point and no accuracy line.
      expect(drawingBar, findsOneWidget);
      expect(map.surface.scene.handles, isEmpty);
      expect(barText(tester, 'drawing-accuracy'), isNull);
      expect(await map.stored(), isEmpty);
    });

    testWidgets('S04-30 AC1: while moving a point, "Use my location"\'s fix '
        'after switching tab opens no "Move … here?" and moves nothing', (
      tester,
    ) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      final feeder = await map.addPoint(
        property.id,
        'Feeder 4',
        p(30.75, -98.67),
      );
      final stored = (await map.stored()).single.geometry;
      await map.pump(tester);
      await openMap(tester);

      map.surface.tapFeature(feeder.id);
      await tester.pumpAndSettle();
      final move = find.descendant(
        of: find.byType(FeatureSheet),
        matching: find.ancestor(
          of: find.text('Move'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      await tester.scrollUntilVisible(
        move,
        100,
        scrollable: find
            .descendant(
              of: find.byType(FeatureSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(move);
      await tester.pumpAndSettle();
      await tester.tap(find.text(MoveTexts.useMyLocation));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(finding, findsOneWidget);

      await switchTab(tester, 'Home');
      await answerWith(tester, map, goodFix);
      expectNothingShown();

      await openMap(tester);
      expectNothingShown();
      expect(finding, findsNothing);
      expect((await map.stored()).single.geometry, stored);
      // Moving goes on, as if the user had canceled the request.
      expect(map.surface.scene.points.single.point, p(30.75, -98.67));
      expect(map.surface.scene.points.single.draggable, isTrue);
    });
  });

  group('S04-30 AC2: a fix that comes while the map shows', () {
    testWidgets('S04-30 AC2: the form opens as today (S03-9)', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      await answerWith(tester, map, goodFix);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.75102, -98.67541'), findsOneWidget);
      expect(find.text('Accurate to about 26 ft'), findsOneWidget);
    });

    testWidgets('S04-30 AC2: back on the Map tab before the fix comes, the '
        'form opens as today', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      await switchTab(tester, 'Home');
      await switchTab(tester, 'Map');
      expect(finding, findsOneWidget);
      await answerWith(tester, map, goodFix);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('Accurate to about 26 ft'), findsOneWidget);
    });
  });

  group("S04-30 AC3: the new-feature route's accuracy", () {
    for (final accuracy in [
      'NaN',
      'Infinity',
      '-Infinity',
      '-1',
      'abc',
      // Over 100 km (D04-9): 1e308 threw while the form built, and 1e300
      // showed a 19-digit number of feet.
      '100000.001',
      '1e300',
      '1e308',
    ]) {
      testWidgets('S04-30 AC3: accuracy=$accuracy counts as no accuracy: no '
          'accuracy line and no warning', (tester) async {
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        await map.pump(tester);

        final link = Uri(
          path: AppRoutes.newMapFeaturePath,
          queryParameters: {
            'propertyId': property.id,
            'geometry': toGeoJson(PointGeometry(p(30.75, -98.67))),
            'accuracy': accuracy,
          },
        ).toString();
        unawaited(routerOf(tester).push(link));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        expect(find.text('30.75000, -98.67000'), findsOneWidget);
        expect(find.byKey(const ValueKey('feature-accuracy')), findsNothing);
        expect(find.textContaining('NaN'), findsNothing);
        expect(find.textContaining('Infinity'), findsNothing);
        expect(find.textContaining('Accurate to about'), findsNothing);
        expect(find.byType(FieldWarning), findsNothing);
      });
    }

    testWidgets("S04-30 AC3: the app's own link still shows its accuracy", (
      tester,
    ) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);

      unawaited(
        routerOf(tester).push(
          AppRoutes.newMapFeature(
            property.id,
            geometry: toGeoJson(PointGeometry(p(30.75, -98.67))),
            accuracyMeters: 8,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Accurate to about 26 ft'), findsOneWidget);
    });

    testWidgets('S04-30 AC3 D04-9: accuracy=100000, the largest kept, shows '
        'its feet and the warning without an error', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);

      final link = Uri(
        path: AppRoutes.newMapFeaturePath,
        queryParameters: {
          'propertyId': property.id,
          'geometry': toGeoJson(PointGeometry(p(30.75, -98.67))),
          'accuracy': '100000',
        },
      ).toString();
      unawaited(routerOf(tester).push(link));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Accurate to about 328,084 ft'), findsOneWidget);
      expect(find.byType(FieldWarning), findsOneWidget);
    });
  });

  group("S04-30 AC4: the drawing's warning beyond 100 ft", () {
    testWidgets('S04-30 AC4: "Add my position" with a fix less accurate than '
        "100 ft shows the drawing's text, and the point is added", (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      await startDrawing(tester, 'Line');

      await tester.tap(barButton('Add my position'));
      await tester.pump();
      await answerWith(tester, map, roughFix);

      expect(barText(tester, 'drawing-accuracy'), 'Accurate to about 160 ft');
      expect(
        find.text(
          'Your position is only accurate to about 160 ft. Tap the map or use '
          '"Add point" to place this point exactly, or keep it.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('save it here anyway'), findsNothing);
      // It never blocks: the point is added and drawing goes on.
      expect(map.surface.scene.handles.single.point, p(30.751024, -98.675413));
      map.surface.tap(p(30.76, -98.67));
      await tester.pump();
      expect(
        tester.widget<ButtonStyleButton>(barButton('Finish')).onPressed,
        isNotNull,
      );
    });

    testWidgets('S04-30 AC4: adding a feature keeps its own text (S03-9 AC2)', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      await answerWith(tester, map, roughFix);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      await tester.ensureVisible(find.byType(FieldWarning));
      expect(
        find.text(
          'Your position is only accurate to about 160 ft. Long-press the map '
          'to place the point exactly, or save it here anyway.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Tap the map or use'), findsNothing);
    });
  });

  group('S05-16: "Go to my location"\'s messages after the Map tab is left', () {
    final goToMyLocation = find.byTooltip('Go to my location');
    final failures = <(LocationResult, String)>[
      (const LocationPermissionDenied(), locationDeniedMessage),
      (const LocationPermissionDeniedForever(), locationDeniedMessage),
      (const LocationOff(), locationOffMessage),
      (const LocationTimedOut(), locationTimeoutMessage),
    ];

    for (final (result, message) in failures) {
      testWidgets('S05-16 AC1: the Map tab left before the answer, a failure '
          '(${result.runtimeType}) shows no message, there or back on the Map '
          'tab', (tester) async {
        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);

        await tester.tap(goToMyLocation);
        await tester.pump();
        expect(map.location.calls, 1);
        await switchTab(tester, 'Home');
        await answerWith(tester, map, result);
        expect(find.text(message), findsNothing);
        expectNothingShown();

        await openMap(tester);
        expect(find.text(message), findsNothing);
        expectNothingShown();
        // Nothing is left waiting: the button asks again.
        await tester.tap(goToMyLocation);
        await tester.pump();
        expect(map.location.calls, 2);
      });

      testWidgets('S05-16 AC2: with the tab still showing, the failure '
          '(${result.runtimeType}) shows its message as today', (tester) async {
        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);

        await tester.tap(goToMyLocation);
        await tester.pump();
        await answerWith(tester, map, result);
        expect(find.text(message), findsOneWidget);
      });
    }

    testWidgets('S05-16 AC1: the tab left and come back before the answer: '
        'the message shows, the map showing as it comes', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await tester.tap(goToMyLocation);
      await tester.pump();
      await switchTab(tester, 'Home');
      await switchTab(tester, 'Map');
      await answerWith(tester, map, const LocationTimedOut());
      expect(find.text(locationTimeoutMessage), findsOneWidget);
    });

    testWidgets('S05-16 AC2: with the tab showing, a position found moves '
        'the camera there and shows the dot, as today', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await tester.tap(goToMyLocation);
      await tester.pump();
      await answerWith(tester, map, goodFix);
      expect(
        map.surface.camera!.moves.last,
        CenterOn(GeoPoint(30.751024, -98.675413), pointZoom),
      );
      expect(map.surface.scene.myLocation, GeoPoint(30.751024, -98.675413));
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('QA S05-16 (round 8)', () {
    final goToMyLocation = find.byTooltip('Go to my location');

    testWidgets('QA S05-16 AC2 (round 8): a position found after the Map tab '
        'is left still moves the camera and shows the dot, with no message, '
        'as before S05-16', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await tester.tap(goToMyLocation);
      await tester.pump();
      await switchTab(tester, 'Home');
      await answerWith(tester, map, goodFix);
      expect(find.byType(SnackBar), findsNothing);

      await openMap(tester);
      expect(
        map.surface.camera!.moves.last,
        CenterOn(GeoPoint(30.751024, -98.675413), pointZoom),
      );
      expect(map.surface.scene.myLocation, GeoPoint(30.751024, -98.675413));
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final (result, message) in <(LocationResult, String)>[
      (const LocationPermissionDenied(), locationDeniedMessage),
      (const LocationTimedOut(), locationTimeoutMessage),
    ]) {
      testWidgets('QA S05-16 AC1 (round 8, reading 4): a failure '
          '(${result.runtimeType}) while a feature\'s sheet covers the map '
          'shows no message, nor once the sheet closes, and the button asks '
          'again', (tester) async {
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        final feeder = await map.addPoint(
          property.id,
          'Feeder 1',
          p(30.75, -98.68),
        );
        await map.pump(tester);
        await openMap(tester);

        await tester.tap(goToMyLocation);
        await tester.pump();
        map.surface.tapFeature(feeder.id);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(FeatureSheet), findsOneWidget);

        await answerWith(tester, map, result);
        expect(find.text(message), findsNothing);
        expect(find.byType(SnackBar), findsNothing);

        Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
        await tester.pumpAndSettle();
        expect(find.text(message), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        await tester.tap(goToMyLocation);
        await tester.pump();
        expect(map.location.calls, 2);
      });
    }
  });
}
