// S06-8 and S06-9: the review's texts and small rules
// (core/domain/report/report_review.dart; reports design 6.1, 6.6, 7;
// "Texts and labels").
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/report_fixtures.dart';
import '../../../support/report_map_fixtures.dart';

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

void main() {
  final brush = planPractice(
    'brush',
    Activity.habitatControl,
    catalogKey: 'brush_management',
    target: 60,
  );
  final riparian = planPractice(
    'riparian',
    Activity.habitatControl,
    catalogKey: 'riparian_wetland_management',
  );

  group('S06-8 AC3: where a value comes from', () {
    test("S06-8 AC3: the five sources' words; none for the report's own "
        'values or no value', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        features: [mapFeature('f1', MapFeatureType.feeder, 1)],
        answers: {
          'pwd888.part3.member': 'yes',
          'pwd888.part3.association_name': 'Llano Co-op',
        },
        copiedFrom: {'pwd888.part3.association_name': 2025},
      );
      final filled = report.filledForm;
      String? sourceOf(String key) => valueSourceText(filled['pwd888.$key']!);
      expect(sourceOf('habitat.brush_management.acres'), 'From your log');
      expect(sourceOf('food.feeders_minerals.feeders'), 'From the map');
      expect(sourceOf('part1.owner_name'), 'From property details');
      expect(sourceOf('part3.member'), 'You wrote this');
      expect(sourceOf('part3.association_name'), 'Copied from 2025');
      // The year and Part V's attachments are the report's own: no words.
      expect(sourceOf('part1.year'), isNull);
      expect(sourceOf('part5.attachments'), isNull);
      // No value.
      expect(sourceOf('habitat.grazing_management.checked'), isNull);
    });
  });

  group('S12-4: "The package" says what is left out', () {
    ReportPhoto placePhoto(
      String id, {
      String place = 'f1',
      bool include = false,
    }) => ReportPhoto(
      id: id,
      featureId: place,
      position: 1,
      origin: null,
      includeInReport: include,
      addedOn: _d(3, 1),
      isOnPhone: true,
    );
    ReportDocument own(String id) => ReportDocument(
      id: id,
      kind: DocumentKind.other,
      fileName: '$id.pdf',
      addedOn: _d(3, 1),
      isOnPhone: true,
    );
    final places = [
      mapFeature('f1', MapFeatureType.nestBox, 1),
      mapFeature('f2', MapFeatureType.nestBox, 2),
    ];

    test('S12-4: how many photos of map places are not included; nothing '
        'with none', () {
      String? of(List<ReportPhoto> photos) =>
          leftOutPhotosText(reportOf(features: places, photos: photos));
      expect(of([]), isNull);
      expect(of([placePhoto('in', include: true)]), isNull);
      expect(
        of([placePhoto('a'), placePhoto('in', include: true)]),
        '1 photo of a map place is not included',
      );
      expect(
        of([
          for (var i = 0; i < 8; i++)
            placePhoto('p$i', place: i.isEven ? 'f1' : 'f2'),
        ]),
        '8 photos of map places are not included',
      );
      expect(placePhotosText(1), '1 photo');
      expect(placePhotosText(2), '2 photos');
    });

    test('S12-4: how many property documents are not included; with all of '
        'them in it says so; nothing with none', () {
      String? of(List<String> ids, {List<String> included = const []}) =>
          leftOutDocumentsText(
            reportOf(
              documents: [for (final id in ids) own(id)],
              answers: {
                for (final id in included) packageDocumentKey(id): 'yes',
              },
            ),
          );
      expect(of([]), isNull);
      expect(of(['a']), '1 property document is not included');
      expect(of(['a', 'b', 'c']), '3 property documents are not included');
      expect(
        of(['a', 'b', 'c'], included: ['a']),
        '2 property documents are not included',
      );
      expect(
        of(['a', 'b'], included: ['a', 'b']),
        'All property documents are included',
      );
    });
  });

  group('S06-8 AC2: which items show open', () {
    test('S06-8 AC2: an item with work, an answer, a value or a candidate '
        'shows open; one with none is under "Not done this year (n)"', () {
      final report = reportOf(
        practices: [brush, riparian],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        answers: {'pwd888.erosion.dike_levee.reshaping': answerYes},
      );
      final filled = report.filledForm;
      FilledItem item(String key) =>
          filled.items.firstWhere((item) => item.item.key == key);
      expect(showsOpen(item('habitat.brush_management')), isTrue);
      expect(showsOpen(item('erosion.dike_levee')), isTrue);
      expect(showsOpen(item('habitat.riparian_management')), isTrue);
      expect(showsOpen(item('habitat.wetland_enhancement')), isTrue);
      expect(showsOpen(item('habitat.grazing_management')), isFalse);
      // Predator control's "Additional Information" sums the activity.
      expect(showsOpen(item('predator.general')), isFalse);
      expect(notDoneThisYearLabel(12), 'Not done this year (12)');
      // The certification is never reviewed (design 7).
      expect(isReviewed(item('certification').item), isFalse);
      expect(isReviewed(item('part5').item), isTrue);
    });

    test('S06-8 AC2: a field shows in Part IV when it prints something or '
        'has an answer, a blank answered on purpose included', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        answers: {
          'pwd888.habitat.brush_management.acres': '',
          'pwd888.habitat.brush_management.mechanical': answerNo,
        },
      );
      final filled = report.filledForm;
      bool shows(String key) =>
          showsField(filled['pwd888.habitat.brush_management.$key']!);
      expect(shows('checked'), isTrue);
      // Blank on purpose over the app's 12.5.
      expect(shows('acres'), isTrue);
      expect(shows('mechanical'), isTrue);
      expect(shows('chemical'), isFalse);
    });

    test('S06-8 AC2: a field\'s words: its label, else the label of the '
        "field it belongs to, else the item's title; a choice's option", () {
      final form = pwd888;
      final item = form.allItems.firstWhere(
        (item) => item.key == 'food.food_plots',
      );
      final box = item.fields.firstWhere((f) => f.key == 'checked');
      final cool = item.fields.firstWhere((f) => f.key == 'cool_season');
      final crops = cool.fields.single;
      final fenced = item.fields.firstWhere((f) => f.key == 'fenced');
      expect(fieldLabel(box, item), 'Food plots');
      expect(fieldLabel(cool, item), 'Cool season annual crops:');
      expect(
        fieldLabel(crops, item, parentLabel: cool.label),
        'Cool season annual crops:',
      );
      expect(choiceText(fenced, 'yes'), 'Yes');
      expect(choiceText(fenced, 'no'), 'No');
      expect(choiceText(fenced, ''), isNull);
    });
  });

  group('S06-8 AC4: candidates and lines of their own', () {
    test('S06-8 AC4: "Your plan\'s "…" may belong here."', () {
      expect(
        mayBelongHereText('Riparian and wetland management'),
        'Your plan\'s "Riparian and wetland management" may belong here.',
      );
      expect(putItHereLabel, 'Put it here');
      expect(takeItOutLabel, 'Take it out');
    });
  });

  group('S06-8 AC5: a past year', () {
    test('S06-8 AC5: the line names the year', () {
      expect(
        pastYearLineText(2024),
        "Owner and property details are today's. Change a line here if it "
        'was different in 2024.',
      );
    });
  });

  group('S06-8 AC6: the package', () {
    ReportPhoto photo(String id) => ReportPhoto(
      id: id,
      entryId: 'b1',
      position: 1,
      origin: null,
      includeInReport: true,
      addedOn: _d(3, 1),
      isOnPhone: true,
    );

    test('S06-8 AC6: the sections, the counts and the estimate', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
        photos: [for (var i = 0; i < 31; i++) photo('p$i')],
      );
      expect(
        packageSectionsText(report.sections),
        'Sections: Form, Cover and index, Summary, Work by activity, Photos',
      );
      // S07-13 (2026-12-16): "Census" is named after "Work by activity".
      expect(
        packageSectionsText(ReportSection.values),
        'Sections: Form, Cover and index, Summary, Work by activity, '
        // S17-8 (2026-12-29): then "Nest boxes".
        'Census, Nest boxes, Map, Photos, Supporting documents',
      );
      // 150 KB and 250 KB a photo.
      // With no documents, whether PDFs go in changes nothing.
      for (final pdfsGoIn in [true, false]) {
        expect(
          estimatedPdfBytes(report, pdfsGoIn: pdfsGoIn),
          150000 + 31 * 250000,
        );
        expect(
          aboutSizeText(estimatedPdfBytes(report, pdfsGoIn: pdfsGoIn)),
          'About 8 MB',
        );
      }
      expect(
        packageCountsText(photos: 31, documents: 4),
        '31 photos, 4 '
        'documents',
      );
      expect(packageCountsText(photos: 1, documents: 1), '1 photo, 1 document');
      expect(
        packageCountsText(photos: 0, documents: 0),
        '0 photos, 0 '
        'documents',
      );
    });

    test('S13-3: a map page adds its imagery to the estimate', () {
      YearReport withPlaces(List<ReportFeature> places) =>
          reportOf(practices: [brush], features: places);
      expect(estimatedPdfBytes(withPlaces([]), pdfsGoIn: true), 150000);
      expect(
        estimatedPdfBytes(
          withPlaces([mapFeature('f1', MapFeatureType.feeder, 1)]),
          pdfsGoIn: true,
        ),
        150000 + mapBytesEstimate,
      );
    });

    test('S13-4: each close-up page adds its imagery to the estimate', () {
      final report = ranchReport(places: fortyPlaces(), worked: fortyWorked());
      expect(report.map!.closeUps, hasLength(4));
      expect(
        estimatedPdfBytes(report, pdfsGoIn: true),
        150000 + mapBytesEstimate + 4 * closeUpBytesEstimate,
      );
    });

    test('S06-8 AC6: "About 12 MB" in whole megabytes, at least 1', () {
      expect(aboutSizeText(12000000), 'About 12 MB');
      expect(aboutSizeText(12499999), 'About 12 MB');
      expect(aboutSizeText(12500000), 'About 13 MB');
      expect(aboutSizeText(150000), 'About 1 MB');
      expect(aboutSizeText(1234000000), 'About 1,234 MB');
    });
  });

  group('S06-8 AC8: the page to sign and the long answers', () {
    final fonts = bundledFormFonts();
    final form = bundledForm();

    test('S06-8 AC8: the blank form is signed on page 9 of 9', () {
      final pages = layoutForm(form, const {}, fonts);
      expect(pages.pageCount, 9);
      expect(signPage(pages, form), 9);
      expect(longAnswerCount(pages), 0);
      expect(signPageText(9), 'Sign and date: page 9');
    });

    test("S06-8 AC8: answers that leave only TPWD's notice on page 10: the "
        'page to sign is 9, not the last', () {
      final pages = layoutForm(form, {
        'pwd888.part5.attachments': List.filled(20, 'line').join('\n'),
      }, fonts);
      expect(pages.pageCount, 10);
      expect(signPage(pages, form), 9);
      expect(longAnswerCount(pages), 1);
    });

    test('S06-8 AC8: each answer that made a row grow counts once', () {
      final long = List.filled(8, 'line').join('\n');
      final pages = layoutForm(form, {
        'pwd888.habitat.brush_management.additional': long,
        'pwd888.census.miscellaneous.additional': long,
        'pwd888.part5.attachments': long,
      }, fonts);
      expect(longAnswerCount(pages), 2);
      expect(
        {for (final row in pages.grown) ...row.fields},
        {
          'pwd888.habitat.brush_management.additional',
          'pwd888.census.miscellaneous.additional',
        },
      );
    });
  });

  group('S06-9 AC4: starting from last year', () {
    // S10-6 (2026-12-22): the test of `yearHasAnswers` went with it. The
    // offer now shows while a copy would fill a field, not only while the
    // year has no answer (`yearToStartFrom`, report_service_test.dart).
    test('S06-9 AC4: the offer, the menu and the messages', () {
      expect(startFromYearLabel(2025), "Start from 2025's answers");
      expect(
        startFromYearLine,
        // S10-6 (2026-12-22): a job's lines no longer copy, and the offer
        // stays once the year has answers.
        'Copies what usually stays the same: Part III, your setup and '
        'Additional Information. It never changes an answer you already '
        'have.',
      );
      expect(copyAnswersFromLabel(2025), 'Copy answers from 2025');
      expect(
        copiedAnswersMessage(copied: 37, fromYear: 2025),
        'Copied 37 answers from 2025.',
      );
      expect(
        copiedAnswersMessage(copied: 1, fromYear: 2025),
        'Copied 1 answer from 2025.',
      );
      expect(
        copiedAnswersMessage(copied: 0, fromYear: 2025),
        'No answers to copy from 2025.',
      );
      expect(answersSaveFailedMessage, "The answers couldn't be saved.");
    });
  });

  group('S06-25: the size before a build counts attached PDFs and image '
      'documents', () {
    ReportPhoto photo(String id) => ReportPhoto(
      id: id,
      entryId: 'b1',
      position: 1,
      origin: null,
      includeInReport: true,
      addedOn: _d(3, 1),
      isOnPhone: true,
    );
    ReportDocument document(
      String id, {
      String? entryId = 'b1',
      String fileName = 'scan.pdf',
      String? mimeType = 'application/pdf',
      bool isOnPhone = true,
      int? sizeBytes,
    }) => ReportDocument(
      id: id,
      entryId: entryId,
      kind: DocumentKind.receipt,
      fileName: fileName,
      mimeType: mimeType,
      addedOn: _d(3, 2),
      isOnPhone: isOnPhone,
      sizeBytes: sizeBytes,
    );
    final entries = [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)];
    final photos = [for (var i = 0; i < 4; i++) photo('p$i')];
    YearReport yearOf(
      List<ReportDocument> documents, {
      Map<String, String?> answers = const {},
    }) => reportOf(
      practices: [brush],
      entries: entries,
      photos: photos,
      documents: documents,
      answers: answers,
    );
    // The year of AC1 and AC2: 4 photos and two PDFs on this phone.
    final year = yearOf([
      document('pdf-a', sizeBytes: 8000000),
      document('pdf-b', fileName: 'Survey.PDF', sizeBytes: 14000000),
    ]);
    const base = 150000 + 4 * 250000;
    const tooBig = Advice.recommendation(
      'The PDF will be about 23 MB. Many mail services refuse files over '
      '20 MB.',
    );

    test('S06-25 AC1: with PDFs going in, two PDFs of 8,000,000 and '
        '14,000,000 bytes add their stored sizes: 23,150,000 bytes, "About 23 '
        'MB", and the advice before a build says so', () {
      expect(year.documents.map((d) => d.mark), [
        ReportDocumentMark.sentSeparately,
        ReportDocumentMark.sentSeparately,
      ]);
      final bytes = estimatedPdfBytes(year, pdfsGoIn: true);
      expect(bytes, 150000 + 4 * 250000 + 22000000);
      expect(bytes, 23150000);
      expect(aboutSizeText(bytes), 'About 23 MB');
      expect(
        reportAdvice(year, today: reportToday, pdfBytes: bytes, pdfsGoIn: true),
        contains(tooBig),
      );
    });

    test("S06-25 AC2: with NoPdfPages the same year's PDFs are only listed "
        'and add nothing: 1,150,000 bytes, "About 1 MB", and no size '
        'advice', () {
      final bytes = estimatedPdfBytes(year, pdfsGoIn: false);
      expect(bytes, 1150000);
      expect(aboutSizeText(bytes), 'About 1 MB');
      final advice = reportAdvice(
        year,
        today: reportToday,
        pdfBytes: bytes,
        pdfsGoIn: false,
      );
      expect(advice, isNot(contains(tooBig)));
      expect(
        advice.map((a) => a.text),
        isNot(contains(startsWith('The PDF will be about'))),
      );
    });

    test('S06-25 AC3: a PDF whose stored size is unknown (null, or not a '
        'whole number of zero or more) adds nothing', () {
      for (final size in [null, -1, -8000000]) {
        expect(
          estimatedPdfBytes(
            yearOf([
              document('pdf-a', sizeBytes: 8000000),
              document('pdf-b', sizeBytes: size),
            ]),
            pdfsGoIn: true,
          ),
          base + 8000000,
          reason: 'size $size',
        );
      }
      // Zero bytes is a stored size; it adds zero.
      expect(
        estimatedPdfBytes(
          yearOf([document('pdf-a', sizeBytes: 0)]),
          pdfsGoIn: true,
        ),
        base,
      );
    });

    test('S06-25 AC3: a PDF over attachedPdfSizeLimit (50,000,000 bytes) adds '
        'nothing; one of exactly 50,000,000 adds its size', () {
      expect(attachedPdfSizeLimit, 50000000);
      expect(
        estimatedPdfBytes(
          yearOf([document('pdf-a', sizeBytes: 50000001)]),
          pdfsGoIn: true,
        ),
        base,
      );
      expect(
        estimatedPdfBytes(
          yearOf([document('pdf-a', sizeBytes: 50000000)]),
          pdfsGoIn: true,
        ),
        base + 50000000,
      );
    });

    test("S06-25 AC3: a PDF that isn't on this phone adds nothing", () {
      final report = yearOf([
        document('pdf-a', sizeBytes: 8000000),
        document('pdf-b', sizeBytes: 14000000, isOnPhone: false),
      ]);
      expect(report.documents.last.mark, ReportDocumentMark.missing);
      expect(estimatedPdfBytes(report, pdfsGoIn: true), base + 8000000);
    });

    test("S06-25 AC3: a PDF that isn't in the package adds nothing: an "
        "entry's document answered no, a property's own not answered yes", () {
      final documents = [
        document('pdf-a', sizeBytes: 8000000),
        document('own-b', entryId: null, sizeBytes: 14000000),
      ];
      final entryOut = yearOf(
        documents,
        answers: {packageDocumentKey('pdf-a'): answerNo},
      );
      expect(entryOut.documents.map((d) => d.document.id), isEmpty);
      expect(estimatedPdfBytes(entryOut, pdfsGoIn: true), base);

      final ownIn = yearOf(
        documents,
        answers: {packageDocumentKey('own-b'): answerYes},
      );
      expect(ownIn.documents.map((d) => d.document.id), ['pdf-a', 'own-b']);
      expect(estimatedPdfBytes(ownIn, pdfsGoIn: true), base + 22000000);

      final ownNotAnswered = yearOf(documents);
      expect(ownNotAnswered.documents.map((d) => d.document.id), ['pdf-a']);
      expect(estimatedPdfBytes(ownNotAnswered, pdfsGoIn: true), base + 8000000);
    });

    test('S06-25 AC3: a Word, ODT, RTF or text file adds nothing, whatever '
        'its stored size: it is listed only', () {
      final report = yearOf([
        document(
          'word',
          fileName: 'letter.docx',
          mimeType: null,
          sizeBytes: 9000000,
        ),
        document('odt', fileName: 'notes.odt', mimeType: null, sizeBytes: 1),
        document('rtf', fileName: 'notes.rtf', mimeType: null, sizeBytes: 1),
        document('text', fileName: 'notes.txt', mimeType: null, sizeBytes: 1),
      ]);
      expect(
        report.documents.map((d) => d.mark),
        everyElement(ReportDocumentMark.sentSeparately),
      );
      expect(estimatedPdfBytes(report, pdfsGoIn: true), base);
    });

    test('S06-25 AC4: each image document on this phone adds what a photo '
        'adds, whether or not PDFs go in; one not on this phone adds '
        'nothing', () {
      final report = yearOf([
        document(
          'jpg',
          fileName: 'receipt.jpg',
          mimeType: 'image/jpeg',
          sizeBytes: 3000000,
        ),
        document('png', fileName: 'map.png', mimeType: 'image/png'),
        document(
          'gone',
          fileName: 'gone.jpg',
          mimeType: 'image/jpeg',
          isOnPhone: false,
        ),
      ]);
      expect(
        {for (final d in report.documents) d.document.id: d.mark},
        {
          'jpg': ReportDocumentMark.page,
          'png': ReportDocumentMark.page,
          'gone': ReportDocumentMark.missing,
        },
      );
      for (final pdfsGoIn in [true, false]) {
        expect(
          estimatedPdfBytes(report, pdfsGoIn: pdfsGoIn),
          base + 2 * photoBytesEstimate,
          reason: 'pdfsGoIn $pdfsGoIn',
        );
      }
    });
  });

  // QA Sprint 6 round 11 (2026-12-11): the estimate's edges the criteria
  // imply: the 20 MB advice's boundary reached by PDFs alone, and the PDFs
  // counted being exactly those a build tries to put in.
  group('QA S06-25 (round 11): the size before a build, its edges', () {
    ReportPhoto photo(String id) => ReportPhoto(
      id: id,
      entryId: 'b1',
      position: 1,
      origin: null,
      includeInReport: true,
      addedOn: _d(3, 1),
      isOnPhone: true,
    );
    ReportDocument document(
      String id,
      String fileName,
      String? mimeType, {
      bool isOnPhone = true,
      int? sizeBytes,
    }) => ReportDocument(
      id: id,
      entryId: 'b1',
      kind: DocumentKind.receipt,
      fileName: fileName,
      mimeType: mimeType,
      addedOn: _d(3, 2),
      isOnPhone: isOnPhone,
      sizeBytes: sizeBytes,
    );
    YearReport yearOf(List<ReportDocument> documents) => reportOf(
      practices: [brush],
      entries: [workEntry('b1', _d(3, 1), practice: brush, amount: 12.5)],
      photos: [for (var i = 0; i < 4; i++) photo('p$i')],
      documents: documents,
    );
    const base = 150000 + 4 * 250000;

    test('QA S06-25 AC1 (round 11): PDFs that bring the estimate to exactly '
        '20,000,000 bytes give no size advice; one byte more gives "The PDF '
        'will be about 20 MB. …"', () {
      for (final (extra, advised) in [(0, false), (1, true)]) {
        final year = yearOf([
          document('a', 'a.pdf', 'application/pdf', sizeBytes: 8000000),
          document(
            'b',
            'b.pdf',
            'application/pdf',
            sizeBytes: 20000000 - base - 8000000 + extra,
          ),
        ]);
        final bytes = estimatedPdfBytes(year, pdfsGoIn: true);
        expect(bytes, 20000000 + extra);
        expect(aboutSizeText(bytes), 'About 20 MB');
        final texts = [
          for (final a in reportAdvice(
            year,
            today: reportToday,
            pdfBytes: bytes,
            pdfsGoIn: true,
          ))
            a.text,
        ];
        expect(
          texts.contains(
            'The PDF will be about 20 MB. Many mail services refuse files '
            'over 20 MB.',
          ),
          advised,
          reason: 'estimate $bytes',
        );
      }
    });

    test('QA S06-25 AC3, AC4 (round 11): the PDFs counted are exactly '
        'attachablePdfs: a PDF known by its MIME type alone or by its name '
        'alone counts; a picture document adds a photo\'s estimate, never its '
        'stored size; a Word file named like a PDF adds nothing; many PDFs '
        'at the limit add up without loss', () {
      final year = yearOf([
        document('mime', 'scan', 'application/pdf', sizeBytes: 1000000),
        document('name', 'Invoice.Pdf', null, sizeBytes: 2000000),
        document('jpg', 'receipt.jpg', 'image/jpeg', sizeBytes: 9000000),
        document(
          'word',
          'notes.pdf.docx',
          'application/vnd.openxmlformats-officedocument.'
              'wordprocessingml.document',
          sizeBytes: 4000000,
        ),
        document(
          'away',
          'away.pdf',
          'application/pdf',
          isOnPhone: false,
          sizeBytes: 5000000,
        ),
      ]);
      expect(
        {for (final pdf in attachablePdfs(year)) pdf.id},
        {'mime', 'name'},
      );
      expect(
        estimatedPdfBytes(year, pdfsGoIn: true),
        base + photoBytesEstimate + 1000000 + 2000000,
      );
      expect(
        estimatedPdfBytes(year, pdfsGoIn: false),
        base + photoBytesEstimate,
      );

      // Thirty PDFs of exactly 50,000,000 bytes: 1.5 GB, "About 1,501 MB".
      final many = yearOf([
        for (var i = 0; i < 30; i++)
          document(
            'pdf$i',
            'p$i.pdf',
            'application/pdf',
            sizeBytes: attachedPdfSizeLimit,
          ),
      ]);
      final bytes = estimatedPdfBytes(many, pdfsGoIn: true);
      expect(bytes, base + 30 * attachedPdfSizeLimit);
      expect(aboutSizeText(bytes), 'About 1,501 MB');
    });
  });

  group('S08-11 A4: a closed part\'s status', () {
    FilledPart part(FilledForm filled, String key) =>
        filled.parts.singleWhere((p) => p.part.key == key);

    test('S08-11 A4: Part I counts its filled lines, the year included; '
        'one more owner detail fills one more', () {
      final filled = reportOf().filledForm;
      final status = partStatusText(part(filled, 'part1'), filled)!;
      final count = int.parse(status.split(' ').first);
      expect(status, '$count of 9 filled');
      final fuller = reportOf(additionalCounties: const ['Burnet County'])
          .filledForm;
      expect(
        partStatusText(part(fuller, 'part1'), fuller),
        '${count + 1} of 9 filled',
      );
    });

    test('S08-11 A4: Part II counts its checked activities; Part IV\'s '
        'heading has none; an activity counts its items with work', () {
      final filled = reportOf(
        practices: [
          planPractice('gully', Activity.erosionControl),
          planPractice('hogs', Activity.predatorControl),
        ],
        completions: const [CompletionInfo(practiceKey: 'gully', year: 2026)],
      ).filledForm;
      final checked = filled.partTwo.where((b) => b.isChecked).length;
      expect(
        partStatusText(part(filled, 'part2'), filled),
        checked == 1 ? '1 activity' : '$checked activities',
      );
      expect(partStatusText(part(filled, 'part4'), filled), isNull);
      expect(
        partStatusText(part(filled, 'part4.habitat'), filled),
        '0 of 10 filled',
      );
    });

    test('S08-11 A3: isFilledIn: a box when checked, a line when it has '
        'text', () {
      final filled = reportOf().filledForm;
      final owner = filled['${filled.form.form}.part1.owner_name']!;
      final phone = filled['${filled.form.form}.part1.phone']!;
      expect(isFilledIn(owner), isTrue);
      expect(isFilledIn(phone), isFalse);
      expect(missingLabel, 'Missing');
    });
  });

  test('S08-11 QA round 2: Part IV\'s status counts its activities with '
      'work or answers', () {
    final filled = reportOf(
      practices: [
        planPractice(
          'brush',
          Activity.habitatControl,
          catalogKey: 'brush_management',
        ),
      ],
      entries: [
        workEntry(
          'b1',
          DateTime.utc(2026, 4, 1),
          practice: planPractice(
            'brush',
            Activity.habitatControl,
            catalogKey: 'brush_management',
          ),
        ),
      ],
    ).filledForm;
    final activities = [
      for (final part in filled.parts)
        if (part.part.activity != null) part,
    ];
    expect(activities, hasLength(7));
    expect(partFourStatusText(activities), '1 activity with work');
    final none = reportOf().filledForm;
    expect(
      partFourStatusText([
        for (final part in none.parts)
          if (part.part.activity != null) part,
      ]),
      'No activity with work yet',
    );
  });
}
