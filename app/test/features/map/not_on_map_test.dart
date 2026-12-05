// S04-16: properties that aren't on the map (MAP-14; overview design 4.4,
// finding V4). The texts in core/ (AC1), the card (AC2), "Not on the map"
// and its texts (AC3), "Place on map" from it (AC4), nothing rewritten
// (AC5), nothing placed (AC6), whole names in both sheets (AC7), what a
// screen reader hears (AC8). AC9 (the selector rebuilt while it waits) is
// in test/core/app/current_property_rebuild_test.dart.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/app/property_labels.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/not_on_map_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_data.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../core/app/current_property_selector_test.dart' show snapshot;
import '../../support/feature_helpers.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'map_overview_test.dart' show overview, overviewFlag;
import 'overview_fit_cards_test.dart' show fitBelowCards;
import 'overview_map_test.dart'
    show
        openMapIn,
        openOverview,
        placedOf,
        setColumns,
        tapMarker,
        threeTogether,
        twoPlaced;
import 'property_picker_test.dart' show lastPropertyId;

/// Boundary texts this version can't read: JSON (the column's check asks
/// for it) with a geometry type it doesn't know, as S04-12's AC1 tests
/// write one and a newer version might.
const unreadableBoundaries = [
  '{"type":"Curve","coordinates":[]}',
  '{"type":"CircularString","coordinates":[[-98.0,30.0],[-97.9,30.1],'
      '[-98.0,30.2]]}',
];

/// A stored point this version can't read.
const unreadablePoint = '{"type":"Curve","coordinates":[]}';

Finder get card => find.byKey(const ValueKey('overview-not-on-map-card'));
Finder get showButton => find.byKey(const ValueKey('overview-not-on-map-show'));
Finder get notOnMapSheet => find.byType(NotOnMapSheet);

Finder notOnMapRowOf(String name) => find.ancestor(
  of: find.text(name),
  matching: find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('not-on-map-row-'),
  ),
);

Finder placeIn(String name) => find.descendant(
  of: notOnMapRowOf(name),
  matching: find.widgetWithText(FilledButton, placeOnMapLabel),
);

/// The names of "Not on the map"'s rows, in order.
List<String> notOnMapNames(WidgetTester tester) => [
  for (final element
      in find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'not-on-map-row-',
                ),
          )
          .evaluate())
    (tester
            .widgetList<Text>(
              find.descendant(
                of: find.byWidget(element.widget),
                matching: find.byType(Text),
              ),
            )
            .first)
        .data!,
];

/// The reason's text on [name]'s row (its second text).
String reasonOf(WidgetTester tester, String name) => tester
    .widgetList<Text>(
      find.descendant(of: notOnMapRowOf(name), matching: find.byType(Text)),
    )
    .elementAt(1)
    .data!;

Future<void> showNotOnMap(WidgetTester tester) async {
  await tester.tap(showButton);
  await tester.pumpAndSettle();
  expect(notOnMapSheet, findsOneWidget);
  expect(find.text(OverviewTexts.notOnMapTitle), findsOneWidget);
}

/// The stored row of property [id], as SQLite gives it back.
Future<Map<String, Object?>> storedRow(FeatureTestApp f, String id) async =>
    (await f.db
            .customSelect(
              'SELECT * FROM properties WHERE id = ?',
              variables: [Variable.withString(id)],
            )
            .getSingle())
        .data;

/// Home Ranch and Bar B placed (S04-15's `twoPlaced`), plus Creek Place
/// with nothing stored and Dry Creek with only a boundary this version
/// can't read, and Old Mill with a placed point it can't read.
Future<
  (
    FeatureTestApp,
    ({Property a, Property b, Property creek, Property dry, Property mill}),
  )
>
withUnplaced() async {
  final (f, a, b) = await twoPlaced();
  final creek = await f.app.addProperty('Creek Place');
  final dry = await f.app.addProperty('Dry Creek');
  await setColumns(
    f,
    dry.id,
    PropertiesCompanion(boundary: Value(unreadableBoundaries.last)),
  );
  final mill = await f.app.addProperty('Old Mill');
  await setColumns(
    f,
    mill.id,
    const PropertiesCompanion(mapPoint: Value(unreadablePoint)),
  );
  return (f, (a: a, b: b, creek: creek, dry: dry, mill: mill));
}

/// 360 x 640 dp with Roboto at [scale] text.
Future<void> phone(WidgetTester tester, double scale) async {
  final fonts = materialFonts();
  if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
  await tester.runAsync(() => loadRoboto(fonts));
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// The longest name allowed (S01-7's 100 characters).
const longest =
    'Rancho Las Golondrinas on the Upper Frio River, North Pasture and '
    'the Old Schoolhouse Tract Unit 412';

/// Expects [name] laid out whole in its paragraph: no line limit, no
/// ellipsis, and every line of it within the paragraph's height.
void expectWhole(WidgetTester tester, String name, {required String why}) {
  final text = tester.widget<Text>(find.text(name));
  expect(text.maxLines, isNull, reason: why);
  expect(text.overflow, isNot(TextOverflow.ellipsis), reason: why);
  final paragraph = tester.renderObject<RenderParagraph>(find.text(name));
  expect(paragraph.didExceedMaxLines, isFalse, reason: why);
  final painter = TextPainter(
    text: paragraph.text,
    textDirection: TextDirection.ltr,
    textScaler: paragraph.textScaler,
  )..layout(maxWidth: paragraph.size.width);
  addTearDown(painter.dispose);
  expect(painter.didExceedMaxLines, isFalse, reason: why);
  expect(
    paragraph.size.height,
    greaterThanOrEqualTo(painter.height - 0.01),
    reason: why,
  );
  // More than two lines: the old limit would have cut it.
  final lines = painter.computeLineMetrics().length;
  expect(lines, greaterThan(2), reason: why);
}

/// Scrolls [target] into [list]'s view and expects it whole there and hit
/// by a tap at its center.
Future<void> expectReachable(
  WidgetTester tester,
  Finder target,
  Finder list, {
  required String why,
}) async {
  // From the top, so a row scrolled past is built again.
  tester.state<ScrollableState>(list).position.jumpTo(0);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(target, 100, scrollable: list);
  await tester.pumpAndSettle();
  final rect = tester.getRect(target);
  final view = tester.getRect(list);
  expect(rect.top, greaterThanOrEqualTo(view.top - 0.01), reason: why);
  expect(rect.bottom, lessThanOrEqualTo(view.bottom + 0.01), reason: why);
  expect(rect.height, greaterThanOrEqualTo(48), reason: why);
  expect(
    tester
        .hitTestOnBinding(rect.center)
        .path
        .any((e) => e.target == tester.renderObject(target)),
    isTrue,
    reason: why,
  );
}

void main() {
  group('S04-16 AC1: the texts live in core/', () {
    test('S04-16 AC1: "Not placed", the source texts and the reasons come '
        'from core/app/property_labels.dart', () {
      expect(notPlacedLabel, 'Not placed');
      expect(notOnMapReasonLabel(NotOnMapReason.noPoint), 'Not placed');
      expect(
        notOnMapReasonLabel(NotOnMapReason.unreadable),
        "Shape can't be shown in this version",
      );
      expect(
        notOnMapReasonLabel(NotOnMapReason.unreadable),
        unreadableShapeLabel,
      );
      expect(mapPointSourceLabel(MapPointSource.boundary), fromBoundaryLabel);
      expect(mapPointSourceLabel(MapPointSource.placed), placedOnMapLabel);
      expect(mapPointSourceLabel(MapPointSource.address), fromAddressLabel);
    });

    test('S04-16 AC1: the texts are declared once, in core/; Property '
        "details' row and the overview's sheets read them from there; "
        'features/map/ imports nothing from features/properties/', () {
      String code(String path) => File('lib/$path').readAsStringSync();
      const texts = {
        'notPlacedLabel': "'Not placed'",
        'fromBoundaryLabel': "'From the property boundary'",
        'placedOnMapLabel': "'Placed on the map'",
        'fromAddressLabel': "'From the address (approximate)'",
      };
      final labels = code('core/app/property_labels.dart');
      for (final MapEntry(key: name, value: text) in texts.entries) {
        expect(labels, contains('const $name = $text;'), reason: name);
      }
      // Declared nowhere else in lib/, and the words appear nowhere else.
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        if (file.path.endsWith('core/app/property_labels.dart')) continue;
        final source = file.readAsStringSync();
        for (final MapEntry(key: name, value: text) in texts.entries) {
          expect(source, isNot(contains('const $name ')), reason: file.path);
          expect(source, isNot(contains(text)), reason: file.path);
        }
      }
      // Property details' row reads them from there (through
      // property_texts.dart, which re-exports the file).
      final row = code('features/properties/map_point_row.dart');
      expect(row, contains('notPlacedLabel'));
      expect(row, contains('mapPointSourceLabel('));
      expect(
        code('features/properties/property_texts.dart'),
        contains("export '../../core/app/property_labels.dart';"),
      );
      // The overview's sheets import core/app/property_labels.dart.
      for (final path in [
        'features/map/overview_sheet.dart',
        'features/map/not_on_map_sheet.dart',
      ]) {
        final source = code(path);
        expect(
          source,
          contains("import '../../core/app/property_labels.dart';"),
          reason: path,
        );
      }
      expect(
        code('features/map/not_on_map_sheet.dart'),
        contains('notOnMapReasonLabel('),
      );
      // D10: no file in features/map/ imports features/properties/.
      for (final file in Directory(
        'lib/features/map',
      ).listSync(recursive: true)) {
        if (file is! File) continue;
        final source = file.readAsStringSync();
        expect(source, isNot(contains('properties/')), reason: file.path);
      }
    });
  });

  group('S04-16 AC2: the card', () {
    testWidgets('S04-16 AC2: one property not on the map: "1 property isn\'t '
        'on the map" with "Show"; two: "2 properties aren\'t on the map"; '
        'every one placed: no card', (tester) async {
      final (f, _, b) = await twoPlaced();
      final creek = await f.app.addProperty('Creek Place');
      await openOverview(tester, f);
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text("1 property isn't on the map"),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Show')),
        findsOneWidget,
      );
      expect(tester.getSize(showButton).height, greaterThanOrEqualTo(48));
      // At the top left, over the map.
      final map = tester.getRect(
        find.byKey(const ValueKey('fake-map-surface')),
      );
      final shown = tester.getRect(card);
      expect(shown.top - map.top, lessThan(24));
      expect(shown.left - map.left, lessThan(24));

      await setColumns(
        f,
        b.id,
        const PropertiesCompanion(mapPoint: Value(null)),
      );
      await tester.pumpAndSettle();
      expect(find.text("2 properties aren't on the map"), findsOneWidget);
      expect(find.text("1 property isn't on the map"), findsNothing);

      await f.app.properties.setMapPoint(b.id, gp(30.6, -98.4));
      await f.app.properties.setMapPoint(creek.id, gp(30.2, -97.7));
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(find.textContaining("isn't on the map"), findsNothing);
      expect(find.textContaining("aren't on the map"), findsNothing);
      expect(showButton, findsNothing);
    });

    test('S04-16 AC2: the card\'s texts', () {
      expect(OverviewTexts.notOnMapCount(1), "1 property isn't on the map");
      expect(OverviewTexts.notOnMapCount(2), "2 properties aren't on the map");
      expect(
        OverviewTexts.notOnMapCount(12),
        "12 properties aren't on the map",
      );
      expect(OverviewTexts.show, 'Show');
      expect(OverviewTexts.notOnMapTitle, 'Not on the map');
    });

    for (final scale in [1.0, 1.3]) {
      for (final cause in ['no network', 'tiles failing']) {
        testWidgets('S04-16 AC2: with the offline banner too ($cause), at '
            '${scale}x text on 360 x 640 dp, the card and the banner don\'t '
            'overlap, neither runs under the buttons, and the map\'s center '
            'stays clear', (tester) async {
          await phone(tester, scale);
          final (f, _) = await withUnplaced();
          if (cause == 'no network') f.app.network.online = false;
          await openOverview(tester, f);
          if (cause == 'tiles failing') {
            f.surface.tilesFailed();
            await tester.pumpAndSettle();
          }
          expect(find.text(overviewOfflineBannerText), findsOneWidget);
          expect(find.text("3 properties aren't on the map"), findsOneWidget);
          final shownCard = tester.getRect(card);
          final banner = tester.getRect(find.byType(OfflineBanner));
          expect(shownCard.overlaps(banner), isFalse);
          // The card first, the banner under it.
          expect(shownCard.bottom, lessThanOrEqualTo(banner.top));
          for (final tooltip in [
            'Zoom in',
            'Zoom out',
            OverviewTexts.showAll,
          ]) {
            final button = tester.getRect(find.byTooltip(tooltip));
            expect(button.overlaps(shownCard), isFalse, reason: tooltip);
            expect(button.overlaps(banner), isFalse, reason: tooltip);
          }
          expect(tester.getSize(showButton).height, greaterThanOrEqualTo(48));
          // The map's center, where the fit puts a lone marker or group,
          // stays clear: the status cards end above a 48 dp square there
          // and scroll (MapOverlays' keepCenterClear).
          final map = find.byKey(const ValueKey('fake-map-surface'));
          final center = tester.getCenter(map);
          for (final offset in [
            Offset.zero,
            const Offset(-24, -24),
            const Offset(24, -24),
          ]) {
            expect(
              tester
                  .hitTestOnBinding(center + offset)
                  .path
                  .any((e) => e.target == tester.renderObject(map)),
              isTrue,
              reason: '$offset',
            );
          }
          // "Show" can still be reached and tapped.
          await tester.ensureVisible(showButton);
          await tester.pumpAndSettle();
          await tester.tap(showButton);
          await tester.pumpAndSettle();
          expect(notOnMapSheet, findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('S04-16 AC3: "Not on the map"', () {
    testWidgets('S04-16 AC3: "Show" opens "Not on the map": each property '
        'with its name, its reason and "Place on map", in name order; '
        '"Not placed" for none stored and for a boundary this version '
        'can\'t read; "Shape can\'t be shown in this version" for a stored '
        'point it can\'t read', (tester) async {
      final (f, _) = await withUnplaced();
      await openOverview(tester, f);
      expect(find.text("3 properties aren't on the map"), findsOneWidget);
      await showNotOnMap(tester);
      expect(notOnMapNames(tester), ['Creek Place', 'Dry Creek', 'Old Mill']);
      expect(reasonOf(tester, 'Creek Place'), 'Not placed');
      expect(reasonOf(tester, 'Dry Creek'), 'Not placed');
      expect(
        reasonOf(tester, 'Old Mill'),
        "Shape can't be shown in this version",
      );
      for (final name in ['Creek Place', 'Dry Creek', 'Old Mill']) {
        expect(placeIn(name), findsOneWidget, reason: name);
      }
      // The placed ones aren't listed.
      expect(notOnMapRowOf('Home Ranch'), findsNothing);
      expect(notOnMapRowOf('Bar B'), findsNothing);
    });

    testWidgets('S04-16 AC3: the reasons are those Property details\' row '
        'shows for the same property, the boundary that can\'t be read '
        'either way', (tester) async {
      final (f, _, _) = await twoPlaced();
      final ids = <String, String>{};
      for (final (i, boundary) in unreadableBoundaries.indexed) {
        final property = await f.app.addProperty('Boundary $i');
        await setColumns(
          f,
          property.id,
          PropertiesCompanion(boundary: Value(boundary)),
        );
        ids['Boundary $i'] = property.id;
      }
      final mill = await f.app.addProperty('Old Mill');
      await setColumns(
        f,
        mill.id,
        const PropertiesCompanion(addressPoint: Value(unreadablePoint)),
      );
      ids['Old Mill'] = mill.id;
      final none = await f.app.addProperty('Creek Place');
      ids['Creek Place'] = none.id;
      await openOverview(tester, f);
      await showNotOnMap(tester);
      final inSheet = {
        for (final name in ids.keys) name: reasonOf(tester, name),
      };
      expect(inSheet, {
        'Boundary 0': 'Not placed',
        'Boundary 1': 'Not placed',
        'Old Mill': "Shape can't be shown in this version",
        'Creek Place': 'Not placed',
      });
      // Property details' row, for each.
      final router = GoRouter.of(tester.element(notOnMapSheet));
      for (final MapEntry(key: name, value: id) in ids.entries) {
        unawaited(router.push(AppRoutes.propertyDetails(id)));
        await tester.pumpAndSettle();
        expect(find.byType(PropertyDetailsScreen), findsOneWidget);
        final value = tester
            .widget<Text>(find.byKey(const ValueKey('map-point-value')))
            .data;
        expect(value, inSheet[name], reason: name);
        router.pop();
        await tester.pumpAndSettle();
      }
      expect(notOnMapSheet, findsOneWidget);
    });

    testWidgets(
      'S04-16 AC3: "Place on map" opens /properties/<id>/place-on-map '
      'for that property, and the current property doesn\'t change',
      (tester) async {
        final (f, p) = await withUnplaced();
        await openOverview(tester, f);
        await showNotOnMap(tester);
        await tester.tap(placeIn('Dry Creek'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceOnMapScreen), findsOneWidget);
        final state = GoRouterState.of(
          tester.element(find.byType(PlaceOnMapScreen)),
        );
        expect(state.uri.path, '/properties/${p.dry.id}/place-on-map');
        expect(await lastPropertyId(f.app), p.a.id);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(PlaceOnMapScreen)),
        );
        expect(container.read(mapOverviewProvider), isTrue);
      },
    );

    testWidgets('S04-16 AC3: the sheet closes when the overview ends by any '
        'route, as a marker\'s sheet does', (tester) async {
      final (f, _) = await withUnplaced();
      await openOverview(tester, f);
      await showNotOnMap(tester);
      ProviderScope.containerOf(tester.element(notOnMapSheet))
          .read(mapOverviewProvider.notifier)
          .end();
      await tester.pumpAndSettle();
      expect(find.byType(NotOnMapSheet, skipOffstage: false), findsNothing);
      expect(overview, findsNothing);
    });
  });

  group('S04-16 AC4: placing a property from the sheet', () {
    testWidgets('S04-16 AC4: "Save" returns to the overview: the property has '
        'a marker and has left the list, and the camera fits again; '
        'placing the last one closes the sheet and the card goes', (
      tester,
    ) async {
      final (f, p) = await withUnplaced();
      await openOverview(tester, f);
      final camera = f.surface.camera!;
      final moves = camera.moves.length;
      await showNotOnMap(tester);

      Future<void> place(String name, GeoPoint at) async {
        await tester.tap(placeIn(name));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceOnMapScreen), findsOneWidget);
        // The user pans the map under the cross.
        f.surface.camera!.apply(CenterOn(at, 15));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceOnMapScreen), findsNothing);
        expect(overview, findsOneWidget);
      }

      await place('Creek Place', gp(30.2, -97.7));
      expect(notOnMapSheet, findsOneWidget);
      expect(notOnMapNames(tester), ['Dry Creek', 'Old Mill']);
      expect(find.text("2 properties aren't on the map"), findsOneWidget);
      expect(
        f.surface.scene.properties.map((m) => m.label),
        contains('Creek Place'),
      );
      expect(camera.moves, hasLength(moves + 1));
      // Changed on 2026-12-05 (S04-46 AC3, v0.4.0 observation 79): with the
      // "Not on the map" card showing, the fit takes the top padding for
      // the status cards as laid out, so its markers sit below them.
      expect(
        camera.moves.last,
        fitBelowCards(
          tester,
          overviewStart([for (final p in await placedOf(f)) p.point]),
        ),
      );

      await place('Dry Creek', gp(31.0, -99.0));
      expect(notOnMapNames(tester), ['Old Mill']);
      expect(camera.moves, hasLength(moves + 2));

      await place('Old Mill', gp(32.0, -97.0));
      expect(notOnMapSheet, findsNothing);
      expect(card, findsNothing);
      expect(camera.moves, hasLength(moves + 3));
      expect(
        camera.moves.last,
        overviewCameraMove(
          overviewStart([for (final p in await placedOf(f)) p.point]),
        ),
      );
      expect(
        (await placedOf(f)).map((p) => p.id),
        containsAll([p.creek.id, p.dry.id, p.mill.id]),
      );
      // Still the overview; the current property is as it was.
      expect(overviewFlag(tester), isTrue);
      expect(await lastPropertyId(f.app), p.a.id);
    });

    testWidgets('S04-16 AC4: canceling changes nothing: the sheet, its rows, '
        'the camera and every table are as they were', (tester) async {
      final (f, _) = await withUnplaced();
      await openOverview(tester, f);
      final camera = f.surface.camera!;
      final moves = camera.moves.length;
      await showNotOnMap(tester);
      final before = await snapshot(f.db);

      await tester.tap(placeIn('Creek Place'));
      await tester.pumpAndSettle();
      f.surface.camera!.apply(CenterOn(gp(30.2, -97.7), 15));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsNothing);
      expect(notOnMapSheet, findsOneWidget);
      expect(notOnMapNames(tester), ['Creek Place', 'Dry Creek', 'Old Mill']);
      expect(camera.moves, hasLength(moves));
      expect(await snapshot(f.db), before);

      // System back on the screen too.
      await tester.tap(placeIn('Old Mill'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsNothing);
      expect(notOnMapSheet, findsOneWidget);
      expect(await snapshot(f.db), before);
    });
  });

  group('S04-16 AC5: nothing is rewritten', () {
    test('S04-16 AC5: working out the overview\'s data from rows this '
        'version can\'t read rewrites nothing', () async {
      final f = FeatureTestApp();
      final ids = <String>[];
      for (final boundary in unreadableBoundaries) {
        final p = await f.app.addProperty('Boundary ${ids.length}');
        await setColumns(
          f,
          p.id,
          PropertiesCompanion(boundary: Value(boundary)),
        );
        ids.add(p.id);
      }
      final point = await f.app.addProperty('Point');
      await setColumns(
        f,
        point.id,
        const PropertiesCompanion(mapPoint: Value(unreadablePoint)),
      );
      final address = await f.app.addProperty('Address');
      await setColumns(
        f,
        address.id,
        const PropertiesCompanion(addressPoint: Value(unreadablePoint)),
      );
      final before = await snapshot(f.db);
      final data = OverviewData.of(await f.app.properties.getAll());
      expect(data.placed, isEmpty);
      expect(
        {for (final p in data.placement.notOnMap) p.name: p.reason},
        {
          'Address': NotOnMapReason.unreadable,
          'Boundary 0': NotOnMapReason.noPoint,
          'Boundary 1': NotOnMapReason.noPoint,
          'Point': NotOnMapReason.unreadable,
        },
      );
      await pumpEventQueue();
      expect(await snapshot(f.db), before);
    });

    testWidgets('S04-16 AC5: opening the overview, its card and its sheet '
        'leaves each row this version can\'t read byte for byte the same', (
      tester,
    ) async {
      final (f, p) = await withUnplaced();
      final address = await f.app.addProperty('Address Only');
      await setColumns(
        f,
        address.id,
        const PropertiesCompanion(addressPoint: Value(unreadablePoint)),
      );
      final rows = {
        for (final id in [p.dry.id, p.mill.id, address.id])
          id: await storedRow(f, id),
      };
      final before = await snapshot(f.db);
      await openOverview(tester, f);
      expect(find.text("4 properties aren't on the map"), findsOneWidget);
      await showNotOnMap(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(notOnMapSheet, findsNothing);
      await showNotOnMap(tester);
      for (final MapEntry(key: id, value: row) in rows.entries) {
        expect(await storedRow(f, id), row, reason: id);
      }
      expect(rows[p.dry.id]!['boundary'], unreadableBoundaries.last);
      expect(rows[p.mill.id]!['map_point'], unreadablePoint);
      expect(rows[address.id]!['address_point'], unreadablePoint);
      expect(await snapshot(f.db), before);
    });

    for (final boundary in unreadableBoundaries) {
      testWidgets('S04-16 AC5: a property whose only shape is a boundary this '
          'version can\'t read ($boundary), placed through "Place on map": '
          'only map_point changes (and the row\'s update stamp); the '
          'boundary is byte for byte the same, and the placement puts it at '
          'the saved point', (tester) async {
        final (f, p) = await withUnplaced();
        await setColumns(
          f,
          p.dry.id,
          PropertiesCompanion(boundary: Value(boundary)),
        );
        final before = await storedRow(f, p.dry.id);
        expect(before['map_point'], isNull);
        await openOverview(tester, f);
        await showNotOnMap(tester);
        expect(reasonOf(tester, 'Dry Creek'), 'Not placed');
        await tester.tap(placeIn('Dry Creek'));
        await tester.pumpAndSettle();
        final saved = GeoPoint(30.55, -98.25);
        f.surface.camera!.apply(CenterOn(saved, 15));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        final after = await storedRow(f, p.dry.id);
        expect(after['boundary'], boundary);
        expect(after['map_point'], toGeoJson(PointGeometry(saved)));
        final changed = {
          for (final key in before.keys)
            if (before[key] != after[key]) key,
        };
        // The stamps may change too (the test's clock stands still, so
        // updated_at may not).
        expect(changed, contains('map_point'));
        expect(
          changed.difference({'map_point', 'updated_at', 'updated_by'}),
          isEmpty,
        );
        final placed = (await placedOf(f)).singleWhere((x) => x.id == p.dry.id);
        expect(placed.point, saved);
        expect(placed.source, MapPointSource.placed);
        expect(notOnMapRowOf('Dry Creek'), findsNothing);
      });
    }
  });

  group('S04-16 AC6: nothing placed', () {
    testWidgets('S04-16 AC6: with no property placed, the overview shows '
        'Texas with the card', (tester) async {
      final f = FeatureTestApp();
      final a = await f.app.addProperty('Home Ranch');
      await f.app.setLastProperty(a.id);
      await f.app.addProperty('Bar B');
      await openOverview(tester, f);
      // Changed on 2026-12-05 (S04-46 AC3, v0.4.0 observation 79): with the
      // "Not on the map" card showing, the fit takes the top padding for
      // the status cards as laid out, so its markers sit below them.
      expect(f.surface.camera!.moves, [
        fitBelowCards(tester, overviewStart(const [])),
      ]);
      expect(
        fitBelowCards(tester, overviewStart(const [])),
        FitToBounds(
          texasBounds,
          padding: overviewFitPadding,
          topPadding:
              (f.surface.camera!.moves.single as FitToBounds).topPadding,
          maxZoom: propertyZoom,
        ),
      );
      expect(
        (f.surface.camera!.moves.single as FitToBounds).topPadding,
        greaterThan(overviewFitPadding),
      );
      expect(f.surface.scene.properties, isEmpty);
      expect(find.text("2 properties aren't on the map"), findsOneWidget);
      await showNotOnMap(tester);
      expect(notOnMapNames(tester), ['Bar B', 'Home Ranch']);
    });
  });

  group('S04-16 AC7: whole names in both sheets', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S04-16 AC7: at ${scale}x text on 360 x 640 dp with Roboto, '
          'a marker\'s sheet shows a 100-character name whole, its "Open '
          'map" can be reached and tapped, nothing overflows, and it passes '
          'androidTapTargetGuideline', (tester) async {
        await phone(tester, scale);
        final handle = tester.ensureSemantics();
        final (f, _, b, _) = await threeTogether();
        await setColumns(
          f,
          b.id,
          const PropertiesCompanion(name: Value(longest)),
        );
        await openOverview(tester, f);
        expect(tester.getSize(find.byType(MaterialApp)), const Size(360, 640));
        await tapMarker(
          tester,
          f,
          f.surface.scene.properties.single.propertyId,
        );
        expect(tester.takeException(), isNull);
        final list = find.descendant(
          of: find.byKey(const ValueKey('overview-sheet-rows')),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text(longest),
          50,
          scrollable: list,
        );
        await tester.pumpAndSettle();
        expectWhole(tester, longest, why: '${scale}x');
        await expectReachable(
          tester,
          openMapIn(longest),
          list,
          why: '${scale}x',
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        expect(tester.takeException(), isNull);
        await tester.tap(openMapIn(longest));
        await tester.pumpAndSettle();
        expect(overview, findsNothing);
        expect(await lastPropertyId(f.app), b.id);
        handle.dispose();
      });

      testWidgets('S04-16 AC7: at ${scale}x text on 360 x 640 dp with Roboto, '
          '"Not on the map" shows a 100-character name whole, its "Place on '
          'map" can be reached and tapped, nothing overflows, and it passes '
          'androidTapTargetGuideline', (tester) async {
        await phone(tester, scale);
        final handle = tester.ensureSemantics();
        final (f, p) = await withUnplaced();
        await setColumns(
          f,
          p.dry.id,
          const PropertiesCompanion(name: Value(longest)),
        );
        await openOverview(tester, f);
        await showNotOnMap(tester);
        expect(tester.takeException(), isNull);
        final list = find.descendant(
          of: find.byKey(const ValueKey('not-on-map-rows')),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text(longest),
          50,
          scrollable: list,
        );
        await tester.pumpAndSettle();
        expectWhole(tester, longest, why: '${scale}x');
        for (final name in ['Creek Place', longest, 'Old Mill']) {
          await expectReachable(tester, placeIn(name), list, why: name);
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(placeIn(longest), 50, scrollable: list);
        await tester.pumpAndSettle();
        await tester.tap(placeIn(longest));
        await tester.pumpAndSettle();
        expect(
          GoRouterState.of(tester.element(find.byType(PlaceOnMapScreen)))
              .uri
              .path,
          '/properties/${p.dry.id}/place-on-map',
        );
        handle.dispose();
      });
    }
  });

  group('S04-16 AC8: what a screen reader hears', () {
    testWidgets('S04-16 AC8: a marker\'s sheet: each row\'s button is read '
        '"Open map, <name>", is one button whose tap opens that map, still '
        'shows "Open map", and the sheet passes labeledTapTargetGuideline', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final (f, _, b, _) = await threeTogether();
      await openOverview(tester, f);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      for (final name in ['Home Ranch', 'Bar B', 'Creek Place']) {
        final node = tester.getSemantics(openMapIn(name));
        expect(node.label, 'Open map, $name', reason: name);
        expect(node.label, OverviewTexts.openMapFor(name));
        expect(node.flagsCollection.isButton, isTrue, reason: name);
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        expect(
          find.descendant(of: openMapIn(name), matching: find.text('Open map')),
          findsOneWidget,
        );
        // One node with that label: the button.
        expect(
          find.semantics.byLabel('Open map, $name'),
          findsOne,
          reason: name,
        );
      }
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      // The node's tap does what the visible button does.
      tester.semantics.tap(find.semantics.byLabel('Open map, Bar B'));
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      expect(await lastPropertyId(f.app), b.id);
      handle.dispose();
    });

    testWidgets('S04-16 AC8: "Not on the map": each row\'s button is read '
        '"Place on map, <name>", is one button whose tap opens "Place on '
        'map" for it, still shows "Place on map", and the sheet passes '
        'labeledTapTargetGuideline', (tester) async {
      final handle = tester.ensureSemantics();
      final (f, p) = await withUnplaced();
      await openOverview(tester, f);
      await showNotOnMap(tester);
      for (final name in ['Creek Place', 'Dry Creek', 'Old Mill']) {
        final node = tester.getSemantics(placeIn(name));
        expect(node.label, 'Place on map, $name', reason: name);
        expect(node.label, OverviewTexts.placeOnMapFor(name));
        expect(node.flagsCollection.isButton, isTrue, reason: name);
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        expect(
          find.descendant(
            of: placeIn(name),
            matching: find.text('Place on map'),
          ),
          findsOneWidget,
        );
        expect(
          find.semantics.byLabel('Place on map, $name'),
          findsOne,
          reason: name,
        );
      }
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      tester.semantics.tap(find.semantics.byLabel('Place on map, Old Mill'));
      await tester.pumpAndSettle();
      expect(
        GoRouterState.of(tester.element(find.byType(PlaceOnMapScreen)))
            .uri
            .path,
        '/properties/${p.mill.id}/place-on-map',
      );
      handle.dispose();
    });
  });
}
