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
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart'
    show CensusKind;
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/place_uses.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart'
    show SymbolChoices;
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_section.dart'
    show CensusReportTexts, harvestOtherMeasuresText;
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/printable_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_map.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/forms/form_fonts.dart';
import '../../../support/placement_helpers.dart';
import '../../../support/report_fixtures.dart';
import '../../../support/report_map_fixtures.dart';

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
ReportWorkEntry markedEntry(
  LoggedSiteStatus site, {
  bool late = false,
  String? who,
  double? hours,
  int? costCents,
  CensusKind? censusKind,
}) {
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
      hours: hours,
      costCents: costCents,
      performedBy: who,
      isLate: late,
      createdAt: start,
      updatedAt: start,
    ),
    censusKind: censusKind,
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

    group('S11-3: details in Work by activity', () {
      final feb3 = DateTime.utc(2026, 2, 3);
      YearReport report({
        String notes = 'Cleared the north pasture.',
        Map<String, Map<String, String>> details = const {},
        bool withQuestions = true,
      }) => reportOf(
        practices: [brush],
        entries: [
          noted(workEntry('e1', feb3, practice: brush, amount: 12), notes),
          workEntry('e2', DateTime.utc(2026, 3, 3), practice: brush),
        ],
        details: details,
        withQuestions: withQuestions,
      );
      List<String> work(YearReport report) => [
        for (final b in blocksOf(laid(report), ReportSection.work)) '$b',
      ];

      test('S11-3: the answers are a paragraph of their own under the '
          "entry's line, before its notes, never a cell; the CSV has the "
          'same text; an entry with none prints as without them', () {
        final with1 = report(
          details: {
            'e1': {
              'brush.method': '["dozer"]',
              'brush.strip_width': '20 ft',
              'laser.angle': '3',
            },
          },
        );
        const text =
            'How was the brush cleared? Dozer. '
            '1 answer from a newer version of the app.';
        final blocks = blocksOf(laid(with1), ReportSection.work);
        final line = blocks.indexWhere(
          (b) => b is ReportParagraph && b.text.startsWith('Feb 3, 2026'),
        );
        expect(
          blocks[line + 1],
          isA<ReportParagraph>()
              .having((p) => p.text, 'text', text)
              .having((p) => p.indent, 'indent', entryIndent)
              .having((p) => p.style, 'style', ReportTextStyle.body),
        );
        expect(
          (blocks[line + 2] as ReportParagraph).text,
          'Cleared the north pasture.',
        );
        expect([for (final b in blocks) ...b.cells], isNot(contains(text)));
        expect(
          [for (final e in with1.exportedEntries) e.details],
          [text, null],
        );
        // Without that one block, the section is as with no answers.
        expect(work(with1)..removeAt(line + 1), work(report()));
      });

      test('S11-3: with no questions file, or only a hidden answer, nothing '
          'is added', () {
        final none = report(
          details: {
            'e1': {'brush.method': '["dozer"]'},
          },
          withQuestions: false,
        );
        expect(work(none), work(report()));
        expect(none.exportedEntries.first.details, isNull);
        final hidden = report(
          details: {
            'e1': {'brush.strip_width': '20 ft'},
          },
        );
        expect(work(hidden), work(report()));
      });

      test('S11-3: a character the fonts lack prints "?" and counts at the '
          "entry's place; a typed line break starts a paragraph", () {
        const deer = '\u{1F98C}';
        final odd = report(
          details: {
            'e1': {
              'brush.method': '["chemical"]',
              'brush.herbicide': '$deer Remedy\nand diesel',
            },
          },
        );
        expect(
          paragraphs(blocksOf(laid(odd), ReportSection.work)),
          containsAllInOrder([
            'How was the brush cleared? Herbicide. Herbicide: ? Remedy',
            'and diesel.',
          ]),
        );
        expect(reportUnprintablePlaces(odd, fonts: bundledFormFonts()), [
          (character: deer, where: 'Work by activity, Feb 3, 2026'),
        ]);
      });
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

    test('S12-4: who did it and the hours, after the amount; a census '
        "record's in its form's word; neither when not given; never the "
        'cost', () {
      String line({
        String? who,
        double? hours,
        int? costCents,
        CensusKind? kind,
      }) => entryLineText(
        markedEntry(
          LoggedSiteStatus.onSite,
          who: who,
          hours: hours,
          costCents: costCents,
          censusKind: kind,
        ),
      );
      const start = 'Feb 3, 2026 – Feb 5, 2026 · Spotlight count · ';
      const end = 'North feeder, Tank · Logged on site';
      expect(
        line(who: ' Pat Smith ', hours: 3.5, costCents: 98765),
        '${start}3 head · Done by Pat Smith · 3.5 hours · $end',
      );
      expect(line(hours: 1), '${start}3 head · 1 hour · $end');
      expect(line(who: 'Pat'), '${start}3 head · Done by Pat · $end');
      expect(line(who: '  ', costCents: 98765), '${start}3 head · $end');
      expect(
        line(who: 'Pat', kind: CensusKind.count),
        contains(' · Observers: Pat · '),
      );
      expect(
        line(who: 'Pat', kind: CensusKind.harvest),
        contains(' · Hunter: Pat · '),
      );
    });

    test('S12-4, D53: it stays a paragraph, which can cross pages, with the '
        'longest name', () {
      final who = 'W' * 100;
      final entry = workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush);
      final report = reportOf(
        practices: [brush],
        entries: [
          ReportEntry(
            info: entry.info,
            loggedOn: entry.loggedOn,
            hours: 2,
            performedBy: who,
            createdAt: entry.createdAt,
            updatedAt: entry.updatedAt,
          ),
        ],
      );
      expect(
        paragraphs(blocksOf(laid(report), ReportSection.work)),
        contains('Feb 3, 2026 · Brush management · Done by $who · 2 hours'),
      );
    });
  });

  group('S13-3: the map page', () {
    List<ReportBlock> mapBlocks(YearReport report, {MapImagery? imagery}) {
      final fonts = bundledFormFonts();
      return blocksOf(
        layoutReport(
          report,
          form: layoutForm(report.form, report.filledForm.printedValues, fonts),
          fonts: fonts,
          appVersion: '0.9.0+1',
          mapImagery: imagery,
        ),
        ReportSection.map,
      );
    }

    List<(String, bool)> legendOf(YearReport report) => [
      for (final item in mapBlocks(
        report,
      ).whereType<ReportMapLegend>().single.items)
        (item.label, item.ringed),
    ];

    test('S13-3: the title, the map, the line for its ground, the legend, '
        'then each place by number: number, name, type, size and work', () {
      final blocks = mapBlocks(ranchReport());
      expect(
        blocks.first,
        isA<ReportHeading>().having(
          (h) => h.text,
          'text',
          'Home Ranch · 2026 map',
        ),
      );
      expect(blocks.whereType<ReportMapFigure>(), hasLength(1));
      expect(
        [for (final row in blocks.whereType<ReportRow>()) row.cells],
        // S13-4 (2026-12-23): each row has its size and work.
        [
          ['1', 'Box 1', MapFeatureType.nestBox.label, 'Work e1: Feb 3'],
          [
            '2',
            'North plot',
            MapFeatureType.foodPlot.label,
            '15.9 acres · No work logged in 2026',
          ],
          [
            '3',
            'Night route',
            MapFeatureType.spotlightRoute.label,
            '0.72 miles · Work e1: Feb 3',
          ],
          [
            '4',
            'Feeder 4',
            MapFeatureType.feeder.label,
            'No work logged in 2026',
          ],
          [
            '5',
            'Main gate',
            MapFeatureType.gate.label,
            'No work logged in 2026',
          ],
        ],
      );
      final figure = blocks.whereType<ReportMapFigure>().single;
      expect(figure.cells, containsAll(['N', '2,000 ft', '1', '5']));
    });

    test('S13-3: in the index as "Map", after the work and the census, '
        'before the photos', () {
      final layout = laid(ranchReport());
      expect(layout.index, contains(ReportSection.map));
      expect(texts(blocksOf(layout, ReportSection.cover)), contains('Map'));
      expect(
        reportOf(boundary: BoundaryReading.readable(ranchBoundary)).sections,
        contains(ReportSection.map),
      );
      expect(laid(reportOf()).index, isNot(contains(ReportSection.map)));
    });

    test("S13-3: the layer's credit under imagery; on a plain ground, the "
        'line that says there was none; never both', () {
      const credit = 'Imagery: Test imagery credit';
      final report = ranchReport();
      final tiles = ranchImagery().tilesFor(report.map!);
      final imagery = texts(mapBlocks(report, imagery: ranchImagery(tiles)));
      expect(imagery, contains(credit));
      expect(imagery, isNot(contains(noImageryText)));
      for (final plain in [
        texts(mapBlocks(report)),
        texts(mapBlocks(report, imagery: ranchImagery())),
      ]) {
        expect(
          plain,
          contains(
            "Aerial imagery wasn't on this phone when this report was "
            'built.',
          ),
        );
        expect(plain, isNot(contains(credit)));
      }
    });

    test('S13-3: the legend names a ring for work logged, gray for none, '
        "the worked places' activities, and the boundary; what isn't on "
        "the map isn't in it", () {
      expect(legendOf(ranchReport(worked: ['box', 'feeder'])), [
        ('Work logged in 2026', true),
        ('No work logged in 2026', false),
        (Activity.supplementalFood.label, true),
        (Activity.supplementalShelter.label, true),
        ('Property boundary', false),
      ]);
      expect(
        legendOf(
          ranchReport(
            worked: ['feeder'],
            places: [ranchPlaces[1]],
            boundary: const BoundaryReading.none(),
          ),
        ),
        [
          ('Work logged in 2026', true),
          (Activity.supplementalFood.label, true),
        ],
      );
      expect(legendOf(ranchReport(places: [], worked: [])), [
        ('Property boundary', false),
      ]);
      final items = mapBlocks(ranchReport(worked: ['feeder']))
          .whereType<ReportMapLegend>()
          .single
          .items;
      expect(
        items.singleWhere((i) => i.label == 'Supplemental food').color,
        activityColor(Activity.supplementalFood),
      );
    });

    test("S13-3: a boundary or a place this version can't read is said", () {
      final blocks = texts(
        mapBlocks(
          ranchReport(
            boundary: const BoundaryReading.unreadable('Circle'),
            places: [
              ranchPlaces.first,
              const ReportFeature(
                MapFeatureInfo(
                  id: 'u',
                  type: MapFeatureType.feeder,
                  name: 'Old feeder',
                  geometry: null,
                  unreadableReason: 'Circle',
                ),
              ),
            ],
          ),
        ),
      );
      expect(
        blocks,
        contains("The property boundary can't be shown in this version."),
      );
      expect(
        blocks,
        containsAllInOrder([
          'Main gate',
          '',
          'Old feeder',
          "Feeder · Shape can't be shown in this version",
        ]),
      );
    });
  });

  group("S13-4: the map's key and the close-ups", () {
    List<ReportBlock> mapBlocks(YearReport report, {MapImagery? imagery}) {
      final fonts = bundledFormFonts();
      return blocksOf(
        layoutReport(
          report,
          form: layoutForm(report.form, report.filledForm.printedValues, fonts),
          fonts: fonts,
          appVersion: '0.9.0+1',
          mapImagery: imagery,
        ),
        ReportSection.map,
      );
    }

    ReportFeature withNotes(ReportFeature place, String notes) => ReportFeature(
      MapFeatureInfo(
        id: place.info.id,
        type: place.info.type,
        name: place.info.name,
        geometry: place.info.geometry,
        activity: place.info.activity,
        notes: notes,
      ),
    );

    test("S13-4: a place's notes, then its photos with their captions, are "
        'under its row and nowhere else', () {
      final report = reportOf(
        practices: [brush],
        features: [
          for (final place in ranchPlaces)
            place.info.id == 'feeder'
                ? withNotes(place, 'Refill from the north gate.\nBy the road.')
                : place,
        ],
        boundary: BoundaryReading.readable(ranchBoundary),
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: [
          photoOf('p1', entryId: 'e1', caption: 'North pile'),
          ReportPhoto(
            id: 'p2',
            featureId: 'feeder',
            position: 1,
            origin: PhotoOrigin.gallery,
            includeInReport: true,
            addedOn: DateTime.utc(2026, 5, 5),
            takenOn: DateTime.utc(2026, 5, 5),
            caption: 'New lid',
            isOnPhone: true,
          ),
          ReportPhoto(
            id: 'p3',
            featureId: 'feeder',
            position: 2,
            origin: PhotoOrigin.gallery,
            includeInReport: true,
            addedOn: DateTime.utc(2026, 5, 6),
            isOnPhone: false,
          ),
        ],
      );
      final blocks = mapBlocks(report).where((b) => b is! ReportGap).toList();
      final row = blocks.indexWhere(
        (b) => b is ReportRow && b.cells.contains('Feeder 4'),
      );
      final under = blocks.sublist(row + 1).takeWhile((b) => b is! ReportRow);
      expect(
        [for (final b in under) b.runtimeType],
        [
          ReportParagraph,
          ReportParagraph,
          ReportPhotoBlock,
          ReportParagraph,
          ReportMissingPhoto,
        ],
      );
      expect(texts(under), [
        'Refill from the north gate.',
        'By the road.',
        'May 5, 2026 · From the gallery',
        "This photo couldn't be added to the report.",
        'New lid',
        "This photo wasn't on the phone that built the report.",
        'May 6, 2026 · From the gallery',
      ]);
      final layout = laid(report);
      final printed = [
        for (final section in layout.sections)
          for (final block in section.blocks)
            if (block is ReportPhotoBlock) block.photoId,
      ];
      expect(printed..sort(), ['p1', 'p2']);
    });

    test('S13-4: a group with no work keeps its line in the key, with no '
        '"see close-up", and adds no page', () {
      final blocks = mapBlocks(
        ranchReport(
          places: [
            for (final (i, east) in [0.3, 0.304, 0.8, 0.804].indexed)
              ranchPlace(
                '$i',
                MapFeatureType.nestBox,
                PointGeometry(ranchPoint(east, 0.5)),
              ),
          ],
          worked: ['3'],
        ),
      );
      expect(
        texts(blocks),
        containsAllInOrder([
          '1, 2: one marker on the map',
          '3, 4: one marker on the map; see close-up 1',
          'Close-up 1: places 3, 4',
        ]),
      );
      expect(blocks.whereType<ReportMapFigure>(), hasLength(2));
    });

    test("S13-4: the pictures' authors are named under the map, before the "
        'key, so their line never has a page to itself', () {
      final printed = texts(
        mapBlocks(ranchReport(places: fortyPlaces(), worked: fortyWorked())),
      );
      final credit = printed.indexWhere((t) => t.startsWith('Map icons by '));
      expect(credit, printed.indexOf(noImageryText) + 1);
    });

    test('S13-4: a feeder filled every week takes one row, with how many '
        'more, and the key says where every entry is', () {
      YearReport weekly(int weeks) => reportOf(
        practices: [brush],
        features: ranchPlaces,
        entries: [
          for (var i = 0; i < weeks; i++)
            workEntry(
              'w$i',
              DateTime.utc(2026, 1, 3 + 7 * i),
              practice: brush,
              featureIds: ['feeder'],
            ),
        ],
      );
      final printed = texts(mapBlocks(weekly(52)));
      expect(printed, contains(endsWith('Jan 24 and 48 more')));
      expect(printed, contains('Work by activity lists every entry.'));
      expect(
        texts(mapBlocks(weekly(4))),
        isNot(contains('Work by activity lists every entry.')),
      );
    });

    test('S13-4: work too long for its cell is a paragraph under the row', () {
      final report = reportOf(
        features: ranchPlaces,
        entries: [
          for (var i = 0; i < 3; i++)
            workEntry(
              'Long${'x' * 60}$i',
              DateTime.utc(2026, 3, 1 + i),
              activity: Activity.census,
              featureIds: ['plot'],
            ),
        ],
      );
      final blocks = mapBlocks(report);
      final row = blocks.indexWhere(
        (b) => b is ReportRow && b.cells.contains('North plot'),
      );
      expect(blocks[row].cells.last, '15.9 acres');
      expect((blocks[row + 1] as ReportParagraph).text, contains('Mar 3'));
    });

    group('S15-11: what a place is used for', () {
      const names = {
        'food_plots_warm_season': 'Warm-season food plots',
        'brush_management': 'Brush management',
      };
      final plots = planPractice(
        'plots',
        Activity.supplementalFood,
        catalogKey: 'food_plots_warm_season',
        description: 'Warm-season food plots',
      );
      final own = planPractice(
        'own',
        Activity.habitatControl,
        description: 'Llano pasture burn',
      );
      YearReport used(
        Map<String, List<String>> places, {
        List<PlannedPracticeInfo>? practices,
        List<ReportEntry> entries = const [],
        int year = 2026,
      }) => reportOf(
        year: year,
        practices: practices ?? [plots, own],
        catalogNames: names,
        features: ranchPlaces,
        boundary: BoundaryReading.readable(ranchBoundary),
        entries: entries,
        placeUses: PlaceUses([
          for (final MapEntry(key: place, value: keys) in places.entries)
            for (final key in keys) (featureId: place, practiceKey: key),
        ]),
      );
      String wordsOf(List<ReportBlock> blocks, String name) => blocks
          .whereType<ReportRow>()
          .singleWhere((row) => row.cells.contains(name))
          .cells
          .last;

      test('S15-11: a place with no work says what it is for; one the '
          "year's plan has no practice for reads as before, and a practice "
          "in the plan's own words is as typed", () {
        final blocks = mapBlocks(
          used({
            'plot': ['plots'],
            'gate': ['own', 'dropped'],
            'box': ['dropped'],
          }),
        );
        expect(
          wordsOf(blocks, 'North plot'),
          '15.9 acres · For warm-season food plots · no work logged in 2026',
        );
        expect(
          wordsOf(blocks, 'Main gate'),
          'For Llano pasture burn · no work logged in 2026',
        );
        expect(wordsOf(blocks, 'Box 1'), 'No work logged in 2026');
        final legend = blocks.whereType<ReportMapLegend>().single;
        expect([
          for (final item in legend.items) item.label,
        ], contains('No work logged in 2026'));
      });

      test('S15-11: work the row already dates is not said twice; with '
          'another use still to do, both are', () {
        final entries = [
          workEntry(
            'e1',
            DateTime.utc(2026, 4, 12),
            practice: plots,
            featureIds: ['plot'],
          ),
        ];
        expect(
          wordsOf(
            mapBlocks(
              used({
                'plot': ['plots'],
              }, entries: entries),
            ),
            'North plot',
          ),
          '15.9 acres · Warm-season food plots: Apr 12',
        );
        expect(
          wordsOf(
            mapBlocks(
              used({
                'plot': ['own', 'plots'],
              }, entries: entries),
            ),
            'North plot',
          ),
          '15.9 acres · For warm-season food plots and Llano pasture burn · '
          'Warm-season food plots: Apr 12',
        );
      });

      test('S15-11: a very long name is a paragraph under the row, as long '
          'work is', () {
        final long = planPractice(
          'long',
          Activity.habitatControl,
          description: 'Clear brush ${'by the old windmill ' * 9}'.trim(),
        );
        final blocks = mapBlocks(
          used(
            {
              'plot': ['long'],
            },
            practices: [long],
          ),
        );
        expect(wordsOf(blocks, 'North plot'), '15.9 acres');
        expect(
          texts(blocks),
          contains('For ${long.description} · no work logged in 2026'),
        );
      });

      test("S15-11: PWD-888's own lines are the same with places used", () {
        final entries = [
          workEntry(
            'e1',
            DateTime.utc(2026, 4, 12),
            practice: plots,
            amount: 2,
            featureIds: ['plot'],
          ),
        ];
        Map<String, String> printed(Map<String, List<String>> uses) =>
            used(uses, entries: entries).filledForm.printedValues;
        final before = printed(const {});
        expect(before, isNotEmpty);
        expect(
          printed({
            for (final place in ranchPlaces) place.info.id: ['plots', 'own'],
          }),
          before,
        );
      });
    });

    test('S13-4: shared markers are said before their places, with the '
        'close-up that shows them; each close-up is on a page of its own '
        'with its map, its credit and its places by number', () {
      final report = ranchReport(places: fortyPlaces(), worked: fortyWorked());
      final map = report.map!;
      final tiles = ranchImagery().tilesFor(map);
      final blocks = mapBlocks(report, imagery: ranchImagery(tiles));
      final printed = texts(blocks);
      for (final marker in map.view.markers.where((m) => m.isShared)) {
        final closeUp = map.closeUpOf(marker);
        expect(
          printed,
          containsAllInOrder([
            '${marker.number}: one marker on the map'
                '${closeUp == null ? '' : '; see close-up ${closeUp.number}'}',
            for (final place in marker.places) ...[
              '${place.number}',
              place.feature.name,
            ],
          ]),
        );
      }
      expect(blocks.whereType<ReportMapFigure>(), hasLength(5));
      expect(
        printed.where((t) => t == 'Imagery: Test imagery credit'),
        hasLength(5),
      );
      final pages = blocks
          .skipWhile((b) => b is! ReportPageBreak || b.unlessFree != null)
          .toList();
      // The first such break is the first close-up's.
      final starts = [
        for (final (i, b) in pages.indexed)
          if (b is ReportPageBreak) i,
      ];
      expect(starts, hasLength(4));
      for (final (i, closeUp) in map.closeUps.indexed) {
        final page = pages.sublist(
          starts[i],
          i == 3 ? pages.length : starts[i + 1],
        );
        expect(
          (page[1] as ReportHeading).text,
          'Close-up ${i + 1}: places ${closeUp.numbers}',
        );
        expect((page[2] as ReportMapFigure).page.view, same(closeUp.view));
        expect(
          texts(page),
          containsAll([
            for (final marker in closeUp.view.markers)
              for (final place in marker.places)
                '${place.number} ${place.feature.name}',
          ]),
        );
      }
      final legend = blocks.whereType<ReportMapLegend>().single.items;
      expect(legend.last, (
        label: 'Places close together',
        color: boundaryColor,
        ringed: false,
        shared: true,
      ));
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
          symbolChoices: SymbolChoices.none,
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
          symbolChoices: SymbolChoices.none,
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
          // The repeats of the property's name, which Part I prints: the
          // cover's, and the map's title (S13-3, 2026-12-23).
          if ((section.section == ReportSection.cover &&
                  texts([block]).contains(printedName)) ||
              texts([block]).contains(mapPageTitle(printedName, 2026))) {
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
      // The subtitle, the "Property" fact and the map's title; Part I
      // counts the name.
      expect(repeats, 3);
      expect(form.unprintable.keys, contains('pwd888.part1.tract_name'));
      expect(layout.propertyName, printedName);
      // Every place of the screen's function is a place of the blocks, and
      // the other way round, in the same order.
      expect(reportUnprintablePlaces(report, fonts: fonts), layout.unprintable);
      // S07-13 AC6 (2026-12-16): the worst case has census records, whose
      // places are "Census" (a route's line, a species' name, a table's
      // rows of the season) and "Census, Aug 12, 2026" (a record's).
      final shapes = RegExp(
        r'^(Cover and contents|Summary|Census|Map|'
        r'(Work by activity|Census|Photos|Supporting documents), '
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
          'Census',
          'Map',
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
          // S13-3: the numbers, the scale and the north arrow in bold.
          ReportMapFigure(:final cells) => [
            for (final cell in cells) (cell, ReportTextStyle.strong),
          ],
          ReportMapLegend(:final cells) => [
            for (final cell in cells) (cell, ReportTextStyle.body),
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
          // The cover's and the map title's repeats of the property's name,
          // which Part I counts.
          final repeat = want.any(
            (t) => t.$1 == name || t.$1 == mapPageTitle(name, 2026),
          );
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

  // S07-13: the Census section laid out (design 6.7; D53).
  group('S07-13 AC3: the Census section\'s five parts, in order', () {
    test('S07-13 AC3: "Census" after "Work by activity" in the sections '
        'and the index, with its spotlight counts (the route\'s line and '
        'where its acres come from, the table of runs with the season\'s '
        'row and last year\'s, the figures and TPWD\'s note with its '
        'source, each run\'s line), its observations (a table for each set '
        'of class labels, then the ratios with daylight observations), '
        'other surveys, harvest records (a table, then the totals) and the '
        'advice with its sources', () {
      final report = fullCensusReport();
      final layout = laid(report);
      // The harvest record's photo is the entry's: in the appendix.
      expect(
        [for (final s in layout.sections) s.section],
        [
          ReportSection.cover,
          ReportSection.summary,
          ReportSection.work,
          ReportSection.census,
          ReportSection.map,
          ReportSection.photos,
        ],
      );
      expect(layout.index, [
        ReportSection.form,
        ...[for (final s in layout.sections) s.section],
      ]);
      final census = layout.sections.singleWhere(
        (s) => s.section == ReportSection.census,
      );
      expect(census.title, 'Census');
      expect(
        texts(blocksOf(layout, ReportSection.cover)),
        contains('Census'),
        reason: "the index's line",
      );
      final blocks = census.blocks;
      expect(
        [for (final b in blocks.whereType<ReportHeading>()) (b.style, b.text)],
        [
          (ReportTextStyle.heading, 'Census'),
          (ReportTextStyle.subheading, 'Spotlight counts'),
          (ReportTextStyle.groupHeading, 'White-tailed deer'),
          (ReportTextStyle.subheading, 'Incidental observations'),
          (ReportTextStyle.groupHeading, 'White-tailed deer'),
          (ReportTextStyle.subheading, 'Other surveys'),
          (ReportTextStyle.subheading, 'Harvest records'),
          (ReportTextStyle.subheading, 'Advice'),
        ],
      );
      final lines = [
        for (final b in blocks)
          if (b is ReportRow)
            b.cells.join(' | ')
          else if (b is ReportParagraph || b is ReportHeading)
            texts([b]).single,
      ];
      expect(lines, [
        'Census',
        'Spotlight counts',
        'North Loop · 7.70 miles · 420.00 visible acres',
        'Entered, in effect from the beginning',
        'White-tailed deer',
        'Date | Time | Bucks | Does | Fawns | Unidentified | Total | Acres '
            'per deer',
        'Aug 12, 2026 | 9:42 PM to 11:52 PM | 4 | 10 | 6 | 8 | 28 | 15.00',
        'Aug 26, 2026 | 10:40 PM to 12:50 AM | 5 | 14 | 8 | 8 | 35 | 12.00',
        'Sep 9, 2026 |  | 5 | 12 | 8 | 2 | 27 | 15.56',
        'Season |  | 14 | 36 | 22 | 18 | 90 | 14.00',
        '2025 season |  | 10 | 28 | 16 | 4 | 58 | 14.48',
        '2026 season · 3 counts · 23.10 miles',
        'Acres per deer: 14.00',
        'Bucks to does: 1 : 2.57 (14 bucks, 36 does)',
        'Fawns per doe: 0.61',
        '2025 season · 2 counts: 14.48 acres per deer; bucks to does 1 : '
            '2.80; 0.57 fawns per doe',
        "TPWD: spotlight counts aren't a reliable way to estimate deer "
            'density on small acreages.',
        'Source: Comprehensive Wildlife Management Planning Guidelines for '
            'the Edwards Plateau and Cross Timbers & Prairies Ecological '
            'Regions: Census (https://tpwd.texas.gov/publications/pwdpubs/'
            'media/pwd_bk_w7000_0788.pdf#page=35)',
        'Aug 12, 2026 · North Loop',
        'Observers: Ana, Pat',
        'Weather: 72 °F · Wind 8 mph S · Cloud cover 20%',
        'Weather notes: Light breeze',
        'Other species: 2 feral hogs',
        'Clear night.',
        'Saw a bobcat.',
        'Aug 26, 2026 · North Loop',
        'Sep 9, 2026 · North Loop',
        'Incidental observations',
        'Date | Observed from | Species | Buck | Doe | Fawn | Unidentified | '
            'Total',
        'Aug 3, 2026 | Feeder | White-tailed deer | 2 | 4 | 3 | 0 | 9',
        'Date | Observed from | Species | Boar | Sow | Piglet | Unidentified '
            '| Total',
        'Aug 3, 2026 | Feeder | Feral hog | 0 | 0 | 0 | 5 | 5',
        'Aug 3, 2026 · Observed from: Feeder',
        'Observers: Lee',
        'White-tailed deer',
        'With daylight observations: bucks to does 1 : 2.50; 0.63 fawns per '
            'doe',
        'Other surveys',
        'Aug 5, 2026 · Stand count at the north feeder',
        'Rio Grande turkey: 3 gobblers (3)',
        'Harvest records',
        'Date | Species | Number | Sex | Age | Weight | Points | Spread | '
            'Hunter',
        'Jan 10, 2026 | White-tailed deer | 1 | Buck | 3.5 years | 142 lb, '
            'field dressed | 4 left, 4 right | 16.25 in | Pat Smith',
        'Feb 1, 2026 | White-tailed deer | 1 | Doe |  |  |  |  | ',
        'Feb 2, 2026 | Mourning dove | 12 |  |  |  |  |  | ',
        'Totals: 12 mourning doves; 2 white-tailed deer (1 buck, 1 doe)',
        'Jan 10, 2026 · White-tailed deer',
        'Shot at Stand 3.',
        'Advice',
        // With daylight observations: 72 + 9 (S07-12's reading, unified).
        '81 white-tailed deer identified. TPWD recommends at least 100 for '
            'the ratios.',
        'Source: Appendix M: Herd Composition: An Essential Element of '
            'White-tailed Deer Population and Harvest Management in Central '
            'Texas (https://tpwd.texas.gov/landwater/land/private/'
            'agricultural_land/epxt2010/Appendix%20M%20Herd%20Composition-%20'
            'An%20Essential%20Element%20of%20White-tailed%20Deer%20Population'
            '%20and%20Harvest%20Management%20in%20Central%20Texas%20.pdf)',
        '1 deer harvested without age, weight or antler data.',
        'Source: Appendix A: Census (Edwards Plateau and Cross Timbers & '
            'Prairies) (https://tpwd.texas.gov/landwater/land/private/'
            'agricultural_land/epxt2010/app_a_census.pdf)',
      ]);
      // The headers are bold; observers, weather notes and notes are
      // paragraphs, never cells (D53).
      final rows = blocks.whereType<ReportRow>().toList();
      expect(rows.first.firstStyle, ReportTextStyle.strong);
      expect(rows.first.style, ReportTextStyle.strong);
      expect(rows[1].style, ReportTextStyle.body);
      final cells = [for (final b in blocks) ...b.cells];
      for (final typed in ['Ana, Pat', 'Light breeze', 'Clear night.']) {
        expect(cells.where((c) => c.contains(typed)), isEmpty);
      }
    });

    test('S07-13 AC3: a part with nothing behind it is left out: a year with '
        'a harvest record alone has "Harvest records" and no other part; '
        'with an observation alone and no deer, no ratios', () {
      final harvest = censusReportOf(
        entries: [censusEntry('h1', DateTime.utc(2026, 2, 2))],
        harvests: [
          harvestOf(
            'h1',
            DateTime.utc(2026, 2, 2),
            speciesKey: mourningDove,
            quantity: 12,
          ),
        ],
      );
      expect(
        [
          for (final b in blocksOf(
            laid(harvest),
            ReportSection.census,
          ).whereType<ReportHeading>())
            b.text,
        ],
        ['Census', 'Harvest records'],
      );
      final observation = censusReportOf(
        entries: [censusEntry('o1', DateTime.utc(2026, 8, 3))],
        surveys: [
          surveyOf(
            'o1',
            DateTime.utc(2026, 8, 3),
            method: CensusMethods.incidental,
            counts: {(coyote, CensusClassKeys.unidentified): 2},
          ),
        ],
      );
      final blocks = blocksOf(laid(observation), ReportSection.census);
      expect(
        [for (final b in blocks.whereType<ReportHeading>()) b.text],
        ['Census', 'Incidental observations'],
      );
      expect(
        [for (final b in blocks.whereType<ReportRow>()) b.cells.join(' | ')],
        [
          'Date | Observed from | Species | Total',
          'Aug 3, 2026 |  | Coyote | 2',
        ],
      );
      // An observation with nothing counted says so.
      final nothing = censusReportOf(
        entries: [censusEntry('o1', DateTime.utc(2026, 8, 3))],
        surveys: [
          surveyOf(
            'o1',
            DateTime.utc(2026, 8, 3),
            method: CensusMethods.incidental,
          ),
        ],
      );
      expect(paragraphs(blocksOf(laid(nothing), ReportSection.census)), [
        'Aug 3, 2026',
        'Nothing counted',
      ]);
    });

    test('S07-13 AC3: a count with no route, one naming two routes, and a '
        'route without acres: "No route" on the first\'s line, the two '
        'routes\' names on the second\'s (D07-6), the reasons in the table, '
        'no note without a figure', () {
      final routes = [
        routeFeature('r1'),
        routeFeature('r2', name: 'Creek Road', first: lineOf(5)),
      ];
      final report = censusReportOf(
        entries: [
          censusEntry('e1', DateTime.utc(2026, 8, 10)),
          censusEntry('e2', DateTime.utc(2026, 8, 11)),
          censusEntry('e3', DateTime.utc(2026, 8, 12)),
        ],
        surveys: [
          surveyOf('e1', DateTime.utc(2026, 8, 10), counts: deer(1, 2, 0)),
          surveyOf(
            'e2',
            DateTime.utc(2026, 8, 11),
            counts: deer(1, 2, 0),
            featureIds: ['r1', 'r2'],
          ),
          surveyOf(
            'e3',
            DateTime.utc(2026, 8, 12),
            counts: deer(1, 2, 0),
            featureIds: ['r1'],
          ),
        ],
        features: routes,
      );
      final blocks = blocksOf(laid(report), ReportSection.census);
      final all = texts(blocks);
      expect(
        all,
        containsAllInOrder([
          'North Loop · 6.89 miles · No visible acres',
          'Date',
          'No route',
          'No route',
          'No visible acres for this route',
          'Season',
          'No visible acres for this route',
          'Aug 10, 2026 · No route',
          'Aug 11, 2026 · North Loop, Creek Road',
          'Aug 12, 2026 · North Loop',
        ]),
      );
      expect(all.where((t) => t.startsWith('TPWD: spotlight')), isEmpty);
    });
  });

  group('S07-13 AC6: every table cell is short; typed text is paragraphs '
      '(D53)', () {
    test('S07-13 AC6: on the worst case with census records, every census '
        'table cell is a date, a number or 100 characters or fewer; a '
        'stored place of 150 characters is a paragraph after its row; every '
        'character of each route name, survey name, species name, '
        'observers, hunter, weather notes and notes is on the pages', () {
      final inputs = worstCaseInputs();
      final report = buildYearReport(inputs, year: 2026, today: reportToday);
      final layout = laid(report);
      final census = blocksOf(layout, ReportSection.census);
      expect(overlongCells(layout.blocks), isEmpty);
      for (final row in census.whereType<ReportRow>()) {
        for (final cell in row.cells) {
          expect(
            cell.characters.length,
            lessThanOrEqualTo(maxTableValueLength),
            reason: cell,
          );
        }
      }
      final all = texts(layout.blocks).join('\n');
      final censusTexts = texts(census).join('\n');
      final long = inputs.surveys
          .singleWhere((s) => s.entryId == 'e401')
          .survey
          .observedFrom!;
      expect(long.characters.length, 150);
      expect(paragraphs(census), contains('Observed from: $long'));
      for (final survey in inputs.surveys.where((s) => s.date.year == 2026)) {
        final row = survey.survey;
        for (final line in row.weatherNotes!.split('\n')) {
          expect(censusTexts.contains(line), isTrue, reason: line);
        }
        if (row.methodName case final name?) {
          expect(censusTexts.contains(name), isTrue, reason: name);
        }
      }
      for (final entry in inputs.entries.skip(400)) {
        expect(censusTexts.contains(entry.performedBy!), isTrue);
        for (final line in entry.notes!.split('\n')) {
          expect(censusTexts.contains(line.trim()), isTrue, reason: entry.id);
        }
      }
      final route = inputs.features.last.info.name;
      expect(route.characters.length, 100);
      expect(censusTexts.contains(route), isTrue);
      final own = inputs.propertySpecies.single.name!;
      expect(own.characters.length, 60);
      expect(censusTexts.contains(own), isTrue);
      expect(all.contains(longest(200, 'Unplanned ')), isTrue);
      expect(report.census!.runs, hasLength(25));
      expect(report.census!.lastYearRuns, hasLength(10));
      expect(report.census!.harvests, hasLength(25));
      // S07-28 AC5: what a harvest row doesn't hold (the beams, bases and
      // gross score at their longest, "Lactating", the age class beside the
      // years, and the 100-character unknown key) prints under it, every
      // character on the pages.
      expect(worstMeasureKey.characters.length, 100);
      final censusParagraphs = paragraphs(census);
      for (final record in report.census!.harvests) {
        final others = harvestOtherMeasuresText(record)!;
        expect(others, contains('Gross score: 500 in'));
        expect(others, contains('Main beam left: 99.999 in'));
        expect(others, contains('Lactating: Yes'));
        expect(others, contains('$worstMeasureKey: 10.5'));
        expect(censusParagraphs, contains(others));
      }
    });
  });

  group('S07-13 AC7: a census entry in "Work by activity"', () {
    test('S07-13 AC7: its line ends "See Census."; a census entry with no '
        'record doesn\'t; its thumbnails stay under it', () {
      final report = fullCensusReport();
      final work = blocksOf(laid(report), ReportSection.work);
      final lines = paragraphs(work);
      expect(
        lines,
        // S12-4 (2026-12-23): who did it is on the line, before the map
        // features; it still ends "See Census."
        contains(
          'Aug 12, 2026 · Census e1 · Observers: Ana, Pat · North Loop · '
          'See Census.',
        ),
      );
      expect(
        lines,
        contains('Jan 10, 2026 · Census h1 · Hunter: Pat Smith · See Census.'),
      );
      expect(lines, contains('Mar 3, 2026 · Census plain'));
      final at = work.indexWhere(
        (b) =>
            b is ReportParagraph &&
            b.text ==
                'Jan 10, 2026 · Census h1 · Hunter: Pat Smith · See Census.',
      );
      expect(work.skip(at + 1).whereType<ReportThumbnails>().first.photoIds, [
        'harvest-photo',
      ]);
      expect(
        entryLineText(markedEntry(LoggedSiteStatus.onSite)),
        isNot(endsWith('See Census.')),
      );
    });
  });

  group("S07-28: what a harvest row doesn't hold, under it", () {
    test("S07-28 AC1, AC2, AC4: under the record's date and species, one "
        'block before its notes: the beams, bases and gross score of a '
        'buck; a doe\'s "Lactating: Yes"; nothing for a record the row '
        'holds whole', () {
      DateTime d(int month, int day) => DateTime.utc(2026, month, day);
      final report = censusReportOf(
        entries: [
          censusEntry('h1', d(1, 10), notes: 'Shot at Stand 3.'),
          censusEntry('h2', d(2, 1)),
          censusEntry('h3', d(2, 2)),
        ],
        harvests: [
          harvestOf(
            'h1',
            d(1, 10),
            sex: HarvestSexes.male,
            ageYears: 3.5,
            weightLb: 142,
            measures: const {
              HarvestMeasureKeys.pointsLeft: 4,
              HarvestMeasureKeys.insideSpreadIn: 16.25,
              HarvestMeasureKeys.mainBeamLeftIn: 18.5,
              HarvestMeasureKeys.mainBeamRightIn: 18.25,
              HarvestMeasureKeys.baseLeftIn: 4.5,
              HarvestMeasureKeys.baseRightIn: 4.625,
              HarvestMeasureKeys.grossScoreIn: 142.625,
            },
          ),
          harvestOf('h2', d(2, 1), sex: HarvestSexes.female, lactating: true),
          harvestOf('h3', d(2, 2), speciesKey: mourningDove, quantity: 12),
        ],
      );
      final blocks = blocksOf(laid(report), ReportSection.census);
      final totals = blocks.indexWhere(
        (b) => b is ReportParagraph && b.text.startsWith('Totals: '),
      );
      final advice = blocks.indexWhere(
        (b) => b is ReportHeading && b.text == CensusReportTexts.advice,
      );
      final after = blocks
          .sublist(totals + 1, advice < 0 ? blocks.length : advice)
          .whereType<ReportParagraph>();
      expect(
        [for (final p in after) (p.text, p.style, p.indent)],
        [
          ('Jan 10, 2026 · White-tailed deer', ReportTextStyle.strong, 0.0),
          (
            'Main beam left: 18.5 in · Main beam right: 18.25 in · Base '
                'circumference left: 4.5 in · Base circumference right: 4.625 '
                'in · Gross score: 142.625 in',
            ReportTextStyle.body,
            entryIndent,
          ),
          ('Shot at Stand 3.', ReportTextStyle.body, entryIndent),
          ('Feb 1, 2026 · White-tailed deer', ReportTextStyle.strong, 0.0),
          ('Lactating: Yes', ReportTextStyle.body, entryIndent),
        ],
      );
      // The table keeps its columns; the block is a paragraph, never a cell.
      final rows = blocks.whereType<ReportRow>().toList();
      expect(rows.first.cells, CensusReportTexts.harvestHeaders);
      expect(
        [for (final r in rows) ...r.cells].where((c) => c.contains('beam')),
        isEmpty,
      );
    });
  });

  group("S07-13 AC10: the footers' place is checked too", () {
    test('S07-13 AC10: in `_ReportLayouter.run`, the assert that every '
        'replaced character is in a block comes after the footers\' `_p(…, '
        'repeat: true)` (v0.6.0 observation 29; a scan)', () {
      final source = File('lib/core/domain/report/report_layout.dart')
          .readAsStringSync();
      final unit = parseString(content: source, throwIfDiagnostics: false).unit;
      final layouter = unit.declarations
          .whereType<ClassDeclaration>()
          .singleWhere((c) => c.namePart.typeName.lexeme == '_ReportLayouter');
      final run = layouter.body.childEntities
          .whereType<MethodDeclaration>()
          .singleWhere((m) => m.name.lexeme == 'run');
      final found = _RunParts();
      run.accept(found);
      expect(found.asserts, hasLength(1));
      expect(found.asserts.single.toSource(), contains('_pending.isEmpty'));
      expect(found.footers, hasLength(1), reason: "the footers' _p");
      expect(
        found.asserts.single.offset,
        greaterThan(found.footers.single.offset),
      );
    });
  });
}

/// S07-13 AC3's report: three counts of North Loop (Example B's), two of
/// last year's, an observation, another survey, three harvest records with
/// a photo, and a census entry with no record.
YearReport fullCensusReport() {
  DateTime d(int year, int month, int day) => DateTime.utc(year, month, day);
  const r = ['r1'];
  return censusReportOf(
    entries: [
      censusEntry(
        'e1',
        d(2026, 8, 12),
        observers: 'Ana, Pat',
        notes: 'Clear night.\nSaw a bobcat.',
        featureIds: r,
      ),
      censusEntry('e2', d(2026, 8, 26), featureIds: r),
      censusEntry('e3', d(2026, 9, 9), featureIds: r),
      censusEntry('o1', d(2026, 8, 3), observers: 'Lee'),
      censusEntry('x1', d(2026, 8, 5)),
      censusEntry(
        'h1',
        d(2026, 1, 10),
        observers: 'Pat Smith',
        notes: 'Shot at Stand 3.',
      ),
      censusEntry('h2', d(2026, 2, 1)),
      censusEntry('h3', d(2026, 2, 2)),
      censusEntry('plain', d(2026, 3, 3)),
    ],
    surveys: [
      surveyOf(
        'e1',
        d(2026, 8, 12),
        counts: {
          ...deer(4, 10, 6, 8),
          (feralHog, CensusClassKeys.unidentified): 2,
        },
        featureIds: r,
        startMinute: 21 * 60 + 42,
        endMinute: 23 * 60 + 52,
        temperatureF: 72,
        windMph: 8,
        windDirection: 'S',
        cloudCoverPct: 20,
        weatherNotes: 'Light breeze',
      ),
      surveyOf(
        'e2',
        d(2026, 8, 26),
        counts: deer(5, 14, 8, 8),
        featureIds: r,
        startMinute: 22 * 60 + 40,
        endMinute: 50,
      ),
      surveyOf('e3', d(2026, 9, 9), counts: deer(5, 12, 8, 2), featureIds: r),
      surveyOf('f1', d(2025, 8, 20), counts: deer(5, 14, 8, 3), featureIds: r),
      surveyOf('f2', d(2025, 9, 3), counts: deer(5, 14, 8, 1), featureIds: r),
      surveyOf(
        'o1',
        d(2026, 8, 3),
        method: CensusMethods.incidental,
        observedFrom: ObservedFromWords.feeder,
        counts: {...deer(2, 4, 3), (feralHog, CensusClassKeys.unidentified): 5},
      ),
      surveyOf(
        'x1',
        d(2026, 8, 5),
        method: CensusMethods.custom,
        methodName: 'Stand count at the north feeder',
        counts: {('rio_grande_turkey', CensusClassKeys.adultMale): 3},
      ),
    ],
    harvests: [
      harvestOf(
        'h1',
        d(2026, 1, 10),
        sex: HarvestSexes.male,
        ageYears: 3.5,
        weightLb: 142,
        weightKind: WeightKinds.fieldDressed,
        measures: const {
          HarvestMeasureKeys.pointsLeft: 4,
          HarvestMeasureKeys.pointsRight: 4,
          HarvestMeasureKeys.insideSpreadIn: 16.25,
        },
      ),
      harvestOf('h2', d(2026, 2, 1), sex: HarvestSexes.female),
      harvestOf('h3', d(2026, 2, 2), speciesKey: mourningDove, quantity: 12),
    ],
    features: [routeFeature('r1')],
    measurements: {
      'r1': [measurementOf('m1', acres: 420, miles: 7.7)],
    },
    photos: [
      ReportPhoto(
        id: 'harvest-photo',
        entryId: 'h1',
        position: 1,
        origin: PhotoOrigin.camera,
        includeInReport: true,
        addedOn: d(2026, 1, 10),
        isOnPhone: true,
      ),
    ],
  );
}

/// The `assert`s and the footers' `_p(…, repeat: true)` calls of a method.
final class _RunParts extends RecursiveAstVisitor<void> {
  final asserts = <AssertStatement>[];
  final footers = <MethodInvocation>[];

  @override
  void visitAssertStatement(AssertStatement node) {
    asserts.add(node);
    super.visitAssertStatement(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final repeat = node.argumentList.arguments.whereType<NamedArgument>().any(
      (a) => a.name.lexeme == 'repeat',
    );
    if (node.methodName.name == '_p' && repeat) footers.add(node);
    super.visitMethodInvocation(node);
  }
}

/// The worst case's route and its property's own species (S07-13 AC6).
const worstRouteId = 'route';

/// A measure key this build doesn't know, at 100 characters (S07-28 AC5).
final worstMeasureKey = longest(100, 'beard_length_in ');
const worstSpeciesKey = 'custom.00000000-0000-4000-8000-000000000001';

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
/// S07-13 AC6 (2026-12-16): the 100 unplanned entries are census records,
/// each field at its longest or its widest value: 25 spotlight counts on a
/// route of a 100-character name (with 10 of last year's), 25
/// observations (one with a 150-character stored place this build doesn't
/// know), 25 other surveys of 100-character names, 25 harvest records of
/// 999 animals; 200-character weather notes; counts of 9,999 of each class
/// of white-tailed deer, feral hogs and a property's own species of a
/// 60-character name.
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
  final routeId = worstRouteId;
  final route = routeFeature(
    routeId,
    name: typed(longest(100, 'Route ')),
    first: lineOf(10),
  );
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
          featureIds: [
            for (final f in features) f.info.id,
            if (i >= 400 && i % 4 == 0) routeId,
          ],
        );
      }(),
  ];
  // S07-13 AC6: the 100 unplanned entries' census records.
  final ownSpecies = PropertySpeciesChoice(
    key: worstSpeciesKey,
    name: typed(longest(60, 'Species ')),
    group: 'other',
  );
  final widest = {
    ...deer(9999, 9999, 9999, 9999),
    (feralHog, CensusClassKeys.unidentified): 9999,
    (worstSpeciesKey, CensusClassKeys.unidentified): 9999,
  };
  final weatherNotes = typed(longest(200, 'Weather '))
      .replaceRange(100, 101, '\n');
  final census = [
    for (final entry in entries.skip(400))
      (entry, int.parse(entry.id.substring(1)) % 4),
  ];
  final surveys = [
    for (final (entry, kind) in census)
      if (kind < 3)
        surveyOf(
          entry.id,
          entry.info.startDate,
          method: switch (kind) {
            0 => CensusMethods.spotlight,
            1 => CensusMethods.incidental,
            _ => CensusMethods.custom,
          },
          counts: widest,
          featureIds: entry.featureIds,
          startMinute: 1439,
          endMinute: 1438,
          methodName: kind == 2 ? typed(longest(100, 'Survey ')) : null,
          observedFrom: kind != 1
              ? null
              : entry.id == 'e401'
              ? typed(longest(150, 'treeStand '))
              : 'other',
          temperatureF: -60,
          windMph: 200,
          windDirection: 'variable',
          cloudCoverPct: 100,
          weatherNotes: weatherNotes,
        ),
    for (var i = 0; i < 10; i++)
      surveyOf(
        'last$i',
        DateTime.utc(2025, 8, 1 + i),
        counts: widest,
        featureIds: [routeId],
      ),
  ];
  final harvests = [
    for (final (entry, kind) in census)
      if (kind == 3)
        harvestOf(
          entry.id,
          entry.info.startDate,
          speciesKey: entry.id.endsWith('3') ? whitetail : worstSpeciesKey,
          quantity: 999,
          sex: HarvestSexes.male,
          ageYears: 40,
          ageClass: AgeClasses.juvenile,
          weightLb: 3000,
          weightKind: WeightKinds.fieldDressed,
          lactating: true,
          measures: {
            HarvestMeasureKeys.pointsLeft: 50,
            HarvestMeasureKeys.pointsRight: 50,
            for (final key in HarvestMeasureKeys.all.skip(2)) key: 99.999,
            HarvestMeasureKeys.grossScoreIn: 500,
            // S07-28 AC5: a measure this build doesn't know, its key at
            // 100 characters.
            worstMeasureKey: 10.5,
          },
        ),
  ];
  return ReportInputs(
    symbolChoices: SymbolChoices.none,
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
    features: [...features, route],
    surveys: surveys,
    harvests: harvests,
    measurements: {
      routeId: [
        measurementOf('m1', acres: 999999.99, miles: 999.99),
        measurementOf(
          'm2',
          from: '2026-01-01',
          readings: '[${List.filled(78, '[999, 999]').join(', ')}]',
          miles: 999.99,
          order: 1,
        ),
      ],
    },
    species: bundledSpecies,
    propertySpecies: [ownSpecies],
    references: bundledReportReferences,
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
