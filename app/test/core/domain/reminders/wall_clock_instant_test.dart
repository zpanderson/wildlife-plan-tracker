import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/wall_clock_instant.dart';

/// US Central time's offsets in 2027, without the host's zone: CDT (UTC-5)
/// from 2027-03-14 08:00Z (2 AM CST) to 2027-11-07 07:00Z (2 AM CDT), CST
/// (UTC-6) otherwise.
Duration central2027(DateTime utc) {
  final dstStart = DateTime.utc(2027, 3, 14, 8);
  final dstEnd = DateTime.utc(2027, 11, 7, 7);
  final inDst = !utc.isBefore(dstStart) && utc.isBefore(dstEnd);
  return Duration(hours: inDst ? -5 : -6);
}

Duration utcZone(DateTime _) => Duration.zero;

/// A zone 5:30 ahead of UTC, with no daylight saving.
Duration india(DateTime _) => const Duration(hours: 5, minutes: 30);

DateTime wall(int y, int m, int d, int h, [int min = 0]) =>
    DateTime.utc(y, m, d, h, min);

void main() {
  group('S03-5 AC7: wall-clock times as instants (any host zone)', () {
    test('S03-5 AC7: 08:00 around both DST changes in Central time', () {
      expect(
        instantOfWallClock(wall(2027, 3, 8, 8), central2027),
        DateTime.utc(2027, 3, 8, 14),
      );
      expect(
        instantOfWallClock(wall(2027, 3, 15, 8), central2027),
        DateTime.utc(2027, 3, 15, 13),
      );
      expect(
        instantOfWallClock(wall(2027, 11, 1, 8), central2027),
        DateTime.utc(2027, 11, 1, 13),
      );
      expect(
        instantOfWallClock(wall(2027, 11, 8, 8), central2027),
        DateTime.utc(2027, 11, 8, 14),
      );
    });

    test('S03-5 AC7 (observation 89): a time in the skipped hour moves '
        'forward by the gap', () {
      // 2:00 to 2:59 AM don't exist on 2027-03-14 in Central time.
      expect(
        instantOfWallClock(wall(2027, 3, 14, 2, 30), central2027),
        DateTime.utc(2027, 3, 14, 8, 30), // 3:30 AM CDT
      );
      expect(
        instantOfWallClock(wall(2027, 3, 14, 2), central2027),
        DateTime.utc(2027, 3, 14, 8), // 3:00 AM CDT
      );
      // Either side of the gap is as usual.
      expect(
        instantOfWallClock(wall(2027, 3, 14, 1, 59), central2027),
        DateTime.utc(2027, 3, 14, 7, 59), // 1:59 AM CST
      );
      expect(
        instantOfWallClock(wall(2027, 3, 14, 3), central2027),
        DateTime.utc(2027, 3, 14, 8), // 3:00 AM CDT
      );
    });

    test('S03-5 AC7 (observation 89): a time in the repeated hour fires '
        'once, at its first occurrence', () {
      // 1:00 to 1:59 AM come twice on 2027-11-07 in Central time.
      expect(
        instantOfWallClock(wall(2027, 11, 7, 1, 30), central2027),
        DateTime.utc(2027, 11, 7, 6, 30), // 1:30 AM CDT, the first
      );
      expect(
        instantOfWallClock(wall(2027, 11, 7, 1), central2027),
        DateTime.utc(2027, 11, 7, 6),
      );
      expect(
        instantOfWallClock(wall(2027, 11, 7, 0, 59), central2027),
        DateTime.utc(2027, 11, 7, 5, 59), // 12:59 AM CDT
      );
      expect(
        instantOfWallClock(wall(2027, 11, 7, 2), central2027),
        DateTime.utc(2027, 11, 7, 8), // 2:00 AM CST
      );
    });

    test('S03-5 AC7: every minute of 2027 in Central time reads back as its '
        'wall-clock time, except the skipped hour', () {
      var day = DateTime.utc(2027, 1, 1);
      while (day.year == 2027) {
        for (var minute = 0; minute < 24 * 60; minute += 15) {
          final w = wall(
            day.year,
            day.month,
            day.day,
            minute ~/ 60,
            minute % 60,
          );
          final instant = instantOfWallClock(w, central2027);
          final reading = instant.add(central2027(instant));
          final skipped =
              day == DateTime.utc(2027, 3, 14) && minute >= 120 && minute < 180;
          expect(
            reading,
            skipped ? w.add(const Duration(hours: 1)) : w,
            reason: '$w',
          );
        }
        day = DateTime.utc(day.year, day.month, day.day + 1);
      }
    });

    test('S03-5 AC7: zones without daylight saving', () {
      expect(
        instantOfWallClock(wall(2026, 12, 1, 8), utcZone),
        DateTime.utc(2026, 12, 1, 8),
      );
      expect(
        instantOfWallClock(wall(2026, 12, 1, 8), india),
        DateTime.utc(2026, 12, 1, 2, 30),
      );
      expect(
        instantOfWallClock(wall(2027, 1, 1, 0, 15), india),
        DateTime.utc(2026, 12, 31, 18, 45),
      );
    });
  });
}
