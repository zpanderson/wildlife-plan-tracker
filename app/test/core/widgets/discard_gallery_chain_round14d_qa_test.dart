// QA round 14d, S03-33 AC1: the discard dialog's gallery sentence from the
// real gallery-copy states. The real PhotoIntake and AttachmentService, on
// real files, with a fake gallery saver answering `saved`, `refused` or
// `failed`, feed the entry form's FormPhotoList and FormDocumentList; the
// sentence is what `_confirmLeave` builds from their two lists.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/widgets/document_list.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_list.dart';

import '../../support/photo_fakes.dart';

const _propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';
const _stay = "Photos you took are still in the phone's gallery.";
const _one =
    "1 photo you took isn't saved in the phone's gallery, so Discard "
    'deletes it.';
String _many(int n) =>
    "$n photos you took aren't saved in the phone's gallery, so Discard "
    'deletes them.';

void main() {
  late Directory root;
  late Directory pickedDir;
  late PickedFolder picked;
  late FakeGallerySaver gallery;
  late PhotoIntake intake;
  late AttachmentService attachments;
  late FormPhotoList photos;
  late FormDocumentList documents;
  var seed = 1;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('qa14d_store');
    pickedDir = await Directory.systemTemp.createTemp('qa14d_picked');
    picked = PickedFolder(pickedDir);
    gallery = FakeGallerySaver();
    final store = LocalFileStore(() async => root);
    DateTime clock() => DateTime.utc(2026, 3, 14, 20, 42, 7);
    intake = PhotoIntake(
      store: store,
      exif: FakeExifReader(),
      sizes: FakeImageSizeReader(PixelSize(4032, 3024)),
      displayCopies: FakeDisplayCopyMaker(),
      gallery: gallery,
      location: FakePhotoLocation(),
      clock: clock,
    );
    attachments = AttachmentService(
      store: store,
      gallery: gallery,
      clock: clock,
    );
    photos = FormPhotoList(
      propertyId: _propertyId,
      discardFiles: intake.discard,
    );
    documents = FormDocumentList(discardFiles: attachments.discard);
  });
  tearDown(() async {
    photos.dispose();
    documents.dispose();
    await root.delete(recursive: true);
    await pickedDir.delete(recursive: true);
  });

  /// The sentence as `_confirmLeave` builds it.
  String sentence() => discardGalleryText([
    ...photos.newCameraGalleryCopies,
    ...documents.newCameraGalleryCopies,
  ]);

  Future<void> takePhoto(GallerySaveResult answer) async {
    gallery.result = answer;
    final result = await intake.prepare(
      [picked.photo('IMG_${seed++}.jpg', jpegBytes(seed: seed))],
      PhotoIntakeTarget(
        kind: PhotoTarget.entry,
        propertyId: _propertyId,
        existing: photos.existing,
      ),
      origin: PhotoOrigin.camera,
    );
    expect(result.photos, hasLength(1));
    // Changed on 2026-12-05 by S04-35 AC3: `FormPhotoList.addPrepared` is
    // gone (no caller in lib/); the photo is added as the app adds it.
    photos.preparing(1, Future.value(result.photos));
    await photos.idle;
  }

  Future<void> pickPhoto() async {
    final result = await intake.prepare(
      [picked.photo('IMG_${seed++}.jpg', jpegBytes(seed: seed))],
      PhotoIntakeTarget(
        kind: PhotoTarget.entry,
        propertyId: _propertyId,
        existing: photos.existing,
      ),
      origin: PhotoOrigin.gallery,
    );
    expect(result.photos, hasLength(1));
    // Changed on 2026-12-05 by S04-35 AC3: `FormPhotoList.addPrepared` is
    // gone (no caller in lib/); the photo is added as the app adds it.
    photos.preparing(1, Future.value(result.photos));
    await photos.idle;
  }

  Future<void> receiptPhoto(
    PhotoOrigin origin, [
    GallerySaveResult answer = GallerySaveResult.saved,
  ]) async {
    gallery.result = answer;
    final outcome = await attachments.attachPhoto(
      picked.photo('r${seed++}.jpg', jpegBytes(seed: seed)),
      origin: origin,
      propertyId: _propertyId,
      existing: documents.count,
      target: AttachmentTarget.entry,
      kind: DocumentKind.receipt,
    );
    expect(outcome.documents, hasLength(1), reason: '${outcome.message}');
    documents.add(outcome.documents);
  }

  Future<void> attachPdf() async {
    final bytes = '%PDF-1.7 invoice ${seed++}'.codeUnits;
    final outcome = await attachments.attachFiles(
      [
        PickedFile(
          name: 'Invoice $seed.pdf',
          sizeBytes: bytes.length,
          openRead: () => Stream.value(bytes),
        ),
      ],
      propertyId: _propertyId,
      existing: documents.count,
      target: AttachmentTarget.entry,
      kind: DocumentKind.receipt,
    );
    expect(outcome.documents, hasLength(1), reason: '${outcome.message}');
    documents.add(outcome.documents);
  }

  group('QA S03-33 AC1: the real gallery-copy states', () {
    test('QA S03-33 AC1: a camera photo saved: the old sentence', () async {
      await takePhoto(GallerySaveResult.saved);
      expect(photos.newCameraGalleryCopies, [GalleryCopyState.saved]);
      expect(sentence(), _stay);
    });

    test('QA S03-33 AC1: a camera photo refused (storage access off): the '
        'sentence for 1', () async {
      await takePhoto(GallerySaveResult.refused);
      expect(photos.newCameraGalleryCopies, [GalleryCopyState.failed]);
      expect(sentence(), _one);
    });

    test('QA S03-33 AC1: a camera photo failed (phone full): the sentence '
        'for 1', () async {
      await takePhoto(GallerySaveResult.failed);
      expect(sentence(), _one);
    });

    test('QA S03-33 AC1: a camera receipt refused, failed or saved, with '
        'the real attachment service', () async {
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.refused);
      expect(sentence(), _one);
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.failed);
      expect(sentence(), _many(2));
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.saved);
      expect(documents.newCameraGalleryCopies, [
        GalleryCopyState.failed,
        GalleryCopyState.failed,
        GalleryCopyState.saved,
      ]);
      expect(sentence(), _many(2));
    });

    test('QA S03-33 AC1: gallery-picked photos, a gallery-picked receipt '
        'photo and a PDF never count, alone or beside camera items', () async {
      await pickPhoto();
      await pickPhoto();
      await receiptPhoto(PhotoOrigin.gallery);
      await attachPdf();
      expect(gallery.saves, isEmpty, reason: 'no gallery copy is made');
      expect(photos.newCameraGalleryCopies, isEmpty);
      expect(documents.newCameraGalleryCopies, isEmpty);
      expect(sentence(), '');
      await takePhoto(GallerySaveResult.saved);
      expect(sentence(), _stay);
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.failed);
      expect(sentence(), _one);
    });

    test('QA S03-33 AC1: mixed: 2 camera photos (saved, refused) and 3 '
        'camera receipts (failed, saved, refused) count 3 not saved, in one '
        'count', () async {
      await takePhoto(GallerySaveResult.saved);
      await takePhoto(GallerySaveResult.refused);
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.failed);
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.saved);
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.refused);
      expect(sentence(), _many(3));
    });

    test('QA S03-33 AC1: exactly the singular for 1 and the plural from 2 '
        'up, every item not saved', () async {
      await takePhoto(GallerySaveResult.failed);
      expect(sentence(), _one);
      for (var n = 2; n <= 4; n++) {
        await takePhoto(GallerySaveResult.refused);
        expect(sentence(), _many(n));
      }
    });

    test('QA S03-33 AC1: a camera photo or receipt removed from the form no '
        'longer counts', () async {
      await takePhoto(GallerySaveResult.saved);
      await takePhoto(GallerySaveResult.failed);
      await receiptPhoto(PhotoOrigin.camera, GallerySaveResult.failed);
      expect(sentence(), _many(2));
      final failedPhoto = photos.newPhotos.last;
      await photos.delete(failedPhoto.id);
      expect(sentence(), _one);
      await documents.remove(documents.newDocuments.single.id);
      expect(sentence(), _stay);
    });

    test('QA S03-33 AC1: a camera photo being prepared counts as not saved '
        'until its copy is known; a gallery one being prepared never '
        'counts', () async {
      final camera = Completer<List<PreparedPhoto>>();
      final fromGallery = Completer<List<PreparedPhoto>>();
      photos.preparing(1, fromGallery.future);
      expect(sentence(), '', reason: 'a gallery placeholder');
      photos.preparing(1, camera.future, origin: PhotoOrigin.camera);
      expect(photos.newCameraGalleryCopies, [null]);
      expect(sentence(), _one);
      gallery.result = GallerySaveResult.saved;
      final result = await intake.prepare(
        [picked.photo('cam.jpg', jpegBytes(seed: 90))],
        const PhotoIntakeTarget(
          kind: PhotoTarget.entry,
          propertyId: _propertyId,
        ),
        origin: PhotoOrigin.camera,
      );
      camera.complete(result.photos);
      fromGallery.complete(const []);
      await photos.idle;
      expect(photos.newCameraGalleryCopies, [GalleryCopyState.saved]);
      expect(sentence(), _stay);
    });

    test('QA S03-33 AC1: a camera photo that fails to prepare leaves no '
        'count behind', () async {
      final camera = Completer<List<PreparedPhoto>>();
      photos.preparing(1, camera.future, origin: PhotoOrigin.camera);
      expect(sentence(), _one);
      camera.complete(const []);
      await photos.idle;
      expect(sentence(), '');
    });

    test('QA S03-33 AC1: the saved photos on an edited entry never count, '
        'only the new ones', () async {
      // FormPhotoList(saved: ...) holds an entry's saved photos; only
      // newPhotos and camera placeholders feed the sentence.
      await takePhoto(GallerySaveResult.failed);
      final saved = photos.items.single;
      final edit = FormPhotoList(
        propertyId: _propertyId,
        saved: [saved],
        discardFiles: intake.discard,
      );
      addTearDown(edit.dispose);
      expect(edit.newCameraGalleryCopies, isEmpty);
      expect(discardGalleryText(edit.newCameraGalleryCopies), '');
    });
  });
}
