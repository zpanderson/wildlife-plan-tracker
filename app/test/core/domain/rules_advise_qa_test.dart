// QA round 6a for S02-19 batch 2 (AC11, AC12, AC17–AC19): the advice that
// replaced old refusals, and the checks that must still block.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_edit_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_input.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';

PlannedPracticeInfo _practice(
  String key,
  Activity activity, {
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: key,
  unit: PracticeUnit.acres,
  targetAmount: 10,
  years: years,
);

EntryInfo _entry(
  String id,
  DateTime date, {
  String? key,
  Activity activity = Activity.habitatControl,
  DateTime? deletedAt,
}) => EntryInfo(
  id: id,
  activity: activity,
  startDate: date,
  practiceKey: key,
  amount: 10,
  unit: PracticeUnit.acres,
  deletedAt: deletedAt,
);

void main() {
  group('QA S02-19 AC11: the missing-practices advice', () {
    test('QA S02-19 AC11: none missing gives no advice; one is singular; all '
        'seven are joined with commas and "and", in enum order', () {
      expect(missingPracticesAdvice(const []), isNull);
      final one = missingPracticesAdvice(const [Activity.census])!;
      expect(
        one.text,
        "Census counts has no practice yet, so it can't count toward "
        '3-of-7. Add one, or go back and untick it.',
      );
      final all = missingPracticesAdvice(Activity.values)!;
      expect(
        all.text,
        'Habitat control, Erosion control, Predator control, Supplemental '
        'water, Supplemental food, Supplemental shelter and Census counts '
        "have no practices yet, so they can't count toward 3-of-7. Add "
        'practices, or go back and untick them.',
      );
      for (final advice in [one, all]) {
        expect(advice.kind, AdviceKind.recommendation);
        expect(advice.level, AdviceLevel.caution);
        expect(advice.referenceId, ReferenceIds.threeOfSevenRule);
      }
    });
  });

  group('QA S02-19 AC12: what still blocks a plan', () {
    // S03-21 (observation 6a-2): checkDraftComplete is gone; activateDraft
    // and saveEdit both call checkPlanYears, so this tests the one check.
    test('QA S02-19 AC12: checkPlanYears, the check of both plan writers: a '
        'start year is enough; no start year, or an end year before it, '
        'throws and names only that problem', () {
      for (final check in [checkPlanYears]) {
        check(startYear: 2026, endYear: null);
        check(startYear: 2026, endYear: 2026);
        expect(
          () => check(startYear: null, endYear: null),
          throwsA(
            isA<PlanValidationException>()
                .having((e) => e.missingStartYear, 'missing', isTrue)
                .having((e) => e.endYearBeforeStartYear, 'before', isFalse),
          ),
        );
        expect(
          () => check(startYear: 2026, endYear: 2025),
          throwsA(
            isA<PlanValidationException>()
                .having((e) => e.missingStartYear, 'missing', isFalse)
                .having((e) => e.endYearBeforeStartYear, 'before', isTrue),
          ),
        );
        // No start year with an end year: only the missing start is named.
        expect(
          () => check(startYear: null, endYear: 2020),
          throwsA(
            isA<PlanValidationException>().having(
              (e) => e.endYearBeforeStartYear,
              'before',
              isFalse,
            ),
          ),
        );
      }
    });
  });

  group('QA S02-19 AC17: the plan-year advice', () {
    test('QA S02-19 AC17: a year the practice is in gives no advice; '
        'otherwise a caution Recommendation based on 96-354 that quotes a '
        '200-character description whole', () {
      expect(
        entryPlanYearAdvice(
          description: 'Brush management',
          year: 2026,
          practiceAppliesInYear: true,
        ),
        isNull,
      );
      final long = 'B' * 200;
      final advice = entryPlanYearAdvice(
        description: long,
        year: 2025,
        practiceAppliesInYear: false,
      )!;
      expect(advice.kind, AdviceKind.recommendation);
      expect(advice.level, AdviceLevel.caution);
      expect(advice.referenceId, ReferenceIds.comptroller96354);
      expect(advice.text, startsWith("$long isn't in your plan for 2025, "));
      expect(advice.text, contains("toward 2025's progress"));
    });

    test(
      'QA S02-19 AC17 AC19: validateEntry never refuses for the plan, but '
      'tomorrow and a range across Dec 31 still block with their messages',
      () {
        final today = DateTime(2026, 11, 30);
        expect(
          validateEntry(
            EntryInput(startDate: DateTime.utc(2029, 3, 1)),
            today: DateTime(2029, 6, 1),
          ).isValid,
          isTrue,
        );
        final tomorrow = validateEntry(
          EntryInput(startDate: DateTime.utc(2026, 12, 1)),
          today: today,
        );
        expect(tomorrow[EntryField.startDate], futureDateMessage);
        expect(tomorrow.values, isNull);
        final across = validateEntry(
          EntryInput(
            startDate: DateTime.utc(2025, 12, 30),
            endDate: DateTime.utc(2026, 1, 2),
          ),
          today: today,
        );
        expect(across[EntryField.endDate], rangeAcrossYearsMessage);
        expect(across.values, isNull);
      },
    );
  });

  group('QA S02-19 AC18: outside the plan\'s years', () {
    final brush = _practice('brush', Activity.habitatControl);
    final census = _practice('census', Activity.census, years: [2027]);
    final saved = {'brush': brush, 'census': census};

    test('QA S02-19 AC18: a deleted entry, or one from another year, is in '
        'no group; a key of the year\'s practices stays with it even when '
        'savedPractice knows it; savedPractice is never asked about '
        'unplanned work', () {
      final asked = <String>[];
      final result = classifyEntries(
        year: 2026,
        practices: [brush],
        entries: [
          _entry('a', DateTime.utc(2026, 3, 1), key: 'brush'),
          _entry(
            'b',
            DateTime.utc(2026, 4, 1),
            key: 'census',
            activity: Activity.census,
          ),
          _entry(
            'c',
            DateTime.utc(2026, 5, 1),
            key: 'census',
            activity: Activity.census,
            deletedAt: DateTime.utc(2026, 5, 2),
          ),
          _entry(
            'd',
            DateTime.utc(2025, 5, 1),
            key: 'census',
            activity: Activity.census,
          ),
          _entry('e', DateTime.utc(2026, 6, 1), activity: Activity.census),
          _entry('f', DateTime.utc(2026, 6, 2), key: 'gone'),
        ],
        savedPractice: (key) {
          asked.add(key);
          return saved[key];
        },
      );
      expect(result.forPractice('brush').map((e) => e.id), ['a']);
      expect(result.outsidePlanYears.single.practice, same(census));
      expect(result.outsidePlanYears.single.entries.map((e) => e.id), ['b']);
      // A key no saved version has (e.g. a removed practice) is unplanned.
      expect(
        [for (final g in result.unplanned) ...g.entries.map((e) => e.id)]
          ..sort(),
        ['e', 'f'],
      );
      expect(asked, isNot(contains('brush')));
      expect(asked.toSet(), {'census', 'gone'});
    });

    test('QA S02-19 AC18: with no plan in effect for the year, a saved '
        'practice\'s entry row is "Outside plan years", not "Unplanned", '
        'and unplanned work stays "Unplanned"', () {
      final version = PlanVersionInfo(
        id: 'v1',
        versionNumber: 1,
        status: PlanVersionStatus.active,
        effectiveFrom: DateTime.utc(2024),
        startYear: 2024,
        endYear: 2025,
      );
      final plans = PropertyPlans(
        versions: [version],
        practicesByVersion: {
          'v1': [brush],
        },
      );
      final today = DateTime(2026, 11, 30);
      expect(plans.forYear(2026, today), isNull);
      final rows = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: plans.forYear(2026, today),
        plans: plans,
        entries: [
          _entry('a', DateTime.utc(2026, 3, 1), key: 'brush'),
          _entry('b', DateTime.utc(2026, 3, 2)),
        ],
      );
      expect(rows.map((r) => (r.isOutsidePlanYears, r.isUnplanned)), [
        (true, false),
        (false, true),
      ]);
      expect(rows.first.title, 'brush');
    });

    test('QA S02-19 AC18: outside-plan-years work never moves progress or '
        '3-of-7: the year\'s dashboard is the same with or without it', () {
      final version = PlanVersionInfo(
        id: 'v1',
        versionNumber: 1,
        status: PlanVersionStatus.active,
        effectiveFrom: DateTime.utc(2026),
        startYear: 2026,
      );
      final plans = PropertyPlans(
        versions: [version],
        practicesByVersion: {
          'v1': [brush, census],
        },
      );
      final plan = plans.forYear(2026, DateTime(2026, 11, 30))!;
      final base = [_entry('a', DateTime.utc(2026, 3, 1), key: 'brush')];
      final extra = [
        for (var i = 0; i < 5; i++)
          _entry(
            'c$i',
            DateTime.utc(2026, 4, i + 1),
            key: 'census',
            activity: Activity.census,
          ),
      ];
      YearDashboard build(List<EntryInfo> entries) => buildYearDashboard(
        year: 2026,
        today: DateTime(2026, 11, 30),
        plan: plan,
        entries: entries,
        savedPractice: plans.latestPractice,
      );
      final without = build(base);
      final withOutside = build([...base, ...extra]);
      expect(withOutside.outsidePlanYears.single.entries, hasLength(5));
      expect(without.outsidePlanYears, isEmpty);
      expect(
        withOutside.practices.map((p) => (p.status, p.progressLabel)),
        without.practices.map((p) => (p.status, p.progressLabel)),
      );
      expect(withOutside.threeOfSeven!.states, without.threeOfSeven!.states);
      expect(withOutside.unplanned, isEmpty);
      // Census is limited to 2027, so 2026's practices are brush alone,
      // and census stays "Not in plan" with 5 entries logged.
      expect(withOutside.practices.map((p) => p.practice.practiceKey), [
        'brush',
      ]);
      expect(withOutside.practices.single.status, PracticeStatus.done);
      expect(
        withOutside.threeOfSeven!.states[Activity.census],
        ActivityState.notInPlan,
      );
    });
  });

  group('QA S02-19 AC19: the owner\'s blocking list', () {
    test('QA S02-19 AC19: wildlife acres over total acres, or without a '
        'total, and zero or negative amounts still block with their '
        'messages', () {
      expect(
        wildlifeAcresError(totalAcres: '800', wildlifeAcres: '800.01'),
        "Wildlife acres can't be more than total acres",
      );
      expect(
        acreageErrors(totalAcres: '', wildlifeAcres: '10').total,
        totalAcresRequiredMessage,
      );
      expect(
        acreageErrors(totalAcres: '800', wildlifeAcres: '900').wildlife,
        "Wildlife acres can't be more than total acres",
      );
      expect(acresError('0'), 'Enter a number greater than 0');
      expect(acresError('-1'), 'Enter a number greater than 0');
      expect(entryAmountError('0'), 'Enter an amount greater than 0');
      expect(entryAmountError('-5'), 'Enter an amount greater than 0');
      expect(entryCostError('-0.01'), 'Enter a cost of 0 or more');
      expect(entryHoursError('-1'), 'Enter hours greater than 0');
    });

    test('QA S02-19 AC19: a new version\'s effective date and change note '
        '(S02-12) still block', () {
      final errors = validateNewVersion(
        effectiveFrom: null,
        previousEffectiveFrom: DateTime.utc(2026),
        changeNote: '  ',
        today: DateTime(2026, 11, 30),
      );
      expect(errors.isValid, isFalse);
      expect(errors.effectiveFrom, isNotNull);
      expect(errors.changeNote, isNotNull);
    });
  });
}
