// QA probes for S01-2 (timing windows): wrapping windows, year boundaries,
// leap years, invalid months and an exhaustive check of all 144 windows.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/date_range.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

DateRange range(DateTime start, DateTime end) => DateRange(start, end);

/// Every calendar day of [year] whose month is in [window], computed day by
/// day, independently of `periodsInYear`.
Set<DateTime> daysInWindow(TimingWindow window, int year) => {
  for (
    var day = DateTime.utc(year, 1, 1);
    day.year == year;
    day = DateTime.utc(day.year, day.month, day.day + 1)
  )
    if (window.months.contains(day.month)) day,
};

/// Every calendar day covered by [ranges].
Set<DateTime> daysIn(List<DateRange> ranges) => {
  for (final r in ranges)
    for (
      var day = r.start;
      !day.isAfter(r.end);
      day = DateTime.utc(day.year, day.month, day.day + 1)
    )
      day,
};

void main() {
  group('QA S01-2 AC4: Nov–Jan, the other wrapping window', () {
    final novJan = TimingWindow(11, 1);

    test('QA S01-2 AC4: Nov–Jan contains 11, 12 and 1 and nothing else', () {
      expect(
        [
          for (var m = 1; m <= 12; m++)
            if (novJan.containsMonth(m)) m,
        ],
        [1, 11, 12],
      );
      expect(novJan.containsMonth(10), isFalse);
      expect(novJan.containsMonth(2), isFalse);
    });

    test('QA S01-2 AC8: Nov–Jan label uses the en dash', () {
      expect(novJan.label, 'Nov–Jan');
    });

    test('QA S01-2 AC10: Nov–Jan in 2026 gives Jan 1–31 and Nov 1–Dec 31', () {
      expect(novJan.periodsInYear(2026), [
        range(d(2026, 1, 1), d(2026, 1, 31)),
        range(d(2026, 11, 1), d(2026, 12, 31)),
      ]);
    });
  });

  group('QA S01-2 AC9: isOpenOn across the year end', () {
    test(
      'QA S01-2 AC9: Dec–Feb is open on Dec 31 and Jan 1 of the next year',
      () {
        final decFeb = TimingWindow(12, 2);
        expect(decFeb.isOpenOn(d(2026, 11, 30)), isFalse);
        expect(decFeb.isOpenOn(d(2026, 12, 1)), isTrue);
        expect(decFeb.isOpenOn(d(2026, 12, 31)), isTrue);
        expect(decFeb.isOpenOn(d(2027, 1, 1)), isTrue);
        expect(decFeb.isOpenOn(d(2027, 2, 28)), isTrue);
        expect(decFeb.isOpenOn(d(2027, 3, 1)), isFalse);
        // Leap year: Feb 29 open, Mar 1 closed.
        expect(decFeb.isOpenOn(d(2028, 2, 29)), isTrue);
        expect(decFeb.isOpenOn(d(2028, 3, 1)), isFalse);
      },
    );

    test('QA S01-2 AC9: Nov–Jan opens on Nov 1 and closes after Jan 31', () {
      final novJan = TimingWindow(11, 1);
      expect(novJan.isOpenOn(d(2026, 10, 31)), isFalse);
      expect(novJan.isOpenOn(d(2026, 11, 1)), isTrue);
      expect(novJan.isOpenOn(d(2026, 12, 31)), isTrue);
      expect(novJan.isOpenOn(d(2027, 1, 31)), isTrue);
      expect(novJan.isOpenOn(d(2027, 2, 1)), isFalse);
    });

    test(
      'QA S01-2 AC9: isOpenOn reads the calendar month of a local value too',
      () {
        final decFeb = TimingWindow(12, 2);
        expect(decFeb.isOpenOn(DateTime(2027, 2, 28, 23, 59)), isTrue);
        expect(decFeb.isOpenOn(DateTime(2027, 3, 1)), isFalse);
      },
    );
  });

  group('QA S01-2 AC10: leap years', () {
    test(
      'QA S01-2 AC10: February ends on the 29th only in Gregorian leap years',
      () {
        final decFeb = TimingWindow(12, 2);
        const lastFebDay = {
          1900: 28, // divisible by 100, not by 400
          2000: 29, // divisible by 400
          2024: 29,
          2026: 28,
          2027: 28,
          2028: 29,
          2100: 28,
        };
        lastFebDay.forEach((year, last) {
          expect(decFeb.periodsInYear(year), [
            range(d(year, 1, 1), d(year, 2, last)),
            range(d(year, 12, 1), d(year, 12, 31)),
          ], reason: '$year');
          expect(TimingWindow(2, 2).periodsInYear(year), [
            range(d(year, 2, 1), d(year, 2, last)),
          ], reason: 'Feb only, $year');
        });
      },
    );

    test(
      'QA S01-2 AC10: a window ending in a 30-day month ends on the 30th',
      () {
        expect(TimingWindow(4, 4).periodsInYear(2026), [
          range(d(2026, 4, 1), d(2026, 4, 30)),
        ]);
        expect(TimingWindow(9, 6).periodsInYear(2026), [
          range(d(2026, 1, 1), d(2026, 6, 30)),
          range(d(2026, 9, 1), d(2026, 12, 31)),
        ]);
      },
    );
  });

  group('QA S01-2 AC6: invalid months', () {
    test('QA S01-2 AC6: negative and large months throw ArgumentError', () {
      for (final bad in [-1, 0, 13, 100]) {
        expect(() => TimingWindow(bad, 5), throwsArgumentError, reason: '$bad');
        expect(() => TimingWindow(5, bad), throwsArgumentError, reason: '$bad');
        expect(() => TimingWindow(bad, bad), throwsArgumentError);
      }
    });

    test('QA S01-2 AC6: containsMonth and monthShortName reject 0 and 13', () {
      final window = TimingWindow(3, 5);
      for (final bad in [-1, 0, 13]) {
        expect(() => window.containsMonth(bad), throwsArgumentError);
        expect(() => monthShortName(bad), throwsArgumentError);
      }
    });

    test('QA S01-2 AC6: fromJson turns bad months into FormatException, not TypeError', () {
      final bad = <Map<String, Object?>>[
        {'startMonth': 0, 'endMonth': 2},
        {'startMonth': -1, 'endMonth': 2},
        {'startMonth': 12, 'endMonth': 13},
        {'startMonth': 12.0, 'endMonth': 2},
        {'startMonth': null, 'endMonth': 2},
        {'endMonth': 2},
        {},
      ];
      for (final json in bad) {
        expect(
          () => TimingWindow.fromJson(json),
          throwsFormatException,
          reason: '$json',
        );
      }
    });
  });

  group('QA S01-2 AC5 AC7 AC8 AC10: all 144 windows', () {
    final windows = [
      for (var s = 1; s <= 12; s++)
        for (var e = 1; e <= 12; e++) TimingWindow(s, e),
    ];

    test(
      'QA S01-2 AC7: months, wraps and containsMonth agree for every window',
      () {
        for (final w in windows) {
          final s = w.startMonth, e = w.endMonth;
          final reason = '$w';
          expect(w.wraps, s > e, reason: reason);
          expect(w.months, hasLength((e - s) % 12 + 1), reason: reason);
          expect(w.months.first, s, reason: reason);
          expect(w.months.last, e, reason: reason);
          expect(w.months.toSet(), hasLength(w.months.length), reason: reason);
          for (var i = 1; i < w.months.length; i++) {
            expect(w.months[i], w.months[i - 1] % 12 + 1, reason: reason);
          }
          for (var m = 1; m <= 12; m++) {
            expect(w.containsMonth(m), w.months.contains(m), reason: '$w, $m');
          }
          expect(w.coversWholeYear, w.months.length == 12, reason: reason);
        }
      },
    );

    test('QA S01-2 AC8: label format for every window', () {
      for (final w in windows) {
        final s = monthShortName(w.startMonth);
        final e = monthShortName(w.endMonth);
        final expected = (w.startMonth == 1 && w.endMonth == 12)
            ? 'Year-round'
            : w.startMonth == w.endMonth
            ? s
            : '$s–$e';
        expect(w.label, expected, reason: '$w');
        expect(w.label.contains(' '), isFalse, reason: '$w');
        if (expected != 'Year-round') {
          // Only "Year-round" may contain a hyphen; ranges use U+2013.
          expect(w.label.contains('-'), isFalse, reason: '$w');
        }
      }
    });

    test('QA S01-2 AC10: periodsInYear covers exactly the window days, merged and in order', () {
      for (final year in [2026, 2027, 2028, 2100]) {
        for (final w in windows) {
          final periods = w.periodsInYear(year);
          final reason = '$w in $year';
          expect(daysIn(periods), daysInWindow(w, year), reason: reason);
          final expectedCount = (!w.wraps || w.coversWholeYear) ? 1 : 2;
          expect(periods, hasLength(expectedCount), reason: reason);
          for (final p in periods) {
            expect(p.start.isUtc && p.end.isUtc, isTrue, reason: reason);
            expect(p.start.year, year, reason: reason);
            expect(p.end.year, year, reason: reason);
            expect(p.start.day, 1, reason: reason);
            // The day after the end is the first of a month (or next year).
            final next = DateTime.utc(p.end.year, p.end.month, p.end.day + 1);
            expect(next.day, 1, reason: reason);
          }
          for (var i = 1; i < periods.length; i++) {
            final gap = periods[i].start.difference(periods[i - 1].end);
            // Strictly after, and not adjacent (adjacent runs are merged).
            expect(gap.inDays, greaterThan(1), reason: reason);
          }
        }
      }
    });

    test(
      'QA S01-2: every window round-trips through JSON with value equality',
      () {
        for (final w in windows) {
          final copy = TimingWindow.fromJson(w.toJson());
          expect(copy, w);
          expect(copy.hashCode, w.hashCode);
        }
        expect(windows.toSet(), hasLength(144));
      },
    );
  });

  group('QA S01-2: DateRange', () {
    test('QA S01-2: a range ending before it starts throws ArgumentError', () {
      expect(
        () => DateRange(d(2026, 3, 2), d(2026, 3, 1)),
        throwsArgumentError,
      );
      expect(DateRange(d(2026, 3, 1), d(2026, 3, 1)).end, d(2026, 3, 1));
      expect(
        DateRange(d(2026, 1, 1), d(2026, 1, 31)),
        DateRange(d(2026, 1, 1), d(2026, 1, 31)),
      );
    });
  });
}
