// S06-12: the evidence sections laid out as blocks (core/domain/report/
// report_layout.dart): design 6.7's order, long text as paragraphs and no
// cell over 200 characters on a worst-case report within 5 seconds (AC1),
// the cover's facts and index (AC2), its RPT-11 sentences, statement and
// credit lines, and no text of the app calling the form official (AC3),
// the summary and "Work by activity" as the model has them (AC4), the
// photos (AC5) and the documents (AC6). D52, D53; design 6.7. S06-21 AC1,
// AC2, AC3, AC5: the characters the sections print as "?", with their
// places, kept by the blocks and worked out without the form's pages.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/about_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/printable_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/placement_helpers.dart';
import '../../../support/report_fixtures.dart';

/// [report]'s sections laid out after its form's pages, printed by 0.6.0.
ReportLayout laid(YearReport report) => layoutReport(
  report,
  form: layoutForm(
    report.form,
    report.filledForm.printedValues,
    bundledFormFonts(),
  ),
  fonts: bundledFormFonts(),
  appVersion: '0.6.0+7',
);

/// The blocks of [layout]'s [section].
List<ReportBlock> blocksOf(ReportLayout layout, ReportSection section) =>
    layout.sections.singleWhere((s) => s.section == section).blocks;

/// The paragraphs' texts of [blocks].
List<String> paragraphs(Iterable<ReportBlock> blocks) => [
  for (final block in blocks.whereType<ReportParagraph>()) block.text,
];

/// Every text of [blocks], in order: paragraphs and cells.
List<String> texts(Iterable<ReportBlock> blocks) => [
  for (final block in blocks)
    if (block is ReportParagraph) block.text else ...block.cells,
];

/// A photo [id] of entry [entryId] (or of feature [featureId]).
ReportPhoto photoOf(
  String id, {
  String? entryId,
  String? featureId,
  int position = 1,
  PhotoOrigin? origin = PhotoOrigin.camera,
  String? caption,
  bool onPhone = true,
  GeoPoint? location,
  DateTime? takenOn,
}) => ReportPhoto(
  id: id,
  entryId: entryId,
  featureId: featureId,
  position: position,
  origin: origin,
  caption: caption,
  includeInReport: true,
  takenOn: takenOn,
  addedOn: DateTime.utc(2026, 2, 3),
  location: location,
  isOnPhone: onPhone,
);

/// A document [id] named [name], of entry [entryId] or the property's.
ReportDocument documentOf(
  String id,
  String name, {
  String? entryId,
  bool onPhone = true,
}) => ReportDocument(
  id: id,
  entryId: entryId,
  kind: DocumentKind.receipt,
  fileName: name,
  addedOn: DateTime.utc(2026, 3, 5),
  isOnPhone: onPhone,
);

/// An entry like [workEntry]'s, with [notes].
ReportEntry noted(ReportEntry entry, String notes) => ReportEntry(
  info: entry.info,
  loggedOn: entry.loggedOn,
  createdAt: entry.createdAt,
  updatedAt: entry.updatedAt,
  notes: notes,
  featureIds: entry.featureIds,
);

/// A work entry of the model with [site] and [late], for the line's marks.
ReportWorkEntry markedEntry(LoggedSiteStatus site, {bool late = false}) {
  final start = DateTime.utc(2026, 2, 3);
  return ReportWorkEntry(
    entry: workEntry('e', start, activity: Activity.census),
    status: ExportPlanStatus.unplanned,
    featureNames: const ['North feeder', 'Tank'],
    loggedSite: site,
    isLate: late,
    exported: ExportedEntry(
      id: 'e',
      startDate: start,
      endDate: DateTime.utc(2026, 2, 5),
      activity: Activity.census,
      practice: 'Spotlight count',
      planStatus: ExportPlanStatus.unplanned,
      amount: 3,
      unit: PracticeUnit.head,
      featureNames: const ['North feeder', 'Tank'],
      isLate: late,
      createdAt: start,
      updatedAt: start,
    ),
  );
}

void main() {
  final brush = planPractice(
    'brush',
    Activity.habitatControl,
    description: 'Brush management',
    target: 60,
  );
  final tank = planPractice(
    'tank',
    Activity.supplementalWater,
    description: 'Water tank',
    unit: PracticeUnit.each,
  );

  YearReport fullReport() => reportOf(
    practices: [brush, tank],
    entries: [
      noted(
        workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush, amount: 12),
        'Cleared the north pasture.\n\nBurned the piles.\nSecond line.',
      ),
      workEntry('e2', DateTime.utc(2026, 3, 3), activity: Activity.census),
    ],
    photos: [
      for (var i = 1; i <= 7; i++)
        photoOf('p$i', entryId: 'e1', position: i, caption: 'Pile $i'),
    ],
    documents: [
      documentOf('d1', 'receipt.pdf', entryId: 'e1'),
      documentOf('d2', 'scan.jpg', entryId: 'e1'),
    ],
  );

  group('S06-12 AC1: the blocks', () {
    test('S06-12 AC1: the sections are in design 6.7\'s order: the cover '
        'and index, the summary, work by activity, photos, supporting '
        'documents; the index lists the form first', () {
      final layout = laid(fullReport());
      expect(
        [for (final s in layout.sections) s.section],
        [
          ReportSection.cover,
          ReportSection.summary,
          ReportSection.work,
          ReportSection.photos,
          ReportSection.documents,
        ],
      );
      expect(layout.index, [
        ReportSection.form,
        ...[for (final s in layout.sections) s.section],
      ]);
      // A section with nothing behind it is absent (D52).
      final bare = laid(reportOf(withPlan: false));
      expect([for (final s in bare.sections) s.section], [ReportSection.cover]);
      expect(bare.index, [ReportSection.form, ReportSection.cover]);
    });

    test('S06-12 AC1: notes are paragraphs of their own, one per paragraph '
        'the user typed; a practice\'s description and a caption are '
        'paragraphs, never cells', () {
      final layout = laid(fullReport());
      final work = blocksOf(layout, ReportSection.work);
      final line = work.indexWhere(
        (b) => b is ReportParagraph && b.text.startsWith('Feb 3, 2026'),
      );
      expect(work.sublist(line + 1, line + 4), [
        isA<ReportParagraph>()
            .having((p) => p.text, 'text', 'Cleared the north pasture.')
            .having((p) => p.indent, 'indent', entryIndent),
        isA<ReportParagraph>().having(
          (p) => p.text,
          'text',
          'Burned the '
              'piles.',
        ),
        isA<ReportParagraph>().having((p) => p.text, 'text', 'Second line.'),
      ]);
      final cells = [for (final b in layout.blocks) ...b.cells];
      expect(cells, isNot(contains('Brush management')));
      expect(cells, isNot(contains('Pile 1')));
      expect(
        paragraphs(layout.blocks),
        containsAll(['Brush management', 'Pile 1']),
      );
    });

    test('S06-12 AC1: the worst case (the longest value in every field, 50 '
        'owners and accounts, 500 entries) has no row, column or cell over '
        '200 characters, every character of every note, caption, '
        'description and file name is in its paragraphs, and the layout '
        'takes under 5 seconds', () {
      final inputs = worstCaseInputs();
      final report = buildYearReport(inputs, year: 2026, today: reportToday);
      expect(report.workEntries, hasLength(500));
      final fonts = bundledFormFonts();
      final form = layoutForm(
        report.form,
        report.filledForm.printedValues,
        fonts,
      );
      final clock = Stopwatch()..start();
      final layout = layoutReport(
        report,
        form: form,
        fonts: fonts,
        appVersion: '0.6.0+7',
      );
      clock.stop();
      // ignore: avoid_print
      print(
        'S06-12 AC1: ${layout.blocks.length} blocks laid out in '
        '${clock.elapsedMilliseconds} ms',
      );
      expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
      expect(overlongCells(layout.blocks), isEmpty);
      final all = paragraphs(layout.blocks).join('\n');
      for (final entry in inputs.entries) {
        for (final line in entry.notes!.split('\n')) {
          expect(all.contains(line.trim()), isTrue, reason: entry.id);
        }
      }
      for (final photo in inputs.photos) {
        expect(all.contains(photo.caption!), isTrue, reason: photo.id);
      }
      for (final document in inputs.documents) {
        expect(all.contains(document.fileName), isTrue);
      }
      for (final practice in report.plan!.practices) {
        expect(all.contains(practice.description), isTrue);
      }
      expect(all.contains(longest(200, 'Unplanned ')), isTrue);
      // The owners and accounts are rows of one value each.
      final cover = blocksOf(layout, ReportSection.cover);
      expect(
        cover.whereType<ReportRow>().where(
          (r) => r.cells.last.startsWith('Owner'),
        ),
        hasLength(50),
      );
    });

    test('S06-12 AC1: the check finds a cell over 200 characters, counting '
        'characters as the user sees them', () {
      final emoji = '\u{1F98C}' * 200;
      expect(emoji.characters.length, 200);
      expect(
        overlongCells([
          ReportRow([emoji]),
        ]),
        isEmpty,
      );
      expect(
        overlongCells([
          ReportRow(['x' * 201]),
        ]),
        ['x' * 201],
      );
      expect(overlongCells([ReportHeading('y' * 201)]), hasLength(1));
      expect(overlongCells([ReportParagraph('z' * 5000)]), isEmpty);
    });

    test('S06-12 AC1: a character the fonts lack is printed as "?"', () {
      final report = reportOf(
        practices: [brush],
        entries: [
          noted(
            workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush),
            'Saw a \u{1F98C} by the tank',
          ),
        ],
      );
      expect(
        paragraphs(blocksOf(laid(report), ReportSection.work)),
        contains('Saw a ? by the tank'),
      );
    });
  });

  group('S06-12 AC2: the cover\'s facts and the index', () {
    test('S06-12 AC2: the cover\'s title and facts, each value on a row of '
        'its own beside its label; "Plan version" with one version', () {
      final report = reportOf(
        owners: const [
          ReportOwner(name: 'Pat Smith'),
          ReportOwner(name: 'Lee Smith'),
        ],
        accounts: const [
          ReportAccount(number: 'R-0001', countyName: 'Llano County'),
          ReportAccount(number: 'R-0002'),
        ],
        additionalCounties: const ['Burnet County'],
      );
      final cover = blocksOf(laid(report), ReportSection.cover);
      expect(
        cover.first,
        isA<ReportHeading>()
            .having(
              (h) => h.text,
              'text',
              '2026 Wildlife Management Annual Report',
            )
            .having((h) => h.style, 'style', ReportTextStyle.title),
      );
      expect((cover[1] as ReportHeading).text, 'Home Ranch');
      expect(
        [for (final r in cover.whereType<ReportRow>()) r.cells],
        [
          ['Property', 'Home Ranch'],
          ['Majority county', 'Llano County'],
          ['Additional counties', 'Burnet County'],
          ['Appraisal accounts', 'R-0001 (Llano County)'],
          ['', 'R-0002'],
          ['Total acres', '640'],
          ['Plan version', 'Version 1'],
          ['Year', '2026'],
          ['Owners', 'Pat Smith'],
          ['', 'Lee Smith'],
          ['Built', 'Sep 15, 2026'],
        ],
      );
    });

    test('S06-12 AC2: with no plan in effect, "Plan version" says so', () {
      final cover = blocksOf(
        laid(reportOf(withPlan: false)),
        ReportSection.cover,
      );
      expect(
        cover
            .whereType<ReportRow>()
            .singleWhere((r) => r.cells.first == 'Plan version')
            .cells
            .last,
        'No plan in effect',
      );
    });

    test('S06-12 AC2: the index: "Contents", a line per section in order, '
        'then "Sign and date: page 9", the page that draws the '
        'certification\'s date', () {
      final layout = laid(fullReport());
      final cover = blocksOf(layout, ReportSection.cover);
      final contents = cover.indexWhere(
        (b) => b is ReportHeading && b.text == 'Contents',
      );
      expect(contents, greaterThan(0));
      final lines = cover.whereType<ReportIndexLine>().toList();
      expect(
        [for (final l in lines) l.title],
        [
          'TPWD form PWD-888',
          'Cover and contents',
          'Summary',
          'Work by activity',
          'Photos',
          'Supporting documents',
        ],
      );
      expect([for (final l in lines) l.section], layout.index);
      expect(layout.signPage, 9);
      expect(
        cover.last,
        isA<ReportHeading>().having(
          (h) => h.text,
          'text',
          'Sign and date: page 9',
        ),
      );
    });

    test('S06-12 AC2: the app\'s footer reads "Home Ranch · 2026 · Page 12 '
        'of 38"', () {
      expect(
        laid(fullReport()).footer(12, 38),
        'Home Ranch · 2026 · Page 12 of 38',
      );
    });
  });

  group('S06-12 AC3: the cover\'s sentences', () {
    test('S06-12 AC3: the cover prints importantParagraphs\' first three '
        'sentences, then the statement with the form\'s real page range, '
        'then TPWD\'s two credit lines from the form\'s file', () {
      final cover = blocksOf(laid(fullReport()), ReportSection.cover);
      final first = paragraphs(cover);
      expect(first, [
        ...importantParagraphs(maxImageryBytes: 1).take(3),
        'Pages 1 to 9 are TPWD\'s form PWD 888-W7000 (07/08), filled in and '
            'printed by Wildlife Plan Tracker 0.6.0. They are not a TPWD '
            'publication.',
        'Information courtesy Texas Parks and Wildlife Department © 2008',
        'Artwork courtesy Texas Parks and Wildlife Department © 2008',
      ]);
      expect(first.take(3), disclaimerParagraphs());
    });

    test(
      'S06-12 AC3: a form that grows to more pages gives its real range',
      () {
        final report = reportOf(
          answers: {
            'pwd888.part5.attachments': List.filled(60, 'A line').join('\n'),
            'pwd888.habitat.grazing_management.additional': List.filled(
              70,
              'Another line',
            ).join('\n'),
          },
        );
        final layout = laid(report);
        expect(layout.formPageCount, greaterThan(9));
        expect(
          paragraphs(blocksOf(layout, ReportSection.cover)),
          contains(
            startsWith(
              'Pages 1 to ${layout.formPageCount} are TPWD\'s '
              'form',
            ),
          ),
        );
      },
    );

    test('S06-12 AC3: no text of app/lib calls the form "official" (a scan '
        'of every string literal)', () {
      final found = officialTexts(Directory('lib'));
      expect(found, isEmpty);
      // The scan finds one.
      expect(
        officialTextsIn('a.dart', "const t = 'TPWD\\'s official form';"),
        hasLength(1),
      );
      expect(
        officialTextsIn('b.dart', "// the official form\nconst t = 'x';"),
        isEmpty,
      );
      expect(
        officialTextsIn(
          'c.dart',
          r"String t(int y) => 'The Official $y form';",
        ),
        hasLength(1),
      );
    });
  });

  group('S06-12 AC4: the summary and the work, as the model has them', () {
    test('S06-12 AC4: the summary gives the 3-of-7 result and each '
        'activity\'s practices, planned against done', () {
      final report = fullReport();
      final summary = blocksOf(laid(report), ReportSection.summary);
      final result = report.summary!.threeOfSeven!;
      expect(
        texts(summary),
        containsAllInOrder([
          'Summary',
          'Activities met in 2026',
          '0 of 7',
          result.statusLine,
          'Habitat control',
          'In progress',
          'Supplemental water',
          'Not started',
        ]),
      );
      expect(
        texts(summary),
        containsAllInOrder([
          'Habitat control',
          'Brush management',
          'In progress',
          '12 of 60 acres',
          'Supplemental water',
          'Water tank',
          'Not started',
          'No entries',
        ]),
      );
    });

    test('S06-12 AC4: each entry is a line under its group\'s heading, its '
        'notes as paragraphs under it and its thumbnails after, five to a '
        'row; counted work first, then unplanned', () {
      final work = blocksOf(laid(fullReport()), ReportSection.work);
      expect(
        texts(work),
        containsAllInOrder([
          'Work by activity',
          'Counted toward the plan',
          'Brush management',
          'Habitat control',
          'Feb 3, 2026 · Brush management · 12 acres',
          'Cleared the north pasture.',
          'Unplanned work',
          'Census counts',
          'Mar 3, 2026 · Work e2',
        ]),
      );
      final rows = work.whereType<ReportThumbnails>().toList();
      expect(
        [for (final r in rows) r.photoIds],
        [
          ['p1', 'p2', 'p3', 'p4', 'p5'],
          ['p6', 'p7'],
        ],
      );
      expect(
        work.indexOf(rows.first),
        greaterThan(
          work.indexWhere(
            (b) => b is ReportParagraph && b.text == 'Second line.',
          ),
        ),
      );
    });

    test('S06-12 AC4: the groups\' headings', () {
      expect(
        [for (final s in ExportPlanStatus.values) workStatusTitle(s)],
        [
          'Counted toward the plan',
          'Retired practices',
          "Outside the plan's years",
          'Unplanned work',
        ],
      );
    });

    test('S06-12 AC4: an entry\'s line: dates, practice, amount, map '
        'features, "Logged on site" only for an entry the model calls on '
        'site, "Entered late"; no position, no boundary, a boundary this '
        'build can\'t read, outside or too rough print no mark, never "No"', () {
      expect(
        entryLineText(markedEntry(LoggedSiteStatus.onSite, late: true)),
        'Feb 3, 2026 – Feb 5, 2026 · Spotlight count · 3 head · North feeder, '
        'Tank · Logged on site · Entered late',
      );
      for (final site in LoggedSiteStatus.values) {
        final line = entryLineText(markedEntry(site));
        expect(
          line.contains('Logged on site'),
          site == LoggedSiteStatus.onSite,
          reason: site.name,
        );
        expect(line, isNot(matches(RegExp(r'\bNo\b'))), reason: site.name);
        expect(line.contains('Entered late'), isFalse);
      }
    });
  });

  group('S06-12 AC5: the photos', () {
    test('S06-12 AC5: each photo with its caption, date, coordinates and '
        '"Taken in the app" or "From the gallery"; a photo this phone '
        'doesn\'t hold is a box with its caption and the sentence', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: [
          photoOf(
            'p1',
            entryId: 'e1',
            caption: 'North pile',
            location: GeoPoint(30.751024, -98.675406),
            takenOn: DateTime.utc(2026, 2, 4),
          ),
          photoOf(
            'p2',
            entryId: 'e1',
            position: 2,
            origin: PhotoOrigin.gallery,
          ),
          photoOf(
            'p3',
            entryId: 'e1',
            position: 3,
            onPhone: false,
            caption: 'Lost one',
          ),
          photoOf('p4', entryId: 'e1', position: 4, onPhone: false),
        ],
      );
      final photos = blocksOf(
        laid(report),
        ReportSection.photos,
      ).where((b) => b is! ReportGap).toList();
      expect(
        photos[0],
        isA<ReportHeading>().having((h) => h.text, 'text', 'Photos'),
      );
      expect(
        photos[1],
        isA<ReportPhotoBlock>()
            .having((b) => b.photoId, 'id', 'p1')
            .having(
              (b) => b.details,
              'details',
              'Feb 4, 2026 · 30.75102, -98.67541 · Taken in the app',
            ),
      );
      expect((photos[2] as ReportParagraph).text, 'North pile');
      expect(
        photos[3],
        isA<ReportPhotoBlock>().having(
          (b) => b.details,
          'details',
          'Feb 3, 2026 · From the gallery',
        ),
      );
      expect(
        photos[4],
        isA<ReportMissingPhoto>()
            .having(
              (b) => b.message,
              'message',
              "This photo wasn't on the phone that built the report.",
            )
            .having((b) => b.closed, 'closed', isFalse),
      );
      expect(
        photos[5],
        isA<ReportParagraph>()
            .having((p) => p.text, 'text', 'Lost one')
            .having((p) => p.closesBox, 'closes', isTrue),
      );
      expect(
        photos[6],
        isA<ReportMissingPhoto>().having((b) => b.closed, 'closed', isTrue),
      );
      expect(photos, hasLength(7));
    });

    test('S06-12 AC5: a photo this phone holds carries "This photo couldn\'t '
        'be added to the report." for its frame, should its copy not be '
        'made', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: [photoOf('p1', entryId: 'e1')],
      );
      final photo = blocksOf(
        laid(report),
        ReportSection.photos,
      ).whereType<ReportPhotoBlock>().single;
      expect(
        photo.missingCopyText,
        "This photo couldn't be added to the report.",
      );
      expect(photo.cells, contains(photo.missingCopyText));
    });

    test('S06-12 AC5: a photo\'s details line leaves out a part with no '
        'value, with its " · "', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: [
          photoOf('p1', entryId: 'e1', origin: null),
          photoOf(
            'p2',
            entryId: 'e1',
            position: 2,
            origin: null,
            location: GeoPoint(30.751024, -98.675406),
          ),
          photoOf('p3', entryId: 'e1', position: 3, onPhone: false),
        ],
      );
      final blocks = blocksOf(laid(report), ReportSection.photos);
      expect(
        [for (final b in blocks.whereType<ReportPhotoBlock>()) b.details],
        ['Feb 3, 2026', 'Feb 3, 2026 · 30.75102, -98.67541'],
      );
      expect(
        blocks.whereType<ReportMissingPhoto>().single.details,
        'Feb 3, 2026 · Taken in the app',
      );
    });
  });

  group('S06-12 AC6: the documents', () {
    test('S06-12 AC6: the section starts with the list (name, kind, date, '
        'the entry); an image becomes a page; a PDF, Word, ODT, RTF or text '
        'file is listed as "Sent separately"', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        documents: [
          documentOf('d1', 'receipt.pdf', entryId: 'e1'),
          documentOf('d2', 'scan.jpg', entryId: 'e1'),
          documentOf('d3', 'letter.docx', entryId: 'e1'),
          documentOf('d4', 'notes.odt', entryId: 'e1'),
          documentOf('d5', 'memo.rtf', entryId: 'e1'),
          documentOf('d6', 'list.txt', entryId: 'e1'),
          documentOf('d7', 'gone.pdf', entryId: 'e1', onPhone: false),
        ],
      );
      final blocks = blocksOf(laid(report), ReportSection.documents);
      final listed = texts(blocks.takeWhile((b) => b is! ReportPageBreak));
      String detailsOf(String name) => listed[listed.indexOf(name) + 1];
      expect(listed.first, 'Supporting documents');
      for (final name in [
        'receipt.pdf',
        'letter.docx',
        'notes.odt',
        'memo.rtf',
        'list.txt',
      ]) {
        expect(detailsOf(name), 'Receipt · Mar 5, 2026 · Sent separately');
        expect(
          listed[listed.indexOf(name) + 2],
          'Feb 3, 2026 · Brush management',
        );
      }
      expect(detailsOf('scan.jpg'), 'Receipt · Mar 5, 2026');
      expect(
        detailsOf('gone.pdf'),
        'Receipt · Mar 5, 2026 · Not on the phone that built the report',
      );
      final pages = blocks.skipWhile((b) => b is! ReportPageBreak).toList();
      expect(pages, [
        isA<ReportPageBreak>(),
        isA<ReportParagraph>().having((p) => p.text, 'text', 'scan.jpg'),
        isA<ReportDocumentImage>().having((d) => d.documentId, 'id', 'd2'),
      ]);
    });

    test('S06-12 AC6: a document this phone doesn\'t hold is listed with '
        '" · Not on the phone that built the report", never "Sent '
        'separately", and has no page', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        documents: [
          documentOf('d1', 'gone.pdf', entryId: 'e1', onPhone: false),
          documentOf('d2', 'gone.jpg', entryId: 'e1', onPhone: false),
        ],
      );
      final blocks = blocksOf(laid(report), ReportSection.documents);
      final listed = texts(blocks);
      for (final name in ['gone.pdf', 'gone.jpg']) {
        expect(
          listed[listed.indexOf(name) + 1],
          'Receipt · Mar 5, 2026 · Not on the phone that built the report',
        );
        expect(
          listed[listed.indexOf(name) + 2],
          'Feb 3, 2026 · Brush management',
        );
      }
      expect(listed.where((t) => t.contains('Sent separately')), isEmpty);
      expect(blocks.whereType<ReportPageBreak>(), isEmpty);
      expect(blocks.whereType<ReportDocumentImage>(), isEmpty);
    });

    test('S06-12 AC6: an image document carries "This image couldn\'t be '
        'added to the report." for its frame, should its copy not be '
        'made', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        documents: [documentOf('d1', 'scan.jpg', entryId: 'e1')],
      );
      final image = blocksOf(
        laid(report),
        ReportSection.documents,
      ).whereType<ReportDocumentImage>().single;
      expect(
        image.missingCopyText,
        "This image couldn't be added to the report.",
      );
      expect(image.cells, [image.missingCopyText]);
    });
  });

  group('S06-15: attached PDFs as pages, laid out', () {
    /// [report] laid out with the attached PDFs' page counts [attached].
    ReportLayout laidWith(YearReport report, Map<String, int> attached) =>
        layoutReport(
          report,
          form: layoutForm(
            report.form,
            report.filledForm.printedValues,
            bundledFormFonts(),
          ),
          fonts: bundledFormFonts(),
          appVersion: '0.6.0+7',
          attachedPdfs: attached,
        );

    YearReport documented() => reportOf(
      practices: [brush],
      entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
      documents: [
        documentOf('d1', 'receipt.pdf', entryId: 'e1'),
        documentOf('d2', 'scan.jpg', entryId: 'e1'),
        documentOf('d3', 'letter.docx', entryId: 'e1'),
        documentOf('d4', 'invoice.pdf', entryId: 'e1'),
        documentOf('d5', 'gone.pdf', entryId: 'e1', onPhone: false),
        documentOf('d6', 'locked.pdf', entryId: 'e1'),
      ],
    );

    test('S06-15 AC1: an attached PDF\'s pages follow the documents list '
        'and the image pages, in the list\'s order, as many as were counted; '
        'its line loses "Sent separately"', () {
      final layout = laidWith(documented(), {'d1': 3, 'd4': 1});
      final blocks = blocksOf(layout, ReportSection.documents);
      final listed = texts(blocks.takeWhile((b) => b is! ReportPageBreak));
      String detailsOf(String name) => listed[listed.indexOf(name) + 1];
      expect(detailsOf('receipt.pdf'), 'Receipt · Mar 5, 2026');
      expect(detailsOf('invoice.pdf'), 'Receipt · Mar 5, 2026');
      expect(
        detailsOf('letter.docx'),
        'Receipt · Mar 5, 2026 · Sent separately',
      );
      // AC2: a PDF whose pages weren't counted stays "Sent separately".
      expect(
        detailsOf('locked.pdf'),
        'Receipt · Mar 5, 2026 · Sent separately',
      );
      expect(
        detailsOf('gone.pdf'),
        'Receipt · Mar 5, 2026 · Not on the phone that built the report',
      );
      final pages = blocks.skipWhile((b) => b is! ReportPageBreak).toList();
      expect(pages, [
        isA<ReportPageBreak>(),
        isA<ReportParagraph>().having((p) => p.text, 'text', 'scan.jpg'),
        isA<ReportDocumentImage>().having((d) => d.documentId, 'id', 'd2'),
        isA<ReportAttachedPages>()
            .having((a) => a.documentId, 'id', 'd1')
            .having((a) => a.pageCount, 'pages', 3),
        isA<ReportAttachedPages>()
            .having((a) => a.documentId, 'id', 'd4')
            .having((a) => a.pageCount, 'pages', 1),
      ]);
      expect(
        [for (final a in layout.attachedPages) (a.documentId, a.pageCount)],
        [('d1', 3), ('d4', 1)],
      );
      // Nothing is set in a cell (D53), and the index is unchanged.
      expect(pages.last.cells, isEmpty);
      expect(layout.index, laid(documented()).index);
    });

    test('S06-15 AC2, AC3: a count is ignored for a document that isn\'t a '
        'PDF on this phone, and a count of zero puts nothing in', () {
      final layout = laidWith(documented(), {
        'd2': 2,
        'd3': 4,
        'd5': 5,
        'd6': 0,
        'nobody': 7,
      });
      expect(layout.attachedPages, isEmpty);
      final listed = texts(blocksOf(layout, ReportSection.documents));
      for (final name in ['letter.docx', 'locked.pdf', 'receipt.pdf']) {
        expect(
          listed[listed.indexOf(name) + 1],
          'Receipt · Mar 5, 2026 · Sent separately',
          reason: name,
        );
      }
      expect(
        texts(blocksOf(laid(documented()), ReportSection.documents)),
        listed,
      );
    });

    test('S06-15: the PDFs a build tries to count are the list\'s PDFs on '
        'this phone, by name or MIME type, in order', () {
      final report = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        documents: [
          ...documented().documents.map((d) => d.document),
          ReportDocument(
            id: 'd7',
            entryId: 'e1',
            kind: DocumentKind.receipt,
            fileName: 'no extension',
            mimeType: 'application/pdf',
            addedOn: DateTime.utc(2026, 3, 5),
            isOnPhone: true,
          ),
        ],
      );
      expect(
        [for (final d in attachablePdfs(report)) d.id],
        ['d1', 'd4', 'd6', 'd7'],
      );
      expect(attachedPdfSizeLimit, 50000000);
    });
  });

  group("S06-21: the sections' characters that won't print", () {
    const deer = '\u{1F98C}';
    const owner = 'Pat \u{1F983} Smith';
    final cactus = planPractice(
      'cactus',
      Activity.habitatControl,
      catalogKey: 'brush_management',
      description: 'Prickly pear \u{1F335} control',
    );

    /// S06-21 AC2's report: a character the fonts lack in a practice's
    /// description, an owner's name, a photo's caption, a document's name
    /// and a note, each its own.
    YearReport plantedReport() => reportOf(
      practices: [cactus],
      owners: const [ReportOwner(name: owner)],
      entries: [
        noted(
          workEntry('e1', DateTime.utc(2026, 2, 3), activity: Activity.census),
          'Counted 12 $deer at the tank',
        ),
      ],
      photos: [
        photoOf(
          'p1',
          entryId: 'e1',
          caption: 'The \u{1F4F7} trap',
          takenOn: DateTime.utc(2026, 2, 4),
        ),
      ],
      documents: [
        documentOf('d1', 'Feed \u{1F4C4} receipt.pdf', entryId: 'e1'),
      ],
    );

    test('S06-21 AC1: a note\'s character is placed at its entry\'s start '
        'date, "Work by activity, Feb 3, 2026"', () {
      final report = reportOf(
        practices: [brush],
        entries: [
          noted(
            workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush),
            'Saw a $deer by the tank',
          ),
        ],
      );
      final places = reportUnprintablePlaces(report, fonts: bundledFormFonts());
      expect(places, [
        (character: deer, where: 'Work by activity, Feb 3, 2026'),
      ]);
      expect(laid(report).unprintable, places);
    });

    test('S06-21 AC2: each section\'s place as "Texts and labels" gives it, '
        'in the package\'s order: "Cover and contents", "Summary", "Work by '
        'activity, Feb 3, 2026", "Photos, Feb 4, 2026", "Supporting '
        'documents, Mar 5, 2026"', () {
      final report = plantedReport();
      final places = reportUnprintablePlaces(report, fonts: bundledFormFonts());
      expect(places, [
        (character: '\u{1F983}', where: 'Cover and contents'),
        (character: '\u{1F335}', where: 'Summary'),
        (character: deer, where: 'Work by activity, Feb 3, 2026'),
        (character: '\u{1F4F7}', where: 'Photos, Feb 4, 2026'),
        (character: '\u{1F4C4}', where: 'Supporting documents, Mar 5, 2026'),
      ]);
      expect(laid(report).unprintable, places);
    });

    test('S06-21 AC2: a practice\'s description in "Work by activity" is at '
        'its group\'s first entry; a document\'s name and its entry\'s line '
        'are at the date it was added; a photo with no date taken is at its '
        'entry\'s, as its details line gives', () {
      final report = reportOf(
        practices: [cactus],
        entries: [
          workEntry('e2', DateTime.utc(2026, 3, 9), practice: cactus),
          workEntry('e1', DateTime.utc(2026, 2, 3), practice: cactus),
        ],
        photos: [
          ReportPhoto(
            id: 'p1',
            entryId: 'e2',
            position: 1,
            origin: null,
            caption: 'Property photo $deer',
            includeInReport: true,
            addedOn: DateTime.utc(2026, 4, 7),
            isOnPhone: false,
          ),
        ],
        documents: [documentOf('d1', 'Scan $deer.jpg', entryId: 'e1')],
      );
      final places = reportUnprintablePlaces(report, fonts: bundledFormFonts());
      final first = report.work.single.entries.first.exported.startDate;
      expect(places, [
        (character: '\u{1F335}', where: 'Summary'),
        (
          character: '\u{1F335}',
          where: 'Work by activity, ${formatDate(first)}',
        ),
        // Each entry's line names its practice.
        (character: '\u{1F335}', where: 'Work by activity, Feb 3, 2026'),
        (character: '\u{1F335}', where: 'Work by activity, Mar 9, 2026'),
        // No date taken: the entry's.
        (character: deer, where: 'Photos, Mar 9, 2026'),
        // The list's name, its entry's line, and the image's page.
        (character: deer, where: 'Supporting documents, Mar 5, 2026'),
        (character: '\u{1F335}', where: 'Supporting documents, Mar 5, 2026'),
        (character: deer, where: 'Supporting documents, Mar 5, 2026'),
      ]);
    });

    test("S06-21 AC2: the property's name counts once, where the form "
        "prints it (Part I): the cover's title and the footers add no "
        "place; when Part I is typed over, the cover's name is a place", () {
      final named = buildYearReport(
        ReportInputs(
          year: 2026,
          property: ReportProperty(
            id: 'property-1',
            name: 'Home $deer Ranch',
            totalAcres: 640,
          ),
          owners: const [ReportOwner(name: 'Pat Smith')],
          accounts: const [ReportAccount(number: 'R-0001')],
          plans: PropertyPlans(
            versions: [reportVersion],
            practicesByVersion: {
              'v1': [brush],
            },
          ),
          form: pwd888,
        ),
        year: 2026,
        today: reportToday,
      );
      final layout = laid(named);
      expect(layout.propertyName, 'Home ? Ranch');
      expect(
        texts(blocksOf(layout, ReportSection.cover)),
        containsAll(['Home ? Ranch']),
      );
      expect(layout.unprintable, isEmpty);
      expect(
        reportUnprintablePlaces(named, fonts: bundledFormFonts()),
        isEmpty,
      );
      // The form counts it, at Part I's tract name.
      final form = layoutForm(
        named.form,
        named.filledForm.printedValues,
        bundledFormFonts(),
      );
      expect(form.unprintable.keys, contains('pwd888.part1.tract_name'));

      // Part I typed over: the cover's name is the only place it prints.
      final typedOver = buildYearReport(
        ReportInputs(
          year: 2026,
          property: ReportProperty(
            id: 'property-1',
            name: 'Home $deer Ranch',
            totalAcres: 640,
          ),
          owners: const [ReportOwner(name: 'Pat Smith')],
          accounts: const [ReportAccount(number: 'R-0001')],
          plans: PropertyPlans(
            versions: [reportVersion],
            practicesByVersion: {
              'v1': [brush],
            },
          ),
          answers: const [
            ReportAnswerInfo(
              fieldKey: 'pwd888.part1.tract_name',
              value: 'Home Ranch',
            ),
          ],
          form: pwd888,
        ),
        year: 2026,
        today: reportToday,
      );
      // The subtitle and the "Property" fact.
      expect(reportUnprintablePlaces(typedOver, fonts: bundledFormFonts()), [
        (character: deer, where: 'Cover and contents'),
        (character: deer, where: 'Cover and contents'),
      ]);
    });

    test('S06-21 AC3: with a character the fonts lack planted in every text '
        'a person can type on S06-12 AC1\'s worst case, the places counted '
        'are exactly where the sections\' blocks print "?"', () {
      final fonts = bundledFormFonts();
      // Nothing of the worst case prints "?" without the planted character.
      final plain = buildYearReport(
        worstCaseInputs(),
        year: 2026,
        today: reportToday,
      );
      final plainLayout = laid(plain);
      expect(texts(plainLayout.blocks).where((t) => t.contains('?')), isEmpty);
      expect(plainLayout.unprintable, isEmpty);

      final report = buildYearReport(
        worstCaseInputs(plant: deer),
        year: 2026,
        today: reportToday,
      );
      final form = layoutForm(
        report.form,
        report.filledForm.printedValues,
        fonts,
      );
      final layout = layoutReport(
        report,
        form: form,
        fonts: fonts,
        appVersion: '0.6.0+7',
      );
      final name = report.cover.propertyName;
      final printedName = printableText(
        name,
        fonts[ReportTextStyle.body.file],
      ).text;
      expect(printedName, startsWith('?'));
      var repeats = 0;
      for (final section in layout.sections) {
        for (final block in section.blocks) {
          final marks = texts([block])
              .fold(0, (n, t) => n + '?'.allMatches(t).length);
          // The cover's repeats of the property's name, which Part I prints.
          if (section.section == ReportSection.cover &&
              texts([block]).contains(printedName)) {
            repeats++;
            expect(block.unprintable, isEmpty);
            continue;
          }
          expect(block.unprintable, hasLength(marks), reason: '$block');
          for (final place in block.unprintable) {
            expect(place.character, deer);
            expect(place.where, startsWith(section.title), reason: '$block');
          }
        }
      }
      // The subtitle and the "Property" fact; Part I counts the name.
      expect(repeats, 2);
      expect(form.unprintable.keys, contains('pwd888.part1.tract_name'));
      expect(layout.propertyName, printedName);
      // Every place of the screen's function is a place of the blocks, and
      // the other way round, in the same order.
      expect(reportUnprintablePlaces(report, fonts: fonts), layout.unprintable);
      final shapes = RegExp(
        r'^(Cover and contents|Summary|'
        r'(Work by activity|Photos|Supporting documents), '
        r'[A-Z][a-z]{2} \d{1,2}, 2026)$',
      );
      for (final place in layout.unprintable) {
        expect(shapes.hasMatch(place.where), isTrue, reason: place.where);
      }
      expect(
        {for (final place in layout.unprintable) place.where.split(',').first},
        {
          'Cover and contents',
          'Summary',
          'Work by activity',
          'Photos',
          'Supporting documents',
        },
      );
    });

    test("S06-21 AC5: on S06-12 AC1's worst case with a character planted "
        'in every typed text, the places are worked out within 1 second, '
        "without the form's pages", () {
      final report = buildYearReport(
        worstCaseInputs(plant: deer),
        year: 2026,
        today: reportToday,
      );
      final fonts = bundledFormFonts();
      // The review works the form out first (its Part I, its advice).
      report.filledForm;
      final clock = Stopwatch()..start();
      final places = reportUnprintablePlaces(report, fonts: fonts);
      clock.stop();
      // ignore: avoid_print
      print(
        'S06-21 AC5: ${places.length} places in '
        '${clock.elapsedMilliseconds} ms',
      );
      expect(places, isNotEmpty);
      expect(clock.elapsed, lessThan(const Duration(seconds: 1)));
    });
  });

  // QA Sprint 6 round 10 (2026-12-11): S06-21 AC3 holds the advice to the
  // PDF, so every text must be checked in the face the renderer prints it
  // in (`pdf_report_sections.dart`'s `_block` and `_footer`). The bundled
  // sans faces have the same characters, so a face mixed up can't show with
  // them; here one face at a time is given Liberation Serif's characters,
  // which lack U+263F, planted in every typed text.
  group('QA S06-21 AC3 (round 10): each text is checked in the face it '
      'prints in', () {
    /// The texts of [block] as the renderer prints them, each with its face.
    List<(String, ReportTextStyle)> printedTexts(ReportBlock block) =>
        switch (block) {
          ReportParagraph(:final text, :final style) => [(text, style)],
          ReportHeading(:final text, :final style) => [(text, style)],
          ReportRow(:final cells, :final style, :final firstStyle) => [
            for (final (i, cell) in cells.indexed)
              (cell, i == 0 ? firstStyle : style),
          ],
          ReportIndexLine(:final title) => [(title, ReportTextStyle.body)],
          ReportPhotoBlock(:final details, :final missingCopyText) => [
            (details, ReportTextStyle.detail),
            (missingCopyText, ReportTextStyle.body),
          ],
          ReportMissingPhoto(:final message, :final details) => [
            (message, ReportTextStyle.body),
            (details, ReportTextStyle.detail),
          ],
          ReportDocumentImage(:final missingCopyText) => [
            (missingCopyText, ReportTextStyle.body),
          ],
          _ => const [],
        };

    test('QA S06-21 AC3 (round 10): the four Liberation Sans faces have the '
        'same characters, and every activity label prints whole in each, so '
        '"Work by activity"\'s activity line checked in the body face, not '
        'the italic one, prints the same', () {
      final fonts = bundledFormFonts();
      final regular = fonts[FormFontFile.sansRegular].codePoints.toSet();
      for (final file in [
        FormFontFile.sansBold,
        FormFontFile.sansItalic,
        FormFontFile.sansBoldItalic,
      ]) {
        expect(fonts[file].codePoints.toSet(), regular, reason: file.fileName);
      }
      for (final style in ReportTextStyle.values) {
        expect(style.file, isNot(FormFontFile.serifRegular), reason: '$style');
      }
      for (final activity in Activity.values) {
        for (final style in ReportTextStyle.values) {
          expect(
            printableText(activity.label, fonts[style.file]).replaced,
            isEmpty,
            reason: '${activity.label} in $style',
          );
        }
      }
    });

    test('QA S06-21 AC3 (round 10): with one face lacking a planted '
        'character, every block prints each text as its own face does, and '
        'keeps one place for each "?" it prints', () {
      const plant = '☿';
      final bundled = bundledFormFonts();
      expect(bundled[FormFontFile.sansRegular].has(plant.runes.single), true);
      expect(bundled[FormFontFile.serifRegular].has(plant.runes.single), false);
      final report = buildYearReport(
        worstCaseInputs(plant: plant),
        year: 2026,
        today: reportToday,
      );
      final form = layoutForm(
        report.form,
        report.filledForm.printedValues,
        bundled,
      );
      ReportLayout layoutIn(FormFonts fonts) =>
          layoutReport(report, form: form, fonts: fonts, appVersion: '0.6.0+7');
      // In the bundled faces the planted character prints everywhere.
      final whole = layoutIn(bundled);
      expect(whole.unprintable, isEmpty);
      final wholeBlocks = whole.blocks.toList();
      for (final block in wholeBlocks) {
        // The helper reads every text the block has.
        expect(
          [for (final (text, _) in printedTexts(block)) text]..sort(),
          [
            ...texts([block]),
          ]..sort(),
          reason: '$block',
        );
      }

      for (final lacking in [
        FormFontFile.sansRegular,
        FormFontFile.sansBold,
        FormFontFile.sansItalic,
      ]) {
        final fonts = FormFonts({
          for (final file in FormFontFile.values)
            file: file == lacking
                ? bundled[FormFontFile.serifRegular]
                : bundled[file],
        });
        final layout = layoutIn(fonts);
        final blocks = layout.blocks.toList();
        expect(blocks, hasLength(wholeBlocks.length));
        final name = report.cover.propertyName;
        var places = 0;
        for (final (i, block) in blocks.indexed) {
          final want = printedTexts(wholeBlocks[i]);
          final got = printedTexts(block);
          expect(got, hasLength(want.length), reason: '$block');
          var marks = 0;
          for (final (k, (text, style)) in got.indexed) {
            expect(style, want[k].$2, reason: '$block');
            expect(
              text,
              printableText(want[k].$1, fonts[style.file]).text,
              reason: '${lacking.name}: $block, text $k in $style',
            );
            marks += '?'.allMatches(text).length;
          }
          // The cover's repeats of the property's name, which Part I counts.
          final repeat = want.any((t) => t.$1 == name);
          expect(
            block.unprintable,
            hasLength(repeat ? 0 : marks),
            reason: '${lacking.name}: $block',
          );
          places += block.unprintable.length;
        }
        expect(
          layout.propertyName,
          printableText(name, fonts[ReportTextStyle.footer.file]).text,
        );
        expect(layout.unprintable, hasLength(places));
        expect(
          reportUnprintablePlaces(report, fonts: fonts),
          layout.unprintable,
          reason: lacking.name,
        );
        // Each face is used for some typed text.
        expect(places, greaterThan(0), reason: lacking.name);
      }
    });
  });
}

/// [length] characters of words, starting with [start].
String longest(int length, [String start = '']) {
  const words =
      'Mesquite and cedar cleared, 42.5 acres; '
      'Supercalifragilisticexpialidocious fences ';
  return (start + words * (length ~/ words.length + 1)).substring(0, length);
}

/// S06-12 AC1's worst case: the longest value in every field, 50 owners and
/// accounts, 10 additional counties, seven activities of three practices,
/// 500 entries (400 planned, 100 unplanned) with 2,000-character notes of
/// several paragraphs, 20 map features of 100-character names each, two
/// captioned photos and a document of 255 characters' name each.
///
/// With [plant] (S06-21 AC3), every text a person can type starts with it
/// in place of its first characters, so none grows longer.
ReportInputs worstCaseInputs({String plant = ''}) {
  String typed(String text) =>
      plant.isEmpty ? text : '$plant${text.substring(plant.length)}';

  final practices = [
    for (final activity in Activity.values)
      for (var i = 0; i < 3; i++)
        planPractice(
          '${activity.name}-$i',
          activity,
          description: typed(longest(200, '${activity.name} $i ')),
          target: 100,
        ),
  ];
  final features = [
    for (var i = 0; i < 20; i++)
      ReportFeature(
        MapFeatureInfo(
          id: 'f$i',
          type: MapFeatureType.feeder,
          name: typed(longest(100, 'Feature $i ')),
          geometry: spot(i),
          placements: [place('f$i-p', null, spot(i))],
        ),
      ),
  ];
  final notes = [
    typed(longest(600, 'First ')),
    typed(longest(600, 'Second ')),
    typed(longest(797, 'Third ')),
  ].join('\n');
  final entries = [
    for (var i = 0; i < 500; i++)
      () {
        final start = DateTime.utc(2026, 1 + i % 8, 1 + i % 28);
        final planned = i < 400;
        final practice = practices[i % practices.length];
        final created = start.add(Duration(hours: 1, minutes: i));
        return ReportEntry(
          info: EntryInfo(
            id: 'e$i',
            practiceKey: planned ? practice.practiceKey : null,
            activity: planned ? practice.activity : Activity.census,
            startDate: start,
            endDate: start.add(const Duration(days: 3)),
            amount: 9999999.99,
            unit: planned ? practice.unit : null,
            description: planned ? null : typed(longest(200, 'Unplanned ')),
          ),
          loggedOn: start.add(const Duration(days: 40)),
          createdAt: created,
          updatedAt: created,
          hours: 9999,
          costCents: 999999999,
          performedBy: typed(longest(100)),
          notes: notes,
          loggedLatitude: 30.5,
          loggedLongitude: -98.5,
          loggedAccuracyM: 5,
          featureIds: [for (final f in features) f.info.id],
        );
      }(),
  ];
  return ReportInputs(
    year: 2026,
    property: ReportProperty(
      id: 'property-1',
      name: typed(longest(100, 'Ranch ')),
      county: typed(longest(100, 'County ')),
      additionalCounties: [
        for (var i = 0; i < 10; i++) typed(longest(100, 'Other county $i ')),
      ],
      totalAcres: 99999999.99,
    ),
    owners: [
      for (var i = 0; i < 50; i++)
        ReportOwner(
          name: typed(longest(100, 'Owner $i ')),
          street: typed(longest(200)),
          city: typed(longest(100)),
          state: typed('TX'),
          zip: typed('12345-6789'),
          phone: typed('512-555-0144'),
        ),
    ],
    accounts: [
      for (var i = 0; i < 50; i++)
        ReportAccount(
          number: typed(longest(30, 'R-$i-')),
          countyName: typed(longest(100, 'County $i ')),
        ),
    ],
    plans: PropertyPlans(
      versions: [reportVersion],
      practicesByVersion: {'v1': practices},
    ),
    entries: entries,
    features: features,
    photos: [
      for (final entry in entries)
        for (var p = 1; p <= 2; p++)
          ReportPhoto(
            id: '${entry.id}-photo$p',
            entryId: entry.id,
            position: p,
            origin: PhotoOrigin.gallery,
            caption: typed(longest(200, 'Caption ${entry.id} $p ')),
            includeInReport: true,
            addedOn: entry.info.startDate,
            location: GeoPoint(30.5, -98.5),
            isOnPhone: p == 1,
          ),
    ],
    documents: [
      for (final entry in entries)
        ReportDocument(
          id: '${entry.id}-doc',
          entryId: entry.id,
          kind: DocumentKind.receipt,
          fileName: '${typed(longest(250, 'Receipt ${entry.id} '))}.jpeg',
          addedOn: entry.info.startDate,
          isOnPhone: true,
        ),
    ],
    form: pwd888,
  );
}

/// The string literals under [folder] (every `.dart` file) that call
/// something "official", in any case, as `path: text`.
List<String> officialTexts(Directory folder) => [
  for (final file in folder.listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart'))
      ...officialTextsIn(file.path, file.readAsStringSync()),
];

/// The string literals of [source] that say "official".
List<String> officialTextsIn(String path, String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final found = <String>[];
  unit.accept(
    _StringParts((text) {
      if (text.toLowerCase().contains('official')) found.add('$path: $text');
    }),
  );
  return found;
}

/// Calls [found] with each piece of literal text: a simple string's value
/// and each literal part of an interpolated one.
final class _StringParts extends RecursiveAstVisitor<void> {
  _StringParts(this.found);

  final void Function(String text) found;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => found(node.value);

  @override
  void visitInterpolationString(InterpolationString node) => found(node.value);
}
