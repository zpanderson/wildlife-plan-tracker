// S03-12 AC3, AC4 and AC6: what to offer once the boundary is saved or
// reshaped, and the numbers the dialogs show.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';

void main() {
  BoundaryAcresOffer offer({
    double? acres = 1262.43,
    double? total,
    double? wildlife,
  }) => boundaryAcresOffer(
    boundaryAcres: acres,
    totalAcres: total,
    wildlifeAcres: wildlife,
  );

  test('S03-12 AC3: with no total acres, it offers the boundary\'s acreage '
      'rounded to one decimal place', () {
    final result = offer();
    expect(result, isA<UseBoundaryAcres>());
    result as UseBoundaryAcres;
    expect(result.acres, 1262.4);
    expect(result.totalAcres, isNull);
  });

  test('S03-12 AC3: with total acres that differ by 0.1 acre or more, it '
      'offers to replace them', () {
    for (final total in [1250.0, 1262.3, 1262.5, 1300.0]) {
      final result = offer(total: total);
      expect(result, isA<UseBoundaryAcres>(), reason: '$total');
      expect((result as UseBoundaryAcres).totalAcres, total);
      expect(result.acres, 1262.4);
    }
  });

  test('S03-12 AC3: with total acres within 0.05 acre, there is no offer', () {
    for (final total in [1262.4, 1262.35, 1262.45, 1262.43, 1262.38]) {
      expect(offer(total: total), isA<NoAcresOffer>(), reason: '$total');
    }
  });

  test('S03-12 AC3 (assumption): between 0.05 and 0.1 acre apart, the offer '
      'is made, since the numbers shown differ', () {
    expect(offer(total: 1262.47), isA<UseBoundaryAcres>());
    expect(offer(total: 1262.33), isA<UseBoundaryAcres>());
  });

  test('S03-12 AC4: when "Use" would leave wildlife acres above total acres, '
      'the offer says so instead', () {
    final result = offer(total: 1250, wildlife: 1300);
    expect(result, isA<WildlifeAcresTooHigh>());
    result as WildlifeAcresTooHigh;
    expect(result.wildlifeAcres, 1300);
    expect(result.acres, 1262.4);
    // Also with no total acres (the wizard can't store that, but a row from
    // another phone could).
    expect(offer(wildlife: 1300), isA<WildlifeAcresTooHigh>());
    // Wildlife acres equal to the boundary's are fine (S02-8).
    expect(offer(total: 1250, wildlife: 1262.4), isA<UseBoundaryAcres>());
  });

  test(
    "S03-12 AC6 (O12): a boundary that can't be measured offers nothing",
    () {
      expect(offer(acres: null), isA<NoAcresOffer>());
      expect(offer(acres: null, total: 10), isA<NoAcresOffer>());
    },
  );

  test('S03-12 AC3: a boundary under 0.05 acres offers nothing, since total '
      'acres must be more than 0 (S02-8)', () {
    expect(offer(acres: 0.04), isA<NoAcresOffer>());
    expect(offer(acres: 0.05), isA<UseBoundaryAcres>());
  });

  test("S03-12's notes: roundAcres rounds to one decimal place", () {
    expect(roundAcres(1262.43), 1262.4);
    expect(roundAcres(1262.46), 1262.5);
    expect(roundAcres(264.284438), 264.3);
    expect(roundAcres(1262.0), 1262.0);
  });

  test('S03-12 AC3: the dialog numbers have one decimal place and the number '
      'format', () {
    expect(boundaryAcresNumber(1262.4), '1,262.4');
    expect(boundaryAcresNumber(1262), '1,262.0');
    expect(boundaryAcresNumber(264.3), '264.3');
  });
}
