// QA round 32 (v0.4.0): D04-19's `keptAfterDiscard()` on the entry form's
// photo and document lists, beyond the developer's
// form_lists_kept_after_discard_test.dart: a saved photo's or document's
// pending removal and report setting survive a discard and a keep, the
// photo limit counts only what is on the form again, and a second discard
// and keep take off only what the second discard deleted.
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

PhotoItem _saved(String id) => PhotoItem(
  id: id,
  propertyId: _propertyId,
  origin: PhotoOrigin.gallery,
  mimeType: 'image/jpeg',
);

DocumentItem _savedDocument(String id) => DocumentItem(
  id: id,
  propertyId: _propertyId,
  kind: DocumentKind.receipt,
  fileName: '$id.pdf',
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

void main() {
  group('QA round 32: the entry form\'s lists kept after a discard', () {
    test('QA D04-19: a saved photo removed on the form stays removed, and '
        'another\'s report setting stays, through discardNew and '
        'keptAfterDiscard; only the new photo leaves', () async {
      final discarded = <PreparedPhoto>[];
      final photos = FormPhotoList(
        propertyId: _propertyId,
        saved: [_saved('a'), _saved('b')],
        discardFiles: (photos) async => discarded.addAll(photos),
      );
      addTearDown(photos.dispose);
      await photos.delete('b');
      await photos.setIncludeInReport('a', false);
      final fresh = preparedPhoto(_propertyId, name: 'new.jpg');
      photos.preparing(1, Future.value([fresh]));
      await photos.idle;
      await photos.setCaption(fresh.id, 'Feeder');

      await photos.discardNew();
      photos.keptAfterDiscard();
      expect(discarded, [fresh]);
      expect([for (final item in photos.items) item.id], ['a']);
      final changes = photos.changes;
      expect(changes.added, isEmpty);
      expect(changes.deleted, {'b'});
      expect(changes.includeInReport, {'a': false});
      expect(changes.captions, isEmpty);
      expect(photos.preparingCount, 0);
    });

    test('QA D04-19: a second discard and keep take off only what the '
        'second discard deleted; a photo still being prepared through both '
        'is added when ready', () async {
      final discarded = <PreparedPhoto>[];
      final photos = FormPhotoList(
        propertyId: _propertyId,
        discardFiles: (photos) async => discarded.addAll(photos),
      );
      addTearDown(photos.dispose);
      final one = preparedPhoto(_propertyId, name: 'one.jpg');
      photos.preparing(1, Future.value([one]));
      await photos.idle;
      final held = Completer<List<PreparedPhoto>>();
      photos.preparing(1, held.future);

      await photos.discardNew();
      photos.keptAfterDiscard();
      final two = preparedPhoto(_propertyId, name: 'two.jpg');
      photos.preparing(1, Future.value([two]));
      await Future<void>.delayed(Duration.zero);
      expect(photos.newPhotos, [two]);

      await photos.discardNew();
      photos.keptAfterDiscard();
      expect(discarded, [one, two]);
      expect(photos.newPhotos, isEmpty);
      expect(photos.preparingCount, 1);

      final afterBoth = preparedPhoto(_propertyId, name: 'late.jpg');
      held.complete([afterBoth]);
      await photos.idle;
      expect(photos.newPhotos, [afterBoth]);
      expect(discarded, [one, two]);
    });

    test('QA D04-19: a saved document removed on the form stays removed, '
        'and the documents count (for the limit) is what is on the form '
        'again', () async {
      final discarded = <PreparedDocument>[];
      final documents = FormDocumentList(
        saved: [_savedDocument('s1'), _savedDocument('s2')],
        discardFiles: (documents) async => discarded.addAll(documents),
      );
      addTearDown(documents.dispose);
      await documents.remove('s2');
      final receipt = _receipt('till slip.pdf');
      documents.add([receipt]);
      expect(documents.count, 2);

      await documents.discardNew();
      documents.keptAfterDiscard();
      expect(discarded, [receipt]);
      expect([for (final item in documents.items) item.id], ['s1']);
      expect(documents.count, 1);
      final changes = documents.changes;
      expect(changes.added, isEmpty);
      expect(changes.removed, {'s2'});
      expect(changes.kinds, isEmpty);
    });
  });
}
