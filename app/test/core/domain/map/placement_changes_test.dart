// S05-13: what a change may do. Which answers are offered for the place a
// view shows, their dates and limits, the plain case, the dates each
// changes, and (AC5) a seeded property test over generated histories that
// each change alters exactly the days it names (map history design 6.3,
// "What a change may do"; D40). S05-5 AC10 and S05-8 AC11 (2026-12-07):
// "No longer there" on the day the place shown began gives its reason.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_checks.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

final today = day(2026, 12, 5);

PlaceQuestion ask(
  PlaceHistory h,
  MapShown view, {
  DateTime? on,
  DateTime? addedOn,
}) => PlaceQuestion(
  shown: h.shownIn(view)!,
  view: view,
  today: on ?? today,
  addedOn: addedOn,
);

Offered offered(DateTime initial, DateTime? first, DateTime last) =>
    Offered(defaultDate: initial, limits: DateLimits(first, last));

NotOffered because(WhyNotOfferedKind kind, DateTime date, {int? year}) =>
    NotOffered(WhyNotOffered(kind, date, year: year));

const y2023 = MapShown.year(2023);

void main() {
  group('S05-25 AC2: "Fix position" is for a place with a shape this '
      'version can read', () {
    final views = [
      MapShown.today,
      y2023,
      const MapShown.year(2026),
      MapShown.on(day(2023, 5, 1)),
    ];

    test('S05-25 AC2 (S05-13 AC1): a place with a readable shape is offered '
        '"Fix position" in every view, with no date', () {
      final h = history([
        place('first', day(2022, 6, 14), spot(1)),
        place('moved', day(2024, 3, 3), spot(2)),
      ]);
      for (final view in views) {
        final q = ask(h, view);
        expect(q.shown.isDrawn, isTrue, reason: '$view');
        expect(offerFix(q), const Offered(), reason: '$view');
        expect(offerFor(PlaceAnswer.fix, q), const Offered(), reason: '$view');
      }
    });

    test('S05-25 AC2 (D16, D40): a "not there" row, or a shape this version '
        'can\'t read, isn\'t offered "Fix position", in any view, with no '
        'line', () {
      final h = history([
        place('a', null, spot(1)),
        place('odd', day(2022), null, unreadable: 'not a shape'),
        gone('down', day(2024)),
      ]);
      for (final id in ['odd', 'down']) {
        final row = h.placeWithId(id)!;
        expect(row.isDrawn, isFalse, reason: id);
        for (final view in views) {
          final q = PlaceQuestion(shown: row, view: view, today: today);
          expect(offerFix(q), const NotOffered(), reason: '$id, $view');
          expect(
            offerFor(PlaceAnswer.fix, q),
            const NotOffered(),
            reason: '$id, $view',
          );
        }
      }
      // The place with a shape before them still is.
      final a = PlaceQuestion(
        shown: h.placeWithId('a')!,
        view: y2023,
        today: today,
      );
      expect(offerFix(a), const Offered());
    });
  });

  test('S05-25 AC4: yearAddOn is the rows\' "Add to the year\'s map?", '
      'whatever year today is; offerYearAdd offers it on a past year '
      'only', () {
    final none = history([]);
    final later = history([boundaryRow('b1', day(2024, 3, 3), outline(1))]);
    final removed = history([
      boundaryRow('b1', null, outline(1)),
      boundaryRow('b2', day(2022), null),
    ]);
    for (final (h, year, add) in [
      (none, 2023, const YearAdd(null)),
      (none, 2026, const YearAdd(null)),
      (later, 2023, const YearAdd(null)),
      (later, 2026, null),
      (removed, 2023, YearAdd(day(2023))),
      (removed, 2026, YearAdd(day(2026))),
    ]) {
      expect(yearAddOn(h, year), add, reason: '$year, ${h.rows}');
      expect(
        offerYearAdd(h, MapShown.year(year), today),
        year < today.year ? add : null,
        reason: '$year, ${h.rows}',
      );
    }
  });

  group('S05-13 AC1: a place that runs past the year shown and moved '
      'later', () {
    // Feeder 4: from Jun 14, 2022; moved Mar 3, 2024; until today.
    final h = history([
      place('first', day(2022, 6, 14), spot(1)),
      place('moved', day(2024, 3, 3), spot(2)),
    ]);
    final q = ask(h, y2023);

    test('S05-13 AC1: on 2023, the place shown is the first, which runs '
        'past Dec 31', () {
      expect(q.shown.id, 'first');
      expect(q.shown.lastDay, day(2024, 3, 2));
    });

    test('S05-13 AC1: "Fix position" is always offered, with no date', () {
      expect(offerFix(q), const Offered());
    });

    test('S05-13 AC1 (Q201): "It moved later" is offered from Jan 1, 2024 '
        'to the place\'s last day, Jan 1, 2024 by default', () {
      expect(
        offerMovedLater(q),
        offered(day(2024), day(2024), day(2024, 3, 2)),
      );
    });

    test('S05-13 AC1 (Q202): "It wasn\'t there yet" is offered for the '
        'first place, with the same limits', () {
      expect(
        offerNotThereYet(q),
        offered(day(2024), day(2024), day(2024, 3, 2)),
      );
    });

    test('S05-13 AC1: "No longer there" isn\'t offered: it moved after the '
        'place shown', () {
      expect(
        offerNoLongerThere(q),
        because(
          WhyNotOfferedKind.movedSoStillThereAfter,
          day(2024, 3, 3),
          year: 2023,
        ),
      );
    });

    test('S05-13 AC1: "It moved" is only for today\'s view, and "It\'s '
        'back" only after "not there"', () {
      expect(offerMoved(q), const NotOffered());
      expect(offerBack(q), const NotOffered());
    });

    test('S05-13 AC1: on 2024, the later place runs until today: "It moved '
        'later" up to today; it isn\'t the first, so no "It wasn\'t there '
        'yet"; "No longer there" from the day after it began', () {
      final q2024 = ask(h, const MapShown.year(2024));
      expect(q2024.shown.id, 'moved');
      expect(offerMovedLater(q2024), offered(day(2025), day(2025), today));
      expect(
        offerNotThereYet(q2024),
        because(WhyNotOfferedKind.somewhereElseBefore, day(2024, 3, 3)),
      );
      expect(
        offerNoLongerThere(q2024),
        offered(day(2024, 3, 4), day(2024, 3, 4), today),
      );
    });

    test('S05-13 AC1: today\'s view: "It moved" and "No longer there" after '
        'the place\'s own date, up to today, today by default; no past-year '
        'answers', () {
      final qToday = ask(h, MapShown.today);
      expect(offerMoved(qToday), offered(today, day(2024, 3, 4), today));
      expect(
        offerNoLongerThere(qToday),
        offered(today, day(2024, 3, 4), today),
      );
      expect(offerMovedLater(qToday), const NotOffered());
      expect(offerNotThereYet(qToday), const NotOffered());
      expect(offerBack(qToday), const NotOffered());
    });

    test('S05-13 AC1: the current year counts as today\'s view', () {
      final qYear = ask(h, const MapShown.year(2026));
      expect(offerMoved(qYear), offered(today, day(2024, 3, 4), today));
      expect(offerMovedLater(qYear), const NotOffered());
    });

    test('S05-13 AC1: on a date only "Fix position", and "No longer there" '
        'when nothing comes after', () {
      final early = ask(h, MapShown.on(day(2023, 2, 3)));
      expect(offerFix(early), const Offered());
      expect(offerMoved(early), const NotOffered());
      expect(offerMovedLater(early), const NotOffered());
      expect(offerNotThereYet(early), const NotOffered());
      expect(offerNoLongerThere(early), const NotOffered());
      final late = ask(h, MapShown.on(day(2025, 2, 3)));
      expect(offerNoLongerThere(late), offered(today, day(2024, 3, 4), today));
    });

    test('S05-13 AC1: offerFor gives each answer\'s own function', () {
      for (final answer in PlaceAnswer.values) {
        final expected = switch (answer) {
          PlaceAnswer.moved => offerMoved(q),
          PlaceAnswer.fix => offerFix(q),
          PlaceAnswer.movedLater => offerMovedLater(q),
          PlaceAnswer.notThereYet => offerNotThereYet(q),
          PlaceAnswer.noLongerThere => offerNoLongerThere(q),
          PlaceAnswer.back => offerBack(q),
        };
        expect(offerFor(answer, q), expected, reason: answer.name);
      }
    });
  });

  group('S05-13 AC1: a place that ends inside the year and is followed by '
      '"not there"', () {
    // From the beginning, taken down Jun 2, 2023.
    final h = history([
      place('a', null, spot(1)),
      gone('down', day(2023, 6, 2)),
    ]);
    final q = ask(h, y2023);

    test('S05-13 AC1: "It moved later" isn\'t offered: it was removed that '
        'year', () {
      expect(
        offerMovedLater(q),
        because(WhyNotOfferedKind.removedSoDidNotMoveAfter, day(2023, 6, 2)),
      );
    });

    test('S05-13 AC1: "It wasn\'t there yet" isn\'t offered: the first '
        'place was removed in the year shown', () {
      expect(
        offerNotThereYet(q),
        because(WhyNotOfferedKind.removedSoPutInBefore, day(2023, 6, 2)),
      );
    });

    test('S05-13 AC1: "No longer there" isn\'t offered: it is already '
        'marked removed', () {
      expect(
        offerNoLongerThere(q),
        because(WhyNotOfferedKind.alreadyRemoved, day(2023, 6, 2)),
      );
    });

    test('S05-13 AC1: "It\'s back" is offered, after the "not there" date, '
        'up to today, today by default', () {
      expect(offerBack(q), offered(today, day(2023, 6, 3), today));
    });

    test('S05-13 AC1: on 2022 the same place runs past the year, so "It '
        'moved later" and "It wasn\'t there yet" are offered up to its last '
        'day; "It\'s back" in any view', () {
      final q2022 = ask(h, const MapShown.year(2022));
      expect(
        offerMovedLater(q2022),
        offered(day(2023), day(2023), day(2023, 6, 1)),
      );
      expect(
        offerNotThereYet(q2022),
        offered(day(2023), day(2023), day(2023, 6, 1)),
      );
      expect(offerBack(q2022), offered(today, day(2023, 6, 3), today));
      final qDate = ask(h, MapShown.on(day(2021, 5, 5)));
      expect(offerBack(qDate), offered(today, day(2023, 6, 3), today));
    });

    test('S05-13 AC1: put back after "not there", the place isn\'t followed '
        'by "not there" alone: no "It\'s back"', () {
      final back = history([
        place('a', null, spot(1)),
        gone('down', day(2023, 6, 2)),
        place('back', day(2024), spot(1)),
      ]);
      expect(offerBack(ask(back, y2023)), const NotOffered());
      expect(
        offerNoLongerThere(ask(back, y2023)),
        because(WhyNotOfferedKind.alreadyRemoved, day(2023, 6, 2)),
      );
    });

    test('S05-13 AC1: taken down today, "It\'s back" has no day left and '
        'isn\'t offered', () {
      final downToday = history([place('a', null, spot(1)), gone('d', today)]);
      expect(
        offerBack(ask(downToday, const MapShown.year(2025))),
        const NotOffered(),
      );
    });
  });

  // Added on 2026-12-06 by S05-10 AC12 (QA observation 24): S05-13's
  // reading 3 gave no reason here.
  group('S05-10 AC12: a place shown that ends on Dec 31 because the feature '
      'moved on Jan 1 after the year', () {
    WhyNotOffered lastYear(int year) => WhyNotOffered(
      WhyNotOfferedKind.lastYearBeforeMove,
      day(year + 1),
      year: year,
    );

    test('S05-10 AC12: the first place: "It moved later", "It wasn\'t there '
        'yet" and "No longer there" each give the reason of their own; "Fix '
        'position" is offered', () {
      final h = history([
        place('a', null, spot(1)),
        place('moved', day(2024), spot(2)),
      ]);
      final q = ask(h, y2023);
      expect(q.shown.id, 'a');
      expect(offerMovedLater(q), NotOffered(lastYear(2023)));
      expect(offerNotThereYet(q), NotOffered(lastYear(2023)));
      expect(offerNoLongerThere(q), NotOffered(lastYear(2023)));
      expect(offerFix(q), const Offered());
    });

    test('S05-10 AC12: a later place from Jun 14, 2022: "It wasn\'t there '
        'yet" keeps its own reason (somewhere else before), the other two '
        'give the new one', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        place('c', day(2024), spot(3)),
      ]);
      final q = ask(h, y2023);
      expect(q.shown.id, 'b');
      expect(offerMovedLater(q), NotOffered(lastYear(2023)));
      expect(
        offerNotThereYet(q),
        because(WhyNotOfferedKind.somewhereElseBefore, day(2022, 6, 14)),
      );
      expect(offerNoLongerThere(q), NotOffered(lastYear(2023)));
    });

    test('S05-10 AC12: a line or an area alike (the boundary too: the same '
        'functions)', () {
      final h = history([
        place('a', day(2020, 3, 3), outline(1)),
        place('b', day(2022), outline(2)),
      ]);
      final q = ask(h, const MapShown.year(2021));
      expect(offerMovedLater(q), NotOffered(lastYear(2021)));
      expect(offerNotThereYet(q), NotOffered(lastYear(2021)));
      expect(offerNoLongerThere(q), NotOffered(lastYear(2021)));
    });

    test('S05-10 AC12: removed on Jan 1 after the year keeps the removal\'s '
        'lines; a move inside the next year runs past the year and is '
        'offered as before', () {
      final removed = history([
        place('a', null, spot(1)),
        gone('down', day(2024)),
      ]);
      final q = ask(removed, y2023);
      expect(
        offerMovedLater(q),
        because(WhyNotOfferedKind.removedSoDidNotMoveAfter, day(2024)),
      );
      expect(
        offerNotThereYet(q),
        because(WhyNotOfferedKind.removedSoPutInBefore, day(2024)),
      );
      expect(
        offerNoLongerThere(q),
        because(WhyNotOfferedKind.alreadyRemoved, day(2024)),
      );
      final movedLater = history([
        place('a', null, spot(1)),
        place('moved', day(2024, 1, 2), spot(2)),
      ]);
      final q2 = ask(movedLater, y2023);
      expect(offerMovedLater(q2), offered(day(2024), day(2024), day(2024)));
      expect(
        offerNoLongerThere(q2),
        because(
          WhyNotOfferedKind.movedSoStillThereAfter,
          day(2024, 1, 2),
          year: 2023,
        ),
      );
    });

    test('S05-10 AC12: on a date, the same place gives no reason: the line '
        'names a year shown (S05-13\'s reading 7)', () {
      final h = history([
        place('a', null, spot(1)),
        place('moved', day(2024), spot(2)),
      ]);
      final q = ask(h, MapShown.on(day(2023, 12, 31)));
      expect(q.shown.id, 'a');
      expect(offerMovedLater(q), const NotOffered());
      expect(offerNotThereYet(q), const NotOffered());
      expect(offerNoLongerThere(q), const NotOffered());
    });
  });

  group('S05-13 AC1: the only place, from the beginning', () {
    final h = history([place('only', null, spot(1))]);

    test('S05-13 AC1: on a past year: "It moved later" and "It wasn\'t there '
        'yet" from Jan 1 of the next year to today; "No longer there" from '
        'Jan 1 of the year, its default', () {
      final q = ask(h, y2023);
      expect(offerMovedLater(q), offered(day(2024), day(2024), today));
      expect(offerNotThereYet(q), offered(day(2024), day(2024), today));
      expect(offerNoLongerThere(q), offered(day(2023), day(2023), today));
    });

    test('S05-13 AC1: on today\'s view: any day up to today, today by '
        'default', () {
      final q = ask(h, MapShown.today);
      expect(offerMoved(q), offered(today, null, today));
      expect(offerNoLongerThere(q), offered(today, null, today));
    });

    test('S05-13 AC1: on a past year, "No longer there" starts at the day '
        'after the place began when that is later than Jan 1', () {
      final late = history([place('a', day(2023, 9, 9), spot(1))]);
      expect(
        offerNoLongerThere(ask(late, y2023)),
        offered(day(2023, 9, 10), day(2023, 9, 10), today),
      );
    });
  });

  group('S05-13 AC1 (Q203): a past year\'s "Add"', () {
    test('S05-13 AC1: "On the property since" Jan 1 of the year by default, '
        'any day up to today or blank; "Taken down on" after it, up to '
        'today, Jan 1 of the next year by default', () {
      final add = offerPastYearAdd(y2023, today)!;
      expect(add.year, 2023);
      expect(add.sinceDefault, day(2023));
      expect(add.sinceLimits, DateLimits(null, today));
      expect(add.takenDownDefault, day(2024));
      expect(
        add.takenDownLimits(day(2023)),
        DateLimits(day(2023, 1, 2), today),
      );
      expect(add.takenDownLimits(null), DateLimits(null, today));
    });

    test('S05-13 AC1: offered on a past year only', () {
      expect(offerPastYearAdd(MapShown.today, today), isNull);
      expect(offerPastYearAdd(const MapShown.year(2026), today), isNull);
      expect(offerPastYearAdd(MapShown.on(day(2023, 2, 3)), today), isNull);
      expect(offerPastYearAdd(const MapShown.year(2025), today), isNotNull);
    });
  });

  group('S05-13 AC2: the boundary\'s answers come from the same '
      'functions', () {
    final boundary = PlaceHistory([
      boundaryRow('b1', null, outline(1)),
      boundaryRow('b2', day(2024, 3, 3), outline(2)),
    ]);

    test('S05-13 AC2: today: "The property changed" or "Fix the outline"; '
        '"No boundary from"', () {
      final q = ask(boundary, MapShown.today);
      expect(offerMoved(q), offered(today, day(2024, 3, 4), today));
      expect(offerFix(q), const Offered());
      expect(offerNoLongerThere(q), offered(today, day(2024, 3, 4), today));
    });

    test('S05-13 AC2: a past year: "It changed later" and "No boundary '
        'yet", each with its dates', () {
      final q = ask(boundary, y2023);
      expect(q.shown.id, 'b1');
      expect(
        offerMovedLater(q),
        offered(day(2024), day(2024), day(2024, 3, 2)),
      );
      expect(
        offerNotThereYet(q),
        offered(day(2024), day(2024), day(2024, 3, 2)),
      );
      expect(
        changedDates(q, PlaceAnswer.notThereYet, date: day(2024)),
        ChangedDates(
          last: day(2023, 12, 31),
          maps: const MapYears(last: 2023, today: false),
        ),
      );
    });

    test('S05-13 AC2: "Add to the 2023 map?" with no boundary at all: every '
        'year, today\'s included', () {
      final none = PlaceHistory(const []);
      final add = offerYearAdd(none, y2023, today)!;
      expect(add, const YearAdd(null));
      expect(
        yearAddDates(none, add, today),
        const ChangedDates(maps: MapYears(today: true, last: 2026)),
      );
    });

    test('S05-13 AC2: an outline that begins later: up to the day before '
        'it', () {
      final later = PlaceHistory([boundaryRow('b', day(2024), outline(1))]);
      final add = offerYearAdd(later, y2023, today)!;
      expect(add, const YearAdd(null));
      expect(
        yearAddDates(later, add, today),
        ChangedDates(
          last: day(2023, 12, 31),
          maps: const MapYears(last: 2023, today: false),
        ),
      );
      final muchLater = PlaceHistory([
        boundaryRow('b', day(2025, 3, 1), outline(1)),
      ]);
      expect(
        yearAddDates(muchLater, offerYearAdd(muchLater, y2023, today)!, today),
        ChangedDates(
          last: day(2025, 2, 28),
          maps: const MapYears(last: 2024, today: false),
        ),
      );
    });

    test('S05-13 AC2: removed before the year: from Jan 1 of the year', () {
      final removed = PlaceHistory([
        boundaryRow('b', null, outline(1)),
        boundaryRow('none', day(2022, 5, 1), null),
      ]);
      final add = offerYearAdd(removed, y2023, today)!;
      expect(add, YearAdd(day(2023)));
      expect(
        yearAddDates(removed, add, today),
        ChangedDates(
          first: day(2023),
          maps: const MapYears(first: 2023, last: 2026, today: true),
        ),
      );
    });

    test('S05-13 AC2: not offered on a year with a boundary, or on today, '
        'a current year or a date', () {
      expect(offerYearAdd(boundary, y2023, today), isNull);
      final none = PlaceHistory(const []);
      expect(offerYearAdd(none, MapShown.today, today), isNull);
      expect(offerYearAdd(none, const MapShown.year(2026), today), isNull);
      expect(offerYearAdd(none, MapShown.on(day(2023)), today), isNull);
    });
  });

  group('S05-13 AC4: the plain case', () {
    test('S05-13 AC4: on today\'s view, a place that began today is fixed '
        'with nothing asked', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', today, spot(2)),
      ]);
      final q = ask(h, MapShown.today);
      expect(changeIsPlainFix(q), isTrue);
      expect(offerMoved(q), const NotOffered());
      expect(offerFix(q), const Offered());
    });

    test('S05-13 AC4: a feature added today (a local date) is fixed with '
        'nothing asked', () {
      final h = history([place('a', null, spot(1))]);
      final q = ask(h, MapShown.today, addedOn: DateTime(2026, 12, 5, 7, 30));
      expect(changeIsPlainFix(q), isTrue);
      expect(offerMoved(q), const NotOffered());
    });

    test('S05-13 AC4: a place that began yesterday, on a feature added '
        'earlier, asks', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2026, 12, 4), spot(2)),
      ]);
      final q = ask(h, MapShown.today, addedOn: day(2026, 1, 2));
      expect(changeIsPlainFix(q), isFalse);
      expect(offerMoved(q), offered(today, today, today));
    });

    test('S05-13 AC4: the current year chosen in "Filters" counts as today; '
        'a date or a past year never does', () {
      final h = history([place('a', today, spot(1))]);
      expect(changeIsPlainFix(ask(h, const MapShown.year(2026))), isTrue);
      expect(changeIsPlainFix(ask(h, MapShown.on(today))), isFalse);
      final old = history([place('a', null, spot(1))]);
      expect(changeIsPlainFix(ask(old, y2023, addedOn: today)), isFalse);
    });
  });

  group('S05-5 AC10, S05-8 AC11: "No longer there" on the day the place '
      'shown began', () {
    test('S05-5 AC10: on today\'s view and the current year, a place that '
        'began today (moved, put back, or added "On the property since" '
        'today) isn\'t offered "No longer there", with the reason that it '
        'began today', () {
      final moved = history([
        place('a', null, spot(1)),
        place('b', today, spot(2)),
      ]);
      final back = history([
        place('a', null, spot(1)),
        gone('down', day(2025, 6, 2)),
        place('back', today, spot(1)),
      ]);
      final since = history([place('a', today, spot(1))]);
      for (final h in [moved, back, since]) {
        for (final view in [MapShown.today, const MapShown.year(2026)]) {
          expect(
            offerNoLongerThere(ask(h, view)),
            because(WhyNotOfferedKind.beganToday, today),
            reason: '$view $h',
          );
          expect(
            offerFor(PlaceAnswer.noLongerThere, ask(h, view)),
            because(WhyNotOfferedKind.beganToday, today),
          );
        }
      }
    });

    test('S05-5 AC10: a feature added today with no date ("from the '
        'beginning") is offered "No longer there" up to today; a place that '
        'began yesterday is offered today only', () {
      final added = history([place('a', null, spot(1))]);
      expect(
        offerNoLongerThere(ask(added, MapShown.today, addedOn: today)),
        offered(today, null, today),
      );
      final yesterday = history([place('a', day(2026, 12, 4), spot(1))]);
      expect(
        offerNoLongerThere(ask(yesterday, MapShown.today)),
        offered(today, today, today),
      );
    });

    test('S05-14 AC4 (S05-5 AC10): on the map on today\'s date, a place '
        'that began today has the same reason; on an earlier date the place '
        'shown then is offered from the day after it began, up to today', () {
      final since = history([place('a', today, spot(1))]);
      expect(
        offerNoLongerThere(ask(since, MapShown.on(today))),
        because(WhyNotOfferedKind.beganToday, today),
      );
      final moved = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
      ]);
      expect(
        offerNoLongerThere(ask(moved, MapShown.on(day(2023, 5, 1)))),
        offered(today, day(2022, 6, 15), today),
      );
    });

    test('S05-5 AC10: the next day the same place is offered "No longer '
        'there" from that day', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', today, spot(2)),
      ]);
      final tomorrow = day(2026, 12, 6);
      expect(
        offerNoLongerThere(ask(h, MapShown.today, on: tomorrow)),
        offered(tomorrow, tomorrow, tomorrow),
      );
    });
  });

  group('S05-13 AC5: the dates a change alters, and the maps among them', () {
    final h = history([
      place('first', day(2022, 6, 14), spot(1)),
      place('moved', day(2024, 3, 3), spot(2)),
    ]);

    test('S05-13 AC5: "Fix position" on a place from Jun 14, 2022 to Mar 2, '
        '2024: those dates, and the maps of 2022 and 2023, not 2024', () {
      final dates = changedDates(ask(h, y2023), PlaceAnswer.fix);
      expect(
        dates,
        ChangedDates(
          first: day(2022, 6, 14),
          last: day(2024, 3, 2),
          maps: const MapYears(first: 2022, last: 2023, today: false),
        ),
      );
      expect(dates.includesToday, isFalse);
      expect(dates.maps.contains(2024), isFalse);
    });

    test('S05-13 AC5: "Fix position" on the place until today: today\'s map '
        'is among the dates', () {
      final dates = changedDates(ask(h, MapShown.today), PlaceAnswer.fix);
      expect(dates.first, day(2024, 3, 3));
      expect(dates.last, isNull);
      expect(dates.includesToday, isTrue);
      expect(dates.maps, const MapYears(first: 2024, last: 2026, today: true));
    });

    test('S05-13 AC5: "Fix position" on the only place: every year and '
        'today\'s', () {
      final only = history([place('only', null, spot(1))]);
      expect(
        changedDates(ask(only, y2023), PlaceAnswer.fix),
        const ChangedDates(maps: MapYears(last: 2026, today: true)),
      );
    });

    test('S05-13 AC5: the first of two places in one year: no year\'s map '
        'changes', () {
      final twice = history([
        place('spring', day(2023, 3, 1), spot(1)),
        place('summer', day(2023, 8, 1), spot(2)),
      ]);
      final q = ask(twice, MapShown.on(day(2023, 4, 4)));
      expect(q.shown.id, 'spring');
      expect(
        changedDates(q, PlaceAnswer.fix),
        ChangedDates(
          first: day(2023, 3, 1),
          last: day(2023, 7, 31),
          maps: const MapYears.none(today: false),
        ),
      );
    });

    test('S05-13 AC5: "It moved later" on Jan 1, 2024: the place\'s first '
        'day to Dec 31, 2023', () {
      expect(
        changedDates(ask(h, y2023), PlaceAnswer.movedLater, date: day(2024)),
        ChangedDates(
          first: day(2022, 6, 14),
          last: day(2023, 12, 31),
          maps: const MapYears(first: 2022, last: 2023, today: false),
        ),
      );
    });

    test('S05-13 AC5: "No longer there" on Jan 1 takes that year off; '
        'inside a year it keeps that year', () {
      final only = history([place('only', null, spot(1))]);
      final q = ask(only, y2023);
      expect(
        changedDates(q, PlaceAnswer.noLongerThere, date: day(2023)),
        ChangedDates(
          first: day(2023),
          maps: const MapYears(first: 2023, last: 2026, today: true),
        ),
      );
      expect(
        changedDates(q, PlaceAnswer.noLongerThere, date: day(2023, 6, 2)).maps,
        const MapYears(first: 2024, last: 2026, today: true),
      );
      expect(
        changedDates(q, PlaceAnswer.noLongerThere, date: day(2026, 6, 2)).maps,
        const MapYears.none(today: true),
      );
    });

    test('S05-13 AC5: "It moved" and "It\'s back" from a date until today', () {
      expect(
        changedDates(
          ask(h, MapShown.today),
          PlaceAnswer.moved,
          date: day(2026, 11, 20),
        ),
        ChangedDates(
          first: day(2026, 11, 20),
          maps: const MapYears(first: 2026, last: 2026, today: true),
        ),
      );
      final down = history([
        place('a', null, spot(1)),
        gone('d', day(2025, 6, 2)),
      ]);
      expect(
        changedDates(
          ask(down, const MapShown.year(2025)),
          PlaceAnswer.back,
          date: today,
        ),
        ChangedDates(
          first: today,
          maps: const MapYears(first: 2026, last: 2026, today: true),
        ),
      );
    });

    test('S05-13 AC5: a past year\'s "Add": its own dates', () {
      expect(
        addedDates(since: day(2023), takenDown: day(2024), today: today),
        ChangedDates(
          first: day(2023),
          last: day(2023, 12, 31),
          maps: const MapYears(first: 2023, last: 2023, today: false),
        ),
      );
      expect(
        addedDates(since: day(2023), takenDown: null, today: today),
        ChangedDates(
          first: day(2023),
          maps: const MapYears(first: 2023, last: 2026, today: true),
        ),
      );
    });

    test('S05-13 AC5: an answer with a date needs one', () {
      expect(
        () => changedDates(ask(h, y2023), PlaceAnswer.movedLater),
        throwsArgumentError,
      );
    });
  });

  group('S05-13 AC5: apply', () {
    final h = history([
      place('first', day(2022, 6, 14), spot(1), order: 1),
      place('moved', day(2024, 3, 3), spot(2), order: 2),
    ]);
    final now = written(99);

    List<String> rows(List<Placement> applied) => [
      for (final row in PlaceHistory(applied).rows)
        '${row.id} ${row.effectiveFrom?.toIso8601String().substring(0, 10)} '
            '${row.isNotThere ? '-' : (row.geometry as PointGeometry).point}',
    ];

    test('S05-13 AC5: "It moved later": a new row with the shape and the '
        'place\'s date; the place gets the date', () {
      final applied = applyAnswer(
        h.rows,
        answer: PlaceAnswer.movedLater,
        shown: ask(h, y2023).shown,
        date: day(2024),
        shape: spot(9),
        newId: 'new',
        now: now,
      );
      expect(rows(applied), [
        'new 2022-06-14 ${spot(9).point}',
        'first 2024-01-01 ${spot(1).point}',
        'moved 2024-03-03 ${spot(2).point}',
      ]);
    });

    test('S05-13 AC5: "It wasn\'t there yet" moves the first date; "No '
        'longer there" adds a "not there" row; "It\'s back" adds the last '
        'shape; "Fix position" changes the shape; "It moved" adds a row', () {
      final shown = ask(h, y2023).shown;
      expect(
        rows(
          applyAnswer(
            h.rows,
            answer: PlaceAnswer.notThereYet,
            shown: shown,
            date: day(2024),
            newId: 'new',
            now: now,
          ),
        ),
        [
          'first 2024-01-01 ${spot(1).point}',
          'moved 2024-03-03 ${spot(2).point}',
        ],
      );
      final todays = ask(h, MapShown.today).shown;
      final down = applyAnswer(
        h.rows,
        answer: PlaceAnswer.noLongerThere,
        shown: todays,
        date: day(2025),
        newId: 'down',
        now: now,
      );
      expect(rows(down).last, 'down 2025-01-01 -');
      final downHistory = PlaceHistory(down);
      final back = applyAnswer(
        down,
        answer: PlaceAnswer.back,
        shown: downHistory.inYear(2024)!,
        date: day(2026),
        newId: 'back',
        now: now,
      );
      expect(rows(back).last, 'back 2026-01-01 ${spot(2).point}');
      expect(
        rows(
          applyAnswer(
            h.rows,
            answer: PlaceAnswer.fix,
            shown: shown,
            shape: spot(7),
            newId: 'unused',
            now: now,
          ),
        ),
        [
          'first 2022-06-14 ${spot(7).point}',
          'moved 2024-03-03 ${spot(2).point}',
        ],
      );
      expect(
        rows(
          applyAnswer(
            h.rows,
            answer: PlaceAnswer.moved,
            shown: todays,
            date: day(2026, 11, 20),
            shape: spot(8),
            newId: 'new',
            now: now,
          ),
        ).last,
        'new 2026-11-20 ${spot(8).point}',
      );
    });

    test('S05-13 AC5 (QA observation 27, fixed in S05-9\'s batch): "It '
        'wasn\'t there yet" on a first place that replaced another row with '
        'its date: the replaced row takes the date with it, so the feature '
        'is off the year shown and the earlier years, as the box names', () {
      final rows = [
        place('older', day(2020, 5, 1), spot(1), order: 1),
        place('first', day(2020, 5, 1), spot(2), order: 2),
        place('moved', day(2025, 3, 1), spot(3), order: 3),
      ];
      final h = history(rows);
      final q = ask(h, y2023);
      expect(q.shown.id, 'first');
      final offer = offerNotThereYet(q) as Offered;
      final changed = changedDates(
        q,
        PlaceAnswer.notThereYet,
        date: offer.defaultDate,
      );
      final applied = applyAnswer(
        rows,
        answer: PlaceAnswer.notThereYet,
        shown: q.shown,
        date: offer.defaultDate,
        newId: 'new',
        now: now,
      );
      final after = PlaceHistory(applied);
      expect(after.inYear(2023), isNull);
      expect(after.onDate(day(2021)), isNull);
      expect(after.onDate(day(2024))!.id, 'first');
      expect([for (final r in after.replaced) r.id], ['older']);
      expect(
        {for (final r in applied) r.id: r.effectiveFrom},
        {'older': day(2024), 'first': day(2024), 'moved': day(2025, 3, 1)},
      );
      expect(changed.maps.contains(2023), isTrue);
      expect(changed.first, day(2020, 5, 1));
      expect(changed.last, day(2023, 12, 31));
    });

    test('S05-9 AC1 (QA observation 27): applyDate ("On the property since", '
        '"Change date") takes the rows the place replaced with it; a '
        'replaced row moves alone; null is "from the beginning"; a row that '
        'says nothing stays', () {
      final rows = [
        place('nothing', null, null, order: 0),
        place('a1', day(2022), spot(1), order: 1),
        place('a2', day(2022), spot(2), order: 2),
        place('a3', day(2022), spot(3), order: 3),
        place('b', day(2024), spot(4), order: 4),
      ];
      expect(rowsReplacedBy(rows, 'a3').map((r) => r.id), ['a1', 'a2']);
      expect(rowsReplacedBy(rows, 'a2'), isEmpty);
      expect(rowsReplacedBy(rows, 'nothing'), isEmpty);
      expect(rowsReplacedBy(rows, 'missing'), isEmpty);
      Map<String, DateTime?> dates(List<Placement> applied) => {
        for (final r in applied) r.id: r.effectiveFrom,
      };
      expect(dates(applyDate(rows, id: 'a3', date: day(2023))), {
        'nothing': null,
        'a1': day(2023),
        'a2': day(2023),
        'a3': day(2023),
        'b': day(2024),
      });
      expect(dates(applyDate(rows, id: 'a2', date: day(2023))), {
        'nothing': null,
        'a1': day(2022),
        'a2': day(2023),
        'a3': day(2022),
        'b': day(2024),
      });
      final fromStart = applyDate(rows, id: 'a3', date: null);
      expect(dates(fromStart).values.where((d) => d != null), [day(2024)]);
      expect(PlaceHistory(fromStart).rows.first.id, 'a3');
      expect(PlaceHistory(fromStart).replaced.map((r) => r.id), ['a1', 'a2']);
      expect(
        () => applyDate(rows, id: 'missing', date: day(2023)),
        throwsArgumentError,
      );
      // A date that couldn't be read is replaced.
      final odd = [place('x', null, spot(1), badDate: '2023-02-30')];
      final fixed = applyDate(odd, id: 'x', date: day(2023, 3));
      expect(fixed.single.unreadableDate, isNull);
      expect(fixed.single.effectiveFrom, day(2023, 3));
    });

    test('S05-13 AC5: "It\'s back" with a shape this version can\'t read '
        'keeps it as stored, unread (D16)', () {
      final odd = history([
        place('a', null, null, unreadable: 'Unknown type'),
        gone('d', day(2025)),
      ]);
      final back = applyAnswer(
        odd.rows,
        answer: PlaceAnswer.back,
        shown: odd.inYear(2024)!,
        date: day(2026),
        newId: 'back',
        now: now,
      );
      expect(back.last.unreadableReason, 'Unknown type');
      expect(back.last.isNotThere, isFalse);
    });

    test('S05-13 AC5: a missing date or shape is the caller\'s mistake', () {
      final shown = ask(h, MapShown.today).shown;
      expect(
        () => applyAnswer(
          h.rows,
          answer: PlaceAnswer.moved,
          shown: shown,
          shape: spot(1),
          newId: 'n',
          now: now,
        ),
        throwsArgumentError,
      );
      expect(
        () => applyAnswer(
          h.rows,
          answer: PlaceAnswer.fix,
          shown: shown,
          newId: 'n',
          now: now,
        ),
        throwsArgumentError,
      );
    });
  });

  group('S05-13 AC5: generated histories (seeded)', () {
    test('S05-13 AC5: over generated histories, each offered answer changes '
        'the place on exactly the days changedDates names, today\'s map '
        'only when it says so, the years\' maps it names and no other, and '
        'the year\'s map shows the result', () {
      // About 11,000 changes, 230 boundary adds and 500 feature adds; the
      // design's throwaway check ran 137,317 histories (section 2).
      final stats = _Property(seed: 20261205).run(histories: 500);
      // Every answer is exercised, on every kind of view it is offered in.
      for (final answer in PlaceAnswer.values) {
        expect(stats.applied[answer], greaterThan(100), reason: answer.name);
      }
      expect(stats.yearAdds, greaterThan(100));
      expect(stats.featureAdds, greaterThan(400));
      expect(stats.views, containsAll(['today', 'current', 'past', 'date']));
    });

    test('S05-13 AC5, AC6 (QA observation 27, fixed in S05-9\'s batch): over '
        'generated histories where some dates hold two or three rows (a '
        'merge, or "Change date" onto another place\'s date), each offered '
        'answer still changes the place on exactly the days changedDates '
        'names, and no replaced row counts again; removing a replaced row '
        'changes no day; removing a row is refused exactly when no place '
        'with a shape would count without it', () {
      final stats = _Property(
        seed: 20261206,
        sameDates: true,
      ).run(histories: 500);
      for (final answer in PlaceAnswer.values) {
        expect(stats.applied[answer], greaterThan(100), reason: answer.name);
      }
      // Histories with replaced rows, and answers on a place that replaced
      // one, are exercised. The floors are about half the lowest count over
      // this seed and seeds 1 to 12 (fewest: 132 histories with a replaced
      // row; on a place that replaced one, "It wasn't there yet" 129 and
      // "It's back" 21), so a reseed runs cleanly (QA observation 36,
      // 2026-12-06).
      expect(stats.withReplaced, greaterThanOrEqualTo(65));
      for (final answer in PlaceAnswer.values) {
        expect(
          stats.onReplacing[answer],
          greaterThanOrEqualTo(answer == PlaceAnswer.back ? 10 : 60),
          reason: answer.name,
        );
      }
      expect(stats.removals, greaterThan(1000));
      expect(stats.removalsRefused, greaterThan(50));
      expect(stats.replacedRemoved, greaterThan(200));
    });
  });
}

/// Distinct shapes for the generated rows and answers.
var _shapes = 0;
PointGeometry _nextShape() => spot(++_shapes);

/// The property test of S05-13 AC5, as the design's throwaway check ran it
/// (section 2): random histories of 1 to 5 places (no two with one date), a
/// random today, and each answer applied in each view it is offered in.
///
/// With [sameDates] (QA observation 27), half the histories also have
/// dates holding two or three rows, so some rows are replaced; each
/// change is then also checked to leave every replaced row replaced, and
/// each row's removal is checked (S05-13 AC6).
final class _Property {
  _Property({required int seed, this.sameDates = false})
    : random = Random(seed);

  final Random random;
  final bool sameDates;
  final applied = {for (final a in PlaceAnswer.values) a: 0};
  final onReplacing = {for (final a in PlaceAnswer.values) a: 0};
  final views = <String>{};
  var yearAdds = 0;
  var featureAdds = 0;
  var withReplaced = 0;
  var removals = 0;
  var removalsRefused = 0;
  var replacedRemoved = 0;

  static final _base = day(2010);
  static final _todays = [
    day(2026, 12, 5),
    day(2026),
    day(2025, 12, 31),
    day(2024, 2, 29),
  ];

  _Property run({required int histories}) {
    for (var n = 0; n < histories; n++) {
      final today = _todays[random.nextInt(_todays.length)];
      final shared = sameDates && random.nextBool();
      final rows = _history(today, shared: shared);
      final h = PlaceHistory(rows);
      if (!shared) expect(h.replaced, isEmpty);
      if (h.replaced.isNotEmpty) withReplaced++;
      if (sameDates) _checkRemovals(rows, h, today);
      final pastYear = 2012 + random.nextInt(today.year - 2012);
      for (final (name, view) in [
        ('today', MapShown.today),
        ('current', MapShown.year(today.year)),
        ('past', MapShown.year(pastYear)),
        ('past', MapShown.year(2012 + random.nextInt(today.year - 2012))),
        ('date', MapShown.on(_randomDay(2011, today))),
      ]) {
        final shown = h.shownIn(view);
        if (shown == null) {
          _checkYearAdd(rows, h, view, today);
          continue;
        }
        if (view is YearMap && view.year < today.year) {
          // The design's check: the place a past year shows runs past the
          // year or is followed by "not there"; or, which the design's
          // check didn't cover, it ends on Dec 31 before a move on Jan 1.
          expect(
            shown.lastDay == null ||
                shown.lastDay!.year > view.year ||
                shown.followedByNotThere ||
                shown.lastDay == DateTime.utc(view.year, 12, 31),
            isTrue,
          );
        }
        views.add(name);
        final q = PlaceQuestion(shown: shown, view: view, today: today);
        for (final answer in PlaceAnswer.values) {
          final offer = offerFor(answer, q);
          if (offer is! Offered) continue;
          final replacing = rowsReplacedBy(rows, shown.id).isNotEmpty;
          for (final date in _datesIn(offer, today)) {
            _check(rows, q, answer, offer, date);
            applied[answer] = applied[answer]! + 1;
            if (replacing) onReplacing[answer] = onReplacing[answer]! + 1;
          }
        }
      }
      _checkFeatureAdd(today);
    }
    return this;
  }

  /// One history: the first row has a shape (null date half the time),
  /// each later row a shape or "not there", on distinct dates. With
  /// [shared], some dates hold one or two more rows (a shape or "not
  /// there", created before or after), so one of them counts and the
  /// others are replaced.
  List<Placement> _history(DateTime today, {bool shared = false}) {
    final count = 1 + random.nextInt(5);
    final dates = <DateTime>{};
    while (dates.length < count) {
      dates.add(_randomDay(2012, today));
    }
    final sorted = dates.toList()..sort();
    final rows = <Placement>[];
    for (var i = 0; i < sorted.length; i++) {
      final from = i == 0 && random.nextBool() ? null : sorted[i];
      final notThere = i > 0 && random.nextInt(10) < 3;
      rows.add(
        place(
          'r$i',
          from,
          notThere ? null : _nextShape(),
          order: random.nextInt(50),
        ),
      );
      if (shared && random.nextInt(3) == 0) {
        for (var k = 1 + random.nextInt(2); k > 0; k--) {
          rows.add(
            place(
              'r$i-$k',
              from,
              random.nextInt(10) < 3 ? null : _nextShape(),
              order: random.nextInt(50),
            ),
          );
        }
      }
    }
    rows.shuffle(random);
    return rows;
  }

  /// Each row's removal (S05-13 AC6): refused exactly when no place with
  /// a shape counts without it; a replaced row's removal changes no day.
  void _checkRemovals(List<Placement> rows, PlaceHistory h, DateTime today) {
    final days = today.difference(_base).inDays + 1;
    final was = _byDay(h, days);
    final replaced = {for (final row in h.replaced) row.id};
    for (final row in rows) {
      final left = PlaceHistory([
        for (final other in rows)
          if (other.id != row.id) other,
      ]);
      final problem = removePlacementProblem(rows, row.id);
      final shapeCounts = left.places.any((place) => !place.isNotThere);
      expect(problem == null, shapeCounts, reason: 'remove ${row.id}: $h');
      removals++;
      if (problem != null) removalsRefused++;
      if (replaced.contains(row.id)) {
        expect(_byDay(left, days), was, reason: 'remove ${row.id}: $h');
        replacedRemoved++;
      }
    }
  }

  /// A day from [firstYear] to [today], often Jan 1 or Dec 31.
  DateTime _randomDay(int firstYear, DateTime today) {
    final year = firstYear + random.nextInt(today.year - firstYear + 1);
    final pick = random.nextInt(10);
    final date = pick == 0
        ? DateTime.utc(year)
        : pick == 1
        ? DateTime.utc(year, 12, 31)
        : DateTime.utc(year, 1, 1 + random.nextInt(365));
    return date.isAfter(today) ? today : date;
  }

  /// The dates to try for [offer]: none for "Fix position"; otherwise both
  /// limits, the default and a random day between.
  List<DateTime?> _datesIn(Offered offer, DateTime today) {
    final limits = offer.limits;
    if (limits == null) return [null];
    final first = limits.first ?? day(2011, 3, 15);
    final span = limits.last.difference(first).inDays;
    return {
      first,
      limits.last,
      offer.defaultDate!,
      addDays(first, random.nextInt(span + 1)),
    }.toList();
  }

  void _check(
    List<Placement> rows,
    PlaceQuestion q,
    PlaceAnswer answer,
    Offered offer,
    DateTime? date,
  ) {
    final today = q.today;
    if (date != null) {
      expect(offer.limits!.contains(date), isTrue);
      expect(answerDateProblem(answer, offer, date, today: today), isNull);
    }
    final shape = _nextShape();
    final after = applyAnswer(
      rows,
      answer: answer,
      shown: q.shown,
      date: date,
      shape: shape,
      newId: 'new',
      now: written(999),
    );
    // No replaced row counts again (QA observation 27).
    expect(
      {for (final row in PlaceHistory(after).replaced) row.id},
      containsAll({for (final row in q.history.replaced) row.id}),
      reason: '${answer.name} on ${q.view} with $date: ${q.history}',
    );
    final changed = changedDates(q, answer, date: date);
    final expected = switch (answer) {
      PlaceAnswer.fix ||
      PlaceAnswer.moved ||
      PlaceAnswer.movedLater => shape as Geometry?,
      PlaceAnswer.notThereYet || PlaceAnswer.noLongerThere => null,
      PlaceAnswer.back => q.shown.shape,
    };
    _compare(
      q.history,
      PlaceHistory(after),
      changed,
      today,
      expected: expected,
      reason: '${answer.name} on ${q.view} with $date: ${q.history}',
    );
    // The year shown's map shows the result.
    final view = q.view;
    if (view is YearMap && view.year < today.year) {
      final year = PlaceHistory(after).inYear(view.year);
      switch (answer) {
        case PlaceAnswer.fix || PlaceAnswer.movedLater:
          expect(year!.shape, shape);
        case PlaceAnswer.notThereYet:
          expect(year, isNull);
        case PlaceAnswer.noLongerThere:
          if (date == DateTime.utc(view.year)) {
            expect(year, isNull);
          } else {
            expect(year!.id, q.shown.id);
            expect(year.removedOn, date);
          }
        case PlaceAnswer.back || PlaceAnswer.moved:
          break;
      }
    }
  }

  /// The boundary's "Add to the year's map" on a past year with none.
  void _checkYearAdd(
    List<Placement> rows,
    PlaceHistory h,
    MapShown view,
    DateTime today,
  ) {
    final add = offerYearAdd(h, view, today);
    if (view is! YearMap || view.year >= today.year) {
      expect(add, isNull);
      return;
    }
    final shape = _nextShape();
    final after = PlaceHistory(
      applyYearAdd(rows, add!, shape: shape, newId: 'new', now: written(999)),
    );
    final changed = yearAddDates(h, add, today);
    _compare(
      h,
      after,
      changed,
      today,
      expected: shape,
      reason: 'add to ${view.year}: $h',
    );
    expect(after.inYear(view.year)!.shape, shape);
    yearAdds++;
  }

  /// A past year's "Add" of a new feature, with random dates.
  void _checkFeatureAdd(DateTime today) {
    final year = 2012 + random.nextInt(today.year - 2012);
    final since = random.nextInt(4) == 0 ? null : _randomDay(2011, today);
    DateTime? takenDown;
    if (random.nextBool()) {
      final after = since == null ? day(2011) : addDays(since, 1);
      if (after.isAfter(today)) return;
      takenDown = addDays(
        after,
        random.nextInt(today.difference(after).inDays + 1),
      );
    }
    final problems = whenThereProblems(
      since: since,
      stillThere: takenDown == null,
      takenDown: takenDown,
      today: today,
    );
    expect(problems, (since: null, takenDown: null));
    final shape = _nextShape();
    final rows = addedPlacements(
      since: since,
      takenDown: takenDown,
      shape: shape,
      firstId: 'first',
      notThereId: 'down',
      now: written(1),
    );
    final changed = addedDates(
      since: since,
      takenDown: takenDown,
      today: today,
    );
    _compare(
      PlaceHistory(const []),
      PlaceHistory(rows),
      changed,
      today,
      expected: shape,
      reason: 'add $since to $takenDown',
    );
    final onYear = PlaceHistory(rows).inYear(year) != null;
    final advice = addOffYearAdvice(
      year: year,
      since: since,
      takenDown: takenDown,
      today: today,
    );
    expect(advice == null, onYear);
    featureAdds++;
  }

  /// Day by day from 2010 to [today], the place differs between [before]
  /// and [after] on exactly [changed]'s days, and on those it is
  /// [expected]; today's map differs exactly when [changed] includes it;
  /// and a year's map differs exactly in [changed]'s years.
  void _compare(
    PlaceHistory before,
    PlaceHistory after,
    ChangedDates changed,
    DateTime today, {
    required Geometry? expected,
    required String reason,
  }) {
    final days = today.difference(_base).inDays + 1;
    final was = _byDay(before, days);
    final now = _byDay(after, days);
    for (var i = 0; i < days; i++) {
      final date = addDays(_base, i);
      final inside = changed.contains(date);
      if ((was[i] != now[i]) != inside || (inside && now[i] != expected)) {
        fail(
          '$reason\n${date.toIso8601String()}: was ${was[i]}, now ${now[i]}, '
          'changed $changed',
        );
      }
    }
    expect(
      before.today?.shape != after.today?.shape,
      changed.includesToday,
      reason: reason,
    );
    for (var year = _base.year - 3; year <= today.year; year++) {
      final a = before.inYear(year);
      final b = after.inYear(year);
      final differs = a?.id != b?.id || a?.shape != b?.shape;
      expect(differs, changed.maps.contains(year), reason: '$year: $reason');
    }
    expect(changed.maps.today, changed.includesToday, reason: reason);
  }

  /// The shape on each day from 2010, or null: a sweep over the rows.
  static List<Geometry?> _byDay(PlaceHistory h, int days) {
    final result = List<Geometry?>.filled(days, null);
    final places = h.places;
    for (final place in places) {
      final from = place.firstDay;
      final last = place.lastDay;
      final start = from == null ? 0 : from.difference(_base).inDays;
      final end = last == null ? days : last.difference(_base).inDays + 1;
      for (var i = max(start, 0); i < min(end, days); i++) {
        result[i] = place.shape;
      }
    }
    return result;
  }
}
