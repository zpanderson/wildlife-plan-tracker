// S05-13 AC3 and AC8: the texts of a change to a place, as "Texts and
// labels" in sprint-05.md and map history design 6.11 give them: the lines
// when an answer isn't offered, the sentence that names the dates, the
// message after a fix, and the maps that change. S05-5 AC10 (2026-12-07):
// the line for a place that began today.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary_changes.dart'
    show BoundaryBoxTexts;
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart'
    show Placement;

import '../../../support/placement_helpers.dart';

const feeder = FeatureSubject('Feeder 4', GeometryKind.point);
const plot = FeatureSubject('Food plot 2', GeometryKind.area);
const fence = FeatureSubject('North fence', GeometryKind.line);
const boundary = BoundarySubject();

void main() {
  final today = day(2026, 12, 5);

  group('S05-13 AC3: one line when an answer isn\'t offered', () {
    String line(WhyNotOffered why, [GeometryKind kind = GeometryKind.point]) =>
        whyNotOfferedLine(why, name: 'Feeder 4', kind: kind);

    test('S05-13 AC3: the five lines of "Texts and labels"', () {
      expect(
        line(
          WhyNotOffered(
            WhyNotOfferedKind.removedSoDidNotMoveAfter,
            day(2023, 6, 2),
          ),
        ),
        "Feeder 4 was removed on Jun 2, 2023, so it didn't move after that.",
      );
      expect(
        line(
          WhyNotOffered(
            WhyNotOfferedKind.somewhereElseBefore,
            day(2022, 6, 14),
          ),
        ),
        'Feeder 4 was somewhere else before Jun 14, 2022, so it was already '
        'on the map.',
      );
      expect(
        line(
          WhyNotOffered(
            WhyNotOfferedKind.removedSoPutInBefore,
            day(2023, 6, 2),
          ),
        ),
        'Feeder 4 was removed on Jun 2, 2023, so it was put in before that.',
      );
      expect(
        line(
          WhyNotOffered(
            WhyNotOfferedKind.movedSoStillThereAfter,
            day(2024, 3, 3),
            year: 2023,
          ),
        ),
        'Feeder 4 moved on Mar 3, 2024, so it was still there after 2023.',
      );
      expect(
        line(WhyNotOffered(WhyNotOfferedKind.alreadyRemoved, day(2025, 6, 2))),
        'Feeder 4 is already marked removed from Jun 2, 2025.',
      );
    });

    test('S05-13 AC3: for a line or an area "moved" reads "changed"', () {
      for (final kind in [GeometryKind.line, GeometryKind.area]) {
        expect(
          whyNotOfferedLine(
            WhyNotOffered(
              WhyNotOfferedKind.movedSoStillThereAfter,
              day(2024, 3, 3),
              year: 2023,
            ),
            name: 'Food plot 2',
            kind: kind,
          ),
          'Food plot 2 changed on Mar 3, 2024, so it was still there after '
          '2023.',
        );
        expect(
          whyNotOfferedLine(
            WhyNotOffered(
              WhyNotOfferedKind.removedSoDidNotMoveAfter,
              day(2023, 6, 2),
            ),
            name: 'Food plot 2',
            kind: kind,
          ),
          "Food plot 2 was removed on Jun 2, 2023, so it didn't change after "
          'that.',
        );
      }
    });

    test('S05-13 AC3: the closing line comes once after the lines, from the '
        'offers themselves', () {
      // Feeder 4 moved on Mar 3, 2024 and Mar 3, 2025; shown on 2024.
      final h = history([
        place('first', day(2022, 6, 14), spot(1)),
        place('moved', day(2024, 3, 3), spot(2)),
        place('again', day(2025, 3, 3), spot(3)),
      ]);
      final q = PlaceQuestion(
        shown: h.shownIn(const MapShown.year(2024))!,
        view: const MapShown.year(2024),
        today: today,
      );
      final lines = whyNotOfferedLines(
        [for (final answer in PlaceAnswer.values) offerFor(answer, q)],
        name: 'Feeder 4',
        kind: GeometryKind.point,
      );
      expect(lines, [
        'Feeder 4 was somewhere else before Mar 3, 2024, so it was already '
            'on the map.',
        'Feeder 4 moved on Mar 3, 2025, so it was still there after 2024.',
        'To change that, use "Where it\'s been".',
      ]);
    });

    // Changed on 2026-12-06 by S05-10 AC12 (QA observation 24): the three
    // answers that aren't offered give a reason of their own, and its line
    // shows once. Was "… and no line says it was removed or still there",
    // with no line at all (S05-13's reading 3).
    test('S05-13 AC3, S05-10 AC12: a move on Jan 1 after the year ends the '
        'place on Dec 31: nothing is offered past the year, and one line says '
        '2023 was its last year here, then the closing line once', () {
      final h = history([
        place('first', null, spot(1)),
        place('moved', day(2024), spot(2)),
      ]);
      final q = PlaceQuestion(
        shown: h.inYear(2023)!,
        view: const MapShown.year(2023),
        today: today,
      );
      expect(q.shown.lastDay, day(2023, 12, 31));
      final offers = [
        for (final answer in PlaceAnswer.values) offerFor(answer, q),
      ];
      expect(offers.where((o) => o.isOffered), [const Offered()]);
      expect(
        whyNotOfferedLines(offers, name: 'Feeder 4', kind: GeometryKind.point),
        [
          'Feeder 4 moved on Jan 1, 2024, so 2023 was its last year here.',
          'To change that, use "Where it\'s been".',
        ],
      );
      expect(
        whyNotOfferedLines(
          offers,
          name: 'Food plot 2',
          kind: GeometryKind.area,
        ),
        [
          'Food plot 2 changed on Jan 1, 2024, so 2023 was its last year with '
              'this shape.',
          'To change that, use "Where it\'s been".',
        ],
      );
    });

    test('S05-13 AC3: with every answer offered, or not offered with no '
        'line, there is no line at all', () {
      expect(
        whyNotOfferedLines(
          const [Offered(), NotOffered()],
          name: 'Feeder 4',
          kind: GeometryKind.point,
        ),
        isEmpty,
      );
    });

    test('S05-5 AC10: a place that began today: "Feeder 4 has been here '
        'since today, so "No longer there" can be chosen from tomorrow." '
        '(for a line or an area, "has had this shape"), then once the '
        'closing line', () {
      final why = WhyNotOffered(WhyNotOfferedKind.beganToday, today);
      expect(
        whyNotOfferedLines(
          [NotOffered(why)],
          name: 'Feeder 4',
          kind: GeometryKind.point,
        ),
        [
          'Feeder 4 has been here since today, so "No longer there" can be '
              'chosen from tomorrow.',
          'To change that, use "Where it\'s been".',
        ],
      );
      expect(
        whyNotOfferedLine(why, name: 'Food plot 2', kind: GeometryKind.area),
        'Food plot 2 has had this shape since today, so "No longer there" '
        'can be chosen from tomorrow.',
      );
      expect(
        whyNotOfferedLine(why, name: 'North fence', kind: GeometryKind.line),
        'North fence has had this shape since today, so "No longer there" '
        'can be chosen from tomorrow.',
      );
    });
  });

  group('S05-13 AC8: "This changes ⟨what⟩ ⟨when⟩."', () {
    final both = ChangedDates(
      first: day(2022, 6, 14),
      last: day(2024, 3, 2),
      maps: const MapYears(first: 2022, last: 2023, today: false),
    );
    final untilToday = ChangedDates(
      first: day(2022, 6, 14),
      maps: const MapYears(first: 2022, last: 2026, today: true),
    );
    final upTo = ChangedDates(
      last: day(2024, 3, 2),
      maps: const MapYears(last: 2023, today: false),
    );
    const every = ChangedDates(maps: MapYears(last: 2026, today: true));

    test('S05-13 AC8: a point, in each of the four cases', () {
      expect(
        changesSentence(feeder, both),
        'This changes where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(
        changesSentence(feeder, untilToday),
        'This changes where Feeder 4 was from Jun 14, 2022 until today. '
        "Today's map changes too.",
      );
      expect(
        changesSentence(feeder, upTo),
        'This changes where Feeder 4 was up to Mar 2, 2024.',
      );
      expect(
        changesSentence(feeder, every),
        "This changes where Feeder 4 was in every year, today's map "
        'included.',
      );
    });

    test('S05-13 AC8: a line or an area, and the boundary', () {
      expect(
        changesSentence(plot, untilToday),
        'This changes the shape of Food plot 2 from Jun 14, 2022 until '
        "today. Today's map changes too.",
      );
      expect(
        changesSentence(fence, both),
        'This changes the shape of North fence from Jun 14, 2022 to Mar 2, '
        '2024.',
      );
      expect(
        changesSentence(boundary, upTo),
        'This changes the property boundary up to Mar 2, 2024.',
      );
      expect(
        changesSentence(boundary, every),
        "This changes the property boundary in every year, today's map "
        'included.',
      );
    });

    test('S05-13 AC8: "Fixed ⟨what⟩ ⟨when⟩."', () {
      expect(
        fixedMessage(feeder, both),
        'Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(
        fixedMessage(plot, upTo),
        'Fixed the shape of Food plot 2 up to Mar 2, 2024.',
      );
      expect(
        fixedMessage(boundary, untilToday),
        'Fixed the property boundary from Jun 14, 2022 until today.',
      );
      expect(
        fixedMessage(feeder, every),
        "Fixed where Feeder 4 was in every year, today's map included.",
      );
    });

    test('S05-13 AC8: built from an answer\'s dates: "Fix position" on a '
        'place from Jun 14, 2022 to Mar 2, 2024', () {
      final h = history([
        place('first', day(2022, 6, 14), spot(1)),
        place('moved', day(2024, 3, 3), spot(2)),
      ]);
      final dates = changedDates(
        PlaceQuestion(
          shown: h.inYear(2023)!,
          view: const MapShown.year(2023),
          today: today,
        ),
        PlaceAnswer.fix,
      );
      expect(
        changesSentence(feeder, dates),
        'This changes where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(mapsThatChangeLine(dates.maps), 'Maps that change: 2022 to 2023.');
    });
  });

  group('S05-13 AC8: the maps that change, in its six forms', () {
    test('S05-13 AC8: one year', () {
      expect(
        mapsThatChangeLine(
          const MapYears(first: 2023, last: 2023, today: false),
        ),
        'Maps that change: 2023.',
      );
    });

    test('S05-13 AC8: several years', () {
      expect(
        mapsThatChangeLine(
          const MapYears(first: 2022, last: 2023, today: false),
        ),
        'Maps that change: 2022 to 2023.',
      );
    });

    test('S05-13 AC8: every year up to one', () {
      expect(
        mapsThatChangeLine(const MapYears(last: 2023, today: false)),
        'Maps that change: 2023 and earlier.',
      );
    });

    test('S05-13 AC8: with today\'s map too', () {
      expect(
        mapsThatChangeLine(
          const MapYears(first: 2024, last: 2026, today: true),
        ),
        "Maps that change: 2024 to 2026, and today's.",
      );
      expect(
        mapsThatChangeLine(
          const MapYears(first: 2026, last: 2026, today: true),
        ),
        "Maps that change: 2026, and today's.",
      );
    });

    test('S05-13 AC8: every year', () {
      expect(
        mapsThatChangeLine(const MapYears(last: 2026, today: true)),
        "Maps that change: every year, and today's.",
      );
    });

    test('S05-13 AC8: none', () {
      expect(
        mapsThatChangeLine(const MapYears.none(today: false)),
        "No year's map changes.",
      );
    });

    test('S05-13 AC8: today\'s map alone (a case design 6.11 has no form '
        'for) reads "Maps that change: today\'s."', () {
      expect(
        mapsThatChangeLine(const MapYears.none(today: true)),
        "Maps that change: today's.",
      );
    });
  });

  // Added on 2026-12-06 by S05-10.
  group('S05-10 AC2, AC7, AC12: a past year\'s texts', () {
    test('S05-10 AC12: the line for a move on Jan 1 after the year: "moved" '
        'and "here" for a point, "changed" and "with this shape" for a line '
        'or an area', () {
      final why = WhyNotOffered(
        WhyNotOfferedKind.lastYearBeforeMove,
        day(2024),
        year: 2023,
      );
      expect(
        whyNotOfferedLine(why, name: 'Feeder 4', kind: GeometryKind.point),
        'Feeder 4 moved on Jan 1, 2024, so 2023 was its last year here.',
      );
      expect(
        whyNotOfferedLine(why, name: 'Food plot 2', kind: GeometryKind.area),
        'Food plot 2 changed on Jan 1, 2024, so 2023 was its last year with '
        'this shape.',
      );
      expect(
        whyNotOfferedLine(why, name: 'North fence', kind: GeometryKind.line),
        'North fence changed on Jan 1, 2024, so 2023 was its last year with '
        'this shape.',
      );
    });

    test('S05-10 AC2: "It moved later"\'s sentence names the dates it '
        'changes and says later dates don\'t, with or without a first day, '
        'for a point, a shape and the boundary', () {
      final upTo = ChangedDates(
        last: day(2023, 12, 31),
        maps: const MapYears(last: 2023, today: false),
      );
      final both = ChangedDates(
        first: day(2022, 6, 14),
        last: day(2023, 12, 31),
        maps: const MapYears(first: 2022, last: 2023, today: false),
      );
      expect(
        laterUnchangedSentence(feeder, upTo, from: day(2024)),
        'This changes where Feeder 4 was up to Dec 31, 2023. From Jan 1, '
        '2024 nothing changes.',
      );
      expect(
        laterUnchangedSentence(feeder, both, from: day(2024)),
        'This changes where Feeder 4 was from Jun 14, 2022 to Dec 31, 2023. '
        'From Jan 1, 2024 nothing changes.',
      );
      expect(
        laterUnchangedSentence(plot, upTo, from: day(2024)),
        'This changes the shape of Food plot 2 up to Dec 31, 2023. From Jan '
        '1, 2024 nothing changes.',
      );
      expect(
        laterUnchangedSentence(boundary, upTo, from: day(2024)),
        'This changes the property boundary up to Dec 31, 2023. From Jan 1, '
        '2024 nothing changes.',
      );
    });

    test('S05-10 AC7: the message after "It moved later" and "It changed '
        'later"', () {
      expect(
        changedLaterMessage(feeder, day(2023, 12, 31)),
        'Feeder 4 was here until Dec 31, 2023.',
      );
      expect(
        changedLaterMessage(plot, day(2023, 12, 31)),
        'Food plot 2 had this shape until Dec 31, 2023.',
      );
      expect(
        changedLaterMessage(fence, day(2024, 2, 29)),
        'North fence had this shape until Feb 29, 2024.',
      );
    });
  });

  group('S05-11 AC1, AC3: a past year\'s "Add", its line', () {
    // Today is Nov 28, 2026, as the widget tests' clock.
    final now = day(2026, 11, 28);
    String line(String who, DateTime? since, DateTime? takenDown) =>
        yearAddLine(
          who,
          addedDates(since: since, takenDown: takenDown, today: now),
        );

    test('S05-11 AC3: the box\'s two sentences of "Texts and labels"', () {
      expect(
        line('Feeder 9', day(2023), day(2024)),
        'Feeder 9 will be on the map from Jan 1, 2023 to Dec 31, 2023: the '
        '2023 map only.',
      );
      expect(
        line('Feeder 9', day(2023), null),
        'Feeder 9 will be on the map from Jan 1, 2023 until today: the maps '
        "of 2023 to 2026, and today's.",
      );
    });

    test('S05-11 AC1: under "When was it there?", the box\'s sentence '
        'without the name', () {
      expect(
        line('It', day(2023), null),
        'It will be on the map from Jan 1, 2023 until today: the maps of '
        "2023 to 2026, and today's.",
      );
    });

    test('S05-11 AC1, AC3: the other dates the form allows, in the '
        "boundary's pattern: several years, the current year alone, "
        '"On the property since" cleared', () {
      expect(
        line('It', day(2022, 6, 14), day(2024, 3, 2)),
        'It will be on the map from Jun 14, 2022 to Mar 1, 2024: the maps of '
        '2022 to 2024.',
      );
      expect(
        line('It', day(2026, 3, 1), null),
        'It will be on the map from Mar 1, 2026 until today: the 2026 map, '
        "and today's.",
      );
      expect(
        line('It', null, day(2023)),
        'It will be on the map up to Dec 31, 2022: the maps of 2022 and '
        'earlier.',
      );
      expect(
        line('It', null, null),
        "It will be on the map in every year, today's included.",
      );
    });
  });

  group('S05-14 AC8: "No longer there" on a past year, its second line', () {
    // Feeder 4, from the beginning with nothing after it, shown on 2023;
    // today is Dec 5, 2026.
    final h = history([place('only', null, spot(1))]);
    final q = PlaceQuestion(
      shown: h.shownIn(const MapShown.year(2023))!,
      view: const MapShown.year(2023),
      today: today,
    );
    String second(DateTime date) => noLongerThereSecondLine(
      changedDates(q, PlaceAnswer.noLongerThere, date: date).maps,
    );

    test('S05-14 AC8: it names the first year whose map changes, from S05-13 '
        'AC5\'s dates: Jan 1, 2023 on the 2023 map; Jun 2, 2023, which keeps '
        'the feature on the 2023 map; and a date after Jan 1 of this year, '
        'which changes no year\'s map', () {
      expect(
        second(day(2023)),
        "It comes off the 2023 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        second(day(2023, 6, 2)),
        "It comes off the 2024 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        second(day(2024)),
        "It comes off the 2024 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        second(day(2026, 3, 1)),
        "It comes off today's map. Earlier maps keep it.",
      );
      // Jan 1 of this year still changes this year's map.
      expect(
        second(day(2026)),
        "It comes off the 2026 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
    });

    test('S05-14 AC8: the line and the maps line read the same years', () {
      for (final date in [
        day(2023),
        day(2023, 6, 2),
        day(2025, 12, 31),
        day(2026),
        day(2026, 12, 5),
      ]) {
        final maps = changedDates(
          q,
          PlaceAnswer.noLongerThere,
          date: date,
        ).maps;
        final first = maps.first;
        if (first == null) {
          expect(mapsThatChangeLine(maps), "Maps that change: today's.");
          expect(second(date), startsWith("It comes off today's map."));
        } else {
          expect(
            mapsThatChangeLine(maps),
            startsWith('Maps that change: $first'),
            reason: '$date',
          );
          expect(
            second(date),
            startsWith('It comes off the $first map'),
            reason: '$date',
          );
        }
      }
    });
  });

  group('S05-14 AC1: "It wasn\'t there yet" on a past year, its second '
      'line', () {
    test('S05-14 AC1: it names the last year whose map loses the feature, '
        'read from the dates: the year shown for Jan 1 after it, a later one '
        'for a later date', () {
      final h = history([place('only', null, spot(1))]);
      final q = PlaceQuestion(
        shown: h.shownIn(const MapShown.year(2023))!,
        view: const MapShown.year(2023),
        today: today,
      );
      String second(DateTime date) => notThereYetSecondLine(
        changedDates(q, PlaceAnswer.notThereYet, date: date).maps.last!,
        date,
      );
      expect(
        second(day(2024)),
        'It comes off the 2023 map and earlier ones. From Jan 1, 2024 '
        'nothing changes.',
      );
      expect(
        second(day(2025, 3, 3)),
        'It comes off the 2024 map and earlier ones. From Mar 3, 2025 '
        'nothing changes.',
      );
      // The boundary's "No boundary yet" says the same, from this function.
      expect(
        BoundaryBoxTexts.noBoundaryYetSecondLine(2023, day(2024)),
        notThereYetSecondLine(2023, day(2024)),
      );
    });
  });

  group('S05-14 AC1: a past year\'s "Remove", the lines when an answer '
      'isn\'t offered', () {
    List<String> lines(List<Placement> rows) {
      final h = history(rows);
      final q = PlaceQuestion(
        shown: h.shownIn(const MapShown.year(2023))!,
        view: const MapShown.year(2023),
        today: today,
      );
      return whyNotOfferedLines(
        [offerNotThereYet(q), offerNoLongerThere(q)],
        name: 'Feeder 4',
        kind: GeometryKind.point,
      );
    }

    test('S05-14 AC1: a move on Jan 1 after the year gives S05-10 AC12\'s '
        'line once for both answers, then the closing line once', () {
      expect(
        lines([place('a', null, spot(1)), place('b', day(2024), spot(2))]),
        [
          'Feeder 4 moved on Jan 1, 2024, so 2023 was its last year here.',
          'To change that, use "Where it\'s been".',
        ],
      );
    });

    test('S05-14 AC1: a removal in the year gives a line for each answer, '
        'then the closing line once', () {
      expect(lines([place('a', null, spot(1)), gone('g', day(2023, 6, 2))]), [
        'Feeder 4 was removed on Jun 2, 2023, so it was put in before that.',
        'Feeder 4 is already marked removed from Jun 2, 2023.',
        'To change that, use "Where it\'s been".',
      ]);
    });

    test('S05-14 AC1: both answers offered: no line', () {
      expect(lines([place('a', null, spot(1))]), isEmpty);
    });
  });
}
