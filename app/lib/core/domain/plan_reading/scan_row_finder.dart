/// Where the plan form's rows are on a scanned page (S14-8; plan-reading
/// design 6.6): as `plan_row_finder.dart` finds them in a PDF, but allowing
/// for the recognizer's slips, and on one page at a time, since a photo is
/// one page.
library;

import 'dart:math' as math;

import 'page_lines.dart';
import 'plan_form.dart';
import 'plan_form_rows.dart';
import 'plan_row_finder.dart';
import 'plan_text_limits.dart';
import 'scan_limits.dart';

/// A row of the form on a scanned page.
final class ScannedRow {
  const ScannedRow(this.place, this.missing);

  /// Its line and labels. One that wasn't found has no letters, and is where
  /// the row's others say it should be.
  final FoundRow place;

  /// Which of its labels weren't found.
  final Set<PlanFormAnchor> missing;
}

/// [text] as scanned wording is compared: its letters and digits, with those
/// a recognizer takes for each other as one. Label "1." can be read "l".
String scanWording(String text) =>
    comparableWording(text.replaceAll('|', 'l'))
        .replaceAll(RegExp('[l1]'), 'i')
        .replaceAll('0', 'o');

/// [form]'s rows with each label as [scanWording] gives it.
final class ScanFormRows {
  ScanFormRows(PlanForm form) : this._(planFormRows(form));

  ScanFormRows._(this.rows)
    : wordings = [
        for (final row in rows)
          [for (final anchor in row.anchors) scanWording(anchor.text)],
      ];

  final List<PlanFormRow> rows;
  final List<List<String>> wordings;

  late final Map<String, int> _counts = () {
    final counts = <String, int>{};
    for (final wording in wordings.expand((row) => row)) {
      counts[wording] = (counts[wording] ?? 0) + 1;
    }
    return counts;
  }();

  /// Whether [wording] is one label's only.
  bool isOnce(String wording) => _counts[wording] == 1;

  /// How many letters each row's labels have.
  late final List<int> letters = [
    for (final row in wordings)
      row.fold(0, (sum, wording) => sum + wording.length),
  ];
}

/// A line's letters as [scanWording] gives them, each with the letter it is.
final class _Wording {
  _Wording(PageLine line) {
    final text = StringBuffer();
    for (final (i, letter) in line.letters.indexed) {
      final known = scanWording(letter.text);
      text.write(known);
      for (var k = 0; k < known.length; k++) {
        letterAt.add(i);
      }
    }
    this.text = text.toString();
  }

  late final String text;
  final letterAt = <int>[];
}

/// Some of a line's letters that are nearly a label.
typedef _Like = ({int first, int last, int wrong});

/// Whether [text] is nearly some of [wording], both as [scanWording] gives
/// them.
bool isLikeWording(String text, String wording) =>
    _placesLike(wording, text, _mostWrong(text)).isNotEmpty;

/// Where [label] nearly is in [text]: for each place it can end, the start
/// that takes the fewest wrong letters, when they are at most [most].
List<_Like> _placesLike(String text, String label, int most) {
  final m = label.length;
  if (m == 0) return const [];
  // Sellers' search: wrong[i] is the fewest for the label's first i letters
  // ending here, and from[i] where that begins.
  var wrong = [for (var i = 0; i <= m; i++) i];
  var from = List.filled(m + 1, 0);
  final found = <_Like>[];
  for (var j = 1; j <= text.length; j++) {
    final nextWrong = List.filled(m + 1, 0);
    final nextFrom = List.filled(m + 1, j);
    for (var i = 1; i <= m; i++) {
      final same = text.codeUnitAt(j - 1) == label.codeUnitAt(i - 1);
      var best = wrong[i - 1] + (same ? 0 : 1);
      var start = from[i - 1];
      if (wrong[i] + 1 < best) (best, start) = (wrong[i] + 1, from[i]);
      if (nextWrong[i - 1] + 1 < best) {
        (best, start) = (nextWrong[i - 1] + 1, nextFrom[i - 1]);
      }
      nextWrong[i] = best;
      nextFrom[i] = start;
    }
    (wrong, from) = (nextWrong, nextFrom);
    if (wrong[m] <= most && from[m] < j) {
      found.add((first: from[m], last: j - 1, wrong: wrong[m]));
    }
  }
  return found;
}

int _mostWrong(String label) => label.length <= ScanLimits.exactLetters
    ? 0
    : math.max(1, (label.length * ScanLimits.wrongLetters).floor());

/// The page's size and place from the form's longest wording on [lines],
/// against the frame they are in: null when none of it is there.
///
/// It comes from how far apart the wording's ends are across the whole page,
/// not from its widths: a recognized word is about a point narrower than its
/// letters, which would make the page 1% too large.
///
/// A tick pulls the labels after it a few points, but most stay where they
/// are, and the middle of many is one that did. Some of the form's pages have
/// long wording only after boxes.
({double scale, double across})? scanScale(
  ScanFormRows form,
  List<PageLine> lines,
) {
  final ends = <({double here, double onForm})>[];
  final wordings = [for (final line in lines) _Wording(line)];
  for (final (r, row) in form.rows.indexed) {
    for (final (i, anchor) in row.anchors.indexed) {
      final label = form.wordings[r][i];
      if (label.length < ScanLimits.scaleLetters || !form.isOnce(label)) {
        continue;
      }
      for (final (l, wording) in wordings.indexed) {
        final like = _best(_placesLike(wording.text, label, label.length ~/ 8));
        if (like == null) continue;
        final letters = lines[l].letters;
        final (:first, :last) = _withSigns(
          lines[l],
          wording.letterAt[like.first],
          wording.letterAt[like.last],
          0,
        );
        ends
          ..add((here: letters[first].left, onForm: anchor.place.left))
          ..add((here: letters[last].right, onForm: anchor.place.right));
      }
    }
  }
  final scales = [
    for (final (i, a) in ends.indexed)
      for (final b in ends.skip(i + 1))
        if ((b.onForm - a.onForm).abs() >= ScanLimits.scaleApart &&
            b.here != a.here)
          (b.onForm - a.onForm) / (b.here - a.here),
  ];
  if (scales.isEmpty) return null;
  final scale = _median(scales);
  return (
    scale: scale,
    across: _median([for (final end in ends) end.onForm - end.here * scale]),
  );
}

/// How many of the form's long labels are on [lines], wherever they are.
int longLabelsOn(ScanFormRows form, List<PageLine> lines) {
  final texts = [for (final line in lines) _Wording(line).text];
  return [
    for (final label in form.wordings.expand((row) => row))
      if (label.length >= ScanLimits.scaleLetters &&
          form.isOnce(label) &&
          texts.any((text) => isLikeWording(label, text)))
        label,
  ].length;
}

_Like? _best(List<_Like> places) =>
    places.isEmpty ? null : places.reduce((a, b) => b.wrong < a.wrong ? b : a);

double _median(List<double> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}

/// A line that can be a row's.
final class _Place {
  _Place(this.row, this.line, this.letters, this.labels);

  final int row;
  final int line;
  final int letters;
  final List<FoundLabel?> labels;

  /// The best reading that ends here, and that starts here, in letters.
  double upTo = 0;
  double on = 0;
}

/// Where each of [form]'s rows is among one page's [lines], or null for one
/// that isn't there, or that could as well be somewhere else.
///
/// The rows are placed together, in the form's order and never nearer than
/// on the form, so that most of its letters are found and few of its rows
/// between them are left out: "Additional Information:" is there 45 times,
/// and only its neighbors say which one a line is.
List<ScannedRow?> findScannedRows(ScanFormRows form, List<PageLine> lines) {
  final rows = form.rows;
  final wordings = [for (final line in lines) _Wording(line)];
  final places = <_Place>[];
  for (var r = 0; r < rows.length; r++) {
    for (var l = 0; l < lines.length; l++) {
      final labels = _labelsOn(form, r, lines[l], wordings[l]);
      var letters = 0;
      for (final (i, label) in labels.indexed) {
        if (label != null) letters += form.wordings[r][i].length;
      }
      if (letters > 0 && letters >= form.letters[r] * ScanLimits.rowLetters) {
        places.add(_Place(r, l, letters, labels));
      }
    }
  }
  // The letters of the rows before each, for what leaving some out costs.
  final before = [0];
  for (final letters in form.letters) {
    before.add(before.last + letters);
  }

  double? step(_Place a, _Place b) {
    if (a.row >= b.row || a.line >= b.line) return null;
    final (from, to) = (rows[a.row], rows[b.row]);
    if (from.page == to.page &&
        lines[b.line].baseline - lines[a.line].baseline <
            (to.baseline - from.baseline) * PlanTextLimits.rowGapLeast) {
      return null;
    }
    return (before[b.row] - before[a.row + 1]) * ScanLimits.rowLeftOut;
  }

  for (final (i, place) in places.indexed) {
    var best = 0.0;
    for (var k = 0; k < i; k++) {
      final cost = step(places[k], place);
      if (cost != null) best = math.max(best, places[k].upTo - cost);
    }
    place.upTo = best + place.letters;
  }
  for (var i = places.length - 1; i >= 0; i--) {
    var best = 0.0;
    for (var k = i + 1; k < places.length; k++) {
      final cost = step(places[i], places[k]);
      if (cost != null) best = math.max(best, places[k].on - cost);
    }
    places[i].on = best + places[i].letters;
  }
  final best = places.fold(0.0, (most, place) => math.max(most, place.upTo));
  final near = best - PlanTextLimits.rowDoubt;
  final found = List<_Place?>.filled(rows.length, null);
  final doubted = <int>{};
  for (final place in places) {
    if (place.upTo + place.on - place.letters < near) continue;
    if (found[place.row] != null) doubted.add(place.row);
    found[place.row] = place;
  }
  // One line can't be two rows.
  final byLine = <int, int>{};
  for (final place in found.nonNulls) {
    final other = byLine[place.line];
    if (other != null) doubted.addAll([other, place.row]);
    byLine[place.line] = place.row;
  }
  return [
    for (final (r, place) in found.indexed)
      if (place == null || doubted.contains(r))
        null
      else
        _scannedRow(rows[r], form.wordings[r], place),
  ];
}

ScannedRow _scannedRow(PlanFormRow row, List<String> wordings, _Place place) {
  double? shift;
  for (final (i, label) in place.labels.indexed) {
    shift ??= label == null ? null : label.left - row.anchors[i].place.left;
  }
  final labels = <FoundLabel>[];
  final missing = <PlanFormAnchor>{};
  for (final (i, label) in place.labels.indexed) {
    final anchor = row.anchors[i];
    if (label != null) {
      labels.add(label);
      shift = label.left - anchor.place.left;
      continue;
    }
    // "#" has no letters to compare, and is known by its row's others.
    if (wordings[i].isNotEmpty) missing.add(anchor);
    labels.add((
      first: 0,
      last: -1,
      left: anchor.place.left + shift!,
      right: anchor.place.right + shift,
    ));
  }
  return ScannedRow(FoundRow(place.line, labels), missing);
}

/// Row [r]'s labels on [line], from the left; null for one that isn't there.
List<FoundLabel?> _labelsOn(
  ScanFormRows form,
  int r,
  PageLine line,
  _Wording wording,
) {
  final row = form.rows[r];
  var from = 0;
  var shift = 0.0;
  final labels = <FoundLabel?>[];
  for (final (i, anchor) in row.anchors.indexed) {
    final label = form.wordings[r][i];
    final isPulled = row.boxes.any(
      (box) => box.place!.left < anchor.place.left,
    );
    FoundLabel? best;
    var bestOff = double.infinity;
    for (final like in _placesLike(wording.text, label, _mostWrong(label))) {
      final first = wording.letterAt[like.first];
      final last = wording.letterAt[like.last];
      final next = i + 1 < row.anchors.length ? form.wordings[r][i + 1] : '';
      if (first < from || !_isWhole(line, first, last, from, next)) continue;
      final left = line.letters[first].left;
      final off = left - anchor.place.left;
      if (off > ScanLimits.labelOff ||
          off < -(isPulled ? PlanTextLimits.labelLeft : ScanLimits.labelOff)) {
        continue;
      }
      // A letter more or less wrong counts as much as a few points.
      final away = (off - shift).abs() + like.wrong * 4;
      if (away < bestOff) {
        bestOff = away;
        final whole = _withSigns(line, first, last, from);
        best = (
          first: whole.first,
          last: whole.last,
          left: line.letters[whole.first].left,
          right: line.letters[whole.last].right,
        );
      }
    }
    labels.add(best);
    if (best != null) {
      from = best.last + 1;
      shift = best.left - anchor.place.left;
    }
  }
  return labels;
}

/// Whether the letters from [first] to [last] are whole words, but for the
/// few that a box can leave stuck to them. The labels beside them, before
/// letter [from] and [next], can be stuck to them too: "YesNo".
bool _isWhole(PageLine line, int first, int last, int from, String next) {
  final letters = line.letters;
  var before = 0;
  while (first - before > from && !letters[first - before].spaceBefore) {
    before++;
  }
  var after = 0;
  while (last + after + 1 < letters.length &&
      !letters[last + after + 1].spaceBefore) {
    after++;
  }
  if (before > ScanLimits.stuckLetters) return false;
  if (after <= ScanLimits.stuckLetters) return true;
  final rest = scanWording(
    [for (final l in letters.sublist(last + 1, last + after + 1)) l.text]
        .join(),
  );
  return rest.length > 1 && next.startsWith(rest);
}

/// The letters from [first] to [last] with the signs of their words, such as
/// "(" and "):", which have no letter to compare. Not before letter [from].
({int first, int last}) _withSigns(
  PageLine line,
  int first,
  int last,
  int from,
) {
  final letters = line.letters;
  bool isSign(int i) => scanWording(letters[i].text).isEmpty;
  while (first > from && !letters[first].spaceBefore && isSign(first - 1)) {
    first--;
  }
  while (last + 1 < letters.length &&
      !letters[last + 1].spaceBefore &&
      isSign(last + 1)) {
    last++;
  }
  return (first: first, last: last);
}
