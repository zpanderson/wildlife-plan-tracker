// QA S05-13 (round 4): what a change may do, checked against the rows read
// literally. Each offered answer, applied, changes the place on exactly the
// days changedDates names and the maps it names (D40), by a brute-force
// reading that doesn't use PlaceHistory; the offers against design 6.3's
// table; the plain case; a past year's "Add" (Q203); the developer's
// readings 1 to 3; and rows with one date (observation 27; its "(as
// built)" test went on 2026-12-06: S05-9's batch fixed it, T3).
//
// QA round 10 (2026-12-06, S05-25): "Fix position" only for a place with a
// shape this version can read (AC2), over generated histories, and the
// design table's reading above follows it; `offerYearAdd` checked against
// its own code from before S05-25, and `yearAddOn` on past years (AC4).
//
// QA round 11 (2026-12-06, S05-10 AC12): when the three answers give the
// line "Feeder 4 moved on Jan 1, 2024, so 2023 was its last year here.",
// over generated histories, and the cases next to it.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart'
    show futureDateMessage;
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_checks.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

final _today = day(2026, 12, 6);

/// What a day shows: the row's id and its stored shape, or null.
typedef _Shown = (String, String?)?;

/// The rows that count, in date order, by the rule read literally (design
/// 6.3, "Order"): of each date's rows, the one created last, then the
/// higher id. Real dates only.
List<Placement> _winners(List<Placement> rows) {
  final byDate = <DateTime?, Placement>{};
  for (final row in rows) {
    if (row.saysNothing) continue;
    final held = byDate[row.effectiveFrom];
    if (held == null ||
        row.createdAt!.isAfter(held.createdAt!) ||
        (row.createdAt == held.createdAt && row.id.compareTo(held.id) > 0)) {
      byDate[row.effectiveFrom] = row;
    }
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

/// What each day from [base] to [today] shows, by the rule read literally.
List<_Shown> _days(List<Placement> rows, DateTime base, DateTime today) {
  final winners = _winners(rows);
  final result = <_Shown>[];
  var i = -1;
  for (var date = base; !date.isAfter(today); date = addDays(date, 1)) {
    while (i + 1 < winners.length &&
        (winners[i + 1].effectiveFrom == null ||
            !winners[i + 1].effectiveFrom!.isAfter(date))) {
      i++;
    }
    final row = i < 0 ? null : winners[i];
    result.add(row == null || row.isNotThere ? null : (row.id, row.shapeText));
  }
  return result;
}

/// Today's map: the last row that counts, unless it is "not there".
_Shown _todays(List<Placement> rows) {
  final winners = _winners(rows);
  if (winners.isEmpty || winners.last.isNotThere) return null;
  return (winners.last.id, winners.last.shapeText);
}

/// A year's map by O49: where it stood on its last day there that year.
_Shown _year(List<_Shown> days, DateTime base, int year) {
  for (
    var date = DateTime.utc(year, 12, 31);
    date.year == year;
    date = addDays(date, -1)
  ) {
    final i = date.difference(base).inDays;
    if (i < 0) return null;
    if (i >= days.length) continue;
    if (days[i] != null) return days[i];
  }
  return null;
}

/// An offer worked out from design 6.3's table and 6.1, for comparison;
/// null for "not offered", with or without a line.
AnswerOffer? _expectedOffer(PlaceAnswer answer, PlaceQuestion q) {
  final shown = q.shown;
  final today = q.today;
  final view = q.view;
  final past = view is YearMap && view.year < today.year ? view.year : null;
  final todays =
      view is TodaysMap || (view is YearMap && view.year >= today.year);
  AnswerOffer between(DateTime? first, DateTime last, DateTime initial) =>
      first != null && first.isAfter(last)
      ? const NotOffered()
      : Offered(defaultDate: initial, limits: DateLimits(first, last));
  DateTime? after(DateTime? date) => date == null ? null : addDays(date, 1);
  final runsPast =
      past != null && (shown.lastDay == null || shown.lastDay!.year > past);
  switch (answer) {
    case PlaceAnswer.fix:
      // Changed on 2026-12-06 by S05-25 AC2 (QA round 10): only a place
      // with a shape this version can read has a fix. Every place a view
      // shows here has one, so the cases checked are the same.
      return shown.isDrawn ? const Offered() : const NotOffered();
    case PlaceAnswer.moved:
      final plain = todays && (shown.firstDay == today || q.addedOn == today);
      if (!todays || shown.hasNext || plain) return const NotOffered();
      return between(after(shown.firstDay), today, today);
    case PlaceAnswer.movedLater:
      if (!runsPast) return null;
      return between(
        DateTime.utc(past + 1),
        shown.lastDay ?? today,
        DateTime.utc(past + 1),
      );
    case PlaceAnswer.notThereYet:
      if (!runsPast || !shown.isFirst) return null;
      return between(
        DateTime.utc(past + 1),
        shown.lastDay ?? today,
        DateTime.utc(past + 1),
      );
    case PlaceAnswer.noLongerThere:
      if (shown.hasNext) return null;
      if (past != null) {
        final jan1 = DateTime.utc(past);
        final dayAfter = after(shown.firstDay);
        final first = dayAfter == null || dayAfter.isBefore(jan1)
            ? jan1
            : dayAfter;
        return between(first, today, first);
      }
      // Changed on 2026-12-07 by S05-5 AC10 and S05-8 AC11: a place shown
      // that began today has no day left, and the reason says so
      // (`WhyNotOfferedKind.beganToday`); it was a bare `NotOffered()`.
      if (shown.firstDay == today) {
        return NotOffered(WhyNotOffered(WhyNotOfferedKind.beganToday, today));
      }
      return between(after(shown.firstDay), today, today);
    case PlaceAnswer.back:
      if (!shown.followedOnlyByNotThere) return const NotOffered();
      return between(after(shown.removedOn), today, today);
  }
}

void main() {
  group('QA S05-13 (round 4): generated histories, read literally', () {
    test('QA S05-13 AC1, AC5, AC6 (D40): over 300 seeded histories (other '
        'seeds than the developer\'s), on today\'s map, the current year, '
        'past years and dates, each answer is offered as design 6.3\'s '
        'table says; applied at both limits, its default and a random day, '
        'the days that differ, checked one by one against a reading of the '
        'rows that doesn\'t use PlaceHistory, are exactly the dates named; '
        'today\'s map differs exactly when it says so; the years\' maps that '
        'differ are exactly those named; a day past either limit is '
        'refused with its message', () {
      final random = Random(6122026);
      final base = day(2008);
      final counts = {for (final a in PlaceAnswer.values) a: 0};
      var shape = 0;
      for (var n = 0; n < 300; n++) {
        final today = [
          _today,
          day(2026),
          day(2025, 12, 31),
          day(2024, 2, 29),
          day(2024, 3, 1),
        ][random.nextInt(5)];
        DateTime randomDay() {
          final pick = random.nextInt(8);
          final year = 2009 + random.nextInt(today.year - 2009 + 1);
          final date = switch (pick) {
            0 => DateTime.utc(year),
            1 => DateTime.utc(year, 12, 31),
            2 => DateTime.utc(year, 2, 28),
            3 => DateTime.utc(year, 3, 1),
            _ => DateTime.utc(year, 1, 1 + random.nextInt(365)),
          };
          return date.isAfter(today) ? today : date;
        }

        final dates = <DateTime>{};
        final count = 1 + random.nextInt(5);
        while (dates.length < count) {
          dates.add(randomDay());
        }
        final sorted = dates.toList()..sort();
        final rows = <Placement>[
          for (var i = 0; i < sorted.length; i++)
            place(
              'r$i',
              i == 0 && random.nextBool() ? null : sorted[i],
              i > 0 && random.nextInt(10) < 3 ? null : spot(++shape),
              order: random.nextInt(20),
            ),
        ]..shuffle(random);
        final h = PlaceHistory(rows);
        final before = _days(rows, base, today);
        final views = <MapShown>[
          MapShown.today,
          MapShown.year(today.year),
          MapShown.year(2009 + random.nextInt(today.year - 2009)),
          MapShown.year(2009 + random.nextInt(today.year - 2009)),
          MapShown.on(randomDay()),
        ];
        for (final view in views) {
          final shown = h.shownIn(view);
          if (shown == null) continue;
          final q = PlaceQuestion(
            shown: shown,
            view: view,
            today: today,
            addedOn: random.nextInt(8) == 0 ? today : null,
          );
          for (final answer in PlaceAnswer.values) {
            final offer = offerFor(answer, q);
            final expected = _expectedOffer(answer, q);
            if (expected == null) {
              expect(offer, isA<NotOffered>(), reason: '$answer $view $h');
            } else {
              expect(offer, expected, reason: '$answer $view $h');
            }
            if (offer is! Offered) continue;
            final limits = offer.limits;
            final tries = <DateTime?>{};
            if (limits == null) {
              tries.add(null);
            } else {
              final first = limits.first ?? day(2009, 5, 5);
              tries
                ..add(first)
                ..add(limits.last)
                ..add(offer.defaultDate)
                ..add(
                  addDays(
                    first,
                    random.nextInt(limits.last.difference(first).inDays + 1),
                  ),
                );
              // A day past either limit is refused, both ends named.
              if (limits.first != null) {
                expect(
                  answerDateProblem(
                    answer,
                    offer,
                    addDays(limits.first!, -1),
                    today: today,
                  ),
                  'Choose a date from ${_format(limits.first!)} to '
                  '${_format(limits.last)}',
                );
              }
              expect(
                answerDateProblem(
                  answer,
                  offer,
                  addDays(limits.last, 1),
                  today: today,
                ),
                limits.last == today
                    ? futureDateMessage
                    : 'Choose a date from ${_format(limits.first!)} to '
                          '${_format(limits.last)}',
              );
            }
            for (final date in tries) {
              final newShape = spot(++shape);
              final after = applyAnswer(
                rows,
                answer: answer,
                shown: shown,
                date: date,
                shape: newShape,
                newId: 'new',
                now: written(999),
              );
              final changed = changedDates(q, answer, date: date);
              final now = _days(after, base, today);
              for (var i = 0; i < before.length; i++) {
                final d = addDays(base, i);
                final differs = before[i] != now[i];
                if (differs != changed.contains(d)) {
                  fail(
                    '$answer on $view with $date, $d: was ${before[i]}, now '
                    '${now[i]}; named $changed; $h',
                  );
                }
                if (differs) {
                  final expectedShape = switch (answer) {
                    PlaceAnswer.notThereYet ||
                    PlaceAnswer.noLongerThere => null,
                    PlaceAnswer.back => shown.placement.shapeText,
                    _ => toGeoJson(newShape),
                  };
                  expect(now[i]?.$2, expectedShape);
                }
              }
              expect(
                _todays(rows) != _todays(after),
                changed.maps.today,
                reason: '$answer $view $date $h',
              );
              expect(changed.includesToday, changed.maps.today);
              for (var year = base.year; year <= today.year; year++) {
                final differs =
                    _year(before, base, year) != _year(now, base, year);
                expect(
                  differs,
                  changed.maps.contains(year),
                  reason: '$year: $answer on $view with $date; $h',
                );
              }
              counts[answer] = counts[answer]! + 1;
            }
          }
        }
      }
      for (final answer in PlaceAnswer.values) {
        expect(counts[answer], greaterThan(100), reason: answer.name);
      }
    });
  });

  group('QA S05-13 (round 4): the plain case', () {
    final h = history([
      place('a', null, spot(1)),
      place('b', day(2026, 12, 6), spot(2)),
    ]);

    test('QA S05-13 AC4: a place that began today, on today\'s map or the '
        'current year: a fix, and "It moved" isn\'t offered; on a date view '
        'of today, or a past year, it isn\'t the plain case', () {
      for (final view in [MapShown.today, MapShown.year(2026)]) {
        final q = PlaceQuestion(
          shown: h.shownIn(view)!,
          view: view,
          today: _today,
        );
        expect(changeIsPlainFix(q), isTrue, reason: '$view');
        expect(offerMoved(q), const NotOffered());
        expect(offerFix(q), const Offered());
      }
      final onToday = PlaceQuestion(
        shown: h.onDate(_today)!,
        view: MapShown.on(_today),
        today: _today,
      );
      expect(changeIsPlainFix(onToday), isFalse);
      final past = PlaceQuestion(
        shown: h.inYear(2025)!,
        view: MapShown.year(2025),
        today: _today,
        addedOn: _today,
      );
      expect(changeIsPlainFix(past), isFalse);
    });

    test('QA S05-13 AC4 (D2): the day added and today are read as calendar '
        'dates from their own fields: a local 23:30 keeps its own date', () {
      final q = PlaceQuestion(
        shown: h.today!,
        view: MapShown.today,
        today: DateTime(2026, 12, 7, 0, 10),
        addedOn: DateTime(2026, 12, 7, 23, 30),
      );
      expect(q.today, day(2026, 12, 7));
      expect(changeIsPlainFix(q), isTrue);
      final yesterday = PlaceQuestion(
        shown: h.today!,
        view: MapShown.today,
        today: DateTime(2026, 12, 7, 0, 10),
        addedOn: DateTime(2026, 12, 6, 23, 59),
      );
      expect(changeIsPlainFix(yesterday), isFalse);
      expect(offerMoved(yesterday), isA<Offered>());
    });
  });

  group('QA S05-13 (round 4): a past year\'s "Add" (Q203)', () {
    test('QA S05-13 AC1 (Q203): on 2023, "On the property since" is Jan 1, '
        '2023 by default, any day up to today or blank; "Taken down on" '
        'after it, up to today, Jan 1, 2024 by default; with the defaults '
        'the box reads "2023 to 2026, and today\'s" or "2023"', () {
      final add = offerPastYearAdd(const MapShown.year(2023), _today)!;
      expect(add.sinceDefault, day(2023));
      expect(add.sinceLimits, DateLimits(null, _today));
      expect(add.sinceLimits.contains(day(1950)), isTrue);
      expect(add.sinceLimits.contains(addDays(_today, 1)), isFalse);
      expect(add.takenDownDefault, day(2024));
      expect(
        add.takenDownLimits(add.sinceDefault),
        DateLimits(day(2023, 1, 2), _today),
      );
      expect(add.takenDownLimits(null), DateLimits(null, _today));
      final still = addedDates(
        since: add.sinceDefault,
        takenDown: null,
        today: _today,
      );
      expect(
        mapsThatChangeLine(still.maps),
        "Maps that change: 2023 to 2026, and today's.",
      );
      final down = addedDates(
        since: add.sinceDefault,
        takenDown: add.takenDownDefault,
        today: _today,
      );
      expect(down.last, day(2023, 12, 31));
      expect(mapsThatChangeLine(down.maps), 'Maps that change: 2023.');
      // Neither default gives the advice: it is on the 2023 map.
      for (final takenDown in [null, add.takenDownDefault]) {
        expect(
          addOffYearAdvice(
            year: 2023,
            since: add.sinceDefault,
            takenDown: takenDown,
            today: _today,
          ),
          isNull,
        );
      }
      expect(
        whenThereProblems(
          since: add.sinceDefault,
          stillThere: false,
          takenDown: add.takenDownDefault,
          today: _today,
        ),
        (since: null, takenDown: null),
      );
    });

    test('QA S05-13 AC1 (Q203): last year\'s "Add" on Jan 1 of this year: '
        'its "Taken down on" default is today, inside its limits', () {
      final jan1 = day(2026);
      final add = offerPastYearAdd(const MapShown.year(2025), jan1)!;
      expect(add.takenDownDefault, jan1);
      expect(add.takenDownLimits(add.sinceDefault).contains(jan1), isTrue);
    });

    test('QA S05-13 AC1 (Q203): no past year\'s "Add" on today\'s map, the '
        'current year, a later year or a date', () {
      for (final view in [
        MapShown.today,
        const MapShown.year(2026),
        const MapShown.year(2030),
        MapShown.on(day(2023, 5, 5)),
      ]) {
        expect(offerPastYearAdd(view, _today), isNull, reason: '$view');
      }
    });
  });

  group('QA S05-13 (round 4): the developer\'s readings 1 to 3', () {
    test('QA S05-13 AC1 (reading 1): on a past year "No longer there" starts '
        'at Jan 1 of the year, never at a day before it, so "Earlier maps '
        'keep it" stays true', () {
      final h = history([place('a', day(2019, 4, 1), spot(1))]);
      final q = PlaceQuestion(
        shown: h.inYear(2023)!,
        view: const MapShown.year(2023),
        today: _today,
      );
      final offer = offerNoLongerThere(q) as Offered;
      expect(offer.limits, DateLimits(day(2023), _today));
      expect(offer.defaultDate, day(2023));
      expect(
        answerDateProblem(
          PlaceAnswer.noLongerThere,
          offer,
          day(2022, 12, 31),
          today: _today,
        ),
        'Choose a date from Jan 1, 2023 to Dec 6, 2026',
      );
      final maps = changedDates(
        q,
        PlaceAnswer.noLongerThere,
        date: day(2023),
      ).maps;
      expect(maps.contains(2022), isFalse);
      expect(maps.contains(2023), isTrue);
    });

    test('QA S05-13 AC5 (reading 2): "No longer there" dated after Jan 1 of '
        'this year changes today\'s map and no year\'s: "Maps that change: '
        'today\'s."; on Jan 1, this year\'s too', () {
      final h = history([place('a', null, spot(1))]);
      final q = PlaceQuestion(
        shown: h.today!,
        view: MapShown.today,
        today: _today,
      );
      final mid = changedDates(
        q,
        PlaceAnswer.noLongerThere,
        date: day(2026, 6, 2),
      );
      expect(mid.maps, const MapYears.none(today: true));
      expect(mapsThatChangeLine(mid.maps), "Maps that change: today's.");
      final jan1 = changedDates(q, PlaceAnswer.noLongerThere, date: day(2026));
      expect(
        mapsThatChangeLine(jan1.maps),
        "Maps that change: 2026, and today's.",
      );
    });

    // Changed on 2026-12-06 by S05-10 AC12 (QA observation 24): the
    // answers that aren't offered give their reason, one line shown once.
    // Was "… only "Fix position" is offered, and no line", with
    // `whyNotOfferedLines` empty.
    test('QA S05-13 AC1, AC3 (reading 3), S05-10 AC12: moved on Jan 1 after '
        'the year shown: only "Fix position" is offered, and one line says '
        'why', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2024), spot(2)),
      ]);
      final q = PlaceQuestion(
        shown: h.inYear(2023)!,
        view: const MapShown.year(2023),
        today: _today,
      );
      final offers = [
        for (final answer in PlaceAnswer.values) offerFor(answer, q),
      ];
      expect(offers.whereType<Offered>(), [const Offered()]);
      expect(whyNotOfferedLines(offers, name: 'Feeder 4', kind: spot(1).kind), [
        'Feeder 4 moved on Jan 1, 2024, so 2023 was its last year here.',
        'To change that, use "Where it\'s been".',
      ]);
    });
  });

  group('QA S05-13 (round 4): two rows with one date (observation 27)', () {
    test('QA S05-13 AC5: "It moved later" on a place that replaced another '
        'row: the new row takes the date and counts, so the dates named '
        'hold', () {
      final rows = [
        place('older', null, spot(1), order: 1),
        place('first', null, spot(2), order: 2),
      ];
      final h = PlaceHistory(rows);
      final q = PlaceQuestion(
        shown: h.inYear(2023)!,
        view: const MapShown.year(2023),
        today: _today,
      );
      final after = PlaceHistory(
        applyAnswer(
          rows,
          answer: PlaceAnswer.movedLater,
          shown: q.shown,
          date: day(2024),
          shape: spot(9),
          newId: 'new',
          now: written(999),
        ),
      );
      expect(after.inYear(2023)!.shape, spot(9));
      expect(after.inYear(2024)!.id, 'first');
      expect([for (final r in after.replaced) r.id], ['older']);
    });
  });

  group('QA S05-25 (round 10): "Fix position" and "Add to the year\'s '
      'map?"', () {
    /// Generated rows from 2009: places with a shape, "not there" rows and
    /// shapes this version can't read, some on one date.
    List<Placement> generated(Random random, DateTime today) {
      final count = 1 + random.nextInt(6);
      final rows = <Placement>[];
      for (var i = 0; i < count; i++) {
        final kind = random.nextInt(6);
        final unreadable = kind == 0;
        final notThere = i > 0 && kind == 1;
        var from = i == 0 && random.nextBool()
            ? null
            : DateTime.utc(
                2009 + random.nextInt(today.year - 2009 + 1),
                1 + random.nextInt(12),
                1 + random.nextInt(28),
              );
        if (from != null && from.isAfter(today)) from = today;
        rows.add(
          place(
            'r$i',
            from,
            unreadable || notThere ? null : outline(i + 1),
            order: random.nextInt(20),
            unreadable: unreadable ? 'not a shape' : null,
          ),
        );
      }
      return rows..shuffle(random);
    }

    test('QA S05-25 AC2 (round 10): over 300 generated histories with "not '
        'there" rows and shapes this version can\'t read, every place is '
        'offered "Fix position" in every view exactly when it has a shape '
        'it can read, with no date; a place it isn\'t offered for has no '
        'line', () {
      final random = Random(20261206);
      var drawn = 0;
      var notDrawn = 0;
      for (var n = 0; n < 300; n++) {
        final today = [_today, day(2027), day(2026, 12, 31)][random.nextInt(3)];
        final h = PlaceHistory(generated(random, today));
        final views = <MapShown>[
          MapShown.today,
          MapShown.year(today.year),
          MapShown.year(2009 + random.nextInt(today.year - 2009)),
          MapShown.on(day(2009 + random.nextInt(today.year - 2009), 6, 1)),
        ];
        for (final shown in h.places) {
          for (final view in views) {
            final q = PlaceQuestion(shown: shown, view: view, today: today);
            final offer = offerFix(q);
            expect(offerFor(PlaceAnswer.fix, q), offer);
            if (shown.isDrawn) {
              expect(offer, const Offered(), reason: '$view $h');
              expect((offer as Offered).limits, isNull);
              drawn++;
            } else {
              expect(offer, const NotOffered(), reason: '$view $h');
              expect((offer as NotOffered).why, isNull);
              notDrawn++;
            }
          }
        }
      }
      expect(drawn, greaterThan(500));
      expect(notDrawn, greaterThan(200));
    });

    test('QA S05-25 AC4 (round 10): over 300 generated boundary histories, '
        'on every view and on days either side of New Year, offerYearAdd '
        'gives what S05-13\'s gave before S05-25, and yearAddOn gives the '
        'same on every past year', () {
      /// `offerYearAdd` as it was at 87e4a00, before S05-25.
      YearAdd? before(PlaceHistory history, MapShown view, DateTime today) {
        if (view is! YearMap || view.year >= calendarDate(today).year) {
          return null;
        }
        if (history.inYear(view.year) != null) return null;
        final january = DateTime.utc(view.year);
        final heldOnJanuary1 = history.places.any(
          (place) => !place.startsAfter(january),
        );
        return YearAdd(heldOnJanuary1 ? january : null);
      }

      final random = Random(5252026);
      var offered = 0;
      for (var n = 0; n < 300; n++) {
        final today = [
          _today,
          day(2026, 12, 31),
          day(2027),
          DateTime(2027, 1, 1, 0, 30),
          DateTime(2026, 12, 31, 23, 30),
        ][random.nextInt(5)];
        final h = PlaceHistory(
          n % 10 == 0 ? const [] : generated(random, calendarDate(today)),
        );
        for (final view in <MapShown>[
          MapShown.today,
          MapShown.on(day(2020, 3, 3)),
          for (var year = 2007; year <= 2028; year++) MapShown.year(year),
        ]) {
          final expected = before(h, view, today);
          expect(offerYearAdd(h, view, today), expected, reason: '$view $h');
          if (view is YearMap && view.year < calendarDate(today).year) {
            expect(yearAddOn(h, view.year), expected, reason: '$view $h');
          }
          if (expected != null) offered++;
        }
      }
      expect(offered, greaterThan(300));
    });
  });

  group('QA S05-10 (round 11): AC12\'s line', () {
    test('QA S05-10 AC12 (round 11): over 400 seeded histories with many '
        'Jan 1 dates, on every past year, today\'s map, the current year and '
        'dates: "It moved later", "No longer there" and "It wasn\'t there '
        'yet" (when the place is the first) give AC12\'s reason exactly when '
        'the place shown is followed by a place (not "not there") from Jan 1 '
        'after the year shown; the lines then hold it once, before the '
        'closing line; no other view or case gives it', () {
      final random = Random(11122026);
      var withLine = 0;
      var without = 0;
      var shape = 0;
      for (var n = 0; n < 400; n++) {
        final today = [_today, day(2026), day(2026, 1, 1)][random.nextInt(3)];
        DateTime randomDay() {
          final year = 2015 + random.nextInt(today.year - 2015 + 1);
          final date = switch (random.nextInt(6)) {
            0 || 1 || 2 => DateTime.utc(year),
            3 => DateTime.utc(year, 12, 31),
            4 => DateTime.utc(year, 1, 2),
            _ => DateTime.utc(year, 1, 1 + random.nextInt(365)),
          };
          return date.isAfter(today) ? today : date;
        }

        final dates = <DateTime>{};
        final count = 1 + random.nextInt(4);
        while (dates.length < count) {
          dates.add(randomDay());
        }
        final sorted = dates.toList()..sort();
        final h = PlaceHistory([
          for (var i = 0; i < sorted.length; i++)
            place(
              'r$i',
              i == 0 && random.nextBool() ? null : sorted[i],
              i > 0 && random.nextInt(10) < 3 ? null : spot(++shape),
              order: i,
            ),
        ]);
        final views = <MapShown>[
          for (var year = 2014; year <= today.year; year++) MapShown.year(year),
          MapShown.today,
          MapShown.on(randomDay()),
        ];
        for (final view in views) {
          final shown = h.shownIn(view);
          if (shown == null) continue;
          final q = PlaceQuestion(shown: shown, view: view, today: today);
          final year = q.pastYear;
          final next = shown.next;
          final hasLine =
              year != null &&
              next != null &&
              !next.isNotThere &&
              shown.nextDay == DateTime.utc(year + 1);
          final offers = {
            for (final answer in PlaceAnswer.values)
              answer: offerFor(answer, q),
          };
          final reasons = [
            for (final offer in offers.values)
              if (offer case NotOffered(:final why?)) why,
          ];
          final ac12 = reasons.where(
            (why) => why.kind == WhyNotOfferedKind.lastYearBeforeMove,
          );
          final lines = whyNotOfferedLines(
            offers.values,
            name: 'Feeder 4',
            kind: GeometryKind.point,
          );
          if (!hasLine) {
            expect(ac12, isEmpty, reason: '$view $h');
            without++;
            continue;
          }
          withLine++;
          final why = WhyNotOffered(
            WhyNotOfferedKind.lastYearBeforeMove,
            DateTime.utc(year + 1),
            year: year,
          );
          expect(offers[PlaceAnswer.movedLater], NotOffered(why));
          expect(offers[PlaceAnswer.noLongerThere], NotOffered(why));
          expect(
            offers[PlaceAnswer.notThereYet],
            shown.isFirst
                ? NotOffered(why)
                : isA<NotOffered>().having(
                    (o) => o.why?.kind,
                    'why',
                    WhyNotOfferedKind.somewhereElseBefore,
                  ),
            reason: '$view $h',
          );
          final line =
              'Feeder 4 moved on ${_format(DateTime.utc(year + 1))}, so '
              '$year was its last year here.';
          expect(lines.where((l) => l == line), hasLength(1));
          expect(lines.last, useWhereItsBeenLine);
          expect(lines.indexOf(line), lessThan(lines.length - 1));
        }
      }
      expect(withLine, greaterThan(50));
      expect(without, greaterThan(1000));
    });

    test('QA S05-10 AC12 (round 11): a feeder removed on Jan 1, 2024 keeps '
        'the removal\'s lines on the 2023 map, not AC12\'s; one that moved on '
        'Jan 2, 2024 or on Jan 1, 2025 is offered "It moved later" with no '
        'line', () {
      PlaceQuestion on2023(List<Placement> rows) {
        final h = PlaceHistory(rows);
        return PlaceQuestion(
          shown: h.inYear(2023)!,
          view: const MapShown.year(2023),
          today: _today,
        );
      }

      final removed = on2023([place('a', null, spot(1)), gone('b', day(2024))]);
      expect(
        offerMovedLater(removed),
        NotOffered(
          WhyNotOffered(WhyNotOfferedKind.removedSoDidNotMoveAfter, day(2024)),
        ),
      );
      expect(
        whyNotOfferedLines(
          [for (final a in PlaceAnswer.values) offerFor(a, removed)],
          name: 'Feeder 4',
          kind: GeometryKind.point,
        ),
        [
          "Feeder 4 was removed on Jan 1, 2024, so it didn't move after that.",
          'Feeder 4 was removed on Jan 1, 2024, so it was put in before that.',
          'Feeder 4 is already marked removed from Jan 1, 2024.',
          useWhereItsBeenLine,
        ],
      );
      for (final moved in [day(2024, 1, 2), day(2025)]) {
        final q = on2023([
          place('a', null, spot(1)),
          place('b', moved, spot(2)),
        ]);
        expect(
          offerMovedLater(q),
          isA<Offered>().having(
            (o) => o.limits?.last,
            'last',
            addDays(moved, -1),
          ),
          reason: '$moved',
        );
        expect(
          [for (final a in PlaceAnswer.values) offerFor(a, q)].any(
            (o) =>
                o is NotOffered &&
                o.why?.kind == WhyNotOfferedKind.lastYearBeforeMove,
          ),
          isFalse,
          reason: '$moved',
        );
      }
    });
  });
}

String _format(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
