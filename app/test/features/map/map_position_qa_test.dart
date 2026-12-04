// QA, S04-30: a fix that comes while the map isn't showing (AC1: a dialog
// over a drawing, a failed request under a sheet, the map replaced by
// another screen, tab flips), hand-made `accuracy` values through the route
// (AC3, D04-9), and the drawing's warning in the boundary's and an area's
// drawing (AC4).
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import 'add_point_test.dart'
    show PointTestApp, navTab, openMap, p, pointAtMyLocation;
import 'draw_shapes_test.dart'
    show barButton, barText, drawingBar, startDrawing;

const _goodFix = LocationFound(
  latitude: 30.751024,
  longitude: -98.675413,
  accuracyMeters: 8,
);

const _roughFix = LocationFound(
  latitude: 30.751024,
  longitude: -98.675413,
  accuracyMeters: 48.77,
);

const _drawingWarning =
    'Your position is only accurate to about 160 ft. Tap the map or use '
    '"Add point" to place this point exactly, or keep it.';

Finder get _finding => find.text(findingPositionText);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _answer(
  WidgetTester tester,
  PointTestApp map,
  LocationResult result,
) async {
  map.location.answer(result);
  await _settle(tester);
  await tester.pumpAndSettle();
}

void _expectNothingShown() {
  expect(find.byType(FeatureFormScreen), findsNothing);
  expect(find.textContaining('here?'), findsNothing);
  expect(find.byType(SnackBar), findsNothing);
}

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first));

Future<void> _addMyPosition(WidgetTester tester) async {
  await tester.ensureVisible(barButton('Add my position'));
  await tester.pumpAndSettle();
  await tester.tap(barButton('Add my position'));
  await _settle(tester);
}

/// Opens the new-feature route with a hand-made `accuracy` [value].
Future<void> _openLink(
  WidgetTester tester,
  String propertyId,
  String value,
) async {
  final link = Uri(
    path: AppRoutes.newMapFeaturePath,
    queryParameters: {
      'propertyId': propertyId,
      'geometry': toGeoJson(PointGeometry(p(30.75, -98.67))),
      'accuracy': value,
    },
  ).toString();
  unawaited(_router(tester).push(link));
  await tester.pumpAndSettle();
}

void main() {
  group("QA S04-30 AC1: a fix that comes while the map isn't showing", () {
    testWidgets('QA S04-30 AC1: while drawing, with "Discard this drawing?" '
        'open when "Add my position"\'s fix comes, no point and no message; '
        '"Keep drawing" goes back to the drawing as it was (reading 4)', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      await startDrawing(tester, 'Line');
      map.surface.tap(p(30.76, -98.67));
      await tester.pump();
      expect(map.surface.scene.handles, hasLength(1));

      await _addMyPosition(tester);
      expect(_finding, findsOneWidget);
      // "Cancel" stays enabled while the phone looks; with a point it asks.
      await tester.tap(barButton('Cancel'));
      await _settle(tester);
      expect(find.text(DrawingTexts.discardTitle), findsOneWidget);

      await _answer(tester, map, _goodFix);
      _expectNothingShown();
      expect(find.text(DrawingTexts.discardTitle), findsOneWidget);

      await tester.tap(find.text(DrawingTexts.keepDrawing));
      await tester.pumpAndSettle();
      expect(drawingBar, findsOneWidget);
      expect(map.surface.scene.handles, hasLength(1));
      expect(map.surface.scene.handles.single.point, p(30.76, -98.67));
      expect(barText(tester, 'drawing-accuracy'), isNull);
      expect(_finding, findsNothing);
      _expectNothingShown();
      expect(
        tester
            .widget<ButtonStyleButton>(barButton('Add my position'))
            .onPressed,
        isNotNull,
      );
      expect(await map.stored(), isEmpty);
    });

    testWidgets('QA S04-30 AC1: a failed request (location off) that ends '
        "while a feature's sheet is open shows no message, then or after the "
        'sheet closes (reading 2)', (tester) async {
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
      await _settle(tester);
      expect(find.byType(FeatureSheet), findsOneWidget);

      await _answer(tester, map, const LocationOff());
      _expectNothingShown();
      expect(find.text(locationOffMessage), findsNothing);

      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
      _expectNothingShown();
      expect(find.text(locationOffMessage), findsNothing);
      expect(_finding, findsNothing);
    });

    testWidgets('QA S04-30 AC1: Map, Home, Map, then Entries before the fix: '
        'it is dropped, as the map is not showing when it comes', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      for (final tab in ['Home', 'Map', 'Entries']) {
        await tester.tap(navTab(tab));
        await _settle(tester);
      }
      await _answer(tester, map, _goodFix);
      _expectNothingShown();
      await openMap(tester);
      _expectNothingShown();
      expect(_finding, findsNothing);
      expect(await map.stored(), isEmpty);
    });

    testWidgets('QA S04-30 AC1 (stand-in for the overview): when the Map tab '
        "builds something else than the property's map before the fix comes "
        '(its only property deleted, say by sync), no form opens and nothing '
        'is saved', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      expect(_finding, findsOneWidget);
      await (map.app.db.update(
        map.app.db.properties,
      )..where((row) => row.id.equals(property.id))).write(
        PropertiesCompanion(deletedAt: Value(DateTime.utc(2026, 12, 4))),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add a property to get started'), findsOneWidget);

      await _answer(tester, map, _goodFix);
      _expectNothingShown();
      expect(_finding, findsNothing);
      expect(await map.stored(), isEmpty);
    });

    testWidgets('QA S04-30 AC2: with the map showing, a failed request still '
        "shows S03-9 AC3's message", (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      await pointAtMyLocation(tester);
      await _answer(tester, map, const LocationOff());
      expect(find.text(locationOffMessage), findsOneWidget);
    });

    testWidgets('QA S04-30 AC2: while drawing with the map showing, "Add my '
        'position" still adds the point', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      await startDrawing(tester, 'Area');

      await _addMyPosition(tester);
      await _answer(tester, map, _goodFix);
      expect(map.surface.scene.handles.single.point, p(30.751024, -98.675413));
      expect(barText(tester, 'drawing-accuracy'), 'Accurate to about 26 ft');
    });
  });

  group('QA S04-30 AC3: hand-made accuracy values through the route', () {
    for (final value in ['1e400', '+Infinity', '-NaN', '', '   ', '-0.5']) {
      testWidgets('QA S04-30 AC3: accuracy="$value" opens the form with no '
          'accuracy line and no warning', (tester) async {
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        await map.pump(tester);
        await _openLink(tester, property.id, value);

        expect(tester.takeException(), isNull);
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('feature-accuracy')), findsNothing);
        expect(find.textContaining('NaN'), findsNothing);
        expect(find.textContaining('Infinity'), findsNothing);
        expect(find.textContaining('Accurate to about'), findsNothing);
        expect(find.byType(FieldWarning), findsNothing);
      });
    }

    testWidgets('QA S04-30 AC3: accuracy="-0" is zero: "Accurate to about 0 '
        'ft", never "-0", and no warning', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);
      await _openLink(tester, property.id, '-0');

      expect(tester.takeException(), isNull);
      expect(find.text('Accurate to about 0 ft'), findsOneWidget);
      expect(find.textContaining('-0'), findsNothing);
      expect(find.byType(FieldWarning), findsNothing);
    });

    testWidgets('QA S04-30 AC3 D04-9: accuracy="1e308" (finite, 0 or more) '
        'opens the form without an error', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);
      await _openLink(tester, property.id, '1e308');

      expect(tester.takeException(), isNull);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.75000, -98.67000'), findsOneWidget);
    }, skip: true);

    testWidgets('QA S04-30 AC3: today, accuracy="1e308" throws while the form '
        'builds (D04-9; delete with the fix)', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);
      await _openLink(tester, property.id, '1e308');

      expect(tester.takeException(), isUnsupportedError);
    });
  });

  group("QA S04-30 AC4: the drawing's warning in every drawing", () {
    for (final label in ['Property boundary', 'Area']) {
      testWidgets('QA S04-30 AC4: "$label": "Add my position" with a fix '
          "less accurate than 100 ft shows the drawing's text, and the point "
          'is added', (tester) async {
        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);
        await startDrawing(tester, label);
        expect(drawingBar, findsOneWidget);

        await _addMyPosition(tester);
        await _answer(tester, map, _roughFix);

        expect(find.text(_drawingWarning), findsOneWidget);
        expect(find.textContaining('save it here anyway'), findsNothing);
        expect(barText(tester, 'drawing-accuracy'), 'Accurate to about 160 ft');
        expect(
          map.surface.scene.handles.single.point,
          p(30.751024, -98.675413),
        );
        expect(
          tester.widget<ButtonStyleButton>(barButton('Undo')).onPressed,
          isNotNull,
        );
      });
    }
  });
}
