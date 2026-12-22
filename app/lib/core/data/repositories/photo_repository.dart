import 'package:drift/drift.dart';

import '../../domain/photos/photo_item.dart';
import '../../domain/photos/photo_labels.dart';
import '../../domain/photos/photo_metadata.dart';
import '../../domain/photos/photo_screening.dart';
import '../../domain/photos/photo_type.dart';
import '../../domain/photos/prepared_photo.dart';
import '../../domain/stored_files.dart';
import '../../domain/write_refusal.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// Where a photo's files are, worked out from its row (D12): the original
/// at `photos/<propertyId>/<id>.<ext>`, with the extension of its stored
/// type (S03-14 AC1), and the display copy at
/// `photos/<propertyId>/display/<id>.jpg`. Null when the row's ids aren't
/// UUIDs or its type isn't one this version knows, so a row from a backup
/// or another phone can't name a file elsewhere.
extension PhotoFiles on Photo {
  FileKey? get originalKey {
    final type = PhotoType.fromMimeType(mimeType);
    if (type == null) return null;
    return _key(FileKind.photoOriginal, type.extension);
  }

  FileKey? get displayKey => _key(FileKind.photoDisplay, 'jpg');

  FileKey? _key(FileKind kind, String extension) {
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
}

/// [photo] and this phone's [state] of it as the photo section shows it.
PhotoItem photoItemOf(Photo photo, FileState? state) => PhotoItem(
  id: photo.id,
  propertyId: photo.propertyId,
  origin: PhotoOrigin.fromName(photo.origin) ?? PhotoOrigin.gallery,
  mimeType: photo.mimeType,
  hasDisplay: state?.hasDisplay ?? false,
  caption: photo.caption,
  includeInReport: photo.includeInReport,
  takenAt: photo.takenAt,
  addedAt: photo.createdAt,
  position: photoPositionOf(
    photo.latitude,
    photo.longitude,
    switch (photo.locationSource) {
      'exif' => PhotoValueSource.exif,
      'device' => PhotoValueSource.device,
      _ => null,
    },
    photo.locationAccuracyM,
  ),
  galleryCopy: switch (state?.galleryCopy) {
    'saved' => GalleryCopyState.saved,
    'failed' => GalleryCopyState.failed,
    _ => null,
  },
  contentHash: photo.contentHash,
);

/// What a form changed of an entry's or a feature's photos, applied on Save
/// (S03-16 AC3, AC9): new photos, captions and "Include in report" by
/// photo id (new or saved), and the saved photos deleted.
final class PhotoChanges {
  const PhotoChanges({
    this.added = const [],
    this.captions = const {},
    this.includeInReport = const {},
    this.deleted = const {},
  });

  static const none = PhotoChanges();

  final List<PreparedPhoto> added;
  final Map<String, String?> captions;
  final Map<String, bool> includeInReport;
  final Set<String> deleted;

  bool get isEmpty =>
      added.isEmpty &&
      captions.isEmpty &&
      includeInReport.isEmpty &&
      deleted.isEmpty;
}

/// A property's photos on this phone (S03-15 AC9, AC11).
typedef PhotoStorage = ({
  /// The photos that aren't deleted.
  int count,

  /// The bytes of their originals and display copies on this phone.
  int bytes,

  /// How many are queued for upload.
  int queued,

  /// How many camera photos have no gallery copy (`failed`).
  int notInGallery,
});

/// The photos on log entries and map features, and this phone's
/// `file_states` rows for them (S03-15 AC8, AC9; F3, D12).
///
/// The photo rows are shared and written through [writer] (D5). The
/// `file_states` rows are local, like `local_settings`, and written here
/// directly, in the same transaction.
class PhotoRepository extends StampedRepository {
  PhotoRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Stores [prepared] on the log entry [entryId] or the map feature
  /// [featureId] (exactly one), after the target's last photo, with each
  /// photo's `file_states` row, in one transaction; it joins the caller's
  /// when there is one. Returns the rows in [prepared]'s order.
  ///
  /// `include_in_report` is on for an entry's photos and off for a
  /// feature's (Q68). A camera photo's `gallery_copy` is its
  /// [PreparedPhoto.galleryCopy] (`failed` when unknown); a gallery
  /// photo's is null.
  ///
  /// Throws, writing nothing, a [WriteRefused] with the reason `limit`
  /// when the target would pass [maxPhotosPerTarget] photos that aren't
  /// deleted (S05-21 AC2), and an [ArgumentError] when neither or both
  /// targets are given, the target doesn't exist or a photo was prepared
  /// for another property. A deleted target is written to as given
  /// (LOG-10, O18, Q110).
  ///
  /// [captions] and [includeInReport], by photo id, give a photo the
  /// caption (S03-14 AC12's rule) and setting chosen on a form before it
  /// was saved (S03-16 AC9).
  ///
  /// [deletedAt], the target's own `deleted_at`, stores the photos deleted
  /// at that time, so they go and come back with the photos deleted with
  /// the target (S04-36, D3; [restoreDeletedWith]). They are numbered
  /// after those photos and the ones that aren't deleted, and the limit
  /// counts both, as both show once the target is restored. Only
  /// `FeatureService.addPhotos` passes it; without it a deleted target is
  /// written to as above.
  Future<List<Photo>> addAll(
    List<PreparedPhoto> prepared, {
    String? entryId,
    String? featureId,
    Map<String, String?> captions = const {},
    Map<String, bool> includeInReport = const {},
    DateTime? deletedAt,
  }) async {
    if ((entryId == null) == (featureId == null)) {
      throw ArgumentError('Give exactly one of entryId and featureId');
    }
    if (prepared.isEmpty) return const [];
    for (final photo in prepared) {
      final caption = captions[photo.id];
      final error = caption == null ? null : validateCaption(caption);
      if (error != null) throw ArgumentError.value(caption, 'captions', error);
    }
    final s = await stamp();
    return db.transaction(() async {
      final propertyId = entryId != null
          ? (await (db.select(
                  db.logEntries,
                )..where((e) => e.id.equals(entryId))).getSingleOrNull())
                ?.propertyId
          : (await (db.select(
                  db.mapFeatures,
                )..where((f) => f.id.equals(featureId!))).getSingleOrNull())
                ?.propertyId;
      if (propertyId == null) {
        throw ArgumentError.value(
          entryId ?? featureId,
          entryId != null ? 'entryId' : 'featureId',
          'No such target',
        );
      }
      for (final photo in prepared) {
        if (photo.propertyId != propertyId) {
          throw ArgumentError.value(
            photo.propertyId,
            'prepared',
            'Photo ${photo.id} was prepared for another property',
          );
        }
      }
      final live = deletedAt == null
          ? await _liveOn(entryId: entryId, featureId: featureId)
          : await _onTarget(
              entryId: entryId,
              featureId: featureId,
              deletedWith: deletedAt,
            ).get();
      if (live.length + prepared.length > maxPhotosPerTarget) {
        throw WriteRefused(
          WriteRefusalReason.limit,
          '${prepared.length} photos: the target has ${live.length} and '
          'takes at most $maxPhotosPerTarget',
        );
      }
      var position = live.isEmpty ? 0 : live.last.position;
      final rows = <Photo>[];
      for (final photo in prepared) {
        position++;
        final row = await writer.insert(
          db.photos,
          PhotosCompanion(
            id: Value(photo.id),
            propertyId: Value(propertyId),
            logEntryId: Value(entryId),
            mapFeatureId: Value(featureId),
            position: Value(position),
            origin: Value(photo.origin.name),
            fileName: Value(photo.fileName),
            mimeType: Value(photo.type.mimeType),
            sizeBytes: Value(photo.sizeBytes),
            width: Value(photo.size?.width),
            height: Value(photo.size?.height),
            orientation: Value(photo.orientation),
            contentHash: Value(photo.contentHash),
            takenAt: Value(photo.takenAtSource == null ? null : photo.takenAt),
            takenAtSource: Value(
              photo.takenAt == null ? null : photo.takenAtSource?.name,
            ),
            latitude: Value(
              _hasLocation(photo) ? photo.location!.latitude : null,
            ),
            longitude: Value(
              _hasLocation(photo) ? photo.location!.longitude : null,
            ),
            locationSource: Value(
              _hasLocation(photo) ? photo.locationSource!.name : null,
            ),
            locationAccuracyM: Value(
              _hasLocation(photo) &&
                      photo.locationSource == PhotoValueSource.device
                  ? photo.locationAccuracyMeters
                  : null,
            ),
            caption: Value(cleanCaption(captions[photo.id])),
            includeInReport: Value(
              includeInReport[photo.id] ?? entryId != null,
            ),
          ),
          s,
        );
        // A new row is never deleted (RowWriter.insert), so it is marked
        // deleted at the target's time straight after, in this transaction.
        rows.add(
          deletedAt == null
              ? row
              : (await writer.update(
                  db.photos,
                  row.id,
                  PhotosCompanion(deletedAt: Value(stampTime(deletedAt))),
                  s,
                ))!,
        );
        await _writeFileState(photo, s);
      }
      return rows;
    });
  }

  static bool _hasLocation(PreparedPhoto photo) =>
      photo.location != null && photo.locationSource != null;

  Future<void> _writeFileState(PreparedPhoto photo, Stamp s) {
    final at = stampTime(s.at);
    return db
        .into(db.fileStates)
        .insert(
          FileStatesCompanion.insert(
            id: newId(),
            createdAt: at,
            createdBy: s.by,
            updatedAt: at,
            updatedBy: s.by,
            fileId: photo.id,
            kind: 'photo',
            hasOriginal: const Value(true),
            hasDisplay: Value(photo.hasDisplay),
            displaySizeBytes: Value(photo.displaySizeBytes),
            uploadState: const Value('queued'),
            galleryCopy: Value(switch (photo.origin) {
              PhotoOrigin.camera =>
                (photo.galleryCopy ?? GalleryCopyState.failed).name,
              PhotoOrigin.gallery => null,
            }),
          ),
        );
  }

  /// The target's photos that aren't deleted, and with [deletedWith] those
  /// deleted at that time too.
  SimpleSelectStatement<$PhotosTable, Photo> _onTarget({
    String? entryId,
    String? featureId,
    DateTime? deletedWith,
  }) => db.select(db.photos)
    ..where(
      (p) =>
          (entryId != null
              ? p.logEntryId.equals(entryId)
              : p.mapFeatureId.equals(featureId!)) &
          (deletedWith == null
              ? p.deletedAt.isNull()
              : p.deletedAt.isNull() |
                    p.deletedAt.equals(stampTime(deletedWith))),
    )
    ..orderBy([
      (p) => OrderingTerm.asc(p.position),
      (p) => OrderingTerm.asc(p.createdAt),
      (p) => OrderingTerm.asc(p.id),
    ]);

  Future<List<Photo>> _liveOn({String? entryId, String? featureId}) =>
      _onTarget(entryId: entryId, featureId: featureId).get();

  /// How many live photos each of property [propertyId]'s entries has, by
  /// entry id; an entry with none isn't listed (S09-5, the Entries list's
  /// marks).
  Stream<Map<String, int>> watchCountsByEntry(String propertyId) {
    final photos = db.photos;
    final count = photos.id.count();
    final query = db.selectOnly(photos)
      ..addColumns([photos.logEntryId, count])
      ..where(
        photos.propertyId.equals(propertyId) &
            photos.logEntryId.isNotNull() &
            photos.deletedAt.isNull(),
      )
      ..groupBy([photos.logEntryId]);
    return query.watch().map(
      (rows) => {
        for (final row in rows) row.read(photos.logEntryId)!: row.read(count)!,
      },
    );
  }

  /// The entry's photos that aren't deleted, by position.
  Stream<List<Photo>> watchForEntry(String entryId) =>
      _onTarget(entryId: entryId).watch();

  /// The feature's photos that aren't deleted, by position.
  Stream<List<Photo>> watchForFeature(String featureId) =>
      _onTarget(featureId: featureId).watch();

  /// The photo [id], or null when there is none or it is deleted.
  Future<Photo?> getById(String id) => (db.select(
    db.photos,
  )..where((p) => p.id.equals(id) & p.deletedAt.isNull())).getSingleOrNull();

  /// Sets photo [id]'s caption: trimmed, and none when blank (S03-14 AC12).
  /// Throws an [ArgumentError], writing nothing, when it is too long.
  Future<Photo?> setCaption(String id, String? caption) async {
    final error = caption == null ? null : validateCaption(caption);
    if (error != null) throw ArgumentError.value(caption, 'caption', error);
    final s = await stamp();
    return writer.update(
      db.photos,
      id,
      PhotosCompanion(caption: Value(cleanCaption(caption))),
      s,
    );
  }

  /// Sets whether photo [id] is in the annual report (PHO-4).
  Future<Photo?> setIncludeInReport(String id, bool include) async {
    final s = await stamp();
    return writer.update(
      db.photos,
      id,
      PhotosCompanion(includeInReport: Value(include)),
      s,
    );
  }

  /// Marks the photos [ids] deleted, sharing one `deleted_at`, and numbers
  /// the others on each of their entries and features 1 to n, in one
  /// transaction. Their files stay for 30 days (Q63).
  Future<void> softDelete(Iterable<String> ids) async {
    final s = await stamp();
    await db.transaction(() async {
      final targets = <({String? entryId, String? featureId})>{};
      for (final id in ids) {
        final deleted = await writer.softDelete(db.photos, id, s);
        if (deleted != null) {
          targets.add((
            entryId: deleted.logEntryId,
            featureId: deleted.mapFeatureId,
          ));
        }
      }
      for (final (:entryId, :featureId) in targets) {
        final live = await _liveOn(entryId: entryId, featureId: featureId);
        for (var i = 0; i < live.length; i++) {
          if (live[i].position == i + 1) continue;
          await writer.update(
            db.photos,
            live[i].id,
            PhotosCompanion(position: Value(i + 1)),
            s,
          );
        }
      }
    });
  }

  /// Marks the entry's photos deleted at [at], the entry's own
  /// `deleted_at`, so they come back with it (Q63, D3). Their positions
  /// stay as they were.
  Future<void> softDeleteForEntry(String entryId, DateTime at) =>
      _softDeleteAllAt(_onTarget(entryId: entryId), at);

  /// Marks the feature's photos deleted at [at], the feature's own
  /// `deleted_at` (Q63, D3).
  Future<void> softDeleteForFeature(String featureId, DateTime at) =>
      _softDeleteAllAt(_onTarget(featureId: featureId), at);

  Future<void> _softDeleteAllAt(
    SimpleSelectStatement<$PhotosTable, Photo> query,
    DateTime at,
  ) async {
    final s = (at: at, by: (await stamp()).by);
    await db.transaction(() async {
      for (final photo in await query.get()) {
        await writer.softDelete(db.photos, photo.id, s);
      }
    });
  }

  /// Clears `deleted_at` on the entry's or feature's photos deleted at
  /// [deletedAt], the time of the delete that took them with it (D3, Q63),
  /// when that delete is undone. Each is stamped, as a restore is the
  /// user's own action.
  Future<void> restoreDeletedWith({
    String? entryId,
    String? featureId,
    required DateTime deletedAt,
  }) async {
    final s = await stamp();
    await db.transaction(() async {
      final rows =
          await (db.select(db.photos)..where(
                (p) =>
                    (entryId != null
                        ? p.logEntryId.equals(entryId)
                        : p.mapFeatureId.equals(featureId!)) &
                    p.deletedAt.equals(stampTime(deletedAt)),
              ))
              .get();
      for (final row in rows) {
        await writer.update(
          db.photos,
          row.id,
          const PhotosCompanion(deletedAt: Value(null)),
          s,
        );
      }
    });
  }

  /// Applies a form's photo [changes] to the entry or feature (S03-16 AC3,
  /// AC9), in one transaction that joins the caller's: deletes (the others
  /// renumbered), captions, "Include in report", then the new photos after
  /// the others. Each photo row it changes is stamped; nothing else is.
  Future<void> applyChanges(
    PhotoChanges changes, {
    String? entryId,
    String? featureId,
  }) async {
    if (changes.isEmpty) return;
    for (final caption in changes.captions.values) {
      final error = caption == null ? null : validateCaption(caption);
      if (error != null) throw ArgumentError.value(caption, 'caption', error);
    }
    await db.transaction(() async {
      if (changes.deleted.isNotEmpty) await softDelete(changes.deleted);
      for (final MapEntry(key: id, value: caption)
          in changes.captions.entries) {
        if (changes.deleted.contains(id)) continue;
        await setCaption(id, caption);
      }
      for (final MapEntry(key: id, value: include)
          in changes.includeInReport.entries) {
        if (changes.deleted.contains(id)) continue;
        await setIncludeInReport(id, include);
      }
      if (changes.added.isNotEmpty) {
        await addAll(
          changes.added,
          entryId: entryId,
          featureId: featureId,
          captions: changes.captions,
          includeInReport: changes.includeInReport,
        );
      }
    });
  }

  /// The entry's photos that aren't deleted, by position, with this
  /// phone's file state (S03-16).
  Stream<List<PhotoItem>> watchItemsForEntry(String entryId) =>
      _watchItems(db.photos.logEntryId.equals(entryId));

  /// The feature's photos that aren't deleted, by position, with this
  /// phone's file state (S03-17).
  Stream<List<PhotoItem>> watchItemsForFeature(String featureId) =>
      _watchItems(db.photos.mapFeatureId.equals(featureId));

  Stream<List<PhotoItem>> _watchItems(Expression<bool> target) {
    final query =
        db.select(db.photos).join([
            leftOuterJoin(
              db.fileStates,
              db.fileStates.fileId.equalsExp(db.photos.id),
            ),
          ])
          ..where(target & db.photos.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.asc(db.photos.position),
            OrderingTerm.asc(db.photos.createdAt),
            OrderingTerm.asc(db.photos.id),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          photoItemOf(
            row.readTable(db.photos),
            row.readTableOrNull(db.fileStates),
          ),
      ],
    );
  }

  /// The property's photos on this phone (S03-15 AC9): of the photos that
  /// aren't deleted, how many there are, the bytes of their originals
  /// (where this phone has them) and display copies, how many are queued
  /// for upload, and how many camera photos have no gallery copy.
  Stream<PhotoStorage> watchPhotoStorage(String propertyId) {
    final query =
        db.select(db.photos).join([
          leftOuterJoin(
            db.fileStates,
            db.fileStates.fileId.equalsExp(db.photos.id),
          ),
        ])..where(
          db.photos.propertyId.equals(propertyId) &
              db.photos.deletedAt.isNull(),
        );
    return query.watch().map((rows) {
      var bytes = 0;
      var queued = 0;
      var notInGallery = 0;
      for (final row in rows) {
        final photo = row.readTable(db.photos);
        final state = row.readTableOrNull(db.fileStates);
        if (state == null) continue;
        if (state.hasOriginal) bytes += photo.sizeBytes;
        bytes += state.displaySizeBytes ?? 0;
        if (state.uploadState == 'queued') queued++;
        if (photo.origin == PhotoOrigin.camera.name &&
            state.galleryCopy == 'failed') {
          notInGallery++;
        }
      }
      return (
        count: rows.length,
        bytes: bytes,
        queued: queued,
        notInGallery: notInGallery,
      );
    });
  }
}

/// What the start-up sweep reads and fixes of photos (S03-15 AC10): every
/// photo row, deleted or not, and this phone's `file_states` rows. Reads
/// and local writes only, so it needs no stamp.
class PhotoFileStates {
  PhotoFileStates(this.db);

  final AppDatabase db;

  /// Every photo row, deleted or not.
  Future<List<Photo>> allIncludingDeleted() => db.select(db.photos).get();

  /// This phone's `file_states` rows for photos, by file id.
  Future<Map<String, FileState>> photoStates() => _states('photo');

  /// This phone's `file_states` rows for receipts and documents, by file id
  /// (observation 230).
  Future<Map<String, FileState>> documentStates() => _states('document');

  Future<Map<String, FileState>> _states(String kind) async => {
    for (final row in await (db.select(
      db.fileStates,
    )..where((f) => f.kind.equals(kind))).get())
      row.fileId: row,
  };

  /// Brings the `file_states` row [state] in line with the files there:
  /// [hasOriginal], [displaySizeBytes] (null when there is no display
  /// copy), and no upload queued without an original. Writes only when
  /// something differs.
  Future<void> reconcile(
    FileState state, {
    required bool hasOriginal,
    required int? displaySizeBytes,
    required DateTime at,
  }) async {
    final hasDisplay = displaySizeBytes != null && displaySizeBytes > 0;
    final size = hasDisplay ? displaySizeBytes : null;
    final uploadState = hasOriginal || state.uploadState != 'queued'
        ? state.uploadState
        : null;
    if (state.hasOriginal == hasOriginal &&
        state.hasDisplay == hasDisplay &&
        state.displaySizeBytes == size &&
        state.uploadState == uploadState) {
      return;
    }
    await (db.update(db.fileStates)..where((f) => f.id.equals(state.id))).write(
      FileStatesCompanion(
        hasOriginal: Value(hasOriginal),
        hasDisplay: Value(hasDisplay),
        displaySizeBytes: Value(size),
        uploadState: Value(uploadState),
        updatedAt: Value(stampTime(at)),
      ),
    );
  }
}
