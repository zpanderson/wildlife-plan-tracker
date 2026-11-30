import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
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

List<ActivityStatus> metIn(int n) => [
  for (final activity in Activity.values.take(n)) s(activity, done),
];

void main() {
  group('met count (AC1, AC2)', () {
    test('QA S01-5 AC1: seven Done practices under one activity meet 1', () {
      final result = evaluate([
        for (var i = 0; i < 7; i++) s(Activity.habitatControl, done),
      ]);
      expect(result.metCount, 1);
      expect(result.minimumMet, isFalse);
    });

    test('QA S01-5 AC1: two Done habitat, one Done water and one In progress '
        'census meet 2 with 3 on track', () {
      final result = evaluate([
        s(Activity.habitatControl, done),
        s(Activity.habitatControl, done),
        s(Activity.supplementalWater, done),
        s(Activity.census, inProgress),
      ]);
      expect(result.metCount, 2);
      expect(result.onTrackCount, 3);
      expect(result.minimumMet, isFalse);
    });

    test('QA S01-5 AC2: exactly 3 met is the minimum, also with Not started '
        'activities alongside', () {
      final result = evaluate([
        ...metIn(3),
        s(Activity.supplementalFood, notStarted),
        s(Activity.census, notStarted),
      ]);
      expect(result.metCount, 3);
      expect(result.minimumMet, isTrue);
      expect(evaluate(metIn(2)).minimumMet, isFalse);
      expect(evaluate(metIn(4)).minimumMet, isTrue);
      expect(evaluate(metIn(7)).metCount, 7);
    });
  });

  group('activity states (AC3)', () {
    test('QA S01-5 AC3: the state comes from the best practice status, '
        'whatever the order', () {
      final result = evaluate([
        s(Activity.habitatControl, notStarted),
        s(Activity.habitatControl, done),
        s(Activity.erosionControl, inProgress),
        s(Activity.erosionControl, notStarted),
        s(Activity.predatorControl, done),
        s(Activity.predatorControl, inProgress),
        s(Activity.supplementalWater, notStarted),
      ]);
      expect(result.states, {
        Activity.habitatControl: ActivityState.met,
        Activity.erosionControl: ActivityState.inProgress,
        Activity.predatorControl: ActivityState.met,
        Activity.supplementalWater: ActivityState.notStarted,
        Activity.supplementalFood: ActivityState.notInPlan,
        Activity.supplementalShelter: ActivityState.notInPlan,
        Activity.census: ActivityState.notInPlan,
      });
      expect(result.states.keys.toList(), Activity.values);
    });

    test('QA S01-5 AC3: the states map cannot be changed', () {
      final result = evaluate([s(Activity.census, done)]);
      expect(
        () => result.states[Activity.census] = ActivityState.notInPlan,
        throwsUnsupportedError,
      );
    });

    test('QA S01-5 AC3: only Met and In progress are on track', () {
      expect(ActivityState.values.where((a) => a.isOnTrack), [
        ActivityState.met,
        ActivityState.inProgress,
      ]);
    });
  });

  test('QA S01-5 AC4: unplanned work under a third activity and under a '
      'planned one leaves the met count at 2', () {
    final plan = PlanVersionInfo(
      id: 'v1',
      versionNumber: 1,
      status: PlanVersionStatus.active,
      effectiveFrom: DateTime.utc(2026, 1, 1),
      startYear: 2026,
    );
    PlannedPracticeInfo practice(String key, Activity activity, double? t) =>
        PlannedPracticeInfo(
          practiceKey: key,
          activity: activity,
          description: key,
          unit: PracticeUnit.acres,
          targetAmount: t,
        );
    final all = [
      practice('burn', Activity.habitatControl, 10),
      practice('trough', Activity.supplementalWater, 10),
      practice('food', Activity.supplementalFood, 10),
    ];
    EntryInfo e(String id, Activity activity, {String? key, double? amount}) =>
        EntryInfo(
          id: id,
          activity: activity,
          startDate: DateTime.utc(2026, 4, 1),
          practiceKey: key,
          amount: amount,
          unit: PracticeUnit.acres,
        );
    final entries = [
      e('1', Activity.habitatControl, key: 'burn', amount: 10),
      e('2', Activity.supplementalWater, key: 'trough', amount: 10),
      // Unplanned: census (no practice), and food work with no key.
      e('3', Activity.census, amount: 100),
      e('4', Activity.supplementalFood, amount: 100),
      e('5', Activity.census, key: 'not-in-plan', amount: 100),
    ];
    final practices = practicesForYear(plan, all, 2026);
    final progress = evaluatePractices(
      practices: practices,
      year: 2026,
      entries: entries,
    );
    final classified = classifyEntries(
      year: 2026,
      practices: practices,
      entries: entries,
    );
    expect(classified.unplanned.map((g) => g.activity), [
      Activity.supplementalFood,
      Activity.census,
    ]);
    final result = evaluate([for (final p in progress) p.activityStatus]);
    expect(result.metCount, 2);
    expect(result.states[Activity.supplementalFood], ActivityState.notStarted);
    expect(result.states[Activity.census], ActivityState.notInPlan);
    expect(result.statusLine, 'Not met yet, 1 more needed');
  });

  group('status line (AC5)', () {
    test('QA S01-5 AC5: at the year boundary, Dec 31 is current and Jan 1 '
        'makes it past', () {
      expect(
        evaluate(metIn(2), today: DateTime(2026, 12, 31, 23, 59)).statusLine,
        'Not met yet, 1 more needed',
      );
      final jan1 = evaluate(metIn(2), today: DateTime(2027, 1, 1));
      expect(jan1.isPastYear, isTrue);
      expect(jan1.isCurrentYear, isFalse);
      expect(jan1.statusLine, 'Minimum not met');
      expect(
        evaluate(metIn(3), today: DateTime(2027, 1, 1)).statusLine,
        'Minimum met',
      );
    });

    test('QA S01-5 AC5: an empty plan in the current year needs 3 more', () {
      final result = evaluate(const []);
      expect(result.statusLine, 'Not met yet, 3 more needed');
      expect(evaluate(const [], year: 2020).statusLine, 'Minimum not met');
    });

    test(
      'QA S01-5 AC5: a future year reads as not met yet (handoff decision)',
      () {
        final result = evaluate(metIn(1), year: 2027);
        expect(result.isCurrentYear, isFalse);
        expect(result.isPastYear, isFalse);
        expect(result.statusLine, 'Not met yet, 2 more needed');
      },
    );
  });

  group('on-track warning (AC6, AC7)', () {
    final twoOnTrack = [
      s(Activity.habitatControl, done),
      s(Activity.census, inProgress),
      s(Activity.predatorControl, notStarted),
    ];

    test('QA S01-5 AC6: the warning starts at midnight on Oct 1', () {
      expect(
        evaluate(
          twoOnTrack,
          today: DateTime(2026, 9, 30, 23, 59, 59),
        ).showOnTrackWarning,
        isFalse,
      );
      expect(
        evaluate(twoOnTrack, today: DateTime(2026, 10, 1)).showOnTrackWarning,
        isTrue,
      );
      expect(
        evaluate(twoOnTrack, today: DateTime(2026, 11, 15)).showOnTrackWarning,
        isTrue,
      );
    });

    test('QA S01-5 AC6: on track counts activities, not practices', () {
      final result = evaluate([
        s(Activity.habitatControl, done),
        s(Activity.habitatControl, inProgress),
        s(Activity.supplementalWater, done),
        s(Activity.census, notStarted),
      ], today: DateTime(2026, 10, 1));
      expect(result.onTrackCount, 2);
      expect(result.showOnTrackWarning, isTrue);
    });

    test('QA S01-5 AC6: 3 Met and none In progress is on track', () {
      final result = evaluate(metIn(3), today: DateTime(2026, 12, 31));
      expect(result.onTrackCount, 3);
      expect(result.showOnTrackWarning, isFalse);
      expect(result.onTrackWarning, isNull);
    });

    test('QA S01-5 AC6: an empty plan from Oct 1 warns with 0 on track', () {
      final result = evaluate(const [], today: DateTime(2026, 10, 1));
      expect(result.showOnTrackWarning, isTrue);
      expect(
        result.onTrackWarning,
        'On track: 0 of 7 activities, with 3 months left in 2026. '
        'At least 3 are needed.',
      );
    });

    test(
      'QA S01-5 AC6: a year that just ended and a future year never warn',
      () {
        expect(
          evaluate(twoOnTrack, today: DateTime(2027, 1, 1)).showOnTrackWarning,
          isFalse,
        );
        expect(
          evaluate(
            twoOnTrack,
            year: 2027,
            today: DateTime(2026, 11, 1),
          ).showOnTrackWarning,
          isFalse,
        );
      },
    );

    test('QA S01-5 AC7 (changed by S02-17 AC1): the warning text for 0, 1 '
        'and 2 on track, and for another current year', () {
      String? text(List<ActivityStatus> statuses, DateTime today) =>
          evaluate(statuses, year: today.year, today: today).onTrackWarning;
      expect(
        text([s(Activity.census, inProgress)], DateTime(2026, 10, 1)),
        'On track: 1 of 7 activities, with 3 months left in 2026. '
        'At least 3 are needed.',
      );
      // S02-17 AC1 replaced the fixed "3 months left" (accepted for Sprint
      // 1 by the main session): the text counts the months left, the
      // current one included.
      expect(
        text(twoOnTrack, DateTime(2027, 11, 15)),
        'On track: 2 of 7 activities, with 2 months left in 2027. '
        'At least 3 are needed.',
      );
      expect(
        text(twoOnTrack, DateTime(2026, 12, 31)),
        'On track: 2 of 7 activities, with 1 month left in 2026. '
        'At least 3 are needed.',
      );
    });
  });
}
