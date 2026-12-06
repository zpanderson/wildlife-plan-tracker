// QA S05-2 (round 4): the readers of placements.dart checked against a
// brute-force reading of the rows, day by day; year ends, Dec to Feb, leap
// days, moves on Jan 1 and Dec 31; stored dates that aren't real dates;
// the empty list; and the view values the readers take (D37, O49).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

/// The row that holds on [date] by the rules read literally (design 6.3,
/// "Order" and "On a date"), worked out without `PlaceHistory`: of each
/// stored date's rows the one created last (then the higher id) counts, and
/// on [date] the counting row with the latest date on or before it holds.
/// Null when none does or that row is "not there". Real dates only.
Placement? _oracleOn(List<Placement> rows, DateTime date) {
  final winners = _oracleWinners(rows);
  Placement? found;
  for (final row in winners) {
    final from = row.effectiveFrom;
    if (from == null || !from.isAfter(date)) found = row;
  }
  return found == null || found.isNotThere ? null : found;
}

/// The counting rows in date order, by the rule read literally.
List<Placement> _oracleWinners(List<Placement> rows) {
  final byDate = <DateTime?, Placement>{};
  for (final row in rows) {
    if (row.saysNothing) continue;
    final key = row.effectiveFrom;
    final held = byDate[key];
    if (held == null || _createdLater(row, held)) byDate[key] = row;
  }
  final keys = byDate.keys.toList()
    ..sort((a, b) {
      if (a == b) return 0;
      if (a == null) return -1;
      if (b == null) return 1;
      return a.compareTo(b);
    });
  return [for (final key in keys) byDate[key]!];
}

bool _createdLater(Placement a, Placement b) {
  final ac = a.createdAt!;
  final bc = b.createdAt!;
  if (ac != bc) return ac.isAfter(bc);
  return a.id.compareTo(b.id) > 0;
}

/// Today's map by the rule read literally: the last counting row, unless it
/// is "not there".
Placement? _oracleToday(List<Placement> rows) {
  final winners = _oracleWinners(rows);
  if (winners.isEmpty || winners.last.isNotThere) return null;
  return winners.last;
}

/// A year's map by O49 read literally: where the feature stood on the last
/// day of the year it was there at all.
Placement? _oracleYear(List<Placement> rows, int year) {
  for (
    var date = DateTime.utc(year, 12, 31);
    date.year == year;
    date = addDays(date, -1)
  ) {
    final found = _oracleOn(rows, date);
    if (found != null) return found;
  }
  return null;
}

final _edgeDays = [
  day(2020, 2, 28),
  day(2020, 2, 29),
  day(2020, 3, 1),
  day(2020, 12, 31),
  day(2021),
  day(2021, 2, 28),
  day(2021, 3, 1),
  day(2021, 12, 31),
  day(2022),
  day(2023, 12, 31),
  day(2024),
  day(2024, 2, 29),
  day(2024, 3, 1),
  day(2025, 12, 31),
  day(2026),
];

DateTime _randomDate(Random random) {
  if (random.nextInt(3) == 0) {
    return _edgeDays[random.nextInt(_edgeDays.length)];
  }
  return addDays(day(2019, 6, 1), random.nextInt(2750));
}

List<Placement> _randomRows(Random random, int n) {
  final count = 1 + random.nextInt(6);
  final dates = <DateTime?>[];
  final rows = <Placement>[];
  for (var i = 0; i < count; i++) {
    // Now and then a second row on a date already used (a merge).
    final DateTime? from = dates.isNotEmpty && random.nextInt(5) == 0
        ? dates[random.nextInt(dates.length)]
        : (random.nextInt(4) == 0 ? null : _randomDate(random));
    dates.add(from);
    final kind = random.nextInt(10);
    rows.add(
      place(
        // Ids in no particular order, so ties fall to the id.
        'h$n-${random.nextInt(1000)}-$i',
        from,
        (kind < 3 && from != null) || kind == 9 ? null : spot(n * 10 + i),
        order: random.nextInt(4),
        // A shape this version can't read: there, and not drawn.
        unreadable: kind == 9 ? 'Circle' : null,
      ),
    );
  }
  return rows..shuffle(random);
}

void main() {
  group('QA S05-2 (round 4): the readers against the rows read literally', () {
    test('QA S05-2 AC1 to AC5: over 400 seeded histories with ties, "not '
        'there" rows and shapes that can\'t be read, onDate equals the '
        'literal rule on every day from 2019 to 2026, today equals the last '
        'row, inYear is where it stood on its last day in the year (O49), '
        'and shownIn gives the same', () {
      final random = Random(20261206);
      var checkedDays = 0;
      for (var n = 0; n < 400; n++) {
        final rows = _randomRows(random, n);
        final h = PlaceHistory(rows);
        for (
          var date = day(2019);
          !date.isAfter(day(2026, 12, 31));
          date = addDays(date, 1)
        ) {
          final place = h.onDate(date);
          final expected = _oracleOn(rows, date);
          expect(place?.id, expected?.id, reason: '$date: $rows');
          if (place != null) {
            expect(
              place.firstDay == null || !place.firstDay!.isAfter(date),
              isTrue,
            );
            expect(
              place.lastDay == null || !place.lastDay!.isBefore(date),
              isTrue,
            );
            expect(place.holdsOn(date), isTrue);
            expect(place.isNotThere, isFalse);
            expect(h.shownIn(MapShown.on(date))?.id, place.id);
          }
          checkedDays++;
        }
        expect(h.today?.id, _oracleToday(rows)?.id, reason: '$rows');
        expect(h.shownIn(MapShown.today)?.id, h.today?.id);
        for (var year = 2018; year <= 2027; year++) {
          final inYear = h.inYear(year);
          expect(inYear?.id, _oracleYear(rows, year)?.id, reason: '$year');
          expect(h.shownIn(MapShown.year(year))?.id, inYear?.id);
        }
        // The rows that count and the rows replaced are all the rows.
        expect(
          {...h.rows.map((r) => r.id), ...h.replaced.map((r) => r.id)},
          {
            for (final r in rows)
              if (!r.saysNothing) r.id,
          },
        );
      }
      expect(checkedDays, greaterThan(1000000));
    });

    test('QA S05-2 AC5: each place shown says whether it is the first, what '
        'comes after it and whether that is "not there", as the rows say', () {
      final random = Random(5);
      for (var n = 0; n < 300; n++) {
        final rows = _randomRows(random, n);
        final h = PlaceHistory(rows);
        final winners = _oracleWinners(rows);
        expect([for (final r in h.rows) r.id], [for (final r in winners) r.id]);
        for (final place in h.places) {
          final i = place.index;
          expect(place.isFirst, !winners.take(i).any((r) => r.hasShape));
          expect(place.hasNext, i + 1 < winners.length);
          expect(
            place.followedByNotThere,
            i + 1 < winners.length && winners[i + 1].isNotThere,
          );
          expect(
            place.followedOnlyByNotThere,
            i + 2 == winners.length && winners[i + 1].isNotThere,
          );
          expect(
            place.removedOn,
            place.followedByNotThere ? winners[i + 1].effectiveFrom : null,
          );
          expect(place.isDrawn, place.placement.geometry != null);
        }
      }
    });
  });

  group('QA S05-2 (round 4): year ends, Dec to Feb, leap days', () {
    test('QA S05-2 AC2, AC4: a place from Dec 15, 2024 moved on Feb 10, '
        '2025: Dec to Feb reads across the year end', () {
      final h = history([
        place('a', null, spot(1)),
        place('dec', day(2024, 12, 15), spot(2)),
        place('feb', day(2025, 2, 10), spot(3)),
      ]);
      expect(h.onDate(day(2024, 12, 14))!.id, 'a');
      expect(h.onDate(day(2024, 12, 31))!.id, 'dec');
      expect(h.onDate(day(2025))!.id, 'dec');
      expect(h.onDate(day(2025, 2, 9))!.id, 'dec');
      expect(h.onDate(day(2025, 2, 10))!.id, 'feb');
      expect(h.inYear(2024)!.id, 'dec');
      expect(h.inYear(2025)!.id, 'feb');
      final dec = h.placeWithId('dec')!;
      expect(dec.firstDay, day(2024, 12, 15));
      expect(dec.lastDay, day(2025, 2, 9));
    });

    test('QA S05-2 AC1, AC2: a move on Feb 29, 2024 and one on Mar 1, 2025: '
        'the place before ends on Feb 28, 2024 and Feb 28, 2025; a move on '
        'Mar 1, 2024 ends the place before on Feb 29', () {
      final h = history([
        place('a', null, spot(1)),
        place('leap', day(2024, 2, 29), spot(2)),
        place('march', day(2025, 3, 1), spot(3)),
      ]);
      expect(h.placeWithId('a')!.lastDay, day(2024, 2, 28));
      expect(h.placeWithId('leap')!.lastDay, day(2025, 2, 28));
      expect(h.onDate(day(2024, 2, 28))!.id, 'a');
      expect(h.onDate(day(2024, 2, 29))!.id, 'leap');
      expect(h.onDate(day(2025, 2, 28))!.id, 'leap');
      expect(h.onDate(day(2025, 3, 1))!.id, 'march');
      final mar = history([
        place('a', null, spot(1)),
        place('mar', day(2024, 3, 1), spot(2)),
      ]);
      expect(mar.placeWithId('a')!.lastDay, day(2024, 2, 29));
      expect(mar.onDate(day(2024, 2, 29))!.id, 'a');
    });

    test('QA S05-2 AC4: moved on Jan 1, 2024: 2023 shows the old place, '
        'which ends on Dec 31, 2023, and 2024 the new one', () {
      final h = history([
        place('old', null, spot(1)),
        place('new', day(2024), spot(2)),
      ]);
      expect(h.inYear(2023)!.id, 'old');
      expect(h.inYear(2023)!.lastDay, day(2023, 12, 31));
      expect(h.inYear(2023)!.hasNext, isTrue);
      expect(h.inYear(2024)!.id, 'new');
      expect(h.onDate(day(2023, 12, 31))!.id, 'old');
      expect(h.onDate(day(2024))!.id, 'new');
    });

    test('QA S05-2 AC4: moved on Dec 31, 2023: 2023 shows the new place '
        '(where it last stood that year), held for one day of it', () {
      final h = history([
        place('old', null, spot(1)),
        place('new', day(2023, 12, 31), spot(2)),
      ]);
      expect(h.inYear(2023)!.id, 'new');
      expect(h.inYear(2022)!.id, 'old');
      expect(h.inYear(2024)!.id, 'new');
      expect(h.placeWithId('old')!.lastDay, day(2023, 12, 30));
    });

    test('QA S05-2 AC4: taken down on Dec 31, 2023: on the 2023 map, '
        '"Removed Dec 31"; not on 2024; taken down on Jan 1, 2024: on 2023 '
        'with that date, not on 2024', () {
      for (final down in [day(2023, 12, 31), day(2024)]) {
        final h = history([place('a', null, spot(1)), gone('down', down)]);
        expect(h.inYear(2023)!.id, 'a', reason: '$down');
        expect(h.inYear(2023)!.removedOn, down);
        expect(h.inYear(2024), isNull);
        expect(h.today, isNull);
      }
      final jan1 = history([
        place('a', null, spot(1)),
        gone('down', day(2023)),
      ]);
      expect(jan1.inYear(2023), isNull);
      expect(jan1.inYear(2022)!.removedOn, day(2023));
    });

    test('QA S05-2 AC4: put in on Dec 31, 2023: on 2023 and later; taken '
        'down and put back in one year: the year shows the place put back', () {
      final h = history([place('a', day(2023, 12, 31), spot(1))]);
      expect(h.inYear(2022), isNull);
      expect(h.inYear(2023)!.id, 'a');
      expect(h.onDate(day(2023, 12, 30)), isNull);
      final back = history([
        place('a', null, spot(1)),
        gone('down', day(2023, 3, 1)),
        place('back', day(2023, 9, 1), spot(1)),
      ]);
      expect(back.inYear(2023)!.id, 'back');
      expect(back.onDate(day(2023, 5, 1)), isNull);
      expect(back.inYear(2023)!.isFirst, isFalse);
    });

    test('QA S05-2 AC4: a year after every row and one long before reads '
        'as the rows say: after, today\'s; before the first date, none', () {
      final h = history([
        place('a', day(2021, 6, 1), spot(1)),
        place('b', day(2023, 6, 1), spot(2)),
      ]);
      expect(h.inYear(9999)!.id, 'b');
      expect(h.inYear(2020), isNull);
      expect(h.inYear(1), isNull);
      expect(h.onDate(DateTime.utc(1)), isNull);
    });
  });

  group('QA S05-2 (round 4): stored dates that aren\'t real dates', () {
    test('QA S05-2 AC1: "2026-02-30" holds from Feb 28, 2026 and is marked '
        'unreadable; "2026-13-01" from Dec 31, 2026; "2024-02-30" from Feb '
        '29, 2024; "2026-00-10" from Dec 31, 2025', () {
      for (final (text, from) in [
        ('2026-02-30', day(2026, 2, 28)),
        ('2026-13-01', day(2026, 12, 31)),
        ('2024-02-30', day(2024, 2, 29)),
        ('2026-00-10', day(2025, 12, 31)),
        ('2026-04-31', day(2026, 4, 30)),
        ('2026-03-00', day(2026, 2, 28)),
        ('9999-99-99', day(9999, 12, 31)),
      ]) {
        final h = history([
          place('a', null, spot(1)),
          place('odd', null, spot(2), badDate: text),
        ]);
        final odd = h.placeWithId('odd')!;
        expect(odd.firstDay, from, reason: text);
        expect(odd.dateUnreadable, isTrue);
        expect(odd.holdsNoDay, isFalse);
        expect(h.placeWithId('a')!.lastDay, addDays(from, -1), reason: text);
        expect(placementDay(odd.placement), from);
        expect(dateKey(odd.placement), text);
      }
    });

    test('QA S05-2 AC1: a real Feb 28, 2026 and "2026-02-30" both hold from '
        'Feb 28: the real one sorts first, holds no day, and the year\'s map '
        'and every date skip it; nothing throws', () {
      final h = history([
        place('a', null, spot(1)),
        place('real', day(2026, 2, 28), spot(2)),
        place('odd', null, spot(3), badDate: '2026-02-30'),
      ]);
      expect([for (final r in h.rows) r.id], ['a', 'real', 'odd']);
      final real = h.placeWithId('real')!;
      expect(real.holdsNoDay, isTrue);
      expect(real.holdsOn(day(2026, 2, 28)), isFalse);
      expect(h.inYear(2026)!.id, 'odd');
      expect(h.onDate(day(2026, 2, 27))!.id, 'a');
      expect(h.onDate(day(2026, 2, 28))!.id, 'odd');
      expect(h.today!.id, 'odd');
      // Only the "a" place and "odd" are ever shown.
      for (var date = day(2026); date.year == 2026; date = addDays(date, 1)) {
        expect(h.onDate(date)!.id, isNot('real'));
      }
    });

    test('QA S05-2 AC1, AC3: "9999-99-99" sorts last, as SQL sorts it: it is '
        'today\'s place (the derived copy) while every real date until '
        'Dec 30, 9999 reads the row before it', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2024, 5, 1), spot(2)),
        place('far', null, spot(3), badDate: '9999-99-99'),
      ]);
      expect(h.today!.id, 'far');
      expect(h.onDate(day(2026, 12, 6))!.id, 'b');
      expect(h.inYear(2026)!.id, 'b');
      expect(h.placeWithId('b')!.lastDay, day(9999, 12, 30));
    });

    test('QA S05-2 AC1: of a real date and an unreadable one with the same '
        'text order, only the stored text decides: "2026-02-29" (not a real '
        'date) sorts after a real "2026-02-28" and before "2026-03-01"', () {
      final h = history([
        place('mar', day(2026, 3, 1), spot(3)),
        place('odd', null, spot(2), badDate: '2026-02-29'),
        place('feb', day(2026, 2, 27), spot(1)),
      ]);
      expect([for (final r in h.rows) r.id], ['feb', 'odd', 'mar']);
      expect(h.placeWithId('odd')!.lastDay, day(2026, 2, 28));
      expect(h.onDate(day(2026, 2, 28))!.id, 'odd');
      expect(h.onDate(day(2026, 3, 1))!.id, 'mar');
    });

    test('QA S05-2 AC1: two rows with one unreadable text: the later created '
        'counts, the other is replaced, as with a real date', () {
      final h = history([
        place('a', null, spot(1)),
        place('first', null, spot(2), badDate: '2026-02-30', order: 1),
        place('second', null, spot(3), badDate: '2026-02-30', order: 2),
      ]);
      expect([for (final r in h.rows) r.id], ['a', 'second']);
      expect([for (final r in h.replaced) r.id], ['first']);
    });

    test('QA S05-2 AC1: no stored text makes a reader throw: 300 seeded '
        'histories mixing real dates with odd text (non-date text, blank, '
        'unicode, month and day 00 and 99, year 0000) read on every '
        'reader', () {
      const odd = [
        '2026-02-30',
        '2026-13-01',
        '9999-99-99',
        '0000-00-00',
        '0000-01-01',
        '2025-00-00',
        '2025-12-99',
        'not a date',
        '',
        ' ',
        '2026-2-3',
        '2026/02/03',
        '２０２６-０１-０１',
        '2026-02-03T00:00:00Z',
        'z',
      ];
      final random = Random(77);
      for (var n = 0; n < 300; n++) {
        final rows = [
          for (var i = 0; i < 1 + random.nextInt(6); i++)
            place(
              'r$n-$i',
              random.nextBool() ? _randomDate(random) : null,
              random.nextInt(4) == 0 ? null : spot(i),
              badDate: random.nextBool()
                  ? odd[random.nextInt(odd.length)]
                  : null,
              order: random.nextInt(3),
            ),
        ];
        final h = PlaceHistory(rows);
        h.today;
        for (final place in h.places) {
          place.firstDay;
          place.lastDay;
          place.holdsNoDay;
          place.removedOn;
          place.isFirst;
        }
        for (var year = 2018; year <= 2027; year++) {
          final shown = h.inYear(year);
          expect(shown?.holdsNoDay ?? false, isFalse);
        }
        for (final date in _edgeDays) {
          final shown = h.onDate(date);
          expect(shown?.holdsNoDay ?? false, isFalse);
        }
      }
    });
  });

  group('QA S05-2 (round 4): the empty list (observation 16)', () {
    final info = MapFeatureInfo(
      id: 'feeder-4',
      type: MapFeatureType.feeder,
      name: 'Feeder 4',
      geometry: spot(4),
    );
    final fallback = info.placements.single;

    test('QA S05-2 AC1: a feature handed out with no placement, given its '
        'default, is there today, on every date and in every year, at its '
        'geometry, as the first place with nothing after it', () {
      final h = PlaceHistory(const [], whenEmpty: fallback);
      expect(fallback.id, firstPlacementId('feeder-4'));
      expect(h.today!.shape, spot(4));
      expect(h.today!.id, firstPlacementId('feeder-4'));
      expect(h.today!.isFirst, isTrue);
      expect(h.today!.hasNext, isFalse);
      expect(h.onDate(day(1990, 2, 1))!.shape, spot(4));
      expect(h.inYear(2001)!.shape, spot(4));
      expect(h.replaced, isEmpty);
    });

    test('QA S05-2 AC1: only rows that say nothing count as none: the '
        'default stands in; one row that says something wins over it', () {
      final nothing = Placement(id: 'nothing', createdAt: written(1));
      final h = PlaceHistory([nothing], whenEmpty: fallback);
      expect(h.rows.single.id, fallback.id);
      final gone = PlaceHistory([
        Placement(id: 'down', effectiveFrom: day(2024), createdAt: written(1)),
      ], whenEmpty: fallback);
      // A lone dated "not there" row is history, not an empty list: the
      // default doesn't stand in, and the feature is never on a map.
      expect(gone.rows.single.id, 'down');
      expect(gone.today, isNull);
      expect(gone.inYear(2023), isNull);
    });

    test('QA S05-2 AC7: the boundary gives no default: no row is no boundary '
        'today, on any date and in any year; a default that says nothing is '
        'ignored', () {
      final h = PlaceHistory(const []);
      expect(h.isEmpty, isTrue);
      expect(h.today, isNull);
      expect(h.onDate(day(2024)), isNull);
      expect(h.inYear(2024), isNull);
      expect(
        PlaceHistory(const [], whenEmpty: const Placement(id: 'x')).isEmpty,
        isTrue,
      );
    });

    test('QA S05-2 AC6: a feature whose stored shape can\'t be read, given '
        'its default, is listed (there) and not drawn', () {
      final unreadable = MapFeatureInfo(
        id: 'odd',
        type: MapFeatureType.feeder,
        name: 'Odd',
        geometry: null,
        unreadableReason: 'Shape can\'t be shown in this version',
      );
      final h = PlaceHistory(const [], whenEmpty: unreadable.placements.single);
      expect(h.today, isNotNull);
      expect(h.today!.isDrawn, isFalse);
      expect(
        placesShown(
          [unreadable],
          historyOf: (_) => h,
          view: MapShown.year(2020),
        ),
        hasLength(1),
      );
    });
  });

  group('QA S05-2 (round 4): placesShown', () {
    test('QA S05-2 AC5: a list resolves per view, keeping the order given '
        'and leaving out what isn\'t there; the same list on a date, a year '
        'and today gives each view\'s own places', () {
      final histories = {
        'moved': history([
          place('m1', null, spot(1)),
          place('m2', day(2024, 6, 1), spot(2)),
        ]),
        'gone': history([place('g1', null, spot(3)), gone('g2', day(2025))]),
        'late': history([place('l1', day(2025, 6, 1), spot(4))]),
      };
      List<String> ids(MapShown view) => [
        for (final shown in placesShown(
          ['late', 'moved', 'gone'],
          historyOf: (key) => histories[key]!,
          view: view,
        ))
          '${shown.item}:${shown.place.id}',
      ];
      expect(ids(MapShown.today), ['late:l1', 'moved:m2']);
      expect(ids(MapShown.year(2024)), ['moved:m2', 'gone:g1']);
      expect(ids(MapShown.year(2025)), ['late:l1', 'moved:m2']);
      expect(ids(MapShown.on(day(2024, 5, 31))), ['moved:m1', 'gone:g1']);
      expect(ids(MapShown.on(day(2025, 6, 1))), ['late:l1', 'moved:m2']);
    });
  });
}
