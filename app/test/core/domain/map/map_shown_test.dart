// S05-2 AC5 (D37): the three views a reader says it reads for: today's map
// (S05-18 AC6's `MapShown.today`), a year and a date, each a value with
// its own `==`, as S05-18's token compares them.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';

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
}
