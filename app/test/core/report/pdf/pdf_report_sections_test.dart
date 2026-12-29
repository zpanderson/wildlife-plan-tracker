// S06-12: the evidence sections drawn with `pdf`'s widgets after the form's
// pages (core/report/pdf/pdf_report_sections.dart), read back from the
// written file: a paragraph crosses a page and every MultiPage sets
// maxPages (AC1); the cover and index, the bookmarks, the footers, and one
// tagged exact font program for each bundled file shared by the form and
// the sections (AC2); the cover's sentences (AC3); the photos' bytes
// passing through, the PDF's size and a photo's frame without a copy
// (AC5); a document's page, an image's frame without a copy and a
// document not on the phone (AC6).
// Design 6.7; D52, D53 as amended (O70).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/about_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/exact_width_font.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';
import 'package:wildlife_plan_tracker/core/report/render_isolate.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/import_rules.dart';
import '../../../support/nest_box_report_fixtures.dart';
import '../../../support/pdf_bytes.dart';
import '../../../support/report_copy_fakes.dart';
import '../../../support/report_fixtures.dart';

final _footer = RegExp(r'Home Ranch · 2026 · Page (\d+) of (\d+)');

/// [text] with its runs of white space made single spaces.
String squeezed(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// A photo [id] of entry [entryId], at [position].
ReportPhoto photoOf(
  String id,
  String entryId,
  int position, {
  String? caption,
  bool onPhone = true,
}) => ReportPhoto(
  id: id,
  entryId: entryId,
  position: position,
  origin: PhotoOrigin.camera,
  caption: caption,
  includeInReport: true,
  addedOn: DateTime.utc(2026, 2, 3),
  isOnPhone: onPhone,
);

/// An entry like [entry], with [notes].
ReportEntry noted(ReportEntry entry, String notes) => ReportEntry(
  info: entry.info,
  loggedOn: entry.loggedOn,
  createdAt: entry.createdAt,
  updatedAt: entry.updatedAt,
  notes: notes,
);

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('pdf_sections_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  final brush = planPractice(
    'brush',
    Activity.habitatControl,
    description: 'Brush management',
    target: 60,
  );

  /// A report with work, three photos (one not on this phone), a PDF and a
  /// scanned page, and a note with a character the form never prints; and
  /// [moreDocuments] after them.
  YearReport sample({List<ReportDocument> moreDocuments = const []}) =>
      reportOf(
        practices: [brush],
        entries: [
          noted(
            workEntry(
              'e1',
              DateTime.utc(2026, 2, 3),
              practice: brush,
              amount: 12,
            ),
            'Cleared the north pasture, about Ω acres.',
          ),
          workEntry('e2', DateTime.utc(2026, 3, 3), activity: Activity.census),
        ],
        photos: [
          photoOf('p1', 'e1', 1, caption: 'North pile'),
          photoOf('p2', 'e1', 2),
          photoOf('p3', 'e1', 3, caption: 'Lost one', onPhone: false),
        ],
        documents: [
          ReportDocument(
            id: 'd1',
            entryId: 'e1',
            kind: DocumentKind.receipt,
            fileName: 'receipt.pdf',
            addedOn: DateTime.utc(2026, 3, 5),
            isOnPhone: true,
          ),
          ReportDocument(
            id: 'd2',
            entryId: 'e1',
            kind: DocumentKind.letter,
            fileName: 'scan.jpg',
            addedOn: DateTime.utc(2026, 3, 5),
            isOnPhone: true,
          ),
          ...moreDocuments,
        ],
      );

  /// A copy in [dir]: a header JPEG of [width] by [height] with [payload]
  /// bytes after its header.
  ReportImageCopy copyOf(String name, int width, int height, int payload) {
    final file = File('${dir.path}/$name.jpg')
      ..writeAsBytesSync(headerJpeg(width, height, payload: payload));
    return ReportImageCopy(
      path: file.path,
      width: width,
      height: height,
      bytes: file.lengthSync(),
    );
  }

  /// The sample's copies: 1,280 px and 320 px for the photos on the phone,
  /// and the scanned page.
  ReportImages sampleImages() => ReportImages(
    photos: {
      'p1': copyOf('p1', 1280, 960, 120000),
      'p2': copyOf('p2', 960, 1280, 110000),
    },
    thumbnails: {
      'p1': copyOf('p1t', 320, 240, 9000),
      'p2': copyOf('p2t', 240, 320, 8000),
    },
    documents: {'d2': copyOf('d2', 990, 1280, 130000)},
  );

  Future<PdfBytes> build(
    YearReport report, {
    ReportImages images = ReportImages.none,
    String name = 'report',
  }) async {
    final path = '${dir.path}/$name.pdf';
    final job = reportRenderJob(report, bundledFormFonts(), images: images);
    final rendered = await const PdfReportRenderer().render(job, path);
    final bytes = File(path).readAsBytesSync();
    expect(rendered.bytes, bytes.length);
    final pdf = PdfBytes(bytes);
    expect(rendered.pageCount, pdf.pageObjects);
    return pdf;
  }

  /// [pdf]'s page texts, each without the app's footer.
  List<String> bodies(PdfBytes pdf) => [
    for (final text in pdf.pageTexts) squeezed(text.replaceAll(_footer, '')),
  ];

  group('S06-12 AC1: the blocks on the pages', () {
    test('S06-12 AC1: a note longer than what is left of a page crosses it, '
        'and every word of every note is on the pages', () async {
      const words =
          'Mesquite and cedar cleared, 42.5 acres; '
          'Supercalifragilisticexpialidocious fences ';
      final note = (words * 50).substring(0, 2000).trim();
      final report = reportOf(
        practices: [brush],
        entries: [
          for (var i = 0; i < 12; i++)
            noted(
              workEntry('e$i', DateTime.utc(2026, 2, 1 + i), practice: brush),
              '$i $note',
            ),
        ],
      );
      final pdf = await build(report);
      final pages = bodies(pdf);
      final work = pages.indexWhere((t) => t.startsWith('Work by activity'));
      final text = pages.sublist(work).join(' ');
      for (var i = 0; i < 12; i++) {
        expect(text.contains(squeezed('$i $note')), isTrue, reason: 'e$i');
      }
      // Some note starts on one page and ends on the next.
      var crossed = 0;
      for (var i = 0; i < 12; i++) {
        final start = squeezed('$i $note').substring(0, 30);
        final page = pages.indexWhere((t) => t.contains(start));
        if (!pages[page].contains(squeezed('$i $note'))) crossed++;
      }
      expect(crossed, greaterThan(0));
    });

    test('S11-3: a block of details longer than what is left of a page '
        'crosses it, and every word of every one is on the pages', () async {
      final report = reportOf(
        practices: [brush],
        entries: [
          for (var i = 0; i < 24; i++)
            workEntry('e$i', DateTime.utc(2026, 2, 1 + i), practice: brush),
        ],
        details: {for (var i = 0; i < 24; i++) 'e$i': longAnswers(i)},
      );
      final pages = bodies(await build(report));
      final work = pages.indexWhere((t) => t.startsWith('Work by activity'));
      final text = pages.sublist(work).join(' ');
      var crossed = 0;
      for (final entry in report.exportedEntries) {
        final details = squeezed(entry.details!);
        expect(details.length, greaterThan(800));
        expect(text.contains(details), isTrue, reason: entry.id);
        final starts = details.substring(0, details.indexOf(' of the mix'));
        final page = pages.indexWhere((t) => t.contains(starts));
        if (page >= 0 && !pages[page].contains(details)) crossed++;
      }
      expect(crossed, greaterThan(0));
    });

    test('S06-12 AC1: every MultiPage in core/report/pdf/ sets maxPages', () {
      final sources = libSources('core/report/pdf');
      var multiPages = 0;
      for (final MapEntry(key: path, value: source) in sources.entries) {
        final code = withoutComments(source);
        for (final m in RegExp(r'\bMultiPage\s*\(').allMatches(code)) {
          multiPages++;
          expect(
            argumentsAt(code, m.end - 1),
            contains(RegExp(r'\bmaxPages\s*:')),
            reason: path,
          );
        }
      }
      expect(multiPages, greaterThan(0));
      expect(argumentsAt('f(a, g(b), c) + 1', 1), '(a, g(b), c)');
    });
  });

  group('S06-12 AC2: the package', () {
    test('S06-12 AC2: the form, then the cover and index, then the '
        'sections; the index gives each section\'s first page and the page '
        'to sign; the sections are bookmarks', () async {
      final pdf = await build(sample(), images: sampleImages());
      final pages = bodies(pdf);
      expect(
        pages[9],
        startsWith(
          '2026 Wildlife Management Annual Report '
          'Home Ranch',
        ),
      );
      final cover = pages[9];
      final expected = {
        'TPWD form PWD-888': 1,
        'Cover and contents': 10,
        'Summary': 11,
        'Work by activity': 12,
        'Photos': null,
        'Supporting documents': null,
      };
      for (final title in expected.keys) {
        final m = RegExp('$title (\\d+)').firstMatch(cover);
        expect(m, isNotNull, reason: title);
        final page = int.parse(m![1]!);
        if (expected[title] case final want?) expect(page, want);
        if (page > 10) {
          expect(pages[page - 1], startsWith(title), reason: title);
          expect(pages[page - 2], isNot(startsWith(title)));
        }
      }
      expect(
        cover,
        contains(
          'Contents TPWD form PWD-888 1 Cover and '
          'contents 10 Summary 11',
        ),
      );
      expect(cover, endsWith('Sign and date: page 9'));
      expect(bookmarks(pdf), [
        ('TPWD form PWD-888', 1),
        ('Cover and contents', 10),
        ('Summary', 11),
        ('Work by activity', 12),
        ('Photos', int.parse(RegExp(r'Photos (\d+)').firstMatch(cover)![1]!)),
        (
          'Supporting documents',
          int.parse(
            RegExp(r'Supporting documents (\d+)').firstMatch(cover)![1]!,
          ),
        ),
      ]);
    });

    test('S17-8: the nest boxes start a page, are in the contents and are a '
        'bookmark, with their figures, boxes and rounds', () async {
      final pdf = await build(nestBoxReport());
      final pages = bodies(pdf);
      final (_, page) = bookmarks(pdf)
          .singleWhere((mark) => mark.$1 == 'Nest boxes');
      expect(
        pages.singleWhere(
          (text) => text.startsWith('2026 Wildlife Management Annual Report'),
        ),
        contains('Nest boxes $page'),
      );
      expect(pages[page - 1], startsWith('Nest boxes Boxes 4 Boxes checked 4'));
      expect(pages[page - 1], contains('Box by box'));
      expect(pages[page - 1], contains('Bat house 1: Bats'));
    });

    test('S06-12 AC2: the form\'s pages have TPWD\'s footer only; every page '
        'from the cover on has the app\'s, "Home Ranch · 2026 · Page 12 of '
        '38"; no signature page follows the evidence', () async {
      final pdf = await build(sample(), images: sampleImages());
      final texts = [for (final t in pdf.pageTexts) squeezed(t)];
      final count = texts.length;
      expect(count, greaterThan(12));
      for (final (i, text) in texts.indexed) {
        final footers = _footer.allMatches(text).toList();
        if (i < 9) {
          expect(footers, isEmpty, reason: 'page ${i + 1}');
          expect(text, contains('PWD 888-W7000 (07/08)'));
        } else {
          expect(footers, hasLength(1), reason: 'page ${i + 1}');
          expect(footers.single[1], '${i + 1}');
          expect(footers.single[2], '$count');
          expect(text.toLowerCase(), isNot(contains('signature')));
        }
      }
      expect(texts[8], contains('Signature'));
    });

    test('S06-12 AC2: the package holds one font program for each bundled '
        'file, shared by the form\'s pages and the sections: five, never '
        'ten, each tagged and with exact widths, read from the file', () async {
      final pdf = await build(sample(), images: sampleImages());
      final fonts = pdf.fonts;
      expect(fonts, hasLength(5));
      final programs = {
        for (final m in RegExp(
          r'/FontFile2\s+(\d+)\s+0\s+R',
        ).allMatches(pdf.text))
          m[1],
      };
      expect(programs, hasLength(5));
      expect(pdf.baseFonts, hasLength(10));
      final names = {
        for (final file in FormFontFile.values)
          FontMetrics.parse(File(file.asset).readAsBytesSync()).names[6]!: file,
      };
      final tagged = RegExp(r'^([A-Z]{6})\+(.+)$');
      final metrics = bundledFormFonts();
      final tags = <String>{};
      for (final font in fonts) {
        final m = tagged.firstMatch(font.baseFont)!;
        tags.add(m[1]!);
        expect(font.descriptorFontName, font.baseFont);
        final file = names[m[2]]!;
        for (final MapEntry(key: rune, value: width) in font.widths.entries) {
          if (rune == 0) continue;
          expect(
            width,
            closeTo(metrics[file].width(String.fromCharCode(rune), 1000), 1e-5),
            reason: '${file.fileName} $rune',
          );
        }
      }
      expect(tags, hasLength(5));
      // The note's "Ω", which no form page prints, is in Liberation Sans
      // regular's one map: the sections draw with the form's font object.
      final regular = fonts.singleWhere(
        (f) => f.baseFont.endsWith('+LiberationSans'),
      );
      expect(regular.widths.keys, contains('Ω'.runes.single));
    });

    test(
      'S06-12 AC2: pdf\'s widgets get the document\'s own font objects: '
      'the document has the form\'s five ExactWidthTtfFonts and no other',
      () {
        final job = reportRenderJob(
          sample(),
          bundledFormFonts(),
          images: sampleImages(),
        );
        final drawn = drawReport(job);
        expect(drawn.sections, isNotNull);
        expect(drawn.document.fonts, hasLength(5));
        expect(drawn.document.fonts.toSet(), drawn.form.fonts.values.toSet());
        expect(drawn.document.fonts, everyElement(isA<ExactWidthTtfFont>()));
      },
    );
  });

  group('S06-12 AC3: the cover\'s sentences', () {
    test('S06-12 AC3: the cover prints RPT-11\'s three sentences, then the '
        'statement about the form, then TPWD\'s two credit lines', () async {
      final pdf = await build(sample());
      final cover = bodies(pdf)[9];
      final parts = [
        ...disclaimerParagraphs(),
        'Pages 1 to 9 are TPWD\'s form PWD 888-W7000 (07/08), filled in and '
            'printed by Wildlife Plan Tracker 0.6.0. They are not a TPWD '
            'publication.',
        'Information courtesy Texas Parks and Wildlife Department © 2008',
        'Artwork courtesy Texas Parks and Wildlife Department © 2008',
      ];
      var at = 0;
      for (final part in parts) {
        final found = cover.indexOf(squeezed(part), at);
        expect(found, greaterThanOrEqualTo(at), reason: part);
        at = found + part.length;
      }
    });
  });

  group('S06-12 AC5: the photos', () {
    test('S06-12 AC5: each copy goes in once, as its JPEG bytes (DCTDecode, '
        'byte for byte, no mask); the PDF\'s size is within 5% of the '
        'copies\' total plus the photo-free PDF', () async {
      final images = sampleImages();
      final withPhotos = await build(sample(), images: images, name: 'with');
      final free = await build(sample(), name: 'free');
      final pictures = withPhotos.images.values.where(
        (o) => o.head.contains('/DCTDecode'),
      );
      expect(pictures, hasLength(images.all.length));
      expect(
        free.images.values.where((o) => o.head.contains('/DCTDecode')),
        isEmpty,
      );
      final copies = {
        for (final copy in images.all)
          copy.path: File(copy.path).readAsBytesSync(),
      };
      for (final picture in pictures) {
        expect(picture.head, isNot(contains('/SMask')));
        expect(
          copies.values.where((bytes) => _same(bytes, picture.data!)),
          hasLength(1),
        );
      }
      final expected = free.bytes.length + images.totalBytes;
      // ignore: avoid_print
      print(
        'S06-12 AC5: ${withPhotos.bytes.length} bytes with photos; '
        '${free.bytes.length} photo-free + ${images.totalBytes} copies = '
        '$expected',
      );
      expect(
        (withPhotos.bytes.length - expected).abs(),
        lessThanOrEqualTo(expected * 0.05),
      );
    });

    test('S06-12 AC5: the appendix prints each photo with its details and '
        'caption; a photo this phone doesn\'t hold prints a box with its '
        'caption and the sentence', () async {
      final pdf = await build(sample(), images: sampleImages());
      final pages = bodies(pdf);
      final photos = pages
          .sublist(
            pages.indexWhere((t) => t.startsWith('Photos')),
            pages.indexWhere((t) => t.startsWith('Supporting documents')),
          )
          .join(' ');
      expect(photos, contains('Feb 3, 2026 · Taken in the app North pile'));
      expect(
        photos,
        contains(
          "This photo wasn't on the phone that built the report. "
          'Feb 3, 2026 · Taken in the app Lost one',
        ),
      );
    });

    test(
      'S06-12 AC5: a photo this phone holds whose copy couldn\'t be made '
      'prints its frame with "This photo couldn\'t be added to the '
      'report." in it; a thumbnail without a copy is an empty frame',
      () async {
        final pdf = await build(sample(), name: 'no-copies');
        final pages = bodies(pdf);
        final photosAt = pages.indexWhere((t) => t.startsWith('Photos'));
        final photos = pages
            .sublist(
              photosAt,
              pages.indexWhere((t) => t.startsWith('Supporting documents')),
            )
            .join(' ');
        const sentence = "This photo couldn't be added to the report.";
        expect(
          photos,
          contains('$sentence Feb 3, 2026 · Taken in the app North pile'),
        );
        expect(sentence.allMatches(photos), hasLength(2));
        // The photo not on the phone keeps its own sentence, and the
        // thumbnails of "Work by activity" say nothing.
        expect(
          photos,
          contains("This photo wasn't on the phone that built the report."),
        );
        expect(
          pages.sublist(0, photosAt).join(' '),
          isNot(contains("couldn't be added")),
        );
      },
    );

    test('S06-12 AC5: with every copy made, no frame says it couldn\'t be '
        'added', () async {
      final pages = bodies(await build(sample(), images: sampleImages()));
      expect(pages.join(' '), isNot(contains("couldn't be added")));
    });
  });

  group('S06-12 AC6: the documents', () {
    test('S06-12 AC6: the list, with the PDF "Sent separately"; the image '
        'is a page of its own, its picture drawn', () async {
      final pdf = await build(sample(), images: sampleImages());
      final pages = bodies(pdf);
      final list = pages.indexWhere(
        (t) => t.startsWith('Supporting documents'),
      );
      expect(
        pages[list],
        contains(
          'receipt.pdf Receipt · Mar 5, 2026 · Sent '
          'separately Feb 3, 2026 · Brush management',
        ),
      );
      expect(
        pages[list],
        contains(
          'scan.jpg Letter or correspondence · Mar '
          '5, 2026 Feb 3, 2026 · Brush management',
        ),
      );
      expect(pages[list + 1], 'scan.jpg');
      final page = pdf.objects[pdf.pages[list + 1]]!.head;
      expect(page, contains('/XObject'));
      expect(pages, hasLength(list + 2));
    });

    test('S06-12 AC6: an image document whose copy couldn\'t be made prints '
        'its frame with "This image couldn\'t be added to the report."; '
        'a document this phone doesn\'t hold is listed with " · Not on the '
        'phone that built the report" and has no page', () async {
      final report = sample(
        moreDocuments: [
          ReportDocument(
            id: 'd3',
            entryId: 'e1',
            kind: DocumentKind.receipt,
            fileName: 'gone.jpg',
            addedOn: DateTime.utc(2026, 3, 5),
            isOnPhone: false,
          ),
        ],
      );
      final pdf = await build(report, name: 'no-image-copy');
      final pages = bodies(pdf);
      final list = pages.indexWhere(
        (t) => t.startsWith('Supporting documents'),
      );
      expect(
        pages[list],
        contains(
          'gone.jpg Receipt · Mar 5, 2026 · Not on the phone that built the '
          'report Feb 3, 2026 · Brush management',
        ),
      );
      expect(
        pages[list + 1],
        "scan.jpg This image couldn't be added to the report.",
      );
      expect(pages, hasLength(list + 2));
    });
  });

  group('S06-15 AC1: pages left for an attached PDF', () {
    /// [job] rendered to [name], with what the renderer said and the file.
    Future<(RenderedReport, PdfBytes)> render(
      RenderJob job,
      String name,
    ) async {
      final path = '${dir.path}/$name.pdf';
      final rendered = await const PdfReportRenderer().render(job, path);
      final pdf = PdfBytes(File(path).readAsBytesSync());
      expect(rendered.pageCount, pdf.pageObjects);
      return (rendered, pdf);
    }

    test('S06-15 AC1: the attached PDF\'s pages are left after the list and '
        'the image\'s page, as many as it has, empty and without the app\'s '
        'footer; every other page from the cover on counts them in "Page n '
        'of N"; the index is unchanged; the renderer says where they '
        'are', () async {
      final (plain, plainPdf) = await render(
        reportRenderJob(sample(), bundledFormFonts(), images: sampleImages()),
        'plain',
      );
      expect(plain.attached, isEmpty);
      final (withPages, pdf) = await render(
        reportRenderJob(
          sample(),
          bundledFormFonts(),
          images: sampleImages(),
          attachedPdfs: {'d1': 3},
        ),
        'attached',
      );
      expect(withPages.pageCount, plain.pageCount + 3);
      final pages = bodies(pdf);
      final list = pages.indexWhere(
        (t) => t.startsWith('Supporting documents'),
      );
      expect(
        pages[list],
        contains(
          'receipt.pdf Receipt · Mar 5, 2026 Feb 3, 2026 · Brush '
          'management',
        ),
      );
      expect(pages[list], isNot(contains('Sent separately')));
      expect(pages[list + 1], 'scan.jpg');
      expect(withPages.attached, [
        AttachedPagesPlace(documentId: 'd1', firstPage: list + 3, pageCount: 3),
      ]);
      expect(pages, hasLength(list + 5));
      final texts = [for (final t in pdf.pageTexts) squeezed(t)];
      final count = texts.length;
      for (final (i, text) in texts.indexed) {
        final footers = _footer.allMatches(text).toList();
        if (i < 9) continue;
        if (i >= list + 2) {
          expect(text, isEmpty, reason: 'page ${i + 1}');
          expect(
            pdf.objects[pdf.pages[i]]!.head,
            matches(RegExp(r'/MediaBox\s*\[\s*0\s+0\s+612\s+792\s*\]')),
            reason: 'page ${i + 1}',
          );
        } else {
          expect(footers, hasLength(1), reason: 'page ${i + 1}');
          expect(footers.single[1], '${i + 1}');
          expect(footers.single[2], '$count');
        }
      }
      // The index gives the same first pages as without the PDF's pages.
      String contents(PdfBytes pdf) => bodies(pdf)[9];
      expect(contents(pdf), contents(plainPdf));
      expect(bookmarks(pdf), bookmarks(plainPdf));
    });

    test('S06-15 AC1: pages left in the middle of a section, and with the '
        'cover inserted before them: the blocks after them start a page of '
        'their own, every page is numbered in the finished order, and the '
        'places are read from the finished page list', () async {
      final job = reportRenderJob(sample(), bundledFormFonts());
      final layout = job.sections!;
      final sections = [
        for (final section in layout.sections)
          if (section.section == ReportSection.documents)
            ReportSectionLayout(section.section, [
              const ReportHeading('Supporting documents'),
              const ReportAttachedPages('d1', 2),
              const ReportParagraph('Between the two'),
              const ReportAttachedPages('d4', 1),
              const ReportParagraph('After them'),
            ])
          else
            section,
      ];
      final (rendered, pdf) = await render(
        RenderJob(
          form: job.form,
          fonts: job.fonts,
          logo: job.logo,
          properties: job.properties,
          sections: ReportLayout(
            year: layout.year,
            propertyName: layout.propertyName,
            formPageCount: layout.formPageCount,
            signPage: layout.signPage,
            index: layout.index,
            sections: sections,
          ),
        ),
        'middle',
      );
      final pages = bodies(pdf);
      final count = pages.length;
      final list = pages.indexWhere((t) => t.startsWith('Supporting'));
      expect(list, greaterThan(9));
      expect(count, list + 6);
      expect(rendered.pageCount, count);
      expect(rendered.attached, [
        AttachedPagesPlace(documentId: 'd1', firstPage: list + 2, pageCount: 2),
        AttachedPagesPlace(documentId: 'd4', firstPage: list + 5, pageCount: 1),
      ]);
      expect(pages.sublist(list), [
        'Supporting documents',
        '',
        '',
        'Between the two',
        '',
        'After them',
      ]);
      // The app's footer on every page but the PDFs', numbered in order.
      final footers = [
        for (final text in pdf.pageTexts)
          _footer.firstMatch(squeezed(text))?[0],
      ];
      expect(footers.sublist(list), [
        'Home Ranch · 2026 · Page ${list + 1} of $count',
        null,
        null,
        'Home Ranch · 2026 · Page ${list + 4} of $count',
        null,
        'Home Ranch · 2026 · Page ${list + 6} of $count',
      ]);
    });
  });

  group('S06-12 AC7 (the device check\'s start): the worst case', () {
    test('S06-12: 500 entries render in the render isolate', () async {
      final report = reportOf(
        practices: [brush],
        entries: [
          for (var i = 0; i < 500; i++)
            noted(
              workEntry(
                'e$i',
                DateTime.utc(2026, 1 + i % 12, 1 + i % 28),
                practice: i.isEven ? brush : null,
                activity: i.isEven ? null : Activity.census,
                amount: i.isEven ? 1.5 : null,
              ),
              'Note $i. ${'Fence line checked and repaired. ' * 20}',
            ),
        ],
      );
      final job = reportRenderJob(report, bundledFormFonts());
      final path = '${dir.path}/worst.pdf';
      final clock = Stopwatch()..start();
      final run = await RenderRun.start(const PdfReportRenderer(), job, path);
      final outcome = await run.outcome;
      clock.stop();
      expect(outcome, isA<RenderDone>());
      final rendered = (outcome as RenderDone).report;
      // ignore: avoid_print
      print(
        'S06-12: 500 entries, ${rendered.pageCount} pages, '
        '${rendered.bytes} bytes, rendered in ${clock.elapsedMilliseconds} ms',
      );
      expect(clock.elapsed, lessThan(renderTimeLimit));
    });

    test('S11-3: 500 entries, each with a note and the longest details, '
        'render in the render isolate within its limit', () async {
      final report = reportOf(
        practices: [brush],
        entries: [
          for (var i = 0; i < 500; i++)
            noted(
              workEntry(
                'e$i',
                DateTime.utc(2026, 1 + i % 12, 1 + i % 28),
                practice: brush,
                amount: 1.5,
              ),
              'Note $i. ${'Fence line checked and repaired. ' * 20}',
            ),
        ],
        details: {for (var i = 0; i < 500; i++) 'e$i': longAnswers(i)},
      );
      final job = reportRenderJob(report, bundledFormFonts());
      final clock = Stopwatch()..start();
      final run = await RenderRun.start(
        const PdfReportRenderer(),
        job,
        '${dir.path}/details.pdf',
      );
      final outcome = await run.outcome;
      clock.stop();
      expect(outcome, isA<RenderDone>());
      final rendered = (outcome as RenderDone).report;
      // ignore: avoid_print
      print(
        'S11-3: 500 entries with details, ${rendered.pageCount} pages, '
        '${rendered.bytes} bytes, rendered in ${clock.elapsedMilliseconds} ms',
      );
      expect(clock.elapsed, lessThan(renderTimeLimit));
    });
  });

  // QA Sprint 6 round 6 (2026-12-10): the frames' sentences go by each
  // picture's own copy, read back from the file, when some copies are made
  // and others aren't (the developer's tests have all or none).
  group('QA S06-12 AC5, AC6 (round 6): some copies made, some not', () {
    test('QA S06-12 AC5, AC6 (round 6): only the photo and the image whose '
        'own copy is missing print their sentence, each above its own '
        'details or under its own name; the others are drawn; a missing '
        'thumbnail says nothing; each drawn copy is one JPEG stream', () async {
      final report = sample(
        moreDocuments: [
          ReportDocument(
            id: 'd4',
            entryId: 'e1',
            kind: DocumentKind.receipt,
            fileName: 'second.jpg',
            addedOn: DateTime.utc(2026, 3, 6),
            isOnPhone: true,
          ),
        ],
      );
      final all = sampleImages();
      final images = ReportImages(
        // p2's photo copy and p1's thumbnail weren't made; p2's thumbnail
        // and p1's photo were.
        photos: {'p1': all.photos['p1']!},
        thumbnails: {'p2': all.thumbnails['p2']!},
        // scan.jpg's copy wasn't made; second.jpg's was.
        documents: {'d4': copyOf('d4', 1280, 990, 90000)},
      );
      final pdf = await build(report, images: images, name: 'mixed');
      final pages = bodies(pdf);
      final photosAt = pages.indexWhere((t) => t.startsWith('Photos'));
      final documentsAt = pages.indexWhere(
        (t) => t.startsWith('Supporting documents'),
      );
      final photos = pages.sublist(photosAt, documentsAt).join(' ');
      const photoSentence = "This photo couldn't be added to the report.";
      const imageSentence = "This image couldn't be added to the report.";
      // p1 (captioned "North pile") is drawn; p2 (no caption) is the frame.
      expect(photoSentence.allMatches(photos), hasLength(1));
      expect(photos, contains('Feb 3, 2026 · Taken in the app North pile'));
      expect(
        photos,
        isNot(contains('$photoSentence Feb 3, 2026 · Taken in the app North')),
      );
      expect(
        photos,
        contains(
          'North pile $photoSentence Feb 3, 2026 · Taken in the app '
          "This photo wasn't on the phone that built the report.",
        ),
      );
      expect(
        pages.sublist(0, photosAt).join(' '),
        isNot(contains("couldn't be added")),
      );
      final documentPages = pages.sublist(documentsAt + 1);
      expect(documentPages, ['scan.jpg $imageSentence', 'second.jpg']);
      // The drawn copies: p1, p2's thumbnail and second.jpg, once each.
      final jpegs = pdf.images.values
          .where((o) => o.head.contains('/DCTDecode'))
          .toList();
      expect(jpegs, hasLength(images.all.length));
      for (final copy in images.all) {
        final bytes = File(copy.path).readAsBytesSync();
        expect(
          jpegs.where((o) => _same(o.data!, bytes)),
          hasLength(1),
          reason: copy.path,
        );
      }
    });
  });

  group('S06-12: pictures go in as their JPEG bytes', () {
    test('S06-12: core/report/pdf/ makes pictures with PdfImage.jpegStream '
        'only, but for the form\'s logo and the map\'s tiles; '
        'nothing in lib/ uses '
        'pw.MemoryImage or PdfImage.jpeg', () {
      final uses = <String>[];
      for (final MapEntry(key: path, value: source) in libSources(
        'core/report',
      ).entries) {
        final code = withoutComments(source);
        for (final m in RegExp(
          r'\bPdfImage(?:\.(\w+))?\s*\(',
        ).allMatches(code)) {
          uses.add('$path ${m[1] ?? 'new'}');
        }
        expect(code.contains('MemoryImage'), isFalse, reason: path);
      }
      expect(uses, [
        'core/report/pdf/pdf_form_pages.dart file',
        // S13-3 (2026-12-23): a tile may be a PNG, which `file` decodes; a
        // JPEG tile still goes in as its bytes (the test in
        // pdf_map_figure_test.dart).
        'core/report/pdf/pdf_map_figure.dart file',
        'core/report/pdf/pdf_report_sections.dart jpegStream',
      ]);
    });
  });
}

/// The argument list that opens at [open] in [code], with its parentheses.
String argumentsAt(String code, int open) {
  var depth = 0;
  for (var i = open; i < code.length; i++) {
    if (code[i] == '(') depth++;
    if (code[i] == ')' && --depth == 0) return code.substring(open, i + 1);
  }
  throw StateError('Unbalanced parentheses');
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// [pdf]'s bookmarks in order, each with its title and its page from 1.
List<(String, int)> bookmarks(PdfBytes pdf) {
  final catalog = pdf.objects.values.firstWhere(
    (o) => RegExp(r'/Type\s*/Catalog\b').hasMatch(o.head),
  );
  final root = pdf.objects[catalog.ref('Outlines')]!;
  final pages = pdf.pages;
  final out = <(String, int)>[];
  for (var at = root.ref('First'); at != null;) {
    final item = pdf.objects[at]!;
    final title = RegExp(r'/Title\s*\(([^)]*)\)').firstMatch(item.head)![1]!;
    final dest = RegExp(r'/Dest\s*\[\s*(\d+)\s+0\s+R').firstMatch(item.head)!;
    out.add((title, pages.indexOf(int.parse(dest[1]!)) + 1));
    at = item.ref('Next');
  }
  return out;
}
