// QA, Sprint 4 round 3: S04-5 edge cases the criteria imply, with the fake
// surface.
//
// - AC2: choosing the property that is already current changes nothing;
// - AC4: a selection ended by the Map tab's own picker, and switching
//   back and forth;
// - AC4 (the developer's decision): "Discard this drawing?" left open over
//   Home by a link switch saves and draws nothing, whichever button;
// - AC3, AC6: the disabled title keeps readable text (contrast) in both
//   themes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/feature_helpers.dart';
import '../../support/test_app.dart' show appBarText;
import 'feature_sheet_test.dart' show openFeature;
import 'property_picker_test.dart';

void main() {
  testWidgets('QA S04-5 AC2: choosing the property that is already current '
      'in the Map tab\'s sheet closes it and changes nothing: no camera '
      'move, the same scene', (tester) async {
    final (f, a, _, _, _) = await twoRanches();
    await f.pump(tester);
    await openMapTab(tester);
    final moves = f.surface.camera!.moves.length;
    final points = f.surface.scene.points.length;

    await chooseProperty(tester, 'Home Ranch');
    expect(await lastPropertyId(f.app), a.id);
    expect(f.surface.camera!.moves, hasLength(moves));
    expect(f.surface.scene.points, hasLength(points));
    expect(titleEnabled(tester), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA S04-5 AC2, AC4: a feature selected on A, its sheet closed, '
      'then B chosen from the Map tab\'s own title: B shows with nothing '
      'selected; A chosen again shows A with nothing selected and the '
      'camera fitted to its boundary again', (tester) async {
    final (f, _, _, feeder, _) = await twoRanches();
    await f.pump(tester);
    await openMapTab(tester);
    await openFeature(tester, f, feeder.id);
    expect(find.byType(FeatureSheet), findsOneWidget);
    // Close the sheet with system back: the title is in reach again.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FeatureSheet), findsNothing);
    expect(titleEnabled(tester), isTrue);

    await chooseProperty(tester, 'Bar B');
    expect(appBarText('Bar B'), findsOneWidget);
    expect(f.surface.camera!.moves.last, CenterOn(placedB, propertyZoom));
    expectNoTool(tester, f);

    await chooseProperty(tester, 'Home Ranch');
    expect(appBarText('Home Ranch'), findsOneWidget);
    expect(f.surface.camera!.moves.last, FitToBounds(boundsOf(rectangle)));
    expectNoTool(tester, f);
    expect(tester.takeException(), isNull);
  });

  // Changed on 2026-12-06 by S05-20 (D43; D04-12's sharing): the link's
  // change of property now asks the drawing first, and "Discard this
  // drawing?", already showing, answers for it. "Discard" goes on as
  // before; "Keep drawing" now keeps Home Ranch and the drawing, and Home
  // shows Home Ranch. Was "QA S04-5 AC4: "Discard this drawing?" still open
  // when B becomes current by a link: "$button" closes it over Home, saves
  // nothing, and the Map tab shows B with no drawing", for both buttons.
  for (final button in [DrawingTexts.discard, DrawingTexts.keepDrawing]) {
    final discard = button == DrawingTexts.discard;
    testWidgets('QA S04-5 AC4, S05-20: "Discard this drawing?" still open '
        'when B is chosen by a link answers for it: "$button" closes it over '
        'Home and saves nothing; ${discard ? 'B shows with no drawing' : 'A '
                  'stays, with the drawing'}', (tester) async {
      final (f, a, b, feeder, fence) = await twoRanches();
      final before = await f.db.select(f.db.mapFeatures).get();
      await f.pump(tester);
      await openMapTab(tester);
      await startTool(tester, f, Tool.drawing, feeder: feeder, fence: fence);
      await tester.tap(
        find.descendant(of: drawingBar, matching: find.text('Cancel')),
      );
      await tester.pumpAndSettle();
      final dialog = find.widgetWithText(
        AlertDialog,
        DrawingTexts.discardTitle,
      );
      expect(dialog, findsOneWidget);

      await goTo(tester, '/home?propertyId=${b.id}');
      expect(dialog, findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'shared');
      await tester.tap(
        find.descendant(of: dialog, matching: find.text(button)),
      );
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(appBarText(discard ? 'Bar B' : 'Home Ranch'), findsOneWidget);
      expect(await lastPropertyId(f.app), discard ? b.id : a.id);
      await openMapTab(tester);
      if (discard) {
        expectNoTool(tester, f);
      } else {
        expect(drawingBar, findsOneWidget);
        expect(f.surface.scene.sketch!.points, hasLength(1));
      }
      expect(await f.db.select(f.db.mapFeatures).get(), before);
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('QA S04-5 AC3: while "Move" runs (${brightness.name}), the '
        'disabled title keeps the name readable: it passes '
        'textContrastGuideline and still shows the whole short name', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();
      final (f, _, _, feeder, fence) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await startTool(tester, f, Tool.move, feeder: feeder, fence: fence);
      expect(titleEnabled(tester), isFalse);
      expect(
        find.descendant(of: title, matching: find.text('Home Ranch')),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      // Cancel the move: nothing was saved, the title is back on.
      await tester.tap(
        find.descendant(
          of: crosshairBar,
          matching: find.text(MoveTexts.cancel),
        ),
      );
      await tester.pumpAndSettle();
      expect(titleEnabled(tester), isTrue);
      semantics.dispose();
    });
  }
}
