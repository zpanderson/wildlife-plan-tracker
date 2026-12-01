/// A position on the WGS84 ellipsoid, as the map stores it (S03-6 AC1, D15).
library;

/// How many millionths of a degree make a degree: positions are kept to 6
/// decimal places (M4).
const microdegreesPerDegree = 1000000;

/// A latitude and longitude in degrees, rounded to 6 decimal places when it
/// is made, so what is measured is what is stored (M4, D15).
///
/// Two points are equal exactly when their rounded values are.
final class GeoPoint {
  /// Throws an [ArgumentError] for a latitude outside −90 to 90, a
  /// longitude outside −180 to 180 (ends included), NaN or infinity.
  factory GeoPoint(double latitude, double longitude) {
    _checkRange(latitude, 90, 'latitude');
    _checkRange(longitude, 180, 'longitude');
    return GeoPoint._(_toMicro(latitude), _toMicro(longitude));
  }

  /// A point from whole millionths of a degree.
  ///
  /// Throws an [ArgumentError] when either value is out of range.
  factory GeoPoint.fromMicrodegrees(int latitudeE6, int longitudeE6) {
    if (latitudeE6.abs() > 90 * microdegreesPerDegree) {
      throw ArgumentError.value(latitudeE6, 'latitudeE6', 'Out of range');
    }
    if (longitudeE6.abs() > 180 * microdegreesPerDegree) {
      throw ArgumentError.value(longitudeE6, 'longitudeE6', 'Out of range');
    }
    return GeoPoint._(latitudeE6, longitudeE6);
  }

  const GeoPoint._(this.latitudeE6, this.longitudeE6);

  /// The latitude in whole millionths of a degree.
  final int latitudeE6;

  /// The longitude in whole millionths of a degree.
  final int longitudeE6;

  /// The latitude in degrees, −90 to 90.
  double get latitude => latitudeE6 / microdegreesPerDegree;

  /// The longitude in degrees, −180 to 180.
  double get longitude => longitudeE6 / microdegreesPerDegree;

  static void _checkRange(double value, int limit, String name) {
    if (value.isNaN || value.isInfinite || value.abs() > limit) {
      throw ArgumentError.value(
        value,
        name,
        'Must be a number from -$limit to $limit',
      );
    }
  }

  static int _toMicro(double degrees) =>
      (degrees * microdegreesPerDegree).round();

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitudeE6 == latitudeE6 &&
      other.longitudeE6 == longitudeE6;

  @override
  int get hashCode => Object.hash(latitudeE6, longitudeE6);

  @override
  String toString() =>
      'GeoPoint(${formatDegrees(latitudeE6)}, ${formatDegrees(longitudeE6)})';
}

/// A coordinate in degrees, written from whole millionths with no exponent
/// and no trailing zeros: −98000000 gives "-98", 30010000 gives "30.01"
/// (D15's written form).
String formatDegrees(int microdegrees) {
  final sign = microdegrees < 0 ? '-' : '';
  final magnitude = microdegrees.abs();
  final whole = magnitude ~/ microdegreesPerDegree;
  final fraction = magnitude % microdegreesPerDegree;
  if (fraction == 0) return '$sign$whole';
  final digits = fraction
      .toString()
      .padLeft(6, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '$sign$whole.$digits';
}

/// A position as shown to the user: latitude, then longitude, 5 decimal
/// places, e.g. "30.75102, -98.67541" (section 1, Coordinates).
String formatCoordinates(GeoPoint point) =>
    '${_fiveDecimals(point.latitudeE6)}, ${_fiveDecimals(point.longitudeE6)}';

/// Whole millionths rounded half away from zero to 5 decimal places.
String _fiveDecimals(int microdegrees) {
  final magnitude = microdegrees.abs();
  final hundredThousandths = (magnitude + 5) ~/ 10;
  final sign = microdegrees < 0 && hundredThousandths != 0 ? '-' : '';
  final whole = hundredThousandths ~/ 100000;
  final fraction = (hundredThousandths % 100000).toString().padLeft(5, '0');
  return '$sign$whole.$fraction';
}
