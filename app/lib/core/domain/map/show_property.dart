/// "Show property" on a property's map (S05-26; O59): where one tap takes
/// the camera to bring the property back into view.
library;

import 'geometry.dart';
import 'inner_point.dart';
import 'map_filter.dart';

/// Where "Show property" moves the camera (S05-26 AC1, O59), or null when
/// there is nothing to show, and so no button. The first that applies:
/// - [viewBoundary], the boundary the view draws (today's, a year's or a
///   date's, D37): fit to its bounds, as [mapStart] fits a boundary;
/// - otherwise [todaysBoundary], the property's boundary today, fit the
///   same way: a past year or a date before the boundary was drawn still
///   shows where the property is now (the second triage's decision 10);
/// - otherwise [mapPoint]'s placed point, centered at the zoom for a
///   property ([MapStartPropertyPoint]);
/// - otherwise its address's point, the same way;
/// - otherwise none.
///
/// A boundary this version can't read is passed as null, and falls
/// through (D16). [mapPoint] is `propertyMapPoint`'s reading, so a placed
/// point it can't read gives none, never the address's point, which would
/// in effect replace the point the user placed. A point from the boundary
/// comes with [todaysBoundary], which applies first. The features never
/// count: the button shows the property, not its features (O59).
MapStart? showPropertyTarget({
  required AreaGeometry? viewBoundary,
  required AreaGeometry? todaysBoundary,
  required PropertyMapPoint mapPoint,
}) {
  final boundary = viewBoundary ?? todaysBoundary;
  if (boundary != null) {
    // The start's own fit of a boundary, so the two can't disagree.
    return mapStart(
      boundary: boundary,
      features: const [],
      visible: const [],
      mapPoint: null,
    );
  }
  return switch (mapPoint) {
    PropertyMapPoint(
      :final point?,
      source: MapPointSource.placed || MapPointSource.address,
    ) =>
      MapStartPropertyPoint(point),
    _ => null,
  };
}
