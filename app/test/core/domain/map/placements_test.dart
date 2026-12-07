// S05-2: places over time. A feature's placements (and the boundary's
// rows) read in date order, and the place on a date, today and in a year,
// each with the place shown (map history design 6.3, "Reading"; D37).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/import_rules.dart';
import '../../../support/placement_helpers.dart';

void main() {
  group('S05-2 AC1: the order of placements', () {
    test('S05-2 AC1: rows are in date order, "from the beginning" first, '
        'whatever order they come in', () {
      final h = history([
        place('c', day(2024, 3, 3), spot(3)),
        place('a', null, spot(1)),
        gone('d', day(2025, 6, 2)),
        place('b', day(2022, 6, 14), spot(2)),
      ]);
      expect([for (final row in h.rows) row.id], ['a', 'b', 'c', 'd']);
      expect(h.replaced, isEmpty);
    });

    test('S05-2 AC1: of two with one date, the one created later counts and '
        'the other is reported as replaced', () {
      final h = history([
        place('later', day(2023, 5, 1), spot(2), order: 9),
        place('first', null, spot(1)),
        place('earlier', day(2023, 5, 1), spot(3), order: 4),
      ]);
      expect([for (final row in h.rows) row.id], ['first', 'later']);
      expect([for (final row in h.replaced) row.id], ['earlier']);
      expect(h.onDate(day(2023, 5, 1))!.shape, spot(2));
    });

    test('S05-2 AC1: created at the same time, the higher id counts; two '
        '"from the beginning" rows follow the same rule', () {
      final h = history([
        place('b', null, spot(2), order: 1),
        place('a', null, spot(1), order: 1),
      ]);
      expect([for (final row in h.rows) row.id], ['b']);
      expect([for (final row in h.replaced) row.id], ['a']);
    });

    test('S05-2 AC1: each place holds from its date to the day before the '
        'next one\'s, and the last "until today", with no end stored', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        gone('c', day(2024, 3, 3)),
      ]);
      final places = h.places;
      expect(places[0].firstDay, isNull);
      expect(places[0].lastDay, day(2022, 6, 13));
      expect(places[1].firstDay, day(2022, 6, 14));
      expect(places[1].lastDay, day(2024, 3, 2));
      expect(places[2].firstDay, day(2024, 3, 3));
      expect(places[2].lastDay, isNull);
      // Across a month's and a leap year's end.
      expect(
        history([
          place('a', null, spot(1)),
          place('b', day(2024, 3, 1), spot(2)),
        ]).places.first.lastDay,
        day(2024, 2, 29),
      );
    });

    test('S05-2 AC1: the order is S05-1\'s (livePlacementsOrder): the date, '
        'then the created time, then the id; a row with no created time '
        'comes first among its date', () {
      final rows = [
        place('z', day(2023), spot(1), order: 1),
        Placement(
          id: 'y',
          effectiveFrom: day(2023),
          geometry: spot(2),
          shapeText: 'y',
        ),
        place('x', day(2023), spot(3), order: 1),
        place('w', day(2022), spot(4), order: 30),
      ];
      final sorted = [...rows]..sort(comparePlacements);
      expect([for (final row in sorted) row.id], ['w', 'y', 'x', 'z']);
      final h = history(rows);
      expect([for (final row in h.rows) row.id], ['w', 'z']);
      expect([for (final row in h.replaced) row.id], ['y', 'x']);
    });

    test('S05-2 AC1: today\'s place is the latest row in that order, so it '
        'matches map_features.geometry (the latest row with a shape)', () {
      final h = history([
        place('b', day(2024, 3, 3), spot(2), order: 1),
        place('a', null, spot(1), order: 5),
        place('c', day(2024, 3, 3), spot(3), order: 2),
      ]);
      expect(h.today!.id, 'c');
      expect(h.today!.shape, spot(3));
    });
  });

  group('S05-2 AC1 (D16): a stored date that isn\'t a real date', () {
    test('S05-2 AC1: "2026-02-30" sorts by its text, as SQL sorts it, and '
        'holds from Feb 28, 2026, the last real day not after it', () {
      final h = history([
        place('a', null, spot(1)),
        place('odd', null, spot(2), badDate: '2026-02-30'),
        place('march', day(2026, 3, 1), spot(3)),
      ]);
      expect([for (final row in h.rows) row.id], ['a', 'odd', 'march']);
      final odd = h.placeWithId('odd')!;
      expect(odd.dateUnreadable, isTrue);
      expect(odd.firstDay, day(2026, 2, 28));
      expect(odd.lastDay, day(2026, 2, 28));
      expect(h.onDate(day(2026, 2, 27))!.id, 'a');
      expect(h.onDate(day(2026, 2, 28))!.id, 'odd');
      expect(h.onDate(day(2026, 3, 1))!.id, 'march');
    });

    test('S05-2 AC1: a real date on that same last day sorts before it and '
        'holds no day; the year\'s map skips it', () {
      final h = history([
        place('a', null, spot(1)),
        place('real', day(2026, 2, 28), spot(2)),
        place('odd', null, null, badDate: '2026-02-30'),
      ]);
      expect([for (final row in h.rows) row.id], ['a', 'real', 'odd']);
      final real = h.placeWithId('real')!;
      expect(real.holdsNoDay, isTrue);
      expect(real.holdsOn(day(2026, 2, 28)), isFalse);
      expect(h.onDate(day(2026, 2, 28)), isNull);
      expect(h.inYear(2026)!.id, 'a');
      expect(h.today, isNull);
    });

    test('S05-2 AC1: a month past 12 holds from Dec 31 of its year; month 00 '
        'from Dec 31 of the year before; day 00 from the month before\'s '
        'last day', () {
      Placement odd(String text) => place('o', null, spot(1), badDate: text);
      expect(placementDay(odd('2026-13-01')), day(2026, 12, 31));
      expect(placementDay(odd('2026-00-10')), day(2025, 12, 31));
      expect(placementDay(odd('2026-03-00')), day(2026, 2, 28));
      expect(placementDay(odd('2026-04-31')), day(2026, 4, 30));
      expect(placementDay(odd('soon')), isNull);
    });

    test('S05-2 AC1: text that isn\'t a date\'s shape holds from the row '
        'before it, and nothing throws', () {
      final h = history([
        place('a', day(2020), spot(1)),
        place('odd', null, spot(2), badDate: 'soon'),
      ]);
      expect([for (final row in h.rows) row.id], ['a', 'odd']);
      expect(h.today!.id, 'odd');
      expect(h.inYear(2021)!.id, 'odd');
      final first = history([place('odd', null, spot(2), badDate: 'x')]);
      expect(first.today!.id, 'odd');
      expect(first.onDate(day(2020))!.id, 'odd');
    });
  });

  group('S05-2 AC1: a feature with no live placement', () {
    final fallback = Placement(id: 'default', geometry: spot(1));

    test('S05-2 AC1: no row reads as the default placement given, one from '
        'the beginning holding the feature\'s shape, so it stays on every '
        'map', () {
      final h = PlaceHistory(const [], whenEmpty: fallback);
      expect(h.today!.id, 'default');
      expect(h.inYear(2001)!.shape, spot(1));
      expect(h.onDate(day(1990))!.id, 'default');
    });

    test('S05-2 AC1: rows that say nothing count as none; any row that '
        'counts is read instead of the default', () {
      expect(
        PlaceHistory([
          place('empty', null, null),
        ], whenEmpty: fallback).today!.id,
        'default',
      );
      expect(
        PlaceHistory([
          place('a', day(2024), spot(2)),
        ], whenEmpty: fallback).onDate(day(2023)),
        isNull,
      );
    });

    test('S05-2 AC7: the boundary gives no default: no row is no '
        'boundary', () {
      expect(PlaceHistory(const []).today, isNull);
      expect(PlaceHistory(const []).inYear(2023), isNull);
    });
  });

  group('S05-2 AC2: the place on a date', () {
    final h = history([
      place('first', day(2021, 4, 10), spot(1)),
      place('moved', day(2022, 6, 14), spot(2)),
      gone('down', day(2023, 6, 2)),
      place('back', day(2025, 1, 20), spot(2)),
    ]);

    test('S05-2 AC2: before the first dated placement it wasn\'t there '
        'yet', () {
      expect(h.onDate(day(2021, 4, 9)), isNull);
      expect(h.onDate(day(1990)), isNull);
    });

    test('S05-2 AC2: on its first day it is there', () {
      expect(h.onDate(day(2021, 4, 10))!.id, 'first');
    });

    test('S05-2 AC2: on a move\'s own day it is at the new place; the day '
        'before at the earlier one', () {
      expect(h.onDate(day(2022, 6, 14))!.id, 'moved');
      expect(h.onDate(day(2022, 6, 13))!.id, 'first');
    });

    test('S05-2 AC2: between moves it is at the earlier one', () {
      expect(h.onDate(day(2021, 12, 31))!.id, 'first');
      expect(h.onDate(day(2023, 1, 1))!.id, 'moved');
    });

    test('S05-2 AC2: after a "not there" row it isn\'t there', () {
      expect(h.onDate(day(2023, 6, 2)), isNull);
      expect(h.onDate(day(2024, 12, 31)), isNull);
    });

    test('S05-2 AC2: after being put back it is at the place put back', () {
      expect(h.onDate(day(2025, 1, 20))!.id, 'back');
      expect(h.onDate(day(2026, 12, 5))!.id, 'back');
    });

    test('S05-2 AC2: the time of day is ignored: a date is a calendar '
        'date', () {
      expect(h.onDate(DateTime.utc(2022, 6, 14, 23, 59))!.id, 'moved');
      expect(h.onDate(DateTime(2022, 6, 13, 0, 1))!.id, 'first');
    });

    test('S05-2 AC2: a feature with one place from the beginning is there '
        'on every date', () {
      final only = history([place('only', null, spot(1))]);
      expect(only.onDate(day(1900))!.id, 'only');
      expect(only.onDate(day(2026, 12, 5))!.id, 'only');
    });
  });

  group('S05-2 AC3: today\'s map', () {
    test('S05-2 AC3: each feature is at its last placement', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2024, 3, 3), spot(2)),
      ]);
      expect(h.today!.id, 'b');
      expect(h.today!.lastDay, isNull);
    });

    test('S05-2 AC3: a feature whose last placement is "not there" isn\'t '
        'on today\'s map', () {
      final h = history([
        place('a', null, spot(1)),
        gone('b', day(2025, 6, 2)),
      ]);
      expect(h.today, isNull);
      expect(history(const []).today, isNull);
    });

    test('S05-2 AC3: no clock is read: a row dated in 2999 is today\'s, '
        'whatever the day the test runs', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2999), spot(2)),
      ]);
      expect(h.today!.id, 'b');
      expect(h.shownIn(MapShown.today)!.id, 'b');
    });
  });

  group('S05-2 AC4: a year\'s map', () {
    test('S05-2 AC4: a feature moved in June shows at its new place that '
        'year, and at the old one the year before', () {
      final h = history([
        place('old', null, spot(1)),
        place('new', day(2023, 6, 14), spot(2)),
      ]);
      expect(h.inYear(2023)!.id, 'new');
      expect(h.inYear(2022)!.id, 'old');
      expect(h.inYear(2024)!.id, 'new');
    });

    test('S05-2 AC4: one taken down in June is on that year\'s map with its '
        '"Removed" date, and not on the next', () {
      final h = history([
        place('a', null, spot(1)),
        gone('down', day(2023, 6, 2)),
      ]);
      final shown = h.inYear(2023)!;
      expect(shown.id, 'a');
      expect(shown.followedByNotThere, isTrue);
      expect(shown.removedOn, day(2023, 6, 2));
      expect(h.inYear(2024), isNull);
    });

    test('S05-2 AC4: one taken down on Jan 1 isn\'t on that year\'s map; '
        'one taken down on Dec 31 is', () {
      final janFirst = history([
        place('a', null, spot(1)),
        gone('down', day(2023)),
      ]);
      expect(janFirst.inYear(2023), isNull);
      expect(janFirst.inYear(2022)!.id, 'a');
      final decLast = history([
        place('a', null, spot(1)),
        gone('down', day(2023, 12, 31)),
      ]);
      expect(decLast.inYear(2023)!.id, 'a');
    });

    test('S05-2 AC4: one put in during the year is on it, and not on the '
        'year before', () {
      final h = history([place('a', day(2023, 9, 1), spot(1))]);
      expect(h.inYear(2023)!.id, 'a');
      expect(h.inYear(2022), isNull);
    });

    test('S05-2 AC4: one not there at all that year isn\'t on it', () {
      final h = history([
        place('a', null, spot(1)),
        gone('down', day(2021, 6, 2)),
        place('back', day(2025, 3, 1), spot(1)),
      ]);
      expect(h.inYear(2022), isNull);
      expect(h.inYear(2023), isNull);
      expect(h.inYear(2024), isNull);
      expect(h.inYear(2021)!.id, 'a');
      expect(h.inYear(2025)!.id, 'back');
    });

    test('S05-2 AC4: with two places in one year, the year shows the last '
        'shape it had that year, even when it was taken down after it', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2023, 3, 1), spot(2)),
        gone('down', day(2023, 8, 1)),
      ]);
      expect(h.inYear(2023)!.id, 'b');
      expect(h.inYear(2023)!.removedOn, day(2023, 8, 1));
    });

    test('S05-2 AC4: a year before the first dated placement shows only '
        'what was there from the beginning', () {
      final always = history([
        place('a', null, spot(1)),
        place('a2', day(2022, 6, 14), spot(2)),
      ]);
      final later = history([place('b', day(2022, 6, 14), spot(3))]);
      final shown = placesShown(
        ['always', 'later'],
        historyOf: (name) => name == 'always' ? always : later,
        view: const MapShown.year(2020),
      );
      expect([for (final s in shown) s.item], ['always']);
      expect(shown.single.place.id, 'a');
    });

    test('S05-2 AC4: the current year is today\'s map plus what was taken '
        'down this year', () {
      // Today is in 2026; the year rule takes no "today".
      final here = history([place('here', null, spot(1))]);
      final movedThisYear = history([
        place('m1', null, spot(2)),
        place('m2', day(2026, 4, 1), spot(3)),
      ]);
      final downThisYear = history([
        place('d1', null, spot(4)),
        gone('d2', day(2026, 3, 1)),
      ]);
      final downLastYear = history([
        place('l1', null, spot(5)),
        gone('l2', day(2025, 3, 1)),
      ]);
      final all = [here, movedThisYear, downThisYear, downLastYear];
      final year = [for (final h in all) h.inYear(2026)?.id];
      final today = [for (final h in all) h.today?.id];
      expect(today, ['here', 'm2', null, null]);
      expect(year, ['here', 'm2', 'd1', null]);
    });

    test('S05-2 AC4: a year after today\'s reads as today\'s map', () {
      for (final h in [
        history([place('a', null, spot(1))]),
        history([
          place('a', null, spot(1)),
          place('b', day(2026, 11, 30), spot(2)),
        ]),
        history([place('a', null, spot(1)), gone('b', day(2026, 11, 30))]),
        history([
          place('a', null, spot(1)),
          gone('b', day(2024)),
          place('c', day(2026, 2, 2), spot(1)),
        ]),
      ]) {
        expect(h.inYear(2027), h.today, reason: '$h');
        expect(h.shownIn(const MapShown.year(2030)), h.today, reason: '$h');
      }
    });
  });

  group('S05-2 AC5: the place shown', () {
    final h = history([
      place('first', day(2021, 4, 10), spot(1)),
      place('moved', day(2022, 6, 14), spot(2)),
      gone('down', day(2025, 6, 2)),
    ]);

    test('S05-2 AC5: on a date: the placement\'s id, its first and last '
        'day, whether it is the first and what comes after it', () {
      final first = h.shownIn(MapShown.on(day(2021, 5, 1)))!;
      expect(first.id, 'first');
      expect(first.firstDay, day(2021, 4, 10));
      expect(first.lastDay, day(2022, 6, 13));
      expect(first.isFirst, isTrue);
      expect(first.hasNext, isTrue);
      expect(first.followedByNotThere, isFalse);
      expect(first.removedOn, isNull);
    });

    test('S05-2 AC5: in a year: a place followed by "not there"', () {
      final shown = h.shownIn(const MapShown.year(2025))!;
      expect(shown.id, 'moved');
      expect(shown.firstDay, day(2022, 6, 14));
      expect(shown.lastDay, day(2025, 6, 1));
      expect(shown.isFirst, isFalse);
      expect(shown.hasNext, isTrue);
      expect(shown.followedByNotThere, isTrue);
      expect(shown.followedOnlyByNotThere, isTrue);
      expect(shown.removedOn, day(2025, 6, 2));
    });

    test('S05-2 AC5: today: the last place, "until today", nothing after '
        'it', () {
      final now = history([
        place('a', null, spot(1)),
        place('b', day(2024, 3, 3), spot(2)),
      ]).shownIn(MapShown.today)!;
      expect(now.id, 'b');
      expect(now.firstDay, day(2024, 3, 3));
      expect(now.lastDay, isNull);
      expect(now.isFirst, isFalse);
      expect(now.hasNext, isFalse);
      expect(now.followedByNotThere, isFalse);
    });

    test('S05-2 AC5: the only place, from the beginning, is the first and '
        'has nothing after it', () {
      final only = history([place('only', null, spot(1))]);
      for (final view in [
        MapShown.today,
        const MapShown.year(2001),
        MapShown.on(day(1999, 2, 3)),
      ]) {
        final shown = only.shownIn(view)!;
        expect(shown.id, 'only', reason: '$view');
        expect(shown.firstDay, isNull);
        expect(shown.lastDay, isNull);
        expect(shown.isFirst, isTrue);
        expect(shown.hasNext, isFalse);
      }
    });

    test('S05-2 AC5: a place after a "not there" row with no shape before '
        'it is still the first', () {
      final h = history([
        gone('early', day(2019)),
        place('a', day(2020), spot(1)),
      ]);
      expect(h.today!.isFirst, isTrue);
      expect(h.onDate(day(2019, 6)), isNull);
    });

    test('S05-2 AC5: a place followed by "not there" and then put back '
        'isn\'t followed only by "not there"', () {
      final h = history([
        place('a', null, spot(1)),
        gone('down', day(2023)),
        place('back', day(2024), spot(1)),
      ]);
      final shown = h.inYear(2022)!;
      expect(shown.followedByNotThere, isTrue);
      expect(shown.followedOnlyByNotThere, isFalse);
    });

    test('S05-2 AC5: placesShown gives each feature with its place, in the '
        'order given, for each of the three views', () {
      final a = history([
        place('a1', null, spot(1)),
        place('a2', day(2023, 6, 1), spot(2)),
      ]);
      final b = history([
        place('b1', null, spot(3)),
        gone('b2', day(2024, 2, 1)),
      ]);
      final c = history([place('c1', day(2025), spot(4))]);
      final histories = {'a': a, 'b': b, 'c': c};
      List<String> ids(MapShown view) => [
        for (final s in placesShown(
          ['a', 'b', 'c'],
          historyOf: (name) => histories[name]!,
          view: view,
        ))
          '${s.item}:${s.place.id}',
      ];
      expect(ids(MapShown.today), ['a:a2', 'c:c1']);
      expect(ids(const MapShown.year(2024)), ['a:a2', 'b:b1']);
      expect(ids(MapShown.on(day(2023, 1, 5))), ['a:a1', 'b:b1']);
    });
  });

  group('S05-2 AC6: shapes this version can\'t read, and empty rows', () {
    test('S05-2 AC6: a place whose shape can\'t be read means the feature '
        'was there: listed, not drawn', () {
      final h = history([
        place('odd', null, null, unreadable: 'Unknown type "Circle"'),
      ]);
      final shown = placesShown(
        ['f'],
        historyOf: (_) => h,
        view: MapShown.today,
      );
      expect(shown, hasLength(1));
      expect(shown.single.place.id, 'odd');
      expect(shown.single.place.isDrawn, isFalse);
      expect(shown.single.place.isNotThere, isFalse);
      expect(h.inYear(2020)!.id, 'odd');
      expect(h.onDate(day(2020))!.id, 'odd');
    });

    test('S05-2 AC6: a row with neither a date nor a shape is ignored; a '
        '"not there" row with a date is not', () {
      final h = history([
        place('empty', null, null),
        place('a', day(2020), spot(1)),
        gone('down', day(2022)),
      ]);
      expect([for (final row in h.rows) row.id], ['a', 'down']);
      expect(h.replaced, isEmpty);
      expect(h.onDate(day(2019)), isNull);
    });
  });

  group('S05-2 AC7: the boundary by date and by year', () {
    final boundary = PlaceHistory([
      boundaryRow('b1', null, outline(1)),
      boundaryRow('b2', day(2022, 6, 14), outline(2)),
      boundaryRow('none', day(2024, 3, 3), null),
      boundaryRow('b3', day(2025, 1, 1), outline(3)),
    ]);

    test('S05-2 AC7: the boundary on a date comes from the same functions', () {
      expect(boundary.onDate(day(2020))!.shape, outline(1));
      expect(boundary.onDate(day(2022, 6, 14))!.shape, outline(2));
      expect(boundary.onDate(day(2025, 2, 2))!.shape, outline(3));
      expect(boundary.today!.shape, outline(3));
    });

    test('S05-2 AC7: a row with no shape: no boundary from that date', () {
      expect(boundary.onDate(day(2024, 3, 3)), isNull);
      expect(boundary.onDate(day(2024, 12, 31)), isNull);
      expect(boundary.onDate(day(2024, 3, 2))!.shape, outline(2));
    });

    test('S05-2 AC7: the boundary in a year: the last outline it had that '
        'year, none in a year with none', () {
      expect(boundary.inYear(2021)!.shape, outline(1));
      expect(boundary.inYear(2022)!.shape, outline(2));
      expect(boundary.inYear(2024)!.shape, outline(2));
      expect(boundary.inYear(2024)!.removedOn, day(2024, 3, 3));
      expect(boundary.inYear(2025)!.shape, outline(3));
      final removed = PlaceHistory([
        boundaryRow('b1', null, outline(1)),
        boundaryRow('none', day(2023), null),
      ]);
      expect(removed.inYear(2023), isNull);
      expect(removed.today, isNull);
    });
  });

  group('S05-2 AC10: the rules stay pure and read no clock', () {
    test('S05-2 AC10: placements.dart and map_shown.dart import nothing '
        'from outside core/domain/, no Flutter or Drift, and call no clock '
        'or time zone', () {
      for (final path in [
        'core/domain/map/placements.dart',
        'core/domain/map/map_shown.dart',
        'core/domain/map/map_filter.dart',
      ]) {
        final source = File('lib/$path').readAsStringSync();
        expect(domainViolations(path, source), isEmpty, reason: path);
      }
    });

    test('S05-2 AC10: the scan fails on a clock read in a rule', () {
      expect(
        domainViolations(
          'core/domain/map/placements.dart',
          'final today = DateTime.now();',
        ),
        ['core/domain/map/placements.dart calls DateTime.now()'],
      );
    });

    test('S05-2 AC10: today, a date and a year are parameters: the readers '
        'give the same answer on any day', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2023, 6, 14), spot(2)),
      ]);
      expect(h.onDate(day(2023, 6, 13))!.id, 'a');
      expect(h.inYear(2022)!.id, 'a');
      expect(h.today!.id, 'b');
    });
  });
}
