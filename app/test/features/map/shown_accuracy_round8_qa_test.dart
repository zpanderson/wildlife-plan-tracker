// QA round 8, S04-37 AC4 (v0.4.0 observation 14): the edges of a fix's
// accuracy at the drawing bar ("Add my position"), Move's "Use my
// location" and the feature form: the next double above 100,000 shows as
// none; -0.0 and the smallest subnormal show "Accurate to about 0 ft" with
// no warning, never "-0 ft". (The map point row is in
// test/features/properties/shown_accuracy_round8_qa_test.dart.)
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import 'draw_shapes_test.dart' show barButton, barText, startDrawing;
import 'feature_sheet_test.dart' show openFeature, ranch, tapSheetButton;

/// The next double above 100,000.
final double aboveLimit = () {
  final bits = ByteData(8)..setFloat64(0, 100000);
  bits.setInt64(0, bits.getInt64(0) + 1);
  return bits.getFloat64(0);
}();

/// A good fix's accuracies that show as 0 ft.
const zeroFeet = [-0.0, double.minPositive];

LocationFound _fix(double accuracy) => LocationFound(
  latitude: 30.751024,
  longitude: -98.675413,
  accuracyMeters: accuracy,
);

Finder get _anyWarning =>
    find.textContaining('Your position is only accurate to about');

void main() {
  group('QA S04-37 AC4 (round 8): the drawing bar ("Add my position")', () {
    testWidgets('QA S04-37 AC4: a fix of the next double above 100,000 adds '
        'the point with no accuracy line and no warning', (tester) async {
      final (map, _, _) = await ranch();
      map.location.result = _fix(aboveLimit);
      await map.pump(tester);
      await openMapTab(tester);
      await startDrawing(tester, 'Line');

      await tester.tap(barButton('Add my position'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(map.surface.scene.handles, hasLength(1));
      expect(barText(tester, 'drawing-accuracy'), isNull);
      expect(_anyWarning, findsNothing);
      expect(find.textContaining(' ft'), findsNothing);
    });

    for (final accuracy in zeroFeet) {
      testWidgets('QA S04-37 AC4: a fix of $accuracy m shows "Accurate to '
          'about 0 ft" and no warning', (tester) async {
        final (map, _, _) = await ranch();
        map.location.result = _fix(accuracy);
        await map.pump(tester);
        await openMapTab(tester);
        await startDrawing(tester, 'Line');

        await tester.tap(barButton('Add my position'));
        await tester.pumpAndSettle();
        expect(barText(tester, 'drawing-accuracy'), 'Accurate to about 0 ft');
        expect(_anyWarning, findsNothing);
        expect(find.textContaining('-0 ft'), findsNothing);
      });
    }
  });

  group('QA S04-37 AC4 (round 8): Move\'s "Use my location"', () {
    for (final accuracy in [aboveLimit, ...zeroFeet]) {
      testWidgets('QA S04-37 AC4: a fix of $accuracy m asks to move with the '
          'line it should show, no warning, and moves the point', (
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
        final line = find.byKey(const ValueKey('move-accuracy'));
        if (accuracy > 100000) {
          expect(line, findsNothing);
        } else {
          expect(tester.widget<Text>(line).data, 'Accurate to about 0 ft');
        }
        expect(find.byKey(const ValueKey('move-warning')), findsNothing);

        await tester.tap(find.widgetWithText(TextButton, MoveTexts.move));
        await tester.pumpAndSettle();
        expect(
          (await map.row(feeder.id)).geometry,
          '{"type":"Point","coordinates":[-98.675413,30.751024]}',
        );
      });
    }
  });

  group('QA S04-37 AC4 (round 8): the feature form', () {
    for (final accuracy in [aboveLimit, ...zeroFeet]) {
      testWidgets('QA S04-37 AC4: given $accuracy m, the form shows the line '
          'it should and no warning, and nothing throws', (tester) async {
        final (map, property, _) = await ranch();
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
                propertyId: property.id,
                geometry: PointGeometry(GeoPoint(30.751024, -98.675413)),
                accuracyMeters: accuracy,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final line = find.byKey(const ValueKey('feature-accuracy'));
        if (accuracy > 100000) {
          expect(line, findsNothing);
        } else {
          expect(tester.widget<Text>(line).data, 'Accurate to about 0 ft');
        }
        expect(find.byType(FieldWarning), findsNothing);
        expect(_anyWarning, findsNothing);
      });
    }
  });
}
