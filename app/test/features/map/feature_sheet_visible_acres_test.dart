// S07-6 AC1, AC6, AC9: a route's visible acres on its sheet on the Map
// tab: the line for the measurement in effect on the date the map shows
// the route for, the "Visible acres" button beside "Where it's been", the
// advice when the route changed after it was measured, and the buttons on
// a small screen with large text (D47).
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

import '../../support/feature_helpers.dart';
import '../../support/route_visibility_helpers.dart';

/// Measurements that can't be read: an `Exception`, as drift's failures
/// are (the sprint's test rule).
class _UnreadableMeasurements extends RouteVisibilityRepository {
  _UnreadableMeasurements(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  @override
  Stream<List<RouteVisibilityInfo>> watchMeasurementsFor(String featureId) =>
      Stream.error(Exception('measurements unreadable'));
}

void main() {
  group('S07-6 AC1: a spotlight route\'s sheet', () {
    testWidgets('S07-6 AC1: with no measurement, "Visible acres not '
        'measured yet" and the "Visible acres" button beside "Where it\'s '
        'been"', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(sheetAcresText(tester), 'Visible acres not measured yet');
      expect(sheetAcresButton, findsOneWidget);
      expect(
        find.descendant(
          of: sheetAcresButton,
          matching: find.text('Visible acres'),
        ),
        findsOneWidget,
      );
      // Beside "Where it's been" ("History" since S09-2): the next button in
      // the same row of buttons (a Row since S09-2, M2).
      final places = find.byKey(const ValueKey('feature-sheet-where-its-been'));
      final wrap = find.ancestor(of: places, matching: find.byType(Row)).first;
      expect(
        find.descendant(of: wrap, matching: sheetAcresButton),
        findsOneWidget,
      );
    });

    testWidgets('S07-6 AC1: today\'s map names the measurement in effect '
        'today: "380.00 visible acres, from Sep 1, 2026"', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(sheetAcresText(tester), '380.00 visible acres, from Sep 1, 2026');
    });

    testWidgets('S07-6 AC1: from the beginning: "420.00 visible acres, from '
        'the beginning"', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(
        sheetAcresText(tester),
        '420.00 visible acres, from the beginning',
      );
    });

    testWidgets('S07-6 AC1: a past year\'s map names the measurement in '
        'effect on its last day', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      await MapFilterStore(ranch.map.app.settings)
          .save(ranch.property.id, MapFilter(year: 2025, onlyWithWork: false));
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(
        sheetAcresText(tester),
        '420.00 visible acres, from the beginning',
      );
    });

    testWidgets('S07-6 AC1: the map on an earlier date names the measurement '
        'in effect that day', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      // Redrawn since, so a link to Aug 10 visits that day's map.
      await ranch.redraw('2026-10-01', routeLine(7.9, longitude: -98.45));
      await ranch.pump(tester);
      await goTo(
        tester,
        AppRoutes.mapFeature(
          ranch.property.id,
          ranch.route.id,
          on: DateTime.utc(2026, 8, 10),
        ),
      );

      expect(featureSheet, findsOneWidget);
      expect(
        sheetAcresText(tester),
        '420.00 visible acres, from the beginning',
      );
    });

    testWidgets('S07-6 AC1: the line follows a measurement saved while the '
        'sheet is open', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);
      expect(sheetAcresText(tester), 'Visible acres not measured yet');

      await tester.runAsync(() => ranch.measure(420));
      await tester.pumpAndSettle();
      expect(
        sheetAcresText(tester),
        '420.00 visible acres, from the beginning',
      );
    });

    testWidgets('S07-6 AC1: "Visible acres" opens the route\'s screen over '
        'the sheet, and Back returns to it', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      await tapInSheet(tester, sheetAcresButton);
      expect(visibleAcresScreen, findsOneWidget);
      expect(find.text('North Loop'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(visibleAcresScreen, findsNothing);
      expect(featureSheet, findsOneWidget);
    });
  });

  group('S07-6 AC1: other lines, points and areas', () {
    testWidgets('S07-6 AC1: a road shows neither until it has a live '
        'measurement, then both', (tester) async {
      final ranch = await RouteRanch.make();
      final road = await ranch.addLine('Creek Road');
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, road.id);

      expect(sheetAcresLine, findsNothing);
      expect(sheetAcresButton, findsNothing);

      final measured = await tester.runAsync(
        () => ranch.measure(150, featureId: road.id),
      );
      await tester.pumpAndSettle();
      expect(
        sheetAcresText(tester),
        '150.00 visible acres, from the beginning',
      );
      expect(sheetAcresButton, findsOneWidget);

      // Deleted, it has none again.
      await tester.runAsync(() => ranch.measurements.softDelete(measured!.id));
      await tester.pumpAndSettle();
      expect(sheetAcresLine, findsNothing);
      expect(sheetAcresButton, findsNothing);
    });

    testWidgets('S07-6 AC1: a point and an area never show them', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final feeder = await ranch.map.feeder(ranch.property.id, 'Feeder 1');
      final plot = await ranch.map.add(
        ranch.property.id,
        'North plot',
        rectangle,
        type: MapFeatureType.foodPlot,
      );
      await ranch.pump(tester);
      for (final id in [feeder.id, plot.id]) {
        await openSheetOf(tester, ranch.map, id);
        expect(featureSheet, findsOneWidget);
        expect(sheetAcresLine, findsNothing);
        expect(sheetAcresButton, findsNothing);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }
    });
  });

  group('S07-6 AC1 (D07-3): measurements that can\'t be read', () {
    testWidgets('S07-6 AC1 (D07-3): a spotlight route\'s line says "This '
        'feature couldn\'t be loaded." and the sheet has no "Visible acres" '
        'button; a road\'s line says it too', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final road = await ranch.addLine('Creek Road');
      await ranch.pump(
        tester,
        overrides: [
          routeVisibilityRepositoryProvider.overrideWithValue(
            _UnreadableMeasurements(ranch.db, clock: ranch.map.app.clock),
          ),
        ],
      );
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(sheetAcresText(tester), "This feature couldn't be loaded.");
      expect(sheetAcresButton, findsNothing);
      // The rest of the sheet is there: the route's name and its buttons.
      expect(inFeatureSheet(find.text('North Loop')), findsWidgets);
      expect(
        find.byKey(const ValueKey('feature-sheet-where-its-been')),
        findsOneWidget,
      );

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await openSheetOf(tester, ranch.map, road.id);
      expect(sheetAcresText(tester), "This feature couldn't be loaded.");
      expect(sheetAcresButton, findsNothing);
    });
  });

  group('S07-6 AC6: the sheet advises measuring again', () {
    testWidgets('S07-6 AC6: a route redrawn after its latest measurement '
        'says so under its line; neither blocks anything', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      await ranch.redraw('2026-10-01', routeLine(7.9, longitude: -98.45));
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      final advice = find.byKey(const ValueKey('feature-sheet-route-changed'));
      expect(advice, findsOneWidget);
      expect(
        find.descendant(
          of: advice,
          matching: find.text(
            'The route changed on Oct 1, 2026, after its visible acres were '
            'measured. Measure again.',
          ),
        ),
        findsOneWidget,
      );
      // The old acres still apply until then, and the button stays.
      expect(sheetAcresText(tester), '380.00 visible acres, from Sep 1, 2026');
      await tapInSheet(tester, sheetAcresButton);
      expect(visibleAcresScreen, findsOneWidget);
    });

    testWidgets('S07-6 AC6: measured on the day it changed, no advice', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(380, from: DateTime.utc(2026, 10, 1));
      await ranch.redraw('2026-10-01', routeLine(7.9, longitude: -98.45));
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);

      expect(
        find.byKey(const ValueKey('feature-sheet-route-changed')),
        findsNothing,
      );
    });
  });

  group('S07-6 AC9: the sheet on a 320 dp screen at 200% text', () {
    testWidgets('S07-6 AC9: the buttons wrap, nothing overflows, and every '
        'button is at least 48 dp high', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        sheetAcresButton,
        100,
        scrollable: inFeatureSheet(find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2026-12-21 (S09-2, M2): "Log work here" full width over one row
      // of actions, whose words shrink to fit rather than wrap.
      final wrap = find
          .ancestor(of: sheetAcresButton, matching: find.byType(Column))
          .first;
      final buttons = find.descendant(
        of: wrap,
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      expect(buttons, findsAtLeastNWidgets(5));
      final rows = <double>{};
      for (final element in buttons.evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        rows.add(rect.top.roundToDouble());
      }
      // They wrap: more than one row of buttons.
      expect(rows.length, greaterThan(1));
      // Each label shows whole, on one or more lines: no button is
      // narrower than its label.
      for (final element in buttons.evaluate()) {
        final button = find.byWidget(element.widget);
        for (final text
            in find
                .descendant(of: button, matching: find.byType(RichText))
                .evaluate()) {
          final paragraph = text.renderObject! as RenderParagraph;
          expect(paragraph.didExceedMaxLines, isFalse);
        }
      }
    });
  });
}
