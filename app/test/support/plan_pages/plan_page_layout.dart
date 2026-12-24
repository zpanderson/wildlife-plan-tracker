// The PWD-885's pages laid out from its data file with invented answers
// (S14-5; plan-reading design 6.3, 6.7): where every word, box and rule goes,
// for the PDF (plan_page_pdf.dart) and the pictures (plan_page_pictures.dart)
// alike. Test support only.
//
// It moves things as Word does with TPWD's own file, whose rows were read:
// - an answer wraps in its cell, and its row and everything after it move
//   down, onto the next page when they don't fit. A row moves whole; one
//   taller than a page goes on over the next;
// - a row's cells sit on its last line, so a wrapped answer starts above its
//   label. Part I's sit in the row's middle, so its label is between lines;
// - the form has no page breaks. Once a page has run over, the pages after
//   it follow on.
//
// Not drawn, because the data file doesn't hold them: the logo, the frames
// round the parts and the gray behind the headings.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart' show PdfFontMetrics, TtfParser;
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';

/// The app's fonts, as the bytes of their files, so a test on a device can
/// give them from its assets.
final class PlanPageFonts {
  PlanPageFonts(this.bytes)
    : metrics = {
        for (final MapEntry(:key, :value) in bytes.entries)
          key: FontMetrics.parse(value),
      },
      _shapes = {
        for (final MapEntry(:key, :value) in bytes.entries)
          key: TtfParser(ByteData.sublistView(value)),
      };

  /// From the app's own files. Tests run from app/.
  factory PlanPageFonts.fromFiles() => PlanPageFonts({
    for (final file in FormFontFile.values)
      file: File(file.asset).readAsBytesSync(),
  });

  final Map<FormFontFile, Uint8List> bytes;
  final Map<FormFontFile, FontMetrics> metrics;
  final Map<FormFontFile, TtfParser> _shapes;

  /// The smallest rectangle around [text]'s letters at one point: up from
  /// the baseline, so `top` is its lowest point.
  PdfFontMetrics _around(FormFontFile file, String text) {
    final font = _shapes[file]!;
    return PdfFontMetrics.append([
      for (final rune in text.runes)
        font.glyphInfoMap[font.charToGlyphIndexMap[rune]] ??
            PdfFontMetrics.zero,
    ]);
  }
}

/// Something drawn on a page.
sealed class PlanMark {
  const PlanMark();
}

/// Words on one line, from [x] on [baseline], in points from the page's top
/// left.
final class PlanText extends PlanMark {
  const PlanText(this.text, this.x, this.baseline, this.font, this.size);

  final String text;
  final double x;
  final double baseline;
  final FormFontFile font;
  final double size;
}

/// The border of the check box [field]: its outer edges.
final class PlanBox extends PlanMark {
  const PlanBox(this.field, this.place);

  final PlanFormField field;
  final FormRect place;
}

/// The rule under the blank [field].
final class PlanRule extends PlanMark {
  const PlanRule(this.field, this.left, this.right, this.y);

  final PlanFormField field;
  final double left;
  final double right;
  final double y;
}

/// A line of an answer as it was drawn.
typedef PlanAnswerLine = ({int page, String text, double x, double baseline});

/// An answer that was drawn: what a reader should find.
final class DrawnAnswer {
  const DrawnAnswer(this.field, this.text, this.lines);

  final PlanFormField field;

  /// As it was given.
  final String text;

  /// The lines it was drawn on, in order, each on its page (from 1).
  final List<PlanAnswerLine> lines;

  bool get wrapped => lines.length > 1;
}

/// The form's pages with their answers.
final class PlanPages {
  const PlanPages(this.form, this.fonts, this.answers, this.pages);

  final PlanForm form;
  final PlanPageFonts fonts;

  /// The answers drawn, by their fields' numbers. Every other field is
  /// empty.
  final Map<int, DrawnAnswer> answers;

  /// Each page's marks: a row at a time, and in a row a cell at a time with
  /// all its lines, as LibreOffice writes a page.
  final List<List<PlanMark>> pages;
}

/// Draws [form] with [answers], by its fields' keys: any text in a blank,
/// and in a box what was typed to tick it, such as `X`.
///
/// Throws an [ArgumentError] for an answer that can't be drawn: a key the
/// form doesn't have, no text, a letter the font lacks, or a mark wider than
/// its box.
PlanPages layOutPlan(
  PlanForm form,
  Map<String, String> answers,
  PlanPageFonts fonts,
) => _Layout(form, fonts, answers).lay();

/// The en spaces Word shows in an empty blank and an empty box. They print
/// nothing and are in the PDF's text.
const emptyBlank = '\u2002\u2002\u2002\u2002\u2002';
const emptyBox = '\u2002\u2002';

const _wordingSizes = [7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 14.0];
const _boxSize = 8.0;

/// A box's outer edge below its row's baseline.
const _boxBelow = 2.2;

/// A blank's line of type, in ems, and its baseline above its bottom.
const _lineOfType = 1.117;
const _baselineUp = 0.19;

/// The first baseline on a page and the last, as on TPWD's.
const _firstBaseline = 82.3;
const _lastBaseline = 716.0;

/// Baselines this near are one row, and wording this near over a row is
/// wrapped wording of that row.
const _sameRow = 3.0;
const _sameCell = 13.0;

/// From one of TPWD's pages to the next, when they follow on.
const _betweenPages = 18.0;

/// A printed thing on TPWD's page, before rows are made of them.
typedef _Printed = ({
  double left,
  double baseline,
  PlanFormAnchor? anchor,
  PlanFormField? field,
});

final class _Row {
  final printed = <_Printed>[];

  bool get hasField => printed.any((p) => p.field != null);
  double get first => printed.map((p) => p.baseline).reduce(math.min);
  double get last => printed.map((p) => p.baseline).reduce(math.max);
}

final class _Layout {
  _Layout(this.form, this.fonts, Map<String, String> answers) {
    for (final MapEntry(:key, value: text) in answers.entries) {
      final field = form.fieldByKey(key);
      if (field == null || field.kind == PlanFormFieldKind.hidden) {
        throw ArgumentError.value(key, 'answers', 'No box or blank');
      }
      if (text.trim().isEmpty) {
        throw ArgumentError.value(text, key, 'No text');
      }
      _typed[field.number] = text;
    }
  }

  final PlanForm form;
  final PlanPageFonts fonts;
  final _typed = <int, String>{};
  final _pages = <List<PlanMark>>[];
  final _drawn = <int, DrawnAnswer>{};

  /// The baseline of the last line drawn, on the last page.
  double _at = 0;

  /// Whether a page has run over, so that what comes after follows on.
  bool _ranOver = false;

  PlanPages lay() {
    for (var page = 1; page <= form.pages; page++) {
      final rows = _rows(page);
      double? before;
      for (final row in rows) {
        if (before == null && !_ranOver) {
          _pages.add([]);
          _lay(row, row.first);
        } else {
          final gap = before == null ? _betweenPages : row.first - before;
          _lay(row, _at + gap);
        }
        before = row.last;
      }
    }
    for (final (i, page) in _pages.indexed) {
      page.addAll([
        PlanText(form.footer, 72, 745, FormFontFile.sansRegular, 8),
        PlanText('${i + 1}', 303, 748.7, FormFontFile.serifRegular, 12),
        const PlanText('.', 72, 754.2, FormFontFile.sansRegular, 8),
      ]);
    }
    return PlanPages(form, fonts, _drawn, _pages);
  }

  /// The rows of TPWD's page [page], from the top.
  List<_Row> _rows(int page) {
    final printed = <_Printed>[
      for (final anchor in form.anchors)
        if (anchor.page == page)
          (
            left: anchor.place.left,
            baseline: _type(anchor).baseline,
            anchor: anchor,
            field: null,
          ),
      for (final field in form.fields)
        if (field.anchor?.page == page)
          (
            left: field.place!.left,
            baseline: switch (field.kind) {
              PlanFormFieldKind.box => field.place!.bottom - _boxBelow,
              _ => field.place!.bottom - _baselineUp * field.place!.height,
            },
            anchor: null,
            field: field,
          ),
    ]..sort((a, b) => a.baseline.compareTo(b.baseline));
    final lines = <_Row>[];
    for (final thing in printed) {
      if (lines.isEmpty || thing.baseline - lines.last.last > _sameRow) {
        lines.add(_Row());
      }
      lines.last.printed.add(thing);
    }
    // Wording that wraps over its row's last line, such as "Native" over
    // "Pasture/Grassland".
    final rows = <_Row>[];
    for (final line in lines) {
      if (rows.isNotEmpty &&
          !rows.last.hasField &&
          line.first - rows.last.last < _sameCell) {
        rows.last.printed.addAll(line.printed);
      } else {
        rows.add(line);
      }
    }
    return rows;
  }

  /// Lays [row] with its first line at [first], or on the next page when it
  /// ends too low.
  void _lay(_Row row, double first) {
    final answers = {
      for (final p in row.printed)
        if (p.field case final field?) field.number: _wrap(field),
    };
    // How far the row's last line is under its first, as printed, and as it
    // is with its answers.
    final asPrinted = row.last - row.first;
    var height = asPrinted;
    var pitch = 0.0;
    for (final p in row.printed) {
      final answer = answers[p.field?.number];
      if (answer == null || answer.lines.length == 1) continue;
      final needs =
          row.last - p.baseline + (answer.lines.length - 1) * answer.pitch;
      if (needs > height) (height, pitch) = (needs, answer.pitch);
    }
    final room = _lastBaseline - _firstBaseline;
    if (first + height > _lastBaseline) {
      _ranOver = true;
      if (height <= room || first > _lastBaseline) {
        _pages.add([]);
        first = _firstBaseline;
      }
    }

    // Where a line [down] from the row's first is: over as many pages as a
    // row taller than one needs.
    final startPage = _pages.length;
    ({int page, double y}) spot(double down) {
      if (first + down <= _lastBaseline || pitch == 0) {
        return (page: startPage, y: first + down);
      }
      final onFirst = ((_lastBaseline - first) / pitch).floor() + 1;
      final onEach = (room / pitch).floor() + 1;
      // A label's baseline is a little off its answer's: on the same line.
      final line = (down / pitch + 0.3).floor();
      final over = line - onFirst;
      if (over < 0) return (page: startPage, y: first + down);
      return (
        page: startPage + 1 + over ~/ onEach,
        y: _firstBaseline + over % onEach * pitch + down - line * pitch,
      );
    }

    void put(double down, PlanMark Function(double y) mark) {
      final (:page, :y) = spot(down);
      while (_pages.length < page) {
        _pages.add([]);
      }
      _pages[page - 1].add(mark(y));
    }

    // Part I's cells are centered in their row and every other's are at its
    // foot. Its first two blanks are in the title's frames, not its table.
    final centered = row.printed.any(
      (p) => p.field?.part == 'part1' && p.field!.number > 2,
    );
    double lift(double cellHeight) => centered ? (height - cellHeight) / 2 : 0;

    for (final cell in _cells(row)) {
      for (final p in cell) {
        // The thing's own line, from the row's last.
        final up = row.last - p.baseline;
        if (p.anchor case final anchor?) {
          final down = height - up - lift(asPrinted);
          for (final word in _words(anchor)) {
            put(down, (y) => word(y));
          }
          continue;
        }
        final field = p.field!;
        final place = field.place!;
        final answer = answers[field.number]!;
        final tall = (answer.lines.length - 1) * answer.pitch;
        final lines = <PlanAnswerLine>[];
        for (final (i, text) in answer.lines.indexed) {
          final down = height - up - lift(tall) - tall + i * answer.pitch;
          put(
            down,
            (y) => PlanText(text, answer.x, y, answer.font, answer.size),
          );
          final (:page, :y) = spot(down);
          lines.add((
            page: page,
            text: text.trimRight(),
            x: answer.x,
            baseline: y,
          ));
        }
        put(height - up, (y) {
          final bottom = y + place.bottom - p.baseline;
          return field.kind == PlanFormFieldKind.box
              ? PlanBox(
                  field,
                  FormRect(
                    place.left,
                    bottom - place.height,
                    place.right,
                    bottom,
                  ),
                )
              : PlanRule(field, place.left, place.right, bottom);
        });
        if (_typed[field.number] case final text?) {
          _drawn[field.number] = DrawnAnswer(field, text, lines);
        }
      }
    }
    _at = spot(height).y;
  }

  /// [row]'s cells from left to right, each with its things from the top:
  /// wording and the wording that wraps under it start at one place.
  List<List<_Printed>> _cells(_Row row) {
    final byLeft = [...row.printed]..sort((a, b) => a.left.compareTo(b.left));
    final cells = <List<_Printed>>[];
    for (final thing in byLeft) {
      if (cells.isNotEmpty &&
          thing.anchor != null &&
          cells.last.last.anchor != null &&
          thing.left - cells.last.first.left < _sameRow) {
        cells.last.add(thing);
      } else {
        cells.add([thing]);
      }
    }
    for (final cell in cells) {
      cell.sort((a, b) => a.baseline.compareTo(b.baseline));
    }
    return cells;
  }

  /// [field]'s answer, or its en spaces, as lines of type that fit its cell.
  ({List<String> lines, double x, double pitch, FormFontFile font, double size})
  _wrap(PlanFormField field) {
    final place = field.place!;
    final typed = _typed[field.number];
    final box = field.kind == PlanFormFieldKind.box;
    final size = box ? _boxSize : (place.height / _lineOfType).roundToDouble();
    // The form's own blanks are 11 pt Arial, but for three in Times New
    // Roman: the year, the account number and the goals.
    final font = switch (size) {
      _ when box => FormFontFile.sansBold,
      11 => FormFontFile.sansRegular,
      _ => FormFontFile.serifRegular,
    };
    final metrics = fonts.metrics[font]!;
    final text = typed ?? (box ? emptyBox : emptyBlank);
    for (final rune in text.runes) {
      if (rune != 0x0A && !metrics.has(rune)) {
        throw ArgumentError.value(text, field.key, 'Not in the font');
      }
    }
    final width = metrics.width(text, size);
    if (box && typed != null && (width > place.width || text.contains('\n'))) {
      throw ArgumentError.value(text, field.key, 'Wider than its box');
    }
    return (
      lines: box || typed == null
          ? [text]
          : [
              for (final paragraph in text.split('\n'))
                ..._fit(paragraph, metrics, size, place.width),
            ],
      x: box ? place.left + (place.width - width) / 2 : place.left,
      pitch: metrics.pitch(size),
      font: font,
      size: size,
    );
  }

  /// [text] broken after a space or a hyphen, or inside a word wider than
  /// [width]. A line broken at a space keeps it, past the cell's edge.
  static List<String> _fit(
    String text,
    FontMetrics metrics,
    double size,
    double width,
  ) {
    final lines = <String>[];
    var line = '';
    for (final piece in _pieces.allMatches(text).map((m) => m[0]!)) {
      if (metrics.width((line + piece).trimRight(), size) <= width) {
        line += piece;
        continue;
      }
      if (line.isNotEmpty) lines.add(line);
      line = '';
      for (final rune in piece.runes) {
        final letter = String.fromCharCode(rune);
        if (line.isNotEmpty &&
            letter != ' ' &&
            metrics.width(line + letter, size) > width) {
          lines.add(line);
          line = '';
        }
        line += letter;
      }
    }
    return [...lines, line];
  }

  static final _pieces = RegExp(r'[^ -]*(?:-| +|$)');

  /// [anchor]'s words, each to be drawn on a baseline. They are placed one
  /// by one so that they fill its rectangle: the data file has one space
  /// where the form may have two.
  List<PlanText Function(double y)> _words(PlanFormAnchor anchor) {
    final (:font, :size, baseline: _) = _type(anchor);
    final metrics = fonts.metrics[font]!;
    final around = fonts._around(font, anchor.text);
    final words = anchor.text.split(' ');
    final spare = anchor.place.width - (around.right - around.left) * size;
    final each = words.length == 1 ? 0.0 : spare / (words.length - 1);
    var x = anchor.place.left - around.left * size;
    final out = <PlanText Function(double)>[];
    for (final (i, word) in words.indexed) {
      final text = i == words.length - 1 ? word : '$word ';
      final at = x;
      out.add((y) => PlanText(text, at, y, font, size));
      x += metrics.width(text, size) + each;
    }
    return out;
  }

  final _types = <int, ({FormFontFile font, double size, double baseline})>{};

  /// [anchor]'s font, size and baseline, which its tight rectangle gives:
  /// the size and face whose letters fill it best.
  ({FormFontFile font, double size, double baseline}) _type(
    PlanFormAnchor anchor,
  ) => _types[anchor.id] ??= () {
    final place = anchor.place;
    var best = double.infinity;
    late ({FormFontFile font, double size, double baseline}) type;
    for (final font in [FormFontFile.sansRegular, FormFontFile.sansBold]) {
      final around = fonts._around(font, anchor.text);
      for (final size in _wordingSizes) {
        final high = (around.bottom - around.top) * size;
        final wide = (around.right - around.left) * size;
        final off =
            (high - place.height).abs() / place.height +
            (wide - place.width).abs() / place.width;
        if (off < best) {
          best = off;
          type = (
            font: font,
            size: size,
            baseline: place.bottom + around.top * size,
          );
        }
      }
    }
    return type;
  }();
}
