// S05-6: "Where it's been", its rows and "Add an earlier place" (AC1 to
// AC3, AC5, AC6; design 6.1, "Where it's been", and 6.11). Pure: today is
// Dec 5, 2026, passed in.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/place_list.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_checks.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

final today = day(2026, 12, 5);

/// A line numbered [n].
LineGeometry track(int n) =>
    LineGeometry([GeoPoint(30 + n / 100, -98), GeoPoint(30 + n / 100, -97.99)]);

/// An area of two parts, which "Edit shape" can't change (S03-11 AC6).
AreaGeometry twoParts() =>
    AreaGeometry([outline(1).parts.first, outline(5).parts.first]);

/// The rows' lines, newest first.
List<String> lines(List<PlaceRow> rows) => [for (final row in rows) row.line];

/// Each row's buttons, as "show fix date remove" letters.
List<String> buttons(List<PlaceRow> rows) => [
  for (final row in rows)
    [
      if (row.show) 'show',
      if (row.fix) 'fix',
      if (row.changeDate) 'date',
      if (row.remove) 'remove',
    ].join(' '),
];

void main() {
  group('S05-6 AC1: the rows, newest first, with their dates', () {
    test('S05-6 AC1: a place since Jun 14, 2024, one from Jun 14, 2022 to Jun '
        '13, 2024 and one from the beginning until Jun 13, 2022', () {
      final rows = placeRows(
        history([
          place('a', null, spot(1)),
          place('b', day(2022, 6, 14), spot(2), order: 1),
          place('c', day(2024, 6, 14), spot(3), order: 2),
        ]),
      );
      expect([for (final row in rows) row.id], ['c', 'b', 'a']);
      expect(lines(rows), [
        'Since Jun 14, 2024',
        'Jun 14, 2022 to Jun 13, 2024',
        'Until Jun 13, 2022',
      ]);
      // Each has "Show", "Fix position", "Change date" and "Remove this
      // change": another row has a shape.
      expect(buttons(rows), List.filled(3, 'show fix date remove'));
    });

    test('S05-6 AC1, AC3: the only place, with no date, reads "In every year"; '
        'it has no "Remove this change"', () {
      final rows = placeRows(history([place('a', null, spot(1))]));
      expect(lines(rows), ['In every year']);
      expect(buttons(rows), ['show fix date']);
    });

    test('S05-6 AC1: a "not there" row reads "Removed Jun 2, 2025"', () {
      final rows = placeRows(
        history([
          place('a', day(2021, 3, 1), spot(1)),
          gone('b', day(2025, 6, 2), order: 1),
        ]),
      );
      expect(lines(rows), [
        'Removed Jun 2, 2025',
        'Mar 1, 2021 to Jun 1, 2025',
      ]);
    });

    test('S05-6 AC1: a line or an area takes "Fix the outline"', () {
      expect(PlaceListTexts.fix(GeometryKind.point), 'Fix position');
      expect(PlaceListTexts.fix(GeometryKind.line), 'Fix the outline');
      expect(PlaceListTexts.fix(GeometryKind.area), 'Fix the outline');
      final rows = placeRows(
        history([
          place('a', null, track(1)),
          place('b', day(2024, 3, 3), outline(2), order: 1),
        ]),
      );
      expect(buttons(rows), ['show fix date remove', 'show fix date remove']);
      expect(rows.first.place!.shape!.kind, GeometryKind.area);
    });

    test('S05-6 AC1: an area of two parts has "Show" and no "Fix the '
        'outline", as the sheet has no "Edit shape" for it', () {
      final rows = placeRows(
        history([
          place('a', null, twoParts()),
          place('b', day(2024, 3, 3), outline(2), order: 1),
        ]),
      );
      expect(buttons(rows), ['show fix date remove', 'show date remove']);
    });

    test('S05-6: the texts', () {
      expect(PlaceListTexts.title, "Where it's been");
      expect(PlaceListTexts.show, 'Show');
      expect(PlaceListTexts.changeDate, 'Change date');
      expect(PlaceListTexts.removeChange, 'Remove this change');
      expect(PlaceListTexts.addEarlier, 'Add an earlier place');
      expect(
        PlaceListTexts.replaced,
        'Replaced: another place has the same date.',
      );
      expect(PlaceListTexts.unreadable, "Shape can't be shown in this version");
    });
  });

  group('S05-6 AC5: a "Removed" row, and one whose shape this version '
      "can't read", () {
    test('S05-6 AC5: a "Removed" row has "Change date" and "Remove this '
        'change", no "Show" and no "Fix position"', () {
      final rows = placeRows(
        history([
          place('a', null, spot(1)),
          gone('b', day(2025, 6, 2), order: 1),
          place('c', day(2026, 1, 5), spot(3), order: 2),
        ]),
      );
      expect(lines(rows), [
        'Since Jan 5, 2026',
        'Removed Jun 2, 2025',
        'Until Jun 1, 2025',
      ]);
      expect(buttons(rows), [
        'show fix date remove',
        'date remove',
        'show fix date remove',
      ]);
    });

    test("S05-6 AC5: a shape this version can't read: its dates, \"Shape "
        "can't be shown in this version\", \"Change date\", and \"Remove "
        'this change" while another row has a shape', () {
      final rows = placeRows(
        history([
          place('a', null, null, unreadable: 'A circle'),
          place('b', day(2024, 3, 3), spot(2), order: 1),
        ]),
      );
      expect(lines(rows), ['Since Mar 3, 2024', 'Until Mar 2, 2024']);
      expect(rows.last.unreadable, isTrue);
      expect(rows.first.unreadable, isFalse);
      expect(buttons(rows), ['show fix date remove', 'date remove']);
    });

    test("S05-6 AC5: the only row with a shape, one this version can't "
        'read, has no "Remove this change"', () {
      final rows = placeRows(
        history([
          place('a', null, null, unreadable: 'A circle'),
          gone('b', day(2025, 6, 2), order: 1),
        ]),
      );
      expect(buttons(rows), ['date remove', 'date']);
    });

    test('S05-6 AC5: a row with a shape has "Remove this change" only when '
        'another row has a shape; a "Removed" row always has it', () {
      final rows = placeRows(
        history([
          place('a', null, spot(1)),
          gone('b', day(2025, 6, 2), order: 1),
        ]),
      );
      expect(buttons(rows), ['date remove', 'show fix date']);
    });

    test('S05-6 AC5: the rows offer "Remove this change" exactly where '
        '`removePlacementProblem` allows it, over many histories', () {
      // Every history of up to four rows from the beginning, Mar 3, 2024
      // twice and Jun 2, 2025, each a point, "not there" or a shape this
      // version can't read, written in order.
      final dates = [null, day(2024, 3, 3), day(2024, 3, 3), day(2025, 6, 2)];
      var checked = 0;
      for (var mask = 1; mask < 1 << dates.length; mask++) {
        for (var kinds = 0; kinds < 81; kinds++) {
          final live = <Placement>[];
          var k = kinds;
          for (var i = 0; i < dates.length; i++) {
            final kind = k % 3;
            k ~/= 3;
            if (mask & (1 << i) == 0) continue;
            final from = dates[i];
            if (kind == 1 && from == null) continue;
            live.add(switch (kind) {
              0 => place('r$i', from, spot(i), order: i),
              1 => gone('r$i', from!, order: i),
              _ => place('r$i', from, null, unreadable: 'x', order: i),
            });
          }
          if (live.isEmpty) continue;
          final h = history(live);
          for (final row in placeRows(h)) {
            expect(
              row.remove,
              removePlacementProblem(live, row.id) == null,
              reason: '$live, ${row.id}',
            );
            checked++;
          }
        }
      }
      expect(checked, greaterThan(500));
    });
  });

  group('S05-6 AC6: two places with one date', () {
    test('S05-6 AC6: the one that doesn\'t count reads "Replaced: another '
        'place has the same date." and has "Remove this change" only', () {
      final rows = placeRows(
        history([
          place('a', null, spot(1)),
          place('b', day(2024, 3, 3), spot(2), order: 1),
          place('c', day(2024, 3, 3), spot(3), order: 2),
        ]),
      );
      expect([for (final row in rows) row.id], ['c', 'b', 'a']);
      expect(lines(rows), [
        'Since Mar 3, 2024',
        'Replaced: another place has the same date.',
        'Until Mar 2, 2024',
      ]);
      expect(rows[1].isReplaced, isTrue);
      expect(buttons(rows), [
        'show fix date remove',
        'remove',
        'show fix date remove',
      ]);
    });
  });

  group('S05-6 AC2: "Add an earlier place"', () {
    test('S05-6 AC2: the earliest place from the beginning: any day up to '
        'the day before the next move', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2024, 3, 3), spot(2), order: 1),
      ]);
      final offer = offerEarlierPlace(h, today)!;
      expect(offer.earliest.id, 'a');
      expect(offer.limits, DateLimits(null, day(2024, 3, 2)));
      expect(offer.defaultDate, day(2024, 3, 2));
    });

    test('S05-6 AC2: the only place, in every year: any day up to today', () {
      final offer = offerEarlierPlace(
        history([place('a', null, spot(1))]),
        today,
      )!;
      expect(offer.limits, DateLimits(null, today));
    });

    test('S05-6 AC2: an earliest place from Jun 14, 2022: after it, up to '
        'its last day', () {
      final h = history([
        place('a', day(2022, 6, 14), spot(1)),
        gone('b', day(2025, 6, 2), order: 1),
      ]);
      final offer = offerEarlierPlace(h, today)!;
      expect(offer.limits, DateLimits(day(2022, 6, 15), day(2025, 6, 1)));
    });

    test('S05-6 AC2: the earliest place began today: no day is left, so it '
        'isn\'t offered', () {
      expect(
        offerEarlierPlace(history([place('a', today, spot(1))]), today),
        isNull,
      );
    });

    test('S05-6 AC2: a line or an area of one part is offered; nothing the '
        'map can\'t start from is', () {
      expect(
        offerEarlierPlace(history([place('a', null, track(1))]), today),
        isNotNull,
      );
      expect(
        offerEarlierPlace(history([place('a', null, outline(1))]), today),
        isNotNull,
      );
      for (final rows in [
        [place('a', null, twoParts())],
        [place('a', null, null, unreadable: 'A circle')],
        [
          gone('a', day(2020, 1, 1)),
          place('b', day(2024, 3, 3), spot(2), order: 1),
        ],
      ]) {
        expect(
          offerEarlierPlace(history(rows), today),
          isNull,
          reason: '$rows',
        );
      }
    });

    test("S05-6 AC2: its limits are the earliest place's own, as S05-9's "
        '`movedLater` without a view takes them', () {
      // `movedLater` without a view: after the place's first day, up to
      // its last day or today (place_writes.dart); the widget tests write
      // at both ends.
      final h = history([
        place('a', day(2021, 3, 1), spot(1)),
        place('b', day(2024, 3, 3), spot(2), order: 1),
      ]);
      final offer = offerEarlierPlace(h, today)!;
      final place0 = h.places.first;
      expect(offer.limits.first, addDays(place0.firstDay!, 1));
      expect(offer.limits.last, place0.lastDay);
    });
  });
}
