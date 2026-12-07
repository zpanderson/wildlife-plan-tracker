// QA S05-13 (round 4): the validations and advice of a change, word for
// word against `sprint-05.md`'s "Texts and labels" (design 6.3 and 6.11):
// written dates that aren't real, the limits' message with today's date,
// "Taken down on" on the day it was put in, singular advice (reading 5),
// "after" (reading 4), an entry on the removal date, and (round 5) local
// dates in any time zone (D05-2). (Its "(as built, observation 27)" test
// went on 2026-12-06: S05-9's batch fixed it, T3.)
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_checks.dart';

import '../../../support/placement_helpers.dart';

final _today = day(2026, 12, 6);

void main() {
  group('QA S05-13 (round 4): validations', () {
    test('QA S05-13 AC6: a written date that isn\'t a real date or isn\'t '
        'a date\'s shape: "Choose a date"; today passes; tomorrow: "Date '
        'can\'t be in the future"', () {
      for (final text in [
        '2026-02-30',
        '2026-13-01',
        '9999-99-99',
        '2023-02-29',
        '',
        '2026-2-3',
        'Jan 1, 2026',
      ]) {
        expect(
          workDateProblem(text, today: _today),
          'Choose a date',
          reason: text,
        );
      }
      expect(workDateProblem('2024-02-29', today: _today), isNull);
      expect(workDateProblem('2026-12-06', today: _today), isNull);
      expect(
        workDateProblem('2026-12-07', today: _today),
        "Date can't be in the future",
      );
      expect(workDateProblem(null, today: _today), isNull);
    });

    test('QA S05-13 AC6: a date outside "No longer there"\'s limits on '
        'today\'s map names both ends, the last today\'s date', () {
      final h = history([place('a', day(2024, 3, 3), spot(1))]);
      final q = PlaceQuestion(
        shown: h.today!,
        view: MapShown.today,
        today: _today,
      );
      final offer = offerNoLongerThere(q) as Offered;
      expect(
        answerDateProblem(
          PlaceAnswer.noLongerThere,
          offer,
          day(2024, 3, 3),
          today: _today,
        ),
        'Choose a date from Mar 4, 2024 to Dec 6, 2026',
      );
      expect(
        answerDateProblem(
          PlaceAnswer.noLongerThere,
          offer,
          null,
          today: _today,
        ),
        'Choose the date it was taken down',
      );
      expect(
        answerDateProblem(
          PlaceAnswer.back,
          const Offered(),
          null,
          today: _today,
        ),
        isNull,
      );
    });

    test('QA S05-13 AC6: "Taken down on" the day it was put in, or before '
        'it: "Choose a date after the day it was put in"; a future "Taken '
        'down on" gives the future message first', () {
      for (final takenDown in [day(2023), day(2022, 12, 31)]) {
        expect(
          whenThereProblems(
            since: day(2023),
            stillThere: false,
            takenDown: takenDown,
            today: _today,
          ).takenDown,
          'Choose a date after the day it was put in',
        );
      }
      expect(
        whenThereProblems(
          since: day(2023),
          stillThere: false,
          takenDown: day(2027),
          today: _today,
        ).takenDown,
        "Date can't be in the future",
      );
      expect(
        whenThereProblems(
          since: day(2027),
          stillThere: true,
          takenDown: null,
          today: _today,
        ),
        (since: "Date can't be in the future", takenDown: null),
      );
    });

    test('QA S05-13 AC6: a shape of the feature\'s kind passes; another '
        'kind: "The shape doesn\'t match the feature"', () {
      expect(placementShapeProblem(spot(1), GeometryKind.point), isNull);
      expect(placementShapeProblem(outline(1), GeometryKind.area), isNull);
      expect(
        placementShapeProblem(outline(1), GeometryKind.point),
        "The shape doesn't match the feature",
      );
      expect(
        placementShapeProblem(spot(1), GeometryKind.line),
        "The shape doesn't match the feature",
      );
    });
  });

  group('QA S05-13 (round 5): dates read by their own fields (D2)', () {
    // D05-2: whenThereProblems read "Taken down on" by its own fields
    // (calendarDate) and compared it with "since" as an instant, so a
    // local "since" in a zone ahead of UTC (its midnight before UTC's)
    // let "Taken down on" equal it. Fixed on 2026-12-06 (S05-9's D05-2
    // and D05-3 batch): "since" is read by its own fields too. It passes
    // in UTC, US Central time (CI's two zones) and TZ=Australia/Sydney,
    // where it failed before the fix.
    test('QA S05-13 AC6 (round 5, D05-2): local dates, as a form gives '
        'them: "Taken down on" the day "since" says is refused and the day '
        'after passes, in any time zone', () {
      final since = DateTime(2024, 3, 1);
      final zone = 'offset ${since.timeZoneOffset}';
      expect(
        whenThereProblems(
          since: since,
          stillThere: false,
          takenDown: DateTime(2024, 3, 1),
          today: _today,
        ).takenDown,
        'Choose a date after the day it was put in',
        reason: zone,
      );
      expect(
        whenThereProblems(
          since: since,
          stillThere: false,
          takenDown: DateTime(2024, 3, 2),
          today: _today,
        ).takenDown,
        isNull,
        reason: zone,
      );
    });
  });

  group('QA S05-13 (round 4): advice', () {
    test('QA S05-13 AC7 (reading 5): one entry on the other side of the '
        'date: "1 entry before Jan 1, 2024 names Feeder 4. The entry keeps '
        'it."; three: the plural', () {
      expect(
        entriesOtherSideAdvice(
          answer: PlaceAnswer.notThereYet,
          date: day(2024),
          featureName: 'Feeder 4',
          entryDates: [day(2023, 12, 31), day(2024)],
        ),
        const Advice.note(
          '1 entry before Jan 1, 2024 names Feeder 4. The entry keeps it.',
        ),
      );
      expect(
        entriesOtherSideAdvice(
          answer: PlaceAnswer.noLongerThere,
          date: day(2024),
          featureName: 'Feeder 4',
          entryDates: [day(2024), day(2024, 5, 1), day(2025), day(2023)],
        )!.text,
        '3 entries after Jan 1, 2024 name Feeder 4. They keep it.',
      );
    });

    test('QA S05-13 AC7: "No longer there" counts an entry on its own date '
        'as "after" (the feature is off the map that day); "It wasn\'t '
        'there yet" doesn\'t count one on its date', () {
      expect(
        entriesOtherSide(PlaceAnswer.noLongerThere, day(2024), [day(2024)]),
        1,
      );
      expect(
        entriesOtherSide(PlaceAnswer.notThereYet, day(2024), [day(2024)]),
        0,
      );
      expect(entriesOtherSide(PlaceAnswer.fix, day(2024), [day(2020)]), 0);
    });

    test('QA S05-13 AC7: under "It changed later" for a line, one entry in '
        'the dates: "1 entry from these dates will show North fence with '
        'this shape."; none: no line', () {
      final dates = ChangedDates(
        first: day(2022, 6, 14),
        last: day(2023, 12, 31),
        maps: const MapYears(first: 2022, last: 2023, today: false),
      );
      expect(
        entriesFollowAdvice(
          featureName: 'North fence',
          kind: GeometryKind.line,
          dates: dates,
          entryDates: [day(2022, 6, 13), day(2023, 12, 31), day(2024)],
        ),
        const Advice.note(
          '1 entry from these dates will show North fence with this shape.',
        ),
      );
      expect(
        entriesFollowAdvice(
          featureName: 'North fence',
          kind: GeometryKind.line,
          dates: dates,
          entryDates: [day(2024)],
        ),
        isNull,
      );
    });

    test('QA S05-13 AC7: an entry on a day the feature wasn\'t there: '
        '"Feeder 4 wasn\'t on the map on Mar 3, 2021. The entry keeps it."; '
        'on its first day and on the day before its removal, none', () {
      final h = history([
        place('a', day(2022, 6, 14), spot(1)),
        gone('b', day(2025, 6, 2)),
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
      for (final date in [day(2022, 6, 14), day(2025, 6, 1)]) {
        expect(
          entryNotThereAdvice(
            featureName: 'Feeder 4',
            entryDate: date,
            history: h,
          ),
          isNull,
        );
      }
      expect(
        entryNotThereAdvice(
          featureName: 'Feeder 4',
          entryDate: day(2025, 6, 2),
          history: h,
        )!.text,
        "Feeder 4 wasn't on the map on Jun 2, 2025. The entry keeps it.",
      );
    });

    test('QA S05-13 AC7 (reading 4): passing several later places names the '
        'last one passed, with "after"; passing several earlier ones names '
        'the first, with "before"', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        place('c', day(2024, 3, 3), spot(3)),
        place('d', day(2025, 8, 1), spot(4)),
      ]);
      expect(
        dateOrderAdvice(history: h, id: 'b', date: day(2026))!.text,
        'That is after the place from Aug 1, 2025, so the order of places '
        'changes.',
      );
      expect(
        dateOrderAdvice(history: h, id: 'd', date: day(2020))!.text,
        'That is before the place from Jun 14, 2022, so the order of places '
        'changes.',
      );
      // Earlier, but still after the place from the beginning: no advice.
      expect(dateOrderAdvice(history: h, id: 'b', date: day(2021)), isNull);
    });

    // Changed on 2026-12-06 by S05-5 AC9 (QA observation 22): a "not
    // there" row isn't a place, so the advice names it as the removal. Was
    // "… a "not there" row passed is named "the place from" its date",
    // expecting "That is after the place from Jun 2, 2025, …".
    test('QA S05-13 AC7 (observation 22), S05-5 AC9: a "not there" row '
        'passed is named "the removal on" its date', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
        gone('c', day(2025, 6, 2)),
      ]);
      expect(
        dateOrderAdvice(history: h, id: 'b', date: day(2026))!.text,
        'That is after the removal on Jun 2, 2025, so the order of places '
        'changes.',
      );
    });

    test('QA S05-13 AC7: a past year\'s "Add" kept off the year by its '
        'dates: since after the year, or taken down by Jan 1 of it', () {
      const text = "With these dates it won't be on the 2023 map.";
      expect(
        addOffYearAdvice(
          year: 2023,
          since: day(2024),
          takenDown: null,
          today: _today,
        )!.text,
        text,
      );
      expect(
        addOffYearAdvice(
          year: 2023,
          since: day(2020),
          takenDown: day(2023),
          today: _today,
        )!.text,
        text,
      );
      for (final (since, takenDown) in [
        (day(2023, 12, 31), null),
        (null, day(2023, 1, 2)),
        (day(2020), day(2024)),
      ]) {
        expect(
          addOffYearAdvice(
            year: 2023,
            since: since,
            takenDown: takenDown,
            today: _today,
          ),
          isNull,
          reason: '$since to $takenDown',
        );
      }
    });
  });
}
