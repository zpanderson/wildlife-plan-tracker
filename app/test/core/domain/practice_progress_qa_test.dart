import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

const key = 'brush';

PlannedPracticeInfo target(
  double? amount, {
  PracticeUnit unit = PracticeUnit.acres,
  String practiceKey = key,
}) => PlannedPracticeInfo(
  practiceKey: practiceKey,
  activity: Activity.habitatControl,
  description: 'Brush management',
  unit: unit,
  targetAmount: amount,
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
  group('labels and fraction (AC9, AC10)', () {
    test('QA S01-4 AC9: the fraction is the logged total over the target', () {
      final result = progress(target(60), [logged(25), logged(15)]);
      expect(result.fraction, closeTo(2 / 3, 1e-12));
      expect(result.year, 2026);
      expect(result.activityStatus, (
        activity: Activity.habitatControl,
        status: PracticeStatus.inProgress,
      ));
    });

    test('QA S01-4 AC9: unit labels are never made singular', () {
      expect(progress(target(2), [logged(1)]).progressLabel, '1 of 2 acres');
      expect(
        progress(target(1, unit: PracticeUnit.head), [
          logged(1, unit: PracticeUnit.head),
        ]).progressLabel,
        '1 of 1 head',
      );
      expect(
        progress(target(3, unit: PracticeUnit.miles), [
          logged(0.5, unit: PracticeUnit.miles),
        ]).progressLabel,
        '0.5 of 3 miles',
      );
      expect(
        progress(target(1, unit: PracticeUnit.each), [
          logged(1, unit: PracticeUnit.each),
        ]).progressLabel,
        // S08-9 (2026-12-21, Q283): `each` with no word reads "done".
        '1 of 1 done',
      );
      expect(
        progress(target(10, unit: PracticeUnit.hours), [
          logged(1, unit: PracticeUnit.hours),
        ]).progressLabel,
        '1 of 10 hours',
      );
    });

    test(
      'QA S01-4 AC10: far over the target is Done with the fraction 1.0',
      () {
        final result = progress(target(60), [logged(600)]);
        expect(result.status, PracticeStatus.done);
        expect(result.fraction, 1.0);
        expect(result.progressLabel, '600 of 60 acres');
      },
    );
  });

  group('no or zero amounts (AC11)', () {
    test('QA S01-4 AC11: an entry with an amount of 0 is In progress with a '
        'total of 0', () {
      final result = progress(target(60), [logged(0)]);
      expect(result.status, PracticeStatus.inProgress);
      expect(result.loggedTotal, 0);
      expect(result.fraction, 0);
      expect(result.progressLabel, '0 of 60 acres');
      expect(result.entryCountLabel, '1 entry');
    });
  });

  group('rounding (AC12)', () {
    test('QA S01-4 AC12: float sums that fall just short reach the target', () {
      final tenths = [for (var i = 0; i < 10; i++) logged(0.1)];
      final ten = progress(target(1), tenths);
      expect(ten.status, PracticeStatus.done);
      expect(ten.loggedTotal, 1.0);
      expect(ten.progressLabel, '1 of 1 acres');

      final small = progress(target(0.3), [logged(0.1), logged(0.2)]);
      expect(0.1 + 0.2 == 0.3, isFalse, reason: 'the float sum is 0.30000…04');
      expect(small.status, PracticeStatus.done);
      expect(small.progressLabel, '0.3 of 0.3 acres');

      final thirds = progress(target(1), [
        logged(1 / 3),
        logged(1 / 3),
        logged(1 / 3),
      ]);
      expect(thirds.status, PracticeStatus.done);
    });

    test('QA S01-4 AC12: the total is rounded once, after summing', () {
      final three = progress(target(0.01), [
        logged(0.004),
        logged(0.004),
        logged(0.004),
      ]);
      expect(three.loggedTotal, 0.01);
      expect(three.status, PracticeStatus.done);

      final one = progress(target(0.01), [logged(0.004)]);
      expect(one.loggedTotal, 0);
      expect(one.status, PracticeStatus.inProgress);
      expect(one.progressLabel, '0 of 0.01 acres');
    });

    test(
      'QA S01-4 AC12: labels show at most 2 decimals and group thousands',
      () {
        expect(
          progress(target(60), [logged(12.344)]).progressLabel,
          '12.34 of 60 acres',
        );
        expect(
          progress(target(60), [logged(12.346)]).progressLabel,
          '12.35 of 60 acres',
        );
        final short = progress(target(60), [logged(59.99)]);
        expect(short.status, PracticeStatus.inProgress);
        expect(short.progressLabel, '59.99 of 60 acres');
        final gallons = target(2000, unit: PracticeUnit.gallons);
        expect(
          progress(gallons, [
            logged(1250, unit: PracticeUnit.gallons),
            logged(0.5, unit: PracticeUnit.gallons),
          ]).progressLabel,
          '1,250.5 of 2,000 gallons',
        );
        expect(
          progress(target(2000000, unit: PracticeUnit.gallons), [
            logged(999999.99, unit: PracticeUnit.gallons),
            logged(0.01, unit: PracticeUnit.gallons),
          ]).progressLabel,
          '1,000,000 of 2,000,000 gallons',
        );
      },
    );
  });

  group('what is counted (AC13, AC14)', () {
    test('QA S01-4 AC13: Jan 1 and Dec 31 count; the days around the year do '
        'not', () {
      final result = progress(target(60), [
        logged(10, on: DateTime.utc(2025, 12, 31)),
        logged(1, on: DateTime.utc(2026, 1, 1)),
        logged(2, on: DateTime.utc(2026, 12, 31)),
        logged(10, on: DateTime.utc(2027, 1, 1)),
      ]);
      expect(result.loggedTotal, 3);
      expect(result.entryCount, 2);
    });

    test('QA S01-4 AC13: a deleted entry neither completes the practice nor '
        'counts as an entry', () {
      final result = progress(target(60), [
        logged(60, deletedAt: DateTime.utc(2026, 4, 1)),
      ]);
      expect(result.status, PracticeStatus.notStarted);
      expect(result.entryCount, 0);
      expect(result.entryCountLabel, 'No entries');
    });

    test('QA S01-4 AC14: an amount with no unit is not added but counts as '
        'work', () {
      final result = progress(target(60), [logged(60, unit: null)]);
      expect(result.loggedTotal, 0);
      expect(result.status, PracticeStatus.inProgress);
      expect(result.entryCount, 1);
    });

    test('QA S01-4 AC14: entries only in another unit never make it Done', () {
      final result = progress(target(60), [
        logged(1000, unit: PracticeUnit.miles),
        logged(1000, unit: PracticeUnit.hours),
      ]);
      expect(result.status, PracticeStatus.inProgress);
      expect(result.loggedTotal, 0);
      expect(result.entryCount, 2);
      expect(result.progressLabel, '0 of 60 acres');
    });
  });

  group('done marks (AC15, AC16)', () {
    final noTarget = target(null);

    test('QA S01-4 AC15: a mark with entries is Done and still shows the entry '
        'count', () {
      final result = progress(
        noTarget,
        [logged(null), logged(3)],
        completions: [const CompletionInfo(practiceKey: key, year: 2026)],
      );
      expect(result.status, PracticeStatus.done);
      expect(result.markedDone, isTrue);
      expect(result.entryCount, 2);
      expect(result.entryCountLabel, '2 entries');
      expect(result.fraction, isNull);
      expect(result.progressLabel, isNull);
    });

    test('QA S01-4 AC15: an undone mark next to an active one, or two active '
        'marks, still give Done', () {
      final undone = CompletionInfo(
        practiceKey: key,
        year: 2026,
        deletedAt: DateTime.utc(2026, 5, 1),
      );
      const active = CompletionInfo(practiceKey: key, year: 2026);
      expect(
        progress(noTarget, [], completions: [undone, active]).status,
        PracticeStatus.done,
      );
      expect(
        progress(noTarget, [], completions: [active, active]).status,
        PracticeStatus.done,
      );
    });

    test('QA S01-4 AC15: a 2027 mark or a mark on another key is not Done in '
        '2026', () {
      final result = progress(
        noTarget,
        [],
        completions: const [
          CompletionInfo(practiceKey: key, year: 2027),
          CompletionInfo(practiceKey: 'other', year: 2026),
        ],
      );
      expect(result.status, PracticeStatus.notStarted);
      expect(result.markedDone, isFalse);
    });

    test('QA S01-4 AC16: a mark does not lift a target practice that is just '
        'short of its target', () {
      final result = progress(
        target(60),
        [logged(59.99)],
        completions: const [CompletionInfo(practiceKey: key, year: 2026)],
      );
      expect(result.status, PracticeStatus.inProgress);
      expect(result.markedDone, isFalse);
      expect(result.canMarkDone, isFalse);
    });
  });

  test('QA S01-4: evaluatePractices with no practices, and with entries for '
      'no key', () {
    expect(
      evaluatePractices(practices: const [], year: 2026, entries: [logged(5)]),
      isEmpty,
    );
    final results = evaluatePractices(
      practices: [target(60)],
      year: 2026,
      entries: [logged(60, practiceKey: null), logged(10)],
    );
    expect(results.single.loggedTotal, 10);
    expect(results.single.entryCount, 1);
  });
}
