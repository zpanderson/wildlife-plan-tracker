import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/map/feature_icons.dart';

void main() {
  test('S03-8 AC5: each of the 17 types has its own icon', () {
    expect(MapFeatureType.values, hasLength(17));
    final icons = {
      for (final type in MapFeatureType.values) featureIcon(type),
    };
    expect(icons, hasLength(17));
  });
}
