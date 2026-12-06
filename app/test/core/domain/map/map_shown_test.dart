// S05-2 AC5 (D37): the three views a reader says it reads for: today's map
// (S05-18 AC6's `MapShown.today`), a year and a date, each a value with
// its own `==`, as S05-18's token compares them.
// QA S05-2 (round 4): the view values, and a view the readers don't know.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

void main() {
  group('S05-2 AC5: the views a reader names', () {
    test('S05-2 AC5: a year is equal to the same year only, and never to '
        'today\'s map', () {
      expect(const MapShown.year(2023), const MapShown.year(2023));
      expect(
        const MapShown.year(2023).hashCode,
        const MapShown.year(2023).hashCode,
      );
      expect(const MapShown.year(2023), isNot(const MapShown.year(2024)));
      expect(const MapShown.year(2023), isA<YearMap>());
      expect(const MapShown.year(2026), isNot(MapShown.today));
      expect(MapShown.today, isNot(const MapShown.year(2026)));
    });

    test('S05-2 AC5: a date keeps only its calendar date, and is equal to '
        'the same date only', () {
      final morning = MapShown.on(DateTime.utc(2023, 2, 3, 8, 30));
      final evening = MapShown.on(DateTime(2023, 2, 3, 22));
      expect(morning, evening);
      expect(morning.hashCode, evening.hashCode);
      expect((morning as MapOnDate).date, DateTime.utc(2023, 2, 3));
      expect(morning, isNot(MapShown.on(DateTime.utc(2023, 2, 4))));
      expect(morning, isNot(const MapShown.year(2023)));
      expect(morning, isNot(MapShown.today));
    });

    test('S05-2 AC5: today\'s map is unchanged (S05-18 AC6)', () {
      expect(MapShown.today, MapShown.today);
      expect(MapShown.today, isA<TodaysMap>());
      expect(MapShown.today.toString(), 'today');
    });
  });

  group('QA S05-2 (round 4): the view values', () {
    test('QA S05-2 AC5: a year made with const, without const and through '
        'YearMap is one value; Jan 1 of a year is a date, not the year', () {
      final year = 2023;
      expect(MapShown.year(year), const MapShown.year(2023));
      expect(const YearMap(2023), MapShown.year(year));
      expect(MapShown.year(year).hashCode, const YearMap(2023).hashCode);
      expect(MapShown.on(DateTime.utc(2023)), isNot(MapShown.year(2023)));
      expect({
        MapShown.year(year),
        const MapShown.year(2023),
        MapShown.today,
      }, hasLength(2));
    });

    test('QA S05-2 AC5 (D2): a date keeps its own calendar fields: a local '
        '23:59 on Dec 31 and a UTC midnight on Dec 31 are one date, Feb 29 '
        'stays Feb 29', () {
      expect(
        MapShown.on(DateTime(2023, 12, 31, 23, 59)),
        MapShown.on(DateTime.utc(2023, 12, 31)),
      );
      expect(
        (MapShown.on(DateTime(2024, 2, 29, 12)) as MapOnDate).date,
        DateTime.utc(2024, 2, 29),
      );
      expect(
        MapShown.on(DateTime.utc(2024, 2, 29)).toString(),
        'on 2024-02-29',
      );
      expect(const MapShown.year(2023).toString(), 'year 2023');
    });

    test('QA S05-2 AC5: a reader asked for a view it doesn\'t know throws an '
        'ArgumentError; the three it knows give their reader\'s place', () {
      final h = PlaceHistory([
        place('a', null, spot(1)),
        place('b', day(2024, 3, 3), spot(2)),
      ]);
      expect(() => h.shownIn(const _OtherView()), throwsArgumentError);
      expect(h.shownIn(MapShown.today)!.id, h.today!.id);
      expect(h.shownIn(const MapShown.year(2023))!.id, 'a');
      expect(h.shownIn(MapShown.on(day(2024, 3, 3)))!.id, 'b');
    });
  });
}

/// A view the readers don't know.
final class _OtherView extends MapShown {
  const _OtherView();
}
