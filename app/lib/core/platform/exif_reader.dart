import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native_exif/native_exif.dart';

import '../domain/photos/exif_values.dart';

export '../domain/photos/exif_values.dart' show ExifRational, ExifValues;

/// Reads a stored photo's EXIF tags into S03-14's plain [ExifValues]
/// (S03-15). No EXIF package type leaves the adapter.
abstract interface class ExifReader {
  /// The tags of the file at [path] that S03-14's notes list. Never
  /// throws: a file it can't read (an error, a format it doesn't read, or
  /// no EXIF) gives [ExifValues.empty].
  Future<ExifValues> read(String path);
}

/// Reads nothing: every photo has [ExifValues.empty]. For platforms
/// without [NativeExifReader]'s plugin; tests use their own fakes.
class NoExifReader implements ExifReader {
  const NoExifReader();

  @override
  Future<ExifValues> read(String path) async => ExifValues.empty;
}

/// The EXIF tags read, by their `ExifInterface` names.
abstract final class ExifTags {
  static const orientation = 'Orientation';
  static const dateTimeOriginal = 'DateTimeOriginal';
  static const offsetTimeOriginal = 'OffsetTimeOriginal';
  static const dateTimeDigitized = 'DateTimeDigitized';
  static const offsetTimeDigitized = 'OffsetTimeDigitized';
  static const pixelWidth = 'PixelXDimension';
  static const pixelHeight = 'PixelYDimension';
  static const latitudeRef = 'GPSLatitudeRef';
  static const latitude = 'GPSLatitude';
  static const longitudeRef = 'GPSLongitudeRef';
  static const longitude = 'GPSLongitude';

  static const all = [
    orientation,
    dateTimeOriginal,
    offsetTimeOriginal,
    dateTimeDigitized,
    offsetTimeDigitized,
    pixelWidth,
    pixelHeight,
    latitudeRef,
    latitude,
    longitudeRef,
    longitude,
  ];
}

/// The denominator a decimal degree is written over, as a rational: nine
/// places, well past the 6 a position keeps (M4).
const _degreeScale = 1000000000;

/// [ExifReader] on `native_exif` (O21, the owner's answer to Q112), which
/// reads through Android's `androidx.exifinterface` 1.4.2: JPEG, PNG, WebP,
/// HEIF and HEIC (Android 9 and later for HEIF) and raw formats.
///
/// Each tag is read by its name. The plugin gives text for every tag except
/// GPSLatitude and GPSLongitude, which it gives as unsigned decimal degrees
/// (from `ExifInterface.getLatLong`, null when the GPS tags are missing or
/// invalid); they are handed over as degrees over [_degreeScale], with
/// zero minutes and seconds, so S03-14's rules read the same value. The
/// references come as written. Any failure gives [ExifValues.empty].
class NativeExifReader implements ExifReader {
  const NativeExifReader();

  @override
  Future<ExifValues> read(String path) async {
    Exif? exif;
    try {
      exif = await Exif.fromPath(path);
      final tags = <String, Object?>{};
      for (final tag in ExifTags.all) {
        try {
          tags[tag] = await exif.getAttribute<Object>(tag);
        } on Object {
          // A tag that can't be read is missing (S03-14 AC8).
        }
      }
      return exifValuesOf(tags);
    } on Object {
      return ExifValues.empty;
    } finally {
      try {
        await exif?.close();
      } on Object {
        // Nothing to keep.
      }
    }
  }
}

/// The plugin's [tags], by `ExifInterface` name, as S03-14's model.
/// Values of an unexpected type are left out.
ExifValues exifValuesOf(Map<String, Object?> tags) {
  String? text(String tag) => switch (tags[tag]) {
    final String value => value,
    _ => null,
  };
  int? whole(String tag) => switch (tags[tag]) {
    final int value => value,
    final String value => int.tryParse(value.trim()),
    _ => null,
  };
  List<ExifRational>? degrees(String tag) {
    final value = switch (tags[tag]) {
      final num value => value.toDouble(),
      final String value => double.tryParse(value.trim()),
      _ => null,
    };
    if (value == null || !value.isFinite) return null;
    return [((value * _degreeScale).round(), _degreeScale), (0, 1), (0, 1)];
  }

  return ExifValues(
    orientation: whole(ExifTags.orientation),
    dateTimeOriginal: text(ExifTags.dateTimeOriginal),
    offsetTimeOriginal: text(ExifTags.offsetTimeOriginal),
    dateTimeDigitized: text(ExifTags.dateTimeDigitized),
    offsetTimeDigitized: text(ExifTags.offsetTimeDigitized),
    pixelWidth: whole(ExifTags.pixelWidth),
    pixelHeight: whole(ExifTags.pixelHeight),
    gpsLatitudeRef: text(ExifTags.latitudeRef),
    gpsLatitude: degrees(ExifTags.latitude),
    gpsLongitudeRef: text(ExifTags.longitudeRef),
    gpsLongitude: degrees(ExifTags.longitude),
  );
}

/// The EXIF reader: `native_exif`'s (O21). Tests override it with a fake.
final exifReaderProvider = Provider<ExifReader>(
  (ref) => const NativeExifReader(),
);
