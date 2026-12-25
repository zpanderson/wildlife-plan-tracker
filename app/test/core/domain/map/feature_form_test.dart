import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';

void main() {
  group('S03-9 AC2: the accuracy line and its warning', () {
    test('S03-9 AC2: 8 m reads "Accurate to about 26 ft", in whole feet', () {
      expect(accuracyLabel(8), 'Accurate to about 26 ft');
      expect(accuracyLabel(0.1), 'Accurate to about 0 ft');
      // 304.8 m is 1,000 ft, with the number format.
      expect(accuracyLabel(304.8), 'Accurate to about 1,000 ft');
    });

    test('S03-9 AC2: no warning at 100 ft (30.48 m) or better', () {
      expect(roughPositionWarning(5), isNull);
      expect(roughPositionWarning(30.48), isNull);
      expect(roughPositionMeters, 30.48);
    });

    test('S03-9 AC2: worse than 100 ft gives the warning with the feet', () {
      expect(
        roughPositionWarning(48.77),
        'Your position is only accurate to about 160 ft. Long-press the map '
        'to place the point exactly, or save it here anyway.',
      );
      expect(roughPositionWarning(30.49), contains('about 100 ft'));
    });
  });

  group('S05-11 AC6: the route\'s year', () {
    final today = DateTime.utc(2026, 11, 28);

    test('S05-11 AC6: a past year reads as itself', () {
      expect(readFormYear('2023', today: today), 2023);
      expect(readFormYear('2025', today: today), 2025);
      expect(readFormYear('1000', today: today), 1000);
    });

    test('S05-11 AC6: a value that isn\'t a past year the map can show '
        'reads as none: today\'s form', () {
      for (final text in [
        null,
        '',
        '2026', // the current year is today's map for every change
        '2027',
        '9999',
        '0999',
        '999',
        '20233',
        '-2023',
        '+2023',
        '2023.0',
        ' 2023',
        '2023 ',
        '٢٠٢٣', // digits of another script
        'year',
        '0x7E7',
      ]) {
        expect(readFormYear(text, today: today), isNull, reason: '$text');
      }
    });

    test('S05-11 AC6: the year is read against today\'s: on Jan 1 last '
        'year is past', () {
      expect(readFormYear('2026', today: DateTime.utc(2027)), 2026);
      expect(readFormYear('2026', today: DateTime.utc(2026, 12, 31)), isNull);
    });
  });
}
