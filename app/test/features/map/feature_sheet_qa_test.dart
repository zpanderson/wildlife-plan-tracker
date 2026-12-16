// QA for the feature sheet (features/map/feature_sheet.dart). S07-6 AC1 and
// AC6, round 4: a route's visible acres line for a stored date that isn't
// a real date, which date a link with a date reads, the route-changed
// advice on a map on a date, and measurements that can't be read.
//
// Round 6 (2026-12-16), D07-3's retest: measurements that become
// unreadable after the sheet showed the route's line.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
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

/// Measurements read as stored until [breakNow], then unreadable.
class _BreaksLater extends RouteVisibilityRepository {
  _BreaksLater(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  final _errors = StreamController<List<RouteVisibilityInfo>>.broadcast();

  void breakNow() => _errors.addError(StateError('unreadable now'));

  @override
  Stream<List<RouteVisibilityInfo>> watchMeasurementsFor(String featureId) {
    final out = StreamController<List<RouteVisibilityInfo>>();
    final rows = super
        .watchMeasurementsFor(featureId)
        .listen(out.add, onError: out.addError);
    final errors = _errors.stream.listen(out.add, onError: out.addError);
    out.onCancel = () async {
      await rows.cancel();
      await errors.cancel();
    };
    return out.stream;
  }
}

void main() {
  group('QA S07-6 AC1 (round 4): the sheet\'s line', () {
    testWidgets('QA S07-6 AC1 (round 4, observation 7): a stored date that '
        'isn\'t a real date reads "400.00 visible acres, from 2026-02-30", '
        'never "from the beginning"', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final odd = await ranch.measure(400, from: DateTime.utc(2026, 2, 1));
      await ranch.db.customStatement(
        "UPDATE route_visibility SET effective_from = '2026-02-30' "
        'WHERE id = ?',
        [odd.id],
      );
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(sheetAcresText(tester), '400.00 visible acres, from 2026-02-30');
    });

    testWidgets('QA S07-6 AC1 (round 4): a link with a date to a route that '
        'stood the same then opens today\'s sheet, which reads today', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 10, 1));
      await ranch.pump(tester);
      final link = AppRoutes.mapFeature(
        ranch.property.id,
        ranch.route.id,
        on: DateTime.utc(2026, 9, 15),
      );

      await goTo(tester, link);
      expect(featureSheet, findsOneWidget);
      expect(sheetAcresText(tester), '380.00 visible acres, from Oct 1, 2026');
    });

    testWidgets('QA S07-6 AC1 (round 4): a link with a date to a route '
        'redrawn since reads that date\'s measurement', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 10, 1));
      await ranch.redraw('2026-10-01', routeLine(7.9, longitude: -98.45));
      await ranch.pump(tester);

      await goTo(
        tester,
        AppRoutes.mapFeature(
          ranch.property.id,
          ranch.route.id,
          on: DateTime.utc(2026, 9, 15),
        ),
      );
      expect(featureSheet, findsOneWidget);
      expect(
        sheetAcresText(tester),
        '420.00 visible acres, from the beginning',
      );
    });

    testWidgets('QA S07-6 AC1 (round 4): a measurement from Jan 1 isn\'t read '
        'on the Dec 31 before it', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 1, 1));
      await ranch.redraw('2026-01-01', routeLine(7.9, longitude: -98.45));
      await ranch.pump(tester);

      await goTo(
        tester,
        AppRoutes.mapFeature(
          ranch.property.id,
          ranch.route.id,
          on: DateTime.utc(2025, 12, 31),
        ),
      );
      expect(
        sheetAcresText(tester),
        '420.00 visible acres, from the beginning',
      );
    });
  });

  group('QA S07-6 AC6 (round 4): the sheet\'s advice', () {
    testWidgets('QA S07-6 AC6 (round 4): "The route changed on …" shows on '
        'the map on a date before the change too', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.redraw('2026-10-01', routeLine(7.9, longitude: -98.45));
      await ranch.pump(tester);

      await goTo(
        tester,
        AppRoutes.mapFeature(
          ranch.property.id,
          ranch.route.id,
          on: DateTime.utc(2026, 9, 15),
        ),
      );
      expect(featureSheet, findsOneWidget);
      expect(
        inFeatureSheet(
          find.text(
            'The route changed on Oct 1, 2026, after its visible acres were '
            'measured. Measure again.',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('QA S07-6 AC1 (round 4): measurements that can\'t be read', () {
    testWidgets('QA S07-6 AC1 (round 4, D07-3): a spotlight route whose '
        'measurements can\'t be read says "This feature couldn\'t be '
        'loaded." on its sheet', (tester) async {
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
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(featureSheet, findsOneWidget);
      expect(
        inFeatureSheet(find.text("This feature couldn't be loaded.")),
        findsOneWidget,
      );
    });

    testWidgets('QA S07-6 AC1 (round 6, D07-3 retest): measurements that '
        'become unreadable after the line showed: the line says "This '
        'feature couldn\'t be loaded.", "Visible acres" goes, the rest of '
        'the sheet stays', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final measurements = _BreaksLater(ranch.db, clock: ranch.map.app.clock);
      await ranch.pump(
        tester,
        overrides: [
          routeVisibilityRepositoryProvider.overrideWithValue(measurements),
        ],
      );
      await openSheetOf(tester, ranch.map, ranch.route.id);
      expect(
        sheetAcresText(tester),
        '420.00 visible acres, from the beginning',
      );
      expect(sheetAcresButton, findsOneWidget);

      measurements.breakNow();
      await tester.pumpAndSettle();
      expect(sheetAcresText(tester), "This feature couldn't be loaded.");
      expect(sheetAcresButton, findsNothing);
      expect(inFeatureSheet(find.text('North Loop')), findsWidgets);
      expect(
        inFeatureSheet(find.text("This feature couldn't be loaded.")),
        findsOneWidget,
      );
    });
  });
}
