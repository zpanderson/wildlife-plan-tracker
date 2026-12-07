// S05-13 AC6, AC7 and AC9: the validations of a change to a place, which
// block, each with its message; the advice, which never blocks (O18); and
// the rules' purity (D2).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_checks.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart'
    show PlaceHistory;

import '../../../support/import_rules.dart';
import '../../../support/placement_helpers.dart';

void main() {
  final today = day(2026, 12, 5);

  group('S05-13 AC6: a date is a real date and not in the future', () {
    test('S05-13 AC6: the messages are those of "Texts and labels"', () {
      expect(futureDateMessage, "Date can't be in the future");
      expect(chooseDateMessage, 'Choose a date');
      expect(chooseTakenDownMessage, 'Choose the date it was taken down');
      expect(
        takenDownAfterSinceMessage,
        'Choose a date after the day it was put in',
      );
      expect(shapeDoesNotMatchMessage, "The shape doesn't match the feature");
      expect(
        onlyPlaceMessage,
        "The only place can't be removed. Delete the feature instead.",
      );
    });

    test('S05-13 AC6: a written date that isn\'t a real date: "Choose a '
        'date"', () {
      for (final text in [
        '',
        '2023-02-30',
        '2023-13-01',
        '2023-2-3',
        '23-02-03',
        '2023-02-03T00:00:00Z',
        'Feb 3, 2023',
        '2023-00-10',
      ]) {
        expect(readWorkDate(text), isNull, reason: text);
        expect(workDateProblem(text, today: today), chooseDateMessage);
      }
      expect(readWorkDate('2024-02-29'), day(2024, 2, 29));
      expect(workDateProblem('2024-02-29', today: today), isNull);
      expect(workDateProblem(null, today: today), isNull);
    });

    test('S05-13 AC6: a date after today: "Date can\'t be in the future"; '
        'today itself is fine', () {
      expect(workDateProblem('2026-12-06', today: today), futureDateMessage);
      expect(workDateProblem('2026-12-05', today: today), isNull);
      expect(futureDateProblem(day(2027), today: today), futureDateMessage);
      expect(
        futureDateProblem(DateTime(2026, 12, 5, 23, 59), today: today),
        isNull,
      );
    });
  });

  group('S05-13 AC6: each answer\'s date is inside its limits', () {
    // Feeder 4 from Jun 14, 2022, moved Mar 3, 2024; on 2023.
    final h = history([
      place('first', day(2022, 6, 14), spot(1)),
      place('moved', day(2024, 3, 3), spot(2)),
    ]);
    final q = PlaceQuestion(
      shown: h.inYear(2023)!,
      view: const MapShown.year(2023),
      today: today,
    );
    final later = offerMovedLater(q) as Offered;

    test('S05-13 AC6: outside, both ends named: "Choose a date from Jan 1, '
        '2024 to Mar 2, 2024"', () {
      for (final date in [day(2023, 12, 31), day(2024, 3, 3), day(2025)]) {
        expect(
          answerDateProblem(PlaceAnswer.movedLater, later, date, today: today),
          'Choose a date from Jan 1, 2024 to Mar 2, 2024',
        );
      }
      for (final date in [day(2024), day(2024, 2, 2), day(2024, 3, 2)]) {
        expect(
          answerDateProblem(PlaceAnswer.movedLater, later, date, today: today),
          isNull,
        );
      }
    });

    test('S05-13 AC6: the last end is today\'s date when the limit is '
        'today', () {
      final only = history([place('only', day(2022, 6, 14), spot(1))]);
      final offer = offerNoLongerThere(
        PlaceQuestion(shown: only.today!, view: MapShown.today, today: today),
      ) as Offered;
      expect(
        answerDateProblem(
          PlaceAnswer.noLongerThere,
          offer,
          day(2022, 6, 14),
          today: today,
        ),
        'Choose a date from Jun 15, 2022 to Dec 5, 2026',
      );
    });

    test('S05-13 AC6: a date in the future gives the future message first', () {
      expect(
        answerDateProblem(
          PlaceAnswer.movedLater,
          later,
          day(2027),
          today: today,
        ),
        futureDateMessage,
      );
      // Limits with no first day end today: outside them is the future.
      expect(
        dateOutsideLimitsMessage(DateLimits(null, today)),
        futureDateMessage,
      );
    });

    test('S05-13 AC6: "No longer there" needs a date; other answers need '
        'one too; "Fix position" has none', () {
      final noLonger = offerNoLongerThere(
        PlaceQuestion(shown: h.today!, view: MapShown.today, today: today),
      ) as Offered;
      expect(
        answerDateProblem(
          PlaceAnswer.noLongerThere,
          noLonger,
          null,
          today: today,
        ),
        chooseTakenDownMessage,
      );
      expect(
        answerDateProblem(PlaceAnswer.movedLater, later, null, today: today),
        chooseDateMessage,
      );
      expect(
        answerDateProblem(PlaceAnswer.fix, const Offered(), null, today: today),
        isNull,
      );
    });
  });

  group('S05-13 AC6: "On the property since" and "Taken down on"', () {
    test('S05-13 AC6: "since" may be blank, and isn\'t in the future', () {
      expect(
        whenThereProblems(
          since: null,
          stillThere: true,
          takenDown: null,
          today: today,
        ),
        (since: null, takenDown: null),
      );
      expect(
        whenThereProblems(
          since: day(2027),
          stillThere: true,
          takenDown: null,
          today: today,
        ).since,
        futureDateMessage,
      );
    });

    test('S05-13 AC6: "Taken down on" needs a date', () {
      expect(
        whenThereProblems(
          since: day(2023),
          stillThere: false,
          takenDown: null,
          today: today,
        ).takenDown,
        chooseTakenDownMessage,
      );
    });

    test('S05-13 AC6: "Taken down on" is after "since": the same day or '
        'earlier is refused, the next day is fine', () {
      for (final takenDown in [day(2023), day(2022, 12, 31)]) {
        expect(
          whenThereProblems(
            since: day(2023),
            stillThere: false,
            takenDown: takenDown,
            today: today,
          ).takenDown,
          takenDownAfterSinceMessage,
        );
      }
      expect(
        whenThereProblems(
          since: day(2023),
          stillThere: false,
          takenDown: day(2023, 1, 2),
          today: today,
        ),
        (since: null, takenDown: null),
      );
      expect(
        whenThereProblems(
          since: day(2023),
          stillThere: false,
          takenDown: day(2027),
          today: today,
        ).takenDown,
        futureDateMessage,
      );
    });

    test('S05-13 AC6 (D05-3): a row\'s new date ("Change date", "On the '
        'property since"): a "not there" row needs one, as "No longer '
        'there" does; a place with a shape may take none ("from the '
        'beginning"); neither takes a day after today', () {
      final down = gone('down', day(2020));
      final shaped = place('a', day(2020), spot(1));
      final unreadable = place('u', day(2020), null, unreadable: 'circle');
      expect(
        placementDateProblem(down, null, today: today),
        chooseTakenDownMessage,
      );
      expect(placementDateProblem(down, day(2019), today: today), isNull);
      expect(placementDateProblem(shaped, null, today: today), isNull);
      expect(placementDateProblem(unreadable, null, today: today), isNull);
      expect(placementDateProblem(down, today, today: today), isNull);
      for (final row in [down, shaped]) {
        expect(
          placementDateProblem(row, day(2026, 12, 6), today: today),
          futureDateMessage,
        );
      }
    });

    test('S05-13 AC6: with "Still there today" on, "Taken down on" isn\'t '
        'checked', () {
      expect(
        whenThereProblems(
          since: day(2023),
          stillThere: true,
          takenDown: day(2020),
          today: today,
        ).takenDown,
        isNull,
      );
    });
  });

  group('S05-13 AC6: a shape passes today\'s rules and has the feature\'s '
      'kind', () {
    test('S05-13 AC6: another kind: "The shape doesn\'t match the '
        'feature"', () {
      expect(
        placementShapeProblem(spot(1), GeometryKind.area),
        shapeDoesNotMatchMessage,
      );
      expect(
        placementShapeProblem(outline(1), GeometryKind.point),
        shapeDoesNotMatchMessage,
      );
    });

    test('S05-13 AC6: a valid point, line and area pass', () {
      expect(placementShapeProblem(spot(1), GeometryKind.point), isNull);
      expect(
        placementShapeProblem(
          LineGeometry([GeoPoint(30, -98), GeoPoint(30.01, -98)]),
          GeometryKind.line,
        ),
        isNull,
      );
      expect(placementShapeProblem(outline(1), GeometryKind.area), isNull);
    });

    test('S05-13 AC6: today\'s messages, unchanged: an area in a line, '
        'crossing edges, and the point limit', () {
      expect(
        placementShapeProblem(
          AreaGeometry.ring([
            GeoPoint(30, -98),
            GeoPoint(30.01, -98),
            GeoPoint(30.02, -98),
          ]),
          GeometryKind.area,
        ),
        areaInALineMessage,
      );
      expect(
        placementShapeProblem(
          AreaGeometry.ring([
            GeoPoint(30, -98),
            GeoPoint(30.01, -97.99),
            GeoPoint(30.01, -98),
            GeoPoint(30, -97.99),
          ]),
          GeometryKind.area,
        ),
        areaEdgesCrossMessage,
      );
      final long = LineGeometry([
        for (var i = 0; i <= maxShapePoints; i++)
          GeoPoint(30 + i / 100000, -98),
      ]);
      expect(
        placementShapeProblem(long, GeometryKind.line),
        tooManyPointsMessage(maxShapePoints + 1),
      );
    });
  });

  group('S05-13 AC6: the last placement with a shape can\'t be removed', () {
    test('S05-13 AC6: the only row with a shape: "The only place can\'t be '
        'removed. Delete the feature instead."', () {
      final rows = [place('a', null, spot(1)), gone('d', day(2023))];
      expect(removePlacementProblem(rows, 'a'), onlyPlaceMessage);
      expect(removePlacementProblem(rows, 'd'), isNull);
    });

    test('S05-13 AC6: with another row with a shape (readable or not), '
        'either can go', () {
      final rows = [
        place('a', null, spot(1)),
        place('b', day(2023), null, unreadable: 'Unknown type'),
      ];
      expect(removePlacementProblem(rows, 'a'), isNull);
      expect(removePlacementProblem(rows, 'b'), isNull);
    });

    test('S05-13 AC6 (QA observation 27, fixed in S05-9\'s batch): a '
        'replaced row with a shape isn\'t another place: the last place '
        'with a shape that counts can\'t be removed while only a replaced '
        'one is left; a replaced row that would count once the other row '
        'is gone is', () {
      final rows = [
        place('a', null, spot(1), order: 1),
        place('moved', day(2025), spot(2), order: 2),
        gone('down', day(2025), order: 3),
      ];
      expect([for (final row in history(rows).replaced) row.id], ['moved']);
      // Without "a", "down" replaces "moved": no place with a shape counts.
      expect(removePlacementProblem(rows, 'a'), onlyPlaceMessage);
      // Without "down", "moved" counts again.
      expect(removePlacementProblem(rows, 'down'), isNull);
      expect(removePlacementProblem(rows, 'moved'), isNull);
      // A "not there" row that replaced the only shape on its date.
      final only = [
        place('first', day(2024), spot(1), order: 1),
        gone('down', day(2024), order: 2),
      ];
      expect(history(only).today, isNull);
      expect(removePlacementProblem(only, 'down'), isNull);
      expect(removePlacementProblem(only, 'first'), onlyPlaceMessage);
    });
  });

  group('S05-13 AC7: advice, which never blocks', () {
    test('S05-13 AC7: an entry dated when a feature it names wasn\'t '
        'there', () {
      final h = history([
        place('a', day(2022, 6, 14), spot(1)),
        gone('d', day(2025, 6, 2)),
      ]);
      expect(
        entryNotThereAdvice(
          featureName: 'Feeder 4',
          entryDate: day(2021, 3, 3),
          history: h,
        ),
        const Advice.note(
          "Feeder 4 wasn't on the map on Mar 3, 2021. The entry keeps it.",
        ),
      );
      expect(
        entryNotThereAdvice(
          featureName: 'Feeder 4',
          entryDate: day(2025, 6, 2),
          history: h,
        )!.text,
        "Feeder 4 wasn't on the map on Jun 2, 2025. The entry keeps it.",
      );
      expect(
        entryNotThereAdvice(
          featureName: 'Feeder 4',
          entryDate: day(2022, 6, 14),
          history: h,
        ),
        isNull,
      );
    });

    test('S05-13 AC7: "It wasn\'t there yet" with entries before its date, '
        'and "No longer there" with entries after it, with their counts', () {
      final entries = [
        day(2022, 3, 1),
        day(2023, 7, 1),
        day(2023, 12, 31),
        day(2024),
        day(2025, 5, 5),
      ];
      expect(entriesOtherSide(PlaceAnswer.notThereYet, day(2024), entries), 3);
      expect(
        entriesOtherSideAdvice(
          answer: PlaceAnswer.notThereYet,
          date: day(2024),
          featureName: 'Feeder 4',
          entryDates: entries,
        ),
        const Advice.note(
          '3 entries before Jan 1, 2024 name Feeder 4. They keep it.',
        ),
      );
      expect(
        entriesOtherSideAdvice(
          answer: PlaceAnswer.noLongerThere,
          date: day(2024),
          featureName: 'Feeder 4',
          entryDates: entries,
        )!.text,
        '2 entries after Jan 1, 2024 name Feeder 4. They keep it.',
      );
      expect(
        entriesOtherSideAdvice(
          answer: PlaceAnswer.noLongerThere,
          date: day(2025),
          featureName: 'Feeder 4',
          entryDates: entries,
        )!.text,
        '1 entry after Jan 1, 2025 names Feeder 4. The entry keeps it.',
      );
      expect(
        entriesOtherSideAdvice(
          answer: PlaceAnswer.noLongerThere,
          date: day(2026),
          featureName: 'Feeder 4',
          entryDates: entries,
        ),
        isNull,
      );
    });

    test('S05-13 AC7: under "It moved", "It moved later" and "Fix '
        'position", how many entries in the changed dates will show it '
        'at the new place', () {
      final dates = ChangedDates(
        first: day(2022, 6, 14),
        last: day(2023, 12, 31),
        maps: const MapYears(first: 2022, last: 2023, today: false),
      );
      final entries = [
        day(2022, 6, 13),
        day(2022, 6, 14),
        day(2023, 5, 5),
        day(2023, 12, 31),
        day(2024),
      ];
      expect(entriesInDates(dates, entries), 3);
      expect(
        entriesFollowAdvice(
          featureName: 'Feeder 4',
          kind: GeometryKind.point,
          dates: dates,
          entryDates: entries,
        ),
        const Advice.note(
          '3 entries from these dates will show Feeder 4 here.',
        ),
      );
      expect(
        entriesFollowAdvice(
          featureName: 'Feeder 4',
          kind: GeometryKind.point,
          dates: dates,
          entryDates: [day(2023)],
        )!.text,
        '1 entry from these dates will show Feeder 4 here.',
      );
      expect(
        entriesFollowAdvice(
          featureName: 'Food plot 2',
          kind: GeometryKind.area,
          dates: dates,
          entryDates: entries,
        )!.text,
        '3 entries from these dates will show Food plot 2 with this shape.',
      );
      expect(
        entriesFollowAdvice(
          featureName: 'Feeder 4',
          kind: GeometryKind.point,
          dates: dates,
          entryDates: [day(2024)],
        ),
        isNull,
      );
    });

    test('S05-13 AC7: a date that equals another place\'s', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        place('c', day(2024, 3, 3), spot(3)),
      ]);
      expect(
        dateOrderAdvice(history: h, id: 'c', date: day(2022, 6, 14)),
        const Advice.note(
          'Another place has the same date. One of the two will show as '
          'replaced.',
        ),
      );
      // "From the beginning" equals the first place's.
      expect(
        dateOrderAdvice(history: h, id: 'b', date: null)!.text,
        'Another place has the same date. One of the two will show as '
        'replaced.',
      );
    });

    test('S05-13 AC7: a date that passes another place\'s, earlier: "That '
        'is before the place from Jun 14, 2022, so the order of places '
        'changes."', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        place('c', day(2024, 3, 3), spot(3)),
      ]);
      expect(
        dateOrderAdvice(history: h, id: 'c', date: day(2021)),
        const Advice.note(
          'That is before the place from Jun 14, 2022, so the order of '
          'places changes.',
        ),
      );
    });

    test('S05-13 AC7: passing later ("On the property since" after a later '
        'place) names the place passed with "after"', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        place('c', day(2024, 3, 3), spot(3)),
      ]);
      expect(
        dateOrderAdvice(history: h, id: 'a', date: day(2025))!.text,
        'That is after the place from Mar 3, 2024, so the order of places '
        'changes.',
      );
    });

    test('S05-13 AC7: a date that keeps the order gives no advice', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        place('c', day(2024, 3, 3), spot(3)),
      ]);
      expect(dateOrderAdvice(history: h, id: 'b', date: day(2023)), isNull);
      expect(dateOrderAdvice(history: h, id: 'c', date: day(2026)), isNull);
      expect(dateOrderAdvice(history: h, id: 'a', date: day(2020)), isNull);
    });

    test('S05-13 AC7: a past year\'s "Add" whose dates keep it off the year '
        'shown', () {
      expect(
        addOffYearAdvice(
          year: 2023,
          since: day(2024),
          takenDown: null,
          today: today,
        ),
        const Advice.note("With these dates it won't be on the 2023 map."),
      );
      expect(
        addOffYearAdvice(
          year: 2023,
          since: null,
          takenDown: day(2023),
          today: today,
        )!.text,
        "With these dates it won't be on the 2023 map.",
      );
      expect(
        addOffYearAdvice(
          year: 2023,
          since: day(2023),
          takenDown: day(2024),
          today: today,
        ),
        isNull,
      );
      expect(
        addOffYearAdvice(
          year: 2023,
          since: day(2023, 12, 31),
          takenDown: null,
          today: today,
        ),
        isNull,
      );
    });

    test('S05-13 AC7 (O18): advice is a note: it never blocks, and nothing '
        'it says is a validation', () {
      final advice = entryNotThereAdvice(
        featureName: 'Feeder 4',
        entryDate: day(2021),
        history: history([place('a', day(2022), spot(1))]),
      )!;
      expect(advice.kind, AdviceKind.note);
      expect(advice.level, AdviceLevel.info);
    });
  });

  group('S05-13 AC9: the rules stay pure and read no clock', () {
    test('S05-13 AC9: placement_changes.dart, placement_checks.dart and '
        'placement_texts.dart import nothing from outside core/domain/, no '
        'Flutter or Drift, and call no clock or time zone', () {
      for (final path in [
        'core/domain/map/placement_changes.dart',
        'core/domain/map/placement_checks.dart',
        'core/domain/map/placement_texts.dart',
      ]) {
        final source = File('lib/$path').readAsStringSync();
        expect(domainViolations(path, source), isEmpty, reason: path);
      }
    });

    test('S05-13 AC9: today is a parameter: the same question asked with '
        'another today gives that today\'s limits', () {
      final h = history([place('only', null, spot(1))]);
      for (final now in [day(2024, 2, 29), day(2031, 7, 4)]) {
        final offer = offerMoved(
          PlaceQuestion(shown: h.today!, view: MapShown.today, today: now),
        );
        expect(offer, Offered(defaultDate: now, limits: DateLimits(null, now)));
      }
    });
  });

  group('S05-5 AC9: "On the property since" past a "not there" row names '
      'the removal', () {
    String? advice(PlaceHistory h, String id, DateTime? date) =>
        dateOrderAdvice(history: h, id: id, date: date)?.text;

    test('S05-5 AC9: moved later past a "not there" row: "That is after the '
        'removal on Jun 2, 2025, so the order of places changes."', () {
      final h = history([
        place('a', null, spot(1)),
        gone('gone', day(2025, 6, 2)),
      ]);
      expect(
        advice(h, 'a', day(2026)),
        'That is after the removal on Jun 2, 2025, so the order of places '
        'changes.',
      );
    });

    test('S05-5 AC9: moved earlier past a "not there" row: "That is before '
        'the removal on Mar 1, 2023, so the order of places changes."', () {
      final h = history([
        place('a', null, spot(1)),
        gone('gone', day(2023, 3, 1)),
        place('c', day(2024), spot(3)),
      ]);
      expect(
        advice(h, 'c', day(2022)),
        'That is before the removal on Mar 1, 2023, so the order of places '
        'changes.',
      );
    });

    test('S05-5 AC9: past a place it reads as built: "That is after the '
        'place from Mar 3, 2024, so the order of places changes."', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2024, 3, 3), spot(2)),
        gone('gone', day(2025, 6, 2)),
      ]);
      expect(
        advice(h, 'a', day(2024, 6)),
        'That is after the place from Mar 3, 2024, so the order of places '
        'changes.',
      );
      // Past both, the row it now follows is the removal.
      expect(
        advice(h, 'a', day(2026)),
        'That is after the removal on Jun 2, 2025, so the order of places '
        'changes.',
      );
    });

    test('S05-5 AC9: moving earlier past a removal and a place names the '
        'first passed, whichever it is', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        gone('gone', day(2023, 3, 1)),
        place('d', day(2024), spot(4)),
      ]);
      expect(
        advice(h, 'd', day(2021)),
        'That is before the place from Jun 14, 2022, so the order of places '
        'changes.',
      );
      expect(
        advice(h, 'd', day(2022, 12)),
        'That is before the removal on Mar 1, 2023, so the order of places '
        'changes.',
      );
    });

    test('S05-5 AC9: of a replaced row and the row that counts on one date, '
        'the one that counts is named', () {
      // A place and a later "not there" row share Jun 2, 2025: the "not
      // there" row counts, so it is the removal.
      final removal = history([
        place('a', null, spot(1)),
        place('same', day(2025, 6, 2), spot(2), order: 1),
        gone('gone', day(2025, 6, 2), order: 2),
      ]);
      expect(
        advice(removal, 'a', day(2026)),
        'That is after the removal on Jun 2, 2025, so the order of places '
        'changes.',
      );
      // The other way round, the place counts.
      final placed = history([
        place('a', null, spot(1)),
        gone('gone', day(2025, 6, 2), order: 1),
        place('same', day(2025, 6, 2), spot(2), order: 2),
      ]);
      expect(
        advice(placed, 'a', day(2026)),
        'That is after the place from Jun 2, 2025, so the order of places '
        'changes.',
      );
    });
  });
}
