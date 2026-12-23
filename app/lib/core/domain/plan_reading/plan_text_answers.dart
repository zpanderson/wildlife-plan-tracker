/// A filled plan form's answers from a PDF's text, by where its words are
/// (S14-6; plan-reading design 6.5; D100).
///
/// The form's own wording is found first (`plan_row_finder.dart`).
/// Everything else on a page is an answer, and has to be just where the form
/// puts one: in a box beside its label, or from a blank's left edge on the
/// lines the form gives it. What isn't is given to no field, and the fields
/// around it are left unread: a wrong value is worse than none.
library;

import 'dart:math' as math;

import 'page_lines.dart';
import 'page_text.dart';
import 'plan_answers.dart';
import 'plan_form.dart';
import 'plan_form_rows.dart';
import 'plan_row_finder.dart';
import 'plan_text_limits.dart';

/// What a PDF's text is.
sealed class PlanTextRead {
  const PlanTextRead();
}

/// It is the form, with [answers]. A field that isn't among them couldn't
/// be read; one with no text is empty.
final class PlanTextAnswers extends PlanTextRead {
  const PlanTextAnswers(this.answers);

  final PlanAnswers answers;
}

/// There is almost no text, or only what a scanner made of pictures.
final class PlanTextIsScan extends PlanTextRead {
  const PlanTextIsScan();
}

/// Its title and footer aren't the form's.
final class PlanTextOtherForm extends PlanTextRead {
  const PlanTextOtherForm();
}

/// Reads [pages] as a filled [form].
PlanTextRead readPlanText(PlanForm form, List<PageText> pages) {
  final withText = pages.where(_hasText).length;
  if (withText == 0) return const PlanTextIsScan();
  // A page with little on it can hold the end of an answer.
  final typed = [
    for (final (i, page) in pages.indexed)
      if (!page.isPicture) (number: i + 1, page: page),
  ];
  var lines = [
    for (final (:number, :page) in typed) ...pageLines(page, number),
  ];
  if (!_isForm(form, lines)) {
    return withText * 2 <= pages.length
        ? const PlanTextIsScan()
        : const PlanTextOtherForm();
  }
  final rows = planFormRows(form);
  final (:scale, :across) = _scaleOf(rows, lines);
  if (scale != 1 || across != 0) {
    lines = [
      for (final (:number, :page) in typed)
        ...pageLines(page, number, scale: scale, across: across),
    ];
  }
  lines = _withoutFooters(form, lines);
  return PlanTextAnswers(
    _AnswerReader(form, rows, lines, findRows(rows, lines)).read(),
  );
}

bool _hasText(PageText page) =>
    !page.isPicture &&
    page.letters.where((letter) => letter.text.trim().isNotEmpty).length >=
        PlanTextLimits.lettersOnAPage;

/// Whether the title's lines and the footer are all there. The PWD-888 has
/// the title's first line too.
bool _isForm(PlanForm form, List<PageLine> lines) =>
    [...form.title, form.footer]
        .map(planWording)
        .every(
          (text) => lines.any((line) => labelPlaces(line, text).isNotEmpty),
        );

/// What takes a place on these pages to TPWD's, from the form's longest
/// lines: 1 and 0 for a page of its own size.
({double scale, double across}) _scaleOf(
  List<PlanFormRow> rows,
  List<PageLine> lines,
) {
  final found = <({double scale, double left, double formLeft})>[];
  for (final row in rows) {
    if (row.anchors.length > 1 || row.boxes.isNotEmpty) continue;
    final anchor = row.anchors.single;
    final wording = row.wordings.single;
    if (wording.length < PlanTextLimits.scaleLetters) continue;
    final places = [for (final line in lines) ...labelPlaces(line, wording)];
    if (places.length != 1) continue;
    final (:left, :right, first: _, last: _) = places.single;
    found.add((
      scale: anchor.place.width / (right - left),
      left: left,
      formLeft: anchor.place.left,
    ));
  }
  if (found.isEmpty) return (scale: 1, across: 0);
  double middle(Iterable<double> values) {
    final sorted = [...values]..sort();
    return sorted[sorted.length ~/ 2];
  }

  var scale = middle(found.map((f) => f.scale));
  if (scale < PlanTextLimits.scaleLeast ||
      scale > PlanTextLimits.scaleMost ||
      (scale - 1).abs() < PlanTextLimits.scaleSame) {
    scale = 1;
  }
  final across = middle(found.map((f) => f.formLeft - f.left * scale));
  return (scale: scale, across: across.abs() < 1 ? 0 : across);
}

/// [lines] without each page's footer and what is under it.
List<PageLine> _withoutFooters(PlanForm form, List<PageLine> lines) {
  final footer = planWording(form.footer);
  final foot = <int, double>{
    for (final line in lines)
      if (labelPlaces(line, footer).isNotEmpty) line.page: line.baseline,
  };
  return [
    for (final line in lines)
      if (line.baseline <
          (foot[line.page] ?? double.infinity) - PlanTextLimits.sameLine)
        line,
  ];
}

/// Letters of an answer on one line, or of something that is no answer.
final class _Piece {
  _Piece(this.page, this.letters);

  final int page;
  final List<LineLetter> letters;

  double get left => letters.first.left;
  double get right => letters.map((l) => l.right).reduce(math.max);

  late final double baseline = () {
    final all = [for (final letter in letters) letter.baseline]..sort();
    return all[all.length ~/ 2];
  }();

  /// Whether it was typed as one: each letter is known, all are on one
  /// baseline (a raised "st" isn't), and they are one after another in the
  /// file, with nothing written over them.
  late final bool isClear = letters.indexed.every((at) {
    final (i, letter) = at;
    return !letter.isUnclear &&
        (letter.baseline - baseline).abs() < PlanTextLimits.sameLine / 2 &&
        (i == 0 || letter.order == letters[i - 1].order + 1);
  });

  String get text {
    final text = StringBuffer();
    for (final (i, letter) in letters.indexed) {
      if (i > 0 && letter.startsWord(letters[i - 1])) text.write(' ');
      text.write(letter.written);
    }
    return text.toString();
  }
}

final class _AnswerReader {
  _AnswerReader(this.form, this.rows, this.lines, this.found);

  final PlanForm form;
  final List<PlanFormRow> rows;

  /// The pages' lines, in order.
  final List<PageLine> lines;

  /// Where each of [rows] is.
  final List<FoundRow?> found;

  /// The pages that have text over their footer.
  late final Set<int> _pages = {for (final line in lines) line.page};

  /// The rows none of whose fields are read.
  final _unread = <int>{};

  final _texts = <int, String>{};
  final _loose = <PlanLooseText>[];

  /// The letters that aren't the form's wording, by line.
  late final List<List<LineLetter>> _left = [
    for (final line in lines) [...line.letters],
  ];

  PlanAnswers read() {
    for (final (r, place) in found.indexed) {
      if (place == null) {
        // Its answers can't be told from its neighbors'.
        _unread.addAll([r - 1, r, r + 1]);
      } else {
        _takeWording(rows[r], place);
      }
    }
    var above = -1;
    for (var r = 0; r < rows.length; r++) {
      if (found[r] == null || rows[r].isTopOfNext && r + 1 < rows.length) {
        continue;
      }
      // Part I's table is read as a whole.
      var last = r;
      while (rows[last].isCentered &&
          last + 1 < rows.length &&
          rows[last + 1].isCentered &&
          found[last + 1] != null) {
        last++;
      }
      _readBand(above, r, last);
      above = last;
      r = last;
    }
    _looseUnder(above);
    _looseUnread();
    return PlanAnswers(
      readBy: PlanReadBy.pdf,
      fields: [
        for (final field in form.fields)
          if (field.kind != PlanFormFieldKind.hidden && _isRead(field))
            PlanAnswer(number: field.number, text: _texts[field.number] ?? ''),
      ],
      loose: _loose,
    );
  }

  late final Map<int, int> _rowOf = {
    for (final (r, row) in rows.indexed)
      for (final field in row.fields) field.number: r,
  };

  bool _isRead(PlanFormField field) => !_unread.contains(_rowOf[field.number]);

  /// Takes [row]'s labels out of its line, and what a word processor prints
  /// again before one: a list's own "1." or bullet.
  void _takeWording(PlanFormRow row, FoundRow place) {
    final letters = lines[place.line].letters;
    final taken = <LineLetter>{
      for (final label in place.labels)
        ...letters.sublist(label.first, label.last + 1),
    };
    final before = letters.sublist(0, place.labels.first.first);
    final again = planWording([for (final l in before) l.text].join());
    final first = row.wordings.first;
    if (again.isNotEmpty &&
        first.startsWith(again) &&
        RegExp(r'^(?:[0-9]+\.|\*)$').hasMatch(again)) {
      taken.addAll(before);
    }
    _left[place.line].removeWhere(taken.contains);
  }

  // -------------------------------------------------------------------------
  // Between one row and the next.

  /// How far under a row's own line something is still on it.
  static const _onLine = PlanTextLimits.sameLine + 1;

  /// Reads what is under row [above] (-1 for the file's start), down to row
  /// [last], whose fields and those of the rows from [first] on are there.
  void _readBand(int above, int first, int last) {
    final from = above < 0 ? null : found[above];
    final to = lines[found[last]!.line];
    final start = from == null ? null : lines[from.line];
    // A row that wasn't found may be between, or a page with nothing to read:
    // a picture, or one whose text was lost. Then nothing is sure.
    final between = [for (var r = above + 1; r < first; r++) r];
    final whole =
        between.every((r) => rows[r].isTopOfNext && found[r] != null) &&
        (start == null ||
            [for (var page = start.page + 1; page < to.page; page++) page]
                .every(_pages.contains));
    // An answer in the table goes on under its last row's label.
    final next = rows[last].isCentered && last + 1 < rows.length
        ? found[last + 1]
        : null;
    final band = <int>[
      for (final (l, line) in lines.indexed)
        if (_left[l].isNotEmpty &&
            (start == null || _isAfter(line, start)) &&
            (!_isAfter(line, to) || next != null && l < next.line))
          l,
    ];
    final fields = _BandFields(rows, above, first, last);
    final pieces = <PlanFormField, List<_Piece>>{};
    final table = <_Piece>[];
    // Text that is nowhere an answer can be: on a row's own line it is that
    // row's, and between two it can be either's.
    void refuse(_Piece piece, {int? row}) {
      _say(piece.text, above);
      row != null
          ? _unread.add(row)
          : _unread.addAll([above, for (var r = first; r <= last; r++) r]);
    }

    for (final l in band) {
      final own = [
        for (var r = first; r <= last; r++)
          if (_isOn(lines[l], lines[found[r]!.line])) r,
      ].firstOrNull;
      for (final piece in _piecesOf(l, own, fields)) {
        final (:field, :letters) = piece;
        final at = _Piece(lines[l].page, letters);
        if (field == null || !at.isClear) {
          refuse(at, row: own);
        } else if (rows[_rowOf[field.number]!].isCentered) {
          table.add(at);
        } else {
          (pieces[field] ??= []).add(at);
        }
      }
      _left[l].clear();
    }
    // The blank under the row before comes first: the next row's answers
    // start under it.
    final under = fields.under;
    double? reached;
    if (under != null) {
      final answer = pieces.remove(under) ?? const [];
      final baseline = start!.baseline + _fromLabel(under, above);
      if (answer.isEmpty) {
        reached = baseline;
      } else if (_isUnder(answer, under, start, baseline)) {
        _give(under, answer);
        if (answer.last.page == start.page) reached = answer.last.baseline;
      } else {
        answer.forEach(refuse);
      }
    }
    for (final MapEntry(key: field, value: answer) in pieces.entries) {
      final row = _rowOf[field.number]!;
      final isOver = field.side == AnchorSide.over;
      final fits =
          _endsOnItsLine(answer, field, row, isOver: isOver) &&
          (answer.length == 1 ||
              _startsUnder(answer, field, above, first, reached));
      if (fits) {
        _give(field, answer);
      } else {
        answer.forEach(refuse);
      }
    }
    if (table.isNotEmpty) _readTable(table, first, last, refuse);
    if (!whole) {
      _unread.addAll([above, first]);
    }
  }

  static bool _isAfter(PageLine line, PageLine row) =>
      line.page > row.page ||
      line.page == row.page && line.baseline > row.baseline + _onLine;

  static bool _isOn(PageLine line, PageLine row) =>
      line.page == row.page && (line.baseline - row.baseline).abs() <= _onLine;

  /// How far [field]'s line of type is under row [r]'s labels, on the form.
  double _fromLabel(PlanFormField field, int r) =>
      blankBaseline(field) - rows[r].baseline;

  /// Line [l]'s letters in pieces, each with the field it is where the form
  /// has it; null for one that is nowhere. [own] is the row whose line it
  /// is.
  List<({PlanFormField? field, List<LineLetter> letters})> _piecesOf(
    int l,
    int? own,
    _BandFields fields,
  ) {
    final words = <List<LineLetter>>[];
    for (final letter in _left[l]) {
      if (words.isEmpty || letter.startsWord(words.last.last)) words.add([]);
      words.last.add(letter);
    }
    final pieces = <({PlanFormField? field, List<LineLetter> letters})>[];
    PlanFormField? field;
    double? end;
    for (final word in words) {
      final left = word.first.left;
      final right = word.map((letter) => letter.right).reduce(math.max);
      final box = own == null ? null : _boxAt(own, left, right);
      if (box != null) {
        // Two marks in one box are no answer.
        final twice = pieces.any((piece) => piece.field == box);
        pieces.add((field: twice ? null : box, letters: word));
        (field, end) = (null, null);
        continue;
      }
      final goesOn =
          field != null &&
          left - end! < PlanTextLimits.wordGap &&
          right <= field.place!.right + PlanTextLimits.blankEnd;
      if (goesOn) {
        pieces.last.letters.addAll(word);
      } else {
        field = fields.blankAt(left, right, own: own);
        // A second piece in one blank on one line: a tab, or something else.
        if (pieces.any((piece) => piece.field == field)) field = null;
        pieces.add((field: field, letters: [...word]));
      }
      end = right;
    }
    // What is right after a piece that fits nowhere, or before it in the
    // same blank, isn't sure either: its row is unread, so all is refused.
    return pieces;
  }

  /// The box of row [r] that something from [left] to [right] is in, by its
  /// distance from the box's label where that is now.
  PlanFormField? _boxAt(int r, double left, double right) {
    for (final box in rows[r].boxes) {
      final i = rows[r].anchors.indexOf(box.anchor!);
      final label = found[r]!.labels[i].left;
      final edge = label - (box.anchor!.place.left - box.place!.left);
      if (right <= label - PlanTextLimits.tickNear &&
          left >= edge + PlanTextLimits.tickLeft &&
          left <= edge + PlanTextLimits.tickRight) {
        return box;
      }
    }
    return null;
  }

  /// Whether [answer] is one: its lines go down from where the form starts
  /// it, [baseline] under label's line [label].
  bool _isUnder(
    List<_Piece> answer,
    PlanFormField field,
    PageLine label,
    double baseline,
  ) {
    final first = answer.first;
    final starts = first.page == label.page
        ? (first.baseline - baseline).abs() <= PlanTextLimits.underLine
        : first.page == label.page + 1 &&
              first.baseline <= PlanTextLimits.pageTop;
    return starts && _areLines(answer, field, isUnder: true);
  }

  /// Whether [answer]'s last line is where the form has it beside, or over,
  /// its label's line in row [r], and the others are straight over it.
  bool _endsOnItsLine(
    List<_Piece> answer,
    PlanFormField field,
    int r, {
    required bool isOver,
  }) {
    final row = lines[found[r]!.line];
    final off = answer.last.baseline - row.baseline - _fromLabel(field, r);
    return answer.last.page == row.page &&
        off.abs() <=
            (isOver ? PlanTextLimits.underLine : PlanTextLimits.answerLine) &&
        _areLines(answer, field);
  }

  /// Whether [answer]'s pieces are lines one under the other. An empty line
  /// can be between two on one page, but not where the page turns: there it
  /// may be another answer's end.
  bool _areLines(
    List<_Piece> answer,
    PlanFormField field, {
    bool isUnder = false,
  }) {
    final pitch = blankPitch(field);
    final onePage = answer.first.page == answer.last.page;
    for (var i = 1; i < answer.length; i++) {
      final (before, line) = (answer[i - 1], answer[i]);
      if (before.page != line.page) {
        if (line.page != before.page + 1 ||
            line.baseline > PlanTextLimits.pageTop) {
          return false;
        }
        continue;
      }
      final down = line.baseline - before.baseline;
      final most = onePage || isUnder ? PlanTextLimits.linePitches : 1;
      final pitches = (down / pitch).round();
      if (pitches < 1 ||
          pitches > most ||
          (down - pitches * pitch).abs() > PlanTextLimits.linePitchOff) {
        return false;
      }
    }
    return true;
  }

  /// Whether a wrapped [answer]'s first line can't be the end of an answer
  /// in the row [above] row [first]. [reached] is where the blank under the
  /// row above ends, when it has one.
  ///
  /// On one page it can't: cells sit on their row's last line, and the lines
  /// of [answer] are known to go straight down to it. Where the page ends
  /// before that line, LibreOffice puts the end of the answer above there.
  bool _startsUnder(
    List<_Piece> answer,
    PlanFormField field,
    int above,
    int first,
    double? reached,
  ) {
    if (above < 0) return true;
    final before = lines[found[above]!.line];
    final line = answer.first;
    if (line.page != before.page || line.page == answer.last.page) return true;
    final under = rows[above].under;
    if (under != null && reached == null) return false;
    final down = line.baseline - (reached ?? before.baseline);
    final pitch = blankPitch(field);
    if ((down - pitch).abs() <= PlanTextLimits.linePitchOff) return false;
    if (rows[first].page != rows[above].page) return down > pitch;
    // The row's own first line can be the top of a label of two.
    final top = first > above + 1 ? above + 1 : first;
    final starts = field.side == AnchorSide.over
        ? blankBaseline(field)
        : rows[top].baseline;
    final gap =
        starts - (under == null ? rows[above].baseline : blankBaseline(under));
    return down >= gap * PlanTextLimits.firstLineGap;
  }

  // -------------------------------------------------------------------------
  // Part I's table, whose cells sit in the middle of their rows.

  /// Gives [table]'s pieces to the blanks of rows [first] to [last]: an
  /// answer's lines are as far over its label's line as under it.
  void _readTable(
    List<_Piece> table,
    int first,
    int last,
    void Function(_Piece piece, {int? row}) refuse,
  ) {
    final given = <_Piece, PlanFormField>{};
    final twice = <_Piece>{};
    for (var r = first; r <= last; r++) {
      final label = lines[found[r]!.line];
      for (final field in rows[r].blanks) {
        final pitch = blankPitch(field);
        final middle = label.baseline + _fromLabel(field, r);
        _Piece? at(double baseline) => [
          for (final piece in table)
            if (piece.page == label.page &&
                _startsIn(field, piece.left) &&
                piece.right <= field.place!.right + PlanTextLimits.blankEnd &&
                (piece.baseline - baseline).abs() <= PlanTextLimits.answerLine)
              piece,
        ].firstOrNull;
        final answer = [?at(middle)];
        for (var half = answer.isEmpty ? 0.5 : 1.0; ; half++) {
          final over = at(middle - half * pitch);
          final under = at(middle + half * pitch);
          if (over == null || under == null) break;
          answer
            ..insert(0, over)
            ..add(under);
        }
        if (answer.isEmpty) continue;
        for (final piece in answer) {
          if (given.containsKey(piece)) twice.add(piece);
          given[piece] = field;
        }
        _give(field, answer);
      }
    }
    for (final piece in table) {
      if (!given.containsKey(piece) || twice.contains(piece)) refuse(piece);
    }
  }

  static bool _startsIn(PlanFormField field, double left) {
    final off = left - field.place!.left;
    return off >= PlanTextLimits.blankLeft && off <= PlanTextLimits.blankRight;
  }

  // -------------------------------------------------------------------------

  void _give(PlanFormField field, List<_Piece> answer) =>
      _texts[field.number] = [for (final piece in answer) piece.text]
          .join('\n');

  /// Keeps the answers of rows that aren't read, to show: a tick with its
  /// box's label, as the page has it.
  void _looseUnread() {
    for (final field in form.fields) {
      final text = _texts[field.number];
      if (text == null || _isRead(field)) continue;
      _loose.add(
        PlanLooseText(
          field.kind == PlanFormFieldKind.box ? '$text ${field.label}' : text,
          after: field.number,
        ),
      );
    }
  }

  /// Keeps what is under row [above], the form's last, to show.
  void _looseUnder(int above) {
    final start = above < 0 ? null : lines[found[above]!.line];
    for (final (l, line) in lines.indexed) {
      if (_left[l].isNotEmpty && (start == null || _isAfter(line, start))) {
        _say(_Piece(line.page, _left[l]).text, above);
      }
    }
  }

  late final String _wording = [for (final row in rows) ...row.wordings]
      .join('\n');

  /// Shows [text] as written in no field, after row [above]'s. The form's
  /// own words, where a row of it wasn't found, aren't written by anyone.
  void _say(String text, int above) {
    final wording = planWording(text);
    if (wording.length > 3 && _wording.contains(wording)) return;
    int? after;
    for (var r = 0; r <= above; r++) {
      for (final field in rows[r].fields) {
        after = math.max(after ?? 0, field.number);
      }
    }
    _loose.add(PlanLooseText(text, after: after));
  }
}

/// The fields with an answer between one row and the next.
final class _BandFields {
  _BandFields(List<PlanFormRow> rows, int above, int first, int last)
    : under = above < 0 ? null : rows[above].under,
      blanks = [
        for (var r = first; r <= last; r++) ...[
          for (final field in rows[r].blanks) (field: field, row: r),
          for (final field in rows[r].over) (field: field, row: -1),
        ],
      ];

  /// The blank under the row above.
  final PlanFormField? under;

  /// The rows' own blanks, each with the row whose line it ends on, or -1
  /// for one over its label.
  final List<({PlanFormField field, int row})> blanks;

  /// The blank a word from [left] to [right] can begin a line of. [own] is
  /// the row whose line it is on, which has only its own blanks and is never
  /// the line of a blank over or under it.
  PlanFormField? blankAt(double left, double right, {int? own}) {
    bool holds(PlanFormField field) =>
        _AnswerReader._startsIn(field, left) &&
        right <= field.place!.right + PlanTextLimits.blankEnd;
    if (own == null) {
      if (under case final field? when holds(field)) return field;
    }
    return [
      for (final (:field, :row) in blanks)
        if ((own == null || row == own) && holds(field)) field,
    ].firstOrNull;
  }
}
