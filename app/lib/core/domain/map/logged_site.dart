/// Whether an entry was logged on site (S03-6 AC15; LOG-14, Q75, O11).
library;

import 'geo_point.dart';
import 'geometry.dart';

/// Where an entry was logged, against the property boundary. Worked out
/// from today's boundary each time it is shown, never stored (Q75, D7).
enum LoggedSiteStatus {
  /// No position was recorded.
  notRecorded,

  /// A position, but the property has no boundary.
  noBoundary,

  /// Inside the boundary and accurate to [onSiteAccuracyMetres] or better.
  onSite,

  /// Inside the boundary but less accurate, or with no accuracy.
  tooRough,

  /// Outside the boundary, whatever the accuracy.
  outside,
}

/// The worst accuracy that still counts as on site: 100 ft (Q75).
const onSiteAccuracyMetres = 30.48;

/// The status of a logged [position] with its [accuracyMetres] against
/// [boundary], an area that may have several parts (S03-6 AC15). Inside
/// means [containsPoint]: any part, not a hole, an edge counting as inside.
LoggedSiteStatus loggedSiteStatus(
  GeoPoint? position,
  double? accuracyMetres,
  AreaGeometry? boundary,
) {
  if (position == null) return LoggedSiteStatus.notRecorded;
  if (boundary == null) return LoggedSiteStatus.noBoundary;
  if (!containsPoint(boundary, position)) return LoggedSiteStatus.outside;
  return accuracyMetres != null &&
          accuracyMetres >= 0 &&
          accuracyMetres <= onSiteAccuracyMetres
      ? LoggedSiteStatus.onSite
      : LoggedSiteStatus.tooRough;
}
