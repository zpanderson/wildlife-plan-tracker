// QA round 7 (D04-3, S04-7): the closed Activity field's height beyond the
// developer's two sizes. The closed field is an `IndexedStack` of every
// entry's row, so it is as tall as the tallest row in the list, not only
// the chosen one. The marking follows the choice, so a marked label is never
// in the list beside a short choice; but with larger text another entry
// wraps, and a one-line choice is then as tall as that entry (D04-4).
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'activity_field_height_test.dart'
    show frameHeight, lineCount, oneLineHeight, phone;
import 'add_point_test.dart'
    show PointTestApp, activityField, choose, menuLabels, p, typeField;
import 'feature_activity_list_test.dart'
    show editFeature, tapShowAll, threeActivityPlan;

const _marking = "(not in this year's plan)";

/// Opens the form of an "Other point" with [activity], on a plan covering
/// Habitat control, Supplemental food and Census counts, or with [plan]
/// false on a property with no plan (all seven listed).
Future<void> _editOtherPoint(
  WidgetTester tester,
  Activity? activity, {
  bool plan = true,
}) async {
  final map = PointTestApp();
  final propertyId = plan
      ? await threeActivityPlan(map)
      : (await map.property('No plan')).id;
  final feature = await map.addPoint(
    propertyId,
    'Brush pile',
    p(30.75, -98.68),
    type: MapFeatureType.otherPoint,
    activity: activity,
  );
  await editFeature(tester, map, feature.id);
  expect(tester.takeException(), isNull);
}

/// The chosen label's paragraph in the closed field.
RenderParagraph _inField(WidgetTester tester, String label) {
  final finder = find.descendant(
    of: activityField(),
    matching: find.text(label),
  );
  expect(finder, findsOneWidget);
  return tester.renderObject<RenderParagraph>(finder);
}

/// Expects the closed field, showing the one-line [label], to be as tall as
/// the Type field, within 2 dp (D04-3 AC1's measure).
void _expectOneLineAsTallAsType(WidgetTester tester, String label) {
  expect(lineCount(_inField(tester, label)), 1, reason: '"$label" is 1 line');
  final type = frameHeight(tester, typeField);
  expect(
    frameHeight(tester, activityField()),
    moreOrLessEquals(type, epsilon: 2),
    reason: 'the Activity field with "$label" against Type ($type dp)',
  );
  expect(tester.takeException(), isNull);
}

void main() {
  group('QA D04-3 AC1: the closed field after the marking goes', () {
    for (final showAll in [false, true]) {
      final how = showAll ? 'after "Show all activities"' : 'from the plan';
      testWidgets('QA D04-3 AC1: a marked "Supplemental shelter" changed to '
          '"Supplemental food" $how leaves no marked label in the list, and '
          'the closed field is as tall as Type, at 360 x 640 dp and 1.0x '
          'text', (tester) async {
        await phone(tester, width: 360, height: 640, scale: 1);
        await _editOtherPoint(tester, Activity.supplementalShelter);
        expect(
          (await menuLabels(
            tester,
            activityField(),
          )).where((label) => label.contains(_marking)),
          hasLength(1),
        );
        if (showAll) await tapShowAll(tester);
        await choose(tester, activityField(), 'Supplemental food');

        final labels = await menuLabels(tester, activityField());
        expect(labels.where((label) => label.contains(_marking)), isEmpty);
        expect(labels.contains('Supplemental shelter'), showAll);
        _expectOneLineAsTallAsType(tester, 'Supplemental food');
      });
    }
  });

  group('QA D04-3 AC1: with no plan, all seven listed', () {
    for (final (activity, label) in [
      (null, 'No activity'),
      (Activity.census, 'Census counts'),
      (Activity.supplementalShelter, 'Supplemental shelter'),
    ]) {
      testWidgets('QA D04-3 AC1: with no plan, "$label" at 360 x 640 dp and '
          '1.0x text is as tall as Type, within 2 dp', (tester) async {
        await phone(tester, width: 360, height: 640, scale: 1);
        await _editOtherPoint(tester, activity, plan: false);
        expect(await menuLabels(tester, activityField()), hasLength(8));
        _expectOneLineAsTallAsType(tester, label);
      });
    }
  });

  group('QA D04-3 AC1: other text sizes where every entry fits one line', () {
    for (final (width, height, scale) in [
      (360.0, 640.0, 1.1),
      (360.0, 640.0, 1.3),
      (360.0, 640.0, 1.5),
      (393.0, 851.0, 1.5),
    ]) {
      for (final plan in [true, false]) {
        testWidgets('QA D04-3 AC1: at $width x $height dp and ${scale}x text '
            '(${plan ? 'a plan' : 'no plan'}), "No activity" is as tall as '
            'Type, within 2 dp', (tester) async {
          await phone(tester, width: width, height: height, scale: scale);
          await _editOtherPoint(tester, null, plan: plan);
          _expectOneLineAsTallAsType(tester, 'No activity');
        });
      }
    }
  });

  testWidgets('QA D04-3 AC2: an unmarked label that wraps ("Supplemental '
      'food", 2 lines at 320 dp and 2.0x text) makes the field taller than '
      'Type by its extra line only', (tester) async {
    await phone(tester, width: 320, height: 568, scale: 2);
    await _editOtherPoint(tester, Activity.supplementalFood);
    final paragraph = _inField(tester, 'Supplemental food');
    expect(lineCount(paragraph), 2);
    final extra = paragraph.size.height - oneLineHeight(paragraph);
    final type = frameHeight(tester, typeField);
    final field = frameHeight(tester, activityField());
    expect(field, greaterThan(type));
    expect(field, lessThanOrEqualTo(type + extra + 2));
    expect(tester.takeException(), isNull);
  });

  // D04-4: with larger text, another entry of the list wraps, and the
  // closed field takes the tallest entry's height, so a one-line choice
  // sits in a two-line field. Delete `skip` when D04-4 is fixed.
  group('QA D04-3 AC1 D04-4: a one-line choice with larger text', () {
    for (final (width, height, scale, plan, activity, label) in [
      (360.0, 640.0, 2.0, true, null, 'No activity'),
      (393.0, 851.0, 2.0, false, Activity.census, 'Census counts'),
      (411.0, 891.0, 2.0, false, null, 'No activity'),
      (320.0, 568.0, 1.5, true, Activity.habitatControl, 'Habitat control'),
      (320.0, 568.0, 1.3, false, null, 'No activity'),
    ]) {
      testWidgets(
        'QA D04-3 AC1 D04-4: at $width x $height dp and ${scale}x text '
        '(${plan ? 'a plan' : 'no plan'}), "$label" on one line is as tall '
        'as Type, within 2 dp',
        (tester) async {
          await phone(tester, width: width, height: height, scale: scale);
          await _editOtherPoint(tester, activity, plan: plan);
          _expectOneLineAsTallAsType(tester, label);
        },
        skip: true, // D04-4
      );
    }
  });

  testWidgets('QA D04-3 today (D04-4): at 360 x 640 dp and 2.0x text, "No '
      'activity" is one line in a field 48 dp taller than Type (128 against '
      '80), the height of the list\'s two-line "Supplemental food"', (
    tester,
  ) async {
    // Pins the behavior D04-4 reports; delete when D04-4 is fixed.
    await phone(tester, width: 360, height: 640, scale: 2);
    await _editOtherPoint(tester, null);
    expect(
      await menuLabels(tester, activityField()),
      contains('Supplemental food'),
    );
    expect(lineCount(_inField(tester, 'No activity')), 1);
    expect(frameHeight(tester, typeField), moreOrLessEquals(80, epsilon: 1));
    expect(
      frameHeight(tester, activityField()),
      moreOrLessEquals(128, epsilon: 1),
    );
    expect(tester.takeException(), isNull);
  });
}
