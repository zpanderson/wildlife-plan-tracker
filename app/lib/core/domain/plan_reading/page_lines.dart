/// A page's letters as lines of type (S14-6; plan-reading design 6.5, step
/// 2): by where they are, not by the order the file has them in.
library;

import 'dart:math' as math;

import 'page_text.dart';
import 'plan_form.dart';
import 'plan_text_limits.dart';

/// A letter on its line.
final class LineLetter {
  LineLetter({
    required this.text,
    required this.left,
    required this.right,
    required this.top,
    required this.bottom,
    required this.order,
    required this.spaceBefore,
  });

  final String text;
  final double left;
  double right;
  double top;
  double bottom;

  /// Its number among the file's letters without white space.
  final int order;

  /// Whether the file has white space before it.
  final bool spaceBefore;

  /// The baseline of the run of type it is in.
  late double baseline;

  /// Letters put on this one: accents.
  String marks = '';

  String get written => '$text$marks';

  /// Whether the file's letter is one no reader can know: a font without
  /// its letters' names gives these.
  late final bool isUnclear = written.runes.any(
    (rune) =>
        rune < 0x20 ||
        rune >= 0x7F && rune < 0xA0 ||
        rune >= 0xE000 && rune <= 0xF8FF ||
        rune >= 0xFFF0,
  );

  /// Whether a word begins with it, when [before] is the letter left of it.
  bool startsWord(LineLetter? before) =>
      before == null || spaceBefore || order != before.order + 1;
}

/// One line of type: letters on one baseline, from the left.
final class PageLine {
  PageLine(this.page, this.baseline, this.letters) {
    final wording = StringBuffer();
    for (final (i, letter) in letters.indexed) {
      final text = planWording(letter.text);
      wording.write(text);
      for (var k = 0; k < text.length; k++) {
        _letterAt.add(i);
      }
    }
    this.wording = wording.toString();
  }

  /// From 1.
  final int page;
  final double baseline;
  final List<LineLetter> letters;

  /// The letters as [planWording] gives them.
  late final String wording;
  final _letterAt = <int>[];

  /// The letter that [wording]'s character [at] is of.
  int letterAt(int at) => _letterAt[at];
}

/// [text] as the form's wording is compared in a PDF: without white space,
/// and with one kind of quote and one of hyphen. Stricter than
/// `comparableWording`, because an answer can be nearly a label.
String planWording(String text) => text
    .replaceAll(RegExp(r'\s'), '')
    .replaceAll(RegExp('[\u2018\u2019`\u00B4]'), "'")
    .replaceAll(RegExp('[\u201C\u201D]'), '"')
    .replaceAll(RegExp('[\u2010-\u2015\u2212\u00AD]'), '-')
    .replaceAll('\u2026', '...');

const _ligatures = {
  '\uFB00': 'ff',
  '\uFB01': 'fi',
  '\uFB02': 'fl',
  '\uFB03': 'ffi',
  '\uFB04': 'ffl',
  // PDFium's marks for a hyphen at a line's end.
  '\uFFFE': '-',
  '\u0002': '-',
  // Word's check marks in its Wingdings font.
  '\uF0FC': '\u2713',
  '\uF0FB': '\u2612',
  '\uF0FE': '\u2612',
};

final _space = RegExp(r'^\s*$');
final _mark = RegExp(r'^\p{M}+$', unicode: true);

/// Letters that go under the baseline, and signs that don't stand on it.
final _descends = RegExp(r'[gjpqy()\[\]{}Q,;|@$\u00E7\u00C7]');
final _floats = RegExp(
  '[-\'"*~^`\u00B4\u00B0\u00B7\u2010-\u2015\u2018-\u201F\u2022\u2212=+<>/\\\\_'
  '\u2713\u2714\u221A\u2611\u2612]',
);

/// [page]'s lines, from the top. [scale] and [across] take a point's place
/// across the page to TPWD's: `x * scale + across`.
List<PageLine> pageLines(
  PageText page,
  int number, {
  double scale = 1,
  double across = 0,
}) {
  final letters = <LineLetter>[];
  var spaceBefore = false;
  for (final PageLetter(:text, :place) in page.letters) {
    final known = _ligatures[text] ?? text;
    if (_space.hasMatch(known)) {
      spaceBefore = true;
      continue;
    }
    if (_mark.hasMatch(known) && letters.isNotEmpty && !spaceBefore) {
      letters.last.marks += known;
      continue;
    }
    letters.add(
      LineLetter(
        text: known,
        left: place.left * scale + across,
        right: place.right * scale + across,
        top: place.top * scale,
        bottom: place.bottom * scale,
        order: letters.length,
        spaceBefore: spaceBefore,
      ),
    );
    spaceBefore = false;
  }
  final runs = _runs(letters)
    ..sort((a, b) => a.first.baseline.compareTo(b.first.baseline));
  final lines = <List<LineLetter>>[];
  var first = double.negativeInfinity;
  for (final run in runs) {
    if (run.first.baseline - first > PlanTextLimits.sameLine) {
      lines.add([]);
      first = run.first.baseline;
    }
    lines.last.addAll(run);
  }
  return [
    for (final line in lines)
      PageLine(
        number,
        _median([for (final l in line) l.baseline]),
        [...line]..sort((a, b) {
          final byLeft = a.left.compareTo(b.left);
          return byLeft != 0 ? byLeft : a.order.compareTo(b.order);
        }),
      ),
  ];
}

/// The letters as runs of type: one after another in the file and on one
/// baseline, which each of them is given.
List<List<LineLetter>> _runs(List<LineLetter> letters) {
  final runs = <List<LineLetter>>[];
  double? standing;
  for (final letter in letters) {
    final stands = _stands(letter) ? letter.bottom : null;
    var joins = false;
    if (runs.isNotEmpty) {
      final before = runs.last.last;
      final across =
          letter.left - before.right < PlanTextLimits.runOn &&
          letter.left > before.left - PlanTextLimits.runBack;
      final level = stands != null && standing != null
          ? (stands - standing).abs() < 1.5
          : letter.top < before.bottom + 1 &&
                letter.bottom > before.top - 1 &&
                // A run that has only signs yet takes any size of letter.
                (standing == null || letter.bottom < standing + 5);
      joins = across && level;
    }
    if (!joins) {
      runs.add([]);
      standing = null;
    }
    runs.last.add(letter);
    standing ??= stands;
  }
  void give(List<LineLetter> run, double baseline) {
    for (final letter in run) {
      letter.baseline = baseline;
    }
  }

  final signs = <List<LineLetter>>[];
  final words = <List<LineLetter>>[];
  for (final run in runs) {
    final standing = [
      for (final letter in run)
        if (_stands(letter)) letter.bottom,
    ];
    if (standing.isEmpty && run.every((l) => _floats.hasMatch(l.text))) {
      signs.add(run);
      continue;
    }
    words.add(run);
    give(
      run,
      _median(
        standing.isNotEmpty
            ? standing
            : [
                for (final letter in run)
                  _baselineOf(letter.text, letter.top, letter.bottom),
              ],
      ),
    );
  }
  // A sign alone doesn't say where its line is: the words nearest it do.
  for (final run in signs) {
    final LineLetter(:left, :right, :top, :bottom) = run.first;
    final middle = (top + bottom) / 2;
    double? baseline;
    var nearest = double.infinity;
    for (final word in words) {
      final high = word.map((l) => l.bottom - l.top).reduce(math.max);
      if (middle > word.first.baseline ||
          middle < word.first.baseline - math.max(high, 6) * 1.2) {
        continue;
      }
      final off = math.max(
        math.max(word.first.left - right, left - word.last.right),
        0.0,
      );
      if (off < nearest) (nearest, baseline) = (off, word.first.baseline);
    }
    give(run, baseline ?? _baselineOf(run.first.text, top, bottom));
  }
  return runs;
}

bool _stands(LineLetter letter) =>
    !_descends.hasMatch(letter.text) && !_floats.hasMatch(letter.text);

/// A baseline from the rectangle around [text]'s letters: how far under it
/// they go, in Arial's measures. A hyphen or a quote alone is a guess.
double _baselineOf(String text, double top, double bottom) {
  final deep = RegExp(r'[gjpqy()\[\]{}|@]').hasMatch(text)
      ? 0.21
      : RegExp('[,;]').hasMatch(text)
      ? 0.15
      : 0.0;
  if (deep == 0) {
    // A hyphen stands a quarter of its type's size over the baseline.
    return RegExp('^[-\u2010-\u2015]+\$').hasMatch(text)
        ? bottom + 2.6
        : bottom;
  }
  final tall = RegExp(r'''[A-Z0-9bdfhkltij()\[\]{}|'"/#%&!?@]''').hasMatch(text)
      ? 0.72
      : RegExp('[a-z]').hasMatch(text)
      ? 0.53
      : 0.0;
  if (tall == 0) return bottom - 1.6;
  return bottom - (bottom - top) * deep / (tall + deep);
}

/// The baseline of [anchor] on TPWD's page.
double anchorBaseline(PlanFormAnchor anchor) =>
    _baselineOf(anchor.text, anchor.place.top, anchor.place.bottom);

double _median(List<double> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}
