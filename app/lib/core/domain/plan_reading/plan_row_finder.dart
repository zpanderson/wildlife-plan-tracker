/// Where the plan form's rows are in a PDF (S14-6; plan-reading design 6.5,
/// step 2): each found by its own words, in the form's order, wherever long
/// answers have pushed it.
library;

import 'dart:math' as math;

import 'page_lines.dart';
import 'plan_form.dart';
import 'plan_form_rows.dart';
import 'plan_text_limits.dart';
import 'plan_ticks.dart';

/// A label on its line: the letters from [first] to [last], and where they
/// start and end across the page.
typedef FoundLabel = ({int first, int last, double left, double right});

/// A row of the form on the line that has all of its labels.
final class FoundRow {
  const FoundRow(this.line, this.labels);

  /// Its line's number among all of the file's.
  final int line;

  /// By the form's row's anchors, in their order.
  final List<FoundLabel> labels;
}

/// Where each of [rows] is among [lines], or null for one that isn't there
/// whole, or that could be in more than one place.
///
/// The form says "Additional Information:" 45 times, and an answer can say
/// "Deer". So the rows are placed together: in the form's order, never
/// nearer than on the form, so that most of its letters are found. A row
/// that another reading nearly as good puts elsewhere, or leaves out, isn't
/// found.
List<FoundRow?> findRows(List<PlanFormRow> rows, List<PageLine> lines) {
  final places = <_Place>[];
  for (final (r, row) in rows.indexed) {
    for (final (l, line) in lines.indexed) {
      final labels = _labelsOn(line, row);
      var letters = 0;
      for (final (i, label) in labels.indexed) {
        if (label != null) {
          letters += row.wordings[i].length;
        }
      }
      if (letters > 0) places.add(_Place(r, l, letters, labels));
    }
  }

  bool follows(_Place a, _Place b) {
    if (a.row >= b.row || a.line >= b.line) return false;
    final (from, to) = (rows[a.row], rows[b.row]);
    final (above, below) = (lines[a.line], lines[b.line]);
    return from.page != to.page ||
        above.page != below.page ||
        below.baseline - above.baseline >=
            (to.baseline - from.baseline) * PlanTextLimits.rowGapLeast;
  }

  // The best reading up to each place, and from it on. Places are in the
  // rows' order.
  for (final (i, place) in places.indexed) {
    var best = 0;
    for (var k = 0; k < i; k++) {
      if (places[k].upTo > best && follows(places[k], place)) {
        best = places[k].upTo;
      }
    }
    place.upTo = best + place.letters;
  }
  for (var i = places.length - 1; i >= 0; i--) {
    var best = 0;
    for (var k = i + 1; k < places.length; k++) {
      if (places[k].on > best && follows(places[i], places[k])) {
        best = places[k].on;
      }
    }
    places[i].on = best + places[i].letters;
  }
  final best = places.fold(0, (most, place) => math.max(most, place.upTo));
  final near = best - PlanTextLimits.rowDoubt;

  final found = List<_Place?>.filled(rows.length, null);
  final doubted = List.filled(rows.length, false);
  for (final place in places) {
    if (place.upTo + place.on - place.letters < near) continue;
    if (found[place.row] != null) doubted[place.row] = true;
    found[place.row] = place;
  }
  // Readings as good that leave out the rows between two places, or before
  // the first or after the last.
  void leftOut(int from, int to) {
    for (var r = from; r < to; r++) {
      doubted[r] = true;
    }
  }

  for (final (i, a) in places.indexed) {
    if (a.on >= near) leftOut(0, a.row);
    if (a.upTo >= near) leftOut(a.row + 1, rows.length);
    for (var k = i + 1; k < places.length; k++) {
      final b = places[k];
      if (b.row > a.row + 1 && a.upTo + b.on >= near && follows(a, b)) {
        leftOut(a.row + 1, b.row);
      }
    }
  }
  return [
    for (final (r, place) in found.indexed)
      if (place != null && !doubted[r] && !place.labels.contains(null))
        FoundRow(place.line, [for (final label in place.labels) label!])
      else
        null,
  ];
}

/// A line where some of a row's labels are.
final class _Place {
  _Place(this.row, this.line, this.letters, this.labels);

  final int row;
  final int line;

  /// How many letters of the row's labels are there.
  final int letters;

  final List<FoundLabel?> labels;

  /// The most letters found by a reading that ends here, and by one that
  /// starts here.
  int upTo = 0;
  int on = 0;
}

/// [row]'s labels on [line], from the left; null for one that isn't there,
/// or that is there twice.
List<FoundLabel?> _labelsOn(PageLine line, PlanFormRow row) {
  var from = 0;
  var shift = 0.0;
  final labels = <FoundLabel?>[];
  for (final (i, anchor) in row.anchors.indexed) {
    final here = [
      for (final label in labelPlaces(line, row.wordings[i], from: from))
        if (_fits(label, anchor, row)) label,
    ];
    double off(FoundLabel label) =>
        (label.left - anchor.place.left - shift).abs();
    here.sort((a, b) => off(a).compareTo(off(b)));
    final label =
        here.isEmpty ||
            here.length > 1 &&
                off(here[1]) - off(here[0]) < PlanTextLimits.labelTwice
        ? null
        : here.first;
    labels.add(label);
    if (label != null) {
      from = label.last + 1;
      shift = label.left - anchor.place.left;
    }
  }
  return labels;
}

bool _fits(FoundLabel label, PlanFormAnchor anchor, PlanFormRow row) {
  final FormRect(:left, :width) = anchor.place;
  final shift = label.left - left;
  final isPulled = row.boxes.any((box) => box.place!.left < left);
  return shift <= PlanTextLimits.labelRight &&
      shift >=
          -(isPulled
              ? PlanTextLimits.labelLeft
              : PlanTextLimits.labelLeftAlone) &&
      (label.right - label.left - width).abs() <=
          math.max(
            PlanTextLimits.labelWidthLeast,
            width * PlanTextLimits.labelWidth,
          );
}

/// Where [wording], as [planWording] gives it, is on [line], as whole words
/// from its letter [from] on.
Iterable<FoundLabel> labelPlaces(
  PageLine line,
  String wording, {
  int from = 0,
}) sync* {
  for (
    var at = line.wording.indexOf(wording);
    at >= 0;
    at = line.wording.indexOf(wording, at + 1)
  ) {
    final end = at + wording.length;
    final first = line.letterAt(at);
    final last = line.letterAt(end - 1);
    if (first < from ||
        at > 0 && line.letterAt(at - 1) == first ||
        end < line.wording.length && line.letterAt(end) == last ||
        !_startsHere(line, first) ||
        !_endsHere(line, last)) {
      continue;
    }
    yield (
      first: first,
      last: last,
      left: line.letters[first].left,
      right: line.letters[last].right,
    );
  }
}

/// Whether a label can start at letter [at]: a word does, or only a tick is
/// before it, whose box may have no space after it.
bool _startsHere(PageLine line, int at) {
  if (at == 0 || line.letters[at].startsWord(line.letters[at - 1])) return true;
  var start = at - 1;
  while (start > 0 &&
      !line.letters[start].startsWord(line.letters[start - 1])) {
    start--;
  }
  return _isTick(line, start, at);
}

/// Whether a label can end at letter [at]: a word does, or only a tick comes
/// after it, for the next label's box.
bool _endsHere(PageLine line, int at) {
  final letters = line.letters;
  var end = at + 1;
  while (end < letters.length && !letters[end].startsWord(letters[end - 1])) {
    end++;
  }
  return end == at + 1 || _isTick(line, at + 1, end);
}

bool _isTick(PageLine line, int start, int end) => isTick(
  [for (final letter in line.letters.sublist(start, end)) letter.written]
      .join(),
);
