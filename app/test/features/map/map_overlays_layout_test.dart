// D03-111: the Map tab's overlays (the offline banner, "Finding your
// position…", the "Put your property on the map" card with its "Add a point"
// button, the map's buttons, the "Add" button and, while placing a point, the
// crosshair bar) never cover the imagery credit or each other, at 1.0x, 1.3x
// and 2.0x text, on 320 and 360 dp wide phones, in light and dark themes.
// S03-10 adds "Move"'s bar, which sits where the crosshair bar does.
// S03-13 adds the filter bar ("Showing 3 of 4 features"), a status card,
// and the legend, which takes the bottom card's place.
// The real surface draws the credit, with a fake tile source (no network)
// and Roboto, so text has real widths.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/map/map_credit.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/fake_map_surface.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'add_point_test.dart' show PendingLocationService, addFab, openSheet;
import 'map_screen_test.dart' show MapTestApp, openMap;

/// The part of [finder]'s widget that is on screen: its rect, clipped by the
/// scroll view it sits in, if any.
Rect visibleRect(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  final scrollable = find.ancestor(
    of: finder,
    matching: find.byType(Scrollable),
  );
  if (scrollable.evaluate().isEmpty) return rect;
  return rect.intersect(tester.getRect(scrollable.first));
}

bool overlaps(Rect a, Rect b) =>
    a.width > 0 && a.height > 0 && b.width > 0 && b.height > 0 && a.overlaps(b);

/// What the map is doing when it is measured.
enum Mode {
  /// A new property: the card, the buttons and "Add".
  card('no target (the card)'),

  /// A property with a feature: the buttons and "Add".
  feature('a feature'),

  /// "Point at my location" waiting for a fix, on a new property: the
  /// card steps aside.
  finding('"Finding your position…"'),

  /// "Point at the centre of the map": the crosshair and its bar.
  placing('the crosshair bar'),

  /// A feeder's "Move" (S03-10 AC5): its bar under the map.
  moving('"Move"\'s bar'),

  /// A filter hiding a game camera, so the filter bar shows, and the
  /// legend open (S03-13 AC2, AC6).
  legend('the filter bar and the legend');

  /// Whether a bar replaces "Add" under the map.
  bool get hasBar => this == placing || this == moving;

  const Mode(this.label);
  final String label;
}

Future<void> useLargeText(
  WidgetTester tester, {
  required Size phone,
  required double scale,
  Brightness brightness = Brightness.light,
}) async {
  final fonts = materialFonts();
  if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf in the SDK');
  await tester.runAsync(() => loadRoboto(fonts));
  tester.view.physicalSize = phone * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// The Map tab, offline (or [online], with no banner), with the real surface
/// and a location service that waits for the test.
Future<void> pumpMap(
  WidgetTester tester,
  Mode mode, {
  bool online = false,
}) async {
  final map = MapTestApp(realSurface: true);
  map.app.network.online = online;
  final property = await map.property('Rocking R');
  if (mode == Mode.feature || mode == Mode.placing || mode == Mode.legend) {
    await map.addArea(property.id, 'Plot', [
      GeoPoint(30.74, -98.69),
      GeoPoint(30.74, -98.685),
      GeoPoint(30.745, -98.685),
      GeoPoint(30.745, -98.69),
    ]);
  }
  final feeder = mode == Mode.moving
      ? await map.features.add(
          property.id,
          MapFeatureFields(
            type: MapFeatureType.feeder,
            name: 'Feeder 4',
            activity: Activity.supplementalFood,
            geometry: toGeoJson(PointGeometry(GeoPoint(30.742, -98.687))),
          ),
        )
      : null;
  if (mode == Mode.legend) await addFiltered(map, property.id);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(tiles: map.tiles, location: PendingLocationService()),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMap(tester);
  switch (mode) {
    case Mode.card || Mode.feature:
      break;
    case Mode.legend:
      await tester.tap(find.byTooltip(LegendTexts.action));
      await tester.pumpAndSettle();
    case Mode.finding:
      await openSheet(tester);
      await tester.ensureVisible(find.text(AddSheetTexts.pointAtMyLocation));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtMyLocation));
      // The spinner never settles: let the sheet close.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    case Mode.placing:
      await openSheet(tester);
      await tester.ensureVisible(find.text(AddSheetTexts.pointAtCentre));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCentre));
      await tester.pumpAndSettle();
    case Mode.moving:
      await startMoving(tester, feeder!);
  }
}

/// A feeder and a gate on show, and a game camera that the stored filter
/// hides (S03-13): the legend lists Supplemental food, "No activity",
/// Feeder and Gate, and the bar reads "Showing 3 of 4 features".
Future<void> addFiltered(MapTestApp map, String propertyId) async {
  await map.addPoint(propertyId, 'Feeder 1', GeoPoint(30.742, -98.687));
  await map.addPoint(
    propertyId,
    'North gate',
    GeoPoint(30.743, -98.688),
    type: MapFeatureType.gate,
    activity: null,
  );
  await map.addPoint(
    propertyId,
    'Camera 1',
    GeoPoint(30.744, -98.689),
    type: MapFeatureType.gameCamera,
    activity: Activity.census,
  );
  await MapFilterStore(map.app.settings)
      .save(propertyId, MapFilter(hiddenActivities: [Activity.census]));
}

/// Opens [feeder]'s sheet, as a tap on it does, and taps "Move" (S03-10
/// AC5).
Future<void> startMoving(WidgetTester tester, StoredMapFeature feeder) async {
  tester.widget<MapSurface>(find.byType(MapSurface)).onFeatureTap!(feeder.id);
  await tester.pumpAndSettle();
  final move = find.descendant(
    of: find.byType(FeatureSheet),
    matching: find.text(FeatureSheetTexts.move),
  );
  await tester.scrollUntilVisible(
    move,
    100,
    scrollable: find
        .descendant(
          of: find.byType(FeatureSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(move);
  await tester.pumpAndSettle();
}

/// The drawing and editing tools (S03-11, S03-12), measured as [Mode] is.
/// A separate list, so tests written for [Mode] keep their modes.
enum DrawMode {
  /// "Area": 4 points drawn, the acreage in the bar, the tools.
  area('drawing an area'),

  /// "Area" with a bow-tie and Finish: the bar's error too.
  areaError("drawing an area, with Finish's error"),

  /// "Property boundary": its prompt.
  boundary('drawing the boundary'),

  /// "Edit shape" on the plot: the shape-editing bar.
  editing('editing a shape');

  const DrawMode(this.label);
  final String label;

  /// Whether the crosshair shows (drawing; not editing).
  bool get crosshair => this != editing;

  /// The key of the mode's bar.
  String get barKey => this == editing ? 'shape-edit-bar' : 'drawing-bar';
}

/// Calls the map's tap handler at [points], as the real surface does.
Future<void> tapRealMap(WidgetTester tester, List<GeoPoint> points) async {
  for (final point in points) {
    tester.widget<MapSurface>(find.byType(MapSurface)).onTap!(point);
    await tester.pump();
  }
}

/// Starts [mode]'s tool on the Map tab of [pumpMap]'s [Mode.feature].
Future<void> startDrawMode(WidgetTester tester, DrawMode mode) async {
  Future<void> choose(String label) async {
    await openSheet(tester);
    final row = find.descendant(
      of: find.byType(AddToMapSheet),
      matching: find.text(label),
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  final ring = [
    GeoPoint(30.741, -98.689),
    GeoPoint(30.741, -98.686),
    GeoPoint(30.744, -98.686),
    GeoPoint(30.744, -98.689),
  ];
  switch (mode) {
    case DrawMode.area:
      await choose(AddSheetTexts.area);
      await tapRealMap(tester, ring);
    case DrawMode.areaError:
      await choose(AddSheetTexts.area);
      await tapRealMap(tester, [ring[0], ring[2], ring[1], ring[3]]);
      final finish = find.widgetWithText(FilledButton, DrawingTexts.finish);
      await tester.ensureVisible(finish);
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('drawing-error')), findsOneWidget);
    case DrawMode.boundary:
      await choose(AddSheetTexts.boundary);
      await tapRealMap(tester, ring.take(2).toList());
    case DrawMode.editing:
      final surface = tester.widget<MapSurface>(find.byType(MapSurface));
      surface.onFeatureTap!(surface.scene.areas.first.featureId!);
      await tester.pumpAndSettle();
      final edit = find.descendant(
        of: find.byType(FeatureSheet),
        matching: find.text(FeatureSheetTexts.editShape),
      );
      await tester.scrollUntilVisible(
        edit,
        100,
        scrollable: find
            .descendant(
              of: find.byType(FeatureSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await tester.pumpAndSettle();
  }
}

void main() {
  const phones = [Size(320, 568), Size(360, 740)];

  for (final phone in phones) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final mode in Mode.values) {
          testWidgets(
            'S03-8 AC2 AC6 AC8 S03-9 AC1 AC2 AC4 (D03-111): offline, with '
            '${mode.label}, at text scale $scale on a ${phone.width.toInt()} '
            'x ${phone.height.toInt()} dp phone (${brightness.name}), nothing '
            'covers the credit or another overlay',
            (tester) async {
              await useLargeText(
                tester,
                phone: phone,
                scale: scale,
                brightness: brightness,
              );
              await pumpMap(tester, mode);
              expect(tester.takeException(), isNull);

              final mapRect = tester.getRect(find.byType(MapSurface));
              final credit = tester.getRect(find.byType(MapCredit));
              final creditText = tester.getRect(
                find.descendant(
                  of: find.byType(MapCredit),
                  matching: find.byType(Text),
                ),
              );
              // The credit is whole, on the map, along its bottom edge.
              expect(mapRect.contains(creditText.topLeft), isTrue);
              expect(
                creditText.bottom,
                lessThanOrEqualTo(mapRect.bottom),
                reason: '$creditText in $mapRect',
              );
              expect(credit.bottom, lessThanOrEqualTo(mapRect.bottom));

              Rect cardOf(Finder content) => visibleRect(
                tester,
                find.ancestor(of: content, matching: find.byType(Card)).first,
              );
              final overlays = <String, Rect>{
                'banner': cardOf(find.text(offlineBannerText)),
                for (final (i, tip) in [
                  'Zoom in',
                  'Zoom out',
                  'Go to my location',
                ].indexed)
                  'button $i': visibleRect(tester, find.byTooltip(tip)),
              };
              for (final MapEntry(key: name, value: rect) in overlays.entries) {
                // With the legend open, the filter bar comes first in the
                // status column; on a small phone with large text the
                // banner under it is a scroll away (checked below).
                if (mode == Mode.legend && name == 'banner') continue;
                expect(rect.height, greaterThan(40), reason: '$name $rect');
              }

              final hasCard = mode == Mode.card;
              if (hasCard) {
                final card = cardOf(find.text(emptyMapMessage));
                expect(card.height, greaterThan(48), reason: '$card');
                overlays['card'] = card;
                // Its "Add a point" button is whole on screen.
                final addPoint = find.widgetWithText(
                  FilledButton,
                  addPointLabel,
                );
                expect(visibleRect(tester, addPoint), tester.getRect(addPoint));
              } else {
                expect(find.text(emptyMapTitle), findsNothing);
              }
              if (mode == Mode.legend) {
                final bar = visibleRect(
                  tester,
                  find.byKey(const ValueKey('map-filter-bar')),
                );
                expect(bar.height, greaterThan(40), reason: '$bar');
                overlays['filter bar'] = bar;
                final legend = visibleRect(
                  tester,
                  find.byKey(const ValueKey('map-legend')),
                );
                expect(legend.height, greaterThan(48), reason: '$legend');
                overlays['legend'] = legend;
                // "Close legend" is whole on screen, and 48 dp high.
                final close = find.widgetWithText(
                  TextButton,
                  LegendTexts.close,
                );
                expect(visibleRect(tester, close), tester.getRect(close));
                expect(tester.getRect(close).height, greaterThanOrEqualTo(48));
                // So is the bar's "Clear".
                final clear = find.widgetWithText(TextButton, 'Clear');
                expect(visibleRect(tester, clear), tester.getRect(clear));
              } else {
                expect(find.byKey(const ValueKey('map-legend')), findsNothing);
              }
              if (mode == Mode.finding) {
                final finding = visibleRect(
                  tester,
                  find.byKey(const ValueKey('finding-position')),
                );
                expect(finding.height, greaterThan(40), reason: '$finding');
                overlays['finding'] = finding;
              }

              if (mode.hasBar) {
                expect(addFab, findsNothing);
                // The bar sits under the map, so the credit ends above it,
                // and the crosshair is at the map's centre.
                final bar = tester.getRect(find.byType(CrosshairBar));
                expect(bar.top, greaterThanOrEqualTo(mapRect.bottom));
                expect(creditText.bottom, lessThanOrEqualTo(bar.top));
                if (mode == Mode.placing) {
                  expect(
                    tester.getCenter(
                      find.byKey(const ValueKey('map-crosshair')),
                    ),
                    mapRect.center,
                  );
                } else {
                  expect(
                    find.text(MoveTexts.prompt('Feeder 4')),
                    findsOneWidget,
                  );
                  // Its buttons are whole, above the navigation bar.
                  for (final label in [
                    CrosshairTexts.cancel,
                    MoveTexts.useMyLocation,
                  ]) {
                    final button = tester.getRect(find.text(label));
                    expect(bar.contains(button.topLeft), isTrue);
                    expect(bar.contains(button.bottomRight), isTrue);
                  }
                }
                final nav = tester.getRect(find.byType(NavigationBar));
                expect(bar.bottom, lessThanOrEqualTo(nav.top));
                overlays['crosshair bar'] = bar;
              } else {
                final fab = tester.getRect(addFab);
                expect(fab.height, greaterThanOrEqualTo(48));
                expect(mapRect.contains(fab.topLeft), isTrue);
                expect(mapRect.contains(fab.bottomRight), isTrue);
                overlays['Add'] = fab;
              }

              for (final MapEntry(key: name, value: rect) in overlays.entries) {
                expect(
                  overlaps(rect, creditText),
                  isFalse,
                  reason: '$name $rect covers the credit $creditText',
                );
                if (name != 'crosshair bar') {
                  expect(mapRect.contains(rect.topLeft), isTrue, reason: name);
                  expect(
                    mapRect.contains(rect.bottomRight),
                    isTrue,
                    reason: name,
                  );
                }
                for (final MapEntry(key: other, value: otherRect)
                    in overlays.entries) {
                  if (other == name) continue;
                  expect(
                    overlaps(rect, otherRect),
                    isFalse,
                    reason: '$name $rect covers $other $otherRect',
                  );
                }
              }

              if (mode == Mode.legend) {
                // The status column keeps at least the filter bar whole and
                // scrolls to the banner, which then shows its first lines,
                // still clear of the credit and the legend.
                final bannerCard = find
                    .ancestor(
                      of: find.text(offlineBannerText),
                      matching: find.byType(Card),
                    )
                    .first;
                final barCard = find.byKey(const ValueKey('map-filter-bar'));
                expect(
                  visibleRect(tester, barCard),
                  tester.getRect(barCard),
                  reason: 'the filter bar is whole',
                );
                final viewport = tester.getRect(
                  find
                      .ancestor(
                        of: bannerCard,
                        matching: find.byType(Scrollable),
                      )
                      .first,
                );
                await tester.dragFrom(viewport.center, const Offset(0, -1000));
                await tester.pumpAndSettle();
                final banner = visibleRect(tester, bannerCard);
                expect(banner.height, greaterThan(40), reason: '$banner');
                expect(overlaps(banner, creditText), isFalse);
                expect(overlaps(banner, overlays['legend']!), isFalse);
                expect(tester.takeException(), isNull);
              }
            },
          );
        }
      }
    }
  }

  testWidgets(
    'S03-8 AC8 (D03-111): with no room for all of it at 2.0x text on a 320 dp '
    'phone, the banner scrolls to its last words',
    (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      await pumpMap(tester, Mode.card);

      final bannerText = find.text(offlineBannerText);
      final viewport = tester.getRect(
        find.ancestor(of: bannerText, matching: find.byType(Scrollable)).first,
      );
      expect(tester.getRect(bannerText).bottom, greaterThan(viewport.bottom));
      await tester.dragFrom(viewport.center, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(bannerText).bottom,
        lessThanOrEqualTo(viewport.bottom),
      );
    },
  );

  testWidgets(
    'S03-8 AC6 (D03-111): with no room for all of it at 2.0x text on a 320 dp '
    'phone, the card shows its button and scrolls back to its title',
    (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      await pumpMap(tester, Mode.card);

      final title = find.text(emptyMapTitle);
      final viewport = tester.getRect(
        find.ancestor(of: title, matching: find.byType(Scrollable)).first,
      );
      expect(tester.getRect(title).top, lessThan(viewport.top));
      // S04-4 AC5 made the card taller (a third button and, until S04-11
      // removed it, the address sentence), so the scroll back to the title
      // can be longer than 600.
      await tester.dragFrom(viewport.center, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(tester.getRect(title).top, greaterThanOrEqualTo(viewport.top));
    },
  );

  testWidgets(
    "S03-10 AC5: \"Move\"'s bar coming and going keeps the map's surface "
    '(and so its camera): it is never built afresh',
    (tester) async {
      await useLargeText(tester, phone: const Size(360, 740), scale: 1);
      await pumpMap(tester, Mode.moving);
      expect(find.byType(CrosshairBar), findsOneWidget);
      State surfaceState() => tester.state(
        find
            .descendant(
              of: find.byType(MapSurface),
              matching: find.byWidgetPredicate((w) => w is StatefulWidget),
            )
            .first,
      );
      final during = surfaceState();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(CrosshairBar), findsNothing);
      expect(surfaceState(), same(during));
      expect(addFab, findsOneWidget);
    },
  );

  testWidgets(
    'S03-9 AC4 (D03-111): the crosshair bar coming and going keeps the '
    "map's surface (and so its camera): it is never built afresh",
    (tester) async {
      await useLargeText(tester, phone: const Size(360, 740), scale: 1);
      await pumpMap(tester, Mode.feature);
      State surfaceState() => tester.state(
        find
            .descendant(
              of: find.byType(MapSurface),
              matching: find.byWidgetPredicate((w) => w is StatefulWidget),
            )
            .first,
      );
      final before = surfaceState();

      await openSheet(tester);
      await tester.tap(find.text(AddSheetTexts.pointAtCentre));
      await tester.pumpAndSettle();
      expect(find.byType(CrosshairBar), findsOneWidget);
      expect(surfaceState(), same(before));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(surfaceState(), same(before));
    },
  );

  for (final phone in phones) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S03-9 AC1 (D03-111): at text scale $scale on a '
          '${phone.width.toInt()} x ${phone.height.toInt()} dp phone, "Add to '
          'the map" fits or scrolls: nothing overflows, and the tip scrolls into '
          'view', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        await pumpMap(tester, Mode.feature);
        await openSheet(tester);
        expect(tester.takeException(), isNull);

        final tip = find.text(AddSheetTexts.longPressTip);
        await tester.ensureVisible(tip);
        await tester.pumpAndSettle();
        final sheet = tester.getRect(find.byType(AddToMapSheet));
        expect(sheet.contains(tester.getRect(tip).center), isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final phone in phones) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final mode in DrawMode.values) {
          testWidgets(
            'S03-11 AC1 AC6 AC8 S03-12 AC1 (D03-111, D03-140): offline, '
            '${mode.label}, at text scale $scale on a '
            '${phone.width.toInt()} x ${phone.height.toInt()} dp phone '
            '(${brightness.name}): the bar sits under the map with its '
            'buttons whole, and nothing covers the credit, the crosshair or '
            'another overlay',
            (tester) async {
              await useLargeText(
                tester,
                phone: phone,
                scale: scale,
                brightness: brightness,
              );
              await pumpMap(tester, Mode.feature);
              await startDrawMode(tester, mode);
              expect(tester.takeException(), isNull);

              final mapRect = tester.getRect(find.byType(MapSurface));
              final creditText = tester.getRect(
                find.descendant(
                  of: find.byType(MapCredit),
                  matching: find.byType(Text),
                ),
              );
              expect(creditText.bottom, lessThanOrEqualTo(mapRect.bottom));
              final barFinder = find.byKey(ValueKey(mode.barKey));
              final bar = tester.getRect(barFinder);
              expect(bar.top, greaterThanOrEqualTo(mapRect.bottom));
              final nav = tester.getRect(find.byType(NavigationBar));
              expect(bar.bottom, lessThanOrEqualTo(nav.top));
              expect(addFab, findsNothing);
              // The map keeps room for its buttons beside the crosshair.
              expect(
                mapRect.height,
                greaterThanOrEqualTo(_minMapHeightSeen),
                reason: '$mapRect',
              );

              // "Cancel" and "Finish" (or "Save") are whole and 56 dp high.
              final done = mode == DrawMode.editing
                  ? DrawingTexts.save
                  : DrawingTexts.finish;
              for (final label in [DrawingTexts.cancel, done]) {
                final button = find.ancestor(
                  of: find.descendant(
                    of: barFinder,
                    matching: find.text(label),
                  ),
                  matching: find.byWidgetPredicate(
                    (w) => w is ButtonStyleButton,
                  ),
                );
                final rect = tester.getRect(button);
                expect(visibleRect(tester, button), rect, reason: label);
                expect(rect.height, greaterThanOrEqualTo(56), reason: label);
                expect(bar.contains(rect.topLeft), isTrue, reason: label);
                expect(bar.contains(rect.bottomRight), isTrue, reason: label);
              }

              final cross = Rect.fromCenter(
                center: mapRect.center,
                width: MapCrosshair.size,
                height: MapCrosshair.size,
              );
              final crosshair = find.byKey(const ValueKey('map-crosshair'));
              if (mode.crosshair) {
                expect(tester.getCenter(crosshair), mapRect.center);
              } else {
                expect(crosshair, findsNothing);
              }
              final overlays = <String, Rect>{
                'banner': visibleRect(
                  tester,
                  find
                      .ancestor(
                        of: find.text(offlineBannerText),
                        matching: find.byType(Card),
                      )
                      .first,
                ),
                for (final tip in ['Zoom in', 'Zoom out', 'Go to my location'])
                  tip: visibleRect(tester, find.byTooltip(tip)),
              };
              expect(overlays['banner']!.height, greaterThan(40));
              for (final MapEntry(key: name, value: rect) in overlays.entries) {
                expect(
                  overlaps(rect, creditText),
                  isFalse,
                  reason: '$name $rect covers the credit $creditText',
                );
                if (mode.crosshair) {
                  expect(
                    overlaps(rect, cross),
                    isFalse,
                    reason: '$name $rect covers the crosshair $cross',
                  );
                }
                expect(mapRect.contains(rect.topLeft), isTrue, reason: name);
                expect(
                  mapRect.contains(rect.bottomRight),
                  isTrue,
                  reason: name,
                );
                for (final MapEntry(key: other, value: otherRect)
                    in overlays.entries) {
                  if (other == name) continue;
                  expect(overlaps(rect, otherRect), isFalse, reason: name);
                }
              }

              // The rest of the bar scrolls into view: "Add point" (56 dp)
              // while drawing, "Undo" while editing.
              final more = find.descendant(
                of: barFinder,
                matching: find.text(
                  mode == DrawMode.editing
                      ? DrawingTexts.undo
                      : DrawingTexts.addPoint,
                ),
              );
              await tester.ensureVisible(more);
              await tester.pumpAndSettle();
              expect(visibleRect(tester, more), tester.getRect(more));

              if (mode.crosshair) {
                // A drag at the crosshair pans the map (D03-140).
                final controller = tester
                    .widget<MapSurface>(find.byType(MapSurface))
                    .controller;
                final before = controller.centre;
                await tester.dragFrom(mapRect.center, const Offset(20, -30));
                await tester.pumpAndSettle();
                expect(controller.centre, isNot(before));
              }
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }

  for (final phone in phones) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'S03-13 AC2 AC6 (D03-140): offline, drawing an area with the '
          'filter bar up and the legend open, at text scale $scale on a '
          '${phone.width.toInt()} x ${phone.height.toInt()} dp phone '
          '(${brightness.name}): the legend steps aside, and the filter bar '
          'and the banner stay above the crosshair and clear of the credit '
          'and the buttons',
          (tester) async {
            await useLargeText(
              tester,
              phone: phone,
              scale: scale,
              brightness: brightness,
            );
            await pumpMap(tester, Mode.legend);
            await startDrawMode(tester, DrawMode.area);
            expect(tester.takeException(), isNull);
            expect(find.byKey(const ValueKey('map-legend')), findsNothing);

            final mapRect = tester.getRect(find.byType(MapSurface));
            expect(mapRect.height, greaterThanOrEqualTo(_minMapHeightSeen));
            final creditText = tester.getRect(
              find.descendant(
                of: find.byType(MapCredit),
                matching: find.byType(Text),
              ),
            );
            final cross = Rect.fromCenter(
              center: mapRect.center,
              width: MapCrosshair.size,
              height: MapCrosshair.size,
            );
            expect(
              tester.getCenter(find.byKey(const ValueKey('map-crosshair'))),
              mapRect.center,
            );
            final filterBar = visibleRect(
              tester,
              find.byKey(const ValueKey('map-filter-bar')),
            );
            expect(filterBar.height, greaterThan(0), reason: '$filterBar');
            final overlays = <String, Rect>{
              'filter bar': filterBar,
              'banner': visibleRect(
                tester,
                find
                    .ancestor(
                      of: find.text(offlineBannerText),
                      matching: find.byType(Card),
                    )
                    .first,
              ),
              for (final tip in ['Zoom in', 'Zoom out', 'Go to my location'])
                tip: visibleRect(tester, find.byTooltip(tip)),
            };
            for (final MapEntry(key: name, value: rect) in overlays.entries) {
              expect(overlaps(rect, creditText), isFalse, reason: name);
              expect(overlaps(rect, cross), isFalse, reason: name);
              for (final MapEntry(key: other, value: otherRect)
                  in overlays.entries) {
                if (other == name) continue;
                expect(overlaps(rect, otherRect), isFalse, reason: name);
              }
            }
          },
        );
      }
    }
  }

  for (final mode in DrawMode.values) {
    testWidgets('S03-11 AC1 AC6 S03-12 AC1: ${mode.label}: the bar coming '
        "and going keeps the map's surface (and so its camera)", (
      tester,
    ) async {
      await useLargeText(tester, phone: const Size(360, 740), scale: 1);
      await pumpMap(tester, Mode.feature);
      State surfaceState() => tester.state(
        find
            .descendant(
              of: find.byType(MapSurface),
              matching: find.byWidgetPredicate((w) => w is StatefulWidget),
            )
            .first,
      );
      final before = surfaceState();
      final controller = tester
          .widget<MapSurface>(find.byType(MapSurface))
          .controller;
      final centre = controller.centre;
      await startDrawMode(tester, mode);
      final barFinder = find.byKey(ValueKey(mode.barKey));
      expect(barFinder, findsOneWidget);
      expect(surfaceState(), same(before));
      expect(controller.centre, centre);
      // Cancel (discarding any points): the bar goes, the surface stays.
      final cancel = find.descendant(
        of: barFinder,
        matching: find.text(DrawingTexts.cancel),
      );
      await tester.ensureVisible(cancel);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      final discard = find.text(DrawingTexts.discard);
      if (discard.evaluate().isNotEmpty) {
        await tester.tap(discard);
        await tester.pumpAndSettle();
      }
      expect(barFinder, findsNothing);
      expect(surfaceState(), same(before));
      expect(controller.centre, centre);
      expect(addFab, findsOneWidget);
    });
  }

  for (final phone in phones) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S03-12 AC1 (D03-111): at text scale $scale on a '
          '${phone.width.toInt()} x ${phone.height.toInt()} dp phone, the '
          "empty card's \"Draw boundary\" is whole or a scroll away, and "
          '"Add a point" stays whole', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        await pumpMap(tester, Mode.card);
        final addPoint = find.widgetWithText(FilledButton, addPointLabel);
        final drawBoundary = find.text(drawBoundaryLabel);
        expect(visibleRect(tester, addPoint), tester.getRect(addPoint));
        await tester.ensureVisible(drawBoundary);
        await tester.pumpAndSettle();
        expect(visibleRect(tester, drawBoundary), tester.getRect(drawBoundary));
        await tester.tap(drawBoundary);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('drawing-bar')), findsOneWidget);
      });
    }
  }

  // S03-32 AC6 (observation 182): while a snackbar shows, "Add", the map's
  // buttons and the card sit above it, none covered, and move back when it
  // goes. With the crosshair bar, the bar takes the snackbar's first part.
  for (final phone in phones) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        for (final mode in [Mode.card, Mode.feature, Mode.placing]) {
          testWidgets(
            'S03-32 AC6: with a snackbar showing, with ${mode.label}, at text '
            'scale $scale on a ${phone.width.toInt()} x '
            '${phone.height.toInt()} dp phone (${brightness.name}), nothing '
            'it lifts is covered, and it all moves back when it goes',
            (tester) async {
              await useLargeText(
                tester,
                phone: phone,
                scale: scale,
                brightness: brightness,
              );
              await pumpMap(tester, mode);

              Map<String, Rect> lifted() => {
                for (final (i, tip) in [
                  'Zoom in',
                  'Zoom out',
                  'Go to my location',
                ].indexed)
                  'button $i': visibleRect(tester, find.byTooltip(tip)),
                if (mode != Mode.placing) 'Add': tester.getRect(addFab),
                if (mode == Mode.card)
                  'card': visibleRect(
                    tester,
                    find
                        .ancestor(
                          of: find.text(emptyMapMessage),
                          matching: find.byType(Card),
                        )
                        .first,
                  ),
                if (mode == Mode.placing)
                  'crosshair bar': tester.getRect(find.byType(CrosshairBar)),
              };
              final before = lifted();
              final credit = tester.getRect(find.byType(MapCredit));

              // S03-9 AC3's longest message, through the map's messenger.
              ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
                  .showSnackBar(
                    const SnackBar(content: Text(locationTimeoutMessage)),
                  );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              final snackBar = tester.getRect(find.byType(SnackBar));
              final mapRect = tester.getRect(find.byType(MapSurface));
              final during = lifted();
              for (final MapEntry(key: name, value: rect) in during.entries) {
                if (name == 'crosshair bar') {
                  // The bar and the credit keep their places.
                  expect(rect, before[name], reason: name);
                  continue;
                }
                expect(rect.height, greaterThan(40), reason: '$name $rect');
                expect(
                  overlaps(rect, snackBar),
                  isFalse,
                  reason: '$name $rect is under the snackbar $snackBar',
                );
                expect(mapRect.contains(rect.topLeft), isTrue, reason: name);
                expect(
                  mapRect.contains(rect.bottomRight),
                  isTrue,
                  reason: name,
                );
                for (final MapEntry(key: other, value: otherRect)
                    in during.entries) {
                  if (other == name) continue;
                  expect(
                    overlaps(rect, otherRect),
                    isFalse,
                    reason: '$name $rect covers $other $otherRect',
                  );
                }
              }
              expect(tester.getRect(find.byType(MapCredit)), credit);
              if (mode == Mode.card) {
                // Its "Add a point" stays whole.
                final addPoint = find.widgetWithText(
                  FilledButton,
                  addPointLabel,
                );
                expect(visibleRect(tester, addPoint), tester.getRect(addPoint));
              }
              if (mode == Mode.placing) {
                // The crosshair stays at the map's centre, clear of the
                // buttons.
                final cross = Rect.fromCenter(
                  center: tester.getCenter(
                    find.byKey(const ValueKey('map-crosshair')),
                  ),
                  width: 48,
                  height: 48,
                );
                expect(cross.center, mapRect.center);
                for (final tip in [
                  'Zoom in',
                  'Zoom out',
                  'Go to my location',
                ]) {
                  expect(
                    overlaps(tester.getRect(find.byTooltip(tip)), cross),
                    isFalse,
                    reason: tip,
                  );
                }
              }

              ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
                  .hideCurrentSnackBar();
              await tester.pumpAndSettle();
              expect(find.byType(SnackBar), findsNothing);
              expect(lifted(), before);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }
}

/// The least map height left beside a tool's bar on these phones: the
/// body less the bar's cap (`_MapBody.minMapHeight`, D03-140).
const _minMapHeightSeen = 240.0;
