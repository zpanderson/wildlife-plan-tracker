/// How EXIF values become a photo's date, location, orientation and size
/// (S03-14 AC2 to AC8; PHO-2, Q66).
library;

import '../map/geo_point.dart';
import 'display_copy.dart';
import 'exif_values.dart';

/// Where a photo's date or location came from: its EXIF, or the phone when
/// it was taken in the app (`photos.taken_at_source`,
/// `photos.location_source`).
enum PhotoValueSource { exif, device }

/// When a photo was taken: an instant, when the file gave its UTC offset,
/// or else a wall-clock time with no zone, which S03-15 turns into an
/// instant with the phone's time zone.
///
/// Both are held in a `DateTime.utc`'s fields, as S03-2 holds a wall-clock
/// time: [value]'s fields are the UTC instant when [isInstant], and the
/// local reading otherwise.
final class PhotoTakenAt {
  /// [instant] in UTC.
  PhotoTakenAt.instant(DateTime instant)
    : value = instant.toUtc(),
      isInstant = true;

  /// The wall-clock time with [wallClock]'s fields, and no zone.
  PhotoTakenAt.wallClock(DateTime wallClock)
    : value = DateTime.utc(
        wallClock.year,
        wallClock.month,
        wallClock.day,
        wallClock.hour,
        wallClock.minute,
        wallClock.second,
      ),
      isInstant = false;

  final DateTime value;
  final bool isInstant;

  @override
  bool operator ==(Object other) =>
      other is PhotoTakenAt &&
      other.value == value &&
      other.isInstant == isInstant;

  @override
  int get hashCode => Object.hash(value, isInstant);

  @override
  String toString() => isInstant
      ? 'PhotoTakenAt.instant($value)'
      : 'PhotoTakenAt.wallClock($value)';
}

/// What a photo's EXIF says: when it was taken, where, which way up, and
/// its pixel size. Each is missing when the file doesn't say, or says
/// something that can't be read.
final class PhotoMetadata {
  const PhotoMetadata({
    this.takenAt,
    this.location,
    this.orientation = 1,
    this.size,
  });

  final PhotoTakenAt? takenAt;
  final GeoPoint? location;

  /// The EXIF orientation, 1 to 8 (1 when missing or invalid).
  final int orientation;

  /// ExifImageWidth × ExifImageLength, used only when the image's own size
  /// can't be read (S03-15 AC5).
  final PixelSize? size;

  @override
  String toString() =>
      'PhotoMetadata(takenAt: $takenAt, location: $location, '
      'orientation: $orientation, size: $size)';
}

/// The largest EXIF pixel dimension the app believes (S03-14 AC6).
const maxExifPixelDimension = 100000;

/// [values] read into the app's model (S03-14 AC2 to AC8). Never throws:
/// each bad value counts as missing and the others are still read.
PhotoMetadata photoMetadataFromExif(ExifValues values) => PhotoMetadata(
  takenAt: _guard(() => _takenAt(values)),
  location: _guard(() => _location(values)),
  orientation: _guard(() => _orientation(values.orientation)) ?? 1,
  size: _guard(() => _size(values.pixelWidth, values.pixelHeight)),
);

T? _guard<T>(T? Function() read) {
  try {
    return read();
  } on Object {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Text

/// [value] without leading and trailing spaces and trailing NULs, as EXIF
/// text is often padded (AC8). Null when nothing is left.
String? _clean(String? value) {
  if (value == null) return null;
  final cleaned = value.replaceAll(RegExp(r'[\s\x00]+$'), '').trim();
  return cleaned.isEmpty ? null : cleaned;
}

// ---------------------------------------------------------------------------
// Date and time (AC3)

final _dateTimePattern = RegExp(
  r'^(\d{4}):(\d{2}):(\d{2}) (\d{2}):(\d{2}):(\d{2})$',
);
final _offsetPattern = RegExp(r'^([+-])(\d{2}):(\d{2})$');

PhotoTakenAt? _takenAt(ExifValues values) =>
    _dateWithOffset(values.dateTimeOriginal, values.offsetTimeOriginal) ??
    _dateWithOffset(values.dateTimeDigitized, values.offsetTimeDigitized);

PhotoTakenAt? _dateWithOffset(String? dateText, String? offsetText) {
  final wallClock = _parseDateTime(_clean(dateText));
  if (wallClock == null) return null;
  final offset = _parseOffset(_clean(offsetText));
  return offset == null
      ? PhotoTakenAt.wallClock(wallClock)
      : PhotoTakenAt.instant(wallClock.subtract(offset));
}

/// "YYYY:MM:DD HH:MM:SS" as a `DateTime.utc` holding those fields, or null
/// when it isn't a real date and time.
DateTime? _parseDateTime(String? text) {
  if (text == null) return null;
  final match = _dateTimePattern.firstMatch(text);
  if (match == null) return null;
  final [year, month, day, hour, minute, second] = [
    for (var i = 1; i <= 6; i++) int.parse(match.group(i)!),
  ];
  if (year < 1 || month < 1 || month > 12 || day < 1) return null;
  if (hour > 23 || minute > 59 || second > 59) return null;
  final value = DateTime.utc(year, month, day, hour, minute, second);
  // DateTime rolls 2026-02-30 over to March: refuse it.
  if (value.month != month || value.day != day) return null;
  return value;
}

/// "+HH:MM" or "-HH:MM" as a duration east of UTC, or null when malformed.
Duration? _parseOffset(String? text) {
  if (text == null) return null;
  final match = _offsetPattern.firstMatch(text);
  if (match == null) return null;
  final hours = int.parse(match.group(2)!);
  final minutes = int.parse(match.group(3)!);
  if (minutes > 59) return null;
  final size = Duration(hours: hours, minutes: minutes);
  final offset = match.group(1) == '-' ? -size : size;
  // Real offsets run from −12:00 to +14:00: the whole offset is checked,
  // so "+14:01" and "−12:01" are ignored (S03-14 assumption 4, S04-26 AC1).
  if (offset < _earliestOffset || offset > _latestOffset) return null;
  return offset;
}

const _earliestOffset = Duration(hours: -12);
const _latestOffset = Duration(hours: 14);

// ---------------------------------------------------------------------------
// GPS (AC4)

GeoPoint? _location(ExifValues values) {
  final latitude = _coordinate(
    values.gpsLatitudeRef,
    values.gpsLatitude,
    positive: 'N',
    negative: 'S',
    limit: 90,
  );
  final longitude = _coordinate(
    values.gpsLongitudeRef,
    values.gpsLongitude,
    positive: 'E',
    negative: 'W',
    limit: 180,
  );
  if (latitude == null || longitude == null) return null;
  final point = GeoPoint(latitude, longitude);
  // A removed location reads exactly 0, 0 (Q66).
  if (point.latitudeE6 == 0 && point.longitudeE6 == 0) return null;
  return point;
}

double? _coordinate(
  String? ref,
  List<ExifRational>? parts, {
  required String positive,
  required String negative,
  required int limit,
}) {
  final direction = _clean(ref)?.toUpperCase();
  if (direction != positive && direction != negative) return null;
  if (parts == null || parts.length != 3) return null;
  var degrees = 0.0;
  const scales = [1, 60, 3600];
  for (var i = 0; i < 3; i++) {
    final (numerator, denominator) = parts[i];
    if (denominator == 0 || numerator < 0 || denominator < 0) return null;
    degrees += numerator / denominator / scales[i];
  }
  if (!degrees.isFinite || degrees > limit) return null;
  return direction == negative ? -degrees : degrees;
}

// ---------------------------------------------------------------------------
// Orientation and size (AC5, AC6)

int _orientation(int? value) =>
    value != null && value >= 1 && value <= 8 ? value : 1;

PixelSize? _size(int? width, int? height) {
  bool valid(int? edge) =>
      edge != null && edge >= 1 && edge <= maxExifPixelDimension;
  return valid(width) && valid(height) ? PixelSize(width!, height!) : null;
}
