// QA round 10 (v0.4.0), S04-38: "Show" keeps a year that doesn't hide the
// feature. The developer's readings (the owner was away): the years are
// `entryYearsByFeatureProvider`'s at the tap, none while it is loading or
// failed (so "Any year"; since S05-3 AC8 on 2026-12-06, the switch "Only
// features with work logged" goes off and the year stays, for a feeder on
// the year's map); and the filter bar stays while the kept year
// hides other features. Also "Show" tapped twice quickly, an entry on the
// first day of the year beside one on the last day of the year before, and
// the bar once the kept year hides nothing. With the fake surface.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/features/map/map_data.dart';

import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import 'feature_sheet_test.dart' show ranch, sheet;
import 'map_filters_test.dart' show drawn, filterBar, storedFilter;
import 'show_hidden_feature_test.dart'
    show hiddenLine, hiddenShow, openFromEntry, selectedPoint;

const _propertyId = 'property-a';

final _feeder = MapFeatureInfo(
  id: 'feeder-1',
  type: MapFeatureType.feeder,
  name: 'Feeder 1',
  activity: Activity.supplementalFood,
  geometry: PointGeometry(GeoPoint(30.75, -98.68)),
);

final _hiddenUnder2026 = MapFilter(
  hiddenActivities: [Activity.supplementalFood, Activity.census],
  year: 2026,
);

/// [_hiddenUnder2026] after "Show" for a feeder on the 2026 map with no
/// work counted in it (S05-3 AC8).
final _shownWithSwitchOff = MapFilter(
  hiddenActivities: [Activity.census],
  year: 2026,
  onlyWithWork: false,
);

/// A scope whose entry years come from [years], watched as the map and the
/// sheet watch them, and the [WidgetRef] "Show" is called with.
Future<WidgetRef> _pumpScope(
  WidgetTester tester,
  TestApp app,
  Stream<Map<String, Set<int>>> Function() years,
) async {
  late WidgetRef captured;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        entryYearsByFeatureProvider.overrideWith((ref, _) => years()),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          captured = ref;
          ref.watch(entryYearsByFeatureProvider(_propertyId));
          return const SizedBox();
        },
      ),
    ),
  );
  await tester.pump();
  return captured;
}

void main() {
  group('QA S04-38 reading 1: the years at the tap, from the provider', () {
    testWidgets('QA S04-38 reading 1: with the years loaded and 2026 work, '
        'showHiddenFeature keeps 2026', (tester) async {
      final app = TestApp();
      final store = MapFilterStore(app.settings);
      await store.save(_propertyId, _hiddenUnder2026);
      final ref = await _pumpScope(
        tester,
        app,
        () => Stream.value({
          'feeder-1': {2026},
        }),
      );
      expect(
        ref.read(entryYearsByFeatureProvider(_propertyId)).hasValue,
        isTrue,
      );
      await showHiddenFeature(ref, _propertyId, _feeder);
      expect(
        await store.load(_propertyId),
        MapFilter(hiddenActivities: [Activity.census], year: 2026),
      );
    });

    // S05-3 AC8 (2026-12-06): with no work counted, the feeder (on the
    // 2026 map) keeps 2026 and "Only features with work logged" goes off,
    // where S04-38 set "Any year".
    testWidgets('QA S04-38 reading 1, S05-3 AC8: while the years are still '
        'loading, "Show" counts the feature as having no work, turns "Only '
        'features with work logged" off and keeps the year', (tester) async {
      final app = TestApp();
      final store = MapFilterStore(app.settings);
      await store.save(_propertyId, _hiddenUnder2026);
      final pending = StreamController<Map<String, Set<int>>>();
      addTearDown(pending.close);
      final ref = await _pumpScope(tester, app, () => pending.stream);
      expect(
        ref.read(entryYearsByFeatureProvider(_propertyId)).isLoading,
        isTrue,
      );
      await showHiddenFeature(ref, _propertyId, _feeder);
      expect(await store.load(_propertyId), _shownWithSwitchOff);
      // Years arriving afterwards change nothing already saved.
      pending.add({
        'feeder-1': {2026},
      });
      await tester.pump();
      expect(await store.load(_propertyId), _shownWithSwitchOff);
    });

    // S05-3 AC8 (2026-12-06): as above, the switch goes off and the year
    // stays, where S04-38 set "Any year".
    testWidgets('QA S04-38 reading 1, S05-3 AC8: when the years failed to '
        'load, "Show" turns "Only features with work logged" off, keeps the '
        'year and doesn\'t throw', (tester) async {
      final app = TestApp();
      final store = MapFilterStore(app.settings);
      await store.save(_propertyId, _hiddenUnder2026);
      final ref = await _pumpScope(
        tester,
        app,
        () => Stream.error(StateError('years failed')),
      );
      expect(
        ref.read(entryYearsByFeatureProvider(_propertyId)).hasError,
        isTrue,
      );
      await showHiddenFeature(ref, _propertyId, _feeder);
      expect(await store.load(_propertyId), _shownWithSwitchOff);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-38: "Show" tapped twice quickly', () {
    testWidgets('QA S04-38: "Show" tapped twice in one frame on a feeder '
        'with 2026 work: 2026 is kept once, only the feeder comes back, '
        'selected, and nothing throws', (tester) async {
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
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings)
          .save(property.id, _hiddenUnder2026);
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.tap(hiddenShow, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        await storedFilter(map, property.id),
        MapFilter(hiddenActivities: [Activity.census], year: 2026),
      );
      expect(drawn(map), {feeder.id});
      expect(drawn(map).contains(gate.id), isFalse);
      expect(selectedPoint(map), feeder.id);
      expect(sheet, findsOneWidget);
      expect(hiddenLine, findsNothing);
    });

    // S05-3 AC8 (2026-12-06): the feeder is on the 2026 map with no work
    // logged in it, so "Show" turns "Only features with work logged" off
    // and keeps 2026, where S04-38 set "Any year".
    testWidgets('QA S04-38, S05-3 AC8: "Show" tapped twice in one frame on '
        'a feeder with only 2025 work under 2026: the switch goes off once, '
        'the year stays, both features come back', (tester) async {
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
          .save(property.id, _hiddenUnder2026);
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      await tester.tap(hiddenShow);
      await tester.tap(hiddenShow, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await storedFilter(map, property.id), _shownWithSwitchOff);
      expect(drawn(map), {feeder.id, gate.id});
      expect(selectedPoint(map), feeder.id);
    });
  });

  group('QA S04-38: the year boundary', () {
    testWidgets('QA S04-38 AC1: a feeder with work on Jan 1, 2026 keeps '
        '2026; a feeder whose work was on Dec 31, 2025 stays hidden', (
      tester,
    ) async {
      final (map, property, practices) = await ranch();
      final newYear = await map.feeder(
        property.id,
        'Feeder 1',
        at: gp(30.76, -98.66),
      );
      final yearEnd = await map.feeder(
        property.id,
        'Feeder 2',
        at: gp(30.74, -98.66),
      );
      final first = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 1, 1),
      );
      await map.links.setFeatures(first.id, [newYear.id]);
      final last = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 12, 31),
      );
      await map.links.setFeatures(last.id, [yearEnd.id]);
      await MapFilterStore(map.app.settings)
          .save(property.id, _hiddenUnder2026);
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, first.id, 'Feeder 1');
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(hiddenActivities: [Activity.census], year: 2026),
      );
      expect(drawn(map), {newYear.id});
    });
  });

  group('QA S04-38 reading 4: the filter bar', () {
    testWidgets('QA S04-38 reading 4: the year kept and every feature with '
        'work in it: the filter bar goes, as it does whenever nothing is '
        'hidden, and the year stays saved', (tester) async {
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
      final gateWork = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(gateWork.id, [gate.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {gate.id});
      expect(
        find.descendant(
          of: filterBar,
          matching: find.text('Showing 1 of 2 features'),
        ),
        findsOneWidget,
      );

      await openFromEntry(tester, entry.id, 'Feeder 1');
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(await storedFilter(map, property.id), MapFilter(year: 2026));
      expect(drawn(map), {feeder.id, gate.id});
      expect(filterBar, findsNothing);
    });
  });
}
