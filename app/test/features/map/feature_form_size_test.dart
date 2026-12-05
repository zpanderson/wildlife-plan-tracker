// S04-33 AC2: the feature form works out its "Size" once per shape, not at
// each rebuild, so typing in Name doesn't run an area's shape checks again
// (observation 217). The checks are counted through the form's seam,
// `shapeSizeLabelProvider`.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import 'add_point_test.dart' show choose, nameField, typeField;

/// The text under "Size".
String measureOf(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('feature-measure'))).data!;

/// Opens the new feature form for [shape] on "Rocking R", with the seam
/// counting each shape it works out a size for in [checked].
Future<void> openForm(
  WidgetTester tester,
  Geometry shape,
  List<Geometry?> checked,
) async {
  final map = FeatureTestApp();
  final property = await map.property('Rocking R');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(
          tiles: map.tiles,
          surface: map.surface,
          location: map.location,
        ),
        shapeSizeLabelProvider.overrideWithValue((shape) {
          checked.add(shape);
          return shapeSizeLabel(shape);
        }),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await pushTo(
    tester,
    AppRoutes.newMapFeature(property.id, geometry: toGeoJson(shape)),
  );
  expect(find.byType(FeatureFormScreen), findsOneWidget);
}

/// Types [text] into the field one letter at a time, as a user does.
Future<void> typeLetters(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  for (var i = 1; i <= text.length; i++) {
    await tester.enterText(field, text.substring(0, i));
    await tester.pump();
  }
}

void main() {
  group('S04-33 AC2: "Size" worked out once per shape', () {
    testWidgets('S04-33 AC2: an area\'s form runs the shape checks once; '
        'typing in Name and Notes and choosing a type don\'t run them '
        'again', (tester) async {
      final checked = <Geometry?>[];
      await openForm(tester, rectangle, checked);
      expect(measureOf(tester), '264.3 acres');
      expect(checked, [rectangle]);

      await typeLetters(tester, nameField, 'North plot');
      await typeLetters(
        tester,
        find.widgetWithText(TextFormField, 'Notes'),
        'Disked in March',
      );
      // A choice rebuilds the whole form (setState).
      await choose(tester, typeField, 'Food plot');
      await typeLetters(tester, nameField, 'South plot');
      expect(measureOf(tester), '264.3 acres');
      expect(checked, [rectangle], reason: 'once, whatever rebuilds');
    });

    testWidgets('S04-33 AC2: a line\'s form works out its length once', (
      tester,
    ) async {
      final checked = <Geometry?>[];
      await openForm(tester, route, checked);
      final length = measureOf(tester);
      expect(length, shapeSizeLabel(route));
      expect(checked, [route]);
      await choose(tester, typeField, 'Fence');
      await typeLetters(tester, nameField, 'East fence');
      expect(measureOf(tester), length);
      expect(checked, [route]);
    });

    testWidgets('S04-33 AC2: a point\'s form has no "Size" and works out '
        'none', (tester) async {
      final checked = <Geometry?>[];
      await openForm(tester, PointGeometry(gp(30.0, -98.0)), checked);
      expect(find.byKey(const ValueKey('feature-size')), findsNothing);
      await typeLetters(tester, nameField, 'Feeder');
      expect(checked, isEmpty);
    });
  });

  group('S04-33 AC2: shapeSizeLabel', () {
    test('S04-33 AC2: an area\'s acreage (its full check), a line\'s length, '
        'and nothing for a point or no shape', () {
      expect(shapeSizeLabel(rectangle), '264.3 acres');
      expect(shapeSizeLabel(route), lengthLabel(lengthMeters(route)));
      expect(
        shapeSizeLabel(
          AreaGeometry.ring([
            gp(30.00, -98.00),
            gp(30.01, -97.99),
            gp(30.01, -98.00),
            gp(30.00, -97.99),
          ]),
        ),
        acresLabel(null),
        reason: "a bow-tie: \"Can't be measured\"",
      );
      expect(shapeSizeLabel(PointGeometry(gp(30.0, -98.0))), isNull);
      expect(shapeSizeLabel(null), isNull);
    });
  });
}
