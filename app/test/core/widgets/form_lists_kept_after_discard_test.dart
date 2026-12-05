// D04-19 (S04-35 AC13): an entry form's photo and document lists after
// `discardNew()` and then `keptAfterDiscard()`, as when a tapped reminder's
// "Discard" ran the form's discard and its navigation was then dropped (a
// form under it whose discard threw). What the discard deleted leaves the
// list; what is saved, and photos still being prepared, stay, and a photo
// ready after it is added, not deleted.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_item.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/widgets/document_list.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_list.dart';

import '../../support/photo_widget_helpers.dart' show preparedPhoto;

const _propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

const _savedPhoto = PhotoItem(
  id: 'saved-photo',
  propertyId: _propertyId,
  origin: PhotoOrigin.gallery,
  mimeType: 'image/jpeg',
  caption: 'Before',
);

const _savedDocument = DocumentItem(
  id: 'saved-document',
  propertyId: _propertyId,
  kind: DocumentKind.receipt,
  fileName: 'Feed store.pdf',
  mimeType: 'application/pdf',
);

PreparedDocument _receipt(String name) => PreparedDocument(
  id: 'new-$name',
  propertyId: _propertyId,
  kind: DocumentKind.receipt,
  fileName: name,
  mimeType: 'application/pdf',
  sizeBytes: 1200,
  contentHash: null,
);

/// A photo list with [_savedPhoto], recording what it discards.
(FormPhotoList, List<PreparedPhoto>) _photos() {
  final discarded = <PreparedPhoto>[];
  final photos = FormPhotoList(
    propertyId: _propertyId,
    saved: const [_savedPhoto],
    discardFiles: (photos) async => discarded.addAll(photos),
  );
  addTearDown(photos.dispose);
  return (photos, discarded);
}

/// Lets the list take a prepared batch (its `then` and `whenComplete`).
Future<void> _settle(FormPhotoList photos) => photos.idle;

void main() {
  group('D04-19: FormPhotoList kept after discardNew', () {
    test('D04-19: the new photos discardNew deleted leave the list, with '
        'their caption and setting; the saved photo and its pending edit '
        'stay', () async {
      final (photos, discarded) = _photos();
      final ready = preparedPhoto(_propertyId, name: 'ready.jpg');
      photos.preparing(1, Future.value([ready]));
      await _settle(photos);
      await photos.setCaption(ready.id, 'Feeder');
      await photos.setIncludeInReport(ready.id, false);
      await photos.setCaption(_savedPhoto.id, 'After');

      await photos.discardNew();
      expect(discarded, [ready]);
      var notified = 0;
      photos
        ..addListener(() => notified++)
        ..keptAfterDiscard();

      expect(notified, 1);
      expect([for (final item in photos.items) item.id], [_savedPhoto.id]);
      expect(photos.newPhotos, isEmpty);
      final changes = photos.changes;
      expect(changes.added, isEmpty);
      expect(changes.captions, {_savedPhoto.id: 'After'});
      expect(changes.includeInReport, isEmpty);
      expect(changes.deleted, isEmpty);
      expect(discarded, [ready], reason: 'deleted once, by the discard');
    });

    test('D04-19: a photo being prepared when discardNew ran, and ready '
        'after keptAfterDiscard, is added, not deleted', () async {
      final (photos, discarded) = _photos();
      final held = Completer<List<PreparedPhoto>>();
      photos.preparing(1, held.future);
      expect(photos.preparingCount, 1);

      await photos.discardNew();
      photos.keptAfterDiscard();
      expect(photos.preparingCount, 1, reason: 'its placeholder stays');

      final afterwards = preparedPhoto(_propertyId, name: 'afterwards.jpg');
      held.complete([afterwards]);
      await _settle(photos);
      expect(discarded, isEmpty);
      expect(photos.newPhotos, [afterwards]);
      expect(
        [for (final item in photos.items) item.id],
        [_savedPhoto.id, afterwards.id],
      );
      expect(photos.changes.added, [afterwards]);
    });

    test('D04-19: a photo ready between discardNew and keptAfterDiscard is '
        'deleted then and isn\'t on the list afterwards', () async {
      final (photos, discarded) = _photos();
      final held = Completer<List<PreparedPhoto>>();
      photos.preparing(1, held.future);

      await photos.discardNew();
      final meanwhile = preparedPhoto(_propertyId, name: 'meanwhile.jpg');
      held.complete([meanwhile]);
      await _settle(photos);
      expect(discarded, [meanwhile]);

      photos.keptAfterDiscard();
      expect([for (final item in photos.items) item.id], [_savedPhoto.id]);
      expect(photos.newPhotos, isEmpty);
      expect(photos.preparingCount, 0);
    });

    test('D04-19: photos added after keptAfterDiscard are new photos again, '
        'and a later discardNew deletes them', () async {
      final (photos, discarded) = _photos();
      await photos.discardNew();
      photos.keptAfterDiscard();
      final again = preparedPhoto(_propertyId, name: 'again.jpg');
      photos.preparing(1, Future.value([again]));
      await _settle(photos);
      expect(photos.newPhotos, [again]);
      expect(discarded, isEmpty);

      await photos.discardNew();
      expect(discarded, [again]);
    });

    test('D04-19: keptAfterDiscard with nothing discarded changes nothing '
        'and doesn\'t notify', () async {
      final (photos, _) = _photos();
      var notified = 0;
      photos
        ..addListener(() => notified++)
        ..keptAfterDiscard();
      expect(notified, 0);
      expect(photos.items, [_savedPhoto]);
    });
  });

  group('D04-19: FormDocumentList kept after discardNew', () {
    test('D04-19: the new documents discardNew deleted leave the list, with '
        'their kind; the saved document and its pending kind stay', () async {
      final discarded = <PreparedDocument>[];
      final documents = FormDocumentList(
        saved: const [_savedDocument],
        discardFiles: (documents) async => discarded.addAll(documents),
      );
      addTearDown(documents.dispose);
      final receipt = _receipt('till slip.pdf');
      documents
        ..add([receipt])
        ..setKind(receipt.id, DocumentKind.other)
        ..setKind(_savedDocument.id, DocumentKind.other);

      await documents.discardNew();
      expect(discarded.map((d) => d.id), [receipt.id]);
      var notified = 0;
      documents
        ..addListener(() => notified++)
        ..keptAfterDiscard();

      expect(notified, 1);
      expect(
        [for (final item in documents.items) item.id],
        [_savedDocument.id],
      );
      expect(documents.count, 1);
      final changes = documents.changes;
      expect(changes.added, isEmpty);
      expect(changes.kinds, {_savedDocument.id: DocumentKind.other});
      expect(changes.removed, isEmpty);

      // One added afterwards is new again.
      final again = _receipt('again.pdf');
      documents.add([again]);
      expect(documents.newDocuments.map((d) => d.id), [again.id]);
    });
  });
}
