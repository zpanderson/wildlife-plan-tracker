// QA for the "Visible acres" screen (features/map/visible_acres_screen.dart;
// S07-6 AC2, AC6): measurements or a route that can't be read, a line this
// build can't read, a point reached by a typed link, and the miles advice
// only under the measurement in effect today.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/route_visibility.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';

import '../../support/feature_helpers.dart';
import '../../support/route_visibility_helpers.dart';

/// Measurements that can't be read.
class _UnreadableMeasurements extends RouteVisibilityRepository {
  _UnreadableMeasurements(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  @override
  Stream<List<RouteVisibilityInfo>> watchMeasurementsFor(String featureId) =>
      Stream.error(StateError('measurements unreadable'));
}

void main() {
  group('QA S07-6 AC2 (round 4): what the screen can\'t read', () {
    testWidgets('QA S07-6 AC2 (round 4): measurements that can\'t be read '
        'say "This feature couldn\'t be loaded." on the screen', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.pump(
        tester,
        overrides: [
          routeVisibilityRepositoryProvider.overrideWithValue(
            _UnreadableMeasurements(ranch.db, clock: ranch.map.app.clock),
          ),
        ],
      );
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(visibleAcresScreen, findsOneWidget);
      expect(find.text("This feature couldn't be loaded."), findsOneWidget);
      expect(find.text('Add a measurement'), findsNothing);
    });

    testWidgets('QA S07-6 AC2 (round 4): a route that can\'t be read says '
        '"This feature couldn\'t be loaded." on the screen', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.pump(
        tester,
        overrides: [
          routeFeatureProvider.overrideWith(
            (ref, id) => Stream.error(StateError('route unreadable')),
          ),
        ],
      );
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(find.text("This feature couldn't be loaded."), findsOneWidget);
      expect(find.text('In effect now'), findsNothing);
    });

    testWidgets('QA S07-6 AC2 (round 4): a line this build can\'t read shows '
        'its name and measurements, and no "The map\'s line is …"', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420, miles: 9.9);
      const unreadable = '{"type":"Spline","coordinates":[]}';
      await ranch.db.customStatement(
        'UPDATE map_features SET geometry = ? WHERE id = ?',
        [unreadable, ranch.route.id],
      );
      await ranch.db.customStatement(
        'UPDATE map_feature_placements SET geometry = ? '
        'WHERE map_feature_id = ?',
        [unreadable, ranch.route.id],
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(tester.takeException(), isNull);
      expect(find.text('North Loop'), findsOneWidget);
      expect(find.textContaining("The map's line is"), findsNothing);
      expect(
        find.descendant(
          of: measurementRow(first.id),
          matching: find.text('From the beginning · 420.00 visible acres'),
        ),
        findsOneWidget,
      );
      // No line to compare its 9.90 miles with: no miles advice.
      expect(
        find.byKey(const ValueKey('measurement-miles-advice')),
        findsNothing,
      );
    });

    testWidgets('QA S07-6 AC2 (round 4): a point reached by a typed link '
        'shows its name and no line; "Add a measurement"\'s Save is refused '
        '"The measurement couldn\'t be saved." and writes nothing', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final feeder = await ranch.map.feeder(ranch.property.id, 'Feeder 2');
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(feeder.id));

      expect(find.text('Feeder 2'), findsOneWidget);
      expect(find.textContaining("The map's line is"), findsNothing);
      await tester.tap(find.text('Add a measurement'));
      await tester.pumpAndSettle();
      expect(measurementEditor, findsOneWidget);
      await tester.enterText(acresField, '420');
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text("The measurement couldn't be saved."), findsOneWidget);
      expect(measurementEditor, findsOneWidget);
      expect(fieldText(tester, acresField), '420');
      expect(
        await tester.runAsync(
          () => ranch.measurements.measurementsFor(feeder.id),
        ),
        isEmpty,
      );
    });
  });

  group('QA S07-6 AC6 (round 4): the miles advice', () {
    testWidgets('QA S07-6 AC6 (round 4): only the measurement in effect '
        'today is compared: with no miles on it, an older one 2.5 miles off '
        'says nothing', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420, miles: 9.9);
      await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(find.text('9.90 miles driven'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('measurement-miles-advice')),
        findsNothing,
      );
      expect(find.textContaining('this measurement says'), findsNothing);
    });

    testWidgets('QA S07-6 AC6 (round 4): a measurement dated after today\'s '
        'redraw is compared with the redrawn line, and the route-changed '
        'advice is gone', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.redraw('2026-10-01', routeLine(5, longitude: -98.45));
      // Measured on the new line on Nov 1, at the old line's 7.42 miles.
      await ranch.measure(300, from: DateTime.utc(2026, 11, 1), miles: 7.42);
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(find.textContaining('The route changed on'), findsNothing);
      expect(
        find.textContaining('this measurement says 7.42.'),
        findsOneWidget,
      );
    });
  });
}
