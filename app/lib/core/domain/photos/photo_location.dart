/// Where a photo was taken, with its fallbacks (S03-14 AC11; PHO-2, Q67,
/// LOG-14, M3, O9). Worked out when shown, never stored, so it follows the
/// feature and the boundary when they change. A feature's place is read on
/// the photo's date (S05-7 AC4; D37): no clock is read here, and callers
/// pass local dates.
library;

import '../map/feature_form.dart' show accuracyFeet, shownAccuracyMeters;
import '../map/geo_point.dart';
import '../map/geometry.dart';
import '../map/logged_site.dart';
import '../map/placements.dart';
import 'photo_metadata.dart';

/// A photo's own position: from its EXIF, or the phone's GPS when it was
/// taken in the app, with that fix's accuracy.
final class PhotoPosition {
  const PhotoPosition(this.point, this.source, {this.accuracyMeters});

  final GeoPoint point;
  final PhotoValueSource source;

  /// Only from the phone (`device`).
  final double? accuracyMeters;
}

/// A map feature a photo can take its location from: its name and its
/// shape, deleted or not. The shape is null when it can't be read (D16), or
/// when the feature wasn't there on the photo's date ([PhotoFeature.on]).
typedef PhotoLocationFeature = ({String name, Geometry? geometry});

/// A map feature a photo falls back to, over time (S05-7 AC4): its name and
/// where it was ([history], from `linkedFeatureHistory`, so a deleted
/// feature or one with no rows is one place from the beginning, AC6).
final class PhotoFeature {
  const PhotoFeature(this.name, this.history);

  /// A feature with one place from the beginning holding [geometry], or no
  /// place when [geometry] is null.
  PhotoFeature.always(this.name, Geometry? geometry)
    : history = PlaceHistory([
        if (geometry != null) Placement(id: 'always', geometry: geometry),
      ]);

  final String name;
  final PlaceHistory history;

  /// The feature as a photo of [date] reads it: its shape on that day, or
  /// none when it wasn't there or the shape can't be read. With no [date],
  /// its shape on today's map.
  PhotoLocationFeature on(DateTime? date) {
    final place = date == null ? history.today : history.onDate(date);
    return (name: name, geometry: place?.shape);
  }

  @override
  String toString() => 'PhotoFeature("$name", $history)';
}

/// The date a photo's feature is read on (S05-7 AC4; design 6.4): when it
/// was taken ([takenOn]), else its entry's start date ([entryDate]), else
/// the day it was added ([addedOn]); each a local date, as the photo shows
/// it. Null when none is known.
DateTime? photoDate({
  DateTime? takenOn,
  DateTime? entryDate,
  DateTime? addedOn,
}) => switch (takenOn ?? entryDate ?? addedOn) {
  final day? => calendarDate(day),
  null => null,
};

/// Where an entry was logged (LOG-14) and its status against the boundary
/// (S03-6 AC15).
typedef LoggedPosition = ({GeoPoint position, LoggedSiteStatus status});

/// Which rule gave a photo's location.
enum PhotoLocationKind { photo, feature, loggedOnSite, none }

/// Section 1's "Photo location" with no location.
const noLocationLabel = 'No location';

/// A photo's location and where it came from.
final class PhotoLocation {
  const PhotoLocation._(this.point, this.kind, this.source);

  /// No location.
  static const none = PhotoLocation._(null, PhotoLocationKind.none, null);

  /// The position, or null for [none].
  final GeoPoint? point;
  final PhotoLocationKind kind;

  /// Where it came from: "From the photo", "From the phone's GPS, accurate
  /// to about 26 ft", "From Feeder 4, since the photo has no location" or
  /// "From where the entry was logged on site, since the photo has no
  /// location". Null with no location.
  final String? source;

  /// Section 1's "Photo location": "30.75102, -98.67541 · From the photo",
  /// or "No location".
  String get label => point == null
      ? noLocationLabel
      : '${formatCoordinates(point!)} · $source';

  @override
  String toString() => 'PhotoLocation($label)';
}

/// What a photo without its own position falls back to (S03-16 AC11,
/// S03-17 AC4): a feature over time, where its entry was logged, and the
/// entry's start date ([entryDate], null for a feature's photos), which
/// dates a photo with no time taken (S05-7 AC4).
typedef PhotoPlace = ({
  PhotoFeature? feature,
  LoggedPosition? logged,
  DateTime? entryDate,
});

/// No fallback: "No location".
const PhotoPlace noPhotoPlace = (feature: null, logged: null, entryDate: null);

/// The fallback of an entry's photos: the entry's one linked feature (none
/// with several, O9), its logged position with its status against
/// [boundary] (S03-6 AC15; worked out now, never stored, Q75), and its
/// start date [entryDate] (S05-7 AC4). [boundary] is the property's
/// boundary on [entryDate] (`loggedSiteBoundary`, S05-8 AC3), so a photo
/// of an entry logged in a pasture later sold still falls back to where
/// the entry was logged on site.
PhotoPlace entryPhotoPlace({
  required List<PhotoFeature> linked,
  DateTime? entryDate,
  GeoPoint? loggedAt,
  double? loggedAccuracyMeters,
  AreaGeometry? boundary,
}) => (
  feature: entryPhotoFeature(linked),
  logged: loggedAt == null
      ? null
      : (
          position: loggedAt,
          status: loggedSiteStatus(loggedAt, loggedAccuracyMeters, boundary),
        ),
  entryDate: entryDate,
);

/// [photo]'s location with [place]'s fallbacks. The feature is read on the
/// photo's date ([photoDate]): [takenOn], else the place's entry date, else
/// [addedOn], local dates (S05-7 AC4).
PhotoLocation photoLocationIn(
  PhotoPosition? photo,
  PhotoPlace place, {
  DateTime? takenOn,
  DateTime? addedOn,
}) => photoLocation(
  photo,
  feature: place.feature?.on(
    photoDate(takenOn: takenOn, entryDate: place.entryDate, addedOn: addedOn),
  ),
  loggedPosition: place.logged,
);

/// The feature an entry's photo falls back to: the entry's map feature when
/// it is linked to exactly one, and none when it is linked to several, since
/// the photo could be at any of them (O9).
T? entryPhotoFeature<T>(List<T> linked) =>
    linked.length == 1 ? linked.single : null;

/// The location of a photo with its own [photo] position, if any (S03-14
/// AC11). The first that applies:
/// 1. the photo's own position;
/// 2. [feature]'s location ([featureLocation]): the photo's own feature,
///    or its entry's single one ([entryPhotoFeature]);
/// 3. [loggedPosition], only when the entry was logged on site (Q67);
/// 4. no location.
PhotoLocation photoLocation(
  PhotoPosition? photo, {
  PhotoLocationFeature? feature,
  LoggedPosition? loggedPosition,
}) {
  if (photo != null) {
    // A stored accuracy too large to show is left out (S04-37 AC3).
    final accuracy = shownAccuracyMeters(photo.accuracyMeters);
    return PhotoLocation._(
      photo.point,
      PhotoLocationKind.photo,
      switch (photo.source) {
        PhotoValueSource.exif => 'From the photo',
        PhotoValueSource.device =>
          accuracy == null
              ? "From the phone's GPS"
              : "From the phone's GPS, accurate to about "
                    '${accuracyFeet(accuracy)} ft',
      },
    );
  }
  final geometry = feature?.geometry;
  final fromFeature = geometry == null ? null : featureLocation(geometry);
  if (fromFeature != null) {
    return PhotoLocation._(
      fromFeature,
      PhotoLocationKind.feature,
      'From ${feature!.name}, since the photo has no location',
    );
  }
  if (loggedPosition != null &&
      loggedPosition.status == LoggedSiteStatus.onSite) {
    return PhotoLocation._(
      loggedPosition.position,
      PhotoLocationKind.loggedOnSite,
      'From where the entry was logged on site, since the photo has no '
      'location',
    );
  }
  return PhotoLocation.none;
}

/// The one position that stands for [geometry]: a point's position, the
/// point halfway along a line's length (by [lengthMeters]), and an area's
/// centroid, or its first point when the centroid falls outside it. An
/// area of several parts uses its largest part (M3).
GeoPoint? featureLocation(Geometry geometry) => switch (geometry) {
  PointGeometry(:final point) => point,
  LineGeometry() => _halfwayAlong(geometry),
  AreaGeometry(:final parts) => _partLocation(_largest(parts)),
};

GeoPoint _halfwayAlong(LineGeometry line) {
  final half = lengthMeters(line) / 2;
  var walked = 0.0;
  for (var i = 1; i < line.points.length; i++) {
    final a = line.points[i - 1];
    final b = line.points[i];
    final segment = lengthMeters(LineGeometry([a, b]));
    if (segment > 0 && walked + segment >= half) {
      final t = (half - walked) / segment;
      return GeoPoint(
        a.latitude + t * (b.latitude - a.latitude),
        a.longitude + t * (b.longitude - a.longitude),
      );
    }
    walked += segment;
  }
  return line.points.first;
}

AreaPart _largest(List<AreaPart> parts) {
  var largest = parts.first;
  var largestSize = partSquareMeters(largest);
  for (final part in parts.skip(1)) {
    final size = partSquareMeters(part);
    if (size > largestSize) {
      largest = part;
      largestSize = size;
    }
  }
  return largest;
}

GeoPoint _partLocation(AreaPart part) {
  final area = AreaGeometry([part]);
  final center = centroid(area);
  if (center != null && containsPoint(area, center)) return center;
  return part.outer.first;
}
