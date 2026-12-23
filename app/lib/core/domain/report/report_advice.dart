/// "Before you build": the year's report's advice (S06-6 AC8; NFR-15, D55,
/// O18; reports design 6.10; "Texts and labels" in
/// `docs/backlog/sprint-06.md`). One function returns every piece, in the
/// table's order, the form's revision always last. None blocks anything.
///
/// What only the form's pages and the PDF know comes in as plain values:
/// the characters that won't print and where, the form's page count and
/// how many answers are longer than their blanks (S06-10), and the PDF's
/// estimated or built size (S06-8 wires them).
library;

import '../activity.dart';
import '../advice.dart';
import '../three_of_seven.dart';
import 'attached_pdfs.dart';
import 'entries_off_map.dart' show entriesOffMapAdvice;
import 'form_definition.dart';
import 'form_values.dart';
import 'printable_text.dart';
import 'report_inputs.dart';
import 'report_review.dart' show bareLabel, labelOver, missingLineCount;
import 'year_report.dart';

export 'printable_text.dart' show UnprintablePlace;

/// The pages of TPWD's blank form (design 6.7).
const blankFormPages = 9;

/// The size over which many mail services refuse a file (design 6.7).
const mailSizeLimitBytes = 20 * 1000 * 1000;

/// How many characters the "won't print" advice names before "and 3 more
/// places" ("Texts and labels").
const unprintableShown = 5;

/// The characters [unprintable] lists (`FormPages.unprintable`, by field
/// key) with where each is on [form]: the item's title, then the field's
/// label, each without its closing ":" or ".".
List<UnprintablePlace> unprintablePlaces(
  FormDefinition form,
  Map<String, List<UnprintableCharacter>> unprintable,
) {
  final places = <UnprintablePlace>[];
  for (final item in form.allItems) {
    for (final field in _walk(item.fields)) {
      final characters = unprintable[field.fullKey];
      if (characters == null || characters.isEmpty) continue;
      final where = [
        bareLabel(item.title),
        if (field.label case final label? when bareLabel(label).isNotEmpty)
          bareLabel(label),
      ].join(', ');
      for (final character in characters) {
        places.add((character: character.character, where: where));
      }
    }
  }
  return places;
}

Iterable<FormFieldDef> _walk(List<FormFieldDef> fields) sync* {
  for (final field in fields) {
    yield field;
    yield* _walk(field.fields);
  }
}

/// [n] as a word up to ten ("three"), else its digits.
String countWord(int n) => switch (n) {
  0 => 'zero',
  1 => 'one',
  2 => 'two',
  3 => 'three',
  4 => 'four',
  5 => 'five',
  6 => 'six',
  7 => 'seven',
  8 => 'eight',
  9 => 'nine',
  10 => 'ten',
  _ => '$n',
};

String _capitalized(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

/// "Part I has no owner's name." and the others' follow-up.
const partOneAddIt = 'Add it in Property details, or type it here.';

/// The advice for the year's [report] (S06-6 AC8), in the order of "Texts
/// and labels": 3 of 7, Part II's count and readings, no plan, Part I's
/// empty lines, the lines logged work leaves blank (S10-6), the entries not
/// tied to the map (S13-5), owners' other addresses, a past year, copied
/// answers,
/// copied census answers that differ from this year's records (S07-14),
/// practices with several candidate items, the census advice (S07-13
/// AC9), photos and documents, the map page's imagery (S13-3), the
/// characters that won't print, the PDF's size, the form's length, and the
/// form's revision, always last.
///
/// [today] is today's local calendar date. [unprintable] are the characters
/// that won't print with where they are, in the package's order: the
/// form's ([unprintablePlaces]), then the evidence sections'
/// (`reportUnprintablePlaces`, S06-21); [formPages] the pages the form
/// will have and [longAnswers] how many answers are longer than their
/// blanks (S06-10's layout); [pdfBytes] the PDF's size, estimated, or the
/// built file's when [built]. [pdfsGoIn] is whether the build puts attached
/// PDFs' pages in (S06-15 AC8: the app's PDF reader is PDFium's); then
/// only the other documents that can't go in (Word, ODT, RTF and text
/// files) are counted as "Sent separately". [mapImageryMissing] is whether
/// the map page would have no imagery without a signal; [entriesOffMap] is
/// how many entries the function of that name finds.
List<Advice> reportAdvice(
  YearReport report, {
  required DateTime today,
  List<UnprintablePlace> unprintable = const [],
  int? formPages,
  int longAnswers = 0,
  int? pdfBytes,
  bool built = false,
  bool pdfsGoIn = false,
  bool mapImageryMissing = false,
  int entriesOffMap = 0,
}) {
  final filled = report.filledForm;
  final year = report.year;
  final threeOfSeven = report.summary?.threeOfSeven;
  return [
    if (threeOfSeven != null && !threeOfSeven.minimumMet)
      Advice.sourced(
        '${threeOfSeven.metCount} of ${Activity.values.length} activities '
        '${threeOfSeven.metCount == 1 ? 'is' : 'are'} met for $year. '
        'At least $minimumActivities are needed.',
        referenceId: ReferenceIds.threeOfSevenRule,
      ),
    ?_partTwoCount(filled),
    if (threeOfSeven != null) ?_unfinishedTicks(filled),
    if (report.plan == null)
      Advice.recommendation(
        "No plan was in effect in $year, so the form can't be checked "
        'against one.',
      ),
    ..._partOne(filled),
    ?missingDetailsAdvice(filled),
    ?entriesOffMapAdvice(entriesOffMap),
    ..._otherAddresses(report),
    if (year < today.year)
      Advice.note(
        "Owner and property details are today's. Change a line here if it "
        'was different in $year.',
      ),
    ..._copied(filled),
    ..._copiedDiffers(filled),
    ..._fewerOnMap(report, filled),
    for (final line in filled.ownLines)
      if (line.reason == OwnLineReason.severalCandidates)
        Advice.note(
          'Your plan\'s "${line.practice.description}" could go under more '
          'than one item. Choose where it goes in Part IV.',
        ),
    // The census advice that applies to the year, as the Census section
    // prints it (S07-13 AC9; D55: none stops a build).
    ...?report.census?.advice,
    ?_photos(report),
    ..._documents(report, pdfsGoIn: pdfsGoIn),
    if (mapImageryMissing && report.map != null) mapImageryAdvice,
    ?_unprintable(unprintable),
    ?_size(pdfBytes, built: built),
    ?_length(formPages, longAnswers),
    Advice.note(
      "These pages are the app's copy of TPWD's form ${report.form.number} "
      "(${report.form.revision}), not TPWD's file. Check with your "
      'appraisal district that it accepts them.',
    ),
  ];
}

/// The Part II boxes ticked for activities not met yet, in one
/// Recommendation (S08-11 A2): "4 activities are ticked on the form but
/// not finished yet: Habitat control, …. The form will show them as done.
/// Untick any you won't finish." It names the tick, not the user, since
/// the app may have made it. Null with none.
Advice? _unfinishedTicks(FilledForm filled) {
  final names = [
    for (final box in filled.partTwo)
      if (box.isChecked && box.state != ActivityState.met) box.activity.label,
  ];
  if (names.isEmpty) return null;
  final text = names.length == 1
      ? '${names.single} is ticked on the form but not finished yet. The '
            "form will show it as done. Untick it if you won't finish it."
      : '${_capitalized(countWord(names.length))} activities are ticked on '
            'the form but not finished yet: ${names.join(', ')}. The form '
            "will show them as done. Untick any you won't finish.";
  return Advice.recommendation(
    text,
    referenceId: ReferenceIds.threeOfSevenRule,
  );
}

Advice? _partTwoCount(FilledForm filled) {
  final checked = filled.partTwo.where((box) => box.isChecked).length;
  if (filled.partTwo.isEmpty || checked >= minimumActivities) return null;
  final count = checked == 0
      ? 'No activities are'
      : checked == 1
      ? 'Only 1 activity is'
      : 'Only $checked activities are';
  return Advice.sourced(
    '$count checked in Part II. At least $minimumActivities are needed.',
    referenceId: ReferenceIds.threeOfSevenRule,
  );
}

/// "Work you logged is missing details on 6 lines of the form." (S10-6; log
/// details design 6.8). With no line missing, the entries that still leave
/// a first question unanswered: "3 entries could say more about the work.",
/// since each job is worth explaining (O89) though another filled its line.
/// Some work has no answer to give, so it is only ever a note. The review
/// shows either with "Add details". Null when neither is so.
Advice? missingDetailsAdvice(FilledForm filled) =>
    switch ((missingLineCount(filled), filled.entriesToFinish.length)) {
      (0, 0) => null,
      (0, 1) => const Advice.note('1 entry could say more about the work.'),
      (0, final entries) => Advice.note(
        '$entries entries could say more about the work.',
      ),
      (1, _) => const Advice.note(
        'Work you logged is missing details on 1 line of the form.',
      ),
      (final count, _) => Advice.note(
        'Work you logged is missing details on $count lines of the form.',
      ),
    };

List<Advice> _partOne(FilledForm filled) {
  final form = filled.form;
  bool empty(String key) =>
      filled['${form.form}.part1.$key']?.value.trim().isEmpty ?? false;
  return [
    for (final (key, what) in [
      ('owner_name', "owner's name"),
      ('account_number', 'account number'),
      ('majority_county', 'county'),
    ])
      if (empty(key)) Advice.note('Part I has no $what. $partOneAddIt'),
  ];
}

/// One note for each owner after the first with a mailing address other
/// than the first owner's: the form has room for one (design 7).
List<Advice> _otherAddresses(YearReport report) {
  final owners = report.owners;
  if (owners.length < 2) return const [];
  String address(ReportOwner owner) => [
    owner.street,
    owner.city,
    owner.state,
    owner.zip,
  ].map((part) => (part ?? '').trim().toLowerCase()).join('|');
  final first = address(owners.first);
  return [
    for (final owner in owners.skip(1))
      if (address(owner).replaceAll('|', '').isNotEmpty &&
          address(owner) != first)
        Advice.note(
          "The form has room for one mailing address. ${owner.name.trim()}'s "
          "address isn't on it.",
        ),
  ];
}

/// Copied answers not yet looked at, one note per year they came from.
List<Advice> _copied(FilledForm filled) {
  final byYear = <int, int>{};
  for (final field in filled.fields) {
    if (field.copiedFromYear case final from?) {
      byYear[from] = (byYear[from] ?? 0) + 1;
    }
  }
  return [
    for (final MapEntry(key: from, value: count) in byYear.entries)
      Advice.note(
        count == 1
            ? "1 answer copied from $from hasn't been looked at."
            : "$count answers copied from $from haven't been looked at.",
      ),
  ];
}

/// "Copied from 2025: "Kept a log.". This year's counts give "1 entry, …"."
/// (S07-14 AC5; design 6.7): one note for each census item whose
/// "Additional Information" was copied from an earlier year (`carry`) and
/// differs from the app's summary. The person's words still print (D50).
/// Other copied census answers give way to this year's counts (D13-1).
List<Advice> _copiedDiffers(FilledForm filled) => [
  for (final field in filled.fields)
    if (field.copiedFromYear case final from?
        when field.field.fill?.known == FillRuleName.censusSummary &&
            field.field.kind == FormFieldKind.longText &&
            (field.appValue ?? '').isNotEmpty &&
            field.appValue != field.value)
      Advice.note(
        'Copied from $from: "${field.value}". This year\'s counts give '
        '"${field.appValue}".',
      ),
];

/// "Nest boxes, "Bat boxes": the form says 1, from your map. The answer
/// copied from 2025 was 10. …" (S14-10): one note for each number counted on
/// the map that a larger copied answer gave way to (D13-1), since places not
/// drawn yet would be left out of the form.
List<Advice> _fewerOnMap(YearReport report, FilledForm filled) => [
  for (final item in filled.items)
    for (final field in item.fields)
      if ((report.answers[field.key], int.tryParse(field.value))
          case (
            ReportAnswerInfo(:final value?, copiedFromYear: final from?),
            final onMap?,
          )
          when field.source == FormValueSource.map)
        if (int.tryParse(value) case final before? when before > onMap)
          Advice.note(
            '${item.item.title}, "'
            '${bareLabel(labelOver(field.field, item.item.fields) ?? '')}": '
            'the form says $onMap, from your map. The answer copied from '
            "$from was $before. If some aren't on the map yet, add them, or "
            'type the number on the form.',
          ),
];

/// Before a build whose map page lacks imagery on this phone (S13-3;
/// map-work.md 4.6): the build gets it when it can.
const mapImageryAdvice = Advice.note(
  "The map page's aerial imagery isn't on this phone yet. Building the PDF "
  "gets it if you're online. If not, the map prints without it.",
);

Advice? _photos(YearReport report) {
  final missing = report.photos.where((photo) => photo.isMissing).length;
  if (missing == 0) return null;
  return Advice.note(
    missing == 1
        ? "1 photo isn't on this phone. It prints as a box with its caption."
        : "$missing photos aren't on this phone. They print as a box with "
              'their caption.',
  );
}

List<Advice> _documents(YearReport report, {required bool pdfsGoIn}) {
  int count(ReportDocumentMark mark) =>
      report.documents.where((d) => d.mark == mark).length;
  final missing = count(ReportDocumentMark.missing);
  // A PDF the build will put in isn't foreseen as damaged, locked or too
  // big: the review reads no PDF (design 6.8).
  final separate = report.documents
      .where(
        (d) =>
            d.mark == ReportDocumentMark.sentSeparately &&
            !(pdfsGoIn && isPdfDocument(d.document)),
      )
      .length;
  return [
    if (missing > 0)
      Advice.note(
        missing == 1
            ? "1 document isn't on this phone and will only be listed."
            : "$missing documents aren't on this phone and will only be "
                  'listed.',
      ),
    if (separate > 0)
      Advice.note(
        separate == 1
            ? "1 document can't be put into the PDF and will be listed as "
                  '"Sent separately".'
            : "$separate documents can't be put into the PDF and will be "
                  'listed as "Sent separately".',
      ),
  ];
}

/// "Some characters can't be printed and will show as "?": "☐" in Brush
/// Management, Additional Information." Each character once, with the
/// first place it is; after [unprintableShown] characters, "and 3 more
/// places" counts the places not named.
Advice? _unprintable(List<UnprintablePlace> places) {
  final distinct = <UnprintablePlace>{...places}.toList();
  if (distinct.isEmpty) return null;
  final named = <String, String>{};
  for (final place in distinct) {
    named.putIfAbsent(place.character, () => place.where);
  }
  final shown = named.entries.take(unprintableShown).toList();
  final more = distinct.length - shown.length;
  final list = [
    for (final MapEntry(key: character, value: where) in shown)
      '"$character" in $where',
  ].join('; ');
  final tail = more == 0
      ? ''
      : more == 1
      ? ', and 1 more place'
      : ', and $more more places';
  return Advice.recommendation(
    'Some characters can\'t be printed and will show as "?": $list$tail.',
  );
}

/// "The PDF will be about 26 MB. Many mail services refuse files over 20
/// MB."; after a build, "The PDF is 26 MB. …".
Advice? _size(int? bytes, {required bool built}) {
  if (bytes == null || bytes <= mailSizeLimitBytes) return null;
  final mb = (bytes / 1000000).round();
  return Advice.recommendation(
    '${built ? 'The PDF is' : 'The PDF will be about'} $mb MB. Many mail '
    'services refuse files over 20 MB.',
  );
}

/// "Three answers don't fit their boxes, so they continue on an extra page.
/// The form will have 10 pages, not 9.", when the answers make the form
/// longer than TPWD's. Plain words (S08-8 A5, 2026-12-21); it was "One
/// answer is longer than its blank. …".
Advice? _length(int? pages, int longAnswers) {
  if (pages == null || pages <= blankFormPages || longAnswers < 1) return null;
  final extra = pages - blankFormPages;
  final where = extra == 1
      ? 'an extra page'
      : '${countWord(extra)} extra pages';
  final answers = longAnswers == 1
      ? "One answer doesn't fit its box, so it continues on $where."
      : "${_capitalized(countWord(longAnswers))} answers don't fit their "
            'boxes, so they continue on $where.';
  return Advice.note(
    '$answers The form will have $pages pages, not $blankFormPages.',
  );
}
