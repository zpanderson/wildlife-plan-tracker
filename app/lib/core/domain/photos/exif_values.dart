/// The EXIF values the photo rules read, as plain Dart (S03-14). The
/// S03-15 adapter fills them from a file; no EXIF package type appears in
/// `core/domain/`.
library;

/// An EXIF RATIONAL: a numerator and a denominator, as written in the file.
typedef ExifRational = (int numerator, int denominator);

/// The tags the photo rules use (S03-14's notes): Orientation (IFD0),
/// DateTimeOriginal, OffsetTimeOriginal, DateTimeDigitized,
/// OffsetTimeDigitized, ExifImageWidth and ExifImageLength (the Exif IFD),
/// and GPSLatitudeRef, GPSLatitude, GPSLongitudeRef and GPSLongitude (the
/// GPS IFD).
///
/// Each is null when the file doesn't have it. Text values are kept as the
/// file has them, padding included; `photoMetadataFromExif` cleans them.
/// IFD0's DateTime (the time of the last edit) isn't here, so it is never
/// used.
final class ExifValues {
  const ExifValues({
    this.orientation,
    this.dateTimeOriginal,
    this.offsetTimeOriginal,
    this.dateTimeDigitized,
    this.offsetTimeDigitized,
    this.pixelWidth,
    this.pixelHeight,
    this.gpsLatitudeRef,
    this.gpsLatitude,
    this.gpsLongitudeRef,
    this.gpsLongitude,
  });

  /// What the adapter hands over when it can't read a file: an error, a
  /// format it doesn't read, or no EXIF (S03-14 AC7).
  static const empty = ExifValues();

  /// Orientation, 1 to 8 when valid.
  final int? orientation;

  /// "YYYY:MM:DD HH:MM:SS", the local time the photo was taken.
  final String? dateTimeOriginal;

  /// "+HH:MM" or "-HH:MM", the offset of [dateTimeOriginal].
  final String? offsetTimeOriginal;

  final String? dateTimeDigitized;
  final String? offsetTimeDigitized;

  /// ExifImageWidth (PixelXDimension).
  final int? pixelWidth;

  /// ExifImageLength (PixelYDimension).
  final int? pixelHeight;

  /// "N" or "S".
  final String? gpsLatitudeRef;

  /// Degrees, minutes and seconds.
  final List<ExifRational>? gpsLatitude;

  /// "E" or "W".
  final String? gpsLongitudeRef;

  /// Degrees, minutes and seconds.
  final List<ExifRational>? gpsLongitude;

  /// Whether no tag is set.
  bool get isEmpty =>
      orientation == null &&
      dateTimeOriginal == null &&
      offsetTimeOriginal == null &&
      dateTimeDigitized == null &&
      offsetTimeDigitized == null &&
      pixelWidth == null &&
      pixelHeight == null &&
      gpsLatitudeRef == null &&
      gpsLatitude == null &&
      gpsLongitudeRef == null &&
      gpsLongitude == null;

  @override
  bool operator ==(Object other) =>
      other is ExifValues &&
      other.orientation == orientation &&
      other.dateTimeOriginal == dateTimeOriginal &&
      other.offsetTimeOriginal == offsetTimeOriginal &&
      other.dateTimeDigitized == dateTimeDigitized &&
      other.offsetTimeDigitized == offsetTimeDigitized &&
      other.pixelWidth == pixelWidth &&
      other.pixelHeight == pixelHeight &&
      other.gpsLatitudeRef == gpsLatitudeRef &&
      _listEquals(other.gpsLatitude, gpsLatitude) &&
      other.gpsLongitudeRef == gpsLongitudeRef &&
      _listEquals(other.gpsLongitude, gpsLongitude);

  @override
  int get hashCode => Object.hash(
    orientation,
    dateTimeOriginal,
    offsetTimeOriginal,
    dateTimeDigitized,
    offsetTimeDigitized,
    pixelWidth,
    pixelHeight,
    gpsLatitudeRef,
    gpsLatitude == null ? null : Object.hashAll(gpsLatitude!),
    gpsLongitudeRef,
    gpsLongitude == null ? null : Object.hashAll(gpsLongitude!),
  );

  @override
  String toString() =>
      'ExifValues(orientation: $orientation, '
      'dateTimeOriginal: $dateTimeOriginal, '
      'offsetTimeOriginal: $offsetTimeOriginal, '
      'dateTimeDigitized: $dateTimeDigitized, '
      'offsetTimeDigitized: $offsetTimeDigitized, '
      'pixels: $pixelWidth x $pixelHeight, '
      'gps: $gpsLatitudeRef $gpsLatitude $gpsLongitudeRef $gpsLongitude)';
}

bool _listEquals(List<ExifRational>? a, List<ExifRational>? b) {
  if (a == null || b == null) return a == b;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
