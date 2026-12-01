/// The property boundary as stored (S03-7 AC6; M5, D15, D16).
library;

import 'geojson.dart';
import 'geometry.dart';

/// A stored boundary read tolerantly: the area, or no area and why.
final class BoundaryReading {
  const BoundaryReading.none() : area = null, reason = null;

  const BoundaryReading.readable(AreaGeometry this.area) : reason = null;

  const BoundaryReading.unreadable(String this.reason) : area = null;

  /// The boundary, or null when there is none or it can't be read.
  final AreaGeometry? area;

  /// Why a stored boundary couldn't be read, or null.
  final String? reason;

  /// Whether a boundary is stored but this version can't read it.
  bool get isUnreadable => reason != null;
}

/// The boundary in [text], `properties.boundary`: none for null, the area
/// for a readable `Polygon` or `MultiPolygon`, and otherwise no area and a
/// reason. Never throws (D16).
BoundaryReading readBoundary(String? text) {
  if (text == null) return const BoundaryReading.none();
  final reading = readGeometry(text);
  return switch (reading.geometry) {
    final AreaGeometry area => BoundaryReading.readable(area),
    null => BoundaryReading.unreadable(reading.reason!),
    final Geometry other => BoundaryReading.unreadable(
      'A boundary must be an area, not a ${other.kind.label.toLowerCase()}',
    ),
  };
}
