// S07-6 AC2, AC6, AC7, AC9: the "Visible acres" screen of a route
// (`AppRoutes.routeVisibility`): its name, its line's length today, its
// measurements newest first with the one in effect now, the advice
// beside them, a deleted route and one no longer there, and the screen on
// a small screen with large text.
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart'
    show twoDecimalsText;
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import '../../support/feature_helpers.dart';
import '../../support/route_visibility_helpers.dart';

/// "North Loop"'s length today, as the screen shows it.
String get _northLoopMiles =>
    twoDecimalsText(lengthMeters(RouteRanch.northLoop) / metersPerMile);

/// [text] inside [row].
Finder _inRow(Finder row, String text) =>
    find.descendant(of: row, matching: find.text(text));

void main() {
  group('S07-6 AC2: the route\'s "Visible acres"', () {
    testWidgets('S07-6 AC2: with none, the name, the map\'s line, "No '
        'visible acres yet. …" and "Add a measurement"', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(visibleAcresScreen, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Visible acres'),
        ),
        findsOneWidget,
      );
      expect(find.text('North Loop'), findsOneWidget);
      expect(find.text("The map's line is $_northLoopMiles miles."), findsOne);
      expect(
        find.text(
          "No visible acres yet. Add the route's measurement to work out "
          'acres per deer.',
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Add a measurement'),
        findsOneWidget,
      );
    });

    testWidgets('S07-6 AC2: its measurements newest first, with miles and '
        'notes, the one in effect today chipped "In effect now"', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420, miles: 7.42);
      final later = await ranch.measure(
        380,
        from: DateTime.utc(2026, 9, 1),
        notes: 'Brush cleared along the creek',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      final laterRow = measurementRow(later.id);
      final firstRow = measurementRow(first.id);
      expect(
        _inRow(laterRow, 'From Sep 1, 2026 · 380.00 visible acres'),
        findsOne,
      );
      expect(_inRow(laterRow, 'Brush cleared along the creek'), findsOneWidget);
      expect(_inRow(laterRow, 'In effect now'), findsOneWidget);
      expect(
        _inRow(firstRow, 'From the beginning · 420.00 visible acres'),
        findsOneWidget,
      );
      expect(_inRow(firstRow, '7.42 miles driven'), findsOneWidget);
      expect(_inRow(firstRow, 'In effect now'), findsNothing);
      expect(find.text('In effect now'), findsOneWidget);
      expect(
        tester.getTopLeft(laterRow).dy,
        lessThan(tester.getTopLeft(firstRow).dy),
      );
    });

    testWidgets('S07-6 AC2 (QA observation 7): a stored date that isn\'t a '
        'real date shows as stored, never as "From the beginning"', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      final odd = await ranch.measure(400, from: DateTime.utc(2026, 2, 1));
      await ranch.db.customStatement(
        "UPDATE route_visibility SET effective_from = '2026-02-30' "
        'WHERE id = ?',
        [odd.id],
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(
        _inRow(
          measurementRow(odd.id),
          'From 2026-02-30 · 400.00 visible acres',
        ),
        findsOneWidget,
      );
      expect(
        _inRow(
          measurementRow(first.id),
          'From the beginning · 420.00 visible acres',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('From the beginning'), findsOneWidget);

      // Its editor shows the stored date too, with the switch off.
      await tester.tap(measurementRow(odd.id));
      await tester.pumpAndSettle();
      expect(measurementEditor, findsOneWidget);
      expect(tester.widget<SwitchListTile>(fromStartSwitch).value, isFalse);
      expect(
        find.descendant(of: measurementDate, matching: find.text('2026-02-30')),
        findsOneWidget,
      );
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Counts from 2026-02-30 will use the measurement before it, if '
          'there is one.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S07-6 AC2: a measurement made from readings on another '
        'phone says so', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.db.customStatement(
        "UPDATE route_visibility SET readings = '[[30,40],[50,60]]', "
        'route_miles = 7.7',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(find.text('From 2 visibility readings'), findsOneWidget);
      // TPWD's formula over 7.70 miles: 90 yards average.
      expect(
        find.text('From the beginning · 252.00 visible acres'),
        findsOneWidget,
      );
    });

    testWidgets('S07-6 AC2: a row opens "Edit measurement"; "Add a '
        'measurement" opens the editor', (tester) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      await tester.tap(measurementRow(first.id));
      await tester.pumpAndSettle();
      expect(measurementEditor, findsOneWidget);
      expect(find.text('Edit measurement'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add a measurement'));
      await tester.pumpAndSettle();
      expect(measurementEditor, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Add a measurement'),
        ),
        findsOneWidget,
      );
    });
  });

  group('S07-6 AC6: the screen\'s advice', () {
    testWidgets('S07-6 AC6: the measurement in effect says 8.40 miles: "The '
        'map\'s line is … miles; this measurement says 8.40."', (tester) async {
      final ranch = await RouteRanch.make();
      final old = await ranch.measure(420, miles: 9.9);
      final now = await ranch.measure(
        380,
        from: DateTime.utc(2026, 9, 1),
        miles: 8.40,
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      final text =
          "The map's line is $_northLoopMiles miles; this measurement says "
          '8.40.';
      expect(_inRow(measurementRow(now.id), text), findsOneWidget);
      expect(
        find.descendant(
          of: measurementRow(now.id),
          matching: find.text('Recommendation'),
        ),
        findsOneWidget,
      );
      // Only the measurement in effect now is compared with today's line.
      expect(
        find.descendant(
          of: measurementRow(old.id),
          matching: find.byKey(const ValueKey('measurement-miles-advice')),
        ),
        findsNothing,
      );
    });

    testWidgets('S07-6 AC6: miles within 0.10 of the line say nothing', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420, miles: double.parse(_northLoopMiles) + 0.1);
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(
        find.byKey(const ValueKey('measurement-miles-advice')),
        findsNothing,
      );
    });

    testWidgets('S07-6 AC6: a route redrawn after its latest measurement: '
        '"The route changed on Oct 1, 2026, … Measure again."', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final redrawn = routeLine(7.9, longitude: -98.45);
      await ranch.redraw('2026-10-01', redrawn);
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(
        find.text(
          'The route changed on Oct 1, 2026, after its visible acres were '
          'measured. Measure again.',
        ),
        findsOneWidget,
      );
      // The screen's line is today's shape (AC8).
      final miles = twoDecimalsText(lengthMeters(redrawn) / metersPerMile);
      expect(find.text("The map's line is $miles miles."), findsOneWidget);
      // Advice blocks nothing: "Add a measurement" still opens.
      await tester.tap(find.text('Add a measurement'));
      await tester.pumpAndSettle();
      expect(measurementEditor, findsOneWidget);
    });
  });

  group('S07-6 AC7: a route deleted, or no longer there', () {
    testWidgets('S07-6 AC7: deleted ("it should never have been on the '
        'map"), its measurements go with it and its screen says "This '
        'feature was deleted."', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));
      expect(find.text('In effect now'), findsOneWidget);

      // The sheet's "Remove", then "Delete" (S05-5 AC3), as the feature
      // service runs it.
      final container = ProviderScope.containerOf(
        tester.element(visibleAcresScreen),
      );
      await tester.runAsync(
        () => container.read(featureServiceProvider).softDelete(ranch.route.id),
      );
      await tester.pumpAndSettle();

      expect(find.text('This feature was deleted.'), findsOneWidget);
      expect(find.text('In effect now'), findsNothing);
      expect(
        await tester.runAsync(
          () => ranch.measurements.measurementsFor(ranch.route.id),
        ),
        isEmpty,
      );
    });

    testWidgets('S07-6 AC7: deleted from its sheet on the Map tab, its '
        'screen says so', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.pump(tester);
      await openSheetOf(tester, ranch.map, ranch.route.id);
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete'),
        ),
      );
      await tester.pumpAndSettle();
      expect(featureSheet, findsNothing);

      expect(
        await tester.runAsync(
          () => ranch.measurements.measurementsFor(ranch.route.id),
        ),
        isEmpty,
      );
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));
      expect(find.text('This feature was deleted.'), findsOneWidget);
    });

    testWidgets('S07-6 AC7: "No longer there" keeps its measurements, which '
        'apply to the runs before it left', (tester) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.takeOff('2026-10-01');
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));

      expect(
        _inRow(
          measurementRow(first.id),
          'From the beginning · 420.00 visible acres',
        ),
        findsOneWidget,
      );
      // Measured as it last was.
      expect(find.text("The map's line is $_northLoopMiles miles."), findsOne);

      // The map on a day before it left names them.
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
  });

  group('S07-6 AC9: the screen on a 320 dp screen at 200% text', () {
    testWidgets('S07-6 AC9: nothing overflows and its button is at least '
        '48 dp high', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final ranch = await RouteRanch.make();
      await ranch.measure(420, miles: 9.9, notes: 'Measured in August');
      await ranch.measure(380, from: DateTime.utc(2026, 9, 1), miles: 8.4);
      await ranch.redraw('2026-10-01', routeLine(7.9, longitude: -98.45));
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));
      expect(tester.takeException(), isNull);

      final add = find.byKey(const ValueKey('visible-acres-add'));
      await tester.scrollUntilVisible(
        add,
        100,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('visible-acres-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final rect = tester.getRect(add);
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
      for (final element in find.byType(InkWell).evaluate()) {
        if (element.widget.key case ValueKey<String>(:final value)
            when value.startsWith('measurement-')) {
          expect(
            tester.getSize(find.byWidget(element.widget)).height,
            greaterThanOrEqualTo(48),
          );
        }
      }
    });
  });
}
