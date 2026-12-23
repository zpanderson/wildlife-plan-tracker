// S13-4 (B4): which markers of a printed map share one, and where the
// numbers go.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_fit.dart';
import 'package:wildlife_plan_tracker/core/domain/map/marker_groups.dart';

void main() {
  List<MarkerGroup> grouped(List<MarkerSpot> spots) => groupMarkers(
    spots,
    width: 504,
    height: 400,
    pictureSize: 12,
    labelHeight: 12,
    labelWidth: (members) => members.length == 1 ? 15 : 42,
  );
  MarkerSpot at(double x, double y, [double radius = 11]) =>
      (x: x, y: y, radius: radius);
  List<List<int>> membersOf(List<MarkerSpot> spots) => [
    for (final group in grouped(spots)) group.members,
  ];

  test('S13-4: markers share one when a disc would reach into the other\'s '
      'picture; touching rims stay apart', () {
    expect(membersOf([at(100, 100), at(116, 100)]), [
      [0, 1],
    ]);
    expect(membersOf([at(100, 100), at(118, 100)]), [
      [0],
      [1],
    ]);
    // Two unworked discs are smaller.
    expect(membersOf([at(100, 100, 8), at(115, 100, 8)]), [
      [0],
      [1],
    ]);
  });

  test('S13-4: a shared marker is in the middle of its places, with a ring\'s '
      'size when any has one; places at one spot share one', () {
    final group = grouped([at(100, 100, 8), at(110, 104)]).single;
    expect((group.x, group.y, group.radius), (105, 102, 11));
    expect(group.isShared, isTrue);
    expect(membersOf([for (var i = 0; i < 9; i++) at(200, 200)]), hasLength(1));
  });

  test('S13-4: a long row of places close together becomes several markers, '
      'not one', () {
    final groups = grouped([
      for (var i = 0; i < 20; i++) at(40.0 + 14 * i, 200),
    ]);
    expect(groups.length, greaterThanOrEqualTo(4));
    expect([for (final g in groups) ...g.members]..sort(), [
      for (var i = 0; i < 20; i++) i,
    ]);
  });

  test('S13-4: on any map, every place is in one marker, and no marker\'s '
      'picture is under another marker or a number, nor a number under '
      'another', () {
    final random = Random(13);
    for (var round = 0; round < 60; round++) {
      final spots = [
        for (var i = 0; i < 5 + round * 3; i++)
          at(
            30 + random.nextDouble() * (round.isEven ? 440 : 120),
            30 + random.nextDouble() * (round.isEven ? 340 : 120),
            random.nextBool() ? 11 : 8,
          ),
      ];
      final groups = grouped(spots);
      expect([for (final g in groups) ...g.members]..sort(), [
        for (var i = 0; i < spots.length; i++) i,
      ]);
      for (final a in groups) {
        for (final b in groups) {
          if (identical(a, b)) continue;
          final reason = 'round $round: ${a.members} ${b.members}';
          final picture = MapBox(b.x - 6, b.y - 6, b.x + 6, b.y + 6);
          expect(
            sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2)),
            greaterThanOrEqualTo(max(a.radius, b.radius) + 6 - 1e-9),
            reason: reason,
          );
          expect(
            a.label.overlap(picture),
            lessThanOrEqualTo(1),
            reason: reason,
          );
          expect(
            a.label.overlap(b.label),
            lessThanOrEqualTo(1),
            reason: reason,
          );
        }
      }
    }
  });

  test('S13-4: 1,000 places are grouped in under two seconds', () {
    final random = Random(5);
    final clock = Stopwatch()..start();
    final groups = grouped([
      for (var i = 0; i < 1000; i++)
        at(30 + random.nextDouble() * 440, 30 + random.nextDouble() * 340),
    ]);
    clock.stop();
    expect(groups, isNotEmpty);
    expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
  });
}
