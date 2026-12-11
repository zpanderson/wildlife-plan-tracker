// S06-15: the report's attached PDFs (core/data/report_attached_pdfs.dart):
// their pages counted before the build, through `PdfPages`, from a path
// built from the row's ids (AC3, D12); a PDF that is damaged, needs a
// password, is over 50 MB or can't be read for any other reason is left
// out, so listed as "Sent separately", and the others go on (AC2, AC3,
// F7); and the pages put into the rendered file in the places it left
// (AC1). The reader is S06-15's fake: no PDF is read here.
//
// S06-24 AC2: the insert is told to stop once its time limit passes, and
// a target the reader writes after the limit is deleted when it ends.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/report_attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

import '../../support/pdf_page_fakes.dart';
import '../../support/report_fixtures.dart';

const propertyId = '00000000-0000-4000-8000-000000000001';

/// A UUID ending in [n].
String uuid(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

final _pdf = Uint8List.fromList('%PDF-1.7\n'.codeUnits);

void main() {
  late Directory root;
  late Directory store;
  late FakePdfPages pages;
  late ReportAttachedPdfs attached;

  setUp(() {
    root = Directory.systemTemp.createTempSync('attached_pdfs_test');
    store = Directory('${root.path}/store')..createSync();
    pages = FakePdfPages();
    attached = ReportAttachedPdfs(
      store: LocalFileStore(() async => store),
      pages: pages,
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  final brush = planPractice('brush', Activity.habitatControl);

  /// The store's place for document [id]'s PDF.
  String placeOf(String id) =>
      '${store.path}/${FileKey(kind: FileKind.document, propertyId: propertyId, rowId: id, extension: 'pdf').relativePath}';

  /// Writes [bytes] at document [id]'s PDF's place.
  File put(String id, [Uint8List? bytes]) => File(placeOf(id))
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes ?? _pdf);

  /// A document [id] named [name], on this phone unless [onPhone] is false.
  ReportDocument documentOf(
    String id,
    String name, {
    String? mimeType,
    bool onPhone = true,
  }) => ReportDocument(
    id: id,
    entryId: 'e1',
    kind: DocumentKind.receipt,
    fileName: name,
    mimeType: mimeType,
    addedOn: DateTime.utc(2026, 3, 5),
    isOnPhone: onPhone,
  );

  YearReport reportWith(List<ReportDocument> documents) => reportOf(
    practices: [brush],
    entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
    documents: documents,
  );

  String nameOf(String id) => '$id.pdf';

  group('S06-15: counting the pages before the build', () {
    test('S06-15 AC1: each PDF on this phone is counted, in the list\'s '
        'order; a Word file, an image and a PDF not on this phone are '
        'not', () async {
      put(uuid(1));
      put(uuid(3));
      put(uuid(4));
      put(uuid(5));
      pages.counts
        ..[nameOf(uuid(1))] = const PdfPagesCounted(3)
        ..[nameOf(uuid(5))] = const PdfPagesCounted(1);
      final report = reportWith([
        documentOf(uuid(1), 'receipt.pdf'),
        documentOf(uuid(2), 'letter.docx'),
        documentOf(uuid(3), 'scan.jpg'),
        documentOf(uuid(4), 'gone.pdf', onPhone: false),
        documentOf(uuid(5), 'no name', mimeType: 'application/pdf'),
      ]);
      final found = await attached.read(report, propertyId: propertyId);
      expect(pages.counted, [placeOf(uuid(1)), placeOf(uuid(5))]);
      expect(
        {
          for (final MapEntry(:key, :value) in found.entries)
            key: (value.path, value.pageCount),
        },
        {uuid(1): (placeOf(uuid(1)), 3), uuid(5): (placeOf(uuid(5)), 1)},
      );
    });

    test('S06-15 AC2: a PDF that needs a password or is damaged is left '
        'out, so listed as "Sent separately", and the PDFs after it are '
        'still counted', () async {
      for (final n in [1, 2, 3]) {
        put(uuid(n));
      }
      pages.counts
        ..[nameOf(uuid(1))] = const PdfPagesNotRead(PdfNotReadReason.password)
        ..[nameOf(uuid(2))] = const PdfPagesNotRead(PdfNotReadReason.damaged)
        ..[nameOf(uuid(3))] = const PdfPagesCounted(2);
      final report = reportWith([
        documentOf(uuid(1), 'locked.pdf'),
        documentOf(uuid(2), 'broken.pdf'),
        documentOf(uuid(3), 'fine.pdf'),
      ]);
      final found = await attached.read(report, propertyId: propertyId);
      expect(found.keys, [uuid(3)]);
      expect(pages.counted, hasLength(3));
    });

    test('S06-15 AC3: the path is built from the property\'s and the '
        'document\'s ids (D12), never from the row: the stored file name '
        'and MIME type don\'t move it, and an id that isn\'t a UUID is never '
        'read', () async {
      put(uuid(1));
      pages.counts[nameOf(uuid(1))] = const PdfPagesCounted(1);
      final report = reportWith([
        documentOf(uuid(1), '../../../etc/passwd.pdf'),
        documentOf('../${uuid(2)}', 'receipt.pdf'),
        documentOf('not-a-uuid', 'receipt.pdf'),
      ]);
      final found = await attached.read(report, propertyId: propertyId);
      expect(pages.counted, [placeOf(uuid(1))]);
      expect(
        placeOf(uuid(1)),
        endsWith('documents/$propertyId/${uuid(1)}.pdf'),
      );
      expect(found.keys, [uuid(1)]);
      expect(
        await attached.read(report, propertyId: '../$propertyId'),
        isEmpty,
      );
    });

    test('S06-15 AC3: a file over 50 MB is listed, never opened; one of '
        '50 MB exactly is read', () async {
      expect(attachedPdfSizeLimit, 50 * 1000 * 1000);
      final big = put(uuid(1));
      final limit = put(uuid(2));
      // Sparse files: their length, without their bytes.
      big.openSync(mode: FileMode.append)
        ..truncateSync(attachedPdfSizeLimit + 1)
        ..closeSync();
      limit.openSync(mode: FileMode.append)
        ..truncateSync(attachedPdfSizeLimit)
        ..closeSync();
      pages.counts
        ..[nameOf(uuid(1))] = const PdfPagesCounted(1)
        ..[nameOf(uuid(2))] = const PdfPagesCounted(1);
      final found = await attached.read(
        reportWith([
          documentOf(uuid(1), 'big.pdf'),
          documentOf(uuid(2), 'limit.pdf'),
        ]),
        propertyId: propertyId,
      );
      expect(pages.counted, [placeOf(uuid(2))]);
      expect(found.keys, [uuid(2)]);
    });

    test('S06-15 AC3 (F7): no failure reading a file ends the build: a '
        'reader that throws, one that never answers (stopped at the read '
        'limit), a missing file, a folder or a link in the file\'s place are '
        'each left out, and the rest are counted', () async {
      final slow = ReportAttachedPdfs(
        store: LocalFileStore(() async => store),
        pages: pages,
        readLimit: const Duration(milliseconds: 50),
      );
      put(uuid(1));
      put(uuid(2));
      Directory(placeOf(uuid(4))).createSync(recursive: true);
      final target = put(uuid(9));
      Link(placeOf(uuid(5))).createSync(target.path);
      put(uuid(6));
      pages.throwsFor.add(nameOf(uuid(1)));
      pages.hangsFor.add(nameOf(uuid(2)));
      for (final n in [4, 5, 6, 9]) {
        pages.counts[nameOf(uuid(n))] = const PdfPagesCounted(2);
      }
      final found = await slow.read(
        reportWith([
          documentOf(uuid(1), 'throws.pdf'),
          documentOf(uuid(2), 'hangs.pdf'),
          documentOf(uuid(3), 'missing.pdf'),
          documentOf(uuid(4), 'folder.pdf'),
          documentOf(uuid(5), 'link.pdf'),
          documentOf(uuid(6), 'fine.pdf'),
        ]),
        propertyId: propertyId,
      );
      expect(found.keys, [uuid(6)]);
      expect(pages.counted, [
        placeOf(uuid(1)),
        placeOf(uuid(2)),
        placeOf(uuid(6)),
      ]);
    });

    test('S06-15: with no PDF reader on the phone (the app\'s until pdfrx '
        'is added), every PDF is left out and listed as "Sent '
        'separately"', () async {
      put(uuid(1));
      final none = ReportAttachedPdfs(
        store: LocalFileStore(() async => store),
        pages: const NoPdfPages(),
      );
      expect(
        await none.read(
          reportWith([documentOf(uuid(1), 'receipt.pdf')]),
          propertyId: propertyId,
        ),
        isEmpty,
      );
      expect(
        await const NoPdfPages().count(placeOf(uuid(1))),
        const PdfPagesNotRead(PdfNotReadReason.unavailable),
      );
    });
  });

  group('S06-15 AC1: putting the pages in', () {
    late File source;
    late String target;
    const place = AttachedPagesPlace(
      documentId: 'd1',
      firstPage: 14,
      pageCount: 3,
    );
    const file = AttachedPdfFile(
      documentId: 'd1',
      path: '/store/documents/p/d1.pdf',
      pageCount: 3,
    );

    setUp(() {
      source = File('${root.path}/rendered.pdf')..writeAsBytesSync(_pdf);
      target = '${root.path}/with-pages.pdf';
    });

    Future<bool> insert({
      List<AttachedPagesPlace> places = const [place],
      Map<String, AttachedPdfFile> files = const {'d1': file},
      Duration timeLimit = const Duration(seconds: 5),
    }) => attached.insert(
      source: source.path,
      target: target,
      places: places,
      files: files,
      timeLimit: timeLimit,
    );

    test('S06-15 AC1: each place gets its file, in the file\'s order, and '
        'the result is written to the target', () async {
      const second = AttachedPagesPlace(
        documentId: 'd2',
        firstPage: 17,
        pageCount: 1,
      );
      expect(
        await insert(
          places: [place, second],
          files: {
            'd2': const AttachedPdfFile(
              documentId: 'd2',
              path: '/store/documents/p/d2.pdf',
              pageCount: 1,
            ),
            'd1': file,
          },
        ),
        isTrue,
      );
      final asked = pages.inserts.single;
      expect(asked.source, source.path);
      expect(asked.target, target);
      expect(asked.inserts, [
        const PdfPagesInsert('/store/documents/p/d1.pdf', place),
        const PdfPagesInsert('/store/documents/p/d2.pdf', second),
      ]);
      expect(File(target).existsSync(), isTrue);
    });

    test('S06-24 AC2: a reader whose insert writes its target only after '
        'the time limit has passed: false at the limit; the reader is told '
        'to stop once the limit passes; once its insert ends, no '
        '<id>.pages.pdf is left', () async {
      final work = Directory('${root.path}/report-builds')..createSync();
      target = '${work.path}/report-1.pages.pdf';
      pages.writesLateAfter = const Duration(milliseconds: 300);
      final clock = Stopwatch()..start();
      expect(
        await insert(timeLimit: const Duration(milliseconds: 50)),
        isFalse,
      );
      // The answer came at the limit, not when the reader ended.
      expect(clock.elapsed, lessThan(const Duration(milliseconds: 300)));
      expect(pages.writtenLate, isEmpty);
      expect(File(target).existsSync(), isFalse);

      await pages.lastInsertEnded;
      expect(pages.writtenLate, [target]);
      // Its "stopped" read false as it began, true once the limit passed.
      expect(pages.stoppedReads, [false, true]);
      await _until(() => !File(target).existsSync());
      expect(File(target).existsSync(), isFalse);
      expect(work.listSync(), isEmpty);
    });

    test('S06-24 AC2: the build\'s "stopped" is handed on, read with the '
        'limit\'s: a reader that runs until it reads true ends when the '
        'build is stopped, and gives false and no target', () async {
      pages.runsUntilStopped = true;
      var stopped = false;
      final running = attached.insert(
        source: source.path,
        target: target,
        places: const [place],
        files: const {'d1': file},
        timeLimit: const Duration(minutes: 3),
        stopped: () => stopped,
      );
      await _until(() => pages.stoppedReads.length >= 3);
      expect(pages.stoppedReads, everyElement(isFalse));
      stopped = true;
      expect(await running, isFalse);
      expect(pages.stoppedReads.last, isTrue);
      expect(pages.stoppedReads.where((read) => read == true), hasLength(1));
      expect(File(target).existsSync(), isFalse);
    });

    test('S06-15 AC1 (F7): a place with no file, or whose page count isn\'t '
        'the file\'s, puts nothing in; a reader that fails, throws or '
        'doesn\'t finish in time gives false and leaves no target', () async {
      expect(await insert(files: const {}), isFalse);
      expect(
        await insert(
          files: const {
            'd1': AttachedPdfFile(
              documentId: 'd1',
              path: '/x.pdf',
              pageCount: 2,
            ),
          },
        ),
        isFalse,
      );
      expect(pages.inserts, isEmpty);

      pages.insertSucceeds = false;
      File(target).writeAsBytesSync(_pdf);
      expect(await insert(), isFalse);
      expect(File(target).existsSync(), isFalse);

      pages.insertSucceeds = null;
      expect(await insert(), isFalse);
      expect(File(target).existsSync(), isFalse);

      final hanging = ReportAttachedPdfs(
        store: LocalFileStore(() async => store),
        pages: _NeverInserts(),
      );
      expect(
        await hanging.insert(
          source: source.path,
          target: target,
          places: const [place],
          files: const {'d1': file},
          timeLimit: const Duration(milliseconds: 50),
        ),
        isFalse,
      );
      expect(File(target).existsSync(), isFalse);
    });
  });
}

/// Waits, a few milliseconds at a time for up to 5 seconds, until [done]
/// is true (a clean-up that runs once a reader's insert ends).
Future<void> _until(bool Function() done) async {
  for (var i = 0; i < 500 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// A reader whose insert never finishes.
final class _NeverInserts extends FakePdfPages {
  @override
  Future<bool> insert({
    required String source,
    required String target,
    required List<PdfPagesInsert> inserts,
    bool Function()? stopped,
  }) => Completer<bool>().future;
}
