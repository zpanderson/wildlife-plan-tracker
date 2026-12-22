// QA round 28 (v0.4.0), S04-45 on the overview, beyond the developer's
// tests:
// - AC2: a switch whose save fails says "The change couldn't be saved."
//   over the sheet and shows the stored value again;
// - AC1, AC10: "Map layers" is hidden while the lines' file is still being
//   read, and shows once it is;
// - AC9 and overview design 10.8 on the real surface (flutter_map): a pinch
//   within a half level, frame by frame, with the switch on, neither calls
//   the names' rule nor builds the lines' or the names' layer again (so
//   flutter_map projects the county lines once); a regroup builds the names'
//   layer again and keeps the lines' layer;
// - the button column four high on a short map (640 x 360 dp, 2.0x text,
//   offline, one property not placed): the buttons stay on the map, clear
//   of each other and of the status cards, and "Map layers" opens its sheet
//   with no overflow.
import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/map_layers_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/reference_data.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import 'package:wildlife_plan_tracker/core/map/reference_lines_provider.dart';
import 'package:wildlife_plan_tracker/features/map/map_overlays.dart';
import 'package:wildlife_plan_tracker/features/map/not_on_map_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart'
    show overviewOfflineBannerText;
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import 'county_lines_test.dart'
    show
        CountingRule,
        closeLayers,
        countySwitch,
        layersButton,
        layersSheet,
        lineIds,
        nameTexts,
        openLayers,
        stored,
        switchValue,
        turn;
import 'map_messages_test.dart' show expectOverSheet;
import 'map_overview_test.dart' show enterOverview;
import 'not_on_map_test.dart' show phone;
import 'overview_fit_cards_test.dart' show mapRect, panhandle;
import 'overview_map_test.dart' show setZoom, twoPlaced;
import 'overview_reference_lines_test.dart' show diskReferenceLines, pumpWith;

/// A layers store whose saves throw [error].
class _RefusingLayers extends MapLayersStore {
  _RefusingLayers(super.settings, {required this.error});

  final Object error;
  var saves = 0;

  @override
  Future<void> setCountyLines(bool on) async {
    saves++;
    throw error;
  }
}

Finder get referenceLayer => find.byKey(const ValueKey('reference-layer'));
Finder get labelsLayer => find.byKey(const ValueKey('reference-labels-layer'));

void main() {
  group('QA S04-45 AC2: a switch that can\'t be saved', () {
    for (final (name, error) in <(String, Object Function())>[
      ('an Exception', () => Exception('disk full')),
      ('a StateError', () => StateError('gone')),
    ]) {
      testWidgets('QA S04-45 AC2: the switch turned on and its save failing '
          'with $name: "The change couldn\'t be saved." shows over the '
          'sheet, the switch shows off again, and nothing is stored or '
          'drawn', (tester) async {
        final (f, _, _) = await twoPlaced();
        final store = _RefusingLayers(f.app.settings, error: error());
        await pumpWith(tester, f, [
          mapLayersStoreProvider.overrideWithValue(store),
        ]);
        await openMapTab(tester);
        await enterOverview(tester);
        await setZoom(tester, f, 8);
        expect(lineIds(f), ['texas']);
        await openLayers(tester);
        expect(switchValue(tester), isFalse);

        await turn(tester);
        expect(store.saves, 1);
        expect(tester.takeException(), isNull);
        expectOverSheet(tester, layersSheet, photoChangeFailedMessage);
        expect(switchValue(tester), isFalse, reason: 'the stored value');
        expect(await stored(f), isNull);
        expect(lineIds(f), ['texas']);
        expect(nameTexts(f), isEmpty);
        // The sheet stays open, and the switch can be tried again.
        expect(layersSheet, findsOneWidget);
        await turn(tester);
        expect(store.saves, 2);
        expect(switchValue(tester), isFalse);
      });
    }

    testWidgets('QA S04-45 AC2: with "true" stored, turning it off and the '
        'save failing shows it on again, and the lines and names stay', (
      tester,
    ) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      final store = _RefusingLayers(f.app.settings, error: Exception('x'));
      await pumpWith(tester, f, [
        mapLayersStoreProvider.overrideWithValue(store),
      ]);
      await openMapTab(tester);
      await enterOverview(tester);
      await setZoom(tester, f, 8);
      expect(lineIds(f), ['counties', 'texas']);
      final names = nameTexts(f);
      expect(names, isNotEmpty);
      await openLayers(tester);
      expect(switchValue(tester), isTrue);
      await turn(tester);
      expectOverSheet(tester, layersSheet, photoChangeFailedMessage);
      expect(switchValue(tester), isTrue);
      expect(await stored(f), 'true');
      expect(lineIds(f), ['counties', 'texas']);
      expect(nameTexts(f), names);
    });
  });

  group('QA S04-45 AC1, AC10: the button waits for the file', () {
    testWidgets('QA S04-45 AC1: while the lines\' file is still being read, '
        'the overview has no "Map layers" button and no lines, whatever '
        'the setting, and the names\' rule isn\'t called; once it is read, '
        'the button shows and the lines and names with it', (tester) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      final reading = Completer<ReferenceLinesData>();
      final rule = CountingRule();
      await pumpWith(tester, f, [
        referenceLinesProvider.overrideWith((ref) => reading.future),
        rule.override,
      ]);
      await openMapTab(tester);
      await enterOverview(tester);
      await setZoom(tester, f, 8);
      expect(layersButton, findsNothing);
      expect(find.byKey(const ValueKey('overview-map-layers')), findsNothing);
      expect(lineIds(f), isEmpty);
      expect(nameTexts(f), isEmpty);
      expect(rule.calls, 0, reason: 'not before the file is read');
      expect(find.byTooltip('Show all properties'), findsOneWidget);

      reading.complete(diskReferenceLines());
      await tester.pumpAndSettle();
      expect(layersButton, findsOneWidget);
      expect(lineIds(f), ['counties', 'texas']);
      expect(nameTexts(f), isNotEmpty);
      expect(rule.calls, 1);
      expect(rule.zooms.single, 8);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-45 AC9, design 10.8: a pinch on the real surface', () {
    testWidgets('QA S04-45 AC9: with the switch on, a pinch within a half '
        'level, frame by frame, calls the rule no more and keeps the '
        'lines\' and the names\' layers (the same widgets, so nothing is '
        'projected again); crossing a half level calls it once and keeps '
        'the lines\' layer; past maxZoom both go, and coming back makes the '
        'lines\' layer once', (tester) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      f.app.network.online = false;
      final rule = CountingRule();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...f.app.overrides,
            ...mapOverrides(tiles: f.tiles, location: f.location),
            rule.override,
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      await enterOverview(tester);
      final controller = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      final center = LatLng(30.9, -98.9);
      controller.move(center, 8);
      await tester.pumpAndSettle();
      final calls = rule.calls;
      expect(calls, greaterThan(0));
      expect(rule.zooms.last, 8);
      final lines = tester.widget(referenceLayer);
      final labels = tester.widget(labelsLayer);
      final polylines = tester
          .widget<PolylineLayer<String>>(
            find.descendant(
              of: referenceLayer,
              matching: find.byType(PolylineLayer<String>),
            ),
          )
          .polylines;
      expect(polylines, hasLength(673 + 123));

      // A pinch: 9 frames from 8.05 to 8.45, panning a little each frame.
      for (var i = 1; i <= 9; i++) {
        controller.move(
          LatLng(center.latitude + i * 0.01, center.longitude - i * 0.01),
          8 + i * 0.05,
        );
        await tester.pump(const Duration(milliseconds: 16));
        expect(rule.calls, calls, reason: 'frame $i');
        expect(identical(tester.widget(referenceLayer), lines), isTrue);
        expect(identical(tester.widget(labelsLayer), labels), isTrue);
      }
      await tester.pumpAndSettle();
      expect(rule.calls, calls);

      // Across a half level: one call, a new names' layer, the same lines.
      controller.move(center, 8.5);
      await tester.pump(const Duration(milliseconds: 16));
      expect(rule.calls, calls + 1);
      expect(rule.zooms.last, 8.5);
      expect(identical(tester.widget(referenceLayer), lines), isTrue);
      expect(identical(tester.widget(labelsLayer), labels), isFalse);
      final regrouped = tester.widget(labelsLayer);
      for (var i = 1; i <= 5; i++) {
        controller.move(center, 8.5 + i * 0.08);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(rule.calls, calls + 1);
      expect(identical(tester.widget(labelsLayer), regrouped), isTrue);

      // Past maxZoom: neither layer; back: the lines' layer made once.
      controller.move(center, 10.6);
      await tester.pumpAndSettle();
      expect(referenceLayer, findsNothing);
      expect(labelsLayer, findsNothing);
      expect(rule.calls, calls + 1);
      controller.move(center, 10.2);
      await tester.pumpAndSettle();
      expect(rule.calls, calls + 2);
      expect(referenceLayer, findsOneWidget);
      expect(labelsLayer, findsOneWidget);
      final back = tester.widget(referenceLayer);
      controller.move(center, 10.4);
      await tester.pump(const Duration(milliseconds: 16));
      expect(identical(tester.widget(referenceLayer), back), isTrue);
      expect(rule.calls, calls + 2);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-45 AC1: four buttons on a short map', () {
    testWidgets('QA S04-45 AC1: on 640 x 360 dp at 2.0x, offline, with one '
        'property not placed and the switch on, the four map buttons are '
        'on the map, clear of each other and of the status cards; "Map '
        'layers" opens its sheet with no overflow and the switch turns', (
      tester,
    ) async {
      await phone(tester, 2.0);
      tester.view.physicalSize = const Size(1920, 1080);
      final (f, _, _) = await panhandle();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      f.app.network.online = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...f.app.overrides,
            ...mapOverrides(tiles: f.tiles, location: f.location),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      await enterOverview(tester);
      expect(tester.takeException(), isNull);
      expect(find.text(overviewOfflineBannerText), findsOneWidget);
      expect(find.byType(NotOnMapCard), findsOneWidget);

      final map = mapRect(tester);
      final buttons = [
        for (final tip in [
          'Zoom in',
          'Zoom out',
          OverviewTexts.showAll,
          // 'Map layers' until S09-1 (M4).
          'Layers',
        ])
          tester.getRect(find.byTooltip(tip)),
      ];
      final cards = tester.getRect(
        find
            .ancestor(
              of: find.byType(NotOnMapCard),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
      );
      for (final (i, b) in buttons.indexed) {
        expect(b.width, greaterThanOrEqualTo(48));
        expect(b.height, greaterThanOrEqualTo(48));
        expect(map.intersect(b), b, reason: 'button $i inside the map $map');
        expect(cards.overlaps(b), isFalse, reason: 'button $i and $cards');
        for (final other in buttons.skip(i + 1)) {
          expect(b.overlaps(other), isFalse, reason: 'button $i and $other');
        }
      }
      debugPrint(
        'QA S04-45 short map: map $map, buttons $buttons, cards $cards',
      );
      expect(find.byType(MapOverlays), findsOneWidget);

      await tester.tap(layersButton);
      await tester.pumpAndSettle();
      expect(layersSheet, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(countySwitch);
      await tester.pumpAndSettle();
      expect(switchValue(tester), isTrue);
      await turn(tester);
      expect(switchValue(tester), isFalse);
      expect(await stored(f), 'false');
      expect(tester.takeException(), isNull);
      await closeLayers(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
