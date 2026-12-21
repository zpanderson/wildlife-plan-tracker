// S04-45 on the overview: the "Map layers" button and sheet (AC1), the
// setting kept on the phone (AC2), the county lines with the option on
// (AC3), the names worked out only on a regroup (AC9), no button without
// the file (AC10), and a property's own map without lines or names (AC11).
// The fake surface, and the real one (flutter_map) for the lines' layer and
// the tile requests.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart'
    show PropertiesCompanion;
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/county_names.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/reference_data.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines_provider.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFilterTexts;
import 'package:wildlife_plan_tracker/features/map/map_layers_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import '../plan/plan_edit_qa_test.dart'
    show expectGuidelines, loadRoboto, materialFonts;
import 'map_overview_test.dart' show enterOverview, overview;
import 'overview_map_test.dart'
    show markerLabels, openOverview, setColumns, setZoom, tapMarker, twoPlaced;
import 'overview_reference_lines_test.dart' show linesOf, pumpWith;

Finder get layersButton => find.byTooltip(MapLayersTexts.title);

Finder get layersSheet => find.byType(MapLayersSheet);

Finder get countySwitch =>
    find.byKey(const ValueKey('map-layers-county-lines'));

/// The switch's value as shown.
bool switchValue(WidgetTester tester) =>
    tester.widget<SwitchListTile>(countySwitch).value;

Future<void> openLayers(WidgetTester tester) async {
  await tester.tap(layersButton);
  await tester.pumpAndSettle();
  expect(layersSheet, findsOneWidget);
}

Future<void> closeLayers(WidgetTester tester) async {
  Navigator.of(tester.element(layersSheet)).pop();
  await tester.pumpAndSettle();
  expect(layersSheet, findsNothing);
}

/// Turns the switch, with the sheet open.
Future<void> turn(WidgetTester tester) async {
  await tester.tap(countySwitch);
  await tester.pumpAndSettle();
}

Future<String?> stored(FeatureTestApp f) =>
    f.app.settings.getValue(SettingKeys.mapCountyLines);

/// The ids of the scene's reference lines, in order.
List<String> lineIds(FeatureTestApp f) => [for (final l in linesOf(f)) l.id];

List<String> nameTexts(FeatureTestApp f) => [
  for (final l in f.surface.scene.referenceLabels) l.text,
];

void expectCounties(SceneReferenceLine counties) {
  expect(counties.id, 'counties');
  expect(counties.rings, hasLength(673));
  expect(counties.color, 0xFFBDBDBD);
  expect(counties.color >>> 24, 0xFF, reason: 'opaque');
  expect(counties.width, 1);
}

/// Whether [a] and [b] hold the same objects in the same order.
bool sameObjects(List<Object> a, List<Object> b) =>
    a.length == b.length &&
    [for (var i = 0; i < a.length; i++) identical(a[i], b[i])].every((x) => x);

/// A rule that counts its calls (AC9's seam).
class CountingRule {
  var calls = 0;
  final zooms = <double>[];

  List<CountyName> call(
    List<ReferenceCounty> counties, {
    required double zoom,
    required double maxZoom,
    required double textScale,
    List<WorldBox> markerBoxes = const [],
  }) {
    calls++;
    zooms.add(zoom);
    return placeCountyNames(
      counties,
      zoom: zoom,
      maxZoom: maxZoom,
      textScale: textScale,
      markerBoxes: markerBoxes,
    );
  }

  Override get override => countyNamesRuleProvider.overrideWithValue(call);
}

void main() {
  group('S04-45 AC1: the "Map layers" button and sheet', () {
    testWidgets('S04-45 AC1: the overview has a fourth map button, "Map '
        'layers", 48 dp, under "Show all properties"; it opens "Map layers" '
        'with the switch off on a fresh install and the line under it', (
      tester,
    ) async {
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      expect(await stored(f), isNull, reason: 'a fresh install');
      expect(layersButton, findsOneWidget);
      final size = tester.getSize(layersButton);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      final showAll = tester.getRect(find.byTooltip(OverviewTexts.showAll));
      final layers = tester.getRect(layersButton);
      expect(layers.top, greaterThanOrEqualTo(showAll.bottom));
      expect(layers.center.dx, closeTo(showAll.center.dx, 0.5));
      expect(
        find.descendant(of: layersButton, matching: find.byIcon(Icons.layers)),
        findsOneWidget,
      );

      await openLayers(tester);
      expect(
        find.descendant(of: layersSheet, matching: find.text('Map layers')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: countySwitch,
          matching: find.text('County lines and names'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: countySwitch,
          matching: find.text(
            'Approximate. They show when the map is zoomed out.',
          ),
        ),
        findsOneWidget,
      );
      expect(switchValue(tester), isFalse);
      // Opening it changes nothing.
      expect(await stored(f), isNull);
      expect(lineIds(f), isEmpty, reason: 'the fit is past maxZoom');
      expect(tester.takeException(), isNull);
    });

    testWidgets("S04-45 AC1: a property's own map has no county lines switch "
        '(O44)', (tester) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      await f.pump(tester);
      await openMapTab(tester);
      expect(overview, findsNothing);
      expect(find.byTooltip('Go to my location'), findsOneWidget);
      // S08-12 (2026-12-21): a property's map has "Map layers" for the
      // zoom buttons' switch (Q285), but no county lines switch in it
      // (O44), and no overview map button. 2026-12-21 (QA Sprint 8
      // observation 3): it is in the filter sheet's title row, not the app
      // bar.
      expect(find.byKey(const ValueKey('overview-map-layers')), findsNothing);
      expect(layersButton, findsNothing);
      await tester.tap(find.byTooltip(MapFilterTexts.action));
      await tester.pumpAndSettle();
      expect(layersButton, findsOneWidget);
      await openLayers(tester);
      expect(countySwitch, findsNothing);
      expect(
        find.byKey(const ValueKey('map-layers-zoom-buttons')),
        findsOneWidget,
      );
    });

    for (final brightness in Brightness.values) {
      testWidgets('S04-45 AC1: the sheet passes the tap target and text '
          'contrast guidelines in the ${brightness.name} theme', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (f, _, _) = await twoPlaced();
        await openOverview(tester, f);
        await openLayers(tester);
        expect(Theme.of(tester.element(layersSheet)).brightness, brightness);
        await expectGuidelines(tester, 'Map layers, off');
        await turn(tester);
        await expectGuidelines(tester, 'Map layers, on');
      });
    }

    testWidgets('S04-45 AC1: nothing overflows at 320 dp with 2.0x text, in '
        'Roboto, and the switch can be turned', (tester) async {
      final fonts = materialFonts();
      if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
      await tester.runAsync(() => loadRoboto(fonts));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(640, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      expect(tester.takeException(), isNull);
      await openLayers(tester);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(layersSheet).width, lessThanOrEqualTo(320));
      final note = find.text(
        'Approximate. They show when the map is zoomed out.',
      );
      expect(tester.getRect(note).right, lessThanOrEqualTo(320));
      await turn(tester);
      expect(switchValue(tester), isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('S04-45 AC2: the choice is kept on this phone', () {
    testWidgets('S04-45 AC2: turning the switch on and off stores "true" '
        'and "false" under map.countyLines, and the choice is read again '
        'after a restart', (tester) async {
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      await openLayers(tester);
      await turn(tester);
      expect(switchValue(tester), isTrue);
      expect(await stored(f), 'true');
      await turn(tester);
      expect(switchValue(tester), isFalse);
      expect(await stored(f), 'false');
      await turn(tester);
      expect(await stored(f), 'true');

      // A restart: the app gone, then started again on the same database.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      await setZoom(tester, f, 8);
      expect(lineIds(f), ['counties', 'texas']);
      expect(nameTexts(f), isNotEmpty);
      await openLayers(tester);
      expect(switchValue(tester), isTrue);
    });

    for (final value in ['false', 'on']) {
      testWidgets('S04-45 AC2: a stored "$value" shows the switch off and '
          'draws no county line or name', (tester) async {
        final (f, _, _) = await twoPlaced();
        await f.app.settings.setValue(SettingKeys.mapCountyLines, value);
        await openOverview(tester, f);
        await setZoom(tester, f, 8);
        expect(lineIds(f), ['texas']);
        expect(nameTexts(f), isEmpty);
        await openLayers(tester);
        expect(switchValue(tester), isFalse);
      });
    }
  });

  group('S04-45 AC3: the county lines', () {
    for (final online in [true, false]) {
      testWidgets('S04-45 AC3: ${online ? 'with' : 'without'} signal, the '
          'switch on adds "counties" (673 runs, 1 dp, 0xFFBDBDBD, opaque) '
          'before "texas"; deeper than maxZoom neither shows; off, only '
          '"texas"; turning it changes the lines at once with no camera '
          'move', (tester) async {
        final (f, _, _) = await twoPlaced();
        f.app.network.online = online;
        await openOverview(tester, f);
        if (!online) {
          expect(find.text(overviewOfflineBannerText), findsOneWidget);
        }
        await setZoom(tester, f, 9);
        expect(lineIds(f), ['texas']);
        final texas = linesOf(f).single;
        final moves = f.surface.camera!.moves.length;

        await openLayers(tester);
        await turn(tester);
        // At once, behind the sheet.
        expect(lineIds(f), ['counties', 'texas']);
        expectCounties(linesOf(f).first);
        expect(identical(linesOf(f).last, texas), isTrue);
        expect(nameTexts(f), isNotEmpty);
        await closeLayers(tester);
        expect(f.surface.camera!.moves, hasLength(moves));

        // The same objects after a regroup (S04-17 AC7).
        final counties = linesOf(f).first;
        await setZoom(tester, f, 10);
        expect(identical(linesOf(f).first, counties), isTrue);
        expect(identical(linesOf(f).last, texas), isTrue);

        // Deeper than maxZoom: neither line, and no name.
        await setZoom(tester, f, 10.5);
        expect(linesOf(f), isEmpty);
        expect(nameTexts(f), isEmpty);
        await setZoom(tester, f, 10.4);
        expect(lineIds(f), ['counties', 'texas']);

        await openLayers(tester);
        await turn(tester);
        expect(lineIds(f), ['texas']);
        expect(identical(linesOf(f).single, texas), isTrue);
        expect(nameTexts(f), isEmpty);
        await closeLayers(tester);
        expect(f.surface.camera!.moves, hasLength(moves));
        expect(markerLabels(f), ['Bar B', 'Home Ranch']);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('S04-45 AC3: on the real surface, offline, the county lines '
        'are drawn in the reference layer under the outline, taking no '
        'taps, and turning the switch makes no request', (tester) async {
      final (f, _, _) = await twoPlaced();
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
      // A view of Texas, where the lines show.
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pumpAndSettle();
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final camera = map.mapController!.camera;
      expect(camera.zoom, lessThan(10.5));

      List<Polyline<String>> drawn() => tester
          .widget<PolylineLayer<String>>(
            find.descendant(
              of: find.byKey(const ValueKey('reference-layer')),
              matching: find.byType(PolylineLayer<String>),
            ),
          )
          .polylines;
      expect(drawn(), hasLength(123));
      final requests = f.tiles.requests.length;
      final checks = f.app.network.checked.length;

      await openLayers(tester);
      await turn(tester);
      await closeLayers(tester);
      final lines = drawn();
      expect(lines, hasLength(673 + 123));
      expect(lines.first.color, const Color(0xFFBDBDBD));
      expect(lines.first.strokeWidth, 1);
      expect(lines.last.color, const Color(0xFFFFFFFF));
      expect(lines.last.strokeWidth, 1.5);
      expect(
        tester.widget(find.byKey(const ValueKey('reference-layer'))),
        isA<IgnorePointer>(),
      );
      // No camera move, no tile asked for, no network check.
      final after = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .camera;
      expect(after.zoom, camera.zoom);
      expect(after.center, camera.center);
      expect(f.tiles.requests, hasLength(requests));
      expect(f.app.network.checked, hasLength(checks));
      expect(tester.takeException(), isNull);
    });
  });

  group('S04-45 AC9: the names are worked out only on a regroup', () {
    testWidgets('S04-45 AC9: the rule is called again when the markers '
        'regroup, the markers change or the switch changes; panning, '
        'zooming within a half level and selecting a marker don\'t call '
        'it', (tester) async {
      final (f, _, b) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      final rule = CountingRule();
      await pumpWith(tester, f, [rule.override]);
      await openMapTab(tester);
      await enterOverview(tester);
      // The fit (zoom 15 on the fake camera) is past maxZoom: no call.
      expect(rule.calls, 0);
      expect(nameTexts(f), isEmpty);

      await setZoom(tester, f, 8);
      expect(rule.calls, 1);
      expect(rule.zooms.last, 8);
      final names = f.surface.scene.referenceLabels;
      expect(names, isNotEmpty);

      // Panning.
      final camera = f.surface.camera!;
      for (final center in [GeoPoint(30.0, -97.0), GeoPoint(32.5, -101.0)]) {
        camera.center = center;
        camera.onChanged!();
        await tester.pumpAndSettle();
      }
      expect(rule.calls, 1);
      // Zooming within one half level.
      await setZoom(tester, f, 8.2);
      await setZoom(tester, f, 8.49);
      await setZoom(tester, f, 8);
      expect(rule.calls, 1);
      // Selecting a marker, and closing its sheet.
      await tapMarker(tester, f, f.surface.scene.properties.first.propertyId);
      expect(f.surface.scene.properties.last.selected, isTrue);
      Navigator.of(tester.element(find.byType(OverviewMarkerSheet))).pop();
      await tester.pumpAndSettle();
      expect(rule.calls, 1);
      // A rename leaves the markers' boxes as they are.
      await setColumns(
        f,
        b.id,
        const PropertiesCompanion(name: Value('Bar C')),
      );
      await tester.pumpAndSettle();
      expect(markerLabels(f), contains('Bar C'));
      expect(rule.calls, 1);
      expect(sameObjects(f.surface.scene.referenceLabels, names), isTrue);

      // A regroup.
      await setZoom(tester, f, 8.5);
      expect(rule.calls, 2);
      expect(rule.zooms.last, 8.5);
      await setZoom(tester, f, 10.5);
      expect(rule.calls, 2, reason: 'past maxZoom');
      expect(nameTexts(f), isEmpty);
      await setZoom(tester, f, 10);
      expect(rule.calls, 3);

      // The set of markers changes: Bar B placed elsewhere. The fit
      // that follows goes past maxZoom (no call).
      await f.app.properties.setMapPoint(b.id, GeoPoint(29.4, -98.5));
      await tester.pumpAndSettle();
      expect(rule.calls, 4);
      await setZoom(tester, f, 10);
      expect(rule.calls, 5);

      // The switch.
      await openLayers(tester);
      await turn(tester);
      expect(nameTexts(f), isEmpty);
      expect(rule.calls, 5);
      await turn(tester);
      expect(rule.calls, 6);
      expect(nameTexts(f), isNotEmpty);
      await closeLayers(tester);
      expect(rule.calls, 6);
    });

    testWidgets('S04-45 AC9 (reading): a change in the phone\'s text size is '
        'a change in the rule\'s input, so it calls the rule once, with the '
        'new scale; fewer names fit', (tester) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      final rule = CountingRule();
      await pumpWith(tester, f, [rule.override]);
      await openMapTab(tester);
      await enterOverview(tester);
      await setZoom(tester, f, 8);
      expect(rule.calls, 1);
      final atOne = nameTexts(f).length;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(rule.calls, 2);
      expect(nameTexts(f).length, lessThan(atOne));
      await tester.pumpAndSettle();
      expect(rule.calls, 2);
    });

    testWidgets('S04-45 AC9: the names the overview draws are the rule\'s '
        'for its markers, clear of them as drawn', (tester) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      await openOverview(tester, f);
      await setZoom(tester, f, 8);
      final lines = await tester.runAsync(
        () =>
            ProviderScope.containerOf(tester.element(overview))
                .read(overviewReferenceLinesProvider.future),
      );
      final markers = [
        for (final p in f.surface.scene.properties)
          overviewMarkerDrawnBox(p.point, 8),
      ];
      final expected = placeCountyNames(
        lines!.data.counties,
        zoom: 8,
        maxZoom: lines.data.maxZoom,
        textScale: 1,
        markerBoxes: markers,
      );
      expect(f.surface.scene.referenceLabels, [
        for (final n in expected)
          SceneReferenceLabel(text: n.name, point: n.point),
      ]);
      expect(expected.length, lessThanOrEqualTo(238));
      expect(expected.length, greaterThan(200));
    });
  });

  group('S04-45 AC10: without the file', () {
    testWidgets('S04-45 AC10: when the file can\'t be read, the overview '
        'shows without lines or names, and with no "Map layers" button', (
      tester,
    ) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      await pumpWith(tester, f, [
        referenceLinesProvider.overrideWith(
          (ref) => throw const FormatException('broken'),
        ),
      ]);
      await openMapTab(tester);
      await enterOverview(tester);
      for (final zoom in [6.0, 8.0, 10.0]) {
        await setZoom(tester, f, zoom);
        expect(linesOf(f), isEmpty);
        expect(f.surface.scene.referenceLabels, isEmpty);
      }
      expect(markerLabels(f), ['Bar B', 'Home Ranch']);
      expect(layersButton, findsNothing);
      expect(find.byTooltip(OverviewTexts.showAll), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group("S04-45 AC11: a property's own map", () {
    testWidgets("S04-45 AC11: with the switch on, a property's own map has "
        'no reference lines and no names', (tester) async {
      final (f, _, _) = await twoPlaced();
      await f.app.settings.setValue(SettingKeys.mapCountyLines, 'true');
      await f.pump(tester);
      await openMapTab(tester);
      for (final zoom in [6.0, 8.0, 12.0]) {
        await setZoom(tester, f, zoom);
        expect(f.surface.scene.reference, isEmpty);
        expect(f.surface.scene.referenceLabels, isEmpty);
      }
      // And after a visit to the overview with them on.
      await enterOverview(tester);
      await setZoom(tester, f, 8);
      expect(lineIds(f), ['counties', 'texas']);
      expect(nameTexts(f), isNotEmpty);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      await setZoom(tester, f, 8);
      expect(f.surface.scene.reference, isEmpty);
      expect(f.surface.scene.referenceLabels, isEmpty);
    });
  });
}
