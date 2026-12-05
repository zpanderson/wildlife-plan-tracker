// S04-7 AC1: the activities the feature form offers (O26, design 4.4).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';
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

PlanVersionInfo active(
  String id, {
  int number = 1,
  int startYear = 2024,
  int? endYear,
  DateTime? from,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status: PlanVersionStatus.active,
  startYear: startYear,
  endYear: endYear,
  effectiveFrom: from ?? DateTime.utc(startYear, 1, 1),
);

PropertyPlans onePlan(List<PlannedPracticeInfo> practices) => PropertyPlans(
  versions: [active('v1')],
  practicesByVersion: {'v1': practices},
);

const habitat = Activity.habitatControl;
const erosion = Activity.erosionControl;
const predator = Activity.predatorControl;
const water = Activity.supplementalWater;
const food = Activity.supplementalFood;
const shelter = Activity.supplementalShelter;
const census = Activity.census;

void main() {
  final today = DateTime.utc(2026, 11, 28);

  group('S04-7 AC1: featureActivityChoices', () {
    test('S04-7 AC1: a plan covering three activities: those three, each '
        "once, in the activities' order; the other four; hasPlan", () {
      final plans = onePlan([
        practice('feeders', food),
        practice('burn', habitat),
        practice('plots', food),
        practice('count', census),
        practice('brush', habitat),
      ]);
      final choices = featureActivityChoices(plans, today, selected: null);
      expect(choices.planned, [habitat, food, census]);
      expect(choices.others, [erosion, predator, water, shelter]);
      expect(choices.hasPlan, isTrue);
      expect(choices.outsidePlan, isNull);
      expect(choices.listed, [habitat, food, census]);
      expect(choices.offersShowAll, isTrue);
      // Changed on 2026-12-05 by S04-35 AC3: `isOutsidePlan` is gone, and
      // these checks use what the app uses: the list marks the activity
      // that is `outsidePlan`, and none is here. Was: the three planned
      // aren't outside the plan, and the other four are.
      for (final a in Activity.values) {
        expect(a == choices.outsidePlan, isFalse, reason: a.name);
      }
    });

    test('S04-7 AC1: a plan covering all seven has no others and no '
        '"Show all activities"', () {
      final plans = onePlan([
        for (final a in Activity.values.reversed) practice(a.name, a),
      ]);
      final choices = featureActivityChoices(plans, today, selected: food);
      expect(choices.planned, Activity.values);
      expect(choices.others, isEmpty);
      expect(choices.hasPlan, isTrue);
      expect(choices.outsidePlan, isNull);
      expect(choices.offersShowAll, isFalse);
    });

    test('S04-7 AC1: no plan in effect: nothing planned, all seven others, '
        'no plan, nothing marked', () {
      for (final plans in [
        PropertyPlans(versions: const [], practicesByVersion: const {}),
        // A draft is never in effect.
        PropertyPlans(
          versions: const [
            PlanVersionInfo(
              id: 'd1',
              versionNumber: 1,
              status: PlanVersionStatus.draft,
              startYear: 2024,
            ),
          ],
          practicesByVersion: {
            'd1': [practice('burn', habitat)],
          },
        ),
        // A plan whose years ended last year.
        PropertyPlans(
          versions: [active('v1', startYear: 2020, endYear: 2025)],
          practicesByVersion: {
            'v1': [practice('burn', habitat)],
          },
        ),
      ]) {
        final choices = featureActivityChoices(plans, today, selected: food);
        expect(choices.planned, isEmpty);
        expect(choices.others, Activity.values);
        expect(choices.hasPlan, isFalse);
        expect(choices.outsidePlan, isNull);
        // Changed on 2026-12-05 by S04-35 AC3 (`outsidePlan`, not the gone
        // `isOutsidePlan`).
        expect(food == choices.outsidePlan, isFalse);
        expect(choices.offersShowAll, isFalse);
      }
    });

    test('S04-7 AC1: a plan with no practice this year counts as no '
        'plan', () {
      final plans = onePlan([
        practice('burn', habitat, years: [2025]),
        practice('plots', food, years: [2027]),
      ]);
      final choices = featureActivityChoices(plans, today, selected: habitat);
      expect(choices.planned, isEmpty);
      expect(choices.others, Activity.values);
      expect(choices.hasPlan, isFalse);
      expect(choices.outsidePlan, isNull);
      expect(choices.offersShowAll, isFalse);

      // An empty plan too.
      final empty = featureActivityChoices(
        onePlan(const []),
        today,
        selected: null,
      );
      expect(empty.hasPlan, isFalse);
      expect(empty.others, Activity.values);
    });

    test('S04-7 AC1: only the practices that apply this year count', () {
      final plans = onePlan([
        practice('burn', habitat, years: [2025]),
        practice('plots', food, years: [2026]),
        practice('count', census),
      ]);
      final choices = featureActivityChoices(plans, today, selected: null);
      expect(choices.planned, [food, census]);
    });

    group('S04-7 AC1: a version that takes effect later this year', () {
      final plans = PropertyPlans(
        versions: [
          PlanVersionInfo(
            id: 'v1',
            versionNumber: 1,
            status: PlanVersionStatus.superseded,
            startYear: 2024,
            effectiveFrom: DateTime.utc(2024, 1, 1),
            effectiveTo: DateTime.utc(2026, 6, 30),
          ),
          active('v2', number: 2, from: DateTime.utc(2026, 7, 1)),
        ],
        practicesByVersion: {
          'v1': [practice('burn', habitat), practice('water', water)],
          'v2': [practice('plots', food), practice('count', census)],
        },
      );

      test('S04-7 AC1: before it takes effect, the one in effect today '
          'counts', () {
        final march = DateTime.utc(2026, 3, 1);
        final choices = featureActivityChoices(plans, march, selected: null);
        expect(choices.planned, [habitat, water]);
        expect(choices.others, [erosion, predator, food, shelter, census]);
      });

      test('S04-7 AC1: once it is in effect, it counts', () {
        final choices = featureActivityChoices(plans, today, selected: null);
        expect(choices.planned, [food, census]);
      });

      test('S04-7 AC1: its plan is the one featurePracticeChoices reads', () {
        for (final day in [DateTime.utc(2026, 3, 1), today]) {
          final choices = featureActivityChoices(plans, day, selected: null);
          final offered = {
            for (final a in Activity.values)
              if (featurePracticeChoices(plans, a, day).isNotEmpty) a,
          };
          expect(choices.planned.toSet(), offered, reason: '$day');
          // Every planned activity has practices to offer; the others none.
          for (final a in choices.others) {
            expect(featurePracticeChoices(plans, a, day), isEmpty);
          }
        }
      });
    });

    test('S04-7 AC1: a selected activity outside the plan is listed with '
        "the plan's, in the activities' order, and marked as outside it", () {
      final plans = onePlan([
        practice('burn', habitat),
        practice('count', census),
      ]);
      final choices = featureActivityChoices(plans, today, selected: food);
      expect(choices.planned, [habitat, census]);
      expect(choices.outsidePlan, food);
      expect(choices.listed, [habitat, food, census]);
      expect(choices.others, [erosion, predator, water, shelter]);
      // Changed on 2026-12-05 by S04-35 AC3 (`outsidePlan`, not the gone
      // `isOutsidePlan`).
      expect(food == choices.outsidePlan, isTrue);
      expect(choices.offersShowAll, isTrue);
      expect(
        outsidePlanActivityLabel(food),
        "Supplemental food (not in this year's plan)",
      );
    });

    test('S04-7 AC1: a selected activity in the plan is not marked', () {
      final plans = onePlan([practice('burn', habitat)]);
      final choices = featureActivityChoices(plans, today, selected: habitat);
      expect(choices.outsidePlan, isNull);
      expect(choices.listed, [habitat]);
      expect(choices.others, hasLength(6));
    });

    test('S04-7 AC1: no selection ("No activity") adds nothing', () {
      final plans = onePlan([practice('burn', habitat)]);
      final choices = featureActivityChoices(plans, today, selected: null);
      expect(choices.outsidePlan, isNull);
      expect(choices.listed, [habitat]);
      expect(choices.others, [erosion, predator, water, food, shelter, census]);
    });

    test('S04-7 AC1: the plan with the only other activity selected leaves '
        'no others', () {
      final plans = onePlan([
        for (final a in Activity.values)
          if (a != shelter) practice(a.name, a),
      ]);
      final choices = featureActivityChoices(plans, today, selected: shelter);
      expect(choices.listed, Activity.values);
      expect(choices.others, isEmpty);
      expect(choices.outsidePlan, shelter);
      expect(choices.offersShowAll, isFalse);
    });
  });
}
