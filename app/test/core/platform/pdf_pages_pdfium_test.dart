// S06-15 with PDFium (core/platform/pdf_pages.dart's PdfiumPdfPages): AC5
// first, whether PDFium loads under `flutter test`; then AC1, a rendered
// report's empty pages swapped for an attached PDF's own, read back with
// PDFium, and AC2, a damaged file and one that needs a password (written by
// `test/support/pdf_password.dart`, since `pdf` writes no encryption); AC9,
// the built file's properties. S14-6: a PDF's text. S06-24 AC1: an insert told to stop at any of
// its checks leaves no file.
//
// PDFium is the library pdfium_dart's build hook fetches for the host
// (`flutter test` builds it with the tests). The adapter is given a cache
// folder, since `path_provider` has no implementation under `flutter test`.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx_engine/pdfrx_engine.dart' as engine;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/page_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';

import '../../support/forms/form_fonts.dart';
import '../../support/pdf_bytes.dart';
import '../../support/pdf_password.dart';
import '../../support/report_copy_fakes.dart';
import '../../support/report_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  final cache = Directory.systemTemp.createTempSync('pdfium_cache');
  final pages = PdfiumPdfPages(cacheFolder: () async => cache);

  setUp(() => dir = Directory.systemTemp.createTempSync('pdfium_test'));
  tearDown(() => dir.deleteSync(recursive: true));
  tearDownAll(() => cache.deleteSync(recursive: true));

  /// A PDF of [count] pages, page k saying "Attached page k", on A5 paper
  /// (the report's pages are Letter), with a [title], [author] and
  /// [producer] of its own when given (S06-15 AC9).
  Future<String> attachedPdf(
    String name,
    int count, {
    String? title,
    String? author,
    String? producer,
  }) async {
    final document = pw.Document(
      title: title,
      author: author,
      producer: producer,
    );
    for (var k = 1; k <= count; k++) {
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5,
          build: (_) => pw.Text('Attached page $k'),
        ),
      );
    }
    final file = File('${dir.path}/$name.pdf')
      ..writeAsBytesSync(await document.save());
    return file.path;
  }

  /// A year with one work entry and its receipt, a PDF on the phone (d1).
  YearReport receiptReport() {
    final brush = planPractice('brush', Activity.habitatControl);
    return reportOf(
      practices: [brush],
      entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
      documents: [
        ReportDocument(
          id: 'd1',
          entryId: 'e1',
          kind: DocumentKind.receipt,
          fileName: 'receipt.pdf',
          addedOn: DateTime.utc(2026, 3, 5),
          isOnPhone: true,
        ),
      ],
    );
  }

  test('S06-15 AC5: PDFium loads under flutter test and counts a PDF\'s '
      'pages', () async {
    expect(
      await pages.count(await attachedPdf('two', 2)),
      const PdfPagesCounted(2),
    );
  });

  group('S14-6: a PDF\'s text', () {
    test('comes with each letter\'s place from the page\'s top left, as many '
        'pages as asked for', () async {
      final document = pw.Document();
      for (final word in ['Hill', 'Creek', 'Tank']) {
        document.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.letter,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Padding(
              padding: const pw.EdgeInsets.only(left: 72, top: 100),
              child: pw.Text(
                '$word 7',
                style: const pw.TextStyle(fontSize: 20),
              ),
            ),
          ),
        );
      }
      final file = File('${dir.path}/words.pdf')
        ..writeAsBytesSync(await document.save());
      final read = await pages.read(file.path, maxPages: 2);
      final [first, second] = (read as PdfTextPages).pages;
      String text(PageText page) =>
          page.letters.map((letter) => letter.text).join().trim();
      expect([text(first), text(second)], ['Hill 7', 'Creek 7']);
      expect((first.width, first.height), (612, 792));
      expect(first.isPicture, isFalse);
      final h = first.letters.first.place;
      expect(h.left, inInclusiveRange(72, 75));
      expect(h.top, inInclusiveRange(100, 110));
      expect(h.height, inInclusiveRange(12, 16));
      expect(first.letters[1].place.left, greaterThan(h.right));
    });

    test('says when a picture covers the page, or most of its words '
        '(D14-3)', () async {
      Future<bool> isPicture(double share, {double wordsAt = 0}) async {
        final document = pw.Document();
        document.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.letter,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Stack(
              children: [
                pw.Positioned(
                  left: 0,
                  top: 0,
                  child: pw.Image(
                    pw.RawImage(
                      bytes: Uint8List(4 * 4 * 4),
                      width: 4,
                      height: 4,
                    ),
                    width: 612,
                    height: 792 * share,
                    fit: pw.BoxFit.fill,
                  ),
                ),
                pw.Positioned(
                  left: 0,
                  top: wordsAt,
                  child: pw.Text('What a scanner read'),
                ),
              ],
            ),
          ),
        );
        final file = File('${dir.path}/picture.pdf')
          ..writeAsBytesSync(await document.save());
        final read = await pages.read(file.path, maxPages: 1);
        return (read as PdfTextPages).pages.single.isPicture;
      }

      expect(await isPicture(1), isTrue);
      expect(await isPicture(0.4), isTrue);
      // A letterhead or a map, with the words under it.
      expect(await isPicture(0.4, wordsAt: 400), isFalse);
    });

    test('isn\'t read from a damaged file, or one that needs a '
        'password', () async {
      final text = File('${dir.path}/text.pdf')..writeAsStringSync('Not a PDF');
      final locked = File('${dir.path}/locked.pdf')
        ..writeAsBytesSync(passwordPdf());
      for (final (path, reason) in [
        (text.path, PdfNotReadReason.damaged),
        ('${dir.path}/none.pdf', PdfNotReadReason.damaged),
        (locked.path, PdfNotReadReason.password),
      ]) {
        final read = await pages.read(path, maxPages: 1);
        expect((read as PdfTextNotRead).reason, reason, reason: path);
      }
    });
  });

  test('S06-15 AC2: a damaged file, or one that isn\'t a PDF, is damaged; '
      'the build goes on', () async {
    final whole = File(await attachedPdf('whole', 1)).readAsBytesSync();
    final cut = File('${dir.path}/cut.pdf')
      ..writeAsBytesSync(whole.sublist(0, whole.length ~/ 3));
    final text = File('${dir.path}/text.pdf')..writeAsStringSync('Not a PDF');
    for (final file in [cut, text]) {
      expect(
        await pages.count(file.path),
        const PdfPagesNotRead(PdfNotReadReason.damaged),
        reason: file.path,
      );
    }
  });

  test('S06-15 AC2: a PDF that needs a password is password, and its pages '
      'are never put in; the build goes on', () async {
    final locked = File('${dir.path}/locked.pdf')
      ..writeAsBytesSync(passwordPdf());
    expect(
      await pages.count(locked.path),
      const PdfPagesNotRead(PdfNotReadReason.password),
    );
    // Counted once by mistake as one page, it is still not put in, and no
    // file is left.
    final source = '${dir.path}/rendered.pdf';
    final rendered = await const PdfReportRenderer().render(
      reportRenderJob(
        receiptReport(),
        bundledFormFonts(),
        attachedPdfs: {'d1': 1},
      ),
      source,
    );
    final target = '${dir.path}/with-pages.pdf';
    expect(
      await pages.insert(
        source: source,
        target: target,
        inserts: [PdfPagesInsert(locked.path, rendered.attached.single)],
      ),
      isFalse,
    );
    expect(File(target).existsSync(), isFalse);
    expect(File('$target.part').existsSync(), isFalse);
    // The reader still works after it (the build goes on).
    expect(
      await pages.count(await attachedPdf('after', 2)),
      const PdfPagesCounted(2),
    );
  });

  test('S06-15 AC1: the attached PDF\'s pages, unchanged, take the empty '
      'pages\' place; the report\'s other pages, its bookmarks and its '
      'properties stay', () async {
    final report = receiptReport();
    final source = '${dir.path}/rendered.pdf';
    final rendered = await const PdfReportRenderer().render(
      reportRenderJob(report, bundledFormFonts(), attachedPdfs: {'d1': 3}),
      source,
    );
    final place = rendered.attached.single;
    final attached = await attachedPdf('receipt', 3);
    final target = '${dir.path}/with-pages.pdf';
    expect(
      await pages.insert(
        source: source,
        target: target,
        inserts: [PdfPagesInsert(attached, place)],
      ),
      isTrue,
    );

    final before = await engine.PdfDocument.openFile(source);
    final after = await engine.PdfDocument.openFile(target);
    final own = await engine.PdfDocument.openFile(attached);
    addTearDown(before.dispose);
    addTearDown(after.dispose);
    addTearDown(own.dispose);
    expect(after.pages, hasLength(rendered.pageCount));
    expect(place.firstPage, greaterThan(1));
    for (var i = 0; i < rendered.pageCount; i++) {
      final page = after.pages[i];
      final text = await page.loadSearchText(ensureLoaded: true);
      final k = i + 1 - place.firstPage + 1;
      if (k >= 1 && k <= place.pageCount) {
        final was = own.pages[k - 1];
        expect(text?.trim(), 'Attached page $k', reason: 'page ${i + 1}');
        expect(
          text,
          await was.loadSearchText(ensureLoaded: true),
          reason: 'page ${i + 1}',
        );
        expect(
          (page.width, page.height),
          (was.width, was.height),
          reason: 'page ${i + 1} keeps its own size',
        );
        expect(page.width, closeTo(PdfPageFormat.a5.width, 0.01));
      } else {
        final was = before.pages[i];
        expect(
          text,
          await was.loadSearchText(ensureLoaded: true),
          reason: 'page ${i + 1}',
        );
        expect((page.width, page.height), (was.width, was.height));
      }
    }
    // Every bookmark keeps its title and the page it opens.
    List<String> marks(List<engine.PdfOutlineNode> nodes) => [
      for (final node in nodes) ...[
        '${node.title} -> ${node.dest?.pageNumber}',
        ...marks(node.children),
      ],
    ];
    final bookmarks = marks(await before.loadOutline());
    expect(bookmarks, isNotEmpty);
    expect(marks(await after.loadOutline()), bookmarks);
    // The properties (S06-11 AC6) are the rendered file's, but for the
    // producer (the next test).
    final wrote = PdfBytes(File(source).readAsBytesSync());
    final kept = PdfBytes(File(target).readAsBytesSync());
    for (final key in ['Title', 'Creator', 'Subject']) {
      expect(kept.strings(key), wrote.strings(key), reason: key);
      expect(kept.strings(key), isNotEmpty, reason: key);
    }
    expect(File('$target.part').existsSync(), isFalse);
  });

  test(
    'S06-15 AC9 (observation 22): with attached pages put in, the producer '
    'is "PDFium" and the other properties are the rendered file\'s',
    () async {
      // Design 6.8 (round 4; observation 22 closed "No change"): when
      // attached pages go in, PDFium writes the whole file again and its
      // page import names itself as the producer. PDFium has a call that
      // reads a property and none that writes one, and that stands: the
      // title, creator, subject and creation date are the rendered
      // file's, and the creator still names the app. Nothing of an
      // attached PDF's own properties comes in. "PDFium" is PDFium's text,
      // not the app's, so a change in it shows here, on the commit that
      // changes `pdfrx`'s version.
      const ownTitle = 'Attached title Quail Feeder Invoice';
      const ownAuthor = 'Attached author Jo Vendor';
      const ownProducer = 'Attached producer Scan-o-matic';
      final source = '${dir.path}/rendered.pdf';
      final rendered = await const PdfReportRenderer().render(
        reportRenderJob(
          receiptReport(),
          bundledFormFonts(),
          attachedPdfs: {'d1': 1},
        ),
        source,
      );
      final attached = await attachedPdf(
        'receipt',
        1,
        title: ownTitle,
        author: ownAuthor,
        producer: ownProducer,
      );
      // The attached file does hold its own three.
      final own = PdfBytes(File(attached).readAsBytesSync());
      expect(own.strings('Title').join(), contains(ownTitle));
      expect(own.strings('Author').join(), contains(ownAuthor));
      expect(own.strings('Producer').join(), contains(ownProducer));
      final target = '${dir.path}/with-pages.pdf';
      expect(
        await pages.insert(
          source: source,
          target: target,
          inserts: [PdfPagesInsert(attached, rendered.attached.single)],
        ),
        isTrue,
      );
      final wrote = PdfBytes(File(source).readAsBytesSync());
      final kept = PdfBytes(File(target).readAsBytesSync());
      // The properties are the information dictionary's (an outline item
      // has a /Title too). The title, creator, subject and creation date
      // are the rendered file's, read from the bytes; the first three
      // still UTF-16 text strings (after FE FF), as S06-11 AC6's tests
      // read them.
      final wroteInfo = wrote.info;
      final keptInfo = kept.info;
      for (final key in ['Title', 'Creator', 'Subject', 'CreationDate']) {
        expect(wroteInfo[key], isNotNull, reason: key);
        expect(keptInfo[key], wroteInfo[key], reason: key);
      }
      expect(keptInfo['CreationDate'], startsWith('D:'));
      expect(keptInfo['Creator'], startsWith('Wildlife Plan Tracker'));
      for (final key in ['Title', 'Creator', 'Subject']) {
        expect(
          RegExp('/$key\\s*<\\s*[Ff][Ee]\\s*[Ff][Ff]').hasMatch(kept.infoText),
          isTrue,
          reason: key,
        );
      }

      // The producer: the rendered file's is the app's, the built file's
      // PDFium's.
      expect(wroteInfo['Producer'], startsWith('Wildlife Plan Tracker'));
      expect(keptInfo['Producer'], 'PDFium');
      expect(wrote.strings('Producer'), hasLength(1));
      expect(kept.strings('Producer'), ['PDFium']);

      // No property holds the attached PDF's own title, author or
      // producer, and the file has no author: its properties are the
      // rendered file's five keys.
      expect(keptInfo.keys.toSet(), wroteInfo.keys.toSet());
      expect(keptInfo.keys.toSet(), {
        'Title',
        'Creator',
        'Producer',
        'Subject',
        'CreationDate',
      });
      for (final text in [ownTitle, ownAuthor, ownProducer]) {
        for (final MapEntry(:key, :value) in keptInfo.entries) {
          expect(value.contains(text), isFalse, reason: '$text in $key');
        }
        for (final key in ['Title', 'Author', 'Producer']) {
          expect(
            kept.strings(key).any((value) => value.contains(text)),
            isFalse,
            reason: '$text in any /$key',
          );
        }
      }
      expect(kept.hasKey('Author'), isFalse);
      expect(File('$target.part').existsSync(), isFalse);
    },
  );

  group('S06-24 AC1: an insert that is told to stop leaves no file', () {
    /// A rendered report with places for two attached PDFs (3 and 2
    /// pages), and the inserts that fill them.
    Future<(String, List<PdfPagesInsert>)> twoPdfs() async {
      final brush = planPractice('brush', Activity.habitatControl);
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        documents: [
          for (final id in ['d1', 'd2'])
            ReportDocument(
              id: id,
              entryId: 'e1',
              kind: DocumentKind.receipt,
              fileName: '$id.pdf',
              addedOn: DateTime.utc(2026, 3, 5),
              isOnPhone: true,
            ),
        ],
      );
      final source = '${dir.path}/rendered.pdf';
      final rendered = await const PdfReportRenderer().render(
        reportRenderJob(
          report,
          bundledFormFonts(),
          attachedPdfs: {'d1': 3, 'd2': 2},
        ),
        source,
      );
      final places = rendered.attached;
      expect([for (final p in places) p.documentId], ['d1', 'd2']);
      return (
        source,
        [
          PdfPagesInsert(await attachedPdf('d1', 3), places[0]),
          PdfPagesInsert(await attachedPdf('d2', 2), places[1]),
        ],
      );
    }

    test('S06-24 AC1: "stopped" turning true at its first read, then its '
        'second, and so on to the last read a whole insert makes (one run '
        'each): each run gives false, reads no more, and leaves neither the '
        'target nor its .part', () async {
      final (source, inserts) = await twoPdfs();
      final target = '${dir.path}/with-pages.pdf';

      // A whole insert, never stopped: how many reads it makes.
      var reads = 0;
      expect(
        await pages.insert(
          source: source,
          target: target,
          inserts: inserts,
          stopped: () {
            reads++;
            return false;
          },
        ),
        isTrue,
      );
      final whole = reads;
      final size = File(target).lengthSync();
      File(target).deleteSync();
      // After the rendered file and each of the two PDFs is opened, once
      // per chunk written (64 KiB each), and last before the rename.
      final chunks = (size + 65535) ~/ 65536;
      expect(chunks, greaterThan(1), reason: 'a save of several chunks');
      expect(whole, 3 + chunks + 1);

      for (var stopAt = 1; stopAt <= whole; stopAt++) {
        var read = 0;
        expect(
          await pages.insert(
            source: source,
            target: target,
            inserts: inserts,
            stopped: () => ++read >= stopAt,
          ),
          isFalse,
          reason: 'stopped at read $stopAt of $whole',
        );
        expect(read, stopAt, reason: 'no read after the stop at $stopAt');
        expect(File(target).existsSync(), isFalse, reason: 'read $stopAt');
        expect(
          File('$target.part').existsSync(),
          isFalse,
          reason: 'read $stopAt',
        );
      }
      // Nothing else is left in the folder: the rendered file and the
      // attached PDFs only.
      expect(
        [for (final f in dir.listSync()) f.uri.pathSegments.last]..sort(),
        ['d1.pdf', 'd2.pdf', 'rendered.pdf'],
      );
    });

    test(
      'S06-24 AC1: with no "stopped", or one that is always false, the '
      'insert is as S06-15 built it: the same pages, text and size',
      () async {
        final (source, inserts) = await twoPdfs();
        final without = '${dir.path}/without.pdf';
        final never = '${dir.path}/never.pdf';
        expect(
          await pages.insert(source: source, target: without, inserts: inserts),
          isTrue,
        );
        expect(
          await pages.insert(
            source: source,
            target: never,
            inserts: inserts,
            stopped: () => false,
          ),
          isTrue,
        );
        final a = await engine.PdfDocument.openFile(without);
        final b = await engine.PdfDocument.openFile(never);
        addTearDown(a.dispose);
        addTearDown(b.dispose);
        expect(a.pages, hasLength(b.pages.length));
        for (var i = 0; i < a.pages.length; i++) {
          expect(
            await b.pages[i].loadSearchText(ensureLoaded: true),
            await a.pages[i].loadSearchText(ensureLoaded: true),
            reason: 'page ${i + 1}',
          );
        }
        expect(File(never).lengthSync(), File(without).lengthSync());
        expect(File('$without.part').existsSync(), isFalse);
        expect(File('$never.part').existsSync(), isFalse);
      },
    );
  });

  // QA Sprint 6 round 8 (2026-12-11): the adapter with PDFium on the cases
  // the criteria imply: several PDFs in one build, each with pages of its
  // own size; a PDF with only an owner password (it opens without one, so
  // it isn't "needs a password"); a filled form field; and the failures
  // that must leave no file.
  group('QA S06-15 (round 8): PDFium on several PDFs and the edge cases', () {
    /// A PDF named [name] whose page k says [texts]`[k]`, on [format].
    Future<String> pdfOf(
      String name,
      List<String> texts, {
      PdfPageFormat format = PdfPageFormat.a5,
    }) async {
      final document = pw.Document();
      for (final text in texts) {
        document.addPage(
          pw.Page(pageFormat: format, build: (_) => pw.Text(text)),
        );
      }
      final file = File('${dir.path}/$name.pdf')
        ..writeAsBytesSync(await document.save());
      return file.path;
    }

    /// A report whose documents are PDFs d1 to d[count] on this phone.
    YearReport pdfsReport(int count) {
      final brush = planPractice('brush', Activity.habitatControl);
      return reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        documents: [
          for (var k = 1; k <= count; k++)
            ReportDocument(
              id: 'd$k',
              entryId: 'e1',
              kind: DocumentKind.receipt,
              fileName: 'receipt $k.pdf',
              addedOn: DateTime.utc(2026, 3, k),
              isOnPhone: true,
            ),
        ],
      );
    }

    test(
      'QA S06-15 AC1, AC2 (round 8): four PDFs in one build (2 A5 pages, '
      '3 landscape A4 pages, one with only an owner password, one with a '
      'filled form field) each fill their own place, in the list\'s '
      'order, with their own text and size; the report\'s pages stay',
      () async {
        final ownerOnly = File('${dir.path}/owner-only.pdf')
          ..writeAsBytesSync(passwordPdf(userPassword: ''));
        final form = pw.Document()
          ..addPage(
            pw.Page(
              build: (_) => pw.Column(
                children: [
                  pw.Text('Form page'),
                  pw.SizedBox(
                    width: 200,
                    height: 20,
                    child: pw.TextField(name: 'owner', value: 'Filled value'),
                  ),
                ],
              ),
            ),
          );
        final formPath = '${dir.path}/form.pdf';
        File(formPath).writeAsBytesSync(await form.save());
        final files = [
          await pdfOf('a', ['A one', 'A two']),
          await pdfOf('b', [
            'B one',
            'B two',
            'B three',
          ], format: PdfPageFormat.a4.landscape),
          ownerOnly.path,
          formPath,
        ];
        final counts = [2, 3, 1, 1];
        for (final (k, path) in files.indexed) {
          expect(
            await pages.count(path),
            PdfPagesCounted(counts[k]),
            reason: path,
          );
        }
        final source = '${dir.path}/rendered.pdf';
        final rendered = await const PdfReportRenderer().render(
          reportRenderJob(
            pdfsReport(4),
            bundledFormFonts(),
            attachedPdfs: {for (final (k, n) in counts.indexed) 'd${k + 1}': n},
          ),
          source,
        );
        final places = rendered.attached;
        expect(
          [for (final p in places) p.documentId],
          ['d1', 'd2', 'd3', 'd4'],
        );
        expect([for (final p in places) p.pageCount], counts);
        // Back to back, the last on the file's last page.
        for (var k = 1; k < places.length; k++) {
          expect(
            places[k].firstPage,
            places[k - 1].firstPage + places[k - 1].pageCount,
          );
        }
        expect(
          places.last.firstPage + places.last.pageCount - 1,
          rendered.pageCount,
        );
        final target = '${dir.path}/with-pages.pdf';
        expect(
          await pages.insert(
            source: source,
            target: target,
            inserts: [
              for (final (k, place) in places.indexed)
                PdfPagesInsert(files[k], place),
            ],
          ),
          isTrue,
        );
        final before = await engine.PdfDocument.openFile(source);
        final after = await engine.PdfDocument.openFile(target);
        addTearDown(before.dispose);
        addTearDown(after.dispose);
        expect(after.pages, hasLength(rendered.pageCount));
        final expected = <int, (String, double, double)>{};
        for (final (k, place) in places.indexed) {
          final own = await engine.PdfDocument.openFile(files[k]);
          addTearDown(own.dispose);
          for (var i = 0; i < place.pageCount; i++) {
            final page = own.pages[i];
            expected[place.firstPage + i] = (
              (await page.loadSearchText(ensureLoaded: true))?.trim() ?? '',
              page.width,
              page.height,
            );
          }
        }
        expect(expected[places[2].firstPage]!.$1, passwordPdfText);
        // PDFium's page text leaves out a field's value (it is the field's
        // appearance, not page text); QA read it back with pdftotext.
        expect(expected[places[3].firstPage]!.$1, 'Form page');
        for (var n = 1; n <= rendered.pageCount; n++) {
          final page = after.pages[n - 1];
          final text = (await page.loadSearchText(ensureLoaded: true))?.trim();
          if (expected[n] case (final want, final w, final h)) {
            expect(text, want, reason: 'page $n');
            expect((page.width, page.height), (w, h), reason: 'page $n');
          } else {
            final was = before.pages[n - 1];
            expect(
              text,
              (await was.loadSearchText(ensureLoaded: true))?.trim(),
              reason: 'page $n',
            );
            expect((page.width, page.height), (was.width, was.height));
          }
        }
        expect(File('$target.part').existsSync(), isFalse);
      },
    );

    test('QA S06-15 AC1, AC2 (round 8): an attached PDF whose pages aren\'t '
        'its place\'s count, a place past the file\'s end, a missing or '
        'damaged attached file, and a missing rendered file each give false '
        'and leave no file; the reader goes on after them', () async {
      final source = '${dir.path}/rendered.pdf';
      final rendered = await const PdfReportRenderer().render(
        reportRenderJob(
          pdfsReport(1),
          bundledFormFonts(),
          attachedPdfs: {'d1': 2},
        ),
        source,
      );
      final place = rendered.attached.single;
      final two = await pdfOf('two', ['One', 'Two']);
      final three = await pdfOf('three', ['One', 'Two', 'Three']);
      final cut = File('${dir.path}/cut.pdf')
        ..writeAsBytesSync(File(two).readAsBytesSync().sublist(0, 200));
      final target = '${dir.path}/with-pages.pdf';
      final cases = <String, (String, List<PdfPagesInsert>)>{
        'three pages for two': (source, [PdfPagesInsert(three, place)]),
        'a place past the end': (
          source,
          [
            PdfPagesInsert(
              two,
              AttachedPagesPlace(
                documentId: 'd1',
                firstPage: rendered.pageCount,
                pageCount: 2,
              ),
            ),
          ],
        ),
        'a place before page 1': (
          source,
          [
            PdfPagesInsert(
              two,
              const AttachedPagesPlace(
                documentId: 'd1',
                firstPage: 0,
                pageCount: 2,
              ),
            ),
          ],
        ),
        'a missing attached file': (
          source,
          [PdfPagesInsert('${dir.path}/gone.pdf', place)],
        ),
        'a damaged attached file': (source, [PdfPagesInsert(cut.path, place)]),
        'a missing rendered file': (
          '${dir.path}/never-rendered.pdf',
          [PdfPagesInsert(two, place)],
        ),
      };
      for (final MapEntry(key: why, value: (from, inserts)) in cases.entries) {
        expect(
          await pages.insert(source: from, target: target, inserts: inserts),
          isFalse,
          reason: why,
        );
        expect(File(target).existsSync(), isFalse, reason: why);
        expect(File('$target.part').existsSync(), isFalse, reason: why);
      }
      expect(
        await pages.insert(
          source: source,
          target: target,
          inserts: [PdfPagesInsert(two, place)],
        ),
        isTrue,
      );
    });

    test('QA S06-15 AC2 (round 8): an empty file, a PDF header alone, a '
        'missing file and a folder are damaged, never a count', () async {
      final empty = File('${dir.path}/empty.pdf')..writeAsBytesSync([]);
      final header = File('${dir.path}/header.pdf')
        ..writeAsStringSync('%PDF-1.7\n');
      final folder = Directory('${dir.path}/folder.pdf')..createSync();
      for (final path in [
        empty.path,
        header.path,
        '${dir.path}/gone.pdf',
        folder.path,
      ]) {
        expect(
          await pages.count(path),
          const PdfPagesNotRead(PdfNotReadReason.damaged),
          reason: path,
        );
      }
    });
  });
}
