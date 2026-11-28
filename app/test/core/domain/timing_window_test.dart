import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/date_range.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

/// The months of 1–12 that [window] contains.
List<int> containedMonths(TimingWindow window) => [
  for (var m = 1; m <= 12; m++)
    if (window.containsMonth(m)) m,
];

DateRange range(int y1, int m1, int d1, int y2, int m2, int d2) =>
    DateRange(DateTime.utc(y1, m1, d1), DateTime.utc(y2, m2, d2));

void main() {
  group('containsMonth, wrapping', () {
    final decFeb = TimingWindow(12, 2);

    test(
      'S01-2 AC4: window Dec-Feb includes December, January and February',
      () {
        expect(decFeb.containsMonth(12), isTrue);
        expect(decFeb.containsMonth(1), isTrue);
        expect(decFeb.containsMonth(2), isTrue);
      },
    );

    test('S01-2 AC4: window Dec-Feb excludes March and November', () {
      expect(decFeb.containsMonth(3), isFalse);
      expect(decFeb.containsMonth(11), isFalse);
      expect(containedMonths(decFeb), [1, 2, 12]);
    });
  });

  group('containsMonth, other windows', () {
    test('S01-2 AC5: Mar-May contains 3, 4 and 5 and not 2 or 6', () {
      final window = TimingWindow(3, 5);
      expect(window.containsMonth(3), isTrue);
      expect(window.containsMonth(4), isTrue);
      expect(window.containsMonth(5), isTrue);
      expect(window.containsMonth(2), isFalse);
      expect(window.containsMonth(6), isFalse);
      expect(containedMonths(window), [3, 4, 5]);
    });

    test('S01-2 AC5: May-May contains only May', () {
      expect(containedMonths(TimingWindow(5, 5)), [5]);
    });

    test('S01-2 AC5: Jan-Dec and Feb-Jan contain all 12 months', () {
      final all = List.generate(12, (i) => i + 1);
      expect(containedMonths(TimingWindow(1, 12)), all);
      expect(containedMonths(TimingWindow(2, 1)), all);
    });
  });

  group('validation', () {
    test('S01-2 AC6: a start or end month of 0 or 13 throws ArgumentError', () {
      expect(() => TimingWindow(0, 5), throwsArgumentError);
      expect(() => TimingWindow(13, 5), throwsArgumentError);
      expect(() => TimingWindow(5, 0), throwsArgumentError);
      expect(() => TimingWindow(5, 13), throwsArgumentError);
    });

    test('S01-2 AC6: months 1 and 12 are accepted', () {
      expect(TimingWindow(1, 12).startMonth, 1);
      expect(TimingWindow(12, 1).startMonth, 12);
    });
  });

  group('wraps and months', () {
    test('S01-2 AC7: (12, 2) wraps with months [12, 1, 2]', () {
      final window = TimingWindow(12, 2);
      expect(window.wraps, isTrue);
      expect(window.months, [12, 1, 2]);
    });

    test('S01-2 AC7: (11, 1) wraps with months [11, 12, 1]', () {
      final window = TimingWindow(11, 1);
      expect(window.wraps, isTrue);
      expect(window.months, [11, 12, 1]);
    });

    test('S01-2 AC7: (1, 12) does not wrap with months 1 to 12', () {
      final window = TimingWindow(1, 12);
      expect(window.wraps, isFalse);
      expect(window.months, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
    });

    test('S01-2 AC7: (5, 5) does not wrap with months [5]', () {
      final window = TimingWindow(5, 5);
      expect(window.wraps, isFalse);
      expect(window.months, [5]);
    });
  });

  group('label', () {
    test('S01-2 AC8: labels use the en dash, single month and Year-round', () {
      expect(TimingWindow(12, 2).label, 'Dec–Feb');
      expect(TimingWindow(8, 2).label, 'Aug–Feb');
      expect(TimingWindow(5, 5).label, 'May');
      expect(TimingWindow(1, 12).label, 'Year-round');
      expect(TimingWindow(2, 1).label, 'Feb–Jan');
    });

    test('S01-2 AC8: the dash is U+2013 with no spaces', () {
      final label = TimingWindow(12, 2).label;
      expect(label.codeUnits[3], 0x2013);
      expect(label.contains(' '), isFalse);
      expect(label.contains('-'), isFalse);
    });

    test('S01-2 AC8: month short names are Jan to Dec', () {
      expect(
        [for (var m = 1; m <= 12; m++) monthShortName(m)].join(' '),
        'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec',
      );
    });
  });

  group('isOpenOn', () {
    final decFeb = TimingWindow(12, 2);

    test(
      'S01-2 AC9: Dec-Feb is open on 2027-01-15, 2027-12-01 and 2028-02-29',
      () {
        expect(decFeb.isOpenOn(DateTime.utc(2027, 1, 15)), isTrue);
        expect(decFeb.isOpenOn(DateTime.utc(2027, 12, 1)), isTrue);
        expect(decFeb.isOpenOn(DateTime.utc(2028, 2, 29)), isTrue);
      },
    );

    test('S01-2 AC9: Dec-Feb is closed on 2027-03-01 and 2027-11-30', () {
      expect(decFeb.isOpenOn(DateTime.utc(2027, 3, 1)), isFalse);
      expect(decFeb.isOpenOn(DateTime.utc(2027, 11, 30)), isFalse);
    });
  });

  group('periodsInYear', () {
    test('S01-2 AC10: Dec-Feb in 2027 gives Jan 1-Feb 28 and Dec 1-31', () {
      expect(TimingWindow(12, 2).periodsInYear(2027), [
        range(2027, 1, 1, 2027, 2, 28),
        range(2027, 12, 1, 2027, 12, 31),
      ]);
    });

    test('S01-2 AC10: Dec-Feb in leap year 2028 ends February on the 29th', () {
      expect(TimingWindow(12, 2).periodsInYear(2028), [
        range(2028, 1, 1, 2028, 2, 29),
        range(2028, 12, 1, 2028, 12, 31),
      ]);
    });

    test('S01-2 AC10: Mar-May in 2026 gives one range Mar 1-May 31', () {
      expect(TimingWindow(3, 5).periodsInYear(2026), [
        range(2026, 3, 1, 2026, 5, 31),
      ]);
    });

    test('S01-2 AC10: Jan-Dec in 2026 gives one range for the whole year', () {
      expect(TimingWindow(1, 12).periodsInYear(2026), [
        range(2026, 1, 1, 2026, 12, 31),
      ]);
    });

    test(
      'S01-2 AC10: Feb-Jan in 2026 gives one merged range for the whole year',
      () {
        expect(TimingWindow(2, 1).periodsInYear(2026), [
          range(2026, 1, 1, 2026, 12, 31),
        ]);
      },
    );

    test('S01-2 AC10: period dates are date-only UTC values', () {
      for (final period in TimingWindow(12, 2).periodsInYear(2027)) {
        expect(period.start.isUtc, isTrue);
        expect(period.end.isUtc, isTrue);
        expect(period.end.hour + period.end.minute + period.end.second, 0);
      }
    });
  });

  group('TimingWindow value equality and JSON', () {
    test('equal windows are equal and share a hash code', () {
      expect(TimingWindow(12, 2), TimingWindow(12, 2));
      expect(TimingWindow(12, 2).hashCode, TimingWindow(12, 2).hashCode);
      expect(TimingWindow(12, 2), isNot(TimingWindow(2, 12)));
      expect(TimingWindow.yearRound, TimingWindow(1, 12));
    });

    test('round-trips through JSON', () {
      final window = TimingWindow(8, 2);
      expect(window.toJson(), {'startMonth': 8, 'endMonth': 2});
      expect(TimingWindow.fromJson(window.toJson()), window);
    });

    test('fromJson rejects bad months with a FormatException', () {
      expect(
        () => TimingWindow.fromJson({'startMonth': 13, 'endMonth': 2}),
        throwsFormatException,
      );
      expect(
        () => TimingWindow.fromJson({'startMonth': 1}),
        throwsFormatException,
      );
      expect(
        () => TimingWindow.fromJson({'startMonth': '1', 'endMonth': 2}),
        throwsFormatException,
      );
    });
  });
}
