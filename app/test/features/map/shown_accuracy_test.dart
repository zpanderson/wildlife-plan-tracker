// S04-37 AC4 (v0.4.0 observation 14): an accuracy over the limit that
// reaches the drawing bar ("Add my position"), Move's "Use my location" or
// the feature form shows no accuracy line and no rough-position warning,
// as a fix with no accuracy does (S03-9's choice 3), and nothing throws.
// An accuracy up to the limit shows as today, with its warning. (The map
// point row's case is in test/features/properties/shown_accuracy_test.dart.)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import 'add_point_test.dart' show addFab;
import 'draw_shapes_test.dart' show barButton, barText, startDrawing;
import 'feature_sheet_test.dart' show openFeature, ranch, tapSheetButton;

/// Accuracies over the limit (100,000 m): Android's largest (a float),
/// and the story's 1e308 and 1e300.
const _overLimit = [100000.001, 3.4028234663852886e38, 1e300, 1e308];

LocationFound _fix(double accuracy) => LocationFound(
  latitude: 30.751024,
  longitude: -98.675413,
  accuracyMeters: accuracy,
);

Finder get _anyWarning =>
    find.textContaining('Your position is only accurate to about');

void main() {
  group('S04-37 AC4: the drawing bar ("Add my position")', () {
    for (final accuracy in _overLimit) {
      testWidgets('S04-37 AC4: a fix of $accuracy m adds the point with no '
          'accuracy line and no warning, and nothing throws', (tester) async {
        final (map, _, _) = await ranch();
        map.location.result = _fix(accuracy);
        await map.pump(tester);
        await openMapTab(tester);
        await startDrawing(tester, 'Line');

        await tester.tap(barButton('Add my position'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          map.surface.scene.handles.single.point,
          gp(30.751024, -98.675413),
        );
        expect(barText(tester, 'drawing-accuracy'), isNull);
        expect(_anyWarning, findsNothing);
        expect(find.textContaining(' ft'), findsNothing);
      });
    }

    testWidgets('S04-37 AC4: a fix at the limit shows its line and warning '
        'as today', (tester) async {
      final (map, _, _) = await ranch();
      map.location.result = _fix(100000);
      await map.pump(tester);
      await openMapTab(tester);
      await startDrawing(tester, 'Line');

      await tester.tap(barButton('Add my position'));
      await tester.pumpAndSettle();
      expect(
        barText(tester, 'drawing-accuracy'),
        'Accurate to about 328,084 ft',
      );
      expect(
        find.text(
          'Your position is only accurate to about 328,084 ft. Tap the map or '
          'use "Add point" to place this point exactly, or keep it.',
        ),
        findsOneWidget,
      );
    });
  });

  group('S04-37 AC4: Move\'s "Use my location"', () {
    for (final accuracy in _overLimit) {
      testWidgets('S04-37 AC4: a fix of $accuracy m asks "Move Feeder 4 '
          'here?" with no accuracy line and no warning, and moves it', (
        tester,
      ) async {
        final (map, property, _) = await ranch();
        final feeder = await map.feeder(
          property.id,
          'Feeder 4',
          at: gp(30.75, -98.67),
        );
        map.location.result = _fix(accuracy);
        await map.pump(tester);
        await openMapTab(tester);

        await openFeature(tester, map, feeder.id);
        await tapSheetButton(tester, 'Move');
        await tester.tap(find.text(MoveTexts.useMyLocation));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Move Feeder 4 here?'), findsOneWidget);
        expect(find.text('30.75102, -98.67541'), findsOneWidget);
        expect(find.byKey(const ValueKey('move-accuracy')), findsNothing);
        expect(find.byKey(const ValueKey('move-warning')), findsNothing);

        await tester.tap(find.widgetWithText(TextButton, MoveTexts.move));
        await tester.pumpAndSettle();
        expect(
          (await map.row(feeder.id)).geometry,
          '{"type":"Point","coordinates":[-98.675413,30.751024]}',
        );
      });
    }

    testWidgets('S04-37 AC4: a fix at the limit shows its line and warning '
        'as today', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.75, -98.67),
      );
      map.location.result = _fix(100000);
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Move');
      await tester.tap(find.text(MoveTexts.useMyLocation));
      await tester.pumpAndSettle();
      expect(find.text('Accurate to about 328,084 ft'), findsOneWidget);
      expect(find.byKey(const ValueKey('move-warning')), findsOneWidget);
    });
  });

  group('S04-37 AC4: the feature form', () {
    /// The form for a new point at 30.75102, -98.67541 with [accuracy],
    /// given to the screen itself (the route already reads one over the
    /// limit as none, S04-30 AC3).
    Future<void> pumpForm(
      WidgetTester tester,
      FeatureTestApp map,
      String propertyId,
      double accuracy,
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
          ],
          child: MaterialApp(
            home: FeatureFormScreen.add(
              propertyId: propertyId,
              geometry: PointGeometry(GeoPoint(30.751024, -98.675413)),
              accuracyMeters: accuracy,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final accuracy in _overLimit) {
      testWidgets('S04-37 AC4: given $accuracy m, the form shows the point '
          'with no accuracy line and no warning, and nothing throws', (
        tester,
      ) async {
        final (map, property, _) = await ranch();
        await pumpForm(tester, map, property.id, accuracy);
        expect(tester.takeException(), isNull);
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        expect(find.text('30.75102, -98.67541'), findsOneWidget);
        expect(find.byKey(const ValueKey('feature-accuracy')), findsNothing);
        expect(find.byType(FieldWarning), findsNothing);
        expect(_anyWarning, findsNothing);
      });
    }

    testWidgets('S04-37 AC4: given the limit, the form shows its line and '
        'warning as today', (tester) async {
      final (map, property, _) = await ranch();
      await pumpForm(tester, map, property.id, 100000);
      expect(find.text('Accurate to about 328,084 ft'), findsOneWidget);
      expect(
        find.text(
          'Your position is only accurate to about 328,084 ft. Long-press the '
          'map to place the point exactly, or save it here anyway.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S04-37 AC4: "Point at my location" with a fix of 1e308 m '
        'opens the form with no accuracy line and no warning', (tester) async {
      final (map, _, _) = await ranch();
      map.location.result = _fix(1e308);
      await map.pump(tester);
      await openMapTab(tester);

      await tester.tap(addFab);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtMyLocation));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.75102, -98.67541'), findsOneWidget);
      expect(find.byKey(const ValueKey('feature-accuracy')), findsNothing);
      expect(_anyWarning, findsNothing);
    });
  });
}
