// S04-38: "Show" keeps a year that doesn't hide the feature. A feature
// opened from an entry's "Location on map" with work in the filter's year
// comes back with the year kept, so features without work that year stay
// hidden (AC1); with no work that year, "Show" also sets "Any year", and the
// snack bar's "Show" for a new feature is unchanged (AC2). The years are
// the ones at the tap (AC3). With the fake surface. S05-3 AC8 (2026-12-06):
// a feature on the year's map with no work logged in it now keeps the year
// and turns "Only features with work logged" off; AC2's and AC3's tests
// for it changed with a dated note.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

import '../../support/feature_helpers.dart';
import 'feature_sheet_test.dart' show inSheet, ranch, sheet;
import 'map_filters_test.dart' show drawn, filterBar, storedFilter;
import 'show_hidden_feature_test.dart'
    show
        addFeeder,
        hiddenLine,
        hiddenShow,
        openFromEntry,
        selectedPoint,
        snackShow;

void main() {
  group('S04-38 AC1: a year the feature has work in is kept', () {
    testWidgets('S04-38 AC1: a feeder with 2026 work hidden by its activity '
        'under 2026: "Show" shows the activity, keeps 2026, and puts only '
        'the feeder on the map, selected with its sheet open', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 1',
        at: gp(30.76, -98.66),
      );
      final oldFeeder = await map.feeder(
        property.id,
        'Feeder 2',
        at: gp(30.74, -98.66),
      );
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.70, -98.60)),
        type: MapFeatureType.gate,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      final old = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(old.id, [oldFeeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          year: 2026,
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(hiddenActivities: [Activity.census], year: 2026),
      );
      // Only the feeder: Feeder 2 (2025 work) and the gate (none) stay
      // hidden by the year.
      expect(drawn(map), {feeder.id});
      expect(selectedPoint(map), feeder.id);
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Feeder 1')), findsOneWidget);
      expect(hiddenLine, findsNothing);
      expect(
        find.descendant(
          of: filterBar,
          matching: find.text('Showing 1 of 3 features'),
        ),
        findsOneWidget,
      );
      expect(drawn(map).contains(gate.id), isFalse);

      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(drawn(map), {feeder.id});
      expect(selectedPoint(map), isNull);
    });

    testWidgets('S04-38 AC1: a "No activity" gate with 2026 work hidden by '
        '"No activity" and its type under 2026: "Show" keeps 2026, and a '
        'feeder with no 2026 work stays hidden', (tester) async {
      final (map, property, practices) = await ranch();
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.70, -98.60)),
        type: MapFeatureType.gate,
      );
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [gate.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, entry.id, 'North gate');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(await storedFilter(map, property.id), MapFilter(year: 2026));
      expect(drawn(map), {gate.id});
      expect(drawn(map).contains(feeder.id), isFalse);
      expect(selectedPoint(map), gate.id);
      expect(hiddenLine, findsNothing);
    });
  });

  // S05-3 AC8 (2026-12-06): a feature on the year's map with no work
  // logged in it now keeps the year, and "Show" turns "Only features with
  // work logged" off (design 6.3's table), where S04-38 AC2 set "Any
  // year": the switch, not the year, is what hides it.
  group('S04-38 AC2, S05-3 AC8: a year the feature has no work in', () {
    testWidgets('S04-38 AC2, S05-3 AC8: a feeder with only 2025 work hidden '
        'by its activity under 2026: "Show" also turns "Only features with '
        'work logged" off and keeps 2026', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.70, -98.60)),
        type: MapFeatureType.gate,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(year: 2026, onlyWithWork: false),
      );
      expect(drawn(map), {feeder.id, gate.id});
      expect(selectedPoint(map), feeder.id);
      expect(hiddenLine, findsNothing);
    });

    testWidgets('S04-38 AC2, S05-3 AC8: the snack bar\'s "Show" for a new '
        'feeder under 2026 turns "Only features with work logged" off and '
        'keeps 2026, even with another feeder with 2026 work on the map', (
      tester,
    ) async {
      final (map, property, practices) = await ranch();
      final worked = await map.feeder(
        property.id,
        'Feeder 1',
        at: gp(30.74, -98.66),
      );
      final idle = await map.feeder(
        property.id,
        'Feeder 2',
        at: gp(30.72, -98.66),
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [worked.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.census], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {worked.id});

      await addFeeder(tester, map);
      expect(
        find.text('Feeder 3 added. Your filters hide it.'),
        findsOneWidget,
      );
      await tester.tap(snackShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(
          hiddenActivities: [Activity.census],
          year: 2026,
          onlyWithWork: false,
        ),
      );
      expect(drawn(map), hasLength(3));
      expect(drawn(map).containsAll({worked.id, idle.id}), isTrue);
    });
  });

  group('S04-38 AC3: the years at the tap', () {
    // S05-3 AC8 (2026-12-06): with no 2026 work left, "Show" turns "Only
    // features with work logged" off and keeps 2026, where S04-38 set "Any
    // year".
    testWidgets('S04-38 AC3, S05-3 AC8: the feeder\'s only 2026 entry '
        'deleted while its sheet is open: "Show" then turns "Only features '
        'with work logged" off and keeps 2026', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final older = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      final recent = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(older.id, [feeder.id]);
      await map.links.setFeatures(recent.id, [feeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, older.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      expect(await map.app.entries.softDelete(recent.id), isNotNull);
      await tester.pumpAndSettle();
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(year: 2026, onlyWithWork: false),
      );
      expect(drawn(map), {feeder.id});
    });

    testWidgets('S04-38 AC3: 2026 work logged on the feeder while its sheet '
        'is open: "Show" then keeps 2026', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.70, -98.60)),
        type: MapFeatureType.gate,
      );
      final older = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(older.id, [feeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, older.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      final recent = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(recent.id, [feeder.id]);
      await tester.pumpAndSettle();
      // Still hidden, by its activity now.
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(await storedFilter(map, property.id), MapFilter(year: 2026));
      expect(drawn(map), {feeder.id});
      expect(drawn(map).contains(gate.id), isFalse);
    });
  });
}
