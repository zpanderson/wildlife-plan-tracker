// S03-15 AC10: the start-up sweep, extended for photos, on real files with
// a fake clock.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';

import 'photo_test_helpers.dart';

void main() {
  late PhotoData data;
  late Directory root;
  late LocalFileStore store;
  late FileSweep sweep;
  late String propertyId;
  late String entryId;
  late DateTime now;
  final longAgo = DateTime.utc(2026, 1, 1);

  setUp(() async {
    data = PhotoData();
    root = await Directory.systemTemp.createTemp('photo_sweep_test');
    store = LocalFileStore(() async => root);
    now = DateTime.utc(2027, 3, 1, 12);
    sweep = FileSweep(
      store: store,
      documents: data.data.documents,
      planDocuments: data.data.planDocuments,
      clock: () => now,
    );
    propertyId = await data.property();
    entryId = await data.entry(propertyId);
  });
  tearDown(() async {
    await data.close();
    await root.delete(recursive: true);
  });

  File onDisk(String relativePath) =>
      File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

  void put(String relativePath, {int bytes = 10, DateTime? modified}) {
    onDisk(relativePath)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(List.filled(bytes, 7))
      ..setLastModifiedSync(modified ?? longAgo);
  }

  /// A photo on the entry with its original and display copy on disk, a
  /// year old.
  Future<Photo> photo({int displayBytes = 400}) async {
    final row = (await data.photos.addAll([
      prepared(propertyId, displaySizeBytes: displayBytes),
    ], entryId: entryId)).single;
    put(row.originalKey!.relativePath, bytes: 3000);
    put(row.displayKey!.relativePath, bytes: displayBytes);
    return row;
  }

  bool hasFiles(Photo row) =>
      onDisk(row.originalKey!.relativePath).existsSync() &&
      onDisk(row.displayKey!.relativePath).existsSync();

  bool hasNoFiles(Photo row) =>
      !onDisk(row.originalKey!.relativePath).existsSync() &&
      !onDisk(row.displayKey!.relativePath).existsSync();

  /// Deletes [row] at [at], with every other live photo on its entry.
  Future<void> deleteAt(Photo row, DateTime at) =>
      data.photos.softDeleteForEntry(row.logEntryId!, at);

  test('S03-15 AC10: a file under photos/ that no photos row names is deleted, e.g. a photo picked for an entry that was never saved', () async {
    final kept = await photo();
    final original = 'photos/$propertyId/${newId()}.jpg';
    final display = 'photos/$propertyId/display/${newId()}.jpg';
    put(original, modified: now.subtract(const Duration(days: 2)));
    put(display, modified: now.subtract(const Duration(days: 2)));
    final deleted = await sweep.run();
    expect(deleted, unorderedEquals([original, display]));
    expect(hasFiles(kept), isTrue);
  });

  test("S03-15 AC10: an unsaved photo's files younger than a day are kept, as S03-23 AC3 keeps any file whose row may still be saving", () async {
    final fresh = 'photos/$propertyId/${newId()}.jpg';
    put(fresh, modified: now.subtract(const Duration(hours: 2)));
    expect(await sweep.run(), isEmpty);
    expect(onDisk(fresh).existsSync(), isTrue);
  });

  test('S03-15 AC10: the files of a photo deleted more than 30 days ago are deleted, and its row stays (Q63)', () async {
    final row = await photo();
    await deleteAt(row, now.subtract(const Duration(days: 31)));
    final deleted = await sweep.run();
    expect(
      deleted,
      unorderedEquals([
        row.originalKey!.relativePath,
        row.displayKey!.relativePath,
      ]),
    );
    expect(hasNoFiles(row), isTrue);
    final stored = await (data.db.select(
      data.db.photos,
    )..where((x) => x.id.equals(row.id))).getSingle();
    expect(stored.deletedAt, isNotNull);
  });

  test('S03-15 AC10: the files of a photo deleted 29 days ago, or exactly 30, are kept', () async {
    final row = await photo();
    await deleteAt(row, now.subtract(const Duration(days: 29)));
    expect(await sweep.run(), isEmpty);
    expect(hasFiles(row), isTrue);
    now = DateTime.utc(2027, 3, 2, 12);
    expect(await sweep.run(), isEmpty, reason: 'exactly 30 days');
    now = now.add(const Duration(milliseconds: 1));
    expect(await sweep.run(), hasLength(2));
  });

  test("S03-15 AC10: photos that aren't deleted keep their files, whatever their age", () async {
    final row = await photo();
    now = DateTime.utc(2030, 1, 1);
    expect(await sweep.run(), isEmpty);
    expect(hasFiles(row), isTrue);
  });

  test('S03-15 AC10: the 30 days are named in one constant', () {
    expect(deletedFileRetention, const Duration(days: 30));
  });

  group('S03-15 AC10: file_states follow the files actually there', () {
    test('S03-15 AC10: a restored database whose files are missing no longer claims them', () async {
      // A row as another phone or a backup left it, with no files here.
      final row = (await data.photos.addAll([
        prepared(propertyId),
      ], entryId: entryId)).single;
      await sweep.run();
      final state = (await data.stateOf(row.id))!;
      expect(state.hasOriginal, isFalse);
      expect(state.hasDisplay, isFalse);
      expect(state.displaySizeBytes, isNull);
      expect(
        state.uploadState,
        isNull,
        reason: 'nothing to upload without the original',
      );
      expect(
        state.galleryCopy,
        'saved',
        reason: 'about the gallery, not this folder',
      );
      final storage = await data.photos.watchPhotoStorage(propertyId).first;
      expect(storage.bytes, 0);
      expect(storage.queued, 0);
    });

    test(
      'S03-15 AC10: a display copy that is there is claimed with its real size',
      () async {
        final row = (await data.photos.addAll([
          prepared(propertyId, displaySizeBytes: null),
        ], entryId: entryId)).single;
        put(row.originalKey!.relativePath, bytes: 3000);
        put(row.displayKey!.relativePath, bytes: 1234);
        await sweep.run();
        final state = (await data.stateOf(row.id))!;
        expect(state.hasOriginal, isTrue);
        expect(state.hasDisplay, isTrue);
        expect(state.displaySizeBytes, 1234);
        expect(state.uploadState, 'queued');
      },
    );

    test('S03-15 AC10: an original alone keeps has_original and loses the display copy', () async {
      final row = await photo(displayBytes: 400);
      onDisk(row.displayKey!.relativePath).deleteSync();
      await sweep.run();
      final state = (await data.stateOf(row.id))!;
      expect(state.hasOriginal, isTrue);
      expect(state.hasDisplay, isFalse);
      expect(state.displaySizeBytes, isNull);
    });

    test(
      'S03-15 AC10: the files the 30-day rule deletes are no longer claimed',
      () async {
        final row = await photo();
        await deleteAt(row, now.subtract(const Duration(days: 40)));
        await sweep.run();
        final state = (await data.stateOf(row.id))!;
        expect(state.hasOriginal, isFalse);
        expect(state.hasDisplay, isFalse);
      },
    );

    test(
      'S03-15 AC10: a row that matches the files is left as it is',
      () async {
        final row = await photo(displayBytes: 400);
        final before = (await data.stateOf(row.id))!;
        now = now.add(const Duration(days: 1));
        await sweep.run();
        final after = (await data.stateOf(row.id))!;
        expect(after.updatedAt, before.updatedAt);
      },
    );

    test('S03-15 AC10: a camera photo with no gallery copy keeps failed; a gallery photo keeps null', () async {
      final rows = await data.photos.addAll([
        prepared(propertyId, galleryCopy: GalleryCopyState.failed),
        prepared(propertyId, origin: PhotoOrigin.gallery),
      ], entryId: entryId);
      await sweep.run();
      expect((await data.stateOf(rows[0].id))!.galleryCopy, 'failed');
      expect((await data.stateOf(rows[1].id))!.galleryCopy, isNull);
    });
  });

  test("S03-15 AC10: a photo row whose ids aren't UUIDs names no file and never reaches outside photos/", () async {
    final row = await photo();
    // A row as a backup could carry it, with a path trick for its id.
    await data.db.customStatement(
      "UPDATE photos SET id = '../../wildlife_plan_tracker' WHERE id = ?",
      [row.id],
    );
    final db = onDisk('wildlife_plan_tracker.sqlite')..writeAsStringSync('db');
    await sweep.run();
    expect(db.existsSync(), isTrue);
    expect((row.copyWith(id: '../../x')).originalKey, isNull);
  });

  test('S03-15 AC10: the sweep reads photos from the documents\' database by default', () async {
    final row = await photo();
    final explicit = FileSweep(
      store: store,
      documents: data.data.documents,
      planDocuments: data.data.planDocuments,
      clock: () => now,
      photoFiles: PhotoFileStates(data.db),
    );
    expect(
      (await explicit.rule()).named,
      contains(row.originalKey!.relativePath),
    );
    expect((await sweep.rule()).named, contains(row.displayKey!.relativePath));
  });

  test('S03-15 AC10: an unknown MIME type names no original', () async {
    final row = await photo();
    expect(row.copyWith(mimeType: 'image/gif').originalKey, isNull);
    expect(row.copyWith(mimeType: 'image/gif').displayKey, isNotNull);
  });

  group('Observation 196 (D16, O15): an original of a type this version '
      "doesn't know", () {
    /// A photo row of [mimeType], as a newer version could leave it (the
    /// CHECK is set aside, as that version's schema would allow it), with
    /// its original at `photos/<propertyId>/<id>.<extension>`, a year old.
    Future<Photo> newerPhoto(String mimeType, String extension) async {
      final row = (await data.photos.addAll([
        prepared(propertyId, displaySizeBytes: null),
      ], entryId: entryId)).single;
      await data.db.customStatement('PRAGMA ignore_check_constraints = ON');
      await data.db.customStatement(
        'UPDATE photos SET mime_type = ? WHERE id = ?',
        [mimeType, row.id],
      );
      await data.db.customStatement('PRAGMA ignore_check_constraints = OFF');
      put('photos/$propertyId/${row.id}.$extension', bytes: 3000);
      return row;
    }

    test('Observation 196: its file is kept with its row, whatever its age, '
        'and has_original stays true', () async {
      final row = await newerPhoto('image/avif', 'avif');
      final path = 'photos/$propertyId/${row.id}.avif';
      expect(await sweep.run(), isEmpty);
      expect(onDisk(path).existsSync(), isTrue);
      expect((await data.stateOf(row.id))!.hasOriginal, isTrue);
      expect((await data.stateOf(row.id))!.uploadState, 'queued');
    });

    test('Observation 196: a known type stored under another extension is '
        'kept too', () async {
      final row = (await data.photos.addAll([
        prepared(propertyId, displaySizeBytes: null),
      ], entryId: entryId)).single;
      final path = 'photos/$propertyId/${row.id}.jpeg';
      put(path, bytes: 3000);
      expect(await sweep.run(), isEmpty);
      expect(onDisk(path).existsSync(), isTrue);
      expect((await data.stateOf(row.id))!.hasOriginal, isTrue);
    });

    test('Observation 196: deleted more than 30 days ago, its file goes like '
        'any photo\'s, and the row stays', () async {
      final row = await newerPhoto('image/avif', 'avif');
      await deleteAt(row, now.subtract(const Duration(days: 31)));
      expect(await sweep.run(), ['photos/$propertyId/${row.id}.avif']);
      expect((await data.stateOf(row.id))!.hasOriginal, isFalse);
    });

    test('Observation 196: a file whose stem names no row is still swept '
        'after a day', () async {
      final stray = 'photos/$propertyId/${newId()}.avif';
      put(stray, modified: now.subtract(const Duration(days: 2)));
      expect(await sweep.run(), [stray]);
    });

    test('Observation 196: pathStem and photoOriginalStem', () {
      expect(pathStem('photos/p/r.avif'), 'photos/p/r');
      expect(pathStem('photos/p/display/r.jpg'), 'photos/p/display/r');
      expect(pathStem('photos/p/r'), isNull);
      expect(pathStem('photos/p.d/r'), isNull);
      expect(
        photoOriginalStem(propertyId, entryId),
        'photos/$propertyId/$entryId',
      );
      expect(photoOriginalStem('../x', entryId), isNull);
    });
  });
}
