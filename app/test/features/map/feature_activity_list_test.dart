// S04-7 AC2 to AC6: the feature form's Activity list (O26, design 4.4):
// the plan's activities first, then "No activity", with the others behind
// "Show all activities"; an activity outside the plan that is the form's
// value is listed and marked, never blocked.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'add_point_test.dart'
    show
        PointTestApp,
        activityField,
        choose,
        menuLabels,
        openMap,
        p,
        practiceField,
        save,
        selectedText,
        typeField;

Finder get showAllButton =>
    find.widgetWithText(TextButton, FeatureFormTexts.showAllActivities);

String marked(Activity activity) =>
    "${activity.label} (not in this year's plan)";

/// A property with a plan covering Habitat control, Supplemental food and
/// Census counts this year.
Future<String> threeActivityPlan(PointTestApp map) async {
  final property = await map.property('Rocking R');
  await map.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [
      practiceFields('Brush management', Activity.habitatControl),
      practiceFields('Feeders', Activity.supplementalFood),
      practiceFields('Deer survey', Activity.census),
      practiceFields('Prescribed burning', Activity.habitatControl),
    ],
  );
  return property.id;
}

/// Opens the new point form by long-pressing the map.
Future<void> newPoint(WidgetTester tester, PointTestApp map) async {
  await map.pump(tester);
  await openMap(tester);
  map.surface.longPress(p(30.76, -98.69));
  await tester.pumpAndSettle();
  expect(find.byType(FeatureFormScreen), findsOneWidget);
}

/// Opens the stored feature [featureId]'s form over the map.
Future<void> editFeature(
  WidgetTester tester,
  PointTestApp map,
  String featureId,
) async {
  await map.pump(tester);
  await openMap(tester);
  Navigator.of(tester.element(find.byType(MapScreen))).push(
    MaterialPageRoute<String>(
      builder: (_) => FeatureFormScreen.edit(featureId: featureId),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapShowAll(WidgetTester tester) async {
  await tester.ensureVisible(showAllButton);
  await tester.pumpAndSettle();
  await tester.tap(showAllButton);
  await tester.pumpAndSettle();
}

void main() {
  group('S04-7 AC2: a plan covering three activities', () {
    testWidgets('S04-7 AC2: the list shows those three, then "No activity", '
        'with a 48 dp "Show all activities" under the field', (tester) async {
      final map = PointTestApp();
      await threeActivityPlan(map);
      await newPoint(tester, map);

      expect(await menuLabels(tester, activityField()), [
        'Habitat control',
        'Supplemental food',
        'Census counts',
        'No activity',
      ]);
      expect(showAllButton, findsOneWidget);
      expect(tester.getSize(showAllButton).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(showAllButton).width, greaterThanOrEqualTo(48));
      // Under the field.
      expect(
        tester.getTopLeft(showAllButton).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(activityField()).dy),
      );
      expect(
        tester.getTopLeft(showAllButton).dy,
        lessThan(tester.getTopLeft(practiceField()).dy),
      );
    });

    testWidgets('S04-7 AC2: "Show all activities" adds the other four after '
        "the plan's, in the activities' order, for the rest of the form, and "
        'goes', (tester) async {
      final map = PointTestApp();
      await threeActivityPlan(map);
      await newPoint(tester, map);

      await tapShowAll(tester);
      expect(showAllButton, findsNothing);
      const expanded = [
        'Habitat control',
        'Supplemental food',
        'Census counts',
        'Erosion control',
        'Predator control',
        'Supplemental water',
        'Supplemental shelter',
        'No activity',
      ];
      expect(await menuLabels(tester, activityField()), expanded);

      // The rest of the form: a type that presets an activity, a planned
      // activity, and "No activity" keep every activity offered.
      await choose(tester, typeField, 'Game camera');
      expect(selectedText(tester, activityField()), 'Census counts');
      expect(await menuLabels(tester, activityField()), expanded);
      await choose(tester, activityField(), 'Habitat control');
      expect(await menuLabels(tester, activityField()), expanded);
      await choose(tester, activityField(), 'No activity');
      expect(await menuLabels(tester, activityField()), expanded);
      expect(showAllButton, findsNothing);
    });
  });

  group('S04-7 AC3: no button without a plan, or with all seven', () {
    testWidgets('S04-7 AC3: no plan in effect: all seven and "No activity", '
        'and no button', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await newPoint(tester, map);
      expect(await menuLabels(tester, activityField()), [
        for (final a in Activity.values) a.label,
        'No activity',
      ]);
      expect(showAllButton, findsNothing);
    });

    testWidgets('S04-7 AC3: a plan with no practice this year: all seven '
        'and "No activity", and no button', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [
          practiceFields(
            'Brush management',
            Activity.habitatControl,
            years: [2025],
          ),
        ],
      );
      await newPoint(tester, map);
      expect(await menuLabels(tester, activityField()), [
        for (final a in Activity.values) a.label,
        'No activity',
      ]);
      expect(showAllButton, findsNothing);
      // Nothing is marked: there is no plan to be outside of.
      await choose(tester, typeField, 'Feeder');
      expect(selectedText(tester, activityField()), 'Supplemental food');
    });

    testWidgets('S04-7 AC3: a plan covering all seven shows them and "No '
        'activity", and no button', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [
          for (final a in Activity.values.reversed)
            practiceFields('Practice for ${a.label}', a),
        ],
      );
      await newPoint(tester, map);
      expect(await menuLabels(tester, activityField()), [
        for (final a in Activity.values) a.label,
        'No activity',
      ]);
      expect(showAllButton, findsNothing);
    });
  });

  group('S04-7 AC4: an activity outside the plan is listed and marked, '
      'never blocked', () {
    testWidgets("S04-7 AC4: an edited feature's stored activity outside this "
        "year's plan is listed, selected and marked, and Save keeps it with "
        'no warning dialog', (tester) async {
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

      expect(
        selectedText(tester, activityField()),
        marked(Activity.predatorControl),
      );
      expect(await menuLabels(tester, activityField()), [
        'Habitat control',
        marked(Activity.predatorControl),
        'Supplemental food',
        'Census counts',
        'No activity',
      ]);
      expect(find.text(marked(Activity.predatorControl)), findsOneWidget);
      // Still offered: the three others.
      expect(showAllButton, findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Notes'),
        'By the creek',
      );
      await save(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(FeatureFormScreen), findsNothing);
      final stored = (await map.stored()).single;
      expect(stored.activity, Activity.predatorControl);
      expect(stored.notes, 'By the creek');
    });

    testWidgets('S04-7 AC4: a Feeder on a plan with no supplemental food '
        'presets it, listed, selected and marked, and Save stores it with no '
        'warning dialog', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [
          practiceFields('Brush management', Activity.habitatControl),
          practiceFields('Deer survey', Activity.census),
        ],
      );
      await newPoint(tester, map);
      await choose(tester, typeField, 'Feeder');

      expect(
        selectedText(tester, activityField()),
        "Supplemental food (not in this year's plan)",
      );
      expect(await menuLabels(tester, activityField()), [
        'Habitat control',
        "Supplemental food (not in this year's plan)",
        'Census counts',
        'No activity',
      ]);
      // Wording only: no error text under the field.
      final decorator = tester.widget<InputDecorator>(
        find.descendant(
          of: activityField(),
          matching: find.byType(InputDecorator),
        ),
      );
      expect(decorator.decoration.errorText, isNull);
      expect(decorator.decoration.error, isNull);

      await save(tester);
      expect(find.byType(AlertDialog), findsNothing);
      final stored = (await map.stored()).single;
      expect(stored.type, 'feeder');
      expect(stored.activity, Activity.supplementalFood);
    });

    testWidgets('S04-7 AC4: choosing a planned activity instead leaves the '
        'outside one behind "Show all activities"', (tester) async {
      final map = PointTestApp();
      await threeActivityPlan(map);
      await newPoint(tester, map);
      await choose(tester, typeField, 'Water source');
      expect(
        selectedText(tester, activityField()),
        marked(Activity.supplementalWater),
      );
      await choose(tester, activityField(), 'Census counts');
      expect(await menuLabels(tester, activityField()), [
        'Habitat control',
        'Supplemental food',
        'Census counts',
        'No activity',
      ]);
    });
  });

  group('S04-7 AC5: the Practice list follows the chosen activity', () {
    testWidgets('S04-7 AC5: a planned activity offers its practices; one '
        'added by "Show all activities" offers its own (none in this plan) '
        'and is marked once chosen', (tester) async {
      final map = PointTestApp();
      await threeActivityPlan(map);
      await newPoint(tester, map);

      await choose(tester, activityField(), 'Habitat control');
      expect(await menuLabels(tester, practiceField()), [
        'None',
        'Brush management',
        'Prescribed burning',
      ]);
      await choose(tester, practiceField(), 'Prescribed burning');

      await tapShowAll(tester);
      await choose(tester, activityField(), 'Supplemental water');
      expect(
        selectedText(tester, activityField()),
        marked(Activity.supplementalWater),
      );
      // S03-9 AC5: the practice under the old activity is cleared, and the
      // new one has none in this year's plan.
      expect(await menuLabels(tester, practiceField()), ['None']);
      expect(selectedText(tester, practiceField()), 'None');

      await choose(tester, activityField(), 'Supplemental food');
      expect(await menuLabels(tester, practiceField()), ['None', 'Feeders']);
      await choose(tester, practiceField(), 'Feeders');
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      final stored = (await map.stored()).single;
      expect(stored.activity, Activity.supplementalFood);
      expect(stored.practiceKey, isNotNull);
    });
  });

  group('S04-7 AC4 (D04-2): the marking is read in full', () {
    for (final brightness in Brightness.values) {
      testWidgets('S04-7 AC4 D04-2: at 320 dp and 2.0x text '
          '(${brightness.name}), "Supplemental shelter (not in this year\'s '
          'plan)" wraps, whole and on screen, in the closed field and in the '
          'open menu, with no ellipsis', (tester) async {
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
          'Brush pile',
          p(30.75, -98.68),
          type: MapFeatureType.otherPoint,
          activity: Activity.supplementalShelter,
        );
        await editFeature(tester, map, feature.id);
        const label = "Supplemental shelter (not in this year's plan)";
        expect(marked(Activity.supplementalShelter), label);

        /// Checks the paragraph [finder] finds is the whole label, wrapped
        /// with nothing cut off, and inside the 320 x 568 screen.
        void expectWhole(Finder finder) {
          final paragraph = tester.renderObject<RenderParagraph>(finder);
          expect(paragraph.text.toPlainText(), label);
          expect(paragraph.overflow, isNot(TextOverflow.ellipsis));
          expect(paragraph.maxLines, isNull);
          expect(paragraph.didExceedMaxLines, isFalse);
          // Wider than its box on one line, so it wraps onto more lines
          // rather than running off the edge.
          final oneLineWidth = paragraph.getMaxIntrinsicWidth(double.infinity);
          final oneLineHeight = paragraph.getMinIntrinsicHeight(
            double.infinity,
          );
          expect(oneLineWidth, greaterThan(paragraph.size.width));
          expect(paragraph.size.height, greaterThan(oneLineHeight * 1.5));
          final rect = tester.getRect(finder);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(320));
          expect(rect.top, greaterThanOrEqualTo(0));
          expect(rect.bottom, lessThanOrEqualTo(568));
        }

        // The closed field: the whole label shows, and the field holds it.
        await tester.ensureVisible(activityField());
        await tester.pumpAndSettle();
        final inField = find.descendant(
          of: activityField(),
          matching: find.text(label),
        );
        expect(inField, findsOneWidget);
        expectWhole(inField);
        final field = tester.getRect(
          find.descendant(
            of: activityField(),
            matching: find.byType(InputDecorator),
          ),
        );
        final text = tester.getRect(inField);
        expect(text.top, greaterThanOrEqualTo(field.top));
        expect(text.bottom, lessThanOrEqualTo(field.bottom));
        expect(tester.takeException(), isNull);

        // The open menu: its item for the label is whole too.
        await tester.tap(activityField());
        await tester.pumpAndSettle();
        final inMenu = find.text(label).last;
        expect(find.text(label), findsNWidgets(2));
        expectWhole(inMenu);
        expect(tester.takeException(), isNull);
        await tester.tap(inMenu);
        await tester.pumpAndSettle();
        expect(selectedText(tester, activityField()), label);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('S04-7 AC6: at 320 dp with 2.0x text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S04-7 AC6: the form with the button and a marked activity '
          '(${brightness.name}): nothing overflows, and it passes the tap '
          'target and contrast guidelines', (tester) async {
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
        final property = await map.property('Rocking R');
        await map.app.addPlan(
          property.id,
          startYear: 2025,
          practices: [
            practiceFields('Brush management', Activity.habitatControl),
            practiceFields('Deer survey', Activity.census),
          ],
        );
        await newPoint(tester, map);
        expect(tester.takeException(), isNull);
        await choose(tester, typeField, 'Feeder');
        expect(tester.takeException(), isNull);
        expect(
          selectedText(tester, activityField()),
          marked(Activity.supplementalFood),
        );

        // The menu opens with the marked activity and closes again.
        await tester.ensureVisible(activityField());
        await tester.pumpAndSettle();
        await tester.tap(activityField());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Census counts').last);
        await tester.pumpAndSettle();
        await choose(tester, typeField, 'Feeder');
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(showAllButton);
        await tester.pumpAndSettle();
        final rect = tester.getRect(showAllButton);
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        for (final field in [activityField(), showAllButton]) {
          await tester.ensureVisible(field);
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        expect(tester.takeException(), isNull);

        // After "Show all activities".
        await tapShowAll(tester);
        await tester.ensureVisible(activityField());
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }
  });
}
