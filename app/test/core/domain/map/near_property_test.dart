import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/near_property.dart';

void main() {
  final here = GeoPoint(30, -98);
  // A degree of latitude is about 69 miles.
  final mileAway = GeoPoint(30.0145, -98);
  final fiveMilesAway = GeoPoint(30.0725, -98);

  bool at({
    AreaGeometry? boundary,
    List<MapFeatureInfo> places = const [],
    GeoPoint? point,
  }) => isAtProperty(here, boundary: boundary, places: places, point: point);

  test('S12-3: with no boundary, near the property\'s point or a place is at '
      'the property, and farther isn\'t (D12-1)', () {
    expect(at(point: mileAway), isTrue);
    expect(at(point: fiveMilesAway), isFalse);
  });

  test('S12-3: with nothing known of the property, the phone\'s position '
      'stands (D12-1)', () {
    expect(at(), isTrue);
  });

  test('S12-3: a boundary alone decides, however near its point (D12-1)', () {
    final away = AreaGeometry.ring([
      GeoPoint(30.01, -98.01),
      GeoPoint(30.01, -97.99),
      GeoPoint(30.02, -97.99),
      GeoPoint(30.02, -98.01),
    ]);
    expect(at(boundary: away, point: here), isFalse);
  });
}
