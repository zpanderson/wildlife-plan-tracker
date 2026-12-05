// QA round 3, S04-30 AC3 (D04-9 retest): hand-made `accuracy` values over
// 100 km through the new-feature route open the form as no accuracy, the
// form saves, and the limit itself is kept and shown in feet.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';

import 'add_point_test.dart' show PointTestApp, choose, p, save, typeField;

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first));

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

void _expectNoAccuracy(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.byType(FeatureFormScreen), findsOneWidget);
  expect(find.text('30.75000, -98.67000'), findsOneWidget);
  expect(find.byKey(const ValueKey('feature-accuracy')), findsNothing);
  expect(find.textContaining('Accurate to about'), findsNothing);
  expect(find.textContaining('accurate to about'), findsNothing);
  expect(find.textContaining('NaN'), findsNothing);
  expect(find.textContaining('Infinity'), findsNothing);
  expect(find.byType(FieldWarning), findsNothing);
}

void main() {
  group('QA S04-30 AC3 D04-9 (round 3): over 100 km through the route', () {
    for (final value in [
      '1e308',
      '1e300',
      '1e21',
      '100000.001',
      '1.7976931348623157e308',
    ]) {
      testWidgets('QA S04-30 AC3 D04-9: accuracy="$value" opens the form '
          'without an error, as no accuracy: no accuracy line and no '
          'warning', (tester) async {
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        await map.pump(tester);
        await _openLink(tester, property.id, value);
        _expectNoAccuracy(tester);
      });
    }

    testWidgets('QA S04-30 AC3 D04-9: with accuracy="1e308" the form saves '
        'the point as with no accuracy (it never blocks)', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);
      await _openLink(tester, property.id, '1e308');
      _expectNoAccuracy(tester);

      await choose(tester, typeField, 'Gate');
      await save(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(FeatureFormScreen), findsNothing);
      final stored = await map.stored();
      expect(stored, hasLength(1));
      expect(stored.single.propertyId, property.id);
    });

    for (final value in ['100000', '1e5', '100000.0']) {
      testWidgets('QA S04-30 AC3 D04-9: accuracy="$value", the limit, is '
          'kept: "Accurate to about 328,084 ft" and the warning in the same '
          'feet', (tester) async {
        final map = PointTestApp();
        final property = await map.property('Rocking R');
        await map.pump(tester);
        await _openLink(tester, property.id, value);

        expect(tester.takeException(), isNull);
        expect(find.text('Accurate to about 328,084 ft'), findsOneWidget);
        expect(find.byType(FieldWarning), findsOneWidget);
        expect(
          find.textContaining(
            'Your position is only accurate to about 328,084 ft.',
          ),
          findsOneWidget,
        );
      });
    }
  });
}
