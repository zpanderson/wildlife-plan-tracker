import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

void main() {
  test(
    'S01-2 AC3: PracticeUnit has exactly the six units with matching labels',
    () {
      expect(PracticeUnit.values.map((u) => u.name), [
        'acres',
        'miles',
        'each',
        'gallons',
        'hours',
        'head',
      ]);
      expect(PracticeUnit.values.map((u) => u.label), [
        'acres',
        'miles',
        'each',
        'gallons',
        'hours',
        'head',
      ]);
    },
  );

  test('S01-2 AC3: fromName returns known units and rejects pounds', () {
    for (final unit in PracticeUnit.values) {
      expect(PracticeUnit.fromName(unit.name), unit);
    }
    expect(() => PracticeUnit.fromName('pounds'), throwsFormatException);
    expect(() => PracticeUnit.fromName('acre'), throwsFormatException);
  });
}
