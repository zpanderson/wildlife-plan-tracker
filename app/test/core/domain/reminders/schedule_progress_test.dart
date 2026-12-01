import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_progress.dart';

import 'reminder_fixtures.dart';

EntryInfo _entry(String key, DateTime date, double amount) => EntryInfo(
  id: 'e-$key-$date',
  activity: Activity.habitatControl,
  practiceKey: key,
  startDate: date,
  amount: amount,
  unit: PracticeUnit.acres,
);

void main() {
  group('S03-5: the progress ReminderSync gives the rules', () {
    test('S03-5: the year plan\'s practices match Home\'s dashboard', () {
      final plans = PropertyPlans(
        versions: [version()],
        practicesByVersion: {'v1': s033Practices},
      );
      final entries = [
        _entry('burn', DateTime.utc(2026, 2, 1), 40),
        _entry('brush', DateTime.utc(2026, 9, 1), 60),
        _entry('burn', DateTime.utc(2025, 2, 1), 200),
      ];
      final completions = [CompletionInfo(practiceKey: 'harvest', year: 2026)];
      final today = DateTime.utc(2026, 11, 29);
      final progress = scheduleProgress(
        plans: plans,
        year: 2026,
        today: today,
        entries: entries,
        completions: completions,
      );
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: plans.forYear(2026, today),
        entries: entries,
        completions: completions,
      );
      expect(
        {for (final p in progress) p.practice.practiceKey: p.status},
        {for (final p in dashboard.practices) p.practice.practiceKey: p.status},
      );
      final byKey = {for (final p in progress) p.practice.practiceKey: p};
      expect(byKey['burn']!.status, inProgress);
      expect(byKey['burn']!.loggedTotal, 40);
      expect(byKey['brush']!.status, done);
      expect(byKey['harvest']!.status, done);
      expect(byKey['water']!.status, notStarted);
    });

    test('S03-5: a practice only in a version that starts later in the '
        'year is measured against that version', () {
      final v2Burn = practice(
        'Prescribed burning',
        Activity.habitatControl,
        12,
        3,
        target: 50,
        key: 'burn',
      );
      final newPractice = practice(
        'Firebreaks',
        Activity.habitatControl,
        1,
        12,
        target: 10,
        key: 'firebreaks',
      );
      final plans = PropertyPlans(
        versions: [
          version(to: DateTime.utc(2026, 12, 15)),
          version(id: 'v2', number: 2, from: DateTime.utc(2026, 12, 16)),
        ],
        practicesByVersion: {
          'v1': [burn],
          'v2': [v2Burn, newPractice],
        },
      );
      final progress = scheduleProgress(
        plans: plans,
        year: 2026,
        today: DateTime.utc(2026, 11, 29),
        entries: [
          _entry('burn', DateTime.utc(2026, 3, 1), 50),
          _entry('firebreaks', DateTime.utc(2026, 6, 1), 10),
        ],
      );
      final byKey = {for (final p in progress) p.practice.practiceKey: p};
      // v1 counts for 2026 on Nov 29: Burning's target is 200.
      expect(byKey['burn']!.practice.targetAmount, 200);
      expect(byKey['burn']!.status, inProgress);
      // Firebreaks is only in v2: its own target, 10, is met.
      expect(byKey['firebreaks']!.status, done);
      expect(byKey.keys, ['burn', 'firebreaks']);
    });

    test('S03-5: no saved version gives no progress', () {
      expect(
        scheduleProgress(
          plans: PropertyPlans(
            versions: const [],
            practicesByVersion: const {},
          ),
          year: 2026,
          today: DateTime.utc(2026, 11, 29),
          entries: const [],
        ),
        isEmpty,
      );
    });
  });
}
