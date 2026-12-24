/// A filled plan form's answers from its pages' pictures (S14-8;
/// plan-reading design 6.6; D96, D101): the form's wording as the phone
/// recognized it says where each box and blank is, a box's own ink whether it
/// is ticked, and what else was recognized in a blank's place is its answer.
library;

import 'dart:math' as math;

import 'page_lines.dart' as page_lines;
import 'plan_answer_reader.dart';
import 'plan_answers.dart';
import 'plan_form.dart';
import 'plan_form_rows.dart';
import 'plan_proposals.dart';
import 'plan_reading.dart';
import 'plan_row_finder.dart';
import 'scan_boxes.dart';
import 'scan_limits.dart';
import 'scan_page_words.dart';
import 'scan_row_finder.dart';
import 'scanned_page.dart';

/// What one page of a scan gave.
final class ScannedPlanPage {
  const ScannedPlanPage({
    this.problem,
    this.fields = const {},
    this.boxes = const {},
    this.rows,
    this.goesOn = false,
    this.blankInk = const {},
    this.loose = const [],
    this.clarity = 0,
  });

  /// Null when it was read.
  final PlanPageProblem? problem;

  /// What is in the boxes and blanks that were read, by the form's numbers:
  /// blank for an empty one.
  final Map<int, String> fields;

  /// Each box that was looked for, whatever came of it.
  final Map<int, BoxInk> boxes;

  /// The first and last of the form's rows that are on the page.
  final ({int first, int last})? rows;

  /// Whether something is written under the last row: it can be the start of
  /// an answer in the next page's first.
  final bool goesOn;

  /// How dark each blank without words is where it is darkest.
  final Map<int, double> blankInk;

  final List<PlanLooseText> loose;

  /// How sure the recognizer was of the page's words, from 0 to 1: of two
  /// photos of a page, the higher is the clearer.
  final double clarity;
}

/// A mark in a box: which letter it is isn't known, only that there is one.
const _mark = 'X';

const _unclear = ScannedPlanPage(problem: PlanPageProblem.unclear);
const _notTheForm = ScannedPlanPage(problem: PlanPageProblem.notTheForm);
const _turned = ScannedPlanPage(problem: PlanPageProblem.turned);
const _unsure = ScannedPlanPage(problem: PlanPageProblem.unsure);

/// Reads a page of the form from its [picture] and the [lines] recognized on
/// it.
ScannedPlanPage readScannedPage(
  PlanForm form,
  ScanFormRows formRows,
  PagePicture picture,
  List<PageLine> lines,
) {
  final words = [for (final line in lines) ...line.words];
  // The back of a page, as a scanner that takes both sides gives it.
  if (words.isEmpty) return _notTheForm;
  final height = _middle([for (final word in words) wordHeight(word)]);
  final confidence = _middle([for (final word in words) word.confidence ?? 1]);
  if (height < ScanLimits.wordPixels || confidence < ScanLimits.confidence) {
    return _unclear;
  }
  final turn = scanTurn(lines);
  if (turn == null) return _turned;
  if (words.length < ScanLimits.wordsOnAPage) return _notTheForm;
  // Most of the form is 11 point type, whose words are about 10.6 high.
  var frame = ScanFrame(turn: turn, scale: 10.6 / height);
  final placed = scanLines(lines, frame, 1);
  if (_whoseNumber(placed) case final problem?) return problem;
  final size = scanScale(formRows, placed);
  if (size == null) return _notPlaced(formRows, placed);
  frame = ScanFrame(
    turn: frame.turn,
    scale: frame.scale * size.scale,
    across: size.across,
  );
  return _PageReader(form, formRows, picture, frame, lines, confidence).read();
}

/// What a page with [lines] is when it can't be placed on the form. Only one
/// with next to none of its wording is called another's.
ScannedPlanPage _notPlaced(
  ScanFormRows formRows,
  List<page_lines.PageLine> lines,
) => longLabelsOn(formRows, lines) < ScanLimits.labelsOfForm
    ? _notTheForm
    : _unsure;

/// The number at the foot of the form's pages, and of the pages of TPWD's
/// annual report, most of which have the same wording otherwise.
final _number = scanWording('PWD 885-W7000');
final _reportNumber = scanWording('PWD 888-W7000');
final _reportTitle = scanWording(
  'Wildlife Management Annual Report for the Year(s)',
);

/// Why a page with [lines] isn't read, by the form's number on it: null when
/// it is this form's, or isn't there, as on a photo without the foot.
ScannedPlanPage? _whoseNumber(List<page_lines.PageLine> lines) {
  final texts = lines.map(_wordingOf);
  if (texts.any(
    (text) => text.contains(_reportNumber) || isLikeWording(_reportTitle, text),
  )) {
    return _notTheForm;
  }
  final number = texts.where((text) => isLikeWording(_number, text));
  return number.isEmpty || number.any((text) => text.contains('pwd885'))
      ? null
      : _unsure;
}

String _wordingOf(page_lines.PageLine line) =>
    scanWording([for (final letter in line.letters) letter.text].join());

double _middle(List<double> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}

final class _PageReader {
  _PageReader(
    this.form,
    this.formRows,
    this.picture,
    this.frame,
    List<PageLine> recognized,
    this.clarity,
  ) : _all = scanLines(recognized, frame, 1);

  final PlanForm form;
  final ScanFormRows formRows;
  final PagePicture picture;
  final ScanFrame frame;
  final double clarity;

  /// Every line, and those over the footer.
  final List<page_lines.PageLine> _all;
  late final List<page_lines.PageLine> lines = _withoutFooter(_all);

  late final List<ScannedRow?> found = findScannedRows(formRows, lines);

  /// [lines] without the form's number and the page's, and any speck under
  /// them.
  static List<page_lines.PageLine> _withoutFooter(
    List<page_lines.PageLine> lines,
  ) {
    final foot = lines.lastIndexWhere(
      (line) => isLikeWording(_number, _wordingOf(line)),
    );
    return foot < lines.length - 3 || foot < 0 ? lines : lines.sublist(0, foot);
  }

  ScannedPlanPage read() {
    final rows = formRows.rows;
    final here = [
      for (var r = 0; r < rows.length; r++)
        if (found[r] != null) r,
    ];
    if (here.isEmpty) return _notPlaced(formRows, lines);
    final (first, last) = (here.first, here.last);
    if (_wordingFound(first, last) < ScanLimits.wordingFound) {
      return _notPlaced(formRows, lines);
    }
    final boxes = <int, BoxInk>{};
    for (final r in here) {
      _readBoxes(r, boxes);
    }
    final untold = boxes.values.where((box) => box.isTicked == null).length;
    if (boxes.length >= ScanLimits.boxesOnAPage &&
        untold > boxes.length * ScanLimits.boxesUnclear) {
      return _unclear;
    }
    final kept = _withoutBoxes(boxes);
    final missing = {for (final r in here) ...found[r]!.missing};
    final answers = PlanAnswerReader(
      form,
      rows,
      kept.lines,
      kept.found,
      readBy: PlanReadBy.scan,
      limits: ScanLimits.answers,
      elsewhere: {
        for (var r = 0; r < rows.length; r++)
          if (r < first || r > last) r,
      },
    ).read();
    final loose = [...answers.loose];
    final fields = <int, String>{};
    final blankInk = <int, double>{};
    for (final answer in answers.fields) {
      final field = form.fields[answer.number - 1];
      if (field.kind == PlanFormFieldKind.box) continue;
      // Its label wasn't found, so the answer may be another's.
      if (missing.contains(field.anchor) ||
          // Its answer can go on over the next page.
          rows[last].under == field) {
        if (answer.text.isNotEmpty) {
          loose.add(PlanLooseText(answer.text, after: field.number));
        }
        continue;
      }
      if (answer.text.isEmpty) {
        final ink = blankInk[answer.number] = _inkIn(field);
        // The recognizer can miss a letter on its own.
        if (ink > ScanLimits.missedInk) continue;
      }
      fields[answer.number] = _asTyped(answer.text);
    }
    for (final MapEntry(key: number, value: box) in boxes.entries) {
      if (box.isTicked case final ticked?) {
        fields[number] = ticked ? _mark : '';
      }
    }
    return ScannedPlanPage(
      fields: fields,
      boxes: boxes,
      clarity: clarity,
      rows: (first: first, last: last),
      goesOn: kept.lines.any(
        (line) =>
            line.letters.isNotEmpty &&
            line.baseline >
                lines[found[last]!.place.line].baseline + ScanLimits.sameLine,
      ),
      blankInk: blankInk,
      loose: [
        for (final text in loose)
          if (!_isForms(text.text, first, last)) text,
      ],
    );
  }

  /// "N/A" alone is read "NIA" more often than not.
  static String _asTyped(String text) => text == 'NIA' ? 'N/A' : text;

  /// Whether [text] is the form's own, from a row whose place wasn't sure,
  /// or no more than a box's border.
  bool _isForms(String text, int first, int last) {
    final wording = scanWording(text);
    if (wording.length <= 1 && !text.contains(RegExp('[0-9]'))) return true;
    return isLikeWording(
      wording,
      [for (var r = first; r <= last; r++) ...formRows.wordings[r]].join(' '),
    );
  }

  /// How dark blank [field] is where it is darkest, over its rule and
  /// between its ends.
  double _inkIn(PlanFormField field) {
    final r = formRows.rows.indexWhere((row) => row.fields.contains(field));
    final row = formRows.rows[r];
    final place = field.place!;
    final baseline =
        lines[found[r]!.place.line].baseline +
        blankBaseline(field) -
        row.baseline;
    return darkestInk(
      picture,
      frame,
      FormRect(place.left + 3, baseline - 7, place.right - 3, baseline - 1),
      ScanLimits.missedWide,
    );
  }

  /// How much of the form's wording from row [first] to [last] was found.
  double _wordingFound(int first, int last) {
    var all = 0;
    var there = 0;
    for (var r = first; r <= last; r++) {
      all += formRows.letters[r];
      final row = found[r];
      if (row == null) continue;
      for (final (i, anchor) in formRows.rows[r].anchors.indexed) {
        if (!row.missing.contains(anchor)) {
          there += formRows.wordings[r][i].length;
        }
      }
    }
    return all == 0 ? 0 : there / all;
  }

  void _readBoxes(int r, Map<int, BoxInk> boxes) {
    final row = formRows.rows[r];
    final FoundRow(:line, :labels) = found[r]!.place;
    final baseline = lines[line].baseline;
    for (final box in row.boxes) {
      final anchor = box.anchor!;
      if (found[r]!.missing.contains(anchor)) continue;
      final place = box.place!;
      final label = labels[row.anchors.indexOf(anchor)];
      final bottom =
          baseline + place.bottom - page_lines.anchorBaseline(anchor);
      // From its label's start, and from its end: a start with the box stuck
      // to it is too far left.
      final around = [
        for (final start in [label.left, label.right - anchor.place.width])
          if (start - (anchor.place.left - place.left) case final left)
            scanBox(
              picture,
              frame,
              FormRect(left, bottom - place.height, left + place.width, bottom),
            ),
      ];
      boxes[box.number] = around.reduce((a, b) => b.side > a.side ? b : a);
    }
    // One box can't be two labels'.
    final read = [for (final box in row.boxes) ?boxes[box.number]];
    for (final box in row.boxes) {
      final ink = boxes[box.number];
      if (ink == null) continue;
      if (read.any(
        (other) =>
            !identical(other, ink) &&
            (other.place.left - ink.place.left).abs() < ink.place.width / 2,
      )) {
        boxes[box.number] = BoxInk(side: 0, ink: ink.ink, place: ink.place);
      }
    }
  }

  /// The lines without what was recognized in a box or stuck to its label,
  /// and where the form has a "#", with the rows' labels in them.
  ({List<page_lines.PageLine> lines, List<FoundRow?> found}) _withoutBoxes(
    Map<int, BoxInk> boxes,
  ) {
    final noise = <int, List<({double left, double right})>>{};
    for (final (r, row) in formRows.rows.indexed) {
      final here = found[r];
      if (here == null) continue;
      final spans = noise[here.place.line] ??= [];
      for (final box in row.boxes) {
        final ink = boxes[box.number];
        if (ink == null) continue;
        final label = here.place.labels[row.anchors.indexOf(box.anchor!)];
        spans.add((left: ink.place.left - 3, right: label.left));
      }
      for (final (i, anchor) in row.anchors.indexed) {
        if (formRows.wordings[r][i].isNotEmpty) continue;
        final label = here.place.labels[i];
        spans.add((
          left: label.left - 3,
          right: label.left + anchor.place.width + 3,
        ));
      }
    }
    final keptLines = <page_lines.PageLine>[];
    final keptAt = <int, List<int>>{};
    for (final (l, line) in lines.indexed) {
      final spans = noise[l];
      if (spans == null) {
        keptLines.add(line);
        continue;
      }
      final ofLabels = <int>{
        for (final row in found.nonNulls)
          if (row.place.line == l)
            for (final label in row.place.labels)
              for (var i = label.first; i <= label.last; i++) i,
      };
      final at = <int>[];
      final letters = <page_lines.LineLetter>[];
      for (final (i, letter) in line.letters.indexed) {
        final middle = (letter.left + letter.right) / 2;
        at.add(letters.length);
        if (ofLabels.contains(i) ||
            !spans.any((s) => middle >= s.left && middle <= s.right)) {
          letters.add(letter);
        }
      }
      keptAt[l] = at;
      keptLines.add(page_lines.PageLine(line.page, line.baseline, letters));
    }
    return (
      lines: keptLines,
      found: [
        for (final row in found)
          if (row == null)
            null
          else
            FoundRow(row.place.line, [
              for (final label in row.place.labels)
                if (label.last < label.first || keptAt[row.place.line] == null)
                  label
                else
                  (
                    first: keptAt[row.place.line]![label.first],
                    last: keptAt[row.place.line]![label.last],
                    left: label.left,
                    right: label.right,
                  ),
            ]),
      ],
    );
  }
}

/// What a scan's [pages], in order, say together: what [readPlan] makes of
/// them, or why nothing was read. They are the first of [of], or all.
PlanReading readScannedPlan(
  PlanForm form,
  List<ScannedPlanPage> pages, {
  int? of,
  required PlanLists lists,
  required DateTime today,
}) => _readJoined(form, joinScannedPages(form, pages, of: of), pages.length, (
  lists: lists,
  today: today,
));

/// A photo of a page of the form, by its name.
typedef PlanPhoto = ({String name, ScannedPlanPage page});

/// What the [photos] of a plan's pages, in any order, say together.
PlanReading readPhotographedPlan(
  PlanForm form,
  List<PlanPhoto> photos, {
  required PlanLists lists,
  required DateTime today,
}) => _readJoined(form, joinPhotos(form, photos), photos.length, (
  lists: lists,
  today: today,
));

PlanReading _readJoined(
  PlanForm form,
  PlanAnswers answers,
  int pages,
  ({PlanLists lists, DateTime today}) known,
) {
  final problems = answers.pagesNotRead;
  if (problems.length < pages) {
    return readPlan(form, answers, lists: known.lists, today: known.today);
  }
  bool any(PlanPageProblem problem) =>
      problems.any((page) => page.problem == problem);
  return PlanReading.notRead(
    any(PlanPageProblem.unclear) ||
            any(PlanPageProblem.turned) ||
            any(PlanPageProblem.unsure)
        ? PlanReadOutcome.unclear
        : any(PlanPageProblem.failed) || pages == 0
        ? PlanReadOutcome.unreadable
        : PlanReadOutcome.otherForm,
    pagesNotRead: problems,
  );
}

/// The form's fields on [photos] as one plan's answers. Which page each is
/// comes from what is on it, and photos of one page count as one.
PlanAnswers joinPhotos(PlanForm form, List<PlanPhoto> photos) {
  final clearest = [
    for (final (name: _, :page) in photos)
      if (page.rows != null) page,
  ]..sort((a, b) => b.clarity.compareTo(a.clarity));
  final samePage = <List<ScannedPlanPage>>[];
  for (final page in clearest) {
    final same = samePage
        .where((others) => _areOnePage(others.first.rows!, page.rows!))
        .firstOrNull;
    same == null ? samePage.add([page]) : same.add(page);
  }
  final disagreeing = <int>{};
  final pages = [for (final same in samePage) _asOnePage(same, disagreeing)]
    ..sort((a, b) => a.rows!.first.compareTo(b.rows!.first));
  final answers = joinScannedPages(form, [
    ...pages,
    for (final (name: _, :page) in photos)
      if (page.rows == null) page,
  ]);
  return PlanAnswers(
    readBy: answers.readBy,
    fields: answers.fields,
    loose: answers.loose,
    elsewhere: answers.elsewhere,
    disagreeing: disagreeing,
    pagesNotRead: [
      for (final (i, (:name, :page)) in photos.indexed)
        if (page.problem case final problem?)
          (page: i + 1, of: photos.length, problem: problem, photo: name),
    ],
  );
}

typedef _Rows = ({int first, int last});

/// Whether rows [a] and [b] are of one page: most of the shorter are in
/// both. Two pages that follow each other share a row or two at most, where
/// the last or first of one was taken for another's.
bool _areOnePage(_Rows a, _Rows b) {
  final both = math.min(a.last, b.last) - math.max(a.first, b.first) + 1;
  final shorter = math.min(a.last - a.first, b.last - b.first) + 1;
  return both * 2 > shorter;
}

/// Photos of one page, the clearest first, as one: each answer from the
/// clearest that has it. Adds to [disagreeing] the fields they differ on; an
/// answer that only one of them has is kept, so that it is looked at.
ScannedPlanPage _asOnePage(List<ScannedPlanPage> photos, Set<int> disagreeing) {
  if (photos.length == 1) return photos.single;
  final clearest = photos.first;
  final fields = <int, String>{};
  for (final number in {for (final photo in photos) ...photo.fields.keys}) {
    final texts = [for (final photo in photos) ?photo.fields[number]];
    if (texts.map(_asSaid).toSet().length > 1) disagreeing.add(number);
    fields[number] = texts.firstWhere(
      (text) => text.isNotEmpty,
      orElse: () => '',
    );
  }
  final last = photos.reduce((a, b) => b.rows!.last > a.rows!.last ? b : a);
  return ScannedPlanPage(
    fields: fields,
    rows: (
      first: photos.map((photo) => photo.rows!.first).reduce(math.min),
      last: last.rows!.last,
    ),
    goesOn: last.goesOn,
    clarity: clearest.clarity,
    loose: [
      for (final text in clearest.loose)
        // Another photo could tell what it answers.
        if (_asSaid(text.text) != _asSaid(fields[text.after] ?? '')) text,
    ],
  );
}

/// [text] without what two readings of the same words can differ in, their
/// capitals and spaces. Not their points: "2.4" isn't "24".
String _asSaid(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

/// The form's fields on [pages], a file's in order, as one plan's answers.
/// They are the first of [of], or all.
///
/// A row that two pages have is on neither for sure.
PlanAnswers joinScannedPages(
  PlanForm form,
  List<ScannedPlanPage> pages, {
  int? of,
}) {
  final rows = planFormRows(form);
  final times = List.filled(rows.length, 0);
  // Rows between a page and the next that neither has.
  final lost = <int>{};
  final doubted = <int>{};
  for (final (i, page) in pages.indexed) {
    final here = page.rows;
    if (here == null) continue;
    for (var r = here.first; r <= here.last; r++) {
      times[r]++;
    }
    final next = i + 1 < pages.length ? pages[i + 1].rows : null;
    if (next == null) continue;
    if (next.first > here.last &&
        next.first - here.last <= ScanLimits.rowsBetweenPages) {
      lost.addAll([for (var r = here.last + 1; r < next.first; r++) r]);
    }
    if (page.goesOn) doubted.add(next.first);
  }
  final fields = <PlanAnswer>[];
  final loose = <PlanLooseText>[];
  final elsewhere = <int>{};
  final whole = pages.every((page) => page.problem == null);
  for (final (r, row) in rows.indexed) {
    for (final field in row.fields) {
      if (whole && times[r] == 0 && !lost.contains(r)) {
        elsewhere.add(field.number);
      }
      for (final page in pages) {
        final text = page.fields[field.number];
        if (text == null) continue;
        final isBox = field.kind == PlanFormFieldKind.box;
        if (times[r] == 1 && (isBox || !doubted.contains(r))) {
          fields.add(PlanAnswer(number: field.number, text: text));
        } else if (text.isNotEmpty) {
          loose.add(
            PlanLooseText(
              isBox ? '$text ${field.label}' : text,
              after: field.number,
            ),
          );
        }
      }
    }
  }
  return PlanAnswers(
    readBy: PlanReadBy.scan,
    fields: fields..sort((a, b) => a.number.compareTo(b.number)),
    loose: [for (final page in pages) ...page.loose, ...loose],
    elsewhere: elsewhere,
    pagesNotRead: [
      for (final (i, page) in pages.indexed)
        if (page.problem case final problem?)
          (page: i + 1, of: of ?? pages.length, problem: problem, photo: null),
    ],
  );
}
