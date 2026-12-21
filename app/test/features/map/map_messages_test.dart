// S04-32: the map's messages and the tool bars. The feature and boundary
// sheets show their messages in the Map tab's own messenger, so once a
// sheet closes the overlays lift over them as S03-32 AC6 says (AC1); and
// the drawing and shape-editing bars lift over a message, with "Cancel" and
// "Finish" (or "Save") above it and tappable, at 360 x 640 dp with 1.0x
// text and at 320 x 568 dp with 2.0x text (AC2).
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/boundary_box_helpers.dart'
    show removeFromEveryYear, tapBox;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/map_body_checks.dart' show longestLocationMessage;
import 'add_point_test.dart' show addFab, choose, typeField;
import 'boundary_test.dart'
    show boundaryArea, dialogButton, openBoundary, setStoredBoundary, tapSheet;
import 'draw_shapes_test.dart'
    show
        barButton,
        editBar,
        mapWithProperty,
        rectangleTaps,
        sheetButton,
        startDrawing,
        tapBar,
        tapMap;
import 'feature_sheet_test.dart' show openFeature, ranch, sheet, tapSheetButton;
import 'map_followups_test.dart' show expectAboveSnackBar;
import 'map_overlays_layout_test.dart'
    show DrawMode, Mode, pumpMap, startDrawMode, useLargeText, visibleRect;

/// The two phones AC2 names: 360 x 640 dp at 1.0x text, and 320 dp wide
/// (320 x 568, the smallest the map's layout tests use) at 2.0x.
const phones = [(Size(360, 640), 1.0), (Size(320, 568), 2.0)];

String phoneLabel(Size phone, double scale) =>
    '${phone.width.toInt()} x ${phone.height.toInt()} dp at ${scale}x text';

/// A snack bar in the Map tab's own Scaffold.
Finder get mapTabSnackBar => find.descendant(
  of: find.byType(MapScreen),
  matching: find.byType(SnackBar),
);

/// [text] in a snack bar in the Map tab's own Scaffold.
Finder mapTabSnack(String text) =>
    find.descendant(of: mapTabSnackBar, matching: find.text(text));

/// A snack bar shown over the open sheet [sheet] (S04-34 AC7).
Finder sheetSnackBar(Finder sheet) =>
    find.descendant(of: sheet, matching: find.byType(SnackBar));

/// [text] shows in a snack bar over the open sheet [sheet], where it can be
/// read: drawn by the sheet (so over its content), wholly within the sheet
/// and the screen (S04-34 AC7).
void expectOverSheet(WidgetTester tester, Finder sheet, String text) {
  final snackBar = sheetSnackBar(sheet);
  expect(
    find.descendant(of: snackBar, matching: find.text(text)),
    findsOneWidget,
  );
  final message = tester.getRect(snackBar);
  final sheetRect = tester.getRect(sheet);
  final screen = Offset.zero & tester.view.physicalSize;
  final scaled = Rect.fromLTRB(
    message.left * tester.view.devicePixelRatio,
    message.top * tester.view.devicePixelRatio,
    message.right * tester.view.devicePixelRatio,
    message.bottom * tester.view.devicePixelRatio,
  );
  expect(
    sheetRect.intersect(message),
    message,
    reason: 'sheet $sheetRect, message $message',
  );
  expect(screen.intersect(scaled), scaled, reason: 'message $message');
}

/// A write the database refused.
class _Refused implements Exception {}

/// A property repository whose boundary delete and total acres refuse, as
/// a broken database would.
class RefusingProperties extends PropertyRepository {
  RefusingProperties(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  @override
  Future<Property> clearBoundary(String propertyId) async => throw _Refused();

  @override
  Future<Property> setTotalAcres(String propertyId, double acres) async =>
      throw _Refused();
}

/// "Hilltop Ranch", current, with 250 total acres, a feeder and, with
/// [boundary], S03-6 AC5's rectangle as its boundary; its property writes
/// for the boundary's sheet refuse. On the Map tab.
Future<FeatureTestApp> refusingHilltop(
  WidgetTester tester, {
  bool boundary = true,
}) async {
  final map = FeatureTestApp();
  final property = await map.app.addProperty('Hilltop Ranch', totalAcres: 250);
  await map.app.setLastProperty(property.id);
  await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
  if (boundary) {
    await setStoredBoundary(map, property.id, toGeoJson(boundaryArea));
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(
          tiles: map.tiles,
          surface: map.surface,
          location: map.location,
        ),
        propertyRepositoryProvider.overrideWithValue(
          RefusingProperties(map.db, clock: map.app.clock),
        ),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  return map;
}

/// [label]'s button in the running tool's bar (the drawing bar or the
/// shape-editing bar).
Finder toolBarButton(String label) => barButton(label);

/// "Cancel" and the bar's main button are whole, above the snack bar
/// showing, and a tap reaches them (S04-32 AC2).
void expectBarAboveSnackBar(WidgetTester tester, String done) {
  final snackBar = tester.getRect(mapTabSnackBar);
  for (final label in [DrawingTexts.cancel, done]) {
    final button = toolBarButton(label);
    final rect = tester.getRect(button);
    expect(
      rect.bottom,
      lessThanOrEqualTo(snackBar.top),
      reason: '$label $rect is under the snack bar $snackBar',
    );
    expect(rect.top, greaterThanOrEqualTo(0), reason: label);
    expect(visibleRect(tester, button), rect, reason: '$label is whole');
    expect(rect.height, greaterThanOrEqualTo(48), reason: label);
    expect(button.hitTestable(), findsOneWidget, reason: '$label is tappable');
  }
}

/// Closes the sheet showing, as system back does, and lets it go.
Future<void> closeSheet(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// "Add" is whole on screen and opens "Add to the map" while the message
/// still shows (S03-32 AC6).
Future<void> expectAddWorks(WidgetTester tester) async {
  final add = tester.getRect(addFab);
  final screen = Offset.zero & tester.view.physicalSize;
  expect(add.height, greaterThanOrEqualTo(48));
  expect(screen.contains(add.topLeft * tester.view.devicePixelRatio), isTrue);
  expect(addFab.hitTestable(), findsOneWidget);
  await tester.tap(addFab);
  await tester.pumpAndSettle();
  expect(find.byType(AddToMapSheet), findsOneWidget);
}

void main() {
  group('S04-32 AC1: the sheets\' messages show in the Map tab', () {
    for (final (phone, scale) in phones) {
      testWidgets('S04-32 AC1: "Entry saved" after "Log work here" shows in '
          "the Map tab's own messenger; once the sheet closes, \"Add\" and "
          "the map's buttons sit above it and \"Add\" can be tapped "
          '(${phoneLabel(phone, scale)})', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        final (map, property, practices) = await ranch();
        final feeder = await map.feeder(
          property.id,
          'Feeder 4',
          practiceKey: practices.first.practiceKey,
        );
        await map.pump(tester);
        await openMapTab(tester);
        await openFeature(tester, map, feeder.id);
        await tapSheetButton(tester, 'Log work here');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        // The sheet stays open; its message is the Map tab's, and the
        // app's own Scaffold shows none.
        expect(sheet, findsOneWidget);
        expect(mapTabSnack('Entry saved'), findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);
        // Its 4 seconds start when the map shows again.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(mapTabSnack('Entry saved'), findsOneWidget);

        await closeSheet(tester);
        expect(sheet, findsNothing);
        expect(mapTabSnack('Entry saved'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectAboveSnackBar(tester);
        await expectAddWorks(tester);
      });

      // Changed on 2026-12-05 by S04-34 AC7 (v0.4.0 observation 20): the
      // failed delete's message waited in the Map tab's messenger, under
      // the open sheet, until the sheet closed. It now shows over the open
      // sheet, where it can be read, and goes with the sheet; the map's
      // own messenger shows none, and "Add" works once the sheet closes.
      testWidgets('S04-32 AC1, S04-34 AC7: "The boundary couldn\'t be '
          'deleted." from the boundary sheet shows over the open sheet, not '
          "in the Map tab's messenger; once the sheet closes nothing is left "
          'and "Add" can be tapped (${phoneLabel(phone, scale)})', (
        tester,
      ) async {
        await useLargeText(tester, phone: phone, scale: scale);
        final map = await refusingHilltop(tester);
        await openBoundary(tester, map);
        await tapSheet(tester, BoundaryTexts.delete);
        // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
        // asks "No boundary from" or "Remove it from every year"; the old
        // "Delete" is "Remove it from every year", which removes every row.
        await tapBox(tester, removeFromEveryYear);

        expect(find.byType(BoundarySheet), findsOneWidget);
        expectOverSheet(
          tester,
          find.byType(BoundarySheet),
          BoundaryTexts.deleteFailed,
        );
        expect(mapTabSnackBar, findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);

        await closeSheet(tester);
        expect(find.byType(BoundarySheet), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
        await expectAddWorks(tester);
      });
    }

    // Changed on 2026-12-05 by S04-34 AC7 (v0.4.0 observation 20): the
    // failure showed in the Map tab's messenger, under the sheet that
    // stays open; it now shows over the sheet.
    testWidgets('S04-32 AC1, S04-34 AC7: the boundary sheet\'s "Use as total '
        'acres" that fails says so over the open sheet', (tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      final map = await refusingHilltop(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, BoundaryTexts.useAsTotalAcres);
      expect(find.byType(BoundarySheet), findsOneWidget);
      expectOverSheet(
        tester,
        find.byType(BoundarySheet),
        BoundaryTexts.useFailed,
      );
      expect(mapTabSnackBar, findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      await closeSheet(tester);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets("S04-32 AC1: a new boundary's acreage offer that fails says "
        "so in the Map tab's own messenger", (tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      final map = await refusingHilltop(tester, boundary: false);
      await startDrawing(tester, 'Property boundary');
      await tapMap(tester, map, rectangleTaps);
      await tapBar(tester, DrawingTexts.finish);
      await tapSheet(tester, BoundaryTexts.save);
      // "Hilltop Ranch's total acres is 250. …" with "Use 264.3".
      await tester.tap(dialogButton(BoundaryTexts.use(264.3)));
      await tester.pumpAndSettle();
      expect(mapTabSnack(BoundaryTexts.useFailed), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expectAboveSnackBar(tester);
    });
  });

  group('S04-32 AC2: the tool bars lift over a message', () {
    for (final (phone, scale) in phones) {
      for (final mode in DrawMode.values) {
        testWidgets('S04-32 AC2: ${mode.label}, with a message showing, at '
            '${phoneLabel(phone, scale)}: "Cancel" and '
            '"${mode == DrawMode.editing ? 'Save' : 'Finish'}" sit above it, '
            'whole and tappable; the map keeps its least height, its '
            'crosshair stays at its center, and it all moves back when the '
            'message goes', (tester) async {
          await useLargeText(tester, phone: phone, scale: scale);
          await pumpMap(tester, Mode.feature);
          await startDrawMode(tester, mode);
          final barFinder = find.byKey(ValueKey(mode.barKey));
          final done = mode == DrawMode.editing
              ? DrawingTexts.save
              : DrawingTexts.finish;
          final barBefore = tester.getRect(barFinder);
          final mapBefore = tester.getRect(find.byType(MapSurface));
          final buttonsBefore = [
            for (final label in [DrawingTexts.cancel, done])
              tester.getRect(toolBarButton(label)),
          ];

          // S03-9 AC3's longest message, chosen by length, through the Map
          // tab's messenger. (Changed on 2026-12-07 by S05-30, D05-16: it
          // was the timeout message, called the longest here, which is the
          // shortest of the three; the longest is "Location is off for …".)
          ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
              .showSnackBar(SnackBar(content: Text(longestLocationMessage)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(mapTabSnackBar, findsOneWidget);
          expectBarAboveSnackBar(tester, done);

          final snackBar = tester.getRect(mapTabSnackBar);
          final bar = tester.getRect(barFinder);
          final mapRect = tester.getRect(find.byType(MapSurface));
          expect(bar.bottom, lessThanOrEqualTo(snackBar.top));
          expect(bar.top, greaterThanOrEqualTo(mapRect.bottom));
          // The room comes out of the map down to D03-140's 240 dp, then
          // out of the bar's text down to 40% of what the message leaves,
          // then out of the map again, down to what the message and the
          // bar's buttons leave (changed on 2026-12-07 by S05-30, D47: the
          // bar's cap limits its text, never its buttons). The bar's
          // buttons' part is the bar less its scrolling text, as laid out.
          final left = snackBar.top - mapRect.top;
          final text = tester.getRect(
            find
                .descendant(of: barFinder, matching: find.byType(Scrollable))
                .first,
          );
          final buttonsPart = bar.height - text.height;
          expect(
            mapRect.height,
            greaterThanOrEqualTo(
              math.min(math.min(240, left * 0.6), left - buttonsPart) - 0.01,
            ),
            reason: '$mapRect, $left dp above the message, $bar',
          );
          if (mode.crosshair) {
            final cross = Rect.fromCenter(
              center: tester.getCenter(
                find.byKey(const ValueKey('map-crosshair')),
              ),
              width: MapCrosshair.size,
              height: MapCrosshair.size,
            );
            expect(cross.center, mapRect.center);
            // D03-140: the map's buttons stay clear of the crosshair; those
            // with no room step aside while the message shows (changed on
            // 2026-12-07 by S05-31, D47: this held only for a map 240 dp
            // tall or more).
            for (final tip in ['Zoom in', 'Zoom out', 'Go to my location']) {
              if (find.byTooltip(tip).evaluate().isEmpty) continue;
              expect(
                tester.getRect(find.byTooltip(tip)).overlaps(cross),
                isFalse,
                reason: tip,
              );
            }
          }

          ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
              .hideCurrentSnackBar();
          await tester.pumpAndSettle();
          expect(find.byType(SnackBar), findsNothing);
          expect(tester.getRect(barFinder), barBefore);
          expect(tester.getRect(find.byType(MapSurface)), mapBefore);
          expect([
            for (final label in [DrawingTexts.cancel, done])
              tester.getRect(toolBarButton(label)),
          ], buttonsBefore);
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final (phone, scale) in phones) {
      testWidgets('S04-32 AC2: "Food plot 1 added", then a new line drawn '
          'while it shows: "Cancel" and "Finish" sit above it and work '
          '(${phoneLabel(phone, scale)})', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        final map = await mapWithProperty(tester);
        await startDrawing(tester, 'Area');
        await tapMap(tester, map, rectangleTaps);
        await tapBar(tester, DrawingTexts.finish);
        await choose(tester, typeField, 'Food plot');
        await tester.tap(
          find.widgetWithText(FilledButton, FeatureFormTexts.save),
        );
        await tester.pumpAndSettle();
        expect(mapTabSnack('Food plot 1 added'), findsOneWidget);

        await startDrawing(tester, 'Line');
        await tapMap(tester, map, [gp(30.00, -98.00), gp(30.02, -98.00)]);
        expect(mapTabSnack('Food plot 1 added'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectBarAboveSnackBar(tester, DrawingTexts.finish);

        // "Cancel" asks first, as it does with points drawn (S03-11 AC4).
        await tester.tap(toolBarButton(DrawingTexts.cancel));
        await tester.pumpAndSettle();
        expect(find.text(DrawingTexts.discardTitle), findsOneWidget);
        await tester.tap(find.text(DrawingTexts.keepDrawing));
        await tester.pumpAndSettle();
        // "Finish" opens the form for the line.
        expect(mapTabSnack('Food plot 1 added'), findsOneWidget);
        expectBarAboveSnackBar(tester, DrawingTexts.finish);
        await tester.tap(toolBarButton(DrawingTexts.finish));
        await tester.pumpAndSettle();
        expect(find.byType(FeatureFormScreen), findsOneWidget);
      });

      testWidgets('S04-32 AC2: "Food plot 1 added", then "Edit shape" on it '
          'while it shows: "Cancel" and "Save" sit above it and work '
          '(${phoneLabel(phone, scale)})', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        final map = await mapWithProperty(tester);
        await startDrawing(tester, 'Area');
        await tapMap(tester, map, rectangleTaps);
        await tapBar(tester, DrawingTexts.finish);
        await choose(tester, typeField, 'Food plot');
        await tester.tap(
          find.widgetWithText(FilledButton, FeatureFormTexts.save),
        );
        await tester.pumpAndSettle();
        expect(mapTabSnack('Food plot 1 added'), findsOneWidget);

        final plot = map.surface.scene.areas
            .singleWhere((a) => a.featureId != null)
            .featureId!;
        await sheetButton(tester, map, plot, 'Edit shape');
        expect(editBar, findsOneWidget);
        expect(mapTabSnack('Food plot 1 added'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectBarAboveSnackBar(tester, DrawingTexts.save);

        // "Save" with nothing moved ends the edit.
        await tester.tap(toolBarButton(DrawingTexts.save));
        await tester.pumpAndSettle();
        expect(editBar, findsNothing);

        // And again, "Cancel" ends it.
        await sheetButton(tester, map, plot, 'Edit shape');
        expect(editBar, findsOneWidget);
        if (mapTabSnackBar.evaluate().isEmpty) {
          ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
              .showSnackBar(const SnackBar(content: Text('Food plot 1 added')));
          await tester.pumpAndSettle();
        }
        expectBarAboveSnackBar(tester, DrawingTexts.save);
        await tester.tap(toolBarButton(DrawingTexts.cancel));
        await tester.pumpAndSettle();
        expect(editBar, findsNothing);
      });
    }

    testWidgets('S04-32 AC2: the crosshair bar of "Point at the center of '
        'the map" keeps its place under a message (S03-32 AC6, unchanged)', (
      tester,
    ) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      await pumpMap(tester, Mode.placing);
      final before = tester.getRect(find.byType(CrosshairBar));
      ScaffoldMessenger.of(tester.element(find.byType(MapSurface)))
          .showSnackBar(const SnackBar(content: Text(locationTimeoutMessage)));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(CrosshairBar)), before);
    });
  });
}
