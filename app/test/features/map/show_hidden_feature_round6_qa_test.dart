// QA round 6 (v0.4.0), S04-31: "Show" brings a hidden feature back. The
// developer's readings (the owner was away): "Show" from the sheet always
// sets "Any year" (narrowed by S04-38 on 2026-12-04: the year stays when
// the feature has work in it); the line sits above the name; the camera
// doesn't move; a failed save leaves the map (and, since S04-34 AC6 on
// 2026-12-05, says "The change couldn't be saved."). Also "No activity",
// several hidden activities and types, a feature hidden only by the year,
// and the line following the filters and the entries live. With the fake
// surface.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import 'package:wildlife_plan_tracker/features/map/map_data.dart'
    show entryYearsByFeatureProvider, showHiddenFeature;
import 'package:wildlife_plan_tracker/features/map/map_screen.dart'
    show MapScreen;

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/widget_ref_scope.dart';
import 'feature_sheet_test.dart' show inSheet, ranch, sheet;
import 'map_filters_test.dart' show drawn, storedFilter;
import 'show_hidden_feature_test.dart'
    show addFeeder, hiddenLine, hiddenShow, openFromEntry, selectedPoint;

/// A filter store whose saves fail, as a broken database would.
class _FailingStore extends MapFilterStore {
  _FailingStore(super.settings);

  var saves = 0;

  @override
  Future<void> save(String propertyId, MapFilter filter) async {
    saves++;
    throw Exception('disk full');
  }
}

/// [map] pumped with [store] as the map's filter store.
Future<void> _pumpWithStore(
  WidgetTester tester,
  FeatureTestApp map,
  MapFilterStore store,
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
        mapFilterStoreProvider.overrideWithValue(store),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // Changed on 2026-12-04 by S04-38 AC4 (v0.4.0 observation 26): it
  // pinned S04-31 reading 1 ("Show" always sets "Any year", so the gate
  // with no 2026 work came back too). "Show" now keeps a year the feature
  // has work in, so 2026 stays and the gate stays hidden.
  group('QA S04-31 reading 1, S04-38: "Show" from the sheet keeps a year '
      'the feature has work in', () {
    testWidgets('QA S04-31 AC3 (reading 1), S04-38 AC4: a feeder with work '
        'in 2026, hidden only by its activity under 2026: "Show" shows the '
        'activity and keeps 2026, so a gate with no 2026 work stays '
        'hidden', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 1',
        at: gp(30.76, -98.66),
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
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);
      // The gate has no 2026 work: hidden by the year.
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(await storedFilter(map, property.id), MapFilter(year: 2026));
      // S04-38: the year stays, since the feeder has 2026 work, so the
      // gate stays hidden (observation 26).
      expect(drawn(map), {feeder.id});
      expect(drawn(map).contains(gate.id), isFalse);
      expect(selectedPoint(map), feeder.id);
    });
  });

  group('QA S04-31 reading 2: where the line sits', () {
    testWidgets('QA S04-31 AC3 (reading 2): the line is the sheet\'s first '
        'row, above the name, and in the sheet\'s first view', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2026));
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      final line = tester.getRect(hiddenLine);
      final name = tester.getRect(inSheet(find.text('Feeder 1')));
      expect(line.bottom, lessThanOrEqualTo(name.top));
      final screen = tester.getRect(find.byType(Scaffold).first);
      expect(line.top, greaterThanOrEqualTo(screen.top));
      expect(line.bottom, lessThanOrEqualTo(screen.bottom));
    });
  });

  group('QA S04-31 reading 4: the camera after "Show"', () {
    testWidgets('QA S04-31 AC3 (reading 4): the entry\'s route centers on '
        'the hidden feature; "Show" doesn\'t move the camera again', (
      tester,
    ) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 1',
        at: gp(30.76, -98.66),
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenTypes: [MapFeatureType.feeder], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      final camera = map.surface.camera!;
      // S03-10 AC9: centered on the feeder although the filters hide it.
      expect(camera.center, gp(30.76, -98.66));
      final moves = camera.moves.length;
      final zoom = camera.zoom;
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(drawn(map), {feeder.id});
      expect(camera.moves.length, moves);
      expect(camera.center, gp(30.76, -98.66));
      expect(camera.zoom, zoom);
    });

    testWidgets('QA S04-31 AC3 (observation 27, today): the feature is '
        'centered on the map, which is under the open sheet, so after "Show" '
        'it is drawn selected but covered until the sheet is lowered', (
      tester,
    ) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2026));
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(selectedPoint(map), feeder.id);
      final mapCenter = tester
          .getRect(find.byKey(const ValueKey('fake-map-surface')))
          .center;
      final sheetTop = tester
          .getRect(find.descendant(of: sheet, matching: find.byType(ListView)))
          .top;
      // ignore: avoid_print
      print('map center ${mapCenter.dy}, sheet top $sheetTop');
      expect(mapCenter.dy, greaterThan(sheetTop));
    });
  });

  // Changed on 2026-12-05 by S04-34 AC6 (v0.4.0 observation 28): a filter
  // that couldn't be saved said nothing (reading 5). It now says "The
  // change couldn't be saved." (over the open sheet, AC7; in the Map tab's
  // messenger after the snack bar's "Show"); the map, the line and the
  // stored filter stay as they were, as before.
  group('QA S04-31 reading 5, S04-34 AC6: a filter that can\'t be saved', () {
    testWidgets('QA S04-31 AC3 (reading 5), S04-34 AC6: the sheet\'s "Show" '
        'with a save that fails: "The change couldn\'t be saved." over the '
        'sheet, nothing thrown, the feature stays hidden and the line '
        'stays', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      final hiding = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        year: 2026,
      );
      await MapFilterStore(map.app.settings).save(property.id, hiding);
      final store = _FailingStore(map.app.settings);
      await _pumpWithStore(tester, map, store);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(store.saves, 1);
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.descendant(of: sheet, matching: find.byType(SnackBar)),
          matching: find.text(photoChangeFailedMessage),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsOneWidget);
      expect(hiddenLine, findsOneWidget);
      expect(sheet, findsOneWidget);
      expect(drawn(map), isEmpty);
      expect(await storedFilter(map, property.id), hiding);
    });

    // S05-3 (2026-12-06): a past year's map can't be added to until S05-11
    // (S05-3 AC7), so the feeder is added under the current year, 2026, in
    // place of 2025. Comment changed on 2026-12-07 by S05-27 (S05-11's
    // handoff): since S05-11 a past year's map can be added to too, with
    // its own form and box; this test still adds under 2026, which checks
    // what it did.
    testWidgets('QA S04-31 AC1 (reading 5), S04-34 AC6: the snack bar\'s '
        '"Show" with a save that fails: "The change couldn\'t be saved." in '
        'the Map tab, nothing thrown, the new feeder stays hidden', (
      tester,
    ) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2026));
      final store = _FailingStore(map.app.settings);
      await _pumpWithStore(tester, map, store);
      await openMapTab(tester);

      await addFeeder(tester, map);
      expect(
        find.text('Feeder 1 added. Your filters hide it.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(SnackBarAction, 'Show'));
      await tester.pumpAndSettle();
      expect(store.saves, 1);
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(MapScreen),
          matching: find.widgetWithText(SnackBar, photoChangeFailedMessage),
        ),
        findsOneWidget,
      );
      expect(drawn(map), isEmpty);
      expect(await storedFilter(map, property.id), MapFilter(year: 2026));
    });
  });

  group('QA S04-31: what "Show" leaves hidden', () {
    testWidgets('QA S04-31 AC3: with several activities and types hidden, '
        '"Show" from the sheet shows only the feature\'s own; features of '
        'the others stay hidden', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final camera = await map.add(
        property.id,
        'Camera 1',
        PointGeometry(gp(30.74, -98.66)),
        type: MapFeatureType.gameCamera,
        activity: Activity.census,
      );
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.70, -98.60)),
        type: MapFeatureType.gate,
      );
      final water = await map.add(
        property.id,
        'Trough',
        PointGeometry(gp(30.72, -98.62)),
        type: MapFeatureType.waterSource,
        activity: Activity.supplementalWater,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gameCamera],
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {water.id});

      await openFromEntry(tester, entry.id, 'Feeder 1');
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(
          hiddenActivities: [Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gameCamera],
        ),
      );
      expect(drawn(map), {feeder.id, water.id});
      expect(drawn(map).contains(camera.id), isFalse);
      expect(drawn(map).contains(gate.id), isFalse);
    });

    testWidgets('QA S04-31 AC3: a "No activity" gate hidden by "No '
        'activity": the line and "Show", which shows "No activity" again '
        'and keeps the hidden activities', (tester) async {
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
          hiddenActivities: [Activity.supplementalFood],
          hideNoActivity: true,
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, entry.id, 'North gate');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(hiddenLine, findsNothing);
      expect(
        await storedFilter(map, property.id),
        MapFilter(hiddenActivities: [Activity.supplementalFood]),
      );
      expect(drawn(map), {gate.id});
      expect(drawn(map).contains(feeder.id), isFalse);
      expect(selectedPoint(map), gate.id);
    });

    // S05-3 AC8 (2026-12-06): Feeder 1 is on the 2026 map with work logged
    // only in 2025, so "Show" turns "Only features with work logged" off
    // and keeps 2026 (design 6.3's table), where S04-31 set "Any year".
    testWidgets('QA S04-31 AC3, S05-3 AC8: a feature hidden only by the '
        'year: the line and "Show", which turns "Only features with work '
        'logged" off, keeps the year and keeps the rest', (tester) async {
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
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(hideNoActivity: true, year: 2026));
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(hideNoActivity: true, year: 2026, onlyWithWork: false),
      );
      expect(drawn(map), {feeder.id});
      expect(drawn(map).contains(gate.id), isFalse);
      expect(hiddenLine, findsNothing);
    });
  });

  group('QA S04-31 AC3: the line follows the filters while the sheet is '
      'open', () {
    testWidgets('QA S04-31 AC3: filters saved elsewhere while the sheet is '
        'open: the line comes when they hide the feature and goes when they '
        'no longer do', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      await map.pump(tester);
      await openMapTab(tester);
      map.surface.tapFeature(feeder.id);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(hiddenLine, findsNothing);

      final store = MapFilterStore(map.app.settings);
      await store.save(
        property.id,
        MapFilter(hiddenTypes: [MapFeatureType.feeder]),
      );
      await tester.pumpAndSettle();
      expect(hiddenLine, findsOneWidget);
      expect(drawn(map), isEmpty);

      await store.save(property.id, MapFilter.none());
      await tester.pumpAndSettle();
      expect(hiddenLine, findsNothing);
      expect(drawn(map), {feeder.id});
      expect(sheet, findsOneWidget);
    });

    // S05-3 AC8 (2026-12-06): with its only 2026 entry deleted, the feeder
    // is on the 2026 map with no work logged, so "Show" turns "Only
    // features with work logged" off and keeps 2026, where S04-31 set "Any
    // year".
    testWidgets('QA S04-31 AC3, S05-3 AC8: the only 2026 entry deleted '
        'while the sheet is open under 2026: the line comes, and its "Show" '
        'brings the feeder back', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2026));
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {feeder.id});
      map.surface.tapFeature(feeder.id);
      await tester.pumpAndSettle();
      expect(hiddenLine, findsNothing);

      final deletion = await map.app.entries.softDelete(entry.id);
      expect(deletion, isNotNull);
      await tester.pumpAndSettle();
      expect(hiddenLine, findsOneWidget);
      expect(drawn(map), isEmpty);
      // The sheet stays open on it, and "Show" brings it back.
      expect(sheet, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(hiddenLine, findsNothing);
      expect(drawn(map), {feeder.id});
      expect(
        await storedFilter(map, property.id),
        MapFilter(year: 2026, onlyWithWork: false),
      );
    });
  });

  // S05-25 AC1 (2026-12-06): rewritten against `showHiddenFeature`, as
  // `MapFilterStore.showFeature` (S04-38's rule) went; no test of
  // `showHiddenFeature` or `showingInView` had its arrangement ("No
  // activity" with the stored text). The gate is on the 2026 map with no
  // work in it, so 2026 now stays and "Only features with work logged"
  // goes off (S05-3 AC8), where S04-38 set "Any year".
  group('QA S04-31 (D6): the saved filter\'s key and names', () {
    testWidgets('QA S04-31 AC4 (D6): "Show" writes under map.filters.<id> '
        'with the same JSON names, "No activity" included', (tester) async {
      final map = FeatureTestApp();
      final settings = map.app.settings;
      final store = MapFilterStore(settings);
      expect(MapFilterStore.keyFor('p-1'), 'map.filters.p-1');
      expect(SettingKeys.mapFiltersPrefix, 'map.filters.');
      await store.save(
        'p-1',
        MapFilter(
          hiddenActivities: [Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gate, MapFeatureType.feeder],
          year: 2026,
        ),
      );
      final ref = await pumpRefScope(tester, [
        ...map.app.overrides,
        entryYearsByFeatureProvider.overrideWith(
          (ref, _) => Stream.value(const {}),
        ),
      ], watch: (ref) => ref.watch(entryYearsByFeatureProvider('p-1')));
      final saved = await showHiddenFeature(
        ref,
        'p-1',
        MapFeatureInfo(
          id: 'gate-1',
          type: MapFeatureType.gate,
          name: 'North gate',
          geometry: PointGeometry(gp(30.70, -98.60)),
        ),
      );
      expect(saved, isTrue);
      // S05-2 AC9 (2026-12-05): the text gains `onlyWithWork` after the
      // four keys, which keep their names and values (D6).
      expect(
        await settings.getValue('map.filters.p-1'),
        '{"hiddenActivities":["census"],"hideNoActivity":false,'
        '"hiddenTypes":["feeder"],"year":2026,"onlyWithWork":false}',
      );
      await map.app.db.close();
    });
  });
}
