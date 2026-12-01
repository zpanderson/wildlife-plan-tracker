import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/seasons.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

void main() {
  group('S03-2 AC1: seasonOf', () {
    void expectSeason(
      int startMonth,
      int endMonth,
      int startYear,
      DateTime start,
      DateTime end,
    ) {
      final season = seasonOf(TimingWindow(startMonth, endMonth), startYear);
      expect(
        (season.start, season.end),
        (start, end),
        reason: '$startMonth–$endMonth from $startYear',
      );
    }

    test('S03-2 AC1: Mar–May from 2027 runs 2027-03-01 to 2027-05-31', () {
      expectSeason(3, 5, 2027, d(2027, 3, 1), d(2027, 5, 31));
    });

    test('S03-2 AC1: Dec–Feb from 2026 runs 2026-12-01 to 2027-02-28', () {
      expectSeason(12, 2, 2026, d(2026, 12, 1), d(2027, 2, 28));
    });

    test('S03-2 AC1: Dec–Feb from 2027 runs to Feb 29, 2028', () {
      expectSeason(12, 2, 2027, d(2027, 12, 1), d(2028, 2, 29));
    });

    test('S03-2 AC1: Jan–Dec and Feb–Jan from 2027 are the calendar year '
        '(Q18)', () {
      expectSeason(1, 12, 2027, d(2027, 1, 1), d(2027, 12, 31));
      expectSeason(2, 1, 2027, d(2027, 1, 1), d(2027, 12, 31));
    });

    test('S03-2 AC1: Nov–Jan from 2026 runs to Jan 31, 2027, and a one-month '
        'window is that month', () {
      expectSeason(11, 1, 2026, d(2026, 11, 1), d(2027, 1, 31));
      expectSeason(2, 2, 2028, d(2028, 2, 1), d(2028, 2, 29));
      expectSeason(12, 12, 2026, d(2026, 12, 1), d(2026, 12, 31));
    });

    test('S03-2 AC1: the season counts its days inclusively', () {
      expect(seasonOf(TimingWindow(3, 5), 2027).days, 92);
      expect(seasonOf(TimingWindow(12, 2), 2026).days, 90);
      expect(seasonOf(TimingWindow(12, 2), 2027).days, 91);
      expect(seasonOf(TimingWindow(1, 12), 2028).days, 366);
    });
  });

  group('S03-2 AC2: keyDates', () {
    final rows = <(int, int, int, DateTime, DateTime?, DateTime)>[
      (3, 5, 2027, d(2027, 3, 1), d(2027, 4, 16), d(2027, 5, 17)),
      (12, 2, 2026, d(2026, 12, 1), d(2027, 1, 15), d(2027, 2, 14)),
      (12, 2, 2027, d(2027, 12, 1), d(2028, 1, 15), d(2028, 2, 15)),
      (12, 3, 2026, d(2026, 12, 1), d(2027, 1, 30), d(2027, 3, 17)),
      (11, 1, 2026, d(2026, 11, 1), d(2026, 12, 17), d(2027, 1, 17)),
      (5, 5, 2027, d(2027, 5, 1), d(2027, 5, 16), d(2027, 5, 17)),
      (1, 12, 2027, d(2027, 1, 1), d(2027, 7, 2), d(2027, 12, 17)),
      (1, 12, 2028, d(2028, 1, 1), d(2028, 7, 2), d(2028, 12, 17)),
      (2, 2, 2027, d(2027, 2, 1), null, d(2027, 2, 14)),
      (2, 2, 2028, d(2028, 2, 1), null, d(2028, 2, 15)),
    ];
    for (final (start, end, year, opens, midpoint, closing) in rows) {
      final window = TimingWindow(start, end);
      test('S03-2 AC2: ${window.label}, $year', () {
        final dates = keyDates(seasonOf(window, year));
        expect(dates.opens, opens);
        expect(dates.midpoint, midpoint);
        expect(dates.closing, closing);
      });
    }

    test('S03-2 AC2: Feb–Jan is treated as Jan–Dec (Q18)', () {
      final dates = keyDates(seasonOf(TimingWindow(2, 1), 2027));
      expect(
        (dates.opens, dates.midpoint, dates.closing),
        (d(2027, 1, 1), d(2027, 7, 2), d(2027, 12, 17)),
      );
    });

    test('S03-2 AC2: a midpoint on the closing date is dropped too', () {
      // Feb 2028: 29 days, so the midpoint (Feb 15) is the closing date.
      final dates = keyDates(seasonOf(TimingWindow(2, 2), 2028));
      expect(dates.midpoint, isNull);
      expect(dates.closing, d(2028, 2, 15));
    });
  });
}
