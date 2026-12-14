/// The census advice of design 6.6 (NFR-15): each a pure function that
/// returns an [Advice] with its source, or a Recommendation with its
/// reason, and never stops a save (D64). Each story writes the functions
/// it shows here (the backlog's "Gaps and readings", 2); S07-6 first.
library;

import '../advice.dart';
import '../formatting.dart' show formatDate;
import '../map/geometry.dart' show metersPerMile;
import '../map/placements.dart';
import 'herd_figures.dart' show hundredthsHalfUp, hundredthsText;
import 'route_rules.dart';

// ---------------------------------------------------------------------------
// S07-6 AC6: a route's measurement against its map line

/// How far, in hundredths of a mile, the measurement's miles and the map's
/// line may differ before the screen says so: a tenth of a mile (design
/// 6.5).
const routeMilesToleranceHundredths = 10;

/// "The map's line is 7.42 miles; this measurement says 8.40."
/// (Recommendation, O18; S07-6 AC6) when the measurement's [measuredMiles]
/// and the map's line of [mappedMeters] differ by more than 0.10 mile;
/// else null, and null with no miles recorded.
///
/// Both are compared as shown, to hundredths rounded half up, so the
/// advice never contradicts the two numbers it names: 7.30 and 7.40 are
/// 0.10 apart and say nothing; 7.30 and 7.41 advise.
Advice? routeMilesAdvice({
  required double mappedMeters,
  required double? measuredMiles,
}) {
  if (measuredMiles == null ||
      !measuredMiles.isFinite ||
      measuredMiles < 0 ||
      !mappedMeters.isFinite ||
      mappedMeters < 0) {
    return null;
  }
  final mapped = hundredthsHalfUp(mappedMeters / metersPerMile);
  final measured = hundredthsHalfUp(measuredMiles);
  if ((mapped - measured).abs() <= routeMilesToleranceHundredths) return null;
  return Advice.recommendation(
    "The map's line is ${hundredthsText(mapped)} miles; "
    'this measurement says ${hundredthsText(measured)}.',
  );
}

// ---------------------------------------------------------------------------
// S07-6 AC6: the route changed after its visible acres were measured

/// The first day of the route's latest change of shape in [history]: the
/// last place with a shape whose shape differs from the place with a shape
/// before it ("It changed", D40, or put back somewhere else after "not
/// there"). Null when the shape never changed: a route put in on a date
/// ("On the property since") or put back as it was ("It's back") hasn't
/// changed, and a place from the beginning has no date.
DateTime? routeShapeChangedOn(PlaceHistory history) {
  DateTime? changedOn;
  Place? before;
  for (final place in history.places) {
    if (place.isNotThere || place.holdsNoDay) continue;
    if (before != null && !_sameShape(before, place)) {
      changedOn = place.firstDay ?? changedOn;
    }
    before = place;
  }
  return changedOn;
}

/// Whether [a] and [b] hold the same shape: equal shapes when both can be
/// read, else the same stored text.
bool _sameShape(Place a, Place b) {
  final aShape = a.shape;
  final bShape = b.shape;
  if (aShape != null && bShape != null) return aShape == bShape;
  return a.placement.shapeText == b.placement.shapeText;
}

/// The route's latest measurement: of the live [measurements] that say
/// something, the last in D35's order (`compareMeasurements`); null with
/// none. It is the one in effect today, since no date is in the future.
VisibilityMeasurement? latestMeasurement(
  Iterable<VisibilityMeasurement> measurements,
) {
  final live = [
    for (final row in measurements)
      if (!row.deleted && !row.saysNothing) row,
  ]..sort(compareMeasurements);
  return live.isEmpty ? null : live.last;
}

/// "The route changed on Jun 1, 2027, after its visible acres were
/// measured. Measure again." (Recommendation, based on Appendix L; S07-6
/// AC6) when the route's shape changed on [shapeChangedOn]
/// ([routeShapeChangedOn]) after its latest measurement's date: a
/// measurement from the beginning is before every date, and one dated the
/// same day as the change is not before it. Null with no change or no
/// measurement.
Advice? routeChangedAdvice({
  required DateTime? shapeChangedOn,
  required Iterable<VisibilityMeasurement> measurements,
}) {
  if (shapeChangedOn == null) return null;
  final latest = latestMeasurement(measurements);
  if (latest == null) return null;
  final measuredFrom = latest.effectiveFrom;
  if (measuredFrom != null &&
      workDateText(shapeChangedOn).compareTo(measuredFrom) <= 0) {
    return null;
  }
  return Advice.recommendation(
    'The route changed on ${formatDate(shapeChangedOn)}, after its visible '
    'acres were measured. Measure again.',
    referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixL,
  );
}
