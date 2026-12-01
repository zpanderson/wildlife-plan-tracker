/// A photo stored on the phone and read, before its row is saved (S03-15
/// AC5).
library;

import '../map/geo_point.dart';
import 'display_copy.dart';
import 'photo_labels.dart';
import 'photo_metadata.dart';
import 'photo_type.dart';

/// Whether a camera photo's copy reached the phone's gallery
/// (`file_states.gallery_copy`, Q69).
enum GalleryCopyState { saved, failed }

/// A photo whose original (and display copy, if made) is in the file
/// store, not yet in the database (S03-15 AC5). It holds no path: the
/// store builds the paths from [propertyId], [id] and [type] (D12).
final class PreparedPhoto {
  const PreparedPhoto({
    required this.id,
    required this.propertyId,
    required this.origin,
    required this.fileName,
    required this.type,
    required this.sizeBytes,
    required this.contentHash,
    this.size,
    this.orientation = 1,
    this.displaySizeBytes,
    this.takenAt,
    this.takenAtSource,
    this.location,
    this.locationSource,
    this.locationAccuracyMetres,
    this.galleryCopy,
  });

  /// The photo's row id, which names its files.
  final String id;
  final String propertyId;

  /// `camera` for `takePhoto()`, `gallery` for `pickPhotos()`, whatever
  /// the file holds (PHO-10).
  final PhotoOrigin origin;

  /// The name the picker gave.
  final String fileName;
  final PhotoType type;

  /// The original's size in bytes, unmodified.
  final int sizeBytes;

  /// The original's SHA-256 in lowercase hex.
  final String contentHash;

  /// The original's pixels as stored, before orientation.
  final PixelSize? size;

  /// The EXIF orientation, 1 to 8.
  final int orientation;

  /// The display copy's size in bytes, or null when none was made.
  final int? displaySizeBytes;

  /// When it was taken (UTC), and where that came from.
  final DateTime? takenAt;
  final PhotoValueSource? takenAtSource;

  /// Where it was taken, and where that came from; an accuracy only from
  /// the phone.
  final GeoPoint? location;
  final PhotoValueSource? locationSource;
  final double? locationAccuracyMetres;

  /// For a camera photo, whether its gallery copy was saved; null for a
  /// gallery photo.
  final GalleryCopyState? galleryCopy;

  bool get hasDisplay => displaySizeBytes != null;

  @override
  String toString() => 'PreparedPhoto($id, $fileName, ${origin.name})';
}
