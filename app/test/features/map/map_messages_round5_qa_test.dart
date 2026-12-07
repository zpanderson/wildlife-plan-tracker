// QA round 5 (v0.4.0): S04-32, the map's messages and the tool bars.
// - AC1: the add-photos flow started from the feature sheet ("2 photos
//   added") shows in the Map tab's messenger (D04-10; fixed on 2026-12-04,
//   when this test was unskipped and its "(D04-10, today)" test, which
//   pinned the defect, was deleted), and a sheet's failure message, which
//   waited hidden under the open sheet (observation 20), shows over it
//   since S04-34 AC7 (2026-12-05).
// - AC2: real taps on "Finish", "Cancel" and "Save" with S03-9 AC3's
//   timeout message at 320 x 568 and 2.0x text; the real "Add my position"
//   timeout while drawing; D03-140's banner kept off the crosshair while a
//   message shows; and the cramped case the developer reported at 360 x
//   640 dp, measured. The other cramped case (320 x 568 dp at 2.0x) was
//   rewritten by S05-31 on 2026-12-07 and moved to
//   `map_overlays_layout_test.dart` (T1).
// Corrected on 2026-12-07 by S05-30 (D05-16): QA round 5 took the timeout
// message for S03-9 AC3's longest, and the tests' names below still say
// "the longest message"; it is the shortest of the three. S04-32 AC2 with
// the longest, chosen by length, is in `map_messages_test.dart` and the
// D47 grid in `map_overlays_layout_test.dart`.
// Fake map surface or the real one, Roboto, no network.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/boundary_box_helpers.dart'
    show removeFromEveryYear, tapBox;
import 'add_point_test.dart' show addFab;
import 'boundary_test.dart' show openBoundary, tapSheet;
import 'draw_shapes_test.dart'
    show editBar, mapWithProperty, rectangleTaps, startDrawing, tapMap;
import 'feature_photos_test.dart'
    show addFromSheet, openSheet, ranchWithFeeder, sheet;
import 'map_messages_test.dart'
    show
        expectBarAboveSnackBar,
        expectOverSheet,
        mapTabSnack,
        mapTabSnackBar,
        refusingHilltop,
        toolBarButton;
import 'map_overlays_layout_test.dart'
    show
        DrawMode,
        Mode,
        overlaps,
        pumpMap,
        startDrawMode,
        useLargeText,
        visibleRect;

/// S03-9 AC3's timeout message, through the Map tab's own messenger: QA
/// round 5's "longest", the shortest of the three (corrected on
/// 2026-12-07 by S05-30).
Future<void> showLongMessage(WidgetTester tester) async {
  ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
      .showSnackBar(const SnackBar(content: Text(locationTimeoutMessage)));
  await tester.pumpAndSettle();
}

/// The 48 dp crosshair's rect.
Rect crosshairRect(WidgetTester tester) => Rect.fromCenter(
  center: tester.getCenter(find.byKey(const ValueKey('map-crosshair'))),
  width: MapCrosshair.size,
  height: MapCrosshair.size,
);

/// The offline banner's card, as the layout tests find it.
Finder get bannerCard => find
    .ancestor(of: find.text(offlineBannerText), matching: find.byType(Card))
    .first;

void main() {
  group('QA S04-32 AC1', () {
    testWidgets('QA S04-32 AC1 (D04-10): "2 photos added", from the feature '
        "sheet's \"Add photos\", shows in the Map tab's own messenger, and "
        '"Add" sits above it once the sheet closes', (tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      final (photos, _, feeder) = await ranchWithFeeder();
      await openSheet(tester, photos, feeder.id);
      photos.galleryGives(['a.jpg', 'b.jpg']);
      await addFromSheet(tester, 'Choose from gallery');
      expect(mapTabSnack('2 photos added'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      final add = tester.getRect(addFab);
      expect(
        tester.getRect(mapTabSnackBar).top,
        greaterThanOrEqualTo(add.bottom),
      );
    });

    // Changed on 2026-12-05 by S04-34 AC7 (v0.4.0 observation 20, this
    // test's observation): the message was hidden under the open sheet and
    // showed only once it closed. It now shows over the open sheet for its
    // 4 seconds, and nothing waits under the sheet.
    testWidgets('QA S04-32 AC1 (observation 20), S04-34 AC7: a failed '
        '"Delete boundary"\'s message shows over the open sheet for its 4 '
        'seconds, and nothing waits under it for the sheet to close', (
      tester,
    ) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      final map = await refusingHilltop(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, BoundaryTexts.delete);
      // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
      // asks "No boundary from" or "Remove it from every year"; the old
      // "Delete" is "Remove it from every year", which removes every row.
      await tapBox(tester, removeFromEveryYear);
      expectOverSheet(
        tester,
        find.byType(BoundarySheet),
        BoundaryTexts.deleteFailed,
      );
      expect(mapTabSnackBar, findsNothing);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(BoundarySheet), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(mapTabSnack(BoundaryTexts.deleteFailed), findsNothing);
    });
  });

  group('QA S04-32 AC2', () {
    testWidgets('QA S04-32 AC2: at 320 x 568 and 2.0x text, with the longest '
        'message showing, a tap on "Cancel" asks "Discard this drawing?" '
        'and a tap on "Finish" opens the form', (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      await pumpMap(tester, Mode.feature);
      await startDrawMode(tester, DrawMode.area);
      await showLongMessage(tester);
      expect(mapTabSnackBar, findsOneWidget);
      expectBarAboveSnackBar(tester, DrawingTexts.finish);

      await tester.tap(toolBarButton(DrawingTexts.cancel));
      await tester.pumpAndSettle();
      expect(find.text(DrawingTexts.discardTitle), findsOneWidget);
      await tester.tap(find.text(DrawingTexts.keepDrawing));
      await tester.pumpAndSettle();

      if (mapTabSnackBar.evaluate().isEmpty) await showLongMessage(tester);
      expectBarAboveSnackBar(tester, DrawingTexts.finish);
      await tester.tap(toolBarButton(DrawingTexts.finish));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-32 AC2: at 320 x 568 and 2.0x text, with the longest '
        'message showing, a tap on the shape edit\'s "Save" ends the '
        'edit', (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      await pumpMap(tester, Mode.feature);
      await startDrawMode(tester, DrawMode.editing);
      await showLongMessage(tester);
      expectBarAboveSnackBar(tester, DrawingTexts.save);
      await tester.tap(toolBarButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      expect(editBar, findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final (phone, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      testWidgets('QA S04-32 AC2: "Add my position" timing out while '
          'drawing an area (${phone.width.toInt()} x '
          '${phone.height.toInt()}, ${scale}x): the real message shows in '
          'the Map tab, "Cancel" and "Finish" sit above it and "Finish" '
          'opens the form', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        final map = await mapWithProperty(tester);
        await startDrawing(tester, 'Area');
        await tapMap(tester, map, rectangleTaps);
        final position = toolBarButton(DrawingTexts.addMyPosition);
        await tester.ensureVisible(position);
        await tester.pumpAndSettle();
        await tester.tap(position);
        await tester.pumpAndSettle();
        expect(mapTabSnack(locationTimeoutMessage), findsOneWidget);
        expectBarAboveSnackBar(tester, DrawingTexts.finish);
        await tester.tap(toolBarButton(DrawingTexts.finish));
        await tester.pumpAndSettle();
        expect(find.byType(FeatureFormScreen), findsOneWidget);
      });
    }

    for (final (phone, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(320, 568), 2.0),
      (const Size(360, 740), 1.3),
    ]) {
      for (final mode in [DrawMode.area, DrawMode.boundary]) {
        testWidgets('QA S04-32 AC3 (D03-140): offline, ${mode.label} with '
            'the longest message showing (${phone.width.toInt()} x '
            '${phone.height.toInt()}, ${scale}x): the banner stays off the '
            'crosshair, and the crosshair is at the map\'s center', (
          tester,
        ) async {
          await useLargeText(tester, phone: phone, scale: scale);
          await pumpMap(tester, Mode.feature);
          await startDrawMode(tester, mode);
          await showLongMessage(tester);
          expect(find.text(offlineBannerText), findsOneWidget);
          final cross = crosshairRect(tester);
          final banner = visibleRect(tester, bannerCard);
          expect(
            overlaps(banner, cross),
            isFalse,
            reason: 'banner $banner, crosshair $cross',
          );
          expect(cross.center, tester.getRect(find.byType(MapSurface)).center);
        });
      }
    }

    testWidgets('QA S04-32 AC2 (cramped case, today): at 360 x 640 and 1.0x '
        'text, while the longest message shows, the drawing bar\'s "Undo", '
        '"Add my position" and "Add point" are a scroll away ("Add point" '
        'partly is with no message); "Cancel" and "Finish" are not', (
      tester,
    ) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      await pumpMap(tester, Mode.feature);
      await startDrawMode(tester, DrawMode.area);
      final bar = find.byKey(const ValueKey('drawing-bar'));
      final tools = [
        DrawingTexts.undo,
        DrawingTexts.addMyPosition,
        DrawingTexts.addPoint,
      ];
      String describe() => [
        'bar ${tester.getRect(bar)}',
        for (final label in [
          ...tools,
          DrawingTexts.cancel,
          DrawingTexts.finish,
        ])
          '$label ${visibleRect(tester, toolBarButton(label))}',
      ].join(', ');
      // ignore: avoid_print
      print('QA round 5, 360 x 640 1.0x, no message: ${describe()}');
      // With no message, "Undo" and "Add my position" are whole; "Add
      // point" is already partly a scroll away (the bar is capped, as
      // before S04-32).
      for (final label in [DrawingTexts.undo, DrawingTexts.addMyPosition]) {
        final button = toolBarButton(label);
        expect(
          visibleRect(tester, button),
          tester.getRect(button),
          reason: '$label whole with no message',
        );
      }
      expect(
        visibleRect(tester, toolBarButton(DrawingTexts.addPoint)).height,
        lessThan(48),
      );
      await showLongMessage(tester);
      // ignore: avoid_print
      print('QA round 5, 360 x 640 1.0x, long message: ${describe()}');
      final hidden = [
        for (final label in tools)
          if (visibleRect(tester, toolBarButton(label)).height < 48) label,
      ];
      expect(hidden, tools, reason: describe());
      expectBarAboveSnackBar(tester, DrawingTexts.finish);
      // A scroll brings "Add point" into view, and it can be tapped.
      await tester.ensureVisible(toolBarButton(DrawingTexts.addPoint));
      await tester.pumpAndSettle();
      expect(
        visibleRect(tester, toolBarButton(DrawingTexts.addPoint)).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        toolBarButton(DrawingTexts.addPoint).hitTestable(),
        findsOneWidget,
      );
    });
  });
}
