/// Whether a box on a scanned page has a mark in it (S14-8; plan-reading
/// design 6.6): by the ink inside its border, against the paper beside it. A
/// recognizer reads a box's border as a letter as often as the mark.
library;

import 'dart:math' as math;

import 'plan_form.dart';
import 'scan_limits.dart';
import 'scan_page_words.dart';
import 'scanned_page.dart';

/// What was found where a box should be.
final class BoxInk {
  const BoxInk({required this.side, required this.ink, required this.place});

  /// How dark its faintest side is, from 0 (paper) to 1 (black).
  final double side;

  /// How much of the inside is ink, from 0 to 1.
  final double ink;

  /// Where it was found, on TPWD's page.
  final FormRect place;

  /// Whether it is ticked, or null when the app can't tell.
  bool? get isTicked => side < ScanLimits.boxSide
      ? null
      : ink <= ScanLimits.inkEmpty
      ? false
      : ink >= ScanLimits.inkTicked
      ? true
      : null;
}

/// How dark the darkest part of [place] is that is [wide] across, from 0 to
/// 1: whether anything is written there. Each part is measured against the
/// paper round it, since a shadow can cross a wide blank.
double darkestInk(
  PagePicture picture,
  ScanFrame frame,
  FormRect place,
  double wide,
) {
  const step = 0.5;
  final columns = [
    for (var x = place.left; x <= place.right; x += step)
      [
        for (var y = place.top; y <= place.bottom; y += step)
          if (frame.inPicture(x, y) case final spot)
            _gray(picture, spot.x, spot.y),
      ],
  ];
  final across = wide ~/ step;
  var most = 0.0;
  for (var i = 0; i + across <= columns.length; i++) {
    final part = columns.sublist(i, i + across).expand((column) => column);
    final round = [
      for (final column in columns.sublist(
        math.max(0, i - across),
        math.min(columns.length, i + 2 * across),
      ))
        ...column,
    ]..sort();
    final paper = math.max(1.0, round[round.length * 3 ~/ 4]);
    final ink = part.fold(
      0.0,
      (sum, gray) => sum + (1 - gray / paper).clamp(0.0, 1.0),
    );
    most = math.max(most, ink / part.length);
  }
  return most;
}

/// Looks for a box near [expected] in [picture] and measures its ink.
BoxInk scanBox(PagePicture picture, ScanFrame frame, FormRect expected) {
  final paper = _paper(picture, frame, expected);
  double dark(double x, double y) {
    final spot = frame.inPicture(x, y);
    return (1 - _gray(picture, spot.x, spot.y) / paper).clamp(0.0, 1.0);
  }

  // How dark a side is: at each point the darkest of three across it.
  double side(double x0, double y0, double x1, double y1) {
    const points = 14;
    final (across, down) = (x0 == x1 ? 0.35 : 0.0, x0 == x1 ? 0.0 : 0.35);
    var sum = 0.0;
    for (var i = 0; i < points; i++) {
      final (x, y) = (
        x0 + (x1 - x0) * (i + 0.5) / points,
        y0 + (y1 - y0) * (i + 0.5) / points,
      );
      sum += math.max(
        dark(x, y),
        math.max(dark(x - across, y - down), dark(x + across, y + down)),
      );
    }
    return sum / points;
  }

  // The middle of the border's line.
  const half = 0.25;
  double sides(double across, double down) {
    final (left, right) = (
      expected.left + across + half,
      expected.right + across - half,
    );
    final (top, bottom) = (
      expected.top + down + half,
      expected.bottom + down - half,
    );
    var least = side(left, top, right, top);
    for (final (x0, y0, x1, y1) in [
      (left, bottom, right, bottom),
      (left, top, left, bottom),
      (right, top, right, bottom),
    ]) {
      if (least < 0.05) return least;
      least = math.min(least, side(x0, y0, x1, y1));
    }
    return least;
  }

  var best = -1.0;
  var (across, down) = (0.0, 0.0);
  void look(double dx, double dy) {
    // Of two as dark, the nearer.
    final score = sides(dx, dy) - (dx.abs() + dy.abs()) * 0.005;
    if (score > best) (best, across, down) = (score, dx, dy);
  }

  for (var dy = -ScanLimits.boxDown; dy <= ScanLimits.boxDown; dy += 0.5) {
    for (
      var dx = -ScanLimits.boxAcross;
      dx <= ScanLimits.boxAcross;
      dx += 0.5
    ) {
      look(dx, dy);
    }
  }
  final (nearX, nearY) = (across, down);
  for (final dy in const [-0.25, 0.0, 0.25]) {
    for (final dx in const [-0.25, 0.0, 0.25]) {
      look(nearX + dx, nearY + dy);
    }
  }
  final place = FormRect(
    expected.left + across,
    expected.top + down,
    expected.right + across,
    expected.bottom + down,
  );
  var ink = 0.0;
  var count = 0;
  const inset = ScanLimits.boxInset;
  for (var y = place.top + inset; y <= place.bottom - inset; y += 0.3) {
    for (var x = place.left + inset; x <= place.right - inset; x += 0.3) {
      ink += dark(x, y);
      count++;
    }
  }
  return BoxInk(side: sides(across, down), ink: ink / count, place: place);
}

/// How light the paper is round [place], in grays: most of what is there.
double _paper(PagePicture picture, ScanFrame frame, FormRect place) {
  final grays = <double>[
    for (var y = place.top - 4; y <= place.bottom + 4; y += 1)
      for (var x = place.left - 8; x <= place.right + 12; x += 1)
        if (frame.inPicture(x, y) case final spot)
          _gray(picture, spot.x, spot.y),
  ]..sort();
  return math.max(1, grays[grays.length * 3 ~/ 4]);
}

/// The picture's gray at ([x], [y]), between its pixels; white outside it.
double _gray(PagePicture picture, double x, double y) {
  final (left, top) = ((x - 0.5).floor(), (y - 0.5).floor());
  if (left < 0 ||
      top < 0 ||
      left + 1 >= picture.width ||
      top + 1 >= picture.height) {
    return 255;
  }
  final (right, under) = (x - 0.5 - left, y - 0.5 - top);
  double at(int x, int y) {
    final i = (y * picture.width + x) * 4;
    final bgra = picture.bgra;
    return 0.114 * bgra[i] + 0.587 * bgra[i + 1] + 0.299 * bgra[i + 2];
  }

  return (at(left, top) * (1 - right) + at(left + 1, top) * right) *
          (1 - under) +
      (at(left, top + 1) * (1 - right) + at(left + 1, top + 1) * right) * under;
}
