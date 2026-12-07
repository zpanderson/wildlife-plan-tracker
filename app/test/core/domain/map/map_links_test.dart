// S05-12: what a Map route that names a feature opens (map_links.dart): the
// route's date (AC1) and design 6.1's "What an entry's link opens", row by
// row (AC2). S05-27 AC1: a link with no date opens a feature the saved view
// hasn't as case (c), with no line. Pure Dart; today is Nov 28, 2026.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_links.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

final today = DateTime.utc(2026, 11, 28);

/// Feeder [id] with [rows] (none: handed out with no row, holding
/// [stored]).
MapFeatureInfo feeder(String id, List<Placement>? rows, {Geometry? stored}) =>
    MapFeatureInfo(
      id: id,
      type: MapFeatureType.feeder,
      name: 'Feeder $id',
      geometry: stored,
      activity: Activity.supplementalFood,
      placements: rows,
    );

/// What a link to [feature] on [date] opens, with [saved] the saved view.
FeatureLinkOpening opens(
  MapFeatureInfo feature,
  DateTime? date, {
  MapShown saved = MapShown.today,
}) => featureLinkOpens(feature, date: date, saved: saved, today: today);

void main() {
  group('S05-12 AC1: the route can carry a date', () {
    test('S05-12 AC1: the route carries the date as YYYY-MM-DD, and the map '
        'reads it back', () {
      final location = AppRoutes.mapFeature(
        'p1',
        'f1',
        on: DateTime.utc(2023, 2, 3),
      );
      final query = Uri.parse(location).queryParameters;
      expect(query[AppRoutes.featureIdParam], 'f1');
      expect(query[AppRoutes.mapDateParam], '2023-02-03');
      expect(
        readMapLinkDate(query[AppRoutes.mapDateParam], today: today),
        DateTime.utc(2023, 2, 3),
      );
      // Only its calendar date: a local time keeps its own day.
      expect(
        Uri.parse(
          AppRoutes.mapFeature('p1', 'f1', on: DateTime(2023, 2, 3, 23, 30)),
        ).queryParameters[AppRoutes.mapDateParam],
        '2023-02-03',
      );
    });

    test('S05-12 AC1: without a date the route is as before', () {
      expect(
        AppRoutes.mapFeature('p1', 'f1'),
        '/map?propertyId=p1&featureId=f1',
      );
      expect(readMapLinkDate(null, today: today), isNull);
    });

    test("S05-12 AC1: a date that isn't a real date reads as none", () {
      for (final text in [
        '',
        'yesterday',
        '2023-02-30',
        '2023-13-01',
        '2023-00-10',
        '2023-2-3',
        '20230203',
        '2023-02-03T00:00:00Z',
        ' 2023-02-03',
      ]) {
        expect(readMapLinkDate(text, today: today), isNull, reason: text);
      }
    });

    test('S05-12 AC1: a date in the future reads as none; today and earlier '
        'days are read', () {
      expect(readMapLinkDate('2026-11-29', today: today), isNull);
      expect(readMapLinkDate('2027-01-01', today: today), isNull);
      expect(readMapLinkDate('2026-11-28', today: today), today);
      expect(
        readMapLinkDate('2026-11-28', today: DateTime.utc(2026, 11, 28, 23)),
        today,
      );
      expect(
        readMapLinkDate('1999-12-31', today: today),
        DateTime.utc(1999, 12, 31),
      );
    });
  });

  group("S05-12 AC2: what a link opens (design 6.1, \"What an entry's link "
      'opens")', () {
    // Moved in June: from the beginning at 1, from Jun 14, 2024 at 2.
    final moved = feeder('m', [
      place('m0', null, spot(1)),
      place('m1', day(2024, 6, 14), spot(2)),
    ]);
    // Put in later: from May 1, 2025 at 3.
    final later = feeder('l', [place('l0', day(2025, 5, 1), spot(3))]);
    // Taken down: from the beginning at 4, gone from Mar 1, 2024.
    final down = feeder('d', [
      place('d0', null, spot(4)),
      gone('d1', day(2024, 3, 1)),
    ]);
    // Moved, then taken down: at 5 from the beginning, at 6 from Jun 1,
    // 2022, gone from Jun 2, 2025.
    final movedThenDown = feeder('x', [
      place('x0', null, spot(5)),
      place('x1', day(2022, 6, 1), spot(6)),
      gone('x2', day(2025, 6, 2)),
    ]);

    test('S05-12 AC2 (a): there on the date at the place the saved view has '
        'it: the saved view, with no visit and no line', () {
      final opening = opens(moved, day(2025, 2, 3));
      expect(opening.place?.id, 'm1');
      expect(opening.visit, isNull);
      expect(opening.notThereOn, isNull);
      // A year's map that has it at that place.
      final inYear = opens(moved, day(2023, 2, 3), saved: MapShown.year(2023));
      expect(inYear.place?.id, 'm0');
      expect(inYear.visit, isNull);
      expect(inYear.notThereOn, isNull);
    });

    test('S05-12 AC2 (b): a feature moved in June: a February date opens a '
        'visit at the old place, a July date the new one', () {
      final february = opens(moved, day(2024, 2, 3));
      expect(february.place?.id, 'm0');
      expect(february.place?.shape, spot(1));
      expect(february.visit, MapShown.on(day(2024, 2, 3)));
      expect(february.notThereOn, isNull);

      final july = opens(moved, day(2024, 7, 3));
      expect(july.place?.id, 'm1');
      expect(july.place?.shape, spot(2));
      // Today's map has it there: as today.
      expect(july.visit, isNull);
      // The day it moved is the new place's.
      expect(opens(moved, day(2024, 6, 14)).place?.id, 'm1');
      expect(opens(moved, day(2024, 6, 13)).place?.id, 'm0');
    });

    test('S05-12 AC2 (b): the saved view doesn\'t have the feature: a visit '
        'to the date', () {
      // Taken down in 2024: today's map hasn't it; on Feb 3, 2023 it was
      // at 4.
      final opening = opens(down, day(2023, 2, 3));
      expect(opening.place?.id, 'd0');
      expect(opening.visit, MapShown.on(day(2023, 2, 3)));
      expect(opening.notThereOn, isNull);
      // Put in in 2025: 2023's map hasn't it; on Jun 1, 2025 it was there.
      final put = opens(later, day(2025, 6, 1), saved: MapShown.year(2023));
      expect(put.place?.id, 'l0');
      expect(put.visit, MapShown.on(day(2025, 6, 1)));
    });

    test('S05-12 AC2: with 2023 chosen and a feature moved in 2024, a 2026 '
        'date opens a visit, not the 2023 map', () {
      final opening = opens(moved, day(2026, 3, 1), saved: MapShown.year(2023));
      expect(opening.place?.id, 'm1');
      expect(opening.visit, MapShown.on(day(2026, 3, 1)));
      expect(opening.notThereOn, isNull);
    });

    test("S05-12 AC2 (c): it wasn't there yet: its place now, as today when "
        'the saved view has it there, with the line', () {
      final opening = opens(later, day(2021, 3, 3));
      expect(opening.place?.id, 'l0');
      expect(opening.visit, isNull);
      expect(opening.notThereOn, day(2021, 3, 3));
    });

    test("S05-12 AC2 (c): it wasn't there yet, and the saved view hasn't "
        "it there: a visit to that place's last day, today for one that "
        'holds until today', () {
      final opening = opens(later, day(2021, 3, 3), saved: MapShown.year(2023));
      expect(opening.place?.id, 'l0');
      expect(opening.visit, MapShown.on(today));
      expect(opening.notThereOn, day(2021, 3, 3));
    });

    test('S05-12 AC2 (c): it had been taken down: where it last stood, as a '
        "visit to that place's last day, with the line", () {
      final opening = opens(down, day(2025, 3, 3));
      expect(opening.place?.id, 'd0');
      expect(opening.visit, MapShown.on(day(2024, 2, 29)));
      expect(opening.notThereOn, day(2025, 3, 3));

      // Moved before it was taken down: its latest place, not its first.
      final last = opens(movedThenDown, day(2026, 1, 1));
      expect(last.place?.id, 'x1');
      expect(last.place?.shape, spot(6));
      expect(last.visit, MapShown.on(day(2025, 6, 1)));
      expect(last.notThereOn, day(2026, 1, 1));
    });

    test('S05-12 AC2 (c): taken down, and the saved year has it at its last '
        'place: that year, no visit, with the line', () {
      final opening = opens(
        movedThenDown,
        day(2026, 1, 1),
        saved: MapShown.year(2024),
      );
      expect(opening.place?.id, 'x1');
      expect(opening.visit, isNull);
      expect(opening.notThereOn, day(2026, 1, 1));
      // A year with it at an earlier place: a visit to the last day.
      final earlier = opens(
        movedThenDown,
        day(2026, 1, 1),
        saved: MapShown.year(2021),
      );
      expect(earlier.place?.id, 'x1');
      expect(earlier.visit, MapShown.on(day(2025, 6, 1)));
    });

    test('S05-12 AC2: a feature with no row reads as its one place from the '
        'beginning, so any date opens it as today', () {
      final legacy = feeder('o', null, stored: spot(7));
      final opening = opens(legacy, day(2001, 1, 1));
      expect(opening.place?.shape, spot(7));
      expect(opening.visit, isNull);
      expect(opening.notThereOn, isNull);
    });

    // Changed on 2026-12-07 by S05-27 AC1 (QA observation 40; the second
    // triage's decision 7): a feature the saved view hasn't opens where it
    // last stood as case (c) does, on a visit to that place's last day, so
    // its sheet never opens over a view without it. Was: in the saved view,
    // with no visit (S05-12's reading 5). The place and the missing line
    // are as before.
    test('S05-12 AC2, S05-27 AC1: with no date, the saved view; where it '
        'last stood, on a visit to its last day, when the saved view hasn\'t '
        'it (QA round 4, observation 25)', () {
      expect(opens(moved, null).place?.id, 'm1');
      expect(opens(moved, null).visit, isNull);
      expect(opens(moved, null, saved: MapShown.year(2023)).place?.id, 'm0');
      final gone = opens(movedThenDown, null);
      expect(gone.place?.id, 'x1');
      expect(gone.visit, MapShown.on(day(2025, 6, 1)));
      expect(gone.notThereOn, isNull);
    });
  });

  group('S05-27 AC1: a link with no date', () {
    // As S05-12 AC2's group: moved on Jun 14, 2024; put in on May 1, 2025;
    // taken down on Mar 1, 2024; moved on Jun 1, 2022 and taken down on
    // Jun 2, 2025.
    final moved = feeder('m', [
      place('m0', null, spot(1)),
      place('m1', day(2024, 6, 14), spot(2)),
    ]);
    final later = feeder('l', [place('l0', day(2025, 5, 1), spot(3))]);
    final down = feeder('d', [
      place('d0', null, spot(4)),
      gone('d1', day(2024, 3, 1)),
    ]);
    final movedThenDown = feeder('x', [
      place('x0', null, spot(5)),
      place('x1', day(2022, 6, 1), spot(6)),
      gone('x2', day(2025, 6, 2)),
    ]);

    test('S05-27 AC1 (a): a live feature the saved view has opens in the '
        'saved view, at the place it has, with no visit and no line', () {
      for (final (feature, saved, placeId) in [
        (moved, MapShown.today, 'm1'),
        (moved, MapShown.year(2023), 'm0'),
        (later, MapShown.today, 'l0'),
        (later, MapShown.year(2025), 'l0'),
        // Taken down in 2024: the 2023 map and 2024's have it.
        (down, MapShown.year(2023), 'd0'),
        (down, MapShown.year(2024), 'd0'),
        // At an earlier place than its last: that place, in that year.
        (movedThenDown, MapShown.year(2021), 'x0'),
        (movedThenDown, MapShown.year(2024), 'x1'),
      ]) {
        final opening = opens(feature, null, saved: saved);
        final reason = '${feature.id} in $saved';
        expect(opening.place?.id, placeId, reason: reason);
        expect(opening.visit, isNull, reason: reason);
        expect(opening.notThereOn, isNull, reason: reason);
      }
      // A feature with no row: its one place, from the beginning.
      final legacy = opens(feeder('o', null, stored: spot(7)), null);
      expect(legacy.place?.shape, spot(7));
      expect(legacy.visit, isNull);
    });

    test('S05-27 AC1 (c): taken down: a visit to the last day of its latest '
        'place with a shape, with no "It wasn\'t on the map" line', () {
      final opening = opens(down, null);
      expect(opening.place?.id, 'd0');
      expect(opening.place?.shape, spot(4));
      expect(opening.visit, MapShown.on(day(2024, 2, 29)));
      expect(opening.notThereOn, isNull);
      // Moved before it was taken down: its latest place, not its first.
      final last = opens(movedThenDown, null);
      expect(last.place?.id, 'x1');
      expect(last.place?.shape, spot(6));
      expect(last.visit, MapShown.on(day(2025, 6, 1)));
      expect(last.notThereOn, isNull);
      // A saved year after it was taken down hasn't it either.
      expect(
        opens(down, null, saved: MapShown.year(2025)).visit,
        MapShown.on(day(2024, 2, 29)),
      );
    });

    test('S05-27 AC1 (c): not there in the saved year: a visit to the last '
        'day of its latest place, today for one that holds until today, '
        'with no line', () {
      // Put in in 2025: 2023's map hasn't it; it holds until today.
      final put = opens(later, null, saved: MapShown.year(2023));
      expect(put.place?.id, 'l0');
      expect(put.visit, MapShown.on(today));
      expect(put.notThereOn, isNull);
      // Put in in 2021 and moved in 2024: 2020's map has none of it.
      final early = feeder('e', [
        place('e0', day(2021, 4, 1), spot(1)),
        place('e1', day(2024, 6, 14), spot(2)),
      ]);
      final before = opens(early, null, saved: MapShown.year(2020));
      expect(before.place?.id, 'e1');
      expect(before.visit, MapShown.on(today));
      expect(before.notThereOn, isNull);
    });

    test("S05-27 AC1: a date that isn't a real date, or one after this "
        "phone's today, reads as none and opens as no date", () {
      for (final text in ['2026-11-29', '2027-01-01', '2024-02-30', 'Feb 3']) {
        final date = readMapLinkDate(text, today: today);
        expect(date, isNull, reason: text);
        final opening = featureLinkOpens(
          down,
          date: date,
          saved: MapShown.today,
          today: today,
        );
        expect(opening, opens(down, null), reason: text);
        expect(opening.visit, MapShown.on(day(2024, 2, 29)), reason: text);
        expect(opening.notThereOn, isNull, reason: text);
      }
    });

    test("S05-27 AC1 (S05-12's reading 8): a feature with no place with a "
        "shape opens in the saved view at no place, so the camera doesn't "
        'move, with no line', () {
      final never = feeder('v', [gone('v0', day(2020))]);
      for (final saved in [MapShown.today, MapShown.year(2023)]) {
        final opening = opens(never, null, saved: saved);
        expect(opening.place, isNull, reason: '$saved');
        expect(opening.visit, isNull, reason: '$saved');
        expect(opening.notThereOn, isNull, reason: '$saved');
      }
    });

    test('S05-27 AC1 (c) (D16): taken down after a place this version '
        "can't read: a visit to that place's last day, which has no shape "
        'to move the camera to, with no line', () {
      final odd = feeder('u', [
        place('u0', null, spot(1)),
        place('u1', day(2023), null, unreadable: 'A circle'),
        gone('u2', day(2025)),
      ]);
      final opening = opens(odd, null);
      expect(opening.place?.id, 'u1');
      expect(opening.place?.shape, isNull);
      expect(opening.visit, MapShown.on(day(2024, 12, 31)));
      expect(opening.notThereOn, isNull);
    });
  });

  // QA Sprint 5 round 6 (2026-12-06): the route's date at the year's end
  // and with a local today; design 6.1's table and Q209's rule (design 13)
  // with the current year saved, a move on Jan 1, a move inside the saved
  // year, the day it was taken down, and a feature with no place.
  group('QA S05-12 (round 6)', () {
    test('QA S05-12 AC1 (round 6): a local today late in the day, Jan 1, a '
        'leap day, and years the pattern holds but no entry has', () {
      final lateLocal = DateTime(2026, 11, 28, 23, 59);
      expect(
        readMapLinkDate('2026-11-28', today: lateLocal),
        DateTime.utc(2026, 11, 28),
      );
      expect(readMapLinkDate('2026-11-29', today: lateLocal), isNull);
      final newYear = DateTime.utc(2027);
      expect(
        readMapLinkDate('2026-12-31', today: newYear),
        DateTime.utc(2026, 12, 31),
      );
      expect(readMapLinkDate('2027-01-01', today: newYear), newYear);
      expect(readMapLinkDate('2027-01-02', today: newYear), isNull);
      expect(
        readMapLinkDate('2024-02-29', today: today),
        DateTime.utc(2024, 2, 29),
      );
      expect(readMapLinkDate('2023-02-29', today: today), isNull);
      expect(readMapLinkDate('9999-12-31', today: today), isNull);
      expect(readMapLinkDate('-001-01-01', today: today), isNull);
      expect(readMapLinkDate('+2023-02-03', today: today), isNull);
      // Year 0 fits the pattern and is in the past: read (a visit to it
      // draws only places "from the beginning").
      expect(readMapLinkDate('0000-01-01', today: today), DateTime.utc(0));
    });

    test('QA S05-12 AC2 (c) (round 6): taken down earlier this year: with '
        'the current year saved it opens there with the line; on today\'s '
        'map, a visit to the day before it was taken down', () {
      final down = feeder('d', [
        place('d0', null, spot(1)),
        gone('d1', day(2026, 4, 1)),
      ]);
      final thisYear = opens(down, day(2026, 5, 1), saved: MapShown.year(2026));
      expect(thisYear.place?.id, 'd0');
      expect(thisYear.visit, isNull);
      expect(thisYear.notThereOn, day(2026, 5, 1));
      final onToday = opens(down, day(2026, 5, 1));
      expect(onToday.place?.id, 'd0');
      expect(onToday.visit, MapShown.on(day(2026, 3, 31)));
      expect(onToday.notThereOn, day(2026, 5, 1));
      // The day it was taken down is "not there"; the day before isn't.
      expect(opens(down, day(2026, 4, 1)).notThereOn, day(2026, 4, 1));
      final before = opens(down, day(2026, 3, 31));
      expect(before.notThereOn, isNull);
      expect(before.visit, MapShown.on(day(2026, 3, 31)));
      // With the current year saved, the day before opens as that year.
      expect(
        opens(down, day(2026, 3, 31), saved: MapShown.year(2026)).visit,
        isNull,
      );
    });

    test('QA S05-12 AC2 (round 6): a move on Jan 1, 2024: with 2023 saved, '
        'Dec 31, 2023 opens the 2023 map and Jan 1, 2024 a visit; with 2024 '
        'saved, the reverse', () {
      final moved = feeder('n', [
        place('n0', null, spot(1)),
        place('n1', day(2024), spot(2)),
      ]);
      final y2023 = MapShown.year(2023);
      final y2024 = MapShown.year(2024);
      expect(opens(moved, day(2023, 12, 31), saved: y2023).visit, isNull);
      expect(
        opens(moved, day(2024), saved: y2023).visit,
        MapShown.on(day(2024)),
      );
      expect(
        opens(moved, day(2023, 12, 31), saved: y2024).visit,
        MapShown.on(day(2023, 12, 31)),
      );
      expect(opens(moved, day(2024), saved: y2024).visit, isNull);
    });

    test('QA S05-12 AC2 (b) (round 6; O49 question 3): a move inside the '
        'saved year: the year\'s map has the later place, so a date before '
        'the move opens a visit at the earlier one', () {
      final moved = feeder('j', [
        place('j0', null, spot(1)),
        place('j1', day(2024, 6, 14), spot(2)),
      ]);
      final february = opens(
        moved,
        day(2024, 2, 3),
        saved: MapShown.year(2024),
      );
      expect(february.place?.id, 'j0');
      expect(february.visit, MapShown.on(day(2024, 2, 3)));
      final july = opens(moved, day(2024, 7, 3), saved: MapShown.year(2024));
      expect(july.place?.id, 'j1');
      expect(july.visit, isNull);
    });

    test('QA S05-12 AC2 (c) (round 6, reading 8): a feature with no place '
        'with a shape opens in the saved view with the line, at no place', () {
      final never = feeder('v', [gone('v0', day(2020))]);
      final opening = opens(never, day(2023, 3, 3));
      expect(opening.place, isNull);
      expect(opening.visit, isNull);
      expect(opening.notThereOn, day(2023, 3, 3));
      expect(opens(never, null).place, isNull);
    });

    test('QA S05-12 AC2 (c) (round 6, D16): taken down after a place this '
        'version can\'t read: it opens at that place, which has no shape to '
        'move the camera to, on a visit to its last day', () {
      final odd = feeder('u', [
        place('u0', null, spot(1)),
        place('u1', day(2023), null, unreadable: 'A circle'),
        gone('u2', day(2025)),
      ]);
      final opening = opens(odd, day(2026, 1, 1));
      expect(opening.place?.id, 'u1');
      expect(opening.place?.shape, isNull);
      expect(opening.visit, MapShown.on(day(2024, 12, 31)));
      expect(opening.notThereOn, day(2026, 1, 1));
    });
  });

  // QA Sprint 5 round 14 (2026-12-07): a link with no date at the year's
  // end, with the current year saved, and for a feature removed and back.
  group('QA S05-27 (round 14)', () {
    // Taken down on Jan 1, 2026 (the current year's first day).
    final downJan1 = feeder('j', [
      place('j0', null, spot(1)),
      gone('j1', day(2026)),
    ]);
    // Put in on Jan 1, 2026.
    final upJan1 = feeder('u', [place('u0', day(2026), spot(2))]);
    // Taken down on Apr 1, 2026, earlier this year.
    final downThisYear = feeder('t', [
      place('t0', null, spot(3)),
      gone('t1', day(2026, 4, 1)),
    ]);
    // Taken down on Jun 2, 2025 and back from Mar 1, 2026 at another place.
    final back = feeder('b', [
      place('b0', null, spot(4)),
      gone('b1', day(2025, 6, 2)),
      place('b2', day(2026, 3, 1), spot(5)),
    ]);

    test('QA S05-27 AC1 (round 14): taken down on Jan 1, 2026: with no '
        'date, 2025\'s map has it, as (a); today\'s map and 2026\'s haven\'t '
        'it, so a visit to Dec 31, 2025, with no line', () {
      final in2025 = opens(downJan1, null, saved: MapShown.year(2025));
      expect(in2025.place?.id, 'j0');
      expect(in2025.visit, isNull);
      expect(in2025.notThereOn, isNull);
      for (final saved in [MapShown.today, MapShown.year(2026)]) {
        final opening = opens(downJan1, null, saved: saved);
        expect(opening.place?.id, 'j0', reason: '$saved');
        expect(opening.visit, MapShown.on(day(2025, 12, 31)), reason: '$saved');
        expect(opening.notThereOn, isNull, reason: '$saved');
      }
    });

    test('QA S05-27 AC1 (round 14): put in on Jan 1, 2026: with no date, '
        'today\'s map and 2026\'s have it, as (a); 2025\'s hasn\'t, so a '
        'visit to today, with no line', () {
      for (final saved in [MapShown.today, MapShown.year(2026)]) {
        final opening = opens(upJan1, null, saved: saved);
        expect(opening.place?.id, 'u0', reason: '$saved');
        expect(opening.visit, isNull, reason: '$saved');
      }
      final in2025 = opens(upJan1, null, saved: MapShown.year(2025));
      expect(in2025.place?.id, 'u0');
      expect(in2025.visit, MapShown.on(today));
      expect(in2025.notThereOn, isNull);
    });

    test('QA S05-27 AC1 (round 14): taken down earlier this year: the '
        'current year\'s map has it (design 6.1), so no visit; today\'s map '
        'hasn\'t, so a visit to Mar 31, 2026', () {
      final current = opens(downThisYear, null, saved: MapShown.year(2026));
      expect(current.place?.id, 't0');
      expect(current.visit, isNull);
      final onToday = opens(downThisYear, null);
      expect(onToday.place?.id, 't0');
      expect(onToday.visit, MapShown.on(day(2026, 3, 31)));
      expect(onToday.notThereOn, isNull);
    });

    test('QA S05-27 AC1 (round 14): removed and back at another place: with '
        'no date, today\'s map and 2026\'s open at its new place and 2025\'s '
        'at its first, each with no visit', () {
      final onToday = opens(back, null);
      expect(onToday.place?.id, 'b2');
      expect(onToday.visit, isNull);
      // 2025's map has its first place (there until Jun 1, 2025).
      expect(opens(back, null, saved: MapShown.year(2025)).place?.id, 'b0');
      // Put in again only in 2026: a saved 2026 has it.
      expect(opens(back, null, saved: MapShown.year(2026)).place?.id, 'b2');
      expect(opens(back, null, saved: MapShown.year(2026)).visit, isNull);
    });
  });

  group('S05-6 AC1: "Show" on a row of "Where it\'s been"', () {
    // From the beginning, moved on Jun 14, 2022 and on Mar 3, 2024
    // (today's).
    final h = history([
      place('a', null, spot(1)),
      place('b', day(2022, 6, 14), spot(2), order: 1),
      place('c', day(2024, 3, 3), spot(3), order: 2),
    ]);
    final current = h.placeWithId('c')!;
    final middle = h.placeWithId('b')!;
    final first = h.placeWithId('a')!;
    FeatureLinkOpening show(
      Place place, {
      MapShown onScreen = MapShown.today,
      MapShown saved = MapShown.today,
    }) => placeShowOpens(place, onScreen: onScreen, saved: saved, today: today);

    test("S05-6 AC1 (Q211): the current place on today's map: today's map, "
        'no visit', () {
      final opening = show(current);
      expect(opening.place, current);
      expect(opening.visit, isNull);
      expect(opening.notThereOn, isNull);
    });

    test('S05-6 AC1: a place the year on screen has: that year, no visit', () {
      const y2023 = MapShown.year(2023);
      final opening = show(middle, onScreen: y2023, saved: y2023);
      expect(opening.place, middle);
      expect(opening.visit, isNull);
    });

    test('S05-6 AC1: a place the visit on screen has: the visit stays', () {
      final visit = MapShown.on(day(2023, 2, 3));
      expect(show(middle, onScreen: visit).visit, visit);
    });

    test('S05-6 AC1: on a visit, a place the saved view has: the visit ends '
        "(the current place, today's map)", () {
      final opening = show(current, onScreen: MapShown.on(day(2023, 2, 3)));
      expect(opening.place, current);
      expect(opening.visit, isNull);
    });

    test('S05-6 AC1: a place neither view has: a visit to its last day', () {
      expect(show(middle).visit, MapShown.on(day(2024, 3, 2)));
      expect(show(first).visit, MapShown.on(day(2022, 6, 13)));
      const y2023 = MapShown.year(2023);
      expect(
        show(first, onScreen: y2023, saved: y2023).visit,
        MapShown.on(day(2022, 6, 13)),
      );
    });

    test('S05-6 AC1: the current place with a past year saved: a visit to '
        'today, its last day', () {
      const y2023 = MapShown.year(2023);
      expect(
        show(current, onScreen: y2023, saved: y2023).visit,
        MapShown.on(today),
      );
    });

    test("S05-6 AC1: the first of two places in one year, which no year's "
        'map shows: a visit to its last day', () {
      final two = history([
        place('x', null, spot(5)),
        place('y', day(2023, 3, 3), spot(6), order: 1),
        place('z', day(2023, 9, 1), spot(7), order: 2),
      ]);
      const y2023 = MapShown.year(2023);
      expect(
        show(two.placeWithId('y')!, onScreen: y2023, saved: y2023).visit,
        MapShown.on(day(2023, 8, 31)),
      );
    });
  });
}
