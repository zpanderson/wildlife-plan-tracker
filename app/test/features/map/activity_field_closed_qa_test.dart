// QA round 7b (D04-3 with D04-4's fix): the closed Activity field now
// holds only the chosen entry's row. These tests check its height at every
// size round 7 measured, that a screen reader hears the chosen entry and
// hears the new one after a change, and that the field never shows a stale
// entry: after a saved activity outside the plan, after "Show all
// activities", and after a type presets the activity.
import 'package:flutter/rendering.dart' show RenderParagraph, SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'activity_field_height_test.dart'
    show frameHeight, frameOf, oneLineHeight, phone;
import 'add_point_test.dart'
    show PointTestApp, activityField, choose, p, typeField;
import 'feature_activity_list_test.dart'
    show editFeature, newPoint, tapShowAll, threeActivityPlan;

String _marked(Activity activity) =>
    "${activity.label} (not in this year's plan)";

/// Opens the form of an "Other point" with [activity], on the plan covering
/// Habitat control, Supplemental food and Census counts, or with [plan]
/// false on a property with no plan.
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

/// Every text the closed Activity field holds, built or not, but its label.
List<String?> _closedTexts(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: activityField(),
        matching: find.byType(Text, skipOffstage: false),
        skipOffstage: false,
      ),
    )
    .map((text) => text.data)
    .where((data) => data != 'Activity')
    .toList();

Iterable<SemanticsNode> _descendants(SemanticsNode node) sync* {
  final children = <SemanticsNode>[];
  node.visitChildren((child) {
    children.add(child);
    return true;
  });
  for (final child in children) {
    yield child;
    yield* _descendants(child);
  }
}

/// What a screen reader hears for the closed field.
String _heard(WidgetTester tester) {
  final node = tester.getSemantics(frameOf(activityField()));
  return [
    node.label,
    node.value,
    for (final child in _descendants(node)) ...[child.label, child.value],
  ].join(' | ');
}

/// Expects the closed field to hold and read [shown] only, and none of
/// [notHeard].
void _expectShows(
  WidgetTester tester,
  String shown, {
  List<String> notHeard = const [],
}) {
  expect(_closedTexts(tester), [shown]);
  final heard = _heard(tester);
  expect(heard, contains(shown));
  for (final other in notHeard) {
    if (!shown.contains(other)) {
      expect(heard, isNot(contains(other)), reason: 'heard: $heard');
    }
  }
}

const _allLabels = [
  'Habitat control',
  'Erosion control',
  'Predator control',
  'Supplemental water',
  'Supplemental food',
  'Supplemental shelter',
  'Census counts',
  'No activity',
];

void main() {
  // Round 7's sizes: the closed field is Type's height plus the chosen
  // label's lines after the first, whatever else the list holds.
  group('QA D04-3 AC1, AC2 (round 7b): the closed field at round 7\'s '
      'sizes', () {
    for (final (width, height, scale) in [
      (320.0, 568.0, 1.0),
      (320.0, 568.0, 1.3),
      (320.0, 568.0, 1.5),
      (320.0, 568.0, 2.0),
      (360.0, 640.0, 1.0),
      (360.0, 640.0, 1.1),
      (360.0, 640.0, 1.3),
      (360.0, 640.0, 1.5),
      (360.0, 640.0, 2.0),
      (393.0, 851.0, 1.0),
      (393.0, 851.0, 1.5),
      (393.0, 851.0, 2.0),
      (411.0, 891.0, 2.0),
    ]) {
      for (final (activity, plan) in [
        for (final activity in [...Activity.values, null]) (activity, false),
        (Activity.supplementalShelter, true),
      ]) {
        final label = plan
            ? _marked(activity!)
            : activity?.label ?? 'No activity';
        testWidgets('QA D04-3 (round 7b): at $width x $height dp and '
            '${scale}x text, "$label" makes the closed field as tall as Type '
            'plus its lines after the first, within 2 dp', (tester) async {
          await phone(tester, width: width, height: height, scale: scale);
          await _editOtherPoint(tester, activity, plan: plan);
          expect(_closedTexts(tester), [label]);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: activityField(), matching: find.text(label)),
          );
          final extra = paragraph.size.height - oneLineHeight(paragraph);
          final type = frameHeight(tester, typeField);
          expect(
            frameHeight(tester, activityField()),
            moreOrLessEquals(type + extra, epsilon: 2),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('QA D04-3 (round 7b): no stale entry, and the screen reader hears '
      'the change', () {
    testWidgets('QA D04-3 (round 7b): a saved activity outside the plan, '
        'then a planned one, then the outside one after "Show all '
        'activities", then another: the field holds and reads each choice '
        'only', (tester) async {
      final semantics = tester.ensureSemantics();
      await phone(tester, width: 360, height: 640, scale: 1);
      await _editOtherPoint(tester, Activity.supplementalShelter);
      final shelter = _marked(Activity.supplementalShelter);
      _expectShows(tester, shelter, notHeard: _allLabels);

      await choose(tester, activityField(), 'Supplemental food');
      _expectShows(tester, 'Supplemental food', notHeard: _allLabels);
      expect(_heard(tester), isNot(contains('shelter')));

      await tapShowAll(tester);
      _expectShows(tester, 'Supplemental food', notHeard: _allLabels);

      await choose(tester, activityField(), 'Supplemental shelter');
      _expectShows(tester, shelter, notHeard: _allLabels);
      expect(_heard(tester), isNot(contains('Supplemental food')));

      await choose(tester, activityField(), 'Census counts');
      _expectShows(tester, 'Census counts', notHeard: _allLabels);
      expect(_heard(tester), isNot(contains('shelter')));

      await choose(tester, activityField(), 'No activity');
      _expectShows(tester, 'No activity', notHeard: _allLabels);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('QA D04-3 (round 7b): after "Show all activities", an '
        'activity outside the plan is shown marked, alone, and choosing the '
        'one already chosen keeps it', (tester) async {
      final semantics = tester.ensureSemantics();
      await phone(tester, width: 360, height: 640, scale: 1);
      await _editOtherPoint(tester, Activity.habitatControl);
      _expectShows(tester, 'Habitat control', notHeard: _allLabels);

      await tapShowAll(tester);
      await choose(tester, activityField(), 'Erosion control');
      final erosion = _marked(Activity.erosionControl);
      _expectShows(tester, erosion, notHeard: _allLabels);

      // The same entry again: no change, no stale row.
      await choose(tester, activityField(), erosion);
      _expectShows(tester, erosion, notHeard: _allLabels);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('QA D04-3 (round 7b): a type that presets the activity '
        'updates the field, marked when outside the plan, until the user '
        'picks one', (tester) async {
      final semantics = tester.ensureSemantics();
      await phone(tester, width: 360, height: 640, scale: 1);
      final map = PointTestApp();
      await threeActivityPlan(map);
      await newPoint(tester, map);
      _expectShows(tester, 'No activity', notHeard: _allLabels);

      await choose(tester, typeField, 'Trap');
      _expectShows(
        tester,
        _marked(Activity.predatorControl),
        notHeard: _allLabels,
      );

      await choose(tester, typeField, 'Feeder');
      _expectShows(tester, 'Supplemental food', notHeard: _allLabels);
      expect(_heard(tester), isNot(contains('Predator')));

      await choose(tester, typeField, 'Gate');
      _expectShows(tester, 'No activity', notHeard: _allLabels);

      // A pick of the user's own; a type no longer changes it.
      await choose(tester, activityField(), 'Census counts');
      await choose(tester, typeField, 'Trap');
      _expectShows(tester, 'Census counts', notHeard: _allLabels);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('QA D04-3 (round 7b): at 320 x 568 dp and 2.0x text, a '
        'wrapped choice then a one-line one: the field shrinks back to '
        "Type's height and reads the new choice only", (tester) async {
      final semantics = tester.ensureSemantics();
      await phone(tester, width: 320, height: 568, scale: 2);
      await _editOtherPoint(tester, Activity.supplementalShelter);
      final type = frameHeight(tester, typeField);
      expect(frameHeight(tester, activityField()), greaterThan(type + 100));

      // "No activity" is one line at 2.0x on 320 dp ("Census counts"
      // wraps). The menu scrolls there, so it is scrolled to.
      await tester.ensureVisible(activityField());
      await tester.pumpAndSettle();
      await tester.tap(activityField());
      await tester.pumpAndSettle();
      final noActivity = find.text('No activity');
      await tester.scrollUntilVisible(
        noActivity,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(noActivity.last);
      await tester.pumpAndSettle();
      _expectShows(tester, 'No activity', notHeard: _allLabels);
      expect(_heard(tester), isNot(contains('shelter')));
      expect(
        frameHeight(tester, activityField()),
        moreOrLessEquals(type, epsilon: 2),
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  });
}
