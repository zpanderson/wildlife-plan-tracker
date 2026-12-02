// QA round 12a: D03-140 re-checked with the real surface, offline, on
// 320 x 568, 360 x 740 and 412 x 915 dp phones, at 1.0x, 1.3x and 2.0x text,
// in light and dark: with each tool's bar (placing a point, "Move", drawing
// an area while "Add my position" waits, editing a shape) nothing covers the
// map's centre, a drag there pans the map (or moves the point), the bar sits
// under the map with its buttons whole, and its text scrolls. Then S03-11's
// flutter_map workaround end to end: real taps add points while drawing, a
// quick second tap is a point and not a zoom, and after drawing the camera
// is where it was and a double tap zooms again.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import 'add_point_test.dart' show addFab, openSheet;
import 'map_overlays_layout_test.dart'
    show DrawMode, Mode, pumpMap, startDrawMode, useLargeText, visibleRect;

/// The tool running when the map is measured.
enum Tool {
  placing('placing a point (the crosshair)', 'crosshair-bar'),
  moving('"Move" (the point at the centre)', 'crosshair-bar'),
  drawing('drawing an area while "Add my position" waits', 'drawing-bar'),
  editing('editing a shape', 'shape-edit-bar');

  const Tool(this.label, this.barKey);
  final String label;
  final String barKey;
}

Finder get banner => find
    .ancestor(of: find.text(offlineBannerText), matching: find.byType(Card))
    .first;

Finder get pointMarker => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('point-'),
);

Future<void> startTool(WidgetTester tester, Tool tool) async {
  switch (tool) {
    case Tool.placing:
      await pumpMap(tester, Mode.placing);
    case Tool.moving:
      await pumpMap(tester, Mode.moving);
    case Tool.drawing:
      await pumpMap(tester, Mode.feature);
      await startDrawMode(tester, DrawMode.area);
      final addMine = find.descendant(
        of: find.byKey(const ValueKey('drawing-bar')),
        matching: find.text(DrawingTexts.addMyPosition),
      );
      await tester.ensureVisible(addMine);
      await tester.pumpAndSettle();
      await tester.tap(addMine);
      // The fix never comes: "Finding your position…" stays.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    case Tool.editing:
      await pumpMap(tester, Mode.feature);
      await startDrawMode(tester, DrawMode.editing);
  }
}

Rect buttonOf(WidgetTester tester, Finder bar, String label) => tester.getRect(
  find.ancestor(
    of: find.descendant(of: bar, matching: find.text(label)),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

void main() {
  const phones = [Size(320, 568), Size(360, 740), Size(412, 915)];

  for (final tool in Tool.values) {
    for (final phone in phones) {
      for (final brightness in Brightness.values) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets(
            'QA S03-9 AC4 S03-10 AC5 S03-11 AC1 AC6 (D03-140): offline, '
            '${tool.label}, at ${scale}x on a ${phone.width.toInt()} x '
            '${phone.height.toInt()} dp phone (${brightness.name}): nothing '
            "covers the map's centre, a drag there works, and the bar is "
            'whole under the map',
            (tester) async {
              await useLargeText(
                tester,
                phone: phone,
                scale: scale,
                brightness: brightness,
              );
              await startTool(tester, tool);
              expect(tester.takeException(), isNull);
              // While "Finding your position…" spins, nothing settles.
              Future<void> settle() async {
                if (tool != Tool.drawing) {
                  await tester.pumpAndSettle();
                  return;
                }
                await tester.pump();
                await tester.pump(const Duration(seconds: 1));
              }

              final mapRect = tester.getRect(find.byType(MapSurface));
              final centre = Rect.fromCenter(
                center: mapRect.center,
                width: MapCrosshair.size,
                height: MapCrosshair.size,
              );
              // The things that must stay clear of the centre.
              final finding = find.byKey(const ValueKey('finding-position'));
              Map<String, Rect> measure() => {
                'banner': visibleRect(tester, banner),
                for (final tip in ['Zoom in', 'Zoom out', 'Go to my location'])
                  tip: tester.getRect(find.byTooltip(tip)),
                if (tool == Tool.drawing)
                  'finding': visibleRect(tester, finding),
              };
              void expectCentreClear(Map<String, Rect> covers) {
                for (final MapEntry(key: name, value: rect) in covers.entries) {
                  expect(
                    rect.overlaps(centre),
                    isFalse,
                    reason: '$name $rect covers the centre $centre',
                  );
                }
              }

              if (tool == Tool.drawing) expect(finding, findsOneWidget);
              final covers = measure();
              expectCentreClear(covers);
              if (covers['banner']!.height <= 0) {
                // Under "Finding your position…" on a small phone with
                // large text: the banner is a scroll away (observation
                // 218), and scrolled to, it still leaves the centre clear.
                expect(tool, Tool.drawing);
                await Scrollable.ensureVisible(tester.element(banner));
                await settle();
                final scrolled = measure();
                expect(scrolled['banner']!.height, greaterThan(0));
                expectCentreClear(scrolled);
              }
              // The map keeps room for its buttons beside the centre.
              expect(mapRect.height, greaterThanOrEqualTo(240));

              // The bar: under the map, above the navigation bar, its
              // last row whole and 56 dp high.
              final bar = find.byKey(ValueKey(tool.barKey));
              expect(bar, findsOneWidget);
              final barRect = tester.getRect(bar);
              expect(barRect.top, greaterThanOrEqualTo(mapRect.bottom));
              expect(
                barRect.bottom,
                lessThanOrEqualTo(
                  tester.getRect(find.byType(NavigationBar)).top,
                ),
              );
              final labels = switch (tool) {
                Tool.placing => [
                  CrosshairTexts.cancel,
                  CrosshairTexts.placePoint,
                ],
                Tool.moving => [MoveTexts.cancel, MoveTexts.useMyLocation],
                Tool.drawing => [DrawingTexts.cancel, DrawingTexts.finish],
                Tool.editing => [DrawingTexts.cancel, DrawingTexts.save],
              };
              for (final label in labels) {
                final rect = buttonOf(tester, bar, label);
                expect(rect.height, greaterThanOrEqualTo(56), reason: label);
                expect(barRect.contains(rect.topLeft), isTrue, reason: label);
                expect(
                  barRect.contains(rect.bottomRight),
                  isTrue,
                  reason: label,
                );
              }
              // The prompt scrolls into view if it doesn't fit.
              final prompt = find.descendant(
                of: bar,
                matching: find.text(switch (tool) {
                  Tool.placing => CrosshairTexts.prompt,
                  Tool.moving => MoveTexts.prompt('Feeder 4'),
                  Tool.drawing => 'Tap the map to add points',
                  Tool.editing => DrawingTexts.editPrompt,
                }),
              );
              // Its first and last lines can each be scrolled into view;
              // when it doesn't fit, its viewport is at least 48 dp high.
              final promptScroll = find
                  .ancestor(of: prompt, matching: find.byType(Scrollable))
                  .first;
              final viewport = tester.getRect(promptScroll);
              if (tester.getRect(prompt).height > viewport.height + 0.5) {
                expect(viewport.height, greaterThanOrEqualTo(48));
              }
              for (final alignment in [0.0, 1.0]) {
                await Scrollable.ensureVisible(
                  tester.element(prompt),
                  alignment: alignment,
                );
                await settle();
                final rect = tester.getRect(prompt);
                if (alignment == 0) {
                  expect(rect.top, greaterThanOrEqualTo(viewport.top - 0.5));
                } else {
                  expect(rect.bottom, lessThanOrEqualTo(viewport.bottom + 0.5));
                }
              }

              final controller = tester
                  .widget<MapSurface>(find.byType(MapSurface))
                  .controller;
              switch (tool) {
                case Tool.placing || Tool.drawing:
                  final crosshair = find.byKey(const ValueKey('map-crosshair'));
                  expect(tester.getCenter(crosshair), mapRect.center);
                  final before = controller.centre;
                  await tester.dragFrom(mapRect.center, const Offset(20, -30));
                  await settle();
                  expect(controller.centre, isNot(before));
                case Tool.moving:
                  // The point sits at the centre, uncovered, and a drag on
                  // it moves it and asks "Move Feeder 4 here?".
                  final point = tester.getRect(pointMarker);
                  expect(point.overlaps(centre), isTrue, reason: '$point');
                  for (final MapEntry(key: name, value: rect)
                      in covers.entries) {
                    expect(rect.overlaps(point), isFalse, reason: name);
                  }
                  final gesture = await tester.startGesture(point.center);
                  for (var i = 0; i < 4; i++) {
                    await gesture.moveBy(const Offset(0, 12));
                    await tester.pump();
                  }
                  await gesture.up();
                  await settle();
                  expect(find.text('Move Feeder 4 here?'), findsOneWidget);
                case Tool.editing:
                  expect(
                    find.byKey(const ValueKey('map-crosshair')),
                    findsNothing,
                  );
              }
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }

  testWidgets('QA S03-11 AC1 (the flutter_map 8.3.2 workaround), end to end '
      'with the real surface: real taps add points while drawing, at once; a '
      'quick second tap elsewhere is a point, not a zoom; after Cancel the '
      'camera is where it was and a double tap on imagery zooms again', (
    tester,
  ) async {
    await useLargeText(tester, phone: const Size(360, 740), scale: 1);
    await pumpMap(tester, Mode.feature);
    final controller = tester
        .widget<MapSurface>(find.byType(MapSurface))
        .controller;
    final centre = controller.centre;
    final zoom = controller.zoom!;

    await openSheet(tester);
    await tester.tap(find.text(AddSheetTexts.area));
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('drawing-bar'));
    expect(bar, findsOneWidget);
    expect(controller.centre, centre);
    expect(controller.zoom, zoom);
    final mapCentre = tester.getRect(find.byType(MapSurface)).center;
    // Below the centre (the banner is above it), round the crosshair.
    for (final offset in const [
      Offset(-60, 30),
      Offset(60, 30),
      Offset(60, 100),
    ]) {
      await tester.tapAt(mapCentre + offset);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    final measure = find.descendant(
      of: bar,
      matching: find.byKey(const ValueKey('drawing-measure')),
    );
    expect(measure, findsOneWidget, reason: '3 points: an acreage');
    final finish = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.descendant(of: bar, matching: find.text(DrawingTexts.finish)),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(finish.onPressed, isNotNull);
    // A quick second tap elsewhere: two more points, and no zoom.
    await tester.tapAt(mapCentre + const Offset(-60, 100));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(mapCentre + const Offset(0, 130));
    await tester.pumpAndSettle();
    expect(controller.zoom, zoom);
    final surface = tester.widget<MapSurface>(find.byType(MapSurface));
    expect(surface.scene.handles, hasLength(5));
    // The crosshair takes no touches: a tap on it adds a point too.
    await tester.tapAt(mapCentre);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MapSurface>(find.byType(MapSurface)).scene.handles,
      hasLength(6),
    );

    await tester.tap(
      find.descendant(of: bar, matching: find.text(DrawingTexts.cancel)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(DrawingTexts.discard));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(addFab, findsOneWidget);
    expect(controller.centre, centre);
    expect(controller.zoom, zoom);
    // Double-tap zoom is back, on blank imagery: two levels out first, so
    // the food plot (which takes taps, D03-160) is small at the centre.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pumpAndSettle();
    }
    final out = controller.zoom!;
    expect(out, closeTo(zoom - 2, 1e-6));
    // The map is taller again without the bar: its centre moved down.
    final idleCentre = tester.getRect(find.byType(MapSurface)).center;
    expect(idleCentre.dy, greaterThan(mapCentre.dy));
    await tester.tapAt(idleCentre + const Offset(0, 110));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(idleCentre + const Offset(0, 110));
    await tester.pumpAndSettle();
    expect(controller.zoom!, closeTo(out + 1, 1e-6));
    expect(find.byType(FeatureSheet), findsNothing);
  });
}
