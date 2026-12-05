// S04-35 AC15 (S04-34 AC6; v0.4.0 observations 96 and 97): the filter
// sheet's chips after refused saves end showing the filter last known to be
// stored, and a save refused after the sheet has closed says so in the Map
// tab's messenger.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart'
    show mapFilterStoreProvider;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import 'feature_sheet_test.dart' show ranch;
import 'map_filters_test.dart'
    show activityChip, closeSheet, drawn, filtersSheet, openFilters, tapChip;
import 'map_messages_test.dart' show mapTabSnack, sheetSnackBar;

/// A filter store whose saves each wait for their gate in [gates]: true
/// stores the filter, false refuses it (an [Exception]).
class _HeldStore extends MapFilterStore {
  _HeldStore(super.settings);

  final gates = <Completer<bool>>[];

  @override
  Future<void> save(String propertyId, MapFilter filter) async {
    final gate = Completer<bool>();
    gates.add(gate);
    if (!await gate.future) throw Exception('refused');
    await super.save(propertyId, filter);
  }
}

bool _shown(WidgetTester tester, Activity activity) =>
    tester.widget<FilterChip>(activityChip(activity)).selected;

const _food = Activity.supplementalFood;
const _habitat = Activity.habitatControl;
const _water = Activity.supplementalWater;

Future<(FeatureTestApp, String, String, _HeldStore)> _open(
  WidgetTester tester,
) async {
  final (map, property, _) = await ranch();
  final feeder = await map.feeder(property.id, 'Feeder 1');
  final store = _HeldStore(map.app.settings);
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
  await openMapTab(tester);
  await openFilters(tester);
  return (map, property.id, feeder.id, store);
}

Future<MapFilter> _stored(FeatureTestApp map, String propertyId) =>
    MapFilterStore(map.app.settings).load(propertyId);

void main() {
  group('S04-35 AC15: two taps whose saves are both refused', () {
    for (final firstEndsFirst in [true, false]) {
      testWidgets('S04-35 AC15: the ${firstEndsFirst ? 'first' : 'second'} '
          'ending first: the chips end showing the stored filter', (
        tester,
      ) async {
        final (map, id, _, store) = await _open(tester);
        await tapChip(tester, activityChip(_food));
        await tapChip(tester, activityChip(_habitat));
        expect(store.gates, hasLength(2));
        final order = firstEndsFirst ? [0, 1] : [1, 0];
        for (final i in order) {
          store.gates[i].complete(false);
          await tester.pumpAndSettle();
        }
        expect(_shown(tester, _food), isTrue);
        expect(_shown(tester, _habitat), isTrue);
        expect(await _stored(map, id), MapFilter.none());
        expect(sheetSnackBar(filtersSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('S04-35 AC15: a save that succeeds replaces the filter last '
        'known to be stored: a later tap refused goes back to it', (
      tester,
    ) async {
      final (map, id, _, store) = await _open(tester);
      await tapChip(tester, activityChip(_food));
      store.gates[0].complete(true);
      await tester.pumpAndSettle();
      await tapChip(tester, activityChip(_habitat));
      await tapChip(tester, activityChip(_water));
      store.gates[1].complete(false);
      await tester.pumpAndSettle();
      store.gates[2].complete(false);
      await tester.pumpAndSettle();
      expect(_shown(tester, _food), isFalse, reason: 'stored hidden');
      expect(_shown(tester, _habitat), isTrue);
      expect(_shown(tester, _water), isTrue);
      final stored = await _stored(map, id);
      expect(stored.hiddenActivities.contains(_food), isTrue);
      expect(stored.hiddenActivities.contains(_habitat), isFalse);
    });

    testWidgets('S04-35 AC15: the last tap refused first, then an earlier '
        'tap\'s save succeeds: the chips follow what is stored', (
      tester,
    ) async {
      final (map, id, _, store) = await _open(tester);
      await tapChip(tester, activityChip(_food));
      await tapChip(tester, activityChip(_habitat));
      store.gates[1].complete(false);
      await tester.pumpAndSettle();
      expect(_shown(tester, _food), isTrue, reason: 'nothing stored yet');
      store.gates[0].complete(true);
      await tester.pumpAndSettle();
      expect(_shown(tester, _food), isFalse);
      expect(_shown(tester, _habitat), isTrue);
      expect((await _stored(map, id)).hiddenActivities.contains(_food), isTrue);
    });
  });

  group('S04-35 AC15: a save refused after the sheet has closed', () {
    testWidgets('S04-35 AC15: "The change couldn\'t be saved." shows in the '
        'Map tab\'s messenger; the map and the stored filter stay', (
      tester,
    ) async {
      final (map, id, feeder, store) = await _open(tester);
      await tapChip(tester, activityChip(_food));
      await closeSheet(tester);
      expect(filtersSheet, findsNothing);
      store.gates.single.complete(false);
      await tester.pumpAndSettle();
      expect(mapTabSnack(photoChangeFailedMessage), findsOneWidget);
      expect(drawn(map), contains(feeder));
      expect(await _stored(map, id), MapFilter.none());
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-35 AC15: a save that succeeds after the sheet has '
        'closed says nothing, and the map follows it', (tester) async {
      final (map, id, feeder, store) = await _open(tester);
      await tapChip(tester, activityChip(_food));
      await closeSheet(tester);
      store.gates.single.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(drawn(map), isNot(contains(feeder)));
      expect((await _stored(map, id)).hiddenActivities.contains(_food), isTrue);
    });
  });
}
