// D03-151 (S03-10 AC5): the rough-fix warning in "Move Feeder 4 here?" names
// what works while a point is moved; S03-9 AC2's wording is unchanged.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';

void main() {
  test('D03-151: beyond 100 ft, "Move" says to drag the point or move it '
      'anyway, not to long-press', () {
    expect(
      moveRoughPositionWarning(48.77),
      'Your position is only accurate to about 160 ft. Drag the point to '
      'place it exactly, or move it here anyway.',
    );
  });

  test('D03-151: at 100 ft (30.48 m) or better there is no warning, as for '
      'S03-9 AC2', () {
    expect(moveRoughPositionWarning(30.48), isNull);
    expect(moveRoughPositionWarning(8), isNull);
    expect(moveRoughPositionWarning(30.49), isNotNull);
  });

  test("D03-151: S03-9 AC2's warning for a new point keeps its wording", () {
    expect(
      roughPositionWarning(48.77),
      'Your position is only accurate to about 160 ft. Long-press the map to '
      'place the point exactly, or save it here anyway.',
    );
  });
}
