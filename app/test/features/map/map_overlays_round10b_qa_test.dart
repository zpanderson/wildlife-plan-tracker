// QA round 10b, S03-8 re-check of D03-111 (with S03-9's additions): on a
// 320 x 568 and a 360 x 740 dp phone, at 1.0x, 1.3x and 2.0x text, light
// and dark, in each mode (the empty card, a feature, finding a position, the
// crosshair bar), every control on the Map tab is at least 48 x 48 dp, whole
// on screen (not clipped by a scroll view), above the navigation bar and
// reachable by a tap at its center; the tap-target guideline passes; and the
// credit is whole, unclipped, at its capped size, and covered by nothing.
// The camera is kept while the crosshair bar comes and goes. The real
// surface draws the map with a fake tile source (no network) and Roboto.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_credit.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import 'add_point_test.dart' show addFab, openSheet;
import 'map_overlays_layout_test.dart'
    show Mode, overlaps, pumpMap, useLargeText, visibleRect;

/// Whether a tap at [finder]'s center reaches it (nothing drawn over it
/// takes the tap first, and it isn't outside its parent's hit area).
bool reachable(WidgetTester tester, Finder finder) {
  final target = tester.renderObject(finder);
  final result = HitTestResult();
  tester.binding.hitTestInView(
    result,
    tester.getCenter(finder),
    tester.view.viewId,
  );
  return result.path.any((entry) => entry.target == target);
}

/// Drags the map from its top right corner, which no overlay covers.
Future<void> panMap(WidgetTester tester, Offset by) async {
  final map = tester.getRect(find.byType(MapSurface));
  await tester.dragFrom(map.topRight + const Offset(-24, 24), by);
  await tester.pumpAndSettle();
}

MapSurfaceController controllerOf(WidgetTester tester) =>
    tester.widget<MapSurface>(find.byType(MapSurface)).controller;

void main() {
  const phones = [Size(320, 568), Size(360, 740)];

  for (final phone in phones) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final mode in Mode.values) {
          testWidgets(
            'QA S03-8 AC2 AC10 AC14 S03-9 AC4 (D03-111): with ${mode.label} '
            'at ${scale}x on a ${phone.width.toInt()} x '
            '${phone.height.toInt()} dp phone (${brightness.name}), every '
            'control is 48 dp, whole, reachable and off the credit, and the '
            'credit is whole at its capped size',
            (tester) async {
              final semantics = tester.ensureSemantics();
              await useLargeText(
                tester,
                phone: phone,
                scale: scale,
                brightness: brightness,
              );
              await pumpMap(tester, mode);
              expect(tester.takeException(), isNull);

              final screen = Offset.zero & phone;
              final nav = tester.getRect(find.byType(NavigationBar));
              final mapRect = tester.getRect(find.byType(MapSurface));

              // The credit: on the map, above the navigation bar, at the
              // phone's scale up to 1.3x. 2026-12-21 (S09-1, M5): one line,
              // ending in "…" when it doesn't fit, its whole text a tap
              // away and read in full by screen readers
              // (map_credit_test.dart).
              final creditText = find
                  .descendant(
                    of: find.byType(MapCredit),
                    matching: find.byType(RichText),
                  )
                  .first;
              final paragraph = tester.renderObject<RenderParagraph>(
                creditText,
              );
              expect(paragraph.maxLines, 1);
              final expectedScale = scale > 1.3 ? 1.3 : scale;
              expect(
                paragraph.textScaler.scale(12),
                closeTo(12 * expectedScale, 1e-9),
              );
              final creditBand = tester.getRect(
                find
                    .descendant(
                      of: find.byType(MapCredit),
                      matching: find.byType(Container),
                    )
                    .first,
              );
              final creditRect = tester.getRect(creditText);
              expect(
                mapRect.contains(creditBand.topLeft) &&
                    creditBand.bottom <= mapRect.bottom + 0.01 &&
                    creditBand.right <= mapRect.right + 0.01,
                isTrue,
                reason: '$creditBand in $mapRect',
              );
              expect(creditBand.bottom, lessThanOrEqualTo(nav.top));
              // Its painted text is as tall as its box: no line cut off.
              expect(
                paragraph.size.height,
                greaterThanOrEqualTo(paragraph.textSize.height - 0.01),
              );
              // The band behind it is the dark one (12.6:1 or better on any
              // imagery, observation 147).
              final band = tester
                  .widgetList<Container>(
                    find.descendant(
                      of: find.byType(MapCredit),
                      matching: find.byType(Container),
                    ),
                  )
                  .first;
              expect(band.color, const Color(0xCC000000));

              // Every control in this mode.
              final controls = <String, Finder>{
                'Zoom in': find.byTooltip('Zoom in'),
                'Zoom out': find.byTooltip('Zoom out'),
                'Go to my location': find.byTooltip('Go to my location'),
                if (mode == Mode.card)
                  'Add a point': find.widgetWithText(
                    FilledButton,
                    addPointLabel,
                  ),
                if (mode == Mode.placing) ...{
                  'Cancel': find.widgetWithText(
                    OutlinedButton,
                    CrosshairTexts.cancel,
                  ),
                  'Place point': find.widgetWithText(
                    FilledButton,
                    CrosshairTexts.placePoint,
                  ),
                } else if (mode == Mode.moving) ...{
                  // Updated at the merge with S03-10 (2026-12-01): its
                  // "Move" mode joined the layout test's modes. Its bar
                  // (a CrosshairBar) replaces "Add", as the crosshair
                  // bar does (S03-10 handoff).
                  'Cancel': find.widgetWithText(
                    OutlinedButton,
                    MoveTexts.cancel,
                  ),
                  'Use my location': find.widgetWithText(
                    FilledButton,
                    MoveTexts.useMyLocation,
                  ),
                } else
                  'Add': addFab,
              };
              final rects = <String, Rect>{};
              for (final MapEntry(key: name, value: finder)
                  in controls.entries) {
                expect(finder, findsOneWidget, reason: name);
                final rect = tester.getRect(finder);
                rects[name] = rect;
                expect(rect.width, greaterThanOrEqualTo(48), reason: name);
                expect(rect.height, greaterThanOrEqualTo(48), reason: name);
                if (mode.hasBar &&
                    (name == 'Cancel' ||
                        name == 'Place point' ||
                        name == 'Use my location')) {
                  expect(rect.height, greaterThanOrEqualTo(56), reason: name);
                }
                // Whole: not clipped by a scroll view, inside the screen and
                // above the navigation bar.
                expect(visibleRect(tester, finder), rect, reason: name);
                expect(screen.contains(rect.topLeft), isTrue, reason: name);
                expect(rect.bottom, lessThanOrEqualTo(nav.top), reason: name);
                expect(rect.right, lessThanOrEqualTo(phone.width));
                expect(
                  overlaps(rect, creditRect),
                  isFalse,
                  reason: '$name $rect covers the credit $creditRect',
                );
                expect(reachable(tester, finder), isTrue, reason: name);
              }
              for (final MapEntry(key: a, value: ra) in rects.entries) {
                for (final MapEntry(key: b, value: rb) in rects.entries) {
                  if (a.compareTo(b) >= 0) continue;
                  expect(
                    overlaps(ra, rb),
                    isFalse,
                    reason: '$a $ra and $b $rb',
                  );
                }
              }

              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
              semantics.dispose();
            },
          );
        }
      }
    }
  }

  for (final phone in phones) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'QA S03-9 AC4 (D03-111): at ${scale}x on a ${phone.width.toInt()} dp '
        'phone, the camera (center and zoom) is kept when the crosshair bar '
        'comes and goes, and "Place point" uses the center the map shows',
        (tester) async {
          await useLargeText(tester, phone: phone, scale: scale);
          await pumpMap(tester, Mode.feature);
          final controller = controllerOf(tester);

          // The user pans and zooms in first. (Drags start at the map's
          // top right, clear of the banner: see D03-140.)
          final start = controller.center;
          await panMap(tester, const Offset(-60, 40));
          expect(controller.center, isNot(start));
          await tester.tap(find.byTooltip('Zoom in'));
          await tester.pumpAndSettle();
          final center = controller.center!;
          final zoom = controller.zoom!;
          final mapBefore = tester.getRect(find.byType(MapSurface));

          // The bar comes: the map is shorter, the camera the same.
          await openSheet(tester);
          await tester.ensureVisible(find.text(AddSheetTexts.pointAtCenter));
          await tester.pumpAndSettle();
          await tester.tap(find.text(AddSheetTexts.pointAtCenter));
          await tester.pumpAndSettle();
          final mapWithBar = tester.getRect(find.byType(MapSurface));
          expect(mapWithBar.height, lessThan(mapBefore.height));
          expect(controllerOf(tester), same(controller));
          expect(controller.center, center);
          expect(controller.zoom, closeTo(zoom, 1e-9));
          expect(
            tester.getCenter(find.byKey(const ValueKey('map-crosshair'))),
            mapWithBar.center,
          );

          // Cancel: the bar goes, the camera stays.
          await tester.tap(
            find.widgetWithText(OutlinedButton, CrosshairTexts.cancel),
          );
          await tester.pumpAndSettle();
          expect(tester.getRect(find.byType(MapSurface)), mapBefore);
          expect(controller.center, center);
          expect(controller.zoom, closeTo(zoom, 1e-9));

          // Again, and pan under the crosshair: "Place point" takes the
          // camera's center at that moment.
          await openSheet(tester);
          await tester.ensureVisible(find.text(AddSheetTexts.pointAtCenter));
          await tester.pumpAndSettle();
          await tester.tap(find.text(AddSheetTexts.pointAtCenter));
          await tester.pumpAndSettle();
          await panMap(tester, const Offset(30, -20));
          final placed = controller.center!;
          expect(placed, isNot(center));
          final zoomPlaced = controller.zoom!;
          final placeButton = find.widgetWithText(
            FilledButton,
            CrosshairTexts.placePoint,
          );
          await tester.ensureVisible(placeButton);
          await tester.tap(placeButton);
          await tester.pumpAndSettle();
          expect(find.byType(FeatureFormScreen), findsOneWidget);
          expect(find.text(formatCoordinates(placed)), findsOneWidget);

          // Back from the form: the map is whole again, the camera kept.
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byType(CrosshairBar), findsNothing);
          expect(tester.getRect(find.byType(MapSurface)), mapBefore);
          expect(controller.center, placed);
          expect(controller.zoom, closeTo(zoomPlaced, 1e-9));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('QA S03-8 AC8 S03-9 AC2 (D03-111): finding a position while '
      'offline at 2.0x on a 320 dp phone, both status cards show and the '
      "banner's last words scroll into view", (tester) async {
    await useLargeText(tester, phone: const Size(320, 568), scale: 2);
    await pumpMap(tester, Mode.finding);
    final finding = find.byKey(const ValueKey('finding-position'));
    expect(visibleRect(tester, finding).height, greaterThan(40));
    final banner = find.text(offlineBannerText);
    final viewport = tester.getRect(
      find.ancestor(of: banner, matching: find.byType(Scrollable)).first,
    );
    await tester.dragFrom(viewport.center, const Offset(0, -800));
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.getRect(banner).bottom,
      lessThanOrEqualTo(viewport.bottom + 0.01),
    );
    expect(tester.takeException(), isNull);
  });
}
