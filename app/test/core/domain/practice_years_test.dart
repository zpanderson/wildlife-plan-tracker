// S02-15: limiting a practice to certain plan years (PLN-6). The rule
// itself (`PlannedPracticeInfo.appliesInYear`) is S01-4's; these are the
// label, the editor's choices and check, and Review's advice.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

PlanVersionInfo plan(int startYear, int? endYear) => PlanVersionInfo(
  id: 'v1',
  versionNumber: 1,
  status: PlanVersionStatus.active,
  effectiveFrom: DateTime.utc(startYear),
  startYear: startYear,
  endYear: endYear,
);

PlannedPracticeInfo brush(List<int> years) => PlannedPracticeInfo(
  practiceKey: 'k1',
  activity: Activity.habitatControl,
  description: 'Brush management',
  unit: PracticeUnit.acres,
  years: years,
);

void main() {
  group('formatPracticeYears (AC5)', () {
    test(
      'S02-15 AC5: [2028, 2025, 2026] gives "Only in 2025, 2026 and 2028"',
      () {
        expect(
          formatPracticeYears([2028, 2025, 2026]),
          'Only in 2025, 2026 and 2028',
        );
      },
    );

    test('S02-15 AC5: [2027] gives "Only in 2027", and [] gives null', () {
      expect(formatPracticeYears([2027]), 'Only in 2027');
      expect(formatPracticeYears(const []), isNull);
    });

    test('S02-15 AC5: two years read "Only in 2027 and 2029"; more than three are not capped', () {
      expect(formatPracticeYears([2029, 2027]), 'Only in 2027 and 2029');
      expect(
        formatPracticeYears([2030, 2024, 2026, 2028, 2025]),
        'Only in 2024, 2025, 2026, 2028 and 2030',
      );
      expect(formatPracticeYears([2027, 2027]), 'Only in 2027');
    });
  });

  group('The editor\'s year chips (AC1, AC2)', () {
    test('S02-15 AC1: a 2024–2028 plan offers 2024 to 2028', () {
      expect(
        practiceYearChoices(startYear: 2024, endYear: 2028, currentYear: 2026),
        [2024, 2025, 2026, 2027, 2028],
      );
    });

    test('S02-15 AC2: an ongoing plan starting in 2026, in 2026, offers 2026 to 2031', () {
      expect(
        practiceYearChoices(startYear: 2026, endYear: null, currentYear: 2026),
        [2026, 2027, 2028, 2029, 2030, 2031],
      );
    });

    test('S02-15 AC2: a later year already saved on the practice is added, in order', () {
      expect(
        practiceYearChoices(
          startYear: 2026,
          endYear: null,
          currentYear: 2026,
          saved: [2035, 2027],
        ),
        [2026, 2027, 2028, 2029, 2030, 2031, 2035],
      );
      // A saved year outside a fixed plan's years shows too, so it can be
      // unselected (AC7's practice limited to 2030 under 2024–2028).
      expect(
        practiceYearChoices(
          startYear: 2024,
          endYear: 2028,
          currentYear: 2026,
          saved: [2030],
        ),
        [2024, 2025, 2026, 2027, 2028, 2030],
      );
    });

    test('S02-15 AC2: an ongoing plan that started earlier runs to the current year + 5; one starting later offers at least its start year', () {
      expect(
        practiceYearChoices(startYear: 2024, endYear: null, currentYear: 2026),
        [for (var y = 2024; y <= 2031; y++) y],
      );
      expect(
        practiceYearChoices(startYear: 2033, endYear: null, currentYear: 2026),
        [2033],
      );
    });
  });

  group('"Choose at least one year" (AC3)', () {
    test('S02-15 AC3: "Every plan year" off with no year is an error; one year, or the switch on, is valid', () {
      expect(
        practiceYearsError(everyYear: false, selected: const []),
        'Choose at least one year',
      );
      expect(practiceYearsError(everyYear: false, selected: [2027]), isNull);
      expect(practiceYearsError(everyYear: true, selected: const []), isNull);
    });
  });

  group('Years outside the plan years (AC7)', () {
    test('S02-15 AC7: a practice limited to [2030] under a 2024–2028 plan gets the caution Recommendation, with no link', () {
      final advice = practiceYearsAdvice(brush([2030]), plan(2024, 2028));
      expect(
        advice,
        const Advice.recommendation(
          'Brush management is limited to 2030, outside the plan years, so '
          "it won't apply in any year. Edit the practice or change the plan "
          'years.',
        ),
      );
      expect(advice!.level, AdviceLevel.caution);
      expect(advice.kind, AdviceKind.recommendation);
      expect(advice.referenceId, isNull);
      expect(advice.link, isNull);
    });

    test('S02-15 AC7: and the practice applies in no year (S01-4 AC2)', () {
      final practice = brush([2030]);
      final version = plan(2024, 2028);
      for (var year = 2020; year <= 2035; year++) {
        expect(practice.appliesInYear(year, plan: version), isFalse);
      }
    });

    test('S02-15 AC7: several years outside are joined; one year inside, or every year, gives no advice', () {
      expect(
        practiceYearsAdvice(brush([2030, 2029]), plan(2024, 2028))?.text,
        startsWith('Brush management is limited to 2029 and 2030, outside'),
      );
      expect(
        practiceYearsAdvice(brush([2028, 2030]), plan(2024, 2028)),
        isNull,
      );
      expect(practiceYearsAdvice(brush(const []), plan(2024, 2028)), isNull);
    });

    test('S02-15 AC7: under an ongoing plan, only years before its start are outside', () {
      expect(practiceYearsAdvice(brush([2025]), plan(2026, null)), isNotNull);
      expect(practiceYearsAdvice(brush([2040]), plan(2026, null)), isNull);
    });
  });
}
