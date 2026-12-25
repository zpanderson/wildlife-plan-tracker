// QA S04-7 AC1: featureActivityChoices at the year's end, across plan
// versions, and over every plan and selection.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';
import 'package:wildlife_plan_tracker/core/domain/map/place_uses.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

PlannedPracticeInfo practice(
  String key,
  Activity activity, {
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: 'Practice $key',
  unit: PracticeUnit.acres,
  years: years,
);

PropertyPlans onePlan(
  List<PlannedPracticeInfo> practices, {
  int startYear = 2024,
  int? endYear,
}) => PropertyPlans(
  versions: [
    PlanVersionInfo(
      id: 'v1',
      versionNumber: 1,
      status: PlanVersionStatus.active,
      startYear: startYear,
      endYear: endYear,
      effectiveFrom: DateTime.utc(startYear, 1, 1),
    ),
  ],
  practicesByVersion: {'v1': practices},
);

/// The activities with a practice "Used for" lists on [day] (S15-5).
Set<Activity> practiceListActivities(PropertyPlans plans, DateTime day) => {
  for (final practice in usedForChoices(
    plans: plans,
    today: day,
    picks: (_) => true,
  ).picking)
    practice.activity,
};

void main() {
  final dec31 = DateTime.utc(2026, 12, 31);
  final jan1 = DateTime.utc(2027, 1, 1);

  test('QA S04-7 AC1: a plan whose last year is 2026 counts on Dec 31 and '
      'not on Jan 1', () {
    final plans = onePlan([
      practice('burn', Activity.habitatControl),
      practice('feed', Activity.supplementalFood),
    ], endYear: 2026);
    final last = featureActivityChoices(
      plans,
      dec31,
      selected: Activity.census,
    );
    expect(last.planned, [Activity.habitatControl, Activity.supplementalFood]);
    expect(last.outsidePlan, Activity.census);
    final next = featureActivityChoices(plans, jan1, selected: Activity.census);
    expect(next.hasPlan, isFalse);
    expect(next.planned, isEmpty);
    expect(next.outsidePlan, isNull, reason: 'no plan to be outside of');
    expect(next.others, Activity.values);
  });

  test('QA S04-7 AC1: a practice for 2027 only joins the list on Jan 1, '
      'and one for 2026 only leaves it', () {
    final plans = onePlan([
      practice('burn', Activity.habitatControl, years: [2026]),
      practice('count', Activity.census, years: [2027]),
      practice('feed', Activity.supplementalFood),
    ]);
    expect(featureActivityChoices(plans, dec31, selected: null).planned, [
      Activity.habitatControl,
      Activity.supplementalFood,
    ]);
    expect(featureActivityChoices(plans, jan1, selected: null).planned, [
      Activity.supplementalFood,
      Activity.census,
    ]);
    for (final day in [dec31, jan1]) {
      expect(
        featureActivityChoices(plans, day, selected: null).planned.toSet(),
        practiceListActivities(plans, day),
      );
    }
  });

  test('QA S04-7 AC1: a version taking effect on Jan 1 (carry-over of the '
      'practice keys) counts from Jan 1, not on Dec 31', () {
    final plans = PropertyPlans(
      versions: [
        PlanVersionInfo(
          id: 'v1',
          versionNumber: 1,
          status: PlanVersionStatus.superseded,
          startYear: 2024,
          effectiveFrom: DateTime.utc(2024, 1, 1),
          effectiveTo: DateTime.utc(2026, 12, 31),
        ),
        PlanVersionInfo(
          id: 'v2',
          versionNumber: 2,
          status: PlanVersionStatus.active,
          startYear: 2024,
          effectiveFrom: jan1,
        ),
      ],
      practicesByVersion: {
        'v1': [
          practice('burn', Activity.habitatControl),
          practice('trap', Activity.predatorControl),
        ],
        // The same key carried over, and one new activity.
        'v2': [
          practice('burn', Activity.habitatControl),
          practice('tank', Activity.supplementalWater),
        ],
      },
    );
    expect(featureActivityChoices(plans, dec31, selected: null).planned, [
      Activity.habitatControl,
      Activity.predatorControl,
    ]);
    final next = featureActivityChoices(
      plans,
      jan1,
      selected: Activity.predatorControl,
    );
    expect(next.planned, [Activity.habitatControl, Activity.supplementalWater]);
    expect(next.outsidePlan, Activity.predatorControl);
    for (final day in [dec31, jan1]) {
      expect(
        featureActivityChoices(plans, day, selected: null).planned.toSet(),
        practiceListActivities(plans, day),
      );
    }
  });

  test('QA S04-7 AC1: practices out of the activities\' order and sharing '
      'activities give each activity once, in the activities\' order; '
      'exactly 3 leaves 4 others, exactly 4 leaves 3', () {
    final three = onePlan([
      practice('c', Activity.census),
      practice('b1', Activity.habitatControl),
      practice('f', Activity.supplementalFood),
      practice('b2', Activity.habitatControl),
      practice('c2', Activity.census),
    ]);
    final c3 = featureActivityChoices(three, dec31, selected: null);
    expect(c3.planned, [
      Activity.habitatControl,
      Activity.supplementalFood,
      Activity.census,
    ]);
    expect(c3.others, hasLength(4));
    final four = onePlan([
      practice('c', Activity.census),
      practice('b1', Activity.habitatControl),
      practice('f', Activity.supplementalFood),
      practice('w', Activity.supplementalWater),
    ]);
    final c4 = featureActivityChoices(four, dec31, selected: null);
    expect(c4.planned, hasLength(4));
    expect(c4.others, [
      Activity.erosionControl,
      Activity.predatorControl,
      Activity.supplementalShelter,
    ]);
  });

  test('QA S04-7 AC1: for every one-activity and two-activity plan and every '
      'selection, listed and others split the seven with nothing lost, each '
      "in the activities' order, and only the selection is ever marked", () {
    final plans = <List<Activity>>[
      const [],
      for (final a in Activity.values) [a],
      for (final a in Activity.values)
        for (final b in Activity.values)
          if (a.index < b.index) [a, b],
    ];
    for (final covered in plans) {
      final property = onePlan([for (final a in covered) practice(a.name, a)]);
      for (final selected in [null, ...Activity.values]) {
        final c = featureActivityChoices(property, dec31, selected: selected);
        final reason = '$covered, $selected';
        expect(c.hasPlan, covered.isNotEmpty, reason: reason);
        expect({...c.listed, ...c.others}, Activity.values.toSet());
        expect(c.listed.toSet().intersection(c.others.toSet()), isEmpty);
        expect(c.listed, [...c.listed]..sort((x, y) => x.index - y.index));
        expect(c.others, [...c.others]..sort((x, y) => x.index - y.index));
        if (selected != null && covered.isNotEmpty) {
          expect(c.listed, contains(selected), reason: reason);
        }
        expect(
          c.outsidePlan,
          covered.isNotEmpty && selected != null && !covered.contains(selected)
              ? selected
              : null,
          reason: reason,
        );
        expect(c.offersShowAll, covered.isNotEmpty && c.others.isNotEmpty);
      }
    }
  });
}
