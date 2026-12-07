// S04-15: the overview map (MAP-14, D29; overview design 4.1 to 4.3, 4.5
// and 4.6, finding V5). The overlays shared by both maps (AC1), the markers
// and the fit (AC2), regrouping by half levels (AC3), a marker's sheet
// (AC4, AC6, AC10), "Open map" (AC5), when the camera fits again (AC7),
// offline (AC8), the buttons and what isn't there (AC9), and the layout at
// 360 x 640 dp with 1.3x text (AC11). With the fake surface. AC12 is the
// phone check.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/map_buttons.dart';
import 'package:wildlife_plan_tracker/features/map/map_overlays.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_data.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../core/app/current_property_selector_test.dart' show snapshot;
import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import '../../support/property_helpers.dart' show saveForm, typeIn;
import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'map_screen_round9a_qa_test.dart' show bundledCredit;
import 'overview_fit_cards_test.dart' show cardsTopPadding, fitBelowCards;
import 'map_overview_test.dart'
    show
        enterOverview,
        expectPropertyMap,
        openSwitcher,
        overview,
        overviewFlag,
        startA,
        startB;
import 'property_picker_test.dart'
    show chooseProperty, lastPropertyId, openHomeTab, placedB, sheetRow;

Finder get sheet => find.byType(OverviewMarkerSheet);

Finder rowOf(String name) => find.ancestor(
  of: find.text(name),
  matching: find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('overview-row-'),
  ),
);

Finder openMapIn(String name) => find.descendant(
  of: rowOf(name),
  matching: find.widgetWithText(FilledButton, OverviewTexts.openMap),
);

Finder get zoomInButton => find.byKey(const ValueKey('overview-zoom-in'));

/// The labels of the markers drawn, in order.
List<String?> markerLabels(FeatureTestApp f) => [
  for (final p in f.surface.scene.properties) p.label,
];

/// The camera's zoom set by hand, as a pinch would (QA observation 55: the
/// fake camera goes to zoom 15 after a fit, whatever the bounds).
Future<void> setZoom(WidgetTester tester, FeatureTestApp f, double zoom) async {
  final camera = f.surface.camera!;
  camera.zoom = zoom;
  camera.onChanged!();
  await tester.pumpAndSettle();
}

/// The overview's placed properties, as `OverviewData` reads them from the
/// stored rows.
Future<List<PlacedProperty>> placedOf(FeatureTestApp f) async =>
    OverviewData.of(await f.app.properties.getAll()).placed;

Future<OverviewStart> startOf(FeatureTestApp f) async =>
    overviewStart([for (final p in await placedOf(f)) p.point]);

Future<void> setColumns(
  FeatureTestApp f,
  String id,
  PropertiesCompanion columns,
) => (f.db.update(
  f.db.properties,
)..where((row) => row.id.equals(id))).write(columns);

Future<void> setAddressPoint(FeatureTestApp f, String id, GeoPoint point) =>
    setColumns(
      f,
      id,
      PropertiesCompanion(addressPoint: Value(toGeoJson(PointGeometry(point)))),
    );

Future<void> remove(FeatureTestApp f, String id) => setColumns(
  f,
  id,
  PropertiesCompanion(deletedAt: Value(DateTime.utc(2026, 12, 4))),
);

/// Home Ranch (current, with S03-6's rectangle as its boundary, in Llano
/// County, 1,250 acres) and Bar B (a placed point): far apart.
Future<(FeatureTestApp, Property, Property)> twoPlaced() async {
  final f = FeatureTestApp();
  final a = await f.app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
  );
  await f.app.setLastProperty(a.id);
  await f.app.properties.setBoundary(a.id, rectangle);
  final b = await f.app.addProperty('Bar B');
  await f.app.properties.setMapPoint(b.id, placedB);
  return (f, a, b);
}

/// Opens the Map tab and enters the overview.
Future<void> openOverview(WidgetTester tester, FeatureTestApp f) async {
  await f.pump(tester);
  await openMapTab(tester);
  await enterOverview(tester);
}

/// Taps the marker whose anchor is [id] and waits for its sheet.
Future<void> tapMarker(WidgetTester tester, FeatureTestApp f, String id) async {
  f.surface.tapProperty(id);
  await tester.pumpAndSettle();
  expect(sheet, findsOneWidget);
}

/// Three properties a few meters apart, one marker at zoom 15: Home Ranch
/// from its boundary (the rectangle's inner point), Bar B placed beside it
/// and Creek Place from its address beside that.
Future<(FeatureTestApp, Property, Property, Property)> threeTogether() async {
  final f = FeatureTestApp();
  final a = await f.app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
  );
  await f.app.setLastProperty(a.id);
  await f.app.properties.setBoundary(a.id, rectangle);
  final inner = (await placedOf(f)).single.point;
  final b = await f.app.addProperty('Bar B', county: 'Gillespie');
  await f.app.properties.setMapPoint(
    b.id,
    GeoPoint(inner.latitude + 0.0001, inner.longitude),
  );
  final c = await f.app.addProperty('Creek Place', totalAcres: 80);
  await setAddressPoint(
    f,
    c.id,
    GeoPoint(inner.latitude, inner.longitude + 0.0001),
  );
  return (f, a, b, c);
}

void main() {
  group('S04-15 AC1: the overlays are shared by both maps', () {
    test('S04-15 AC1: the overlay layout, the buttons, the banner, the '
        "snack bar's probe and the network check are in files of their own "
        'in features/map/, and both maps use them', () {
      String read(String name) =>
          File('lib/features/map/$name').readAsStringSync();
      final map = read('map_screen.dart');
      final overviewMap = read('overview_map.dart');
      for (final gone in [
        'class _MapOverlays',
        'class _MapButtons',
        'class _OfflineBanner',
        'class _SnackBarProbe',
        'class _CardsColumn',
        '_checkNetwork',
        '_onTilesFailed',
        '_onTilesRecovered',
      ]) {
        expect(map, isNot(contains(gone)), reason: gone);
      }
      for (final (file, declares) in [
        ('map_overlays.dart', 'class MapOverlays '),
        ('map_overlays.dart', 'class MapSnackBarProbe '),
        ('map_buttons.dart', 'class MapButtons '),
        ('offline_banner.dart', 'class OfflineBanner '),
        ('network_watch.dart', 'mixin MapNetworkWatch'),
      ]) {
        expect(read(file), contains(declares), reason: file);
      }
      for (final source in [map, overviewMap]) {
        for (final use in [
          'MapOverlays(',
          'MapButtons(',
          'OfflineBanner(',
          'MapSnackBarProbe(',
          'with MapNetworkWatch<',
          'checkNetwork()',
          'onTilesFailed: onTilesFailed',
          'onTilesRecovered: onTilesRecovered',
        ]) {
          expect(source, contains(use), reason: use);
        }
      }
    });

    testWidgets('S04-15 AC1: the property map and the overview both lay out '
        'their overlays with MapOverlays and MapButtons, and each shows '
        'its own offline banner when tiles fail', (tester) async {
      final (f, _, _) = await twoPlaced();
      await f.pump(tester);
      await openMapTab(tester);
      expect(find.byType(MapOverlays), findsOneWidget);
      expect(find.byType(MapButtons), findsOneWidget);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(MapOverlays),
          matching: find.widgetWithText(OfflineBanner, offlineBannerText),
        ),
        findsOneWidget,
      );

      await enterOverview(tester);
      expect(find.byType(MapOverlays), findsOneWidget);
      expect(find.byType(MapButtons), findsOneWidget);
      expect(find.byType(OfflineBanner), findsNothing);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(MapOverlays),
          matching: find.widgetWithText(
            OfflineBanner,
            overviewOfflineBannerText,
          ),
        ),
        findsOneWidget,
      );
      // Tiles load again: the banner goes, as on the property's map.
      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsNothing);
    });
  });

  group('S04-15 AC2: the markers and the fit', () {
    testWidgets('S04-15 AC2: one marker per placed property, from any '
        'source, as S04-12 groups them; the camera fits by overviewStart '
        'when the overview opens; a property with no point has none', (
      tester,
    ) async {
      final (f, a, b) = await twoPlaced();
      final c = await f.app.addProperty('Creek Place');
      await setAddressPoint(f, c.id, gp(29.4241, -98.4936));
      await f.app.addProperty('Dry Creek'); // Not placed.
      await openOverview(tester, f);

      final placed = await placedOf(f);
      expect(
        [for (final p in placed) p.name],
        ['Bar B', 'Creek Place', 'Home Ranch'],
      );
      // Changed on 2026-12-05 (S04-46 AC3, v0.4.0 observation 79): with the
      // "Not on the map" card showing, the fit takes the top padding for
      // the status cards as laid out, so its markers sit below them.
      expect(f.surface.camera!.moves, [
        fitBelowCards(tester, overviewStart([for (final p in placed) p.point])),
      ]);
      expect(f.surface.camera!.moves.single, isA<FitToBounds>());

      await setZoom(tester, f, 9);
      final expected = buildOverviewScene(groupOverviewMarkers(placed, 9));
      expect(f.surface.scene.properties, expected.properties);
      expect(markerLabels(f), ['Bar B', 'Creek Place', 'Home Ranch']);
      expect(
        [for (final p in f.surface.scene.properties) p.propertyId],
        [b.id, c.id, a.id],
      );
      expect(markerLabels(f), isNot(contains('Dry Creek')));

      // At zoom 5 the three share a marker.
      await setZoom(tester, f, 5);
      expect(markerLabels(f), ['3 properties']);
      expect(f.surface.scene.properties.single.memberIds, [b.id, c.id, a.id]);
    });

    testWidgets('S04-15 AC2: one placed property (the other not): a view of '
        'Texas stretched to hold it', (tester) async {
      final f = FeatureTestApp();
      final a = await f.property('Home Ranch');
      await f.app.properties.setMapPoint(a.id, gp(36.7, -97.1)); // Oklahoma
      await f.app.addProperty('Bar B');
      await openOverview(tester, f);
      // Changed on 2026-12-05 (S04-46 AC3, v0.4.0 observation 79): with the
      // "Not on the map" card showing, the fit takes the top padding for
      // the status cards as laid out, so its markers sit below them.
      expect(f.surface.camera!.moves, [
        FitToBounds(
          GeoBounds.around([
            texasBounds.southWest,
            texasBounds.northEast,
            gp(36.7, -97.1),
          ]),
          padding: overviewFitPadding,
          topPadding: cardsTopPadding(tester),
          maxZoom: propertyZoom,
        ),
      ]);
      expect(markerLabels(f), ['Home Ranch']);
    });

    testWidgets('S04-15 AC2: no marker is drawn before the camera has a '
        'zoom, so none is grouped for a zoom it isn\'t at', (tester) async {
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      // Changed on 2026-12-05 (S04-18): a property's own map now passes
      // onPropertyTap too, so the overview's surfaces are told apart by
      // their long-press, which only the property's map has.
      final overviewSurfaces = f.surface.built.where(
        (s) => s.onLongPress == null,
      );
      expect(overviewSurfaces.first.scene.properties, isEmpty);
      expect(f.surface.scene.properties, hasLength(2));
    });
  });

  group('S04-15 AC3: regrouping by half levels', () {
    // 3.5° of longitude apart: 79.7 dp at zoom 5.0 (one marker), 108.8 dp
    // at 5.45 and 112.7 dp at 5.5 (two).
    Future<FeatureTestApp> apart() async {
      final f = FeatureTestApp();
      final a = await f.property('Alpha Ranch');
      await f.app.properties.setMapPoint(a.id, gp(31.0, -100.0));
      final b = await f.app.addProperty('Beta Ranch');
      await f.app.properties.setMapPoint(b.id, gp(31.0, -96.5));
      return f;
    }

    testWidgets('S04-15 AC3: markers are grouped at the zoom rounded down '
        "to a half level; a pinch within one half level doesn't regroup, "
        'and crossing into the next one does', (tester) async {
      final f = await apart();
      await openOverview(tester, f);
      final placed = await placedOf(f);
      // The case is real: grouped at the camera's own zoom, 5.45 would
      // split them.
      expect(groupOverviewMarkers(placed, 5.0), hasLength(1));
      expect(groupOverviewMarkers(placed, 5.45), hasLength(2));

      await setZoom(tester, f, 5.2);
      expect(markerLabels(f), ['2 properties']);
      final scene = f.surface.scene;

      for (final zoom in [5.0, 5.3, 5.45, 5.4999]) {
        await setZoom(tester, f, zoom);
        expect(markerLabels(f), ['2 properties'], reason: '$zoom');
        expect(f.surface.scene, same(scene), reason: '$zoom');
      }

      await setZoom(tester, f, 5.5);
      expect(markerLabels(f), ['Alpha Ranch', 'Beta Ranch']);
      await setZoom(tester, f, 5.9);
      expect(markerLabels(f), ['Alpha Ranch', 'Beta Ranch']);
      await setZoom(tester, f, 4.99);
      expect(markerLabels(f), ['2 properties']);
    });

    testWidgets('S04-15 AC3: "+" and "−" regroup as a pinch does', (
      tester,
    ) async {
      final f = await apart();
      await openOverview(tester, f);
      await setZoom(tester, f, 5.2);
      expect(markerLabels(f), ['2 properties']);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pumpAndSettle();
      expect(f.surface.camera!.zoom, 6.2);
      expect(markerLabels(f), ['Alpha Ranch', 'Beta Ranch']);
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pumpAndSettle();
      expect(markerLabels(f), ['2 properties']);
    });
  });

  group("S04-15 AC4: a marker's sheet", () {
    testWidgets('S04-15 AC4: tapping a marker opens its sheet: the name, '
        'county and acres, where the point comes from and "Open map"; the '
        'marker is drawn selected while it is open; the tap changes '
        'nothing', (tester) async {
      final (f, a, _) = await twoPlaced();
      await openOverview(tester, f);
      final before = await snapshot(f.db);
      expect(f.surface.scene.properties.any((p) => p.selected), isFalse);

      await tapMarker(tester, f, a.id);
      expect(
        find.descendant(of: sheet, matching: find.text('Home Ranch')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Llano County · 1,250 acres'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('From the property boundary'),
        ),
        findsOneWidget,
      );
      expect(openMapIn('Home Ranch'), findsOneWidget);
      // One property: no title and no "Zoom in".
      expect(find.textContaining('properties here'), findsNothing);
      expect(zoomInButton, findsNothing);

      final selected = f.surface.scene.properties.last;
      expect(selected.selected, isTrue);
      expect(selected.propertyId, a.id);
      expect(f.surface.scene.properties.where((p) => p.selected), hasLength(1));

      // Nothing changed: the current property, and every stored row.
      expect(overviewFlag(tester), isTrue);
      expect(await lastPropertyId(f.app), a.id);
      expect(await snapshot(f.db), before);

      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(f.surface.scene.properties.any((p) => p.selected), isFalse);
      expect(overview, findsOneWidget);
      expect(await snapshot(f.db), before);
      await openHomeTab(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
    });

    // Changed on 2026-12-04 for S04-16 AC7 (v0.4.0 observation 73, Q190):
    // the name was "on two lines at most" (maxLines 2, an ellipsis); it is
    // now in full on as many lines as it needs, with no line limit.
    testWidgets("S04-15 AC4: each source's text, and the name in full "
        '(S04-16 AC7: on as many lines as it needs)', (tester) async {
      final (f, a, b, c) = await threeTogether();
      const long =
          'Rancho Las Golondrinas on the Upper Frio River, North Pasture';
      await setColumns(f, b.id, const PropertiesCompanion(name: Value(long)));
      await openOverview(tester, f);
      expect(markerLabels(f), ['3 properties']);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);

      expect(
        find.descendant(
          of: rowOf('Home Ranch'),
          matching: find.text('From the property boundary'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rowOf(long),
          matching: find.text('Placed on the map'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rowOf('Creek Place'),
          matching: find.text('From the address (approximate)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rowOf(long),
          matching: find.text('Gillespie County'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rowOf('Creek Place'),
          matching: find.text('80 acres'),
        ),
        findsOneWidget,
      );
      final name = tester.widget<Text>(find.text(long));
      expect(name.maxLines, isNull);
      expect(name.overflow, isNot(TextOverflow.ellipsis));
      // The full name is on the row, not the marker's shortened label.
      expect(find.text(long), findsOneWidget);
      expect(
        tester.getSize(find.text(long)).height,
        greaterThan(tester.getSize(find.text('Creek Place')).height),
      );
      // Rows in the marker's order: its anchor (first by name) first.
      expect(f.surface.scene.properties.single.memberIds, [c.id, a.id, b.id]);
      expect(
        tester.getTopLeft(rowOf('Creek Place')).dy,
        lessThan(tester.getTopLeft(rowOf('Home Ranch')).dy),
      );
      expect(
        tester.getTopLeft(rowOf('Home Ranch')).dy,
        lessThan(tester.getTopLeft(rowOf(long)).dy),
      );
    });
  });

  group('S04-15 AC5: "Open map"', () {
    for (final (name, start) in [('Bar B', startB), ('Home Ranch', startA)]) {
      testWidgets('S04-15 AC5: "Open map" on $name makes it current (Home '
          'shows it), ends the overview, and the Map tab shows its map '
          'where mapStart says', (tester) async {
        final (f, a, b) = await twoPlaced();
        await openOverview(tester, f);
        final overviewCamera = f.surface.camera;
        final id = name == 'Bar B' ? b.id : a.id;

        await tapMarker(tester, f, id);
        await tester.tap(openMapIn(name));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expectPropertyMap(
          tester,
          f,
          name: name,
          start: start,
          overviewCamera: overviewCamera,
        );
        expect(await lastPropertyId(f.app), id);
        await openHomeTab(tester);
        expect(appBarText(name), findsOneWidget);
      });
    }

    for (final via in ['"Open map"', '"Switch property" on the overview']) {
      testWidgets('S04-15 AC5: when the stored choice is read back late, as '
          'on a phone, choosing Bar B by $via keeps the overview until it '
          'is, and the property that was current is never drawn on the way '
          '(S04-14 reading 5, QA observation 63)', (tester) async {
        final (f, a, b) = await twoPlaced();
        // `lastPropertyId` as a stream the test feeds, so the stored choice
        // reaches the current property late.
        final lastIds = StreamController<String?>();
        addTearDown(lastIds.close);
        lastIds.add(a.id);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...f.app.overrides,
              ...mapOverrides(
                tiles: f.tiles,
                surface: f.surface,
                location: f.location,
              ),
              lastPropertyIdProvider.overrideWith((ref) => lastIds.stream),
            ],
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await openMapTab(tester);
        await enterOverview(tester);
        final built = f.surface.built.length;

        if (via == '"Open map"') {
          await tapMarker(tester, f, b.id);
          await tester.tap(openMapIn('Bar B'));
        } else {
          await openSwitcher(tester);
          await tester.tap(sheetRow('Bar B'));
        }
        await tester.pumpAndSettle();
        // Stored, but not read back yet: the overview stays on.
        expect(await lastPropertyId(f.app), b.id);
        expect(overviewFlag(tester), isTrue);
        expect(overview, findsOneWidget);
        // Changed on 2026-12-05 (S04-18): a property's map is told apart by
        // its long-press, since it now passes onPropertyTap as well.
        expect(
          f.surface.built.skip(built).where((s) => s.onLongPress != null),
          isEmpty,
          reason: 'no property map was built while A was current',
        );

        lastIds.add(b.id);
        await tester.pumpAndSettle();
        expect(find.text('Switch property'), findsNothing);
        expectPropertyMap(tester, f, name: 'Bar B', start: startB);
        for (final surface in f.surface.built.skip(built)) {
          expect(surface.scene.boundary, isEmpty, reason: "A's boundary");
        }
      });
    }

    testWidgets('S04-15 AC5: after "Open map", the overview can be entered '
        'again and left by back as before', (tester) async {
      final (f, _, b) = await twoPlaced();
      await openOverview(tester, f);
      await tapMarker(tester, f, b.id);
      await tester.tap(openMapIn('Bar B'));
      await tester.pumpAndSettle();
      expect(appBarText('Bar B'), findsOneWidget);

      await enterOverview(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expectPropertyMap(tester, f, name: 'Bar B', start: startB);
    });
  });

  group("S04-15 AC6: a group's sheet", () {
    testWidgets('S04-15 AC6: a marker for three: "3 properties here", and '
        '"Zoom in" fits them no deeper than propertyZoom and closes the '
        'sheet', (tester) async {
      final (f, _, _, _) = await threeTogether();
      await openOverview(tester, f);
      final placed = await placedOf(f);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      expect(
        find.descendant(of: sheet, matching: find.text('3 properties here')),
        findsOneWidget,
      );
      for (final row in ['Home Ranch', 'Bar B', 'Creek Place']) {
        expect(openMapIn(row), findsOneWidget, reason: row);
      }
      expect(zoomInButton, findsOneWidget);
      expect(tester.getSize(zoomInButton).height, greaterThanOrEqualTo(48));
      final moves = f.surface.camera!.moves.length;

      await tester.tap(zoomInButton);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(f.surface.camera!.moves, hasLength(moves + 1));
      expect(
        f.surface.camera!.moves.last,
        FitToBounds(
          GeoBounds.around([for (final p in placed) p.point]),
          padding: overviewFitPadding,
          maxZoom: propertyZoom,
        ),
      );
      expect(f.surface.scene.properties.any((p) => p.selected), isFalse);
      expect(overview, findsOneWidget);
    });

    testWidgets('S04-15 AC6: properties that all share one point: "2 '
        'properties here" and no "Zoom in"', (tester) async {
      final f = FeatureTestApp();
      final a = await f.property('Home Ranch');
      await f.app.properties.setMapPoint(a.id, placedB);
      final b = await f.app.addProperty('Bar B');
      await f.app.properties.setMapPoint(b.id, placedB);
      await openOverview(tester, f);
      expect(f.surface.camera!.moves, [CenterOn(placedB, propertyZoom)]);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      expect(find.text('2 properties here'), findsOneWidget);
      expect(zoomInButton, findsNothing);
      expect(find.text(OverviewTexts.zoomIn), findsNothing);
      expect(openMapIn('Home Ranch'), findsOneWidget);
      expect(openMapIn('Bar B'), findsOneWidget);
    });

    testWidgets('S04-15 AC6: a sheet of 50 rows scrolls, and the last '
        'row\'s "Open map" can be reached and works', (tester) async {
      final f = FeatureTestApp();
      String nameOf(int i) => 'Ranch ${i.toString().padLeft(2, '0')}';
      for (var i = 0; i < 50; i++) {
        final p = await f.app.addProperty(nameOf(i));
        if (i == 0) await f.app.setLastProperty(p.id);
        await f.app.properties.setMapPoint(
          p.id,
          gp(30.5 + i * 0.000001, -98.5),
        );
      }
      await openOverview(tester, f);
      expect(markerLabels(f), ['50 properties']);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      expect(find.text('50 properties here'), findsOneWidget);

      final list = find.descendant(
        of: find.byKey(const ValueKey('overview-sheet-rows')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(list).position;
      expect(position.maxScrollExtent, greaterThan(0));
      // Every row's "Open map" can be reached.
      for (final i in [0, 17, 33, 49]) {
        await tester.scrollUntilVisible(
          openMapIn(nameOf(i)),
          200,
          scrollable: list,
        );
        await tester.ensureVisible(openMapIn(nameOf(i)));
        await tester.pumpAndSettle();
        expect(openMapIn(nameOf(i)), findsOneWidget);
        final button = tester.getRect(openMapIn(nameOf(i)));
        final shown = tester.getRect(list);
        expect(button.top, greaterThanOrEqualTo(shown.top));
        expect(button.bottom, lessThanOrEqualTo(shown.bottom));
        expect(
          tester
              .hitTestOnBinding(button.center)
              .path
              .any(
                (entry) =>
                    entry.target == tester.renderObject(openMapIn(nameOf(i))),
              ),
          isTrue,
        );
      }
      await tester.tap(openMapIn(nameOf(49)));
      await tester.pumpAndSettle();
      expect(appBarText(nameOf(49)), findsOneWidget);
      expect(overview, findsNothing);
    });
  });

  group('S04-15 AC7: when the camera fits again', () {
    testWidgets('S04-15 AC7: it fits again when a property is placed, '
        'moved, removed or added', (tester) async {
      final (f, a, b) = await twoPlaced();
      final c = await f.app.addProperty('Creek Place');
      await openOverview(tester, f);
      final camera = f.surface.camera!;
      expect(camera.moves, hasLength(1));

      Future<void> expectFit(String why) async {
        await tester.pumpAndSettle();
        expect(
          camera.moves.last,
          overviewCameraMove(await startOf(f)),
          reason: why,
        );
      }

      await f.app.properties.setMapPoint(c.id, gp(29.4241, -98.4936));
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(2), reason: 'placed');
      await expectFit('placed');

      await f.app.properties.setMapPoint(b.id, gp(32.7767, -96.7970));
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(3), reason: 'moved');
      await expectFit('moved');

      await remove(f, c.id);
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(4), reason: 'removed');
      await expectFit('removed');

      final d = await f.app.addProperty('Dry Creek');
      await tester.pumpAndSettle();
      // Added with no point: the placed points are as they were.
      expect(camera.moves, hasLength(4), reason: 'added, not placed');
      await setAddressPoint(f, d.id, gp(31.5493, -97.1467));
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(5), reason: 'added');
      await expectFit('added');

      // The boundary moved: Home Ranch's inner point moves with it.
      await f.app.properties.setBoundary(
        a.id,
        AreaGeometry([
          AreaPart([
            gp(31.00, -99.00),
            gp(31.00, -98.99),
            gp(31.01, -98.99),
            gp(31.01, -99.00),
          ]),
        ]),
      );
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(6), reason: 'boundary moved');
      await expectFit('boundary moved');
    });

    testWidgets('S04-15 AC7: renaming a property or changing its acres '
        "doesn't move the camera; \"Show all properties\" fits again", (
      tester,
    ) async {
      final (f, a, b) = await twoPlaced();
      await openOverview(tester, f);
      final camera = f.surface.camera!;
      await setZoom(tester, f, 11);
      camera.apply(CenterOn(gp(28.0, -97.0), 11));
      await tester.pumpAndSettle();
      final moves = camera.moves.length;

      await setColumns(
        f,
        b.id,
        const PropertiesCompanion(name: Value('Bar B West')),
      );
      await tester.pumpAndSettle();
      expect(markerLabels(f), contains('Bar B West'));
      await setColumns(
        f,
        a.id,
        const PropertiesCompanion(totalAcres: Value(2000)),
      );
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(moves));
      expect(camera.center, gp(28.0, -97.0));

      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(moves + 1));
      expect(camera.moves.last, overviewCameraMove(await startOf(f)));
      // Pressed again with nothing changed, it fits again.
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(moves + 2));
    });
  });

  group('S04-15 AC8: offline', () {
    for (final cause in ['no network', 'tiles failing']) {
      testWidgets('S04-15 AC8: with $cause, the banner reads the overview\'s '
          'text, and the markers, sheets and "Open map" all work', (
        tester,
      ) async {
        final (f, _, b) = await twoPlaced();
        if (cause == 'no network') f.app.network.online = false;
        await openOverview(tester, f);
        if (cause == 'tiles failing') {
          f.surface.tilesFailed();
          await tester.pumpAndSettle();
        }
        expect(find.text(overviewOfflineBannerText), findsOneWidget);
        expect(find.text(offlineBannerText), findsNothing);
        expect(
          overviewOfflineBannerText,
          "You're offline. Imagery you've viewed or saved still shows, and "
          'other areas stay blank until you reconnect. Your properties '
          'still show.',
        );
        expect(markerLabels(f), ['Bar B', 'Home Ranch']);

        await tapMarker(tester, f, b.id);
        expect(openMapIn('Bar B'), findsOneWidget);
        await tester.tap(openMapIn('Bar B'));
        await tester.pumpAndSettle();
        expectPropertyMap(tester, f, name: 'Bar B', start: startB);
      });
    }
  });

  group('S04-15 AC9: the buttons, and what the overview has not', () {
    testWidgets('S04-15 AC9: "+", "−" and "Show all properties", 48 dp '
        'each; no "Add", long-press, tap, crosshair, "Go to my location" '
        'or filter bar; it asks for no position', (tester) async {
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      for (final tooltip in ['Zoom in', 'Zoom out', OverviewTexts.showAll]) {
        final button = find.byTooltip(tooltip);
        expect(button, findsOneWidget, reason: tooltip);
        final size = tester.getSize(button);
        expect(size.width, greaterThanOrEqualTo(48), reason: tooltip);
        expect(size.height, greaterThanOrEqualTo(48), reason: tooltip);
      }
      expect(find.byTooltip('Go to my location'), findsNothing);
      expect(find.byIcon(Icons.my_location), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text(addLabel), findsNothing);
      expect(find.byKey(const ValueKey('map-crosshair')), findsNothing);
      expect(find.byKey(const ValueKey('map-filter-bar')), findsNothing);
      final surface = f.surface.surface;
      expect(surface.onLongPress, isNull);
      expect(surface.onTap, isNull);
      expect(surface.onFeatureTap, isNull);
      expect(surface.onBoundaryTap, isNull);
      expect(surface.onMarkerDrag, isNull);
      expect(surface.onVertexDrag, isNull);
      expect(surface.onPropertyTap, isNotNull);

      for (final tooltip in ['Zoom in', 'Zoom out', OverviewTexts.showAll]) {
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
      }
      await tapMarker(tester, f, f.surface.scene.properties.first.propertyId);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(f.location.calls, 0);
      expect(find.text(findingPositionText), findsNothing);
    });
  });

  group('S04-15 AC10: the sheet follows the overview and the live list', () {
    Future<(FeatureTestApp, Property, Property)> withSheet(
      WidgetTester tester,
    ) async {
      final (f, a, b) = await twoPlaced();
      await openOverview(tester, f);
      await tapMarker(tester, f, b.id);
      return (f, a, b);
    }

    void expectClosedOnMap(WidgetTester tester, FeatureTestApp f, String name) {
      expect(sheet, findsNothing);
      expect(overview, findsNothing);
      expect(appBarText(name), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    testWidgets("S04-15 AC10: choosing a property in Home's sheet closes "
        'the open marker sheet', (tester) async {
      final (f, _, _) = await withSheet(tester);
      await openHomeTab(tester);
      await chooseProperty(tester, 'Bar B');
      await openMapTab(tester);
      expectClosedOnMap(tester, f, 'Bar B');
    });

    testWidgets('S04-15 AC10: choosing the current property in Home\'s '
        'sheet closes it too', (tester) async {
      final (f, _, _) = await withSheet(tester);
      await openHomeTab(tester);
      await chooseProperty(tester, 'Home Ranch');
      await openMapTab(tester);
      expectClosedOnMap(tester, f, 'Home Ranch');
    });

    testWidgets('S04-15 AC10: tapping a property on the Properties tab '
        'closes it', (tester) async {
      final (f, _, _) = await withSheet(tester);
      await tester.tap(navTab('Properties'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.ancestor(of: find.text('Bar B'), matching: find.byType(ListTile)),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      expectClosedOnMap(tester, f, 'Bar B');
    });

    testWidgets('S04-15 AC10: a /home?propertyId= route (a tapped reminder) '
        'closes it', (tester) async {
      final (f, _, b) = await withSheet(tester);
      await goTo(tester, '/home?propertyId=${b.id}');
      await openMapTab(tester);
      expectClosedOnMap(tester, f, 'Bar B');
    });

    testWidgets('S04-15 AC10: saving a new property closes it', (tester) async {
      final (f, _, _) = await withSheet(tester);
      await openHomeTab(tester);
      await openSwitcher(tester);
      await tester.tap(sheetRow('Add property'));
      await tester.pumpAndSettle();
      await typeIn(tester, 'Name', 'Creek Place');
      await saveForm(tester);
      await tester.pumpAndSettle();
      await openMapTab(tester);
      expectClosedOnMap(tester, f, 'Creek Place');
    });

    testWidgets('S04-15 AC10: system back with the sheet open closes only '
        'the sheet; a second back ends the overview', (tester) async {
      final (f, _, _) = await withSheet(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(overview, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expectPropertyMap(tester, f, name: 'Home Ranch', start: startA);
    });

    testWidgets('S04-15 AC10: a property renamed while its sheet is open '
        'changes its row; one removed leaves it, and the sheet closes when '
        'no row is left', (tester) async {
      final (f, a, b, c) = await threeTogether();
      await openOverview(tester, f);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      expect(find.text('3 properties here'), findsOneWidget);

      await setColumns(
        f,
        b.id,
        const PropertiesCompanion(name: Value('Bar B West')),
      );
      await tester.pumpAndSettle();
      expect(rowOf('Bar B'), findsNothing);
      expect(rowOf('Bar B West'), findsOneWidget);
      expect(openMapIn('Bar B West'), findsOneWidget);

      await remove(f, c.id);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(rowOf('Creek Place'), findsNothing);
      expect(find.text('2 properties here'), findsOneWidget);

      // A third property, so the overview has two left and stays.
      await f.app.addProperty('Dry Creek');
      await remove(f, b.id);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(find.textContaining('properties here'), findsNothing);
      expect(rowOf('Home Ranch'), findsOneWidget);

      await remove(f, a.id);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(overview, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-15 AC10: a property in the sheet whose point is removed '
        'leaves it (it is no longer on the map)', (tester) async {
      final (f, _, b) = await withSheet(tester);
      await f.app.properties.clearMapPoint(b.id);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(overview, findsOneWidget);
      expect(markerLabels(f), ['Home Ranch']);
    });
  });

  group('S04-15: one property left', () {
    testWidgets('S04-15 (S04-14 reading 2): a property removed while the '
        'overview shows, leaving one, keeps the overview until it is left', (
      tester,
    ) async {
      final (f, a, b) = await twoPlaced();
      await openOverview(tester, f);
      await remove(f, b.id);
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      expect(markerLabels(f), ['Home Ranch']);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expectPropertyMap(tester, f, name: 'Home Ranch', start: startA);
      expect(a.id, isNotEmpty);
    });
  });

  group('S04-15 AC11: the layout at 360 x 640 dp and 1.3x text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S04-15 AC11: offline, in the ${brightness.name} theme, on '
          'the real surface, nothing overlaps the credit or the buttons, and '
          'the sheet passes androidTapTargetGuideline and '
          'textContrastGuideline', (tester) async {
        final fonts = materialFonts();
        if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
        await tester.runAsync(() => loadRoboto(fonts));
        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final handle = tester.ensureSemantics();

        final (f, _, _, _) = await threeTogether();
        await f.app.addProperty('Rancho Las Golondrinas on the Upper Frio');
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
        expect(Theme.of(tester.element(overview)).brightness, brightness);
        expect(tester.getSize(find.byType(MaterialApp)), const Size(360, 640));

        final credit = tester.getRect(find.text(bundledCredit()));
        final banner = tester
            .getRect(
              find.ancestor(
                of: find.text(overviewOfflineBannerText),
                matching: find.byType(Card),
              ),
            )
            .deflate(4);
        final buttons = [
          for (final tooltip in ['Zoom in', 'Zoom out', OverviewTexts.showAll])
            tester.getRect(find.byTooltip(tooltip)),
        ];
        final nav = tester.getRect(find.byType(NavigationBar));
        for (final rect in [banner, ...buttons]) {
          expect(rect.overlaps(credit), isFalse, reason: '$rect');
          expect(rect.bottom, lessThanOrEqualTo(credit.top), reason: '$rect');
        }
        for (final button in buttons) {
          expect(button.overlaps(banner), isFalse, reason: '$button');
          expect(button.width, greaterThanOrEqualTo(48));
          expect(button.height, greaterThanOrEqualTo(48));
        }
        expect(credit.bottom, lessThanOrEqualTo(nav.top));
        expect(tester.takeException(), isNull);

        // The marker on the real surface, then its sheet.
        await tester.tap(find.text('3 properties'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
        expect(find.text('3 properties here'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        expect(tester.takeException(), isNull);
        handle.dispose();
      });
    }
  });

  // QA round 18 (2026-12-07; S05-31 AC7, the developer's reading 5, D47):
  // the overview's buttons get the width limit that keeps them right of
  // the center square, since its center is always kept clear. With no
  // message none steps aside: on each size and text size of D47's grid,
  // offline, every button `MapButtons` is given shows, whole, 48 dp, on
  // the map, clear of the center square and of each other.
  group("QA S05-31 (round 18): the overview's buttons under D47", () {
    for (final phone in const [
      Size(320, 568),
      Size(360, 740),
      Size(360, 640),
      Size(640, 360),
      Size(568, 320),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('QA S05-31 AC7 (round 18): the overview on a '
            '${phone.width.toInt()} x ${phone.height.toInt()} dp phone at '
            '${scale}x text, offline, with no message: every button shows, '
            "whole and 48 dp, right of the map's center square", (
          tester,
        ) async {
          final fonts = materialFonts();
          if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
          await tester.runAsync(() => loadRoboto(fonts));
          tester.view.physicalSize = phone * 3;
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          final (f, _, _, _) = await threeTogether();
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

          final buttons = tester.widget<MapButtons>(find.byType(MapButtons));
          final count = 3 + buttons.more.length;
          final shown = find.descendant(
            of: find.byType(MapButtons),
            matching: find.byType(IconButton),
          );
          expect(shown, findsNWidgets(count));
          final map = tester.getRect(find.byType(MapSurface));
          final square = Rect.fromCenter(
            center: map.center,
            width: 48,
            height: 48,
          );
          final rects = [
            for (final element in shown.evaluate())
              tester.getRect(find.byElementPredicate((e) => e == element)),
          ];
          for (final (i, rect) in rects.indexed) {
            expect(rect.width, greaterThanOrEqualTo(48), reason: '$rect');
            expect(rect.height, greaterThanOrEqualTo(48), reason: '$rect');
            expect(map.contains(rect.topLeft), isTrue, reason: '$rect');
            expect(map.contains(rect.bottomRight), isTrue, reason: '$rect');
            expect(rect.left, greaterThanOrEqualTo(square.right + 8));
            for (final other in rects.skip(i + 1)) {
              expect(rect.overlaps(other), isFalse, reason: '$rect $other');
            }
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
