import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Reads nothing: every photo has [ExifValues.empty].
///
/// The app uses this until the owner chooses an EXIF package (S03-15 AC1,
/// Q112): the approved `exif` package failed the maintenance check (no
/// release since 2023-10-09). Until then, a camera photo takes its date
/// from the clock and its position from the phone's GPS (AC7), and a
/// gallery photo has no date or location of its own, so it shows "Date
/// taken unknown" and its entry's or feature's location (Q66, Q67).
class NoExifReader implements ExifReader {
  const NoExifReader();

  @override
  Future<ExifValues> read(String path) async => ExifValues.empty;
}

/// The EXIF reader. Tests override it with a fake.
final exifReaderProvider = Provider<ExifReader>((ref) => const NoExifReader());
