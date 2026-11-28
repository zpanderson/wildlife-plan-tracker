import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

void main() {
  test(
    'S01-2 AC1: Activity has exactly 7 values in order with shared labels',
    () {
      expect(Activity.values, [
        Activity.habitatControl,
        Activity.erosionControl,
        Activity.predatorControl,
        Activity.supplementalWater,
        Activity.supplementalFood,
        Activity.supplementalShelter,
        Activity.census,
      ]);
      expect(Activity.values.map((a) => a.name), [
        'habitatControl',
        'erosionControl',
        'predatorControl',
        'supplementalWater',
        'supplementalFood',
        'supplementalShelter',
        'census',
      ]);
      expect(Activity.values.map((a) => a.label), [
        'Habitat control',
        'Erosion control',
        'Predator control',
        'Supplemental water',
        'Supplemental food',
        'Supplemental shelter',
        'Census counts',
      ]);
    },
  );

  test('S01-2 AC2: fromName supplementalWater returns the value', () {
    expect(Activity.fromName('supplementalWater'), Activity.supplementalWater);
    for (final activity in Activity.values) {
      expect(Activity.fromName(activity.name), activity);
    }
  });

  test('S01-2 AC2: fromName water throws a FormatException', () {
    expect(() => Activity.fromName('water'), throwsFormatException);
    expect(() => Activity.fromName(''), throwsFormatException);
    expect(() => Activity.fromName('Census'), throwsFormatException);
  });
}
