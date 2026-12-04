/// Where a photo was taken, with its fallbacks (S03-14 AC11; PHO-2, Q67,
/// LOG-14, M3, O9). Worked out when shown, never stored, so it follows the
/// feature and the boundary when they change.
library;

import '../map/feature_form.dart' show accuracyFeet, shownAccuracyMeters;
import '../map/geo_point.dart';
import '../map/geometry.dart';
import '../map/logged_site.dart';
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
/// shape, deleted or not. The shape is null when it can't be read (D16).
typedef PhotoLocationFeature = ({String name, Geometry? geometry});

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
/// S03-17 AC4): a feature, and where its entry was logged.
typedef PhotoPlace = ({PhotoLocationFeature? feature, LoggedPosition? logged});

/// No fallback: "No location".
const PhotoPlace noPhotoPlace = (feature: null, logged: null);

/// The fallback of an entry's photos: the entry's one linked feature (none
/// with several, O9), and its logged position with its status against the
/// property's [boundary] (S03-6 AC15; worked out now, never stored, Q75).
PhotoPlace entryPhotoPlace({
  required List<PhotoLocationFeature> linked,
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
);

/// [photo]'s location with [place]'s fallbacks.
PhotoLocation photoLocationIn(PhotoPosition? photo, PhotoPlace place) =>
    photoLocation(photo, feature: place.feature, loggedPosition: place.logged);

/// The feature an entry's photo falls back to: the entry's map feature when
/// it is linked to exactly one, and none when it is linked to several, since
/// the photo could be at any of them (O9).
PhotoLocationFeature? entryPhotoFeature(List<PhotoLocationFeature> linked) =>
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
