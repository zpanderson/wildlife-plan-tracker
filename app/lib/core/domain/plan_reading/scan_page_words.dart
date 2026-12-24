/// The words recognized on a page, set straight and brought to the size of
/// TPWD's page, as lines of letters (S14-8; plan-reading design 6.6): what
/// the reader that goes by place needs, whichever way the page was held.
library;

import 'dart:math' as math;

import 'page_lines.dart' as page_lines;
import 'plan_form.dart';
import 'scan_limits.dart';
import 'scanned_page.dart';

/// Where a page is in its picture: turned by [turn] radians, [scale] points
/// to a pixel, and [across] to the right.
///
/// Down the page only distances count, since answers push the form down, so
/// its top is wherever the picture's is.
final class ScanFrame {
  ScanFrame({required this.turn, required this.scale, this.across = 0})
    : _sine = math.sin(turn),
      _cosine = math.cos(turn);

  final double turn;
  final double scale;
  final double across;
  final double _sine;
  final double _cosine;

  /// The picture's point ([x], [y]), in pixels, on TPWD's page.
  math.Point<double> onPage(num x, num y) => math.Point(
    (x * _cosine + y * _sine) * scale + across,
    (y * _cosine - x * _sine) * scale,
  );

  /// The page's point ([x], [y]) in the picture.
  math.Point<double> inPicture(double x, double y) {
    final (along, down) = ((x - across) / scale, y / scale);
    return math.Point(
      along * _cosine - down * _sine,
      along * _sine + down * _cosine,
    );
  }
}

typedef _Slope = ({double turn, double weight});

/// How far [lines] are turned clockwise, in radians, whichever way up the
/// page is: null when they don't mostly run one way.
///
/// It is the middle one of the slopes of those that do, each counted by its
/// length.
double? scanTurn(List<PageLine> lines) {
  const quarter = math.pi / 2;
  final ways = List.generate(4, (_) => <_Slope>[]);
  var all = 0.0;
  for (final line in lines) {
    if (line.corners case [final left, final right, _, final under]) {
      final weight = left.distanceTo(right);
      if (weight == 0) continue;
      all += weight;
      // Words in a box that is taller than it is wide don't run along it.
      final letters = line.words.fold(0, (sum, word) => sum + word.text.length);
      if (letters > 3 && left.distanceTo(under) > weight) continue;
      final turn = math.atan2(right.y - left.y, right.x - left.x);
      final way = (turn / quarter).round();
      ways[way % 4].add((turn: turn - way * quarter, weight: weight));
    }
  }
  double length(List<_Slope> lines) =>
      lines.fold(0.0, (sum, line) => sum + line.weight);
  final most = ways.reduce((a, b) => length(b) > length(a) ? b : a);
  if (length(most) == 0 || length(most) < all * ScanLimits.oneWay) return null;
  most.sort((a, b) => a.turn.compareTo(b.turn));
  final half = length(most) / 2;
  var sum = 0.0;
  final middle = most.firstWhere((line) => (sum += line.weight) >= half);
  return ways.indexOf(most) * quarter + middle.turn;
}

/// A word's height in pixels.
double wordHeight(PageWord word) =>
    word.corners.first.distanceTo(word.corners.last);

/// [lines]' words on page [number] as lines of type in [frame], from the
/// top. The recognizer places words, not letters, so each letter's place in
/// its word is worked out from the letters' usual widths.
List<page_lines.PageLine> scanLines(
  List<PageLine> lines,
  ScanFrame frame,
  int number,
) {
  final words = [
    for (final line in lines)
      for (final word in line.words)
        if (word.text.trim().isNotEmpty)
          (
            text: word.text.trim(),
            left: _middle(frame, word.corners[0], word.corners[3]),
            right: _middle(frame, word.corners[1], word.corners[2]),
          ),
  ]..sort((a, b) => (a.left.y + a.right.y).compareTo(b.left.y + b.right.y));
  final rows = <List<({String text, FormRect place})>>[];
  final middles = <double>[];
  for (final (:text, :left, :right) in words) {
    final middle = (left.y + right.y) / 2;
    if (rows.isEmpty ||
        middle - middles.reduce((a, b) => a + b) / middles.length >
            ScanLimits.sameLine) {
      rows.add([]);
      middles.clear();
    }
    rows.last.add((
      text: text,
      place: FormRect(left.x, middle, math.max(left.x + 1, right.x), middle),
    ));
    middles.add(middle);
  }
  final made = <page_lines.PageLine>[];
  var order = 0;
  for (final row in rows) {
    row.sort((a, b) => a.place.left.compareTo(b.place.left));
    final sorted = [for (final word in row) word.place.top]..sort();
    final baseline = sorted[sorted.length ~/ 2] + ScanLimits.middleUp;
    final letters = <page_lines.LineLetter>[];
    for (final (:text, :place) in row) {
      final runes = [for (final rune in text.runes) String.fromCharCode(rune)];
      final widths = [for (final letter in runes) _usualWidth(letter)];
      final all = widths.fold(0.0, (sum, width) => sum + width);
      var x = place.left;
      for (final (i, letter) in runes.indexed) {
        final width = widths[i] / all * place.width;
        letters.add(
          page_lines.LineLetter(
            text: letter,
            left: x,
            right: x + width,
            top: baseline - 8,
            bottom: baseline,
            order: order++,
            spaceBefore: i == 0,
          )..baseline = baseline,
        );
        x += width;
      }
    }
    made.add(page_lines.PageLine(number, baseline, letters));
  }
  return made;
}

math.Point<double> _middle(
  ScanFrame frame,
  math.Point<int> a,
  math.Point<int> b,
) => frame.onPage((a.x + b.x) / 2, (a.y + b.y) / 2);

/// How wide [letter] is in Arial, in ems.
double _usualWidth(String letter) => switch (letter) {
  'i' || 'j' || 'l' || "'" || '|' => 0.22,
  'f' || 't' || 'I' || '.' || ',' || ':' || ';' || '!' || '/' => 0.28,
  'r' || '(' || ')' || '[' || ']' || '-' => 0.33,
  'm' || 'M' => 0.83,
  'w' || 'O' || 'Q' || 'G' => 0.75,
  'W' => 0.94,
  _ when letter.toLowerCase() != letter => 0.68,
  _ => 0.54,
};
