// S02-10 and S02-11 at the data layer: PlanImportService attaching,
// replacing, moving and removing a plan version's documents and page
// photos, the limits, and the transactions (S02-11 AC11).
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/document_store.dart';
import 'package:wildlife_plan_tracker/core/data/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';

import '../../support/test_app.dart'
    show AttachDocument, FakeDocumentStore, pickedFile;
import 'data_test_helpers.dart';

const _tooMany =
    'A plan can have up to 100 attached files, counting documents and page '
    'photos together.';
const _tooBig =
    "These files would take the plan's attachments past 300 MB. Remove some "
    'files or attach smaller ones.';

/// A picked file that gives no size, whose bytes are [chunks] times
/// [chunk].
PickedFile unsized(String name, {required int chunks, Uint8List? chunk}) {
  final bytes = chunk ?? Uint8List(1000000);
  return PickedFile(
    name: name,
    openRead: () => Stream.fromIterable(List.filled(chunks, bytes)),
  );
}

/// A store whose copies of the files named in [failOn] fail.
class FailingStore extends FakeDocumentStore {
  FailingStore(this.failOn);

  final Set<String> failOn;

  @override
  Future<StoredFile> save({
    required PickedFile file,
    required String propertyId,
    required String documentId,
    required String extension,
  }) {
    if (failOn.contains(file.name)) {
      return Future.error(const FileSystemException('disk full'));
    }
    return super.save(
      file: file,
      propertyId: propertyId,
      documentId: documentId,
      extension: extension,
    );
  }
}

void main() {
  late TestData data;
  late FakeDocumentStore store;
  late PlanImportService service;
  late Property property;
  late PlanVersion draft;

  PlanImportService serviceWith(DocumentStore store) => PlanImportService(
    db: data.db,
    plans: data.plans,
    properties: data.properties,
    documents: data.documents,
    planDocuments: data.planDocuments,
    store: store,
  );

  setUp(() async {
    data = TestData();
    store = FakeDocumentStore();
    service = serviceWith(store);
    property = await data.property();
    draft = (await service.openDraft(property.id))!;
  });
  tearDown(() => data.close());

  Future<List<String>> names([String? versionId]) async => [
    for (final d in await data.planDocuments.documentsFor(
      versionId ?? draft.id,
    ))
      d.fileName,
  ];

  Future<List<int>> positions([String? versionId]) async => [
    for (final l in await data.planDocuments.linksFor(versionId ?? draft.id))
      l.position,
  ];

  /// Every row of [table] as raw SQL sees it, to compare before and after a
  /// call that fails.
  Future<List<Map<String, Object?>>> raw(String table) async => [
    for (final row
        in await data.db.customSelect('SELECT * FROM $table ORDER BY id').get())
      Map.of(row.data),
  ];

  Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
    'documents': await raw('documents'),
    'plan_documents': await raw('plan_documents'),
  };

  /// Makes a write on plan_documents matching [when] fail.
  Future<void> failLinkWrites(String event, String when) =>
      data.db.customStatement(
        'CREATE TRIGGER fail_links BEFORE $event ON plan_documents '
        "WHEN $when BEGIN SELECT RAISE(ABORT, 'refused'); END",
      );

  /// A saved version of the same property that also links [documentIds],
  /// as an "Edit plan" draft's original will (S02-12).
  Future<PlanVersion> savedVersionLinking(List<String> documentIds) async {
    final other = await data.property('Other Ranch');
    final saved = await data.activePlan(other.id);
    await data.db.customStatement(
      'UPDATE plan_versions SET property_id = ? WHERE id = ?',
      [property.id, saved.id],
    );
    await data.planDocuments.link(saved.id, documentIds);
    return saved;
  }

  /// The PDF and three page photos of S02-11 AC2.
  Future<List<Document>> attachAc2Files() async {
    await service.attachFiles(draft.id, [
      pickedFile('Plan 2024.PDF', size: 2400000),
    ]);
    await service.attachFiles(draft.id, [
      pickedFile('IMG_0001.HEIC', size: 2100000),
      pickedFile('IMG_0002.jpg'),
      pickedFile('Scan 3.TIFF'),
    ]);
    return data.planDocuments.documentsFor(draft.id);
  }

  group('attaching a pick', () {
    test('S02-10 AC3: four documents in one pick are copied to <documentId>.<extension in lowercase>, each with its planSource row and MIME type, in the picker\'s order', () async {
      final added = await service.attachFiles(draft.id, [
        pickedFile('Plan.DOC'),
        pickedFile('Plan.odt'),
        pickedFile('Plan.rtf'),
        pickedFile('Plan.TXT'),
      ]);

      expect(
        [for (final d in added) d.fileName],
        ['Plan.DOC', 'Plan.odt', 'Plan.rtf', 'Plan.TXT'],
      );
      expect(
        [for (final d in added) d.mimeType],
        [
          'application/msword',
          'application/vnd.oasis.opendocument.text',
          'application/rtf',
          'text/plain',
        ],
      );
      expect(
        [for (final d in added) d.localPath.split('/').last],
        [
          '${added[0].id}.doc',
          '${added[1].id}.odt',
          '${added[2].id}.rtf',
          '${added[3].id}.txt',
        ],
      );
      for (final d in added) {
        expect(d.kind, DocumentKind.planSource);
        expect(d.propertyId, property.id);
        expect(d.localPath, startsWith('documents/${property.id}/'));
        expect(d.sizeBytes, 2400000);
      }
      expect(store.files.keys, [for (final d in added) d.localPath]);
      expect(await names(), ['Plan.DOC', 'Plan.odt', 'Plan.rtf', 'Plan.TXT']);
      expect(await positions(), [1, 2, 3, 4]);
    });

    test('S02-11 AC2: photos picked after a PDF are linked at positions 2 to 4 with their MIME types and sizes', () async {
      final files = await attachAc2Files();

      expect(
        [for (final d in files) d.fileName],
        ['Plan 2024.PDF', 'IMG_0001.HEIC', 'IMG_0002.jpg', 'Scan 3.TIFF'],
      );
      expect(await positions(), [1, 2, 3, 4]);
      expect(
        [for (final d in files) d.mimeType],
        ['application/pdf', 'image/heic', 'image/jpeg', 'image/tiff'],
      );
      expect(
        [for (final d in files) d.sizeBytes],
        [2400000, 2100000, 2400000, 2400000],
      );
      expect(
        [for (final d in files) d.localPath],
        [
          for (final (d, ext) in [
            (files[0], 'pdf'),
            (files[1], 'heic'),
            (files[2], 'jpg'),
            (files[3], 'tiff'),
          ])
            'documents/${property.id}/${d.id}.$ext',
        ],
      );
      expect(files.every((d) => d.kind == DocumentKind.planSource), isTrue);
    });

    test(
      'S02-11 AC5: a later pick goes after the last file, whatever its kind',
      () async {
        await attachAc2Files();
        await service.attachFiles(draft.id, [pickedFile('Amendment.docx')]);
        expect((await names()).last, 'Amendment.docx');
        expect(await positions(), [1, 2, 3, 4, 5]);
      },
    );

    test('S02-11 AC7: one pick can mix documents and photos, each attached as its kind', () async {
      final added = await service.attachFiles(draft.id, [
        pickedFile('Photo.PNG'),
        pickedFile('Plan.pdf'),
        pickedFile('Scan.heif'),
      ]);
      expect(
        [for (final d in added) d.mimeType],
        ['image/png', 'application/pdf', 'image/heif'],
      );
    });

    test('S02-10 AC4: a file S02-10 AC1 doesn\'t know rejects the whole pick, naming the first such file, before anything is copied', () async {
      await expectLater(
        service.attachFiles(draft.id, [
          pickedFile('Plan.pdf'),
          pickedFile('Plan.pages'),
          pickedFile('Plan.zip'),
        ]),
        throwsA(
          isA<UnsupportedPlanDocument>()
              .having((e) => e.fileName, 'fileName', 'Plan.pages')
              .having(
                (e) => e.message,
                'message',
                startsWith("Plan.pages can't be attached."),
              ),
        ),
      );
      expect(store.files, isEmpty);
      expect(store.deleted, isEmpty);
      expect(await data.rawCount('documents'), 0);
      expect(await data.rawCount('plan_documents'), 0);
    });

    test('an empty pick changes nothing', () async {
      expect(await service.attachFiles(draft.id, const []), isEmpty);
      expect(await data.rawCount('documents'), 0);
    });

    test('a picked name is kept without its folders or control characters, and never used as a path', () async {
      final added = await service.attachDocument(
        draft.id,
        pickedFile('../../shared_prefs/Plan\u202E.pdf'),
      );
      expect(added.fileName, 'Plan.pdf');
      expect(added.localPath, 'documents/${property.id}/${added.id}.pdf');
    });

    test(
      'a saved plan\'s files can\'t be changed through the import',
      () async {
        final saved = await data.activePlan((await data.property('B')).id);
        await expectLater(
          service.attachFiles(saved.id, [pickedFile('Plan.pdf')]),
          throwsStateError,
        );
        expect(store.files, isEmpty);
      },
    );
  });

  group('S02-10 AC5 and S02-11 AC6: limits', () {
    test('S02-10 AC5: a file over 50 MB is refused before anything is copied, and 50,000,000 bytes is accepted', () async {
      await expectLater(
        service.attachFiles(draft.id, [
          pickedFile('Small.pdf', size: 10),
          pickedFile('Plan.pdf', size: 50000001),
        ]),
        throwsA(
          isA<AttachmentLimitExceeded>().having(
            (e) => e.message,
            'message',
            "Plan.pdf is larger than 50 MB, so it can't be attached.",
          ),
        ),
      );
      expect(store.files, isEmpty);
      expect(await data.rawCount('documents'), 0);

      await service.attachFiles(draft.id, [
        pickedFile('Plan.pdf', size: 50000000),
      ]);
      expect(await names(), ['Plan.pdf']);
    });

    test('S02-10 AC5: exactly 100 files are accepted; a pick past 100 attaches none of its files', () async {
      await service.attachFiles(draft.id, [
        for (var i = 1; i <= 99; i++) pickedFile('IMG_$i.jpg', size: 1000),
      ]);
      await expectLater(
        service.attachFiles(draft.id, [
          pickedFile('A.pdf', size: 1000),
          pickedFile('B.pdf', size: 1000),
        ]),
        throwsA(
          isA<AttachmentLimitExceeded>().having(
            (e) => e.message,
            'message',
            _tooMany,
          ),
        ),
      );
      expect(await positions(), hasLength(99));
      expect(store.files, hasLength(99));

      await service.attachFiles(draft.id, [pickedFile('A.pdf', size: 1000)]);
      expect(await positions(), List.generate(100, (i) => i + 1));
    });

    test('S02-11 AC6: a 40,000,000-byte PDF and 259,000,000 bytes of photos take a 1,000,000-byte photo, and refuse one byte more', () async {
      await service.attachFiles(draft.id, [
        pickedFile('Plan.pdf', size: 40000000),
        for (var i = 1; i <= 7; i++) pickedFile('IMG_$i.jpg', size: 37000000),
      ]);
      await expectLater(
        service.attachFiles(draft.id, [pickedFile('IMG_8.jpg', size: 1000001)]),
        throwsA(
          isA<AttachmentLimitExceeded>().having(
            (e) => e.message,
            'message',
            _tooBig,
          ),
        ),
      );
      await service.attachFiles(draft.id, [
        pickedFile('IMG_8.jpg', size: 1000000),
      ]);
      expect(await positions(), hasLength(9));
    });

    test('S02-10 AC5: with no size from the picker, each copy is checked and the pick\'s copies are deleted when a limit is passed', () async {
      await service.attachFiles(draft.id, [
        for (var i = 1; i <= 5; i++) pickedFile('Part $i.pdf', size: 50000000),
      ]);
      // 30 MB and 21 MB copies: the second takes the total past 300 MB.
      await expectLater(
        service.attachFiles(draft.id, [
          unsized('IMG_1.jpg', chunks: 30),
          unsized('IMG_2.jpg', chunks: 21),
        ]),
        throwsA(
          isA<AttachmentLimitExceeded>().having(
            (e) => e.message,
            'message',
            _tooBig,
          ),
        ),
      );
      expect(store.files, hasLength(5));
      expect(store.deleted, hasLength(2));
      expect(await data.rawCount('documents'), 5);
      expect(await positions(), [1, 2, 3, 4, 5]);

      // Without the second, the copy fits: exactly 300,000,000 bytes.
      final fits = await service.attachFiles(draft.id, [
        unsized('IMG_1.jpg', chunks: 50),
      ]);
      expect(fits.single.sizeBytes, 50000000);
    });

    test('S02-10 AC5: with no size from the picker, a copy is stopped once it passes 50 MB, and the pick\'s other copies are deleted', () async {
      await expectLater(
        service.attachFiles(draft.id, [
          pickedFile('Ok.pdf'),
          unsized('Plan.pdf', chunks: 51),
        ]),
        throwsA(
          isA<AttachmentLimitExceeded>().having(
            (e) => e.message,
            'message',
            "Plan.pdf is larger than 50 MB, so it can't be attached.",
          ),
        ),
      );
      expect(store.files, isEmpty);
      expect(store.deleted, hasLength(1));
      expect(await data.rawCount('documents'), 0);
    });

    test('S02-10 AC5: on a real store, a file larger than the picker said is stopped past 50 MB and leaves no partial copy', () async {
      final root = await Directory.systemTemp.createTemp('plan_files_limit');
      addTearDown(() => root.delete(recursive: true));
      final real = serviceWith(LocalDocumentStore(() async => root));
      await expectLater(
        real.attachFiles(draft.id, [
          PickedFile(
            name: 'Big.pdf',
            sizeBytes: 1000,
            openRead: () => Stream.fromIterable([
              ...List.filled(50, Uint8List(1000000)),
              Uint8List(1),
            ]),
          ),
        ]),
        throwsA(isA<AttachmentLimitExceeded>()),
      );
      expect(
        root.listSync(recursive: true).whereType<File>().toList(),
        isEmpty,
      );
      expect(await data.rawCount('documents'), 0);
    });

    test('S02-10 AC5: replacing a file leaves it out of the limits', () async {
      final files = await service.attachFiles(draft.id, [
        for (var i = 1; i <= 100; i++) pickedFile('IMG_$i.jpg', size: 3000000),
      ]);
      final replacement = await service.replaceFile(
        draft.id,
        files[49].id,
        pickedFile('Better.jpg', size: 3000000),
      );
      expect((await names())[49], replacement.fileName);
      expect(await positions(), hasLength(100));
    });
  });

  group('replace, move and remove', () {
    test('S02-10 AC6: Replace puts the new file in the old one\'s place and removes the old one', () async {
      final files = await attachAc2Files();
      final replacement = await service.replaceFile(
        draft.id,
        files[2].id,
        pickedFile('IMG_0002 retake.png'),
      );

      expect(await names(), [
        'Plan 2024.PDF',
        'IMG_0001.HEIC',
        'IMG_0002 retake.png',
        'Scan 3.TIFF',
      ]);
      expect(await positions(), [1, 2, 3, 4]);
      expect(replacement.mimeType, 'image/png');
      expect(await data.documents.getById(files[2].id), isNull);
      expect(store.deleted, [files[2].localPath]);
      expect(store.files.keys, contains(replacement.localPath));
    });

    test('S02-10 AC6: Replace refuses a file that isn\'t attached, and an unknown type, changing nothing', () async {
      final files = await attachAc2Files();
      final before = await snapshot();
      await expectLater(
        service.replaceFile(draft.id, 'no-such-file', pickedFile('a.pdf')),
        throwsArgumentError,
      );
      await expectLater(
        service.replaceFile(draft.id, files[0].id, pickedFile('a.pages')),
        throwsA(isA<UnsupportedPlanDocument>()),
      );
      expect(await snapshot(), before);
      expect(store.files, hasLength(4));
    });

    test(
      'S02-11 AC3: moves work across the whole list and keep positions 1 to n',
      () async {
        final files = await attachAc2Files();
        await service.moveFile(draft.id, files[1].id, 1);
        expect(await names(), [
          'IMG_0001.HEIC',
          'Plan 2024.PDF',
          'IMG_0002.jpg',
          'Scan 3.TIFF',
        ]);
        await service.moveFile(draft.id, files[0].id, 4);
        expect(await names(), [
          'IMG_0001.HEIC',
          'IMG_0002.jpg',
          'Scan 3.TIFF',
          'Plan 2024.PDF',
        ]);
        expect(await positions(), [1, 2, 3, 4]);
        await expectLater(
          service.moveFile(draft.id, files[0].id, 5),
          throwsRangeError,
        );
      },
    );

    test('S02-11 AC4: removing one of four keeps the others in order at 1 to 3, and deletes its row and copy', () async {
      final files = await attachAc2Files();
      await service.removeFile(draft.id, files[1].id);

      expect(await names(), ['Plan 2024.PDF', 'IMG_0002.jpg', 'Scan 3.TIFF']);
      expect(await positions(), [1, 2, 3]);
      expect(await data.documents.getById(files[1].id), isNull);
      expect(store.deleted, [files[1].localPath]);
    });

    test('S02-11 AC4: Remove all removes every file, documents and photos, and deletes their copies', () async {
      final files = await attachAc2Files();
      await service.removeAllFiles(draft.id);

      expect(await names(), isEmpty);
      expect(await data.rawCount('documents', 'deleted_at IS NULL'), 0);
      expect(store.files, isEmpty);
      expect(store.deleted.toSet(), {for (final d in files) d.localPath});
    });

    test('removing a file that isn\'t one of the draft\'s does nothing, even to a file no version links', () async {
      await attachAc2Files();
      final loose = await data.documents.add(
        propertyId: property.id,
        kind: DocumentKind.receipt,
        fileName: 'Receipt.pdf',
        localPath: 'documents/${property.id}/receipt.pdf',
      );
      await service.removeFile(draft.id, loose.id);
      expect(await data.documents.getById(loose.id), isNotNull);
      expect(store.deleted, isEmpty);
      expect(await positions(), [1, 2, 3, 4]);
    });

    test('S02-10 AC8 and S02-11 AC10: discarding deletes every file\'s link, row and copy, documents and photos alike', () async {
      final files = await attachAc2Files();
      await service.discardDraft(draft.id);

      expect(await data.rawCount('plan_documents', 'deleted_at IS NULL'), 0);
      expect(await data.rawCount('documents', 'deleted_at IS NULL'), 0);
      expect(store.files, isEmpty);
      expect(store.deleted.toSet(), {for (final d in files) d.localPath});
    });
  });

  group('S02-11 AC11: one transaction each', () {
    test('S02-11 AC11: a pick whose link fails stores no row and deletes its copies', () async {
      await service.attachFiles(draft.id, [pickedFile('Plan.pdf')]);
      final before = await snapshot();
      await failLinkWrites('INSERT', 'NEW.position = 3');

      await expectLater(
        service.attachFiles(draft.id, [
          pickedFile('IMG_1.jpg'),
          pickedFile('IMG_2.jpg'),
        ]),
        throwsA(isA<SqliteException>()),
      );
      expect(await snapshot(), before);
      expect(store.files, hasLength(1));
      expect(store.deleted, hasLength(2));
    });

    test('S02-11 AC11: if a copy fails, the copies made by that pick are deleted and nothing is linked', () async {
      final failing = FailingStore({'IMG_3.jpg'});
      final service = serviceWith(failing);
      await service.attachFiles(draft.id, [pickedFile('Plan.pdf')]);
      final before = await snapshot();

      await expectLater(
        service.attachFiles(draft.id, [
          pickedFile('IMG_1.jpg'),
          pickedFile('IMG_2.jpg'),
          pickedFile('IMG_3.jpg'),
          pickedFile('IMG_4.jpg'),
        ]),
        throwsA(isA<FileSystemException>()),
      );
      expect(await snapshot(), before);
      expect(failing.files, hasLength(1));
      expect(failing.deleted, hasLength(2));
    });

    test('S02-11 AC11: a replace that fails partway keeps the old file and deletes the new copy', () async {
      final files = await attachAc2Files();
      final before = await snapshot();
      // The new file's link is moved to the old one's place last.
      await failLinkWrites('UPDATE', 'NEW.position = 2 AND OLD.position = 4');

      await expectLater(
        service.replaceFile(draft.id, files[1].id, pickedFile('New.heic')),
        throwsA(isA<SqliteException>()),
      );
      expect(await snapshot(), before);
      expect(store.files.keys.toSet(), {for (final d in files) d.localPath});
      expect(store.deleted, hasLength(1));
    });

    test(
      'S02-11 AC11: a move that fails partway changes no position',
      () async {
        final files = await attachAc2Files();
        final before = await snapshot();
        await failLinkWrites('UPDATE', 'NEW.position = 4');

        await expectLater(
          service.moveFile(draft.id, files[0].id, 4),
          throwsA(isA<SqliteException>()),
        );
        expect(await snapshot(), before);
      },
    );

    test('S02-11 AC11: a remove that fails while closing the gap keeps the file, its row and its copy', () async {
      final files = await attachAc2Files();
      final before = await snapshot();
      await failLinkWrites('UPDATE', 'NEW.position = 1 AND OLD.position = 2');

      await expectLater(
        service.removeFile(draft.id, files[0].id),
        throwsA(isA<SqliteException>()),
      );
      expect(await snapshot(), before);
      expect(store.deleted, isEmpty);
    });

    test('S02-11 AC11: a Remove all that fails keeps every file', () async {
      await attachAc2Files();
      final before = await snapshot();
      await data.db.customStatement(
        'CREATE TRIGGER fail_release BEFORE UPDATE ON documents '
        'WHEN NEW.deleted_at IS NOT NULL AND OLD.file_name = '
        "'Scan 3.TIFF' BEGIN SELECT RAISE(ABORT, 'refused'); END",
      );

      await expectLater(
        service.removeAllFiles(draft.id),
        throwsA(isA<SqliteException>()),
      );
      expect(await snapshot(), before);
      expect(store.deleted, isEmpty);
    });

    test('S02-11 AC11: in an edit draft, a removed or replaced file another version links is only unlinked', () async {
      final files = await attachAc2Files();
      final saved = await savedVersionLinking([files[0].id, files[1].id]);

      await service.removeFile(draft.id, files[0].id);
      await service.replaceFile(draft.id, files[1].id, pickedFile('New.jpg'));

      expect(await names(), ['New.jpg', 'IMG_0002.jpg', 'Scan 3.TIFF']);
      expect(await names(saved.id), ['Plan 2024.PDF', 'IMG_0001.HEIC']);
      expect(await data.documents.getById(files[0].id), isNotNull);
      expect(await data.documents.getById(files[1].id), isNotNull);
      expect(store.deleted, isEmpty);

      await service.removeAllFiles(draft.id);
      expect(await names(saved.id), ['Plan 2024.PDF', 'IMG_0001.HEIC']);
      expect(
        store.files.keys,
        containsAll([files[0].localPath, files[1].localPath]),
      );
      expect(store.files, hasLength(2));
    });
  });
}
