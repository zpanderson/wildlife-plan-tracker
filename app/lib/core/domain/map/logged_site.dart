/// Whether an entry was logged on site (S03-6 AC15; LOG-14, Q75, O11),
/// against the property boundary as it was on the entry's start date
/// (S05-8 AC3; D37, which amends Q75's "from today's boundary"; O49
/// question 7).
library;

import 'boundary.dart';
import 'feature_form.dart' show accuracyFeet, shownAccuracyMeters;
import 'geo_point.dart';
import 'geometry.dart';
import 'map_shown.dart';
import 'map_views.dart' show boundaryIn;
import 'placements.dart';

/// Where an entry was logged, against the property boundary on the entry's
/// start date ([loggedSiteBoundary]). Worked out each time it is shown,
/// never stored (Q75, D7).
enum LoggedSiteStatus {
  /// No position was recorded.
  notRecorded,

  /// A position, but the property has no boundary.
  noBoundary,

  /// A position, and the property has a stored boundary this version
  /// can't read (D16; S04-29 AC2, Q131): no status can be worked out.
  unreadableBoundary,

  /// Inside the boundary and accurate to [onSiteAccuracyMeters] or better.
  onSite,

  /// Inside the boundary but less accurate, or with no accuracy.
  tooRough,

  /// Outside the boundary, whatever the accuracy.
  outside,
}

/// The boundary "Logged on site" judges an entry against (S05-8 AC3; D37):
/// property [propertyId]'s boundary as it was on the entry's start date
/// [date], read from its live boundary [rows] as the map on that date
/// reads it (`boundaryIn`), so an entry logged in a pasture later sold
/// still reads "Logged on site". [today] is the stored boundary, which
/// stands in for a property with no rows (`defaultBoundaryPlacement`).
/// With no [date], today's boundary. No clock is read: [date] is a
/// calendar date (D2).
BoundaryReading loggedSiteBoundary({
  required String propertyId,
  required BoundaryReading today,
  required Iterable<Placement> rows,
  DateTime? date,
}) => date == null
    ? today
    : boundaryIn(
        MapShown.on(date),
        propertyId: propertyId,
        today: today,
        rows: rows,
      );

/// The worst accuracy that still counts as on site: 100 ft (Q75).
const onSiteAccuracyMeters = 30.48;

/// The status of a logged [position] with its [accuracyMeters] against
/// [boundary], an area that may have several parts (S03-6 AC15). Inside
/// means [containsPoint]: any part, not a hole, an edge counting as inside.
/// With no [boundary], [boundaryUnreadable] tells a stored boundary this
/// version can't read from none at all (S04-29 AC2, Q131).
LoggedSiteStatus loggedSiteStatus(
  GeoPoint? position,
  double? accuracyMeters,
  AreaGeometry? boundary, {
  bool boundaryUnreadable = false,
}) {
  if (position == null) return LoggedSiteStatus.notRecorded;
  if (boundary == null) {
    return boundaryUnreadable
        ? LoggedSiteStatus.unreadableBoundary
        : LoggedSiteStatus.noBoundary;
  }
  if (!containsPoint(boundary, position)) return LoggedSiteStatus.outside;
  return accuracyMeters != null &&
          accuracyMeters >= 0 &&
          accuracyMeters <= onSiteAccuracyMeters
      ? LoggedSiteStatus.onSite
      : LoggedSiteStatus.tooRough;
}

/// Where the phone was when a new entry was first saved (LOG-14, S03-19):
/// the fix as the phone reported it (WGS84, never rounded or converted)
/// with its accuracy in meters. The three are stored together or not at
/// all (S03-7 AC10, M10).
final class LoggedFix {
  const LoggedFix._(this.latitude, this.longitude, this.accuracyMeters);

  /// The fix, or null when it can't be one (S03-19 AC2, observation 102,
  /// as S03-9 reads a fix): a latitude outside −90 to 90 or a longitude
  /// outside −180 to 180, NaN or infinite; or an accuracy that is missing,
  /// NaN, infinite or below 0. An accuracy is never made up.
  static LoggedFix? tryCreate(
    double? latitude,
    double? longitude,
    double? accuracyMeters,
  ) {
    if (latitude == null || longitude == null || accuracyMeters == null) {
      return null;
    }
    if (!_inRange(latitude, 90) || !_inRange(longitude, 180)) return null;
    if (!accuracyMeters.isFinite || accuracyMeters < 0) return null;
    return LoggedFix._(latitude, longitude, accuracyMeters);
  }

  final double latitude;
  final double longitude;
  final double accuracyMeters;

  /// The position as the map shows it (6 decimal places, M4).
  GeoPoint get point => GeoPoint(latitude, longitude);

  static bool _inRange(double value, double limit) =>
      value.isFinite && value >= -limit && value <= limit;

  @override
  bool operator ==(Object other) =>
      other is LoggedFix &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.accuracyMeters == accuracyMeters;

  @override
  int get hashCode => Object.hash(latitude, longitude, accuracyMeters);

  @override
  String toString() => 'LoggedFix($latitude, $longitude, ±$accuracyMeters m)';
}

/// How long Save waits, at most, for a position still being found before
/// saving the entry without one (S03-19 AC2, Q74).
const savePositionWait = Duration(seconds: 5);

/// What Save reads while it waits for the position (S03-19 AC2).
const findingPositionLabel = 'Finding your position…';

/// Whether an entry form may show Android's location prompt (S03-19 AC3):
/// only when no entry form has asked before ([askedForEntries]) and
/// nothing else on the phone has either ([askedElsewhere]: the map or the
/// camera). Otherwise it asks for a position only while permission is
/// granted.
bool entryMayAskForLocation({
  required bool askedForEntries,
  required bool askedElsewhere,
}) => !askedForEntries && !askedElsewhere;

/// Section 1's "Logged on site" chip (S03-19 AC6).
const loggedOnSiteChip = 'Logged on site';

/// Section 1's "Logged on site" line (S03-19 AC6) for an entry logged at
/// [position] with [accuracyMeters], whose [status] is worked out from
/// the boundary on the entry's start date (Q75, S05-8 AC3):
/// - on site: "Logged at 30.75102, -98.67541, accurate to about 26 ft";
/// - too rough: "Logged at …, accurate to about 650 ft. That's too rough
///   to show it was on site.";
/// - outside: "Logged outside the property boundary, at …";
/// - no boundary: "Logged at …. Draw the property boundary on the map to
///   show whether entries were logged on site.";
/// - a boundary this version can't read: "Logged at 30.75102, -98.67541"
///   alone, with no accuracy and no status (S04-29 AC2, Q131);
/// - not recorded (no [position]): "Where it was logged wasn't recorded".
///
/// An accuracy [shownAccuracyMeters] doesn't keep (a restored row's, say)
/// is left out of the line, as none is (S04-37 AC2).
String loggedSiteLine(
  LoggedSiteStatus status, {
  GeoPoint? position,
  double? accuracyMeters,
}) {
  if (position == null || status == LoggedSiteStatus.notRecorded) {
    return loggedNotRecordedLine;
  }
  final at = formatCoordinates(position);
  // An accuracy too large to show is left out (S04-37 AC2); [status] was
  // worked out from the stored value.
  final shown = shownAccuracyMeters(accuracyMeters);
  final accurate = shown == null
      ? ''
      : ', accurate to about ${accuracyFeet(shown)} ft';
  return switch (status) {
    LoggedSiteStatus.notRecorded => loggedNotRecordedLine,
    LoggedSiteStatus.onSite => 'Logged at $at$accurate',
    LoggedSiteStatus.tooRough =>
      "Logged at $at$accurate. That's too rough to show it was on site.",
    LoggedSiteStatus.outside => 'Logged outside the property boundary, at $at',
    LoggedSiteStatus.noBoundary =>
      'Logged at $at. Draw the property boundary on the map to show whether '
          'entries were logged on site.',
    LoggedSiteStatus.unreadableBoundary => 'Logged at $at',
  };
}

/// Section 1's line for an entry with no logged position (S03-19 AC2, AC6).
const loggedNotRecordedLine = "Where it was logged wasn't recorded";
