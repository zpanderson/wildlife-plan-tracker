/// Which markers of a printed map share one, and where each one's number
/// goes (S13-4; map-work.md 4.6, "One page or more"). Pure: it knows
/// circles and boxes, not places.
///
/// Unlike the overview's grouping (D29, `overview.dart`), a marker here has
/// a number beside it, and a paper map can't be zoomed: so when it is done,
/// no marker's picture is under another marker or a number, and no number
/// is under another.
library;

import 'dart:math' as math;

import 'map_fit.dart';

/// A marker before grouping: a circle on the page.
typedef MarkerSpot = ({double x, double y, double radius});

/// One marker as drawn: the spots it stands for, by index, in the order
/// given; its circle; and the box its number is in.
final class MarkerGroup {
  MarkerGroup._(Iterable<int> members, this.x, this.y, this.radius, this.label)
    : members = List.unmodifiable(members);

  final List<int> members;
  final double x;
  final double y;
  final double radius;
  final MapBox label;

  bool get isShared => members.length > 1;

  /// This group with each member looked up in [indexes].
  MarkerGroup of(List<int> indexes) =>
      MarkerGroup._([for (final i in members) indexes[i]], x, y, radius, label);
}

/// Overlaps smaller than this, in square units, are touching, not covering.
const _touching = 1.0;

/// Groups [spots] on a page [width] by [height].
///
/// Two share a marker when one's circle would reach into the other's
/// picture, [pictureSize] across, or when a number, [labelHeight] tall and
/// as wide as [labelWidth] says for its spots, finds no place off the
/// others. The nearest join first, and a shared marker stands in the middle
/// of its spots, so a row of markers becomes a few, not one.
///
/// The groups are in the order of their first spots.
List<MarkerGroup> groupMarkers(
  List<MarkerSpot> spots, {
  required double width,
  required double height,
  required double pictureSize,
  required double labelHeight,
  required double Function(List<int> members) labelWidth,
}) {
  var groups = [
    for (var i = 0; i < spots.length; i++) [i],
  ];
  while (true) {
    final circles = [for (final group in groups) _circleOf(spots, group)];
    final covering = <(double, int, int)>[];
    for (final (i, a) in circles.indexed) {
      for (var j = i + 1; j < circles.length; j++) {
        final b = circles[j];
        final apart = math.max(a.radius, b.radius) + pictureSize / 2;
        final dx = a.x - b.x;
        final dy = a.y - b.y;
        final squared = dx * dx + dy * dy;
        if (squared < apart * apart) covering.add((squared, i, j));
      }
    }
    if (covering.isNotEmpty) {
      groups = _joined(groups, covering);
      continue;
    }
    final labels = _placeLabels(
      circles,
      [for (final group in groups) labelWidth(group)],
      labelHeight,
      MapBox(0, 0, width, height),
    );
    final hiding = <(double, int, int)>[];
    for (final (i, label) in labels.indexed) {
      for (final (j, circle) in circles.indexed) {
        if (i == j) continue;
        final covered =
            label.overlap(_square(circle, pictureSize / 2)) +
            (j > i ? label.overlap(labels[j]) : 0);
        // The most hidden first.
        if (covered > _touching) hiding.add((-covered, i, j));
      }
    }
    if (hiding.isEmpty) {
      return [
        for (final (i, group) in groups.indexed)
          MarkerGroup._(
            group,
            circles[i].x,
            circles[i].y,
            circles[i].radius,
            labels[i],
          ),
      ];
    }
    groups = _joined(groups, hiding);
  }
}

MarkerSpot _circleOf(List<MarkerSpot> spots, List<int> group) {
  var x = 0.0;
  var y = 0.0;
  var radius = 0.0;
  for (final i in group) {
    x += spots[i].x;
    y += spots[i].y;
    radius = math.max(radius, spots[i].radius);
  }
  return (x: x / group.length, y: y / group.length, radius: radius);
}

/// [groups] with [pairs] of them joined, the least first, each group at
/// most once: the next look is at where the joined ones stand.
List<List<int>> _joined(
  List<List<int>> groups,
  List<(double, int, int)> pairs,
) {
  pairs.sort((a, b) {
    final byFirst = a.$1.compareTo(b.$1);
    if (byFirst != 0) return byFirst;
    final byI = a.$2.compareTo(b.$2);
    return byI != 0 ? byI : a.$3.compareTo(b.$3);
  });
  final used = <int>{};
  final joined = [for (final group in groups) group];
  final gone = <int>{};
  for (final (_, i, j) in pairs) {
    if (used.contains(i) || used.contains(j)) continue;
    used.addAll([i, j]);
    joined[i] = [...groups[i], ...groups[j]]..sort();
    gone.add(j);
  }
  return [
    for (final (i, group) in joined.indexed)
      if (!gone.contains(i)) group,
  ]..sort((a, b) => a.first.compareTo(b.first));
}

MapBox _square(MarkerSpot circle, double half) =>
    MapBox(circle.x - half, circle.y - half, circle.x + half, circle.y + half);

/// Each circle's number box, beside it where it covers least of the circles
/// and the boxes placed before it: on its right when that is clear.
List<MapBox> _placeLabels(
  List<MarkerSpot> circles,
  List<double> widths,
  double height,
  MapBox page,
) {
  final boxes = [for (final circle in circles) _square(circle, circle.radius)];
  final labels = <MapBox>[];
  for (final (index, circle) in circles.indexed) {
    final around = boxes[index];
    final width = widths[index];
    MapBox at(double left, double top) =>
        MapBox(left, top, left + width, top + height);
    final middle = circle.y - height / 2;
    final centered = circle.x - width / 2;
    final choices = [
      at(around.right, middle),
      at(around.left - width, middle),
      at(centered, around.top - height),
      at(centered, around.bottom),
      at(around.right - 2, around.top - height + 2),
      at(around.right - 2, around.bottom - 2),
      at(around.left - width + 2, around.top - height + 2),
      at(around.left - width + 2, around.bottom - 2),
    ];
    var best = choices.first;
    var least = double.infinity;
    for (final choice in choices) {
      var covered = width * height - choice.overlap(page);
      for (final (other, box) in boxes.indexed) {
        if (other != index) covered += choice.overlap(box);
      }
      // A number under another number is lost, so it costs more.
      for (final label in labels) {
        covered += 4 * choice.overlap(label);
      }
      if (covered < math.max(0, least - 0.01)) {
        best = choice;
        least = covered;
      }
    }
    labels.add(best);
  }
  return labels;
}
