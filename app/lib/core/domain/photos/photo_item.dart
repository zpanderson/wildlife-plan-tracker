/// One photo as the photo section, the thumbnails and the viewer show it
/// (S03-16, S03-17): a saved photo with this phone's file state, or a
/// photo prepared on a form and not saved yet, or one still being prepared.
library;

import '../formatting.dart';
import '../map/geo_point.dart';
import '../stored_files.dart';
import 'photo_labels.dart';
import 'photo_location.dart';
import 'photo_metadata.dart';
import 'photo_type.dart';
import 'prepared_photo.dart';

final class PhotoItem {
  const PhotoItem({
    required this.id,
    required this.propertyId,
    required this.origin,
    required this.mimeType,
    this.hasDisplay = false,
    this.caption,
    this.includeInReport = true,
    this.takenAt,
    this.addedAt,
    this.position,
    this.galleryCopy,
    this.contentHash,
    this.isNew = false,
    this.isPreparing = false,
  });

  /// A photo still being prepared (S03-16 AC2, S03-17 AC2): shown as a
  /// thumbnail with a progress indicator. [id] is only for this list.
  const PhotoItem.preparing(this.id, {required this.propertyId})
    : origin = PhotoOrigin.gallery,
      mimeType = '',
      hasDisplay = false,
      caption = null,
      includeInReport = true,
      takenAt = null,
      addedAt = null,
      position = null,
      galleryCopy = null,
      contentHash = null,
      isNew = true,
      isPreparing = true;

  /// A photo prepared on a form, not saved yet.
  factory PhotoItem.prepared(
    PreparedPhoto photo, {
    required bool includeInReport,
  }) {
    final location = photo.location;
    final source = photo.locationSource;
    return PhotoItem(
      id: photo.id,
      propertyId: photo.propertyId,
      origin: photo.origin,
      mimeType: photo.type.mimeType,
      hasDisplay: photo.hasDisplay,
      includeInReport: includeInReport,
      takenAt: photo.takenAt,
      position: location == null || source == null
          ? null
          : PhotoPosition(
              location,
              source,
              accuracyMeters: photo.locationAccuracyMeters,
            ),
      galleryCopy: photo.galleryCopy,
      contentHash: photo.contentHash,
      isNew: true,
    );
  }

  final String id;
  final String propertyId;
  final PhotoOrigin origin;
  final String mimeType;

  /// Whether this phone has the display copy.
  final bool hasDisplay;
  final String? caption;
  final bool includeInReport;

  /// When it was taken (UTC), or null.
  final DateTime? takenAt;

  /// When it was added (UTC): a saved photo's `created_at`; null for one
  /// on a form, not saved yet. A photo with no time taken and no entry is
  /// dated by it (S05-7 AC4).
  final DateTime? addedAt;

  /// Its own position, or null.
  final PhotoPosition? position;

  /// For a camera photo, whether its gallery copy was saved on this phone.
  final GalleryCopyState? galleryCopy;

  /// The original's SHA-256, for S03-14 AC9's repeat check; null while
  /// preparing.
  final String? contentHash;

  /// Prepared on the form and not saved yet.
  final bool isNew;

  /// Still being prepared.
  final bool isPreparing;

  /// Whether a copy is in the phone's gallery: a camera photo whose copy
  /// was saved (S03-15 AC17).
  bool get hasGalleryCopy =>
      origin == PhotoOrigin.camera && galleryCopy == GalleryCopyState.saved;

  FileKey? get originalKey {
    final type = PhotoType.fromMimeType(mimeType);
    return type == null ? null : _key(FileKind.photoOriginal, type.extension);
  }

  FileKey? get displayKey => _key(FileKind.photoDisplay, 'jpg');

  FileKey? _key(FileKind kind, String extension) {
    if (isPreparing) return null;
    try {
      return FileKey(
        kind: kind,
        propertyId: propertyId,
        rowId: id,
        extension: extension,
      );
    } on ArgumentError {
      return null;
    }
  }

  PhotoItem copyWith({String? Function()? caption, bool? includeInReport}) =>
      PhotoItem(
        id: id,
        propertyId: propertyId,
        origin: origin,
        mimeType: mimeType,
        hasDisplay: hasDisplay,
        caption: caption == null ? this.caption : caption(),
        includeInReport: includeInReport ?? this.includeInReport,
        takenAt: takenAt,
        addedAt: addedAt,
        position: position,
        galleryCopy: galleryCopy,
        contentHash: contentHash,
        isNew: isNew,
        isPreparing: isPreparing,
      );

  @override
  String toString() => 'PhotoItem($id, ${origin.name}${isNew ? ', new' : ''})';
}

/// A thumbnail's semantics label (S03-16 AC14): "Photo 2 of 5, taken in
/// app, Mar 14, 2026", "Photo 2 of 5, imported from gallery, Mar 14, 2026",
/// without the date when it has none. [localTakenAt] is a local time.
String photoSemanticsLabel(
  int number,
  int total,
  PhotoOrigin origin,
  DateTime? localTakenAt,
) {
  final how = switch (origin) {
    PhotoOrigin.camera => 'taken in app',
    PhotoOrigin.gallery => 'imported from gallery',
  };
  final date = localTakenAt == null ? '' : ', ${formatDate(localTakenAt)}';
  return 'Photo $number of $total, $how$date';
}

/// Section 1's "Viewer title": "2 of 5".
String viewerTitle(int number, int total) => '$number of $total';

/// The viewer's origin line (S03-16 AC6): "Taken in app · Also in the
/// phone's gallery", "Taken in app · Not in the phone's gallery" when
/// saving it there failed, "Taken in app" when this phone doesn't know,
/// and "Imported from gallery".
String photoOriginLine(PhotoOrigin origin, GalleryCopyState? galleryCopy) =>
    switch ((origin, galleryCopy)) {
      (PhotoOrigin.gallery, _) => PhotoOrigin.gallery.label,
      (PhotoOrigin.camera, GalleryCopyState.saved) =>
        "${PhotoOrigin.camera.label} · Also in the phone's gallery",
      (PhotoOrigin.camera, GalleryCopyState.failed) =>
        "${PhotoOrigin.camera.label} · Not in the phone's gallery",
      (PhotoOrigin.camera, null) => PhotoOrigin.camera.label,
    };

/// [point] as a [PhotoPosition] from [source] with [accuracy], or null.
PhotoPosition? photoPositionOf(
  double? latitude,
  double? longitude,
  PhotoValueSource? source,
  double? accuracy,
) {
  if (latitude == null || longitude == null || source == null) return null;
  try {
    return PhotoPosition(
      GeoPoint(latitude, longitude),
      source,
      accuracyMeters: accuracy,
    );
  } on ArgumentError {
    return null;
  }
}
