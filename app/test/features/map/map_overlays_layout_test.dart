// D03-111: the Map tab's overlays (the offline banner, "Finding your
// position…", the "Put your property on the map" card with its "Add a point"
// button, the map's buttons, the "Add" button and, while placing a point, the
// crosshair bar) never cover the imagery credit or each other, at 1.0x, 1.3x
// and 2.0x text, on 320 and 360 dp wide phones, in light and dark themes.
// S03-10 adds "Move"'s bar, which sits where the crosshair bar does.
// S03-13 adds the filter bar ("Showing 3 of 4 features"), a status card,
// and the legend, which takes the bottom card's place.
// S05-26 (2026-12-07) adds "Show property" under "Go to my location" where
// the property has a place, and a short landscape phone (AC6).
// S05-30 and S05-31 (2026-12-07) add D47's grid: the checker in
// `test/support/map_body_checks.dart` over five sizes, three text sizes,
// no tool and the four tool bars, before, while and after the longest
// location message; a tool's bar keeps its buttons whole (S05-30), and
// the map's buttons and the "More" chip are whole or absent (S05-31).
// The real surface draws the credit, with a fake tile source (no network)
// and Roboto, so text has real widths.
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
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
import 'package:wildlife_plan_tracker/features/map/map_overlays.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart' show openLegendFromLayers;
import '../../support/map_body_checks.dart';
import '../../support/year_map_helpers.dart'
    show YearRanch, yearCard, yearCardClear;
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

  /// "Point at the center of the map": the crosshair and its bar.
  placing('the crosshair bar'),

  /// A feeder's "Move" (S03-10 AC5): its bar under the map.
  moving('"Move"\'s bar'),

  /// A filter hiding a game camera, so the filter bar shows, and the
  /// legend open (S03-13 AC2, AC6).
  legend('the filter bar and the legend');

  /// Whether a bar replaces "Add" under the map.
  bool get hasBar => this == placing || this == moving;

  /// Whether [pumpMap]'s `place` gives the property a placed point, so
  /// "Show property" shows (S05-26, added on 2026-12-07): every mode but
  /// the new property's.
  bool get showsProperty => this != card && this != finding;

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
///
/// With [place] (S05-26 AC6, added on 2026-12-07), the property has a
/// placed point in the modes that have something on the map
/// ([Mode.showsProperty]), so "Show property" is among the map's buttons;
/// the features still choose where the map starts. Without it, the
/// property is as before, for the other files that call this.
Future<void> pumpMap(
  WidgetTester tester,
  Mode mode, {
  bool online = false,
  bool place = false,
}) async {
  final map = MapTestApp(realSurface: true);
  map.app.network.online = online;
  final property = await map.property('Rocking R');
  if (place && mode.showsProperty) {
    await map.app.properties.setMapPoint(property.id, showPropertyPoint);
  }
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
      await openLegendFromLayers(tester);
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
      await tester.ensureVisible(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
    case Mode.moving:
      await startMoving(tester, feeder!);
  }
}

/// The Map tab offline with the real surface, on a property with a
/// boundary and a food plot inside it (S05-26 AC6).
Future<void> pumpBoundaryMap(WidgetTester tester) async {
  final map = MapTestApp(realSurface: true);
  map.app.network.online = false;
  final property = await map.property('Rocking R');
  await map.app.properties.setBoundary(
    property.id,
    AreaGeometry([
      AreaPart([
        GeoPoint(30.73, -98.70),
        GeoPoint(30.73, -98.68),
        GeoPoint(30.75, -98.68),
        GeoPoint(30.75, -98.70),
      ]),
    ]),
  );
  await map.addArea(property.id, 'Plot', [
    GeoPoint(30.74, -98.69),
    GeoPoint(30.74, -98.685),
    GeoPoint(30.745, -98.685),
    GeoPoint(30.745, -98.69),
  ]);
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
}

/// The placed point of [pumpMap]'s property, beside its features (S05-26).
final showPropertyPoint = GeoPoint(30.743, -98.686);

/// The map's buttons, top to bottom: with [showProperty], "Show property"
/// under "Go to my location" (S05-26 AC6, added on 2026-12-07).
List<String> mapButtonTips({required bool showProperty}) => [
  'Zoom in',
  'Zoom out',
  'Go to my location',
  if (showProperty) showPropertyLabel,
];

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
Future<void> startMoving(WidgetTester tester, StoredMapFeature feeder) =>
    startMovingFeature(tester, feeder.id);

/// Opens feature [id]'s sheet, as a tap on it does, and taps "Move".
Future<void> startMovingFeature(WidgetTester tester, String id) async {
  tester.widget<MapSurface>(find.byType(MapSurface)).onFeatureTap!(id);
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

/// Shows [text] in the Map tab's own messenger, as a location message
/// does, and lets it settle.
Future<void> showMessage(WidgetTester tester, String text) async {
  ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
      .showSnackBar(SnackBar(content: Text(text)));
  await tester.pumpAndSettle();
}

/// Hides the Map tab's message, and lets it go.
Future<void> hideMessage(WidgetTester tester) async {
  ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
  expect(find.byType(SnackBar), findsNothing);
}

/// What runs on the Map tab in the D47 grid (S05-30 AC6, S05-31 AC6):
/// nothing, or each of the four tool bars.
enum BodyMode {
  none('no tool'),
  placing('"Point at the center of the map"'),
  moving('"Move"'),
  area('drawing an area'),
  editing('editing a shape');

  const BodyMode(this.label);
  final String label;

  /// Whether a tool's bar shows under the map.
  bool get hasBar => this != none;
}

/// The lines [paragraph] lays [text] out on (S05-30 AC4).
int lineCount(RenderParagraph paragraph, String text) => {
  for (final box in paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: text.length),
  ))
    box.top.round(),
}.length;

/// [mode] running on [pumpMap]'s Map tab, offline, on a property with a
/// placed point (so "Show property" shows).
Future<void> pumpBodyMode(WidgetTester tester, BodyMode mode) async {
  switch (mode) {
    case BodyMode.none:
      await pumpMap(tester, Mode.feature, place: true);
    case BodyMode.placing:
      await pumpMap(tester, Mode.placing, place: true);
    case BodyMode.moving:
      await pumpMap(tester, Mode.moving, place: true);
    case BodyMode.area:
      await pumpMap(tester, Mode.feature, place: true);
      await startDrawMode(tester, DrawMode.area);
    case BodyMode.editing:
      await pumpMap(tester, Mode.feature, place: true);
      await startDrawMode(tester, DrawMode.editing);
  }
}

/// [mode] running on the 2023 map of `YearRanch` (S05-3), offline, with the
/// real surface and a placed point: the year's card shows its count and
/// "Clear", over the offline banner. "Move" moves Feeder 1, which has work
/// logged in 2023. Not [BodyMode.editing]: the ranch has no line or area.
Future<void> pumpPastYear(WidgetTester tester, BodyMode mode) async {
  assert(mode != BodyMode.editing, 'YearRanch has no shape to edit');
  final ranch = await YearRanch.make();
  final map = ranch.map;
  map.app.network.online = false;
  await map.app.properties.setMapPoint(ranch.property.id, showPropertyPoint);
  await ranch.saveFilter(MapFilter(year: 2023));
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
    case BodyMode.none || BodyMode.editing:
      break;
    case BodyMode.placing:
      await openSheet(tester);
      await tester.ensureVisible(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
    case BodyMode.moving:
      await startMovingFeature(tester, ranch.ids['Feeder 1']!);
    case BodyMode.area:
      await startDrawMode(tester, DrawMode.area);
  }
}

/// The map's buttons [rects], in their list's order, are where D03-111's
/// columns put them, as before S05-31 (S05-31 AC8): down a column 8 dp
/// apart, then on into the next column 56 dp to its right, every column
/// ending at the same bottom edge and the last at the map's right edge less
/// 8 dp. (A probe on 2026-12-07 found every box of the map, its buttons,
/// the bars and "Add" identical to `baa7ddb`'s with no message, in 60
/// states of today's matrices.)
void expectD03111Columns(WidgetTester tester, List<Rect> rects) {
  final map = tester.getRect(find.byType(MapSurface));
  for (var i = 1; i < rects.length; i++) {
    final (before, rect) = (rects[i - 1], rects[i]);
    final down = rect.left == before.left && rect.top == before.bottom + 8;
    final across = rect.left == before.left + 56;
    expect(down || across, isTrue, reason: '$before then $rect');
  }
  final bottoms = <double, double>{};
  for (final rect in rects) {
    bottoms[rect.left] = math.max(bottoms[rect.left] ?? 0, rect.bottom);
  }
  expect(bottoms.values.toSet(), hasLength(1), reason: '$rects');
  expect(rects.map((r) => r.right).reduce(math.max), map.right - 8);
}

/// One row of the D47 grid on the Map tab as it is, with [mode] running:
/// the checker before the longest location message, while it shows and
/// after it goes; with no message all four buttons show (S05-31 AC8); and
/// afterward the map and its buttons are where they were.
Future<void> expectGridRow(WidgetTester tester, BodyMode mode) async {
  final tips = mapButtonTips(showProperty: true);
  Map<String, Rect> boxes() => {
    'map': tester.getRect(find.byType(MapSurface)),
    for (final tip in tips)
      if (find.byTooltip(tip).evaluate().isNotEmpty)
        tip: tester.getRect(find.byTooltip(tip)),
  };
  expectMapBodyWhole(tester, bar: mode.hasBar, moment: 'before the message');
  final before = boxes();
  expect(before.keys.skip(1), tips, reason: 'all four buttons show');
  expectD03111Columns(tester, [for (final tip in tips) before[tip]!]);

  await showMessage(tester, longestLocationMessage);
  expect(find.text(longestLocationMessage), findsOneWidget);
  expectMapBodyWhole(tester, bar: mode.hasBar, moment: 'while it shows');

  await hideMessage(tester);
  expectMapBodyWhole(tester, bar: mode.hasBar, moment: 'after it goes');
  expect(boxes(), before);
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
              await pumpMap(tester, mode, place: true);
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
              // S05-26 AC6 (2026-12-07): "Show property" too, where the
              // property has a place; with none it isn't shown (AC3).
              expect(
                find.byTooltip(showPropertyLabel),
                mode.showsProperty ? findsOneWidget : findsNothing,
              );
              final overlays = <String, Rect>{
                'banner': cardOf(find.text(offlineBannerText)),
                for (final (i, tip) in mapButtonTips(
                  showProperty: mode.showsProperty,
                ).indexed)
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
                // and the crosshair is at the map's center.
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
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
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
              await pumpMap(tester, Mode.feature, place: true);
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
                // S05-26 AC6 (2026-12-07): "Show property" too.
                for (final tip in mapButtonTips(showProperty: true))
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
                final before = controller.center;
                await tester.dragFrom(mapRect.center, const Offset(20, -30));
                await tester.pumpAndSettle();
                expect(controller.center, isNot(before));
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
            await pumpMap(tester, Mode.legend, place: true);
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
              // S05-26 AC6 (2026-12-07): "Show property" too.
              for (final tip in mapButtonTips(showProperty: true))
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
      final center = controller.center;
      await startDrawMode(tester, mode);
      final barFinder = find.byKey(ValueKey(mode.barKey));
      expect(barFinder, findsOneWidget);
      expect(surfaceState(), same(before));
      expect(controller.center, center);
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
      expect(controller.center, center);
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
              await pumpMap(tester, mode, place: true);

              Map<String, Rect> lifted() => {
                // S05-26 AC6 (2026-12-07): "Show property" too, where the
                // property has a place.
                for (final (i, tip) in mapButtonTips(
                  showProperty: mode.showsProperty,
                ).indexed)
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

              // S03-9 AC3's timeout message, through the map's messenger.
              // (Corrected on 2026-12-07 by S05-30: this said "longest",
              // but it is the shortest of the three; the D47 grid below
              // uses the longest, chosen by length.)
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
                // The crosshair stays at the map's center, clear of the
                // buttons.
                final cross = Rect.fromCenter(
                  center: tester.getCenter(
                    find.byKey(const ValueKey('map-crosshair')),
                  ),
                  width: 48,
                  height: 48,
                );
                expect(cross.center, mapRect.center);
                // S05-26 AC6 (2026-12-07): "Show property" too.
                for (final tip in mapButtonTips(showProperty: true)) {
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

  // S05-31 AC3 (2026-12-07; observation 80, settled): with no tool, on a
  // 320 x 568 dp phone at 2.0x text, offline, on a property with a placed
  // point, while the longest location message shows, the cards keep their
  // least width, so three buttons fit in a row and "Show property" steps
  // aside (D47); all four are back where they were when the message goes.
  testWidgets(
    'S05-31 AC3: no tool on a 320 x 568 dp phone at 2.0x text, offline, '
    'with a placed point: while the longest location message shows, "Zoom '
    'in", "Zoom out" and "Go to my location" show whole in a row, "Show '
    'property" isn\'t built, and nothing overflows; when it goes, all four '
    'are where they were',
    (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      await pumpMap(tester, Mode.feature, place: true);
      final tips = mapButtonTips(showProperty: true);
      final before = {
        for (final tip in tips) tip: tester.getRect(find.byTooltip(tip)),
      };
      expectMapBodyWhole(tester, bar: false, moment: 'before');

      await showMessage(tester, longestLocationMessage);
      expectMapBodyWhole(tester, bar: false, moment: 'while it shows');
      expect(find.byTooltip(showPropertyLabel), findsNothing);
      final row = [
        for (final tip in tips.take(3)) tester.getRect(find.byTooltip(tip)),
      ];
      for (final rect in row) {
        expect(rect.size, const Size(48, 48));
        expect(rect.top, row.first.top, reason: 'one row: $row');
      }
      expect(row[1].left - row[0].left, 56);
      expect(row[2].left - row[1].left, 56);
      expect(overflowingFlexes(tester), isEmpty);

      await hideMessage(tester);
      expectMapBodyWhole(tester, bar: false, moment: 'after');
      expect({
        for (final tip in tips) tip: tester.getRect(find.byTooltip(tip)),
      }, before);
    },
  );

  // S05-31 AC4 (2026-12-07; observation 80 and v0.4.0's observation 21,
  // settled). They replace, each by a test of the opposite with the same
  // arrangement and the longest message chosen by length (T3):
  // - the developer's "S05-26 AC6 (as built, observation 80: S05-26's
  //   reading 2): drawing an area with the longest message showing on a
  //   320 x 568 dp phone at 2.0x text, …: "Zoom in" and "Zoom out" cover
  //   part of the crosshair's square, and the status cards' "More"
  //   overflows its column; …";
  // - QA's "QA S05-26 AC6 (round 16, as built, observation 80): drawing an
  //   area on a 320 x 568 dp phone at 1.3x text with "Location is off …"
  //   showing: with "Show property" the four buttons sit in one row, …;
  //   without it, three in a row, only "Zoom in" over the square, …".
  // With D47 the buttons' columns stop short of the center square, and
  // those that don't fit step aside while the message shows.
  for (final (phone, scale) in const [
    (Size(320, 568), 1.3),
    (Size(320, 568), 2.0),
    (Size(360, 640), 2.0),
  ]) {
    for (final place in [true, false]) {
      testWidgets('S05-31 AC4: drawing an area on a ${phone.width.toInt()} x '
          '${phone.height.toInt()} dp phone at ${scale}x text, offline, '
          '${place ? 'with' : 'without'} "Show property", while the longest '
          'location message shows: no map button and no status card overlaps '
          "the map's center square, each button that shows is 48 dp and whole, "
          'nothing overflows; when it goes, every button is back, clear of the '
          'square', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        await pumpMap(tester, Mode.feature, place: place);
        await startDrawMode(tester, DrawMode.area);
        final tips = mapButtonTips(showProperty: place);
        final before = {
          for (final tip in tips) tip: tester.getRect(find.byTooltip(tip)),
        };

        await showMessage(tester, longestLocationMessage);
        expectMapBodyWhole(tester, bar: true, moment: 'while it shows');
        final mapRect = tester.getRect(find.byType(MapSurface));
        final cross = Rect.fromCenter(
          center: mapRect.center,
          width: MapCrosshair.size,
          height: MapCrosshair.size,
        );
        final shown = [
          for (final tip in tips)
            if (find.byTooltip(tip).evaluate().isNotEmpty) tip,
        ];
        expect(shown, tips.take(shown.length), reason: '$shown');
        for (final tip in shown) {
          final rect = tester.getRect(find.byTooltip(tip));
          expect(rect.size, const Size(48, 48), reason: tip);
          expect(overlaps(rect, cross), isFalse, reason: '$tip $rect');
        }
        final cards = tester.getRect(
          find
              .ancestor(
                of: find.text(offlineBannerText),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(overlaps(cards, cross), isFalse, reason: '$cards');
        expect(overflowingFlexes(tester), isEmpty);
        debugPrint(
          'S05-31 AC4 ${phone.width.toInt()}x${phone.height.toInt()} '
          '@${scale}x place $place: map ${mapRect.height}dp, shown $shown',
        );

        await hideMessage(tester);
        expectMapBodyWhole(tester, bar: true, moment: 'after');
        expect({
          for (final tip in tips) tip: tester.getRect(find.byTooltip(tip)),
        }, before);
      });
    }
  }

  // Rewritten on 2026-12-07 by S05-31 (v0.4.0's observation 21 and
  // observation 80, settled), and moved here from
  // `map_messages_round5_qa_test.dart`, since it tests the overlays' layout
  // (T1). Was "QA S04-32 AC2 (cramped case, today): at 320 x 568 and 2.0x
  // text, while the longest message shows, the map is shorter than 240 dp
  // and "Zoom in" covers part of the crosshair; when it goes, nothing
  // does". Its message is QA round 5's, the timeout message (the shortest
  // of S03-9 AC3's three, not the longest, S05-30); D47 keeps every button
  // that shows right of the center square. Its twin at 360 x 640 dp and
  // 1.0x (the drawing bar's tools a scroll away) stays in that file.
  testWidgets('QA S04-32 AC2 (cramped case): at 320 x 568 and 2.0x text, '
      "while QA round 5's timeout message shows, the map is shorter than 240 "
      'dp and no map button covers the crosshair; when it goes, all three '
      'are back, clear of it', (tester) async {
    await useLargeText(tester, phone: const Size(320, 568), scale: 2);
    await pumpMap(tester, Mode.feature);
    await startDrawMode(tester, DrawMode.area);
    await showMessage(tester, locationTimeoutMessage);
    final map = tester.getRect(find.byType(MapSurface));
    final cross = Rect.fromCenter(
      center: tester.getCenter(find.byKey(const ValueKey('map-crosshair'))),
      width: MapCrosshair.size,
      height: MapCrosshair.size,
    );
    expect(map.height, lessThan(240));
    final tips = mapButtonTips(showProperty: false);
    final shown = [
      for (final tip in tips)
        if (find.byTooltip(tip).evaluate().isNotEmpty) tip,
    ];
    expect(shown, isNotEmpty);
    for (final tip in shown) {
      expect(
        overlaps(tester.getRect(find.byTooltip(tip)), cross),
        isFalse,
        reason: tip,
      );
    }
    expect(tester.takeException(), isNull);

    await hideMessage(tester);
    final after = Rect.fromCenter(
      center: tester.getCenter(find.byKey(const ValueKey('map-crosshair'))),
      width: MapCrosshair.size,
      height: MapCrosshair.size,
    );
    for (final tip in tips) {
      expect(
        overlaps(tester.getRect(find.byTooltip(tip)), after),
        isFalse,
        reason: tip,
      );
    }
  });

  // S05-26 AC6 (added on 2026-12-07): on a short landscape phone at the
  // largest text, offline, on a property with a boundary, the four map
  // buttons wrap into columns (D03-111) and stay whole and clear of
  // everything else, with no tool and with the crosshair's bar.
  for (final brightness in Brightness.values) {
    for (final crosshair in [false, true]) {
      testWidgets(
        'S05-26 AC6: offline on a 640 x 360 dp phone at text scale 2.0 '
        '(${brightness.name}), a property with a boundary, '
        '${crosshair ? 'with the crosshair bar' : 'with no tool'}: every map '
        'button is whole and at least 48 dp, none overlaps another, the '
        'status cards, the credit or '
        '${crosshair ? "the crosshair's square" : '"Add"'}, and they wrap '
        // QA round 16 (2026-12-07): the crosshair half renamed to name
        // D05-15, which QA recorded for S05-26's reading 1 (T3).
        // S05-30 (2026-12-07): the crosshair half lost "nothing overflows
        // but the crosshair bar's own buttons (as built, D05-15: S05-26's
        // reading 1, …)" and the one overflow it accepted. D05-15 is fixed
        // (a bar's cap limits its text, never its buttons; D47), so both
        // halves expect none (T3).
        'into columns, and nothing overflows',
        (tester) async {
          await useLargeText(
            tester,
            phone: const Size(640, 360),
            scale: 2,
            brightness: brightness,
          );
          await pumpBoundaryMap(tester);
          if (crosshair) {
            await openSheet(tester);
            await tester.ensureVisible(find.text(AddSheetTexts.pointAtCenter));
            await tester.pumpAndSettle();
            await tester.tap(find.text(AddSheetTexts.pointAtCenter));
            await tester.pumpAndSettle();
            expect(find.byType(CrosshairBar), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          expect(overflowingFlexes(tester), isEmpty);
          expect(find.text(offlineBannerText), findsOneWidget);

          final mapRect = tester.getRect(find.byType(MapSurface));
          final creditText = tester.getRect(
            find.descendant(
              of: find.byType(MapCredit),
              matching: find.byType(Text),
            ),
          );
          final tips = mapButtonTips(showProperty: true);
          final buttons = <String, Rect>{};
          for (final tip in tips) {
            final button = find.ancestor(
              of: find.byTooltip(tip),
              matching: find.byType(IconButton),
            );
            final rect = tester.getRect(button);
            // Whole on screen: not clipped, and on the map.
            expect(visibleRect(tester, button), rect, reason: tip);
            expect(mapRect.contains(rect.topLeft), isTrue, reason: tip);
            expect(mapRect.contains(rect.bottomRight), isTrue, reason: tip);
            expect(rect.width, greaterThanOrEqualTo(48), reason: tip);
            expect(rect.height, greaterThanOrEqualTo(48), reason: tip);
            // Its filled shape too, not only its tap target.
            final shape = tester.getSize(
              find
                  .descendant(of: button, matching: find.byType(Material))
                  .first,
            );
            expect(shape.width, greaterThanOrEqualTo(48), reason: tip);
            expect(shape.height, greaterThanOrEqualTo(48), reason: tip);
            buttons[tip] = rect;
          }
          final others = <String, Rect>{
            'the credit': creditText,
            'the status cards': visibleRect(
              tester,
              find
                  .ancestor(
                    of: find.text(offlineBannerText),
                    matching: find.byType(Card),
                  )
                  .first,
            ),
            if (crosshair)
              "the crosshair's square": Rect.fromCenter(
                center: mapRect.center,
                width: MapCrosshair.size,
                height: MapCrosshair.size,
              )
            else
              'Add': tester.getRect(addFab),
          };
          if (crosshair) {
            expect(addFab, findsNothing);
            expect(
              tester.getCenter(find.byKey(const ValueKey('map-crosshair'))),
              mapRect.center,
            );
          }
          for (final MapEntry(key: name, value: rect) in buttons.entries) {
            for (final MapEntry(key: other, value: otherRect)
                in buttons.entries) {
              if (other == name) continue;
              expect(
                overlaps(rect, otherRect),
                isFalse,
                reason: '$name $rect covers $other $otherRect',
              );
            }
            for (final MapEntry(key: other, value: otherRect)
                in others.entries) {
              expect(
                overlaps(rect, otherRect),
                isFalse,
                reason: '$name $rect covers $other $otherRect',
              );
            }
          }
          // D03-111's columns: the buttons run down each column in order,
          // and the columns sit side by side, 8 dp apart.
          final columns = <double, List<String>>{};
          for (final tip in tips) {
            (columns[buttons[tip]!.left] ??= []).add(tip);
          }
          expect(columns.length, greaterThan(1), reason: '$columns');
          final lefts = columns.keys.toList()..sort();
          for (var i = 1; i < lefts.length; i++) {
            expect(lefts[i] - lefts[i - 1], 56, reason: '$columns');
          }
          expect(
            [for (final left in lefts) ...columns[left]!],
            tips,
            reason: '$columns',
          );
          debugPrint(
            'S05-26 AC6 (${crosshair ? 'crosshair' : 'no tool'}): map '
            '${mapRect.height}dp tall; columns $columns',
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  // S05-30 AC3 (2026-12-07; D05-16): the state the body can't hold. On a
  // 568 x 320 dp phone at 2.0x text, drawing an area, the longest location
  // message is taller than the body less the bar's buttons, so the lift
  // gives way: the bar keeps its buttons whole and the message covers part
  // of it for its seconds (D47; the overlays design 5.1). Nothing overflows
  // or throws, and once it goes every box and the camera are as before.
  testWidgets('S05-30 AC3: drawing an area on a 568 x 320 dp phone at 2.0x '
      'text with the longest location message: nothing overflows or throws, '
      "the bar's buttons keep their full height, and when the message goes "
      "the map, the bar, its buttons and the camera's center are what they "
      'were', (tester) async {
    await useLargeText(tester, phone: const Size(568, 320), scale: 2);
    await pumpMap(tester, Mode.feature, place: true);
    await startDrawMode(tester, DrawMode.area);
    expect(tester.takeException(), isNull);
    final bar = find.byKey(const ValueKey('drawing-bar'));
    final controller = tester
        .widget<MapSurface>(find.byType(MapSurface))
        .controller;
    final center = controller.center;
    Map<String, Rect> boxes() => {
      'map': tester.getRect(find.byType(MapSurface)),
      'bar': tester.getRect(bar),
      for (final (label, rect) in barButtons(tester, bar)) label: rect,
    };
    final before = boxes();

    await showMessage(tester, longestLocationMessage);
    expect(tester.takeException(), isNull);
    expect(overflowingFlexes(tester), isEmpty);
    final message = tester.getRect(find.byType(SnackBar));
    final barRect = tester.getRect(bar);
    // The body can't hold both: the message covers part of the bar.
    expect(message.top, lessThan(barRect.bottom));
    final buttons = barButtons(tester, bar);
    expect(
      [for (final (label, _) in buttons) label],
      [DrawingTexts.cancel, DrawingTexts.finish],
    );
    for (final (label, rect) in buttons) {
      expect(rect.height, greaterThanOrEqualTo(56), reason: label);
      expect(barRect.contains(rect.topLeft), isTrue, reason: label);
      expect(
        rect.bottom,
        lessThanOrEqualTo(barRect.bottom + 0.01),
        reason: label,
      );
    }
    debugPrint(
      'S05-30 AC3: map ${tester.getRect(find.byType(MapSurface))}, bar '
      '$barRect, message $message, buttons $buttons',
    );

    await hideMessage(tester);
    expect(tester.takeException(), isNull);
    expect(overflowingFlexes(tester), isEmpty);
    expect(boxes(), before);
    expect(controller.center, center);
  });

  // S05-30 AC4 (2026-12-07; D05-15): a bar's height comes from its
  // layout. Each bar on its own, 320 dp wide at 2.0x text with bold text,
  // in a box as tall as a body, with a cap that leaves its text nothing
  // ([ToolBarCap]): its buttons are whole, and the crosshair's "Place
  // point" and "Move"'s "Use my location" wrap onto two lines (about 80
  // dp) and stay whole. No height for a bar is written in `lib/`.
  group('S05-30 AC4: a bar alone keeps its buttons whole', () {
    final ring = [
      GeoPoint(30.741, -98.689),
      GeoPoint(30.741, -98.686),
      GeoPoint(30.744, -98.686),
      GeoPoint(30.744, -98.689),
    ];
    final bars = <(String, Widget, String, String)>[
      (
        'the crosshair bar',
        CrosshairBar(
          actionLabel: CrosshairTexts.placePoint,
          onCancel: () {},
          onAction: () {},
        ),
        CrosshairTexts.cancel,
        CrosshairTexts.placePoint,
      ),
      (
        '"Move"\'s bar',
        CrosshairBar(
          prompt: MoveTexts.prompt('Feeder 4'),
          actionLabel: MoveTexts.useMyLocation,
          onCancel: () {},
          onAction: () {},
        ),
        MoveTexts.cancel,
        MoveTexts.useMyLocation,
      ),
      (
        'the drawing bar',
        DrawingBar(
          drawing: Drawing(DrawingTarget.area, points: ring),
          onUndo: () {},
          onCancel: () {},
          onFinish: () {},
          onAddPoint: () {},
          onAddMyPosition: () {},
          onTool: (_) {},
        ),
        DrawingTexts.cancel,
        DrawingTexts.finish,
      ),
      (
        'the shape-editing bar',
        ShapeEditBar(
          edit: ShapeEdit.area(AreaGeometry([AreaPart(ring)])),
          onUndo: () {},
          onCancel: () {},
          onSave: () {},
        ),
        DrawingTexts.cancel,
        DrawingTexts.save,
      ),
    ];
    for (final (name, widget, cancel, main) in bars) {
      for (final overCap in [0.0, 1000.0]) {
        testWidgets(
          'S05-30 AC4: $name, 320 dp wide at 2.0x bold text, in a 432 dp box '
          '${overCap == 0 ? 'with no cap' : 'with a cap that leaves its text '
                    'nothing'}: "$cancel" and "$main" are whole and at least '
          '56 dp high; the bar is its padding, gap and buttons as laid out',
          (tester) async {
            await useLargeText(tester, phone: const Size(320, 568), scale: 2);
            tester.platformDispatcher.accessibilityFeaturesTestValue =
                const FakeAccessibilityFeatures(boldText: true);
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      height: 432,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Expanded(child: SizedBox()),
                          ToolBarCap(
                            overCap: overCap,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 432),
                              child: widget,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(overflowingFlexes(tester), isEmpty);
            final bar = find.byWidget(widget);
            final barRect = tester.getRect(bar);
            final buttons = barButtons(tester, bar);
            expect([for (final (label, _) in buttons) label], [cancel, main]);
            for (final (label, rect) in buttons) {
              expect(rect.height, greaterThanOrEqualTo(56), reason: label);
              expect(barRect.contains(rect.topLeft), isTrue, reason: label);
              expect(rect.bottom, lessThanOrEqualTo(barRect.bottom + 0.01));
              final text = find.descendant(of: bar, matching: find.text(label));
              final textRect = tester.getRect(text);
              expect(rect.contains(textRect.topLeft), isTrue, reason: label);
              expect(
                rect.contains(textRect.bottomRight - const Offset(0.01, 0.01)),
                isTrue,
                reason: '$label $textRect in $rect',
              );
            }
            final row = buttons.last.$2;
            if (overCap > 0) {
              // Its text gets nothing: the bar is 12 dp of padding above
              // and below, its gap and its buttons, as laid out.
              final scroll = find.descendant(
                of: bar,
                matching: find.byType(Scrollable),
              );
              expect(tester.getSize(scroll.first).height, 0);
              expect(barRect.bottom - row.bottom, closeTo(12, 0.01));
            }
            if (main == CrosshairTexts.placePoint ||
                main == MoveTexts.useMyLocation) {
              // Two lines, whole: about 80 dp, more than the 56 dp least.
              final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(of: bar, matching: find.text(main)),
              );
              expect(lineCount(paragraph, main), 2);
              expect(paragraph.didExceedMaxLines, isFalse);
              expect(row.height, greaterThan(56));
              expect(row.height, moreOrLessEquals(80, epsilon: 8));
            }
            debugPrint(
              'S05-30 AC4 $name overCap $overCap: bar ${barRect.height}dp, '
              'buttons $buttons',
            );
          },
        );
      }
    }

    testWidgets('S05-30 AC4: on the Map tab of a 320 x 568 dp phone at 2.0x '
        'bold text, "Place point" and "Use my location" are whole on their '
        'two lines under the map', (tester) async {
      for (final mode in [Mode.placing, Mode.moving]) {
        await useLargeText(tester, phone: const Size(320, 568), scale: 2);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(boldText: true);
        await pumpMap(tester, mode, place: true);
        expectMapBodyWhole(tester, bar: true, moment: mode.label);
        final bar = find.byType(CrosshairBar);
        final main = mode == Mode.placing
            ? CrosshairTexts.placePoint
            : MoveTexts.useMyLocation;
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: bar, matching: find.text(main)),
        );
        expect(lineCount(paragraph, main), 2);
        final (_, row) = barButtons(tester, bar).last;
        expect(row.height, moreOrLessEquals(80, epsilon: 8));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    });
  });

  // S05-31 AC5 (2026-12-07): on a phone turned sideways with a tool's bar,
  // offline, the status cards' column above the center square is under 48
  // dp, so no "More" chip shows, and the cards still scroll by dragging.
  for (final scale in [1.0, 2.0]) {
    testWidgets('S05-31 AC5: "Point at the center of the map" on a 640 x 360 '
        'dp phone at ${scale}x text, offline: the cards\' column is under 48 '
        'dp, no "More" chip shows, and the cards still scroll by '
        'dragging', (tester) async {
      await useLargeText(tester, phone: const Size(640, 360), scale: scale);
      await pumpMap(tester, Mode.placing, place: true);
      expectMapBodyWhole(tester, bar: true);
      final scroll = find
          .ancestor(
            of: find.text(offlineBannerText),
            matching: find.byType(Scrollable),
          )
          .first;
      final column = tester.getRect(scroll);
      expect(column.height, lessThan(48));
      final position = tester.state<ScrollableState>(scroll).position;
      expect(position.maxScrollExtent, greaterThan(8));
      expect(find.byKey(const ValueKey('map-status-more')), findsNothing);
      await tester.dragFrom(column.center, const Offset(0, -20));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));
      expect(find.byKey(const ValueKey('map-status-more')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  // The D47 grid (S05-30 AC6, S05-31 AC6 and AC8; the overlays design,
  // section 6): every size, text size and mode below holds to the
  // checker's seven checks (`test/support/map_body_checks.dart`) before
  // the longest location message, while it shows and after it goes; with
  // no message all four buttons show; and afterward the map and its
  // buttons are where they were. Offline, so the banner is in the cards,
  // on a property with a placed point, so "Show property" shows. The light
  // theme, and both at the two extremes (no size reads the theme; the
  // overlays design, section 6).
  const gridPhones = [
    Size(320, 568),
    Size(360, 740),
    Size(360, 640),
    Size(640, 360),
    Size(568, 320),
  ];
  for (final phone in gridPhones) {
    for (final scale in [1.0, 1.3, 2.0]) {
      final extreme =
          scale == 2.0 &&
          (phone == const Size(320, 568) || phone == const Size(568, 320));
      for (final brightness in [
        Brightness.light,
        if (extreme) Brightness.dark,
      ]) {
        for (final mode in BodyMode.values) {
          final landscape = phone.width > phone.height;
          final tags = [
            if (landscape && scale != 1.3 && mode != BodyMode.none)
              'S05-30 AC1',
            'S05-30 AC6',
            'S05-31 AC6 AC8',
          ].join(', ');
          testWidgets(
            '$tags (D47 grid): ${mode.label} on a ${phone.width.toInt()} x '
            '${phone.height.toInt()} dp phone at ${scale}x text '
            '(${brightness.name}), offline, with a placed point: before, while '
            'and after the longest location message, nothing is squeezed, cut '
            'or covered',
            (tester) async {
              await useLargeText(
                tester,
                phone: phone,
                scale: scale,
                brightness: brightness,
              );
              await pumpBodyMode(tester, mode);
              await expectGridRow(tester, mode);
            },
          );
        }
      }
    }
  }

  // The grid's row with a past year and a filter (the 2023 map's card with
  // its count and "Clear"), at 320 x 568 dp.
  for (final scale in [1.0, 1.3, 2.0]) {
    for (final mode in [
      BodyMode.none,
      BodyMode.placing,
      BodyMode.moving,
      BodyMode.area,
    ]) {
      testWidgets(
        'S05-30 AC6, S05-31 AC6 AC8 (D47 grid): ${mode.label} on the 2023 '
        'map with its count and "Clear", on a 320 x 568 dp phone at ${scale}x '
        'text, offline, with a placed point: before, while and after the '
        'longest location message, nothing is squeezed, cut or covered',
        (tester) async {
          await useLargeText(tester, phone: const Size(320, 568), scale: scale);
          await pumpPastYear(tester, mode);
          expect(yearCard, findsOneWidget);
          expect(yearCardClear, findsOneWidget);
          await expectGridRow(tester, mode);
        },
      );
    }
  }

  // QA round 18 (2026-12-07; S05-30, S05-31, D47).
  group('QA S05-30, S05-31 (round 18)', () {
    // S05-31 AC8: with no message, on the sizes of today's matrices, the
    // buttons are where `MapOverlays` put them before S05-31, not only in
    // D03-111's columns (`expectD03111Columns` pins their shape and right
    // edge, not their height on the map): at the bottom right of the row
    // over "Add", 8 dp above "Add", or, with a tool's bar and no "Add", 8
    // dp above the credit's band. QA's probe found every box on these
    // sizes, 1.0x to 2.0x, in 180 states, the same as at `c70cae0`.
    for (final phone in const [Size(320, 568), Size(360, 740)]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('QA S05-31 AC8 (round 18): with no message on a '
            '${phone.width.toInt()} x ${phone.height.toInt()} dp phone at '
            '${scale}x text, with no tool and each tool, the four buttons end '
            '8 dp from the map\'s right edge and 8 dp above "Add", or above '
            "the credit's band while a bar shows, as before S05-31", (
          tester,
        ) async {
          for (final mode in BodyMode.values) {
            await useLargeText(tester, phone: phone, scale: scale);
            await pumpBodyMode(tester, mode);
            expectMapBodyWhole(tester, bar: mode.hasBar, moment: mode.label);
            final map = tester.getRect(find.byType(MapSurface));
            final rects = [
              for (final tip in mapButtonTips(showProperty: true))
                tester.getRect(find.byTooltip(tip)),
            ];
            final right = rects.map((r) => r.right).reduce(math.max);
            final bottom = rects.map((r) => r.bottom).reduce(math.max);
            expect(right, map.right - 8, reason: mode.label);
            final add = find.byType(FloatingActionButton);
            if (mode.hasBar) {
              expect(add, findsNothing, reason: mode.label);
              final overlays = find.byType(MapOverlays);
              final credit = MapCredit.heightFor(
                tester.element(overlays),
                tester.widget<MapOverlays>(overlays).attribution,
                map.width,
              );
              expect(
                bottom,
                moreOrLessEquals(map.bottom - credit - 8, epsilon: 0.01),
                reason: mode.label,
              );
            } else {
              expect(
                bottom,
                moreOrLessEquals(tester.getRect(add).top - 8, epsilon: 0.01),
                reason: mode.label,
              );
            }
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
          }
        });
      }
    }

    // D47 holds on the no-tool screens the grid leaves out: the empty map's
    // card (a new property, three buttons) and the filter bar with the
    // legend open, at every size and text size of the grid, before, while
    // and after the longest location message.
    for (final phone in const [
      Size(320, 568),
      Size(360, 740),
      Size(360, 640),
      Size(640, 360),
      Size(568, 320),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final mode in [Mode.card, Mode.legend]) {
          testWidgets('QA S05-31 AC6 (round 18): ${mode.label} on a '
              '${phone.width.toInt()} x ${phone.height.toInt()} dp phone at '
              '${scale}x text, offline: before, while and after the longest '
              'location message, nothing is squeezed, cut or covered, and the '
              'map and its buttons are back where they were', (tester) async {
            await useLargeText(tester, phone: phone, scale: scale);
            await pumpMap(tester, mode, place: true);
            final tips = mapButtonTips(showProperty: mode.showsProperty);
            Map<String, Rect> boxes() => {
              'map': tester.getRect(find.byType(MapSurface)),
              for (final tip in tips)
                if (find.byTooltip(tip).evaluate().isNotEmpty)
                  tip: tester.getRect(find.byTooltip(tip)),
            };
            expectMapBodyWhole(tester, bar: false, moment: 'before');
            final before = boxes();
            expect(before.keys.skip(1), tips, reason: 'all show');

            await showMessage(tester, longestLocationMessage);
            expectMapBodyWhole(tester, bar: false, moment: 'while it shows');

            await hideMessage(tester);
            expectMapBodyWhole(tester, bar: false, moment: 'after it goes');
            expect(boxes(), before);
          });
        }
      }
    }

    // S05-31 AC5 with no tool: on a 640 x 360 dp phone, a new property's
    // card leaves the status cards' column 19 dp, where S05-15's chip hung
    // 29 dp above it before S05-31. Now no chip shows, and the cards still
    // scroll by dragging.
    testWidgets('QA S05-31 AC5 (round 18): the empty map\'s card on a 640 x '
        '360 dp phone, offline, with no tool: the cards\' column is under 48 '
        'dp, no "More" chip shows, and the cards still scroll by dragging', (
      tester,
    ) async {
      await useLargeText(tester, phone: const Size(640, 360), scale: 1);
      await pumpMap(tester, Mode.card);
      expectMapBodyWhole(tester, bar: false);
      final scroll = find
          .ancestor(
            of: find.text(offlineBannerText),
            matching: find.byType(Scrollable),
          )
          .first;
      final column = tester.getRect(scroll);
      expect(column.height, lessThan(48));
      final position = tester.state<ScrollableState>(scroll).position;
      expect(position.maxScrollExtent, greaterThan(8));
      expect(find.byKey(const ValueKey('map-status-more')), findsNothing);
      await tester.dragFrom(column.center, const Offset(0, -20));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));
      expect(find.byKey(const ValueKey('map-status-more')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

/// The least map height left beside a tool's bar on these phones: the
/// body less the bar's cap (`_MapBody.minMapHeight`, D03-140).
const _minMapHeightSeen = 240.0;
