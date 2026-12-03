import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';

void main() {
  group('S03-6 AC1: GeoPoint', () {
    test('S03-6 AC1: latitudes -90 to 90 and longitudes -180 to 180 are valid, ends included', () {
      for (final (lat, lng) in [
        (90.0, 180.0),
        (-90.0, -180.0),
        (0.0, 0.0),
        (30.751024, -98.675413),
      ]) {
        final point = GeoPoint(lat, lng);
        expect(point.latitude, lat);
        expect(point.longitude, lng);
      }
    });

    test('S03-6 AC1: a value just out of range, NaN or infinity throws an ArgumentError', () {
      for (final (lat, lng) in [
        (90.000001, 0.0),
        (-90.000001, 0.0),
        (0.0, 180.000001),
        (0.0, -180.000001),
        (double.nan, 0.0),
        (0.0, double.nan),
        (double.infinity, 0.0),
        (0.0, double.negativeInfinity),
      ]) {
        expect(
          () => GeoPoint(lat, lng),
          throwsArgumentError,
          reason: '($lat, $lng)',
        );
      }
    });

    test('S03-6 AC1: formatCoordinates gives latitude, then longitude, to 5 decimals', () {
      expect(
        formatCoordinates(GeoPoint(30.751024, -98.675413)),
        '30.75102, -98.67541',
      );
      expect(formatCoordinates(GeoPoint(30, -98)), '30.00000, -98.00000');
      expect(
        formatCoordinates(GeoPoint(30.000005, -98.000005)),
        '30.00001, -98.00001',
      );
      expect(formatCoordinates(GeoPoint(-0.000004, 0)), '0.00000, 0.00000');
    });

    test(
      'S03-6 AC1: a point is rounded to 6 decimal places when it is made',
      () {
        final point = GeoPoint(30.7510244, -98.6754136);
        expect(point.latitude, 30.751024);
        expect(point.longitude, -98.675414);
        expect(point.latitudeE6, 30751024);
        expect(point.longitudeE6, -98675414);
      },
    );

    test(
      'S03-6 AC1: two points are equal exactly when their rounded values are',
      () {
        expect(
          GeoPoint(30.7510244, -98.6754136),
          GeoPoint(30.751024, -98.675414),
        );
        expect(
          GeoPoint(30.7510236, -98.6754144),
          GeoPoint(30.7510244, -98.6754136),
        );
        expect(
          GeoPoint(30.7510244, -98.6754136).hashCode,
          GeoPoint(30.751024, -98.675414).hashCode,
        );
        expect(
          GeoPoint(30.751025, -98.675414),
          isNot(GeoPoint(30.751024, -98.675414)),
        );
        expect(
          GeoPoint(30.751024, -98.675415),
          isNot(GeoPoint(30.751024, -98.675414)),
        );
      },
    );

    test('S03-6 AC1: fromMicrodegrees checks the range too', () {
      expect(
        GeoPoint.fromMicrodegrees(30010000, -98000000),
        GeoPoint(30.01, -98),
      );
      expect(() => GeoPoint.fromMicrodegrees(90000001, 0), throwsArgumentError);
      expect(
        () => GeoPoint.fromMicrodegrees(0, -180000001),
        throwsArgumentError,
      );
    });
  });

  group('S03-6 AC2: numbers in the written form (D15)', () {
    test('S03-6 AC2: degrees are written from whole millionths, with no exponent and no trailing zeros', () {
      expect(formatDegrees(-98000000), '-98');
      expect(formatDegrees(30010000), '30.01');
      expect(formatDegrees(30751024), '30.751024');
      expect(formatDegrees(0), '0');
      expect(formatDegrees(1), '0.000001');
      expect(formatDegrees(-1), '-0.000001');
      expect(formatDegrees(-500000), '-0.5');
      expect(formatDegrees(180000000), '180');
    });
  });
}
