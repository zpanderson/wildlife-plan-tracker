// QA round 4, S02-10 and S02-11 at the data layer: the limits as the
// corrected S02-11 AC6 example states them, sizes the picker gets wrong,
// Replace at the limits, moves at the edges, Replace across kinds, and
// untrusted file names.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/document_store.dart';
import 'package:wildlife_plan_tracker/core/data/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_document.dart';

import '../../support/test_app.dart' show FakeDocumentStore, pickedFile;
import 'data_test_helpers.dart';

const _tooMany =
    'A plan can have up to 100 attached files, counting documents and page '
    'photos together.';
const _tooBig =
    "These files would take the plan's attachments past 300 MB. Remove some "
    'files or attach smaller ones.';

/// A store whose copies measure [measured] bytes for the named files,
/// whatever the picker said (a picker that under-reports a size).
class MeasuringStore extends FakeDocumentStore {
  MeasuringStore(this.measured);

  final Map<String, int> measured;

  @override
  Future<StoredFile> save({
    required PickedFile file,
    required String propertyId,
    required String documentId,
    required String extension,
  }) async {
    final stored = await super.save(
      file: file,
      propertyId: propertyId,
      documentId: documentId,
      extension: extension,
    );
    final size = measured[file.name];
    if (size == null) return stored;
    files[stored.localPath] = size;
    return StoredFile(localPath: stored.localPath, sizeBytes: size);
  }
}

Matcher _refusedWith(String message) => throwsA(
  isA<AttachmentLimitExceeded>().having((e) => e.message, 'message', message),
);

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

  Future<void> useStore(FakeDocumentStore s) async {
    store = s;
    service = serviceWith(s);
  }

  setUp(() async {
    data = TestData();
    await useStore(FakeDocumentStore());
    property = await data.property();
    draft = (await service.openDraft(property.id))!;
  });
  tearDown(() => data.close());

  Future<List<String>> names() async => [
    for (final d in await data.planDocuments.documentsFor(draft.id)) d.fileName,
  ];

  Future<List<int>> positions() async => [
    for (final l in await data.planDocuments.linksFor(draft.id)) l.position,
  ];

  /// A PDF and [photos] page photos, attached as two picks.
  Future<void> pdfAndPhotos(int photos) async {
    await service.attachFiles(draft.id, [pickedFile('Plan.pdf', size: 1000)]);
    await service.attachFiles(draft.id, [
      for (var i = 1; i <= photos; i++) pickedFile('IMG_$i.jpg', size: 1000),
    ]);
  }

  group(
    'QA S02-11 AC6 (corrected example): documents and photos count together',
    () {
      test('QA S02-11 AC6: with a PDF and 98 photos attached, a pick of 1 photo is accepted (100 files, positions 1 to 100)', () async {
        await pdfAndPhotos(98);
        expect(await positions(), hasLength(99));
        await service.attachFiles(draft.id, [pickedFile('IMG_99.jpg')]);
        expect(await positions(), [for (var i = 1; i <= 100; i++) i]);
        expect((await names()).first, 'Plan.pdf');
        expect((await names()).last, 'IMG_99.jpg');
        expect(store.files, hasLength(100));
      });

      test('QA S02-11 AC6: with a PDF and 98 photos attached, a pick of 2 gives the 100-files message and attaches and copies neither', () async {
        await pdfAndPhotos(98);
        final before = Map.of(store.files);
        await expectLater(
          service.attachFiles(draft.id, [
            pickedFile('IMG_99.jpg'),
            pickedFile('IMG_100.jpg'),
          ]),
          _refusedWith(_tooMany),
        );
        expect(await positions(), hasLength(99));
        expect(store.files, before);
        expect(store.deleted, isEmpty, reason: 'nothing was copied');
        expect(await data.rawCount('documents'), 99);
        // A document counts like a photo: a PDF and an amendment are also
        // refused.
        await expectLater(
          service.attachFiles(draft.id, [
            pickedFile('Amendment.docx'),
            pickedFile('Errata.txt'),
          ]),
          _refusedWith(_tooMany),
        );
        expect(await positions(), hasLength(99));
      });
    },
  );

  group('QA S02-10 AC5: sizes the picker gets wrong', () {
    test('QA S02-10 AC5: a picker that under-reports passes the first check, but copies measuring past 300 MB are refused and every copy of the pick deleted; exactly 300,000,000 measured is accepted', () async {
      await useStore(
        MeasuringStore({
          for (var i = 1; i <= 6; i++) 'Part $i.pdf': 50000000,
          'Extra.jpg': 1,
        }),
      );
      await service.attachFiles(draft.id, [
        for (var i = 1; i <= 5; i++) pickedFile('Part $i.pdf', size: 10),
      ]);
      expect(await data.rawCount('documents'), 5);
      // The picker says 10 bytes each; the copies measure 50 MB each.
      await expectLater(
        service.attachFiles(draft.id, [
          pickedFile('Part 6.pdf', size: 10),
          pickedFile('Extra.jpg', size: 10),
        ]),
        _refusedWith(_tooBig),
      );
      expect(await names(), [for (var i = 1; i <= 5; i++) 'Part $i.pdf']);
      expect(store.files, hasLength(5));
      expect(store.deleted, hasLength(2));

      await service.attachFiles(draft.id, [pickedFile('Part 6.pdf', size: 10)]);
      final sizes = [
        for (final d in await data.planDocuments.documentsFor(draft.id))
          d.sizeBytes!,
      ];
      expect(sizes.fold<int>(0, (a, b) => a + b), 300000000);
      // The stored size is the measured one, not the picker's.
      expect(sizes, everyElement(50000000));
    });

    test('QA S02-10 AC5: a negative or missing size from the picker passes the first check; the measured copy decides', () async {
      await useStore(MeasuringStore({'Big.pdf': 50000001}));
      expect(
        checkAttachmentLimits(
          attachedSizes: const [],
          pickedSizes: const [(name: 'Big.pdf', bytes: -1)],
        ),
        isNull,
      );
      await expectLater(
        service.attachFiles(draft.id, [
          PickedFile(
            name: 'Big.pdf',
            sizeBytes: -1,
            openRead: () => Stream.value(const [1]),
          ),
        ]),
        // The copy measures 50,000,001 bytes, so the check of the copies
        // refuses it as over 50 MB.
        _refusedWith("Big.pdf is larger than 50 MB, so it can't be attached."),
      );
      expect(await data.rawCount('documents'), 0);
      expect(store.files, isEmpty);
    });
  });

  group('QA S02-10 AC5 AC6: Replace at the limits', () {
    test('QA S02-10 AC5: with exactly 300,000,000 bytes attached, a Replace one byte larger is refused and keeps the old file in its place; the same size is accepted', () async {
      await service.attachFiles(draft.id, [
        for (var i = 1; i <= 5; i++) pickedFile('Part $i.pdf', size: 50000000),
        pickedFile('Part 6.pdf', size: 49999999),
        pickedFile('Note.txt', size: 1),
      ]);
      final note = (await data.planDocuments.documentsFor(draft.id))[6];
      await expectLater(
        service.replaceFile(
          draft.id,
          note.id,
          pickedFile('Note 2.txt', size: 2),
        ),
        _refusedWith(_tooBig),
      );
      expect((await names())[6], 'Note.txt');
      expect(await positions(), [1, 2, 3, 4, 5, 6, 7]);

      final replacement = await service.replaceFile(
        draft.id,
        note.id,
        pickedFile('Note 2.txt', size: 1),
      );
      expect((await names())[6], 'Note 2.txt');
      expect(replacement.sizeBytes, 1);
      expect(store.files.containsKey(note.localPath), isFalse);
    });

    test('QA S02-10 AC5: a Replace over 50 MB is refused with the file\'s name, even at 100 files', () async {
      await service.attachFiles(draft.id, [
        for (var i = 1; i <= 100; i++) pickedFile('IMG_$i.jpg', size: 1000),
      ]);
      final first = (await data.planDocuments.documentsFor(draft.id)).first;
      await expectLater(
        service.replaceFile(
          draft.id,
          first.id,
          pickedFile('Huge.tiff', size: 50000001),
        ),
        _refusedWith(
          "Huge.tiff is larger than 50 MB, so it can't be attached.",
        ),
      );
      expect((await names()).first, 'IMG_1.jpg');
      expect(await positions(), hasLength(100));
    });
  });

  group('QA S02-10 AC6 and S02-11 AC3: places in the list', () {
    test('QA S02-10 AC6: Replace keeps the first and the last row\'s place, and a photo can replace a document and a document a photo, each stored as its own kind', () async {
      await service.attachFiles(draft.id, [
        pickedFile('Plan.pdf'),
        pickedFile('IMG_1.jpg'),
        pickedFile('IMG_2.png'),
      ]);
      var files = await data.planDocuments.documentsFor(draft.id);
      await service.replaceFile(
        draft.id,
        files.first.id,
        pickedFile('Scan 1.TIFF'),
      );
      files = await data.planDocuments.documentsFor(draft.id);
      await service.replaceFile(
        draft.id,
        files.last.id,
        pickedFile('Amendment.odt'),
      );
      files = await data.planDocuments.documentsFor(draft.id);
      expect(
        [for (final d in files) d.fileName],
        ['Scan 1.TIFF', 'IMG_1.jpg', 'Amendment.odt'],
      );
      expect(
        [for (final d in files) d.mimeType],
        ['image/tiff', 'image/jpeg', 'application/vnd.oasis.opendocument.text'],
      );
      expect(await positions(), [1, 2, 3]);
      expect(await data.rawCount('documents', 'deleted_at IS NULL'), 3);
      expect(store.files, hasLength(3));
    });

    test('QA S02-11 AC3: first to last and back, a move to its own place, and positions 0 and n+1 (refused with a RangeError, nothing changed)', () async {
      await service.attachFiles(draft.id, [
        pickedFile('Plan.pdf'),
        pickedFile('IMG_1.HEIC'),
        pickedFile('IMG_2.jpg'),
        pickedFile('Amendment.docx'),
      ]);
      final files = await data.planDocuments.documentsFor(draft.id);
      await service.moveFile(draft.id, files.first.id, 4);
      expect(await names(), [
        'IMG_1.HEIC',
        'IMG_2.jpg',
        'Amendment.docx',
        'Plan.pdf',
      ]);
      await service.moveFile(draft.id, files.first.id, 1);
      expect(await names(), [
        'Plan.pdf',
        'IMG_1.HEIC',
        'IMG_2.jpg',
        'Amendment.docx',
      ]);
      await service.moveFile(draft.id, files[2].id, 3);
      expect(await positions(), [1, 2, 3, 4]);
      for (final position in [0, 5, -1]) {
        await expectLater(
          service.moveFile(draft.id, files[1].id, position),
          throwsA(isA<RangeError>()),
          reason: '$position',
        );
        expect(await positions(), [1, 2, 3, 4]);
        expect((await names())[1], 'IMG_1.HEIC');
      }
      await expectLater(
        service.moveFile(draft.id, 'not-attached', 1),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('QA S02-10: picked file names are untrusted', () {
    test('QA S02-10: folders, control and bidi characters are dropped from the stored name, and the copy\'s path is only the document id and the extension', () async {
      final cases = {
        '../../../data/data/other.app/Plan.PDF': 'Plan.PDF',
        r'C:\Users\me\Documents\Plan 2024.docx': 'Plan 2024.docx',
        '/storage/emulated/0/DCIM/Camera/IMG_0001.HEIC': 'IMG_0001.HEIC',
        'Plan\u202Efdp.txt': 'Planfdp.txt',
        '\u2066Scan\u2069 3.tif\u200E': 'Scan 3.tif',
        'Plan\u0000\u0007\n\t.rtf': 'Plan.rtf',
        'Plan\u0085\u009b.odt': 'Plan.odt',
        '  Amendment.doc  ': 'Amendment.doc',
      };
      final added = await service.attachFiles(draft.id, [
        for (final name in cases.keys) pickedFile(name),
      ]);
      expect([for (final d in added) d.fileName], cases.values.toList());
      for (final d in added) {
        final extension = planDocumentExtension(d.fileName)!;
        expect(
          d.localPath,
          'documents/${property.id}/${d.id}.$extension',
          reason: d.fileName,
        );
        expect(d.localPath, isNot(contains('..')));
        expect(d.localPath, isNot(contains(r'\')));
      }
      expect(store.files.keys, [for (final d in added) d.localPath]);
    });

    test('QA S02-10 AC4: a name that is empty or has no known type once cleaned is refused by its cleaned name, and the whole pick is refused', () async {
      for (final (name, shown) in [
        ('\u202E\u200F ', 'Unnamed file'),
        ('Plan.pdf/', 'Unnamed file'),
        ('Downloads/..', '..'),
        ('Plan.pdf.', 'Plan.pdf.'),
        ('Plan.pdf\u2215exe', 'Plan.pdf\u2215exe'),
        ('Plan．pdf', 'Plan．pdf'),
      ]) {
        await expectLater(
          service.attachFiles(draft.id, [
            pickedFile('Plan.pdf'),
            pickedFile(name),
          ]),
          throwsA(
            isA<UnsupportedPlanDocument>().having(
              (e) => e.message,
              'message',
              "$shown can't be attached. Choose PDF, Word (DOC or DOCX), "
                  'OpenDocument (ODT), RTF or text (TXT) files, or photos '
                  'of the pages (JPG, PNG, HEIC or TIFF).',
            ),
          ),
          reason: name,
        );
      }
      expect(await data.rawCount('documents'), 0);
      expect(store.files, isEmpty);
    });

    test('QA S02-10: names over 255 characters are kept as 255, with their extension; 255 exactly and emoji names are counted as the user sees them', () async {
      final exact = '${'A' * 251}.pdf';
      final long = '${'B' * 400}.jpeg';
      final emoji = '${'🦌' * 300}.docx';
      final added = await service.attachFiles(draft.id, [
        pickedFile(exact),
        pickedFile(long),
        pickedFile(emoji),
      ]);
      expect(added[0].fileName, exact);
      expect(added[1].fileName, '${'B' * 249}….jpeg');
      expect(added[1].fileName.length, 255);
      expect(added[1].mimeType, 'image/jpeg');
      expect(added[2].fileName, '${'🦌' * 249}….docx');
      expect(
        added[2].mimeType,
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      );
      expect(planFileName(emoji), added[2].fileName);
    });
  });

  test('QA S02-10 AC8 and S02-11 AC10: discarding a draft with 100 documents and photos deletes every link, row and copy', () async {
    await pdfAndPhotos(99);
    expect(store.files, hasLength(100));
    await service.discardDraft(draft.id);
    expect(await data.rawCount('plan_documents', 'deleted_at IS NULL'), 0);
    expect(await data.rawCount('documents', 'deleted_at IS NULL'), 0);
    expect(store.files, isEmpty);
    expect(store.deleted, hasLength(100));
  });
}
