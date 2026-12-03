// QA S04-7 AC2 to AC4, AC6: the feature form's Activity list for an edited
// feature with "No activity", an edited feature outside the plan after
// "Show all activities", whether the marking can be read (D04-2), and the
// longest marked label at 320 dp and 2.0x.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'add_point_test.dart'
    show PointTestApp, activityField, menuLabels, p, save, selectedText;
import 'feature_activity_list_test.dart'
    show editFeature, marked, showAllButton, tapShowAll, threeActivityPlan;

void main() {
  testWidgets('QA S04-7 AC2: an edited feature with "No activity" on a '
      'three-activity plan: the three, then "No activity", the button, and '
      'nothing marked', (tester) async {
    final map = PointTestApp();
    final propertyId = await threeActivityPlan(map);
    final feature = await map.addPoint(
      propertyId,
      'Corner post',
      p(30.75, -98.68),
      type: MapFeatureType.otherPoint,
      activity: null,
    );
    await editFeature(tester, map, feature.id);

    expect(selectedText(tester, activityField()), 'No activity');
    expect(await menuLabels(tester, activityField()), [
      'Habitat control',
      'Supplemental food',
      'Census counts',
      'No activity',
    ]);
    expect(showAllButton, findsOneWidget);
    expect(find.textContaining("(not in this year's plan)"), findsNothing);
  });

  testWidgets('QA S04-7 AC2, AC4: an edited feature outside the plan, after '
      '"Show all activities": the plan\'s and the marked one in the '
      "activities' order, then the others, then \"No activity\"; Save keeps "
      'it', (tester) async {
    final map = PointTestApp();
    final propertyId = await threeActivityPlan(map);
    final feature = await map.addPoint(
      propertyId,
      'Hog trap 1',
      p(30.75, -98.68),
      type: MapFeatureType.otherPoint,
      activity: Activity.predatorControl,
    );
    await editFeature(tester, map, feature.id);
    await tapShowAll(tester);

    expect(showAllButton, findsNothing);
    expect(await menuLabels(tester, activityField()), [
      'Habitat control',
      marked(Activity.predatorControl),
      'Supplemental food',
      'Census counts',
      'Erosion control',
      'Supplemental water',
      'Supplemental shelter',
      'No activity',
    ]);
    expect(
      selectedText(tester, activityField()),
      marked(Activity.predatorControl),
    );
    await save(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect((await map.stored()).single.activity, Activity.predatorControl);
  });

  // D04-2: the marking is cut off by the field's ellipsis on phones up to
  // 411 dp wide at 1.0x text, and wholly hidden at 2.0x.
  for (final (width, scale) in [(360.0, 1.0), (411.0, 1.3), (320.0, 2.0)]) {
    testWidgets(
      "QA S04-7 AC4 D04-2: the marking \"(not in this year's plan)\" is read "
      'in full under or in the Activity field at $width dp and ${scale}x '
      'text',
      (tester) async {
        final fonts = materialFonts();
        if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
        await tester.runAsync(() => loadRoboto(fonts));
        tester.view.physicalSize = Size(width, 800) * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        final map = PointTestApp();
        final propertyId = await threeActivityPlan(map);
        final feature = await map.addPoint(
          propertyId,
          'Brush pile',
          p(30.75, -98.68),
          type: MapFeatureType.otherPoint,
          activity: Activity.supplementalShelter,
        );
        await editFeature(tester, map, feature.id);

        final shown = tester
            .renderObjectList<RenderParagraph>(
              find.descendant(
                of: activityField(),
                matching: find.textContaining("not in this year's plan"),
              ),
            )
            .where((paragraph) => !paragraph.didExceedMaxLines);
        expect(shown, isNotEmpty);
      },
      skip: true, // D04-2
    );
  }

  testWidgets('QA S04-7 AC4: today, the marked label in the field is cut off '
      'at 360 dp and 1.0x text (D04-2)', (tester) async {
    // Pins the behavior D04-2 reports; delete when D04-2 is fixed.
    final fonts = materialFonts();
    if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
    await tester.runAsync(() => loadRoboto(fonts));
    tester.view.physicalSize = const Size(360, 800) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final map = PointTestApp();
    final propertyId = await threeActivityPlan(map);
    final feature = await map.addPoint(
      propertyId,
      'Brush pile',
      p(30.75, -98.68),
      type: MapFeatureType.otherPoint,
      activity: Activity.supplementalShelter,
    );
    await editFeature(tester, map, feature.id);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: activityField(),
        matching: find.text(marked(Activity.supplementalShelter)),
      ),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
  });

  for (final brightness in Brightness.values) {
    testWidgets('QA S04-7 AC6: the longest marked label, "Supplemental '
        "shelter (not in this year's plan)\", at 320 dp and 2.0x text "
        '(${brightness.name}): no overflow, the menu opens, guidelines '
        'pass', (tester) async {
      final semantics = tester.ensureSemantics();
      final fonts = materialFonts();
      if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
      await tester.runAsync(() => loadRoboto(fonts));
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      final map = PointTestApp();
      final propertyId = await threeActivityPlan(map);
      final feature = await map.addPoint(
        propertyId,
        'A very long feature name that goes on and on beside the creek '
        'crossing',
        p(30.75, -98.68),
        type: MapFeatureType.otherPoint,
        activity: Activity.supplementalShelter,
      );
      await editFeature(tester, map, feature.id);
      expect(tester.takeException(), isNull);
      expect(
        selectedText(tester, activityField()),
        marked(Activity.supplementalShelter),
      );

      await tester.ensureVisible(activityField());
      await tester.pumpAndSettle();
      await tester.tap(activityField());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(marked(Activity.supplementalShelter)).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(showAllButton);
      await tester.pumpAndSettle();
      expect(tester.getRect(showAllButton).right, lessThanOrEqualTo(320));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tapShowAll(tester);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
