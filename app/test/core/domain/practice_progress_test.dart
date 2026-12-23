import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

const key = 'brush';

PlannedPracticeInfo brush({
  double? target = 60,
  PracticeUnit unit = PracticeUnit.acres,
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: Activity.habitatControl,
  description: 'Brush management',
  unit: unit,
  targetAmount: target,
);

var _ids = 0;

EntryInfo logged(
  double? amount, {
  DateTime? on,
  String? practiceKey = key,
  PracticeUnit? unit = PracticeUnit.acres,
  DateTime? deletedAt,
}) => EntryInfo(
  id: 'e${_ids++}',
  activity: Activity.habitatControl,
  startDate: on ?? DateTime.utc(2026, 3, 14),
  practiceKey: practiceKey,
  amount: amount,
  unit: unit,
  deletedAt: deletedAt,
);

PracticeProgress progress(
  PlannedPracticeInfo practice,
  List<EntryInfo> entries, {
  int year = 2026,
  List<CompletionInfo> completions = const [],
}) => evaluatePractice(
  practice: practice,
  year: year,
  entries: entries,
  completions: completions,
);

void main() {
  test('PracticeStatus labels match the shared labels table', () {
    expect(PracticeStatus.values.map((s) => s.label), [
      'Not started',
      'In progress',
      'Done',
    ]);
  });

  group('practice with a target', () {
    test('S01-4 AC9: 25 + 15 of 60 acres is In progress, "40 of 60 acres"', () {
      final result = progress(brush(), [logged(25), logged(15)]);
      expect(result.status, PracticeStatus.inProgress);
      expect(result.loggedTotal, 40);
      expect(result.fraction, 40 / 60);
      expect(result.progressLabel, '40 of 60 acres');
      expect(result.entryCount, 2);
    });

    test('S01-4 AC10: exactly 60 is Done, "60 of 60 acres"', () {
      final result = progress(brush(), [logged(25), logged(35)]);
      expect(result.status, PracticeStatus.done);
      expect(result.progressLabel, '60 of 60 acres');
      expect(result.fraction, 1.0);
    });

    test('S01-4 AC10: 75 is Done, "75 of 60 acres", fraction capped at 1', () {
      final result = progress(brush(), [logged(50), logged(25)]);
      expect(result.status, PracticeStatus.done);
      expect(result.loggedTotal, 75);
      expect(result.progressLabel, '75 of 60 acres');
      expect(result.fraction, 1.0);
    });

    test(
      'S01-4 AC11: no entries is Not started, "0 of 60 acres", fraction 0',
      () {
        final result = progress(brush(), []);
        expect(result.status, PracticeStatus.notStarted);
        expect(result.progressLabel, '0 of 60 acres');
        expect(result.fraction, 0);
        expect(result.entryCount, 0);
      },
    );

    test('S01-4 AC11: one entry with no amount is In progress with 0', () {
      final result = progress(brush(), [logged(null)]);
      expect(result.status, PracticeStatus.inProgress);
      expect(result.loggedTotal, 0);
      expect(result.progressLabel, '0 of 60 acres');
    });

    test('S01-4 AC12: 0.7 + 0.1 against 0.8 is Done (rounded to 2 places)', () {
      final result = progress(brush(target: 0.8), [logged(0.7), logged(0.1)]);
      expect(0.7 + 0.1 < 0.8, isTrue, reason: 'the float sum is 0.7999…');
      expect(result.status, PracticeStatus.done);
      expect(result.loggedTotal, 0.8);
      expect(result.progressLabel, '0.8 of 0.8 acres');
    });

    test('S01-4 AC12: 12.5 + 0.25 of 60 gives "12.75 of 60 acres"', () {
      final result = progress(brush(), [logged(12.5), logged(0.25)]);
      expect(result.progressLabel, '12.75 of 60 acres');
      expect(result.status, PracticeStatus.inProgress);
    });

    test('S01-4 AC12: 1250 of 2000 gallons gives "1,250 of 2,000 gallons"', () {
      final water = brush(target: 2000, unit: PracticeUnit.gallons);
      final result = progress(water, [
        logged(1250, unit: PracticeUnit.gallons),
      ]);
      expect(result.progressLabel, '1,250 of 2,000 gallons');
    });

    test(
      'S01-4 AC13: 2025 entries, deleted entries and other keys are ignored',
      () {
        final result = progress(brush(), [
          logged(30, on: DateTime.utc(2025, 12, 31)),
          logged(30, on: DateTime.utc(2027, 1, 1)),
          logged(30, deletedAt: DateTime.utc(2026, 4, 1)),
          logged(30, practiceKey: 'other'),
          logged(30, practiceKey: null),
          logged(10),
        ]);
        expect(result.loggedTotal, 10);
        expect(result.entryCount, 1);
        expect(result.status, PracticeStatus.inProgress);
        expect(result.progressLabel, '10 of 60 acres');

        final none = progress(brush(), [
          logged(60, on: DateTime.utc(2025, 6, 1)),
          logged(60, deletedAt: DateTime.utc(2026, 4, 1)),
          logged(60, practiceKey: 'other'),
        ]);
        expect(none.status, PracticeStatus.notStarted);
        expect(none.entryCount, 0);
      },
    );

    test(
      'S01-4 AC14: an amount in another unit is not added but counts as work',
      () {
        final result = progress(brush(), [
          logged(80, unit: PracticeUnit.miles),
        ]);
        expect(result.loggedTotal, 0);
        expect(result.status, PracticeStatus.inProgress);
        expect(result.entryCount, 1);
        expect(result.progressLabel, '0 of 60 acres');

        final mixed = progress(brush(), [
          logged(80, unit: PracticeUnit.miles),
          logged(20),
        ]);
        expect(mixed.loggedTotal, 20);
      },
    );

    test('S01-4 AC16: a manual done mark is ignored with a target', () {
      final marks = [const CompletionInfo(practiceKey: key, year: 2026)];
      final none = progress(brush(), [], completions: marks);
      expect(none.status, PracticeStatus.notStarted);
      expect(none.markedDone, isFalse);
      expect(none.canMarkDone, isFalse);
      final some = progress(brush(), [logged(40)], completions: marks);
      expect(some.status, PracticeStatus.inProgress);
      final full = progress(brush(), [logged(60)], completions: marks);
      expect(full.status, PracticeStatus.done);
    });
  });

  group('practice without a target', () {
    for (final target in [null, 0.0]) {
      final noTarget = brush(target: target);

      test(
        'S01-4 AC15: target $target, no entries and no mark is Not started',
        () {
          final result = progress(noTarget, []);
          expect(result.status, PracticeStatus.notStarted);
          expect(result.hasTarget, isFalse);
          expect(result.canMarkDone, isTrue);
          expect(result.fraction, isNull);
          expect(result.progressLabel, isNull);
          expect(result.entryCount, 0);
          expect(result.entryCountLabel, 'No entries');
        },
      );

      test(
        'S01-4 AC15: target $target, one entry and no mark is In progress',
        () {
          final result = progress(noTarget, [logged(null)]);
          expect(result.status, PracticeStatus.inProgress);
          expect(result.entryCount, 1);
          expect(result.entryCountLabel, '1 entry');
        },
      );

      test('S01-4 AC15: target $target, marked done for 2026 is Done', () {
        final result = progress(
          noTarget,
          [],
          completions: [const CompletionInfo(practiceKey: key, year: 2026)],
        );
        expect(result.status, PracticeStatus.done);
        expect(result.markedDone, isTrue);
        expect(result.entryCountLabel, 'No entries');
      });

      test('S01-4 AC15: target $target, a 2025 mark is not Done in 2026', () {
        final marks = [const CompletionInfo(practiceKey: key, year: 2025)];
        expect(
          progress(noTarget, [], completions: marks).status,
          PracticeStatus.notStarted,
        );
        expect(
          progress(noTarget, [logged(null)], completions: marks).status,
          PracticeStatus.inProgress,
        );
        expect(
          progress(noTarget, [], year: 2025, completions: marks).status,
          PracticeStatus.done,
        );
      });
    }

    test('S01-4 AC15: the entry count text covers 0, 1 and n entries', () {
      final noTarget = brush(target: null);
      expect(progress(noTarget, []).entryCountLabel, 'No entries');
      expect(progress(noTarget, [logged(null)]).entryCountLabel, '1 entry');
      expect(
        progress(noTarget, [
          logged(null),
          logged(2),
          logged(null),
        ]).entryCountLabel,
        '3 entries',
      );
    });

    test('an undone (deleted) mark or one for another key does not count', () {
      final result = progress(
        brush(target: null),
        [],
        completions: [
          CompletionInfo(
            practiceKey: key,
            year: 2026,
            deletedAt: DateTime.utc(2026, 5, 1),
          ),
          const CompletionInfo(practiceKey: 'other', year: 2026),
        ],
      );
      expect(result.status, PracticeStatus.notStarted);
      expect(result.markedDone, isFalse);
    });
  });

  test('evaluatePractices evaluates each practice in order', () {
    final a = brush();
    final b = PlannedPracticeInfo(
      practiceKey: 'counts',
      activity: Activity.census,
      description: 'Spotlight counts',
      unit: PracticeUnit.each,
    );
    final results = evaluatePractices(
      practices: [b, a],
      year: 2026,
      entries: [
        logged(60),
        logged(null, practiceKey: 'counts'),
      ],
      completions: const [],
    );
    expect(results.map((r) => r.practice.practiceKey), ['counts', 'brush']);
    expect(results.map((r) => r.status), [
      PracticeStatus.inProgress,
      PracticeStatus.done,
    ]);
    expect(results.last.activityStatus, (
      activity: Activity.habitatControl,
      status: PracticeStatus.done,
    ));
  });

  group('S13-1: entries counted once', () {
    final entries = [
      logged(40).countedAs((adds: 40, again: false)),
      logged(40).countedAs((adds: 0, again: true)),
    ];

    test('S13-1: the total is what they add, and the label says how many '
        'entries there are', () {
      final result = progress(brush(), entries);
      expect(result.loggedTotal, 40);
      expect(result.status, PracticeStatus.inProgress);
      expect(result.entryCount, 2);
      expect(result.progressLabel, '40 of 60 acres · 2 entries');
    });

    test('S13-1: with no place worked again, the label is as it was', () {
      final result = progress(brush(), [entries.first, logged(5)]);
      expect(result.progressLabel, '45 of 60 acres');
      expect(
        progress(brush(), [logged(40), logged(40)]).progressLabel,
        '80 of 60 acres',
      );
    });

    test('S13-1: work in another unit, or another year, says nothing of '
        'entries', () {
      final feet = logged(
        9,
        unit: PracticeUnit.miles,
      ).countedAs((adds: 0, again: true));
      final before = logged(
        9,
        on: DateTime.utc(2025, 12, 31),
      ).countedAs((adds: 0, again: true));
      expect(
        progress(brush(), [entries.first, feet, before]).progressLabel,
        '40 of 60 acres',
      );
    });
  });
}
