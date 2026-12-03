/// The property boundary as stored (S03-7 AC6; M5, D15, D16).
library;

import 'package:intl/intl.dart';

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

/// [acres] rounded to one decimal place, as the boundary's acreage is shown
/// and offered as total acres (S03-12's notes).
double roundAcres(double acres) => (acres * 10).roundToDouble() / 10;

final _oneDecimal = NumberFormat('#,##0.0', 'en_US');

/// The boundary's acreage as a number, as in "Use 1,262.4": one decimal
/// place with the number format (section 1's Area format, without "acres").
String boundaryAcresNumber(double acres) => _oneDecimal.format(acres);

/// Total acres this close to the boundary's rounded acreage get no offer
/// (S03-12 AC3: "within 0.05 acre").
const boundaryAcresTolerance = 0.05;

/// What to offer once the boundary is saved or reshaped, and whether "Use
/// as total acres" shows on its sheet (S03-12 AC3, AC4, AC6).
sealed class BoundaryAcresOffer {
  const BoundaryAcresOffer();
}

/// No offer: the boundary can't be measured, or total acres already agree
/// within [boundaryAcresTolerance].
final class NoAcresOffer extends BoundaryAcresOffer {
  const NoAcresOffer();
}

/// "Use the boundary's acreage?": total acres to [acres] (rounded), from
/// [totalAcres], which is null when not set (S03-12 AC3).
final class UseBoundaryAcres extends BoundaryAcresOffer {
  const UseBoundaryAcres({required this.acres, required this.totalAcres});

  final double acres;
  final double? totalAcres;
}

/// "Use" would leave wildlife acres above total acres, so the dialog says
/// so instead and nothing changes (S03-12 AC4, PLN-14, S02-8).
final class WildlifeAcresTooHigh extends BoundaryAcresOffer {
  const WildlifeAcresTooHigh({
    required this.acres,
    required this.wildlifeAcres,
  });

  final double acres;
  final double wildlifeAcres;
}

/// The offer for a boundary measuring [boundaryAcres] (null when it can't
/// be measured) on a property with [totalAcres] and [wildlifeAcres]:
/// - none when it can't be measured, or when total acres are within 0.05
///   acre of its rounded acreage;
/// - [WildlifeAcresTooHigh] when using it would put wildlife acres above
///   total acres;
/// - otherwise [UseBoundaryAcres], with or without total acres set.
///
/// Advice, never a block (NFR-15, O18): the property's total acres change
/// only when the user chooses "Use".
BoundaryAcresOffer boundaryAcresOffer({
  required double? boundaryAcres,
  required double? totalAcres,
  required double? wildlifeAcres,
}) {
  if (boundaryAcres == null) return const NoAcresOffer();
  final acres = roundAcres(boundaryAcres);
  // Under 0.05 acres rounds to nothing, which total acres can't be (S02-8).
  if (acres <= 0) return const NoAcresOffer();
  // A hair of tolerance, so 0.05 apart in binary counts as within it.
  if (totalAcres != null &&
      (totalAcres - acres).abs() <= boundaryAcresTolerance + 1e-9) {
    return const NoAcresOffer();
  }
  if (wildlifeAcres != null && wildlifeAcres > acres) {
    return WildlifeAcresTooHigh(acres: acres, wildlifeAcres: wildlifeAcres);
  }
  return UseBoundaryAcres(acres: acres, totalAcres: totalAcres);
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
