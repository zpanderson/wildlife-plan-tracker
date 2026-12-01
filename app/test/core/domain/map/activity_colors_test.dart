import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';

void main() {
  group('S03-8 AC5: activityColor', () {
    test("S03-8 AC5: each activity has section 1's colour", () {
      expect(activityColor(Activity.habitatControl), 0xFF76FF03);
      expect(activityColor(Activity.erosionControl), 0xFFFF9100);
      expect(activityColor(Activity.predatorControl), 0xFFFF1744);
      expect(activityColor(Activity.supplementalWater), 0xFF2979FF);
      expect(activityColor(Activity.supplementalFood), 0xFFFFEA00);
      expect(activityColor(Activity.supplementalShelter), 0xFFD500F9);
      expect(activityColor(Activity.census), 0xFF00E5FF);
    });

    test('S03-8 AC5: no activity is the grey #9E9E9E (O10)', () {
      expect(activityColor(null), 0xFF9E9E9E);
      expect(noActivityColor, 0xFF9E9E9E);
    });

    test(
      "S03-8 AC5: the 8 colours are distinct and none is the boundary's white",
      () {
        final colours = [
          for (final activity in Activity.values) activityColor(activity),
          activityColor(null),
        ];
        expect(colours, hasLength(8));
        expect(colours.toSet(), hasLength(8));
        expect(boundaryColor, 0xFFFFFFFF);
        expect(colours, isNot(contains(boundaryColor)));
      },
    );

    test('S03-8 AC5: black has at least 4.5:1 contrast on each colour', () {
      for (final activity in [...Activity.values, null]) {
        final colour = activityColor(activity);
        expect(
          contrastRatio(pointIconColor, colour),
          greaterThanOrEqualTo(4.5),
          reason: activity?.label ?? 'No activity',
        );
      }
      // Section 1: black on the grey is about 7.8:1.
      expect(contrastRatio(0xFF000000, noActivityColor), closeTo(7.8, 0.1));
    });

    test('S03-8 AC5: the contrast ratio matches WCAG at its ends', () {
      expect(contrastRatio(0xFF000000, 0xFFFFFFFF), closeTo(21, 1e-9));
      expect(contrastRatio(0xFF777777, 0xFF777777), 1);
    });

    test('S03-8 AC4: withOpacity keeps the colour and sets the alpha', () {
      expect(withOpacity(0xFF76FF03, 0.3), 0x4D76FF03);
      expect(withOpacity(0xFF2979FF, 1), 0xFF2979FF);
      expect(withOpacity(0xFF2979FF, 0), 0x002979FF);
    });
  });
}
