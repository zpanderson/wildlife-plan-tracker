// S04-5: the property picker on the Map tab (D25, design 4.3, finding A6).
// The shared title (AC1), choosing a property from the Map tab (AC2), the
// title off while a tool runs (AC3), every tool ending on a change of
// property by any route (AC4), the sheet's "Add property" (AC5), and a long
// name at 320 dp with 2.0x text (AC6). With the fake surface.
import 'dart:io';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/discard_helpers.dart'
    show answerToolQuestion, toolDiscardDialog, toolDiscardTitled;
import '../../support/feature_helpers.dart';
import '../../support/import_rules.dart';
import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'add_point_test.dart' show PointTestApp, addFab, answer;
import 'feature_sheet_test.dart' show openFeature, tapSheetButton;

/// Property B's placed map point.
final placedB = gp(30.6012, -98.4123);

/// The title in the app bar on screen (Home's or the Map tab's).
Finder get title => find.descendant(
  of: find.byType(AppBar),
  matching: find.byType(PropertyTitle),
);

bool titleEnabled(WidgetTester tester) =>
    tester.widget<PropertyTitle>(title).enabled;

Finder get switcherHeading => find.text('Switch property');

Finder sheetRow(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(ListTile));

Finder get drawingBar => find.byKey(const ValueKey('drawing-bar'));
Finder get editBar => find.byKey(const ValueKey('shape-edit-bar'));
Finder get crosshairBar => find.byKey(const ValueKey('crosshair-bar'));
Finder get crosshair => find.byKey(const ValueKey('map-crosshair'));

Future<String?> lastPropertyId(TestApp app) =>
    app.settings.getValue(SettingKeys.lastPropertyId);

/// Taps the title on screen and chooses [name] in "Switch property".
Future<void> chooseProperty(WidgetTester tester, String name) async {
  await tester.tap(title);
  await tester.pumpAndSettle();
  expect(switcherHeading, findsOneWidget);
  await tester.tap(sheetRow(name));
  await tester.pumpAndSettle();
  expect(switcherHeading, findsNothing);
}

Future<void> openHomeTab(WidgetTester tester) async {
  await tester.tap(navTab('Home'));
  await tester.pumpAndSettle();
}

/// Opens "Add to the map" and chooses [label].
Future<void> chooseAdd(WidgetTester tester, String label) async {
  await tester.tap(addFab);
  await tester.pumpAndSettle();
  final row = find.descendant(
    of: find.byType(AddToMapSheet),
    matching: find.text(label),
  );
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pump();
}

/// "Home Ranch" (A, current) with a boundary, a feeder point and a fence
/// line, and "Bar B" (B) with only a placed point.
Future<(FeatureTestApp, Property, Property, StoredMapFeature, StoredMapFeature)>
twoRanches() async {
  final f = FeatureTestApp();
  final a = await f.property('Home Ranch');
  await f.app.properties.setBoundary(a.id, rectangle);
  final feeder = await f.feeder(a.id, 'Feeder 4', at: gp(30.005, -97.995));
  final fence = await f.add(a.id, 'North fence', route);
  final b = await f.app.addProperty('Bar B');
  await f.app.properties.setMapPoint(b.id, placedB);
  return (f, a, b, feeder, fence);
}

/// The tools S04-5 AC4 ends, each started on the Map tab of property A.
enum Tool { move, crosshair, selection, drawing, shapeEdit }

Future<void> startTool(
  WidgetTester tester,
  FeatureTestApp f,
  Tool tool, {
  required StoredMapFeature feeder,
  required StoredMapFeature fence,
}) async {
  switch (tool) {
    case Tool.move:
      await openFeature(tester, f, feeder.id);
      await tapSheetButton(tester, FeatureSheetTexts.move);
      expect(crosshairBar, findsOneWidget);
      expect(
        f.surface.scene.points
            .singleWhere((p) => p.featureId == feeder.id)
            .draggable,
        isTrue,
      );
    case Tool.crosshair:
      await chooseAdd(tester, AddSheetTexts.pointAtCenter);
      await tester.pumpAndSettle();
      expect(crosshair, findsOneWidget);
    case Tool.selection:
      await openFeature(tester, f, feeder.id);
      expect(find.byType(FeatureSheet), findsOneWidget);
      expect(
        f.surface.scene.points
            .singleWhere((p) => p.featureId == feeder.id)
            .selected,
        isTrue,
      );
    case Tool.drawing:
      await chooseAdd(tester, AddSheetTexts.line);
      await tester.pumpAndSettle();
      f.surface.tap(gp(30.002, -97.998));
      await tester.pumpAndSettle();
      expect(drawingBar, findsOneWidget);
      expect(f.surface.scene.sketch, isNotNull);
    case Tool.shapeEdit:
      await openFeature(tester, f, fence.id);
      await tapSheetButton(tester, FeatureSheetTexts.editShape);
      expect(editBar, findsOneWidget);
  }
}

/// Nothing of a tool shows on the Map tab, and its title is enabled.
void expectNoTool(WidgetTester tester, FeatureTestApp f) {
  expect(crosshairBar, findsNothing);
  expect(crosshair, findsNothing);
  expect(drawingBar, findsNothing);
  expect(editBar, findsNothing);
  expect(find.byType(FeatureSheet), findsNothing);
  expect(find.byType(AddToMapSheet), findsNothing);
  final scene = f.surface.scene;
  expect(scene.points.where((p) => p.draggable || p.selected), isEmpty);
  expect(scene.lines.where((l) => l.selected), isEmpty);
  expect(scene.handles, isEmpty);
  expect(scene.sketch, isNull);
  expect(titleEnabled(tester), isTrue);
}

void main() {
  group('S04-5 AC1: one title widget in core/widgets/', () {
    test('S04-5 AC1: PropertyTitle is in core/widgets/; Home and the Map tab '
        'use it, and Home keeps no copy of its own', () {
      final widget = File('lib/core/widgets/property_title.dart')
          .readAsStringSync();
      expect(widget, contains('class PropertyTitle extends StatelessWidget'));
      expect(widget, contains('showPropertySwitcher(context)'));
      final home = File('lib/features/home/home_screen.dart')
          .readAsStringSync();
      final map = File('lib/features/map/map_screen.dart').readAsStringSync();
      for (final source in [home, map]) {
        expect(
          source,
          contains("import '../../core/widgets/property_title.dart';"),
        );
        expect(source, contains('PropertyTitle('));
      }
      expect(home, isNot(contains('class _PropertyTitle')));
      expect(home, isNot(contains('showPropertySwitcher(')));
    });

    test('S04-5 AC1: features/map/ imports nothing from features/home/ or '
        'any other feature (D10)', () {
      final sources = libSources('features/map');
      expect(sources, isNotEmpty);
      final violations = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...featureImportViolations(path, source),
      ];
      expect(violations, isEmpty);
      for (final source in sources.values) {
        expect(source, isNot(contains('features/home/')));
        expect(source, isNot(contains('home/home_')));
      }
    });

    testWidgets("S04-5 AC1: Home's title is as before: the name and the "
        'arrow, 48 dp high, and it opens "Switch property"', (tester) async {
      final (f, _, b, _, _) = await twoRanches();
      await f.pump(tester);
      expect(
        find.descendant(of: title, matching: find.text('Home Ranch')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: title,
          matching: find.byIcon(Icons.arrow_drop_down),
        ),
        findsOneWidget,
      );
      expect(titleEnabled(tester), isTrue);
      expect(tester.getSize(title).height, greaterThanOrEqualTo(48));
      await chooseProperty(tester, 'Bar B');
      expect(appBarText('Bar B'), findsOneWidget);
      expect(await lastPropertyId(f.app), b.id);
    });
  });

  group('S04-5 AC2: choosing a property on the Map tab', () {
    testWidgets('S04-5 AC2: the title opens "Switch property"; choosing B '
        'makes B current, Home shows B, and the camera goes where mapStart '
        'says for B', (tester) async {
      final (f, a, b, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      expect(f.surface.camera!.moves.last, FitToBounds(boundsOf(rectangle)));

      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(switcherHeading, findsOneWidget);
      expect(
        find.descendant(
          of: sheetRow('Home Ranch'),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      await tester.tap(sheetRow('Bar B'));
      await tester.pumpAndSettle();

      expect(switcherHeading, findsNothing);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(await lastPropertyId(f.app), b.id);
      // mapStart for B, which has only a placed point: there, at
      // propertyZoom (S04-4 AC1).
      expect(f.surface.camera!.moves.last, CenterOn(placedB, propertyZoom));
      // A's features are gone from the map.
      expect(f.surface.scene.points, isEmpty);
      expect(f.surface.scene.lines, isEmpty);

      await openHomeTab(tester);
      expect(appBarText('Bar B'), findsOneWidget);

      // And back to A from the Map tab: its boundary again.
      await openMapTab(tester);
      await chooseProperty(tester, 'Home Ranch');
      expect(await lastPropertyId(f.app), a.id);
      expect(f.surface.camera!.moves.last, FitToBounds(boundsOf(rectangle)));
      await openHomeTab(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
    });
  });

  group('S04-5 AC3: the title is off while a tool runs', () {
    for (final tool in [
      Tool.drawing,
      Tool.shapeEdit,
      Tool.move,
      Tool.crosshair,
    ]) {
      testWidgets('S04-5 AC3: ${tool.name}: the title is disabled and opens '
          'no sheet, as the legend button; once the tool ends it is back on', (
        tester,
      ) async {
        final (f, _, _, feeder, fence) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);
        expect(titleEnabled(tester), isTrue);

        await startTool(tester, f, tool, feeder: feeder, fence: fence);
        expect(titleEnabled(tester), isFalse);
        expect(
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.legend_toggle),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester.getSemantics(title),
          isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
        );
        await tester.tap(title, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(switcherHeading, findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);

        // The tool's own "Cancel".
        final bar = switch (tool) {
          Tool.drawing => drawingBar,
          Tool.shapeEdit => editBar,
          _ => crosshairBar,
        };
        await tester.tap(
          find.descendant(of: bar, matching: find.text(CrosshairTexts.cancel)),
        );
        await tester.pumpAndSettle();
        // A drawing with a point asks first.
        final discard = find.widgetWithText(TextButton, DrawingTexts.discard);
        if (discard.evaluate().isNotEmpty) {
          await tester.tap(discard);
          await tester.pumpAndSettle();
        }
        expect(bar, findsNothing);
        expect(titleEnabled(tester), isTrue);
        expect(
          tester.getSemantics(title),
          isSemantics(isButton: true, isEnabled: true),
        );
      });
    }
  });

  group('S04-5 AC4: a change of property ends every tool', () {
    for (final tool in Tool.values) {
      for (final link in [false, true]) {
        final how = link
            ? 'a link (/home?propertyId=B)'
            : 'Home\'s "Switch property"';
        testWidgets('S04-5 AC4: ${tool.name} on A, then B made current from '
            '$how: back on the Map tab, B shows with no tool; back on A, no '
            'tool either, and nothing was saved to A', (tester) async {
          final (f, _, b, feeder, fence) = await twoRanches();
          final feederBefore = (await f.row(feeder.id)).geometry;
          final fenceBefore = (await f.row(fence.id)).geometry;
          await f.pump(tester);
          await openMapTab(tester);
          await startTool(tester, f, tool, feeder: feeder, fence: fence);
          if (tool == Tool.move) {
            // Dragged, not yet let go.
            f.surface.dragMarker(feeder.id, gp(30.007, -97.993));
            await tester.pump();
          }
          if (tool == Tool.shapeEdit) {
            f.surface.dragVertex(fence.id, 0, [gp(30.001, -98.001)]);
            await tester.pump();
          }

          if (link) {
            await goTo(tester, '/home?propertyId=${b.id}');
          } else {
            await openHomeTab(tester);
            await tester.tap(title);
            await tester.pumpAndSettle();
            await tester.tap(sheetRow('Bar B'));
            await tester.pumpAndSettle();
          }
          // Changed on 2026-12-06 by S05-20 (D43, which amends D25's "a
          // change of property ends any tool in progress" to "…after
          // asking, when the tool holds unsaved work"): a drawing with a
          // point, a dragged "Move" and a changed shape edit ask S05-20's
          // question first, and "Discard" goes on as before. Was: every
          // tool ended with no question.
          final asks = {Tool.drawing, Tool.move, Tool.shapeEdit}.contains(tool);
          expect(toolDiscardDialog, asks ? findsOneWidget : findsNothing);
          if (asks) await answerToolQuestion(tester, discard: true);
          expect(switcherHeading, findsNothing);
          expect(appBarText('Bar B'), findsOneWidget);
          expect(await lastPropertyId(f.app), b.id);

          await openMapTab(tester);
          expect(appBarText('Bar B'), findsOneWidget);
          expectNoTool(tester, f);
          expect(f.surface.scene.points, isEmpty);
          expect(tester.takeException(), isNull);

          // Back to A: nothing is still running there either.
          await chooseProperty(tester, 'Home Ranch');
          expect(appBarText('Home Ranch'), findsOneWidget);
          expectNoTool(tester, f);
          expect(f.surface.scene.points, hasLength(1));
          expect((await f.row(feeder.id)).geometry, feederBefore);
          expect((await f.row(fence.id)).geometry, fenceBefore);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('S04-5 AC4: "Move Feeder 4 here?" still open when B becomes '
        'current by a link: its "Move" saves nothing to A\'s feeder', (
      tester,
    ) async {
      final (f, _, b, feeder, fence) = await twoRanches();
      final before = (await f.row(feeder.id)).geometry;
      await f.pump(tester);
      await openMapTab(tester);
      await startTool(tester, f, Tool.move, feeder: feeder, fence: fence);
      f.surface.dragMarker(feeder.id, gp(30.007, -97.993));
      await tester.pump();
      f.surface.endMarkerDrag(feeder.id);
      await tester.pumpAndSettle();
      final dialog = find.byType(MovePointDialog);
      expect(dialog, findsOneWidget);

      await goTo(tester, '/home?propertyId=${b.id}');
      // Changed on 2026-12-06 by S05-20 (D43): the moved point is unsaved
      // work, so S05-20's question asks first, over the box; "Discard"
      // goes on as before. Was: no question.
      expect(
        toolDiscardTitled('Discard the move of Feeder 4 on Home Ranch?'),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: true);
      // The dialog is the app's (root navigator), so it is still up; its
      // "Move" now closes it and saves nothing.
      expect(dialog, findsOneWidget);
      await tester.tap(
        find.descendant(of: dialog, matching: find.text(MoveTexts.move)),
      );
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect((await f.row(feeder.id)).geometry, before);
      expect(appBarText('Bar B'), findsOneWidget);
      await openMapTab(tester);
      expectNoTool(tester, f);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-5 AC4: "Point at my location" waiting for a fix when B '
        'becomes current: the fix that comes opens no form', (tester) async {
      final map = PointTestApp();
      final a = await map.property('Home Ranch');
      await map.app.properties.setBoundary(a.id, rectangle);
      final b = await map.app.addProperty('Bar B');
      await map.pump(tester);
      await openMapTab(tester);
      await chooseAdd(tester, AddSheetTexts.pointAtMyLocation);
      await tester.pump(const Duration(milliseconds: 400));
      expect(map.location.calls, 1);

      await goTo(tester, '/home?propertyId=${b.id}');
      expect(appBarText('Bar B'), findsOneWidget);
      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 30.005,
          longitude: -97.995,
          accuracyMeters: 5,
        ),
      );
      expect(find.byType(FeatureFormScreen), findsNothing);
      await openMapTab(tester);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(await map.stored(), isEmpty);
    });
  });

  group('S04-5 AC5: the sheet from the Map tab', () {
    testWidgets('S04-5 AC5: "Add property" opens the property form', (
      tester,
    ) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await tester.tap(title);
      await tester.pumpAndSettle();
      await tester.tap(sheetRow('Add property'));
      await tester.pumpAndSettle();
      expect(switcherHeading, findsNothing);
      expect(appBarText('Add property'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Name'), findsOneWidget);
    });

    testWidgets('S04-5 AC5: with one property, the sheet shows it, checked, '
        'and "Add property"', (tester) async {
      final f = FeatureTestApp();
      await f.property('Home Ranch');
      await f.pump(tester);
      await openMapTab(tester);
      await tester.tap(title);
      await tester.pumpAndSettle();
      final rows = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(ListTile),
      );
      expect(rows, findsNWidgets(2));
      expect(
        find.descendant(
          of: sheetRow('Home Ranch'),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      expect(sheetRow('Add property'), findsOneWidget);
    });
  });

  group('S04-5 AC6: a long name at 320 dp with 2.0x text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S04-5 AC6: a 60-character name (${brightness.name}): the '
          'title ends in an ellipsis with no overflow, its target is at '
          'least 48 dp, and the app bar passes the guidelines', (tester) async {
        final fonts = materialFonts();
        if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
        await tester.runAsync(() => loadRoboto(fonts));
        tester.view.physicalSize = const Size(320, 640) * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        const name =
            'The Long Creek Ranch and Wildlife Area of Llano County, TX 1';
        expect(name.length, 60);
        final f = FeatureTestApp();
        final a = await f.property(name);
        await f.app.properties.setBoundary(a.id, rectangle);
        await f.pump(tester);
        await openMapTab(tester);
        expect(tester.takeException(), isNull);

        final text = find.descendant(of: title, matching: find.text(name));
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.overflow, TextOverflow.ellipsis);
        expect(paragraph.didExceedMaxLines, isTrue);
        final rect = tester.getRect(title);
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.left, greaterThanOrEqualTo(0));
        // Clear of the app bar's buttons.
        final filters = tester.getRect(
          find.widgetWithIcon(IconButton, Icons.filter_list),
        );
        expect(rect.right, lessThanOrEqualTo(filters.left));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // It still opens the sheet.
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(switcherHeading, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
