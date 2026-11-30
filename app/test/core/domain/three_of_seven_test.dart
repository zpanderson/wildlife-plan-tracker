import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';

const done = PracticeStatus.done;
const inProgress = PracticeStatus.inProgress;
const notStarted = PracticeStatus.notStarted;

ActivityStatus s(Activity activity, PracticeStatus status) =>
    (activity: activity, status: status);

ThreeOfSeven evaluate(
  List<ActivityStatus> statuses, {
  int year = 2026,
  DateTime? today,
}) => evaluateThreeOfSeven(
  year: year,
  today: today ?? DateTime(2026, 6, 1),
  statuses: statuses,
);

void main() {
  group('met count', () {
    test('S01-5 AC1: two Done habitat practices and one Done water practice '
        'meet 2, not 3', () {
      final result = evaluate([
        s(Activity.habitatControl, done),
        s(Activity.habitatControl, done),
        s(Activity.supplementalWater, done),
      ]);
      expect(result.metCount, 2);
      expect(result.minimumMet, isFalse);
    });

    test('S01-5 AC2: Done under habitat, water and census meets 3', () {
      final result = evaluate([
        s(Activity.habitatControl, done),
        s(Activity.supplementalWater, done),
        s(Activity.census, done),
      ]);
      expect(result.metCount, 3);
      expect(result.minimumMet, isTrue);
    });
  });

  test('S01-5 AC3: each of the 7 activities gets a state', () {
    final result = evaluate([
      // Met: one Done among others.
      s(Activity.habitatControl, notStarted),
      s(Activity.habitatControl, done),
      s(Activity.habitatControl, inProgress),
      // In progress: none Done, one In progress.
      s(Activity.predatorControl, notStarted),
      s(Activity.predatorControl, inProgress),
      // Not started: all Not started.
      s(Activity.supplementalWater, notStarted),
      s(Activity.supplementalWater, notStarted),
      s(Activity.census, done),
    ]);
    expect(result.states.keys, Activity.values);
    expect(result.states, {
      Activity.habitatControl: ActivityState.met,
      Activity.erosionControl: ActivityState.notInPlan,
      Activity.predatorControl: ActivityState.inProgress,
      Activity.supplementalWater: ActivityState.notStarted,
      Activity.supplementalFood: ActivityState.notInPlan,
      Activity.supplementalShelter: ActivityState.notInPlan,
      Activity.census: ActivityState.met,
    });
    expect(ActivityState.values.map((a) => a.label), [
      'Met',
      'In progress',
      'Not started',
      'Not in plan',
    ]);
  });

  test('S01-5 AC3: with no practices, every activity is Not in plan', () {
    final result = evaluate([]);
    expect(result.states.values.toSet(), {ActivityState.notInPlan});
    expect(result.states, hasLength(7));
    expect(result.metCount, 0);
  });

  test('S01-5 AC4: unplanned entries under a third activity do not count', () {
    PlannedPracticeInfo practice(String key, Activity activity) =>
        PlannedPracticeInfo(
          practiceKey: key,
          activity: activity,
          description: key,
          unit: PracticeUnit.each,
        );
    final practices = [
      practice('burn', Activity.habitatControl),
      practice('trough', Activity.supplementalWater),
    ];
    final day = DateTime.utc(2026, 4, 1);
    final entries = [
      EntryInfo(
        id: 'e1',
        activity: Activity.habitatControl,
        startDate: day,
        practiceKey: 'burn',
      ),
      EntryInfo(
        id: 'e2',
        activity: Activity.supplementalWater,
        startDate: day,
        practiceKey: 'trough',
      ),
      // Unplanned census work: no key, and a key that is not in the plan.
      EntryInfo(id: 'e3', activity: Activity.census, startDate: day),
      EntryInfo(
        id: 'e4',
        activity: Activity.census,
        startDate: day,
        practiceKey: 'retired',
      ),
    ];
    final progress = evaluatePractices(
      practices: practices,
      year: 2026,
      entries: entries,
      completions: const [
        CompletionInfo(practiceKey: 'burn', year: 2026),
        CompletionInfo(practiceKey: 'trough', year: 2026),
      ],
    );
    final classified = classifyEntries(
      year: 2026,
      practices: practices,
      entries: entries,
    );
    expect(classified.unplanned.single.activity, Activity.census);

    final result = evaluate([for (final p in progress) p.activityStatus]);
    expect(result.metCount, 2);
    expect(result.states[Activity.census], ActivityState.notInPlan);
    expect(result.minimumMet, isFalse);
  });

  group('status line', () {
    List<ActivityStatus> metIn(int n) => [
      for (final activity in Activity.values.take(n)) s(activity, done),
    ];

    test('S01-5 AC5: 3 or more met gives "Minimum met"', () {
      for (final n in [3, 4, 7]) {
        expect(evaluate(metIn(n)).statusLine, 'Minimum met');
        expect(evaluate(metIn(n), year: 2025).statusLine, 'Minimum met');
      }
    });

    test('S01-5 AC5: current year with fewer than 3 gives "Not met yet"', () {
      expect(evaluate(metIn(2)).statusLine, 'Not met yet, 1 more needed');
      expect(evaluate(metIn(1)).statusLine, 'Not met yet, 2 more needed');
      expect(evaluate(metIn(0)).statusLine, 'Not met yet, 3 more needed');
    });

    test('S01-5 AC5: past year with fewer than 3 gives "Minimum not met"', () {
      for (final n in [0, 1, 2]) {
        expect(evaluate(metIn(n), year: 2025).statusLine, 'Minimum not met');
      }
    });
  });

  group('on-track warning', () {
    final twoOnTrack = [
      s(Activity.habitatControl, done),
      s(Activity.census, inProgress),
      s(Activity.predatorControl, notStarted),
    ];
    final threeOnTrack = [
      s(Activity.habitatControl, done),
      s(Activity.supplementalWater, done),
      s(Activity.census, inProgress),
    ];

    test('S01-5 AC6: 2026-09-30 with 0 on track gives no warning', () {
      final result = evaluate([
        s(Activity.census, notStarted),
      ], today: DateTime(2026, 9, 30));
      expect(result.onTrackCount, 0);
      expect(result.showOnTrackWarning, isFalse);
      expect(result.onTrackWarning, isNull);
    });

    test(
      'S01-5 AC6: 2026-10-01 with 2 on track (1 Met, 1 In progress) warns',
      () {
        final result = evaluate(twoOnTrack, today: DateTime(2026, 10, 1));
        expect(result.onTrackCount, 2);
        expect(result.showOnTrackWarning, isTrue);
      },
    );

    test(
      'S01-5 AC6: 2026-10-01 with 3 on track (2 Met, 1 In progress) does not',
      () {
        final result = evaluate(threeOnTrack, today: DateTime(2026, 10, 1));
        expect(result.onTrackCount, 3);
        expect(result.showOnTrackWarning, isFalse);
      },
    );

    test('S01-5 AC6: 2026-12-31 with 2 on track warns', () {
      final result = evaluate(twoOnTrack, today: DateTime(2026, 12, 31));
      expect(result.showOnTrackWarning, isTrue);
    });

    test('S01-5 AC6: a past year never warns', () {
      for (final today in [
        DateTime(2026, 10, 1),
        DateTime(2026, 12, 31),
        DateTime(2027, 11, 15),
      ]) {
        final result = evaluate(twoOnTrack, year: 2025, today: today);
        expect(result.showOnTrackWarning, isFalse, reason: '$today');
        expect(result.onTrackWarning, isNull);
      }
      expect(
        evaluate(
          [],
          year: 2025,
          today: DateTime(2026, 10, 1),
        ).showOnTrackWarning,
        isFalse,
      );
    });

    // S02-17 AC1 replaces AC7's fixed "3 months left": in October the text
    // is unchanged, and S02-17's group below covers November and December.
    test('S01-5 AC7 (changed by S02-17 AC1): the warning text for 2026 with '
        '2 on track on Oct 1 says "3 months left"', () {
      final result = evaluate(twoOnTrack, today: DateTime(2026, 10, 1));
      expect(
        result.onTrackWarning,
        'On track: 2 of 7 activities, with 3 months left in 2026. '
        'At least 3 are needed.',
      );
    });
  });

  group('months left (S02-17)', () {
    final twoOnTrack = [
      s(Activity.habitatControl, done),
      s(Activity.census, inProgress),
      s(Activity.predatorControl, notStarted),
    ];

    String text(String monthsLeft) =>
        'On track: 2 of 7 activities, with $monthsLeft left in 2026. '
        'At least 3 are needed.';

    test('S02-17 AC1: with 2 on track, October says "3 months left", '
        'November "2 months left" and December "1 month left"', () {
      final expected = {
        DateTime(2026, 10, 1): text('3 months'),
        DateTime(2026, 10, 31): text('3 months'),
        DateTime(2026, 11, 1): text('2 months'),
        DateTime(2026, 11, 30): text('2 months'),
        DateTime(2026, 12, 1): text('1 month'),
        DateTime(2026, 12, 31): text('1 month'),
      };
      for (final MapEntry(key: today, value: warning) in expected.entries) {
        final result = evaluate(twoOnTrack, today: today);
        expect(result.showOnTrackWarning, isTrue, reason: '$today');
        expect(result.onTrackWarning, warning, reason: '$today');
      }
      expect(
        evaluate(twoOnTrack, today: DateTime(2026, 12, 31)).onTrackWarning,
        'On track: 2 of 7 activities, with 1 month left in 2026. '
        'At least 3 are needed.',
      );
    });

    test('S02-17 AC1: the counting ignores the time of day', () {
      expect(
        evaluate(
          twoOnTrack,
          today: DateTime(2026, 10, 31, 23, 59, 59),
        ).onTrackWarning,
        text('3 months'),
      );
      expect(
        evaluate(twoOnTrack, today: DateTime(2026, 12, 1, 0, 0)).onTrackWarning,
        text('1 month'),
      );
    });

    test('S02-17 AC1: S01-5 AC6 is unchanged: no warning before Oct 1, with '
        '3 on track, or for a past year', () {
      expect(
        evaluate(twoOnTrack, today: DateTime(2026, 9, 30)).onTrackWarning,
        isNull,
      );
      expect(
        evaluate([
          s(Activity.habitatControl, done),
          s(Activity.supplementalWater, inProgress),
          s(Activity.census, inProgress),
        ], today: DateTime(2026, 11, 15)).onTrackWarning,
        isNull,
      );
      expect(
        evaluate(
          twoOnTrack,
          year: 2025,
          today: DateTime(2026, 12, 1),
        ).onTrackWarning,
        isNull,
      );
    });

    test('S02-17 AC1: a plan with no practices in December warns with 0 on '
        'track and "1 month left"', () {
      expect(
        evaluate(const [], today: DateTime(2026, 12, 15)).onTrackWarning,
        'On track: 0 of 7 activities, with 1 month left in 2026. '
        'At least 3 are needed.',
      );
    });

    test('S02-17 AC1 (S02-19 AC7): the on-track advice is still a caution '
        'Recommendation based on the 3-of-7 rule, with the counted text', () {
      for (final today in [
        DateTime(2026, 10, 1),
        DateTime(2026, 11, 30),
        DateTime(2026, 12, 1),
      ]) {
        final result = evaluate(twoOnTrack, today: today);
        final advice = result.onTrackAdvice!;
        expect(advice.kind, AdviceKind.recommendation);
        expect(advice.level, AdviceLevel.caution);
        expect(advice.referenceId, ReferenceIds.threeOfSevenRule);
        expect(advice.text, result.onTrackWarning);
      }
      expect(
        evaluate(twoOnTrack, today: DateTime(2026, 11, 30)).onTrackAdvice!.text,
        text('2 months'),
      );
    });

    test('S02-17 AC2: monthsLeftInYear returns 13 - the month: 3 in '
        'October, 1 in December, 12 in January', () {
      expect(monthsLeftInYear(DateTime(2026, 10, 15)), 3);
      expect(monthsLeftInYear(DateTime(2026, 12, 31)), 1);
      expect(monthsLeftInYear(DateTime(2026, 1, 1)), 12);
      for (var month = 1; month <= 12; month++) {
        expect(monthsLeftInYear(DateTime(2026, month)), 13 - month);
        expect(monthsLeftInYear(DateTime.utc(2026, month, 28)), 13 - month);
      }
      expect(monthsLeftInYear(DateTime(2028, 2, 29)), 11);
      expect(monthsLeftInYear(DateTime(2026, 12, 31, 23, 59, 59)), 1);
    });

    test('S02-17 AC1: monthsLeftLabel gives "3 months", "2 months" and '
        '"1 month"', () {
      expect(monthsLeftLabel(3), '3 months');
      expect(monthsLeftLabel(2), '2 months');
      expect(monthsLeftLabel(1), '1 month');
      expect(monthsLeftLabel(12), '12 months');
    });
  });
}
