// S06-6 AC8: "Before you build", one Advice for each case of design 6.10's
// list, with the texts of "Texts and labels" (core/domain/report/
// report_advice.dart; NFR-15, D55). One test per case; none blocks.
// S06-21 AC1, AC2: "Characters that won't print" names the evidence
// sections' places after the form's. S07-13 AC9: the census advice that
// applies to the year is in the list too, with its sources.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart'
    show SymbolChoices;
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/printable_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/forms/form_fonts.dart';
import '../../../support/report_fixtures.dart';

DateTime _d(int month, int day, [int year = 2026]) =>
    DateTime.utc(year, month, day);

String _k(String key) => 'pwd888.$key';

const revisionText =
    "These pages are the app's copy of TPWD's form PWD 888-W7000 (07/08), "
    "not TPWD's file. Check with your appraisal district that it accepts "
    'them.';

/// S10-6: what the gully work of the documents' tests leaves blank.
const gullyMissing =
    'Work you logged is missing details on 2 lines of the form.';

final brush = planPractice(
  'brush',
  Activity.habitatControl,
  catalogKey: 'brush_management',
  target: 60,
);
final gully = planPractice(
  'gully',
  Activity.erosionControl,
  catalogKey: 'gully_shaping',
  order: 1,
);
final hogs = planPractice(
  'hogs',
  Activity.predatorControl,
  catalogKey: 'feral_hog_control',
  order: 2,
);
final fence = planPractice(
  'fence',
  Activity.supplementalShelter,
  catalogKey: 'fence_line_management',
  order: 3,
);

/// Three activities met (gully, hogs and fence marked done), owner,
/// account and county set: only the revision's note.
YearReport quietReport({
  Map<String, String?> answers = const {},
  Map<String, int> copiedFrom = const {},
  List<ReportOwner>? owners,
  List<ReportPhoto> photos = const [],
  List<ReportDocument> documents = const [],
  int year = 2026,
}) => reportOf(
  practices: [brush, gully, hogs, fence],
  completions: [
    for (final key in ['gully', 'hogs', 'fence'])
      CompletionInfo(practiceKey: key, year: year),
  ],
  answers: answers,
  copiedFrom: copiedFrom,
  owners: owners ?? const [ReportOwner(name: 'Pat Smith')],
  photos: photos,
  documents: documents,
  year: year,
);

List<String> _texts(List<Advice> advice) => [for (final a in advice) a.text];

void main() {
  test('S06-6 AC8: with nothing to say, the list is the revision note '
      'alone, last and always', () {
    final advice = reportAdvice(quietReport(), today: reportToday);
    expect(advice, [const Advice.note(revisionText)]);
  });

  test('S06-6 AC8: 3 of 7 not met for the year: sourced, the 3-of-7 rule', () {
    final report = reportOf(
      practices: [brush, gully],
      completions: const [CompletionInfo(practiceKey: 'gully', year: 2026)],
    );
    final advice = reportAdvice(report, today: reportToday);
    expect(
      advice.first,
      const Advice.sourced(
        '1 of 7 activities is met for 2026. At least 3 are needed.',
        referenceId: ReferenceIds.threeOfSevenRule,
      ),
    );
    final two = reportOf(
      practices: [brush, gully, hogs],
      completions: const [
        CompletionInfo(practiceKey: 'gully', year: 2026),
        CompletionInfo(practiceKey: 'hogs', year: 2026),
      ],
    );
    expect(
      _texts(reportAdvice(two, today: reportToday)),
      contains('2 of 7 activities are met for 2026. At least 3 are needed.'),
    );
  });

  test('S06-6 AC8: fewer than three boxes checked in Part II: sourced, the '
      '3-of-7 rule', () {
    final report = quietReport(
      answers: {
        _k('part2.erosion_control'): answerNo,
        _k('part2.predator_control'): answerNo,
      },
    );
    final advice = reportAdvice(report, today: reportToday);
    expect(
      advice,
      contains(
        const Advice.sourced(
          'Only 1 activity is checked in Part II. At least 3 are needed.',
          referenceId: ReferenceIds.threeOfSevenRule,
        ),
      ),
    );
    final two = quietReport(answers: {_k('part2.erosion_control'): answerNo});
    expect(
      _texts(reportAdvice(two, today: reportToday)),
      contains(
        'Only 2 activities are checked in Part II. At least 3 are '
        'needed.',
      ),
    );
  });

  test('S06-6 AC8: a checked activity that isn\'t Met: a Recommendation '
      'based on the 3-of-7 rule', () {
    final report = reportOf(
      practices: [brush, gully, hogs, fence],
      entries: [workEntry('g1', _d(4, 1), practice: gully)],
      completions: const [
        CompletionInfo(practiceKey: 'hogs', year: 2026),
        CompletionInfo(practiceKey: 'fence', year: 2026),
        CompletionInfo(practiceKey: 'brush', year: 2026),
      ],
    );
    final advice = reportAdvice(report, today: reportToday);
    expect(
      advice,
      contains(
        // S08-11 A2 (2026-12-21): the tick, not the user: "ticked on the
        // form but not finished yet".
        const Advice.recommendation(
          'Erosion control is ticked on the form but not finished yet. The '
          "form will show it as done. Untick it if you won't finish it.",
          referenceId: ReferenceIds.threeOfSevenRule,
        ),
      ),
    );
    // Brush has a target, so its mark doesn't count: Not started, and
    // unchecked, so nothing is said of it.
    expect(_texts(advice).where((t) => t.contains('Habitat')), isEmpty);
  });

  test('S06-6 AC8: no plan in effect: a Recommendation', () {
    final advice = reportAdvice(reportOf(withPlan: false), today: reportToday);
    expect(
      advice,
      contains(
        const Advice.recommendation(
          "No plan was in effect in 2026, so the form can't be checked "
          'against one.',
        ),
      ),
    );
    expect(_texts(advice).where((t) => t.contains('of 7 activities')), isEmpty);
  });

  test('S06-6 AC8: an empty Part I line: a note for each, with what to do', () {
    final report = reportOf(
      practices: [brush, gully, hogs, fence],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
      owners: const [],
      accounts: const [],
      county: null,
    );
    expect(_texts(reportAdvice(report, today: reportToday)), [
      "Part I has no owner's name. Add it in Property details, or type it "
          'here.',
      'Part I has no account number. Add it in Property details, or type it '
          'here.',
      'Part I has no county. Add it in Property details, or type it here.',
      revisionText,
    ]);
    // A line typed on the form is not empty.
    final typed = reportOf(
      practices: [brush, gully, hogs, fence],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
      accounts: const [],
      answers: {_k('part1.account_number'): 'R-77'},
    );
    expect(_texts(reportAdvice(typed, today: reportToday)), [revisionText]);
  });

  test('S06-6 AC8: owners with different mailing addresses: a note naming '
      'each owner whose address isn\'t on the form', () {
    final report = quietReport(
      owners: const [
        ReportOwner(name: 'Lee Smith', street: '1 Main St', city: 'Anytown'),
        ReportOwner(name: 'Pat Smith', street: '9 Elm St', city: 'Anytown'),
        ReportOwner(name: 'Sam Smith', street: '1 main st', city: 'Anytown'),
        ReportOwner(name: 'Kim Smith'),
      ],
    );
    expect(_texts(reportAdvice(report, today: reportToday)), [
      "The form has room for one mailing address. Pat Smith's address isn't "
          'on it.',
      revisionText,
    ]);
  });

  test("S06-6 AC8: a past year: owner and property details are today's", () {
    final report = quietReport(year: 2024);
    expect(
      reportAdvice(report, today: reportToday),
      contains(
        const Advice.note(
          "Owner and property details are today's. Change a line here if it "
          'was different in 2024.',
        ),
      ),
    );
    expect(
      _texts(reportAdvice(quietReport(), today: reportToday)),
      isNot(contains(contains("today's"))),
    );
  });

  test(
    'S06-6 AC8: copied answers not looked at: how many, from which year',
    () {
      final keys = [
        _k('part3.member'),
        _k('part3.association_name'),
        _k('habitat.brush_management.mechanical.grubber'),
        _k('habitat.brush_management.chemical.kind'),
      ];
      final four = quietReport(
        answers: {
          keys[0]: 'yes',
          keys[1]: 'Hill Country Co-op',
          keys[2]: answerYes,
          keys[3]: 'Picloram',
        },
        copiedFrom: {for (final key in keys) key: 2025},
      );
      expect(
        reportAdvice(four, today: reportToday),
        contains(
          const Advice.note(
            "4 answers copied from 2025 haven't been looked at.",
          ),
        ),
      );
      final one = quietReport(
        answers: {keys[0]: 'yes', keys[1]: 'Kept'},
        copiedFrom: {keys[0]: 2025},
      );
      expect(
        _texts(reportAdvice(one, today: reportToday)),
        contains("1 answer copied from 2025 hasn't been looked at."),
      );
    },
  );

  test('S06-6 AC8: a practice that could go under several items, while no '
      'candidate is answered yes: a note', () {
    final riparian = planPractice(
      'riparian',
      Activity.habitatControl,
      catalogKey: 'riparian_wetland_management',
      description: 'Riparian and wetland management',
      order: 9,
    );
    final report = reportOf(
      practices: [brush, gully, hogs, fence, riparian],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
    );
    const text =
        'Your plan\'s "Riparian and wetland management" could go under more '
        'than one item. Choose where it goes in Part IV.';
    expect(
      reportAdvice(report, today: reportToday),
      contains(const Advice.note(text)),
    );
    final placed = reportOf(
      practices: [brush, gully, hogs, fence, riparian],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
      answers: {
        itemForKey(
          pwd888,
          'riparian_wetland_management',
          'habitat.wetland_enhancement',
        ): answerYes,
      },
    );
    expect(
      _texts(reportAdvice(placed, today: reportToday)),
      isNot(contains(text)),
    );
  });

  test("S06-6 AC8: photos that aren't on this phone: a note", () {
    final entry = workEntry('g1', _d(4, 1), practice: gully);
    ReportPhoto photo(String id, {required bool onPhone}) => ReportPhoto(
      id: id,
      entryId: 'g1',
      position: 1,
      origin: null,
      includeInReport: true,
      addedOn: _d(4, 1),
      isOnPhone: onPhone,
    );
    YearReport withPhotos(List<ReportPhoto> photos) => reportOf(
      practices: [brush, gully, hogs, fence],
      entries: [entry],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
      photos: photos,
    );
    expect(
      reportAdvice(
        withPhotos([
          photo('a', onPhone: false),
          photo('b', onPhone: false),
          photo('c', onPhone: false),
          photo('d', onPhone: true),
        ]),
        today: reportToday,
      ),
      contains(
        const Advice.note(
          "3 photos aren't on this phone. They print as a box with their "
          'caption.',
        ),
      ),
    );
    expect(
      _texts(
        reportAdvice(
          withPhotos([photo('a', onPhone: false)]),
          today: reportToday,
        ),
      ),
      contains(
        "1 photo isn't on this phone. It prints as a box with its "
        'caption.',
      ),
    );
  });

  test("S06-6 AC8: documents that aren't on this phone, or can't go into "
      'the PDF: a note each', () {
    final entry = workEntry('g1', _d(4, 1), practice: gully);
    ReportDocument document(String id, String name, {bool onPhone = true}) =>
        ReportDocument(
          id: id,
          entryId: 'g1',
          kind: DocumentKind.receipt,
          fileName: name,
          addedOn: _d(4, 1),
          isOnPhone: onPhone,
        );
    final report = reportOf(
      practices: [brush, gully, hogs, fence],
      entries: [entry],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
      documents: [
        document('d1', 'a.pdf', onPhone: false),
        document('d2', 'b.jpg', onPhone: false),
        document('d3', 'c.pdf'),
        document('d4', 'd.docx'),
        document('d5', 'e.jpg'),
      ],
    );
    expect(_texts(reportAdvice(report, today: reportToday)), [
      // S10-6 (2026-12-22): the gully's seed mix and total acres.
      gullyMissing,
      "2 documents aren't on this phone and will only be listed.",
      "2 documents can't be put into the PDF and will be listed as \"Sent "
          'separately".',
      revisionText,
    ]);
    final one = reportOf(
      practices: [brush, gully, hogs, fence],
      entries: [entry],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
      documents: [
        document('d1', 'a.pdf', onPhone: false),
        document('d3', 'c.pdf'),
      ],
    );
    expect(_texts(reportAdvice(one, today: reportToday)), [
      // S10-6 (2026-12-22): the gully's seed mix and total acres.
      gullyMissing,
      "1 document isn't on this phone and will only be listed.",
      "1 document can't be put into the PDF and will be listed as \"Sent "
          'separately".',
      revisionText,
    ]);
  });

  test('S06-15 AC8: with PDFs put in, the advice counts only the documents '
      'that still can\'t go into the PDF; with no PDF reader, the PDFs '
      'too, as built', () {
    final entry = workEntry('g1', _d(4, 1), practice: gully);
    ReportDocument document(String id, String name, {bool onPhone = true}) =>
        ReportDocument(
          id: id,
          entryId: 'g1',
          kind: DocumentKind.receipt,
          fileName: name,
          addedOn: _d(4, 1),
          isOnPhone: onPhone,
        );
    YearReport yearWith(List<ReportDocument> documents) => reportOf(
      practices: [brush, gully, hogs, fence],
      entries: [entry],
      completions: [
        for (final key in ['gully', 'hogs', 'fence'])
          CompletionInfo(practiceKey: key, year: 2026),
      ],
      documents: documents,
    );
    final mixed = yearWith([
      document('d1', 'receipt.pdf'),
      document('d2', 'invoice.pdf'),
      document('d3', 'letter.docx'),
      document('d4', 'notes.rtf'),
      document('d5', 'page.jpg'),
    ]);
    expect(_texts(reportAdvice(mixed, today: reportToday, pdfsGoIn: true)), [
      // S10-6 (2026-12-22): the gully's seed mix and total acres.
      gullyMissing,
      "2 documents can't be put into the PDF and will be listed as \"Sent "
          'separately".',
      revisionText,
    ]);
    // With no PDF reader (NoPdfPages), as built: the two PDFs too.
    expect(_texts(reportAdvice(mixed, today: reportToday)), [
      // S10-6 (2026-12-22): the gully's seed mix and total acres.
      gullyMissing,
      "4 documents can't be put into the PDF and will be listed as \"Sent "
          'separately".',
      revisionText,
    ]);
    final onlyPdfs = yearWith([
      document('d1', 'receipt.pdf'),
      document('d2', 'invoice.pdf'),
    ]);
    expect(_texts(reportAdvice(onlyPdfs, today: reportToday, pdfsGoIn: true)), [
      // S10-6 (2026-12-22): the gully's seed mix and total acres.
      gullyMissing,
      revisionText,
    ]);
    // A document not on this phone, a PDF or not, is counted by its own
    // note alone.
    final away = yearWith([
      document('d1', 'receipt.pdf', onPhone: false),
      document('d3', 'letter.docx', onPhone: false),
      document('d2', 'invoice.pdf'),
    ]);
    for (final pdfsGoIn in [true, false]) {
      expect(
        _texts(reportAdvice(away, today: reportToday, pdfsGoIn: pdfsGoIn)),
        [
          // S10-6 (2026-12-22): the gully's seed mix and total acres.
          gullyMissing,
          "2 documents aren't on this phone and will only be listed.",
          if (!pdfsGoIn)
            "1 document can't be put into the PDF and will be listed as "
                '"Sent separately".',
          revisionText,
        ],
        reason: 'pdfsGoIn: $pdfsGoIn',
      );
    }
  });

  test("S06-6 AC8: characters that won't print: a Recommendation naming "
      'each character once with where it is, "and 3 more places" after '
      'five', () {
    final advice = reportAdvice(
      quietReport(),
      today: reportToday,
      unprintable: const [
        (character: '☐', where: 'Brush Management, Additional Information'),
      ],
    );
    expect(
      advice.first,
      const Advice.recommendation(
        'Some characters can\'t be printed and will show as "?": "☐" in '
        'Brush Management, Additional Information.',
      ),
    );
    final many = reportAdvice(
      quietReport(),
      today: reportToday,
      unprintable: [
        for (final c in ['☐', '✓', '★', '♥', '☀', '☂'])
          (character: c, where: 'Part III'),
        (character: '☐', where: 'Brush Management'),
        (character: '☐', where: 'Part III'),
        (character: '✓', where: 'Fence line management'),
      ],
    );
    expect(
      many.first.text,
      'Some characters can\'t be printed and will show as "?": "☐" in Part '
      'III; "✓" in Part III; "★" in Part III; "♥" in Part III; "☀" in Part '
      'III, and 3 more places.',
    );
  });

  test("S06-6 AC8: the places come from the form's items and fields", () {
    final places = unprintablePlaces(pwd888, {
      _k('habitat.brush_management.additional'): [
        const UnprintableCharacter(0, '☐'),
      ],
    });
    expect(places, [
      (character: '☐', where: 'Brush Management, Additional Information'),
    ]);
  });

  test('S06-6 AC8: over 20 MB: a Recommendation, estimated or built', () {
    expect(
      reportAdvice(quietReport(), today: reportToday, pdfBytes: 26000000).first,
      const Advice.recommendation(
        'The PDF will be about 26 MB. Many mail services refuse files over '
        '20 MB.',
      ),
    );
    expect(
      reportAdvice(
        quietReport(),
        today: reportToday,
        pdfBytes: 26000000,
        built: true,
      ).first.text,
      'The PDF is 26 MB. Many mail services refuse files over 20 MB.',
    );
    expect(
      reportAdvice(quietReport(), today: reportToday, pdfBytes: 20000000),
      [const Advice.note(revisionText)],
    );
  });

  test('S06-6 AC8: answers longer than their blanks that change the form\'s '
      'length: a note, the count in words up to ten', () {
    expect(
      reportAdvice(
        quietReport(),
        today: reportToday,
        formPages: 10,
        longAnswers: 3,
      ).first,
      const Advice.note(
        // S08-8 A5 (2026-12-21): plain words; was "… are longer than their
        // blanks.".
        "Three answers don't fit their boxes, so they continue on an extra "
        'page. The form will have 10 pages, not 9.',
      ),
    );
    expect(
      reportAdvice(
        quietReport(),
        today: reportToday,
        formPages: 10,
        longAnswers: 1,
      ).first.text,
      // S08-8 A5 (2026-12-21): was "One answer is longer than its blank.".
      "One answer doesn't fit its box, so it continues on an extra page. The "
      'form will have 10 pages, not 9.',
    );
    expect(
      reportAdvice(
        quietReport(),
        today: reportToday,
        formPages: 11,
        longAnswers: 12,
      ).first.text,
      // S08-8 A5 (2026-12-21): two pages over TPWD's nine.
      "12 answers don't fit their boxes, so they continue on two extra "
      'pages. The form will have 11 pages, not 9.',
    );
    // Long answers that don't change the length say nothing.
    expect(
      reportAdvice(
        quietReport(),
        today: reportToday,
        formPages: 9,
        longAnswers: 3,
      ),
      [const Advice.note(revisionText)],
    );
  });

  test("S06-6 AC8: the form's revision: a note, always last", () {
    final advice = reportAdvice(
      reportOf(withPlan: false, owners: const []),
      today: reportToday,
      pdfBytes: 30000000,
      formPages: 10,
      longAnswers: 2,
    );
    expect(advice.last, const Advice.note(revisionText));
    expect(advice.length, greaterThan(3));
  });

  test('S06-6 AC8: the list follows "Texts and labels"\' order, and nothing '
      'in it blocks: it is advice, sourced, a Recommendation or a note', () {
    final riparian = planPractice(
      'riparian',
      Activity.habitatControl,
      catalogKey: 'riparian_wetland_management',
      description: 'Riparian and wetland management',
      order: 9,
    );
    final report = reportOf(
      practices: [brush, gully, riparian],
      entries: [workEntry('g1', _d(4, 1), practice: gully)],
      owners: const [
        ReportOwner(name: 'Lee Smith', street: '1 Main St'),
        ReportOwner(name: 'Pat Smith', street: '9 Elm St'),
      ],
      accounts: const [],
      answers: {_k('part3.member'): 'yes'},
      copiedFrom: {_k('part3.member'): 2023},
      year: 2024,
    );
    final advice = reportAdvice(
      report,
      today: reportToday,
      unprintable: const [(character: '☐', where: 'Part III')],
      pdfBytes: 21000000,
      formPages: 10,
      longAnswers: 2,
    );
    final order = [
      'No activities are checked',
      'No plan was',
      'Part I has no account',
      'The form has room',
      "Owner and property details are today's",
      '1 answer copied',
      'Some characters',
      'The PDF will be',
      "Two answers don't fit their boxes", // S08-8 A5 (2026-12-21)
      "These pages are the app's",
    ];
    final texts = _texts(advice);
    expect(texts, hasLength(order.length));
    for (final (i, start) in order.indexed) {
      expect(texts[i], startsWith(start), reason: '$i');
    }
    for (final a in advice) {
      expect(a.kind, isIn(AdviceKind.values));
      expect(a.level, isNot(AdviceLevel.error));
    }
  });
  group("S06-21: the characters that won't print, the evidence sections "
      'too', () {
    const deer = '\u{1F98C}';

    /// What the review lists: the form's places, then the sections'.
    List<UnprintablePlace> placesOf(YearReport report) {
      final fonts = bundledFormFonts();
      final pages = layoutForm(
        report.form,
        report.filledForm.printedValues,
        fonts,
      );
      return [
        ...unprintablePlaces(report.form, pages.unprintable),
        ...reportUnprintablePlaces(report, fonts: fonts),
      ];
    }

    /// An entry under [practice], from [start], with [notes].
    ReportEntry noted(
      String id,
      DateTime start,
      String notes, {
      PlannedPracticeInfo? practice,
    }) {
      final entry = workEntry(
        id,
        start,
        practice: practice,
        activity: practice == null ? Activity.census : null,
      );
      return ReportEntry(
        info: entry.info,
        loggedOn: entry.loggedOn,
        createdAt: entry.createdAt,
        updatedAt: entry.updatedAt,
        notes: notes,
      );
    }

    ReportPhoto captioned(String caption) => ReportPhoto(
      id: 'p1',
      entryId: 'e1',
      position: 1,
      origin: PhotoOrigin.camera,
      caption: caption,
      includeInReport: true,
      takenOn: _d(2, 4),
      addedOn: _d(2, 4),
      isOnPhone: true,
    );

    ReportDocument named(String name) => ReportDocument(
      id: 'd1',
      entryId: 'e1',
      kind: DocumentKind.receipt,
      fileName: name,
      addedOn: _d(3, 5),
      isOnPhone: true,
    );

    test('S06-21 AC1: a 2026 entry starting Feb 3, 2026 whose note holds '
        '"$deer", and nothing else unprintable: "Some characters can\'t be '
        'printed and will show as "?": "$deer" in Work by activity, Feb 3, '
        '2026."', () {
      final report = reportOf(
        practices: [brush],
        entries: [noted('e1', _d(2, 3), 'Saw a $deer', practice: brush)],
      );
      final advice = reportAdvice(
        report,
        today: reportToday,
        unprintable: placesOf(report),
      );
      expect(advice.where((a) => a.text.startsWith('Some characters')), [
        const Advice.recommendation(
          'Some characters can\'t be printed and will show as "?": '
          '"$deer" in Work by activity, Feb 3, 2026.',
        ),
      ]);
    });

    test("S06-21 AC2: the sections' places follow the form's, in the "
        "package's order, in S06-6's one format: each character once at its "
        'first place, up to five, then "and n more places"', () {
      final cactus = planPractice(
        'cactus',
        Activity.habitatControl,
        catalogKey: 'brush_management',
        description: 'Prickly pear \u{1F335} control',
      );
      final report = reportOf(
        practices: [cactus],
        owners: const [ReportOwner(name: 'Pat \u{1F983} Smith')],
        answers: {_k('part3.association_name'): 'Llano \u{1F41D} Co-op'},
        entries: [noted('e1', _d(2, 3), 'Counted 12 $deer at the tank')],
        photos: [captioned('The \u{1F4F7} trap')],
        documents: [named('Feed \u{1F4C4} receipt.pdf')],
      );
      final places = placesOf(report);
      final form = unprintablePlaces(
        report.form,
        layoutForm(
          report.form,
          report.filledForm.printedValues,
          bundledFormFonts(),
        ).unprintable,
      );
      // The owner's name in Part I, the association's in Part III.
      expect([for (final p in form) p.character], ['\u{1F983}', '\u{1F41D}']);
      expect(places, [
        ...form,
        (character: '\u{1F983}', where: 'Cover and contents'),
        (character: '\u{1F335}', where: 'Summary'),
        (character: deer, where: 'Work by activity, Feb 3, 2026'),
        (character: '\u{1F4F7}', where: 'Photos, Feb 4, 2026'),
        (character: '\u{1F4C4}', where: 'Supporting documents, Mar 5, 2026'),
      ]);
      final advice = reportAdvice(
        report,
        today: reportToday,
        unprintable: places,
      );
      // Six characters in seven places: five named, the owner's at the
      // cover and the document's not.
      expect(
        _texts(advice),
        contains(
          'Some characters can\'t be printed and will show as "?": '
          '"\u{1F983}" in ${form[0].where}; "\u{1F41D}" in ${form[1].where}; '
          '"\u{1F335}" in Summary; "$deer" in Work by activity, Feb 3, 2026; '
          '"\u{1F4F7}" in Photos, Feb 4, 2026, and 2 more places.',
        ),
      );
    });

    test("S06-21 AC2: with nothing on the form, the five sections' places "
        "are named in the package's order", () {
      final cactus = planPractice(
        'cactus',
        Activity.habitatControl,
        catalogKey: 'brush_management',
        description: 'Prickly pear \u{1F335} control',
      );
      // Part I typed over: the cover's name is the only place it prints.
      final report = buildYearReport(
        ReportInputs(
          symbolChoices: SymbolChoices.none,
          year: 2026,
          property: ReportProperty(
            id: 'property-1',
            name: 'Home \u{1F3E0} Ranch',
            county: 'Llano County',
            totalAcres: 640,
          ),
          owners: const [ReportOwner(name: 'Pat Smith')],
          accounts: const [ReportAccount(number: 'R-0001')],
          plans: PropertyPlans(
            versions: [reportVersion],
            practicesByVersion: {
              'v1': [cactus],
            },
          ),
          entries: [noted('e1', _d(2, 3), 'Counted 12 $deer at the tank')],
          photos: [captioned('The \u{1F4F7} trap')],
          documents: [named('Feed \u{1F4C4} receipt.pdf')],
          answers: [
            ReportAnswerInfo(
              fieldKey: _k('part1.tract_name'),
              value: 'Home Ranch',
            ),
          ],
          form: pwd888,
        ),
        year: 2026,
        today: reportToday,
      );
      final advice = reportAdvice(
        report,
        today: reportToday,
        unprintable: placesOf(report),
      );
      expect(
        _texts(advice),
        contains(
          'Some characters can\'t be printed and will show as "?": '
          '"\u{1F3E0}" in Cover and contents; "\u{1F335}" in Summary; '
          '"$deer" in Work by activity, Feb 3, 2026; "\u{1F4F7}" in Photos, '
          'Feb 4, 2026; "\u{1F4C4}" in Supporting documents, Mar 5, 2026.',
        ),
      );
    });
  });

  group('S07-13 AC9: the census advice in "Before you build"', () {
    test('S07-13 AC9: the year\'s census advice is in the list as the '
        'Census section has it, with its sources, before the form\'s '
        'revision, and none stops a build (D55)', () {
      final report = censusReportOf(
        entries: [
          censusEntry('e1', DateTime.utc(2026, 8, 12)),
          censusEntry('h1', DateTime.utc(2026, 1, 10)),
          censusEntry('h2', DateTime.utc(2026, 1, 11)),
          censusEntry('h3', DateTime.utc(2026, 1, 12)),
        ],
        surveys: [
          surveyOf('e1', DateTime.utc(2026, 8, 12), counts: deer(4, 10, 6)),
        ],
        harvests: [
          for (final id in ['h1', 'h2', 'h3'])
            harvestOf(id, DateTime.utc(2026, 1, 10), sex: HarvestSexes.female),
        ],
      );
      final census = report.census!.advice;
      expect(
        [for (final a in census) a.text],
        [
          '1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
              'miles, each year.',
          '20 white-tailed deer identified. TPWD recommends at least 100 for '
              'the ratios.',
          'For deer, TPWD asks for spotlight counts, daylight or incidental '
              'observations, and harvest data together.',
          '3 deer harvested without age, weight or antler data.',
        ],
      );
      final advice = reportAdvice(report, today: reportToday);
      expect(advice, containsAllInOrder([...census, advice.last]));
      expect(advice.last.text, revisionText);
      expect(
        [for (final a in census) a.referenceId],
        [
          ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
          ReferenceIds.tpwdGuidelinesEpxtAppendixM,
          ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
          ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
        ],
      );
      // Advice only: the levels are info or caution, never an error.
      expect(advice.where((a) => a.level == AdviceLevel.error), isEmpty);
    });

    test('S07-13 AC9: a year with no census record adds no census advice', () {
      final plain = reportOf(
        entries: [workEntry('w1', DateTime.utc(2026, 3, 3), practice: brush)],
        practices: [brush],
      );
      expect(plain.census, isNull);
      expect(
        reportAdvice(
          plain,
          today: reportToday,
        ).where((a) => a.text.contains('TPWD') && a.text.contains('count')),
        isEmpty,
      );
    });
  });

  group('S07-14 AC5: a copied census answer that differs from this year\'s '
      'records', () {
    test("S07-14 AC5, D13-1: this year's counts print over it, with no note; "
        'a copied answer the app has nothing for prints', () {
      final spotlight = planPractice(
        'spot',
        Activity.census,
        catalogKey: 'spotlight_counts',
      );
      final entry = censusEntry(
        'c1',
        DateTime.utc(2026, 8, 12),
        practice: spotlight,
        featureIds: const ['nl'],
      );
      final report = censusReportOf(
        practices: [spotlight],
        entries: [entry],
        surveys: [
          surveyOf(
            'c1',
            DateTime.utc(2026, 8, 12),
            counts: deer(4, 10, 6),
            featureIds: const ['nl'],
          ),
        ],
        features: [routeFeature('nl')],
        measurements: {
          'nl': [measurementOf('m1', acres: 420, miles: 7.7)],
        },
        answers: {
          _k('census.spotlight.route_length'): '7.7 miles',
          _k('census.spotlight.visibility'): '420.00 visible acres',
          _k('census.spotlight.species'): 'Deer',
          _k('census.incidental.species'): 'Turkey',
          _k('census.incidental.feeders'): 'yes',
        },
        copiedFrom: {
          _k('census.spotlight.route_length'): 2025,
          _k('census.spotlight.visibility'): 2025,
          _k('census.incidental.species'): 2025,
          _k('census.incidental.feeders'): 2025,
        },
      );
      final filled = report.filledForm;
      final route = filled[_k('census.spotlight.route_length')]!;
      expect((route.value, route.copiedFromYear), ('7.70 miles', null));
      final feeders = filled[_k('census.incidental.feeders')]!;
      expect((feeders.value, feeders.copiedFromYear), ('yes', 2025));
      expect(
        reportAdvice(
          report,
          today: reportToday,
        ).where((a) => a.text.startsWith('Copied from ')),
        isEmpty,
      );
    });
  });

  test('S14-10: a number from the map lower than the copied answer it '
      'replaced: one note with both; none for one as high, one typed, or one '
      'under a box a person unticked', () {
    final boxes = _k('shelter.nest_boxes.cavity');
    final bats = _k('shelter.nest_boxes.bat_boxes');
    List<String> notes({
      Map<String, int> copiedFrom = const {},
      Map<String, String?> answers = const {},
    }) => [
      for (final advice in reportAdvice(
        reportOf(
          features: [
            mapFeature('n', MapFeatureType.nestBox, 1),
            mapFeature('b', MapFeatureType.batHouse, 1),
          ],
          answers: {'$boxes.number': '10', '$bats.number': '1', ...answers},
          copiedFrom: copiedFrom,
        ),
        today: reportToday,
      ))
        if (advice.text.contains('from your map')) advice.text,
    ];
    final copied = {'$boxes.number': 2025, '$bats.number': 2025};
    expect(notes(copiedFrom: copied), [
      'Nest boxes, "Cavity type": the form says 1, from your map. The answer '
          "copied from 2025 was 10. If some aren't on the map yet, add them, "
          'or type the number on the form.',
    ]);
    expect(notes(), isEmpty);
    expect(notes(copiedFrom: copied, answers: {boxes: answerNo}), isEmpty);
  });

  test("S13-3: the map page's imagery isn't on the phone: a note, only when "
      'the year has a map page', () {
    List<Advice> notes(YearReport report, {required bool missing}) => [
      for (final advice in reportAdvice(
        report,
        today: reportToday,
        mapImageryMissing: missing,
      ))
        if (advice.text.contains('imagery')) advice,
    ];
    final mapped = reportOf(
      features: [mapFeature('f1', MapFeatureType.feeder, 1)],
    );
    final note = notes(mapped, missing: true).single;
    expect(note, mapImageryAdvice);
    expect(note.kind, AdviceKind.note);
    expect(
      note.text,
      "The map page's aerial imagery isn't on this phone yet. Building the "
      "PDF gets it if you're online. If not, the map prints without it.",
    );
    expect(notes(mapped, missing: false), isEmpty);
    expect(notes(reportOf(), missing: true), isEmpty);
  });

  test('S08-11 A2: several ticks not finished yet are one Recommendation '
      'naming them all, with one source', () {
    final report = reportOf(
      practices: [brush, gully, hogs, fence],
      entries: [
        workEntry('g1', _d(4, 1), practice: gully),
        workEntry('h1', _d(4, 2), practice: hogs),
      ],
      completions: const [
        CompletionInfo(practiceKey: 'fence', year: 2026),
        CompletionInfo(practiceKey: 'brush', year: 2026),
      ],
    );
    final ticks = [
      for (final advice in reportAdvice(report, today: reportToday))
        if (advice.text.contains('ticked on the form')) advice,
    ];
    expect(ticks, hasLength(1));
    expect(ticks.single.kind, AdviceKind.recommendation);
    expect(ticks.single.referenceId, ReferenceIds.threeOfSevenRule);
    expect(
      ticks.single.text,
      startsWith(
        'Two activities are ticked on the form but not finished '
        'yet: ',
      ),
    );
    expect(
      ticks.single.text,
      endsWith(
        "The form will show them as done. Untick any you won't "
        'finish.',
      ),
    );
  });
}
