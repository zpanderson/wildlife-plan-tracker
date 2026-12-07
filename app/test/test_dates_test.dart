// S05-28 AC1 (2026-12-07): the date helper in `support/test_dates.dart`.
// Every expectation here holds in any zone: where the answer depends on
// the zone, it is worked out from the zone's offset at that moment. Run it
// with TZ=America/Chicago, TZ=Australia/Sydney, TZ=Pacific/Kiritimati
// (UTC+14) and TZ=Pacific/Pago_Pago (UTC-11) as well as in UTC.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/today.dart' show localToday;

import 'support/test_dates.dart';

/// [moment]'s calendar date worked out from the zone's offset rather than
/// from `toLocal()`'s fields: the UTC moment moved by the offset, read in
/// UTC.
DateTime byOffset(DateTime moment) {
  final shifted = moment.toUtc().add(moment.toLocal().timeZoneOffset);
  return DateTime.utc(shifted.year, shifted.month, shifted.day);
}

void main() {
  group('S05-28 AC1: localDate is the clock\'s calendar date in the zone '
      'the test runs in', () {
    test('S05-28 AC1: localDate is the date the app reads as today from the '
        'same clock (localToday)', () {
      for (final clock in [
        DateTime.utc(2026, 12, 5, 15),
        DateTime.utc(2026, 11, 28, 15),
        DateTime.utc(2026, 6, 1, 15),
        DateTime.utc(2026, 12, 31, 23, 30),
        DateTime.utc(2027, 1, 1, 0, 30),
        DateTime.utc(2024, 2, 29, 12),
      ]) {
        expect(localDate(clock), localToday(() => clock), reason: '$clock');
        expect(localDate(clock), byOffset(clock), reason: '$clock');
      }
    });

    test('S05-28 AC1: a date-only UTC value, read by its fields (D2)', () {
      final today = localDate(DateTime.utc(2026, 12, 5, 15));
      expect(today.isUtc, isTrue);
      expect(
        [today.hour, today.minute, today.second, today.millisecond],
        [0, 0, 0, 0],
      );
    });

    test('S05-28 AC1: Dec 5, 2026 at 15:00 UTC is Dec 6 where the zone is '
        'at least nine hours ahead of UTC (Sydney, Kiritimati), else Dec 5 '
        '(UTC, Chicago, Pago Pago)', () {
      final clock = DateTime.utc(2026, 12, 5, 15);
      final ahead = clock.toLocal().timeZoneOffset >= const Duration(hours: 9);
      expect(
        localDate(clock),
        ahead ? DateTime.utc(2026, 12, 6) : DateTime.utc(2026, 12, 5),
      );
      expect(localDateText(clock), ahead ? 'Dec 6, 2026' : 'Dec 5, 2026');
    });

    test('S05-28 AC1: a local date-only DateTime is its own date', () {
      expect(localDate(DateTime(2026, 3, 14)), DateTime.utc(2026, 3, 14));
    });
  });

  group('S05-28 AC1: localDateAfter is a day before or after it', () {
    test('S05-28 AC1: one day after and before, across a month, a year and '
        'a leap day', () {
      final newYearsEve = localMoment(2026, 12, 31);
      expect(localDateAfter(newYearsEve, 1), DateTime.utc(2027, 1, 1));
      expect(localDateAfter(newYearsEve, -1), DateTime.utc(2026, 12, 30));
      expect(localDateAfter(newYearsEve, 0), DateTime.utc(2026, 12, 31));
      final leap = localMoment(2024, 2, 28);
      expect(localDateAfter(leap, 1), DateTime.utc(2024, 2, 29));
      expect(localDateAfter(leap, 2), DateTime.utc(2024, 3, 1));
      expect(
        localDateAfter(localMoment(2024, 3, 1), -1),
        DateTime.utc(2024, 2, 29),
      );
    });

    test('S05-28 AC1: from a UTC clock, the days around its local date', () {
      final clock = DateTime.utc(2026, 6, 1, 15);
      final today = byOffset(clock);
      expect(
        localDateAfter(clock, 1),
        DateTime.utc(today.year, today.month, today.day + 1),
      );
      expect(
        localDateAfter(clock, -1),
        DateTime.utc(today.year, today.month, today.day - 1),
      );
    });
  });

  group('S05-28 AC1: localMoment is a clock with the same date in every '
      'zone', () {
    test('S05-28 AC1: a UTC moment that reads as the given local time and '
        'date', () {
      for (final (year, month, day, hour, minute) in [
        (2026, 12, 5, 15, 0),
        (2026, 11, 28, 15, 0),
        (2026, 3, 8, 15, 0), // US daylight saving time begins.
        (2026, 4, 5, 15, 0), // Australian daylight saving time ends.
        (2026, 12, 31, 23, 45),
        (2027, 1, 1, 0, 10),
        (2025, 12, 31, 18, 0),
      ]) {
        final moment = localMoment(year, month, day, hour, minute);
        final local = moment.toLocal();
        expect(moment.isUtc, isTrue);
        expect(
          [local.year, local.month, local.day, local.hour, local.minute],
          [year, month, day, hour, minute],
        );
        expect(localDate(moment), DateTime.utc(year, month, day));
        expect(localToday(() => moment), DateTime.utc(year, month, day));
      }
    });

    test('S05-28 AC1: 15:00 by default; in UTC, the same moment as '
        'DateTime.utc', () {
      final moment = localMoment(2026, 12, 5);
      expect(moment.toLocal().hour, 15);
      expect(localDateText(moment), 'Dec 5, 2026');
      if (DateTime.utc(2026, 12, 5).toLocal().timeZoneOffset == Duration.zero) {
        expect(moment, DateTime.utc(2026, 12, 5, 15));
      }
    });
  });

  // QA S05-28 (round 17, 2026-12-07): a helper that read the clock in UTC
  // rather than in local time agrees with the app wherever a clock's UTC
  // and local dates are the same day. These pick, in the zone the test
  // runs in, a moment whose two dates differ, so such a helper fails in
  // every zone but UTC (CI's Central zone included), not only where the
  // story's clocks happen to cross midnight.
  group('QA S05-28 (round 17): the local date where the UTC date is '
      'another day', () {
    /// A moment on Dec 5, 2026 in UTC whose local date is Dec 6 east of UTC
    /// and Dec 4 west of it (Dec 5 in UTC).
    DateTime split() {
      final offset = DateTime.utc(2026, 12, 5, 12).toLocal().timeZoneOffset;
      return offset > Duration.zero
          ? DateTime.utc(2026, 12, 5, 23, 59)
          : DateTime.utc(2026, 12, 5, 0, 1);
    }

    test('QA S05-28 AC1 (round 17): localDate, localDateAfter and '
        'localDateText read the local date, not the UTC one', () {
      final clock = split();
      final offset = clock.toLocal().timeZoneOffset;
      final expected = offset > Duration.zero
          ? DateTime.utc(2026, 12, 6)
          : offset < Duration.zero
          ? DateTime.utc(2026, 12, 4)
          : DateTime.utc(2026, 12, 5);
      expect(localDate(clock), expected);
      expect(localDate(clock), localToday(() => clock));
      expect(localDate(clock), byOffset(clock));
      expect(
        localDateAfter(clock, 1),
        DateTime.utc(expected.year, expected.month, expected.day + 1),
      );
      expect(localDateText(clock), 'Dec ${expected.day}, 2026');
      if (offset != Duration.zero) {
        expect(
          localDate(clock),
          isNot(DateTime.utc(2026, 12, 5)),
          reason: 'the UTC date of $clock, another day here',
        );
      }
    });

    test('QA S05-28 AC1 (round 17): localMoment is that local time in this '
        'zone, not that UTC time, wherever the two differ', () {
      final moment = localMoment(2026, 12, 5, 23, 59);
      final offset = moment.toLocal().timeZoneOffset;
      expect(moment, DateTime.utc(2026, 12, 5, 23, 59).subtract(offset));
      expect(localDate(moment), DateTime.utc(2026, 12, 5));
      expect(
        localDate(localMoment(2026, 12, 5, 0, 1)),
        DateTime.utc(2026, 12, 5),
      );
    });
  });
}
