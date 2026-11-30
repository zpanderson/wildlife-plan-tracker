// QA round 6a for S02-17 (schedule rules): every window against an
// independent oracle, the year-end wrap with each year's own progress, and
// the time zone (the functions read the local date's own fields). Run these
// once with TZ=America/Chicago too.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/schedule.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

PlanVersionInfo _version({int startYear = 2026, int? endYear}) =>
    PlanVersionInfo(
      id: 'v1',
      versionNumber: 1,
      status: PlanVersionStatus.active,
      effectiveFrom: DateTime.utc(startYear),
      startYear: startYear,
      endYear: endYear,
    );

PlannedPracticeInfo _practice(
  String key,
  Activity activity,
  int start,
  int end, {
  double? target,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: key,
  unit: PracticeUnit.acres,
  targetAmount: target,
  years: years,
  window: TimingWindow(start, end),
);

/// All 144 windows, one practice each, in an order that mixes activities
/// (plan order is this list's order).
List<PlannedPracticeInfo> _everyWindow() => [
  for (var i = 0; i < 144; i++)
    _practice(
      'w${(i ~/ 12) + 1}-${(i % 12) + 1}',
      Activity.values[(i * 5) % Activity.values.length],
      (i ~/ 12) + 1,
      (i % 12) + 1,
    ),
];

/// The oracle: the day a window ends in [year], written without
/// `periodsInYear`: Dec 31 for any window that holds December (every
/// wrapping and year-round window does), else the last day of its end
/// month.
DateTime _oracleEnd(TimingWindow w, int year) {
  final holdsDecember = w.startMonth <= w.endMonth
      ? w.endMonth == 12
      : true; // a wrapping window runs from its start month to December
  return holdsDecember
      ? DateTime.utc(year, 12, 31)
      : DateTime.utc(year, w.endMonth + 1, 0);
}

/// The oracle for a month: in the window, written without `containsMonth`.
bool _oracleHolds(TimingWindow w, int month) => w.startMonth <= w.endMonth
    ? month >= w.startMonth && month <= w.endMonth
    : month >= w.startMonth || month <= w.endMonth;

Iterable<DateTime> _days(int year) sync* {
  for (
    var d = DateTime.utc(year);
    d.year == year;
    d = d.add(const Duration(days: 1))
  ) {
    yield DateTime(d.year, d.month, d.day);
  }
}

void main() {
  group('QA S02-17 overdue practices, every window', () {
    final practices = _everyWindow();
    final plan = _version(startYear: 2026);

    test('QA S02-17 AC6 AC7 AC9: for all 144 windows on every day of 2026, '
        '2027 and 2028, a practice is overdue exactly when its window ended '
        'before today, with the oracle\'s windowEndedOn, oldest first then '
        'plan order', () {
      for (final year in [2026, 2027, 2028]) {
        final progress = progressByKey(
          evaluatePractices(
            practices: practices,
            year: year,
            entries: const [],
            completions: const [],
          ),
        );
        for (final day in _days(year)) {
          // The last second of the day too: the time of day is ignored.
          for (final today in [
            day,
            DateTime(day.year, day.month, day.day, 23, 59, 59),
          ]) {
            final got = overduePractices(
              today: today,
              version: plan,
              practices: practices,
              progress: progress,
            );
            final expected = [
              for (final p in practices)
                if (_oracleEnd(
                  p.window,
                  year,
                ).isBefore(DateTime.utc(day.year, day.month, day.day)))
                  p,
            ];
            // A stable sort by end day keeps plan order on ties.
            final order = [for (final (i, p) in expected.indexed) (i, p)]
              ..sort((a, b) {
                final byEnd = _oracleEnd(
                  a.$2.window,
                  year,
                ).compareTo(_oracleEnd(b.$2.window, year));
                return byEnd != 0 ? byEnd : a.$1.compareTo(b.$1);
              });
            expect(got.map((o) => o.practice.practiceKey).toList(), [
              for (final (_, p) in order) p.practiceKey,
            ], reason: '$today');
            for (final o in got) {
              expect(
                o.windowEndedOn,
                _oracleEnd(o.practice.window, year),
                reason: '${o.practice.practiceKey} on $today',
              );
              expect(o.windowEndedOn.isUtc, isTrue);
              expect(o.status, PracticeStatus.notStarted);
            }
          }
        }
      }
    });

    test('QA S02-17 AC7: on Jan 1 nothing is overdue; on Dec 31 every window '
        'without December is (66 of 144), and none that wraps the year end '
        'or covers it', () {
      for (final year in [2026, 2027, 2028]) {
        final progress = progressByKey(
          evaluatePractices(
            practices: practices,
            year: year,
            entries: const [],
            completions: const [],
          ),
        );
        List<OverduePractice> on(DateTime d) => overduePractices(
          today: d,
          version: plan,
          practices: practices,
          progress: progress,
        );
        expect(on(DateTime(year)), isEmpty, reason: 'Jan 1, $year');
        final dec31 = on(DateTime(year, 12, 31, 23, 59));
        // Non-wrapping windows ending Jan..Nov: 1+2+...+11 = 66.
        expect(dec31, hasLength(66), reason: 'Dec 31, $year');
        for (final o in dec31) {
          final w = o.practice.window;
          expect(w.wraps, isFalse, reason: w.label);
          expect(w.containsMonth(12), isFalse, reason: w.label);
        }
        // The oldest are the Jan-only window's (ends Jan 31).
        expect(dec31.first.practice.practiceKey, 'w1-1');
        expect(dec31.first.windowEndedOn, DateTime.utc(year, 1, 31));
      }
    });

    test('QA S02-17 AC7: a Dec–Feb practice Not started in 2026 isn\'t '
        'overdue on 2027-03-01 under 2027\'s progress either: each year\'s '
        'December part keeps it open', () {
      final decFeb = _practice('burn', Activity.habitatControl, 12, 2);
      for (final today in [
        DateTime(2026, 3, 1),
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 1),
        DateTime(2027, 3, 1),
        DateTime(2027, 11, 30),
      ]) {
        expect(
          overduePractices(
            today: today,
            version: plan,
            practices: [decFeb],
            progress: const {},
          ),
          isEmpty,
          reason: '$today',
        );
      }
    });
  });

  group('QA S02-17 agenda, every window', () {
    final practices = _everyWindow();
    final plan = _version(startYear: 2026);

    test('QA S02-17 AC3 AC4: for all 144 windows in each month, the agenda '
        'holds exactly the windows that contain the month, in activity enum '
        'order then plan order, with the oracle\'s tag', () {
      for (var month = 1; month <= 12; month++) {
        final items = agendaForMonth(
          year: 2026,
          month: month,
          version: plan,
          practices: practices,
          progress: const {},
        );
        final expected = [
          for (final activity in Activity.values)
            for (final p in practices)
              if (p.activity == activity && _oracleHolds(p.window, month)) p,
        ];
        expect(
          items.map((i) => i.practice.practiceKey).toList(),
          expected.map((p) => p.practiceKey).toList(),
          reason: 'month $month',
        );
        for (final item in items) {
          final w = item.practice.window;
          final whole = w.months.length == 12;
          final expectedTag = whole
              ? null
              : w.startMonth == w.endMonth
              ? AgendaTag.thisMonthOnly
              : month == w.startMonth
              ? AgendaTag.opensThisMonth
              : month == w.endMonth
              ? AgendaTag.closesThisMonth
              : null;
          expect(item.tag, expectedTag, reason: '${w.label} in $month');
          expect(item.month, month);
          expect(item.year, 2026);
          expect(item.status, PracticeStatus.notStarted);
        }
      }
    });

    test('QA S02-17 AC3 AC4 AC11: across the year end, an Aug–Feb practice '
        'Done in December 2026 is Done in December\'s agenda but Not started '
        'in January 2027\'s, and scheduledThisMonth follows each year', () {
      final brush = _practice(
        'brush',
        Activity.habitatControl,
        8,
        2,
        target: 60,
      );
      final dec = EntryInfo(
        id: 'e1',
        practiceKey: 'brush',
        activity: Activity.habitatControl,
        startDate: DateTime.utc(2026, 12, 15),
        amount: 60,
        unit: PracticeUnit.acres,
      );
      Map<String, PracticeProgress> progressIn(int year) => progressByKey(
        evaluatePractices(
          practices: [brush],
          year: year,
          entries: [dec],
          completions: const [],
        ),
      );

      final december = agendaForMonth(
        year: 2026,
        month: 12,
        version: plan,
        practices: [brush],
        progress: progressIn(2026),
      ).single;
      expect(december.status, PracticeStatus.done);
      expect(december.progressLabel, '60 of 60 acres');
      expect(december.tag, isNull);
      expect(
        scheduledThisMonth(
          today: DateTime(2026, 12, 31, 23, 59),
          version: plan,
          practices: [brush],
          progress: progressIn(2026),
        ),
        isEmpty,
      );

      final january = agendaForMonth(
        year: 2027,
        month: 1,
        version: plan,
        practices: [brush],
        progress: progressIn(2027),
      ).single;
      expect(january.status, PracticeStatus.notStarted);
      expect(january.progressLabel, '0 of 60 acres');
      expect(january.tag, isNull);
      final scheduled = scheduledThisMonth(
        today: DateTime(2027, 1, 1),
        version: plan,
        practices: [brush],
        progress: progressIn(2027),
      );
      expect(scheduled.single.year, 2027);
      expect(scheduled.single.month, 1);
      // The wrong year's progress is refused, not silently used.
      expect(
        () => scheduledThisMonth(
          today: DateTime(2027, 1, 1),
          version: plan,
          practices: [brush],
          progress: progressIn(2026),
        ),
        throwsArgumentError,
      );
    });

    test('QA S02-17 AC5: a 2024–2026 plan has an agenda in December 2026 '
        'and none in January 2027; a practice limited to [2026, 2028] skips '
        '2027', () {
      final ending = _version(startYear: 2024, endYear: 2026);
      final burn = _practice('burn', Activity.habitatControl, 12, 2);
      expect(
        agendaForMonth(
          year: 2026,
          month: 12,
          version: ending,
          practices: [burn],
          progress: const {},
        ).single.tag,
        AgendaTag.opensThisMonth,
      );
      expect(
        agendaForMonth(
          year: 2027,
          month: 1,
          version: ending,
          practices: [burn],
          progress: const {},
        ),
        isEmpty,
      );
      final alternate = _practice(
        'water',
        Activity.supplementalWater,
        5,
        9,
        years: [2026, 2028],
      );
      for (final (year, expected) in [(2026, 1), (2027, 0), (2028, 1)]) {
        expect(
          agendaForMonth(
            year: year,
            month: 6,
            version: plan,
            practices: [alternate],
            progress: const {},
          ),
          hasLength(expected),
          reason: '$year',
        );
        expect(
          overduePractices(
            today: DateTime(year, 10, 1),
            version: plan,
            practices: [alternate],
            progress: const {},
          ),
          hasLength(expected),
          reason: '$year',
        );
      }
    });
  });

  group('QA S02-17 time zone', () {
    // An instant shortly after midnight UTC is the evening before in the
    // Americas. The rules take the local date (Home passes localToday), so
    // the expectations below follow toLocal(), and the test holds in any
    // zone: in UTC it checks Oct 1, in America/Chicago Sep 30.
    test('QA S02-17 AC1 AC6: with today taken as the local date of an '
        'instant near midnight UTC, months left, the on-track warning and '
        'overdue all follow the local day', () {
      final water = _practice('water', Activity.supplementalWater, 5, 9);
      final plan = _version(startYear: 2026);
      for (final instant in [
        DateTime.utc(2026, 10, 1, 3),
        DateTime.utc(2026, 12, 1, 3),
        DateTime.utc(2027, 1, 1, 3),
      ]) {
        final local = instant.toLocal();
        final today = DateTime(local.year, local.month, local.day);
        expect(monthsLeftInYear(today), 13 - local.month, reason: '$local');
        final overdue = overduePractices(
          today: today,
          version: plan,
          practices: [water],
          progress: const {},
        );
        expect(overdue, hasLength(local.month >= 10 ? 1 : 0), reason: '$local');
        final threeOfSeven = evaluateThreeOfSeven(
          year: 2026,
          today: today,
          statuses: const [],
        );
        expect(
          threeOfSeven.showOnTrackWarning,
          local.year == 2026 && local.month >= 10,
          reason: '$local',
        );
      }
      // A local DateTime and a UTC one with the same fields agree, so a
      // caller passing either gets the same answer.
      for (final (a, b) in [
        (DateTime(2026, 9, 30, 23, 59), DateTime.utc(2026, 9, 30, 23, 59)),
        (DateTime(2026, 10, 1), DateTime.utc(2026, 10, 1)),
      ]) {
        expect(monthsLeftInYear(a), monthsLeftInYear(b));
        expect(
          overduePractices(
            today: a,
            version: plan,
            practices: [water],
            progress: const {},
          ).length,
          overduePractices(
            today: b,
            version: plan,
            practices: [water],
            progress: const {},
          ).length,
        );
      }
    });

    test('QA S02-17 AC2: every day of 2026, including the days daylight '
        'saving starts and ends, gives 13 - the month', () {
      for (final day in _days(2026)) {
        expect(monthsLeftInYear(day), 13 - day.month, reason: '$day');
        expect(
          monthsLeftInYear(DateTime(day.year, day.month, day.day, 23, 59)),
          13 - day.month,
        );
      }
      expect(monthsLeftInYear(DateTime(2026, 3, 8, 2, 30)), 10);
      expect(monthsLeftInYear(DateTime(2026, 11, 1, 1, 30)), 2);
    });
  });
}
