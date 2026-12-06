// QA S05-13 (round 4): the texts of a change, built end to end from real
// histories, offers and dates and checked word for word against
// `sprint-05.md`'s "Texts and labels" (design 6.1 and 6.11): the lines when
// an answer isn't offered (AC3), the dated sentence and the maps that
// change for each answer (AC8), and the boundary's "Add" (AC2).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

final _today = day(2026, 12, 5);
const _feeder = FeatureSubject('Feeder 4', GeometryKind.point);
const _closing = 'To change that, use "Where it\'s been".';

PlaceQuestion _ask(PlaceHistory h, MapShown view) =>
    PlaceQuestion(shown: h.shownIn(view)!, view: view, today: _today);

List<String> _lines(PlaceQuestion q, String name, GeometryKind kind) =>
    whyNotOfferedLines(
      [for (final answer in PlaceAnswer.values) offerFor(answer, q)],
      name: name,
      kind: kind,
    );

void main() {
  group('QA S05-13 (round 4): the lines when an answer isn\'t offered', () {
    test('QA S05-13 AC3: removed on Jun 2, 2023, on the 2023 map: "It moved '
        'later", "It wasn\'t there yet" and "No longer there" each give '
        'their line, then the closing line once', () {
      final h = history([
        place('a', null, spot(1)),
        gone('b', day(2023, 6, 2)),
      ]);
      expect(
        _lines(
          _ask(h, const MapShown.year(2023)),
          'Feeder 4',
          GeometryKind.point,
        ),
        [
          "Feeder 4 was removed on Jun 2, 2023, so it didn't move after that.",
          'Feeder 4 was removed on Jun 2, 2023, so it was put in before that.',
          'Feeder 4 is already marked removed from Jun 2, 2023.',
          _closing,
        ],
      );
    });

    test('QA S05-13 AC3: for a line or an area "moved" reads "changed", in '
        'both lines that have it', () {
      final removed = history([
        place('a', null, outline(1)),
        gone('b', day(2023, 6, 2)),
      ]);
      expect(
        _lines(
          _ask(removed, const MapShown.year(2023)),
          'Food plot 2',
          GeometryKind.area,
        ).first,
        "Food plot 2 was removed on Jun 2, 2023, so it didn't change after "
        'that.',
      );
      final moved = history([
        place('a', day(2022, 6, 14), outline(1)),
        place('b', day(2024, 3, 3), outline(2)),
      ]);
      expect(
        _lines(
          _ask(moved, const MapShown.year(2023)),
          'Food plot 2',
          GeometryKind.area,
        ),
        [
          'Food plot 2 changed on Mar 3, 2024, so it was still there after '
              '2023.',
          _closing,
        ],
      );
    });

    test('QA S05-13 AC3: a place that isn\'t the first: "Feeder 4 was '
        'somewhere else before Jun 14, 2022, so it was already on the '
        'map."', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2022, 6, 14), spot(2)),
      ]);
      expect(
        _lines(
          _ask(h, const MapShown.year(2023)),
          'Feeder 4',
          GeometryKind.point,
        ),
        [
          'Feeder 4 was somewhere else before Jun 14, 2022, so it was already '
              'on the map.',
          _closing,
        ],
      );
    });

    test('QA S05-13 AC3 (reading 7): on a date and on the current year only '
        '"already marked removed" is given; a later move gives no line '
        'there', () {
      final h = history([
        place('a', null, spot(1)),
        place('b', day(2024, 3, 3), spot(2)),
        gone('c', day(2026, 6, 2)),
      ]);
      expect(
        _lines(
          _ask(h, MapShown.on(day(2023, 2, 3))),
          'Feeder 4',
          GeometryKind.point,
        ),
        isEmpty,
      );
      for (final view in [MapShown.on(day(2026, 3, 1)), MapShown.year(2026)]) {
        expect(_lines(_ask(h, view), 'Feeder 4', GeometryKind.point), [
          'Feeder 4 is already marked removed from Jun 2, 2026.',
          _closing,
        ], reason: '$view');
      }
    });
  });

  group('QA S05-13 (round 4): each answer\'s sentence and maps', () {
    // Feeder 4: from the beginning; moved Mar 3, 2024; until today.
    final h = history([
      place('a', null, spot(1)),
      place('b', day(2024, 3, 3), spot(2)),
    ]);
    // Feeder 4: from Jun 14, 2022; moved Mar 3, 2024.
    final dated = history([
      place('a', day(2022, 6, 14), spot(1)),
      place('b', day(2024, 3, 3), spot(2)),
    ]);

    String sentence(
      PlaceHistory h,
      MapShown view,
      PlaceAnswer answer, [
      DateTime? date,
    ]) {
      final dates = changedDates(_ask(h, view), answer, date: date);
      return '${changesSentence(_feeder, dates)} '
          '${mapsThatChangeLine(dates.maps)}';
    }

    test('QA S05-13 AC8: "It moved later" on 2023, Jan 1, 2024: "up to Dec '
        '31, 2023", or "from Jun 14, 2022 to Dec 31, 2023" with a first '
        'day', () {
      expect(
        sentence(
          h,
          const MapShown.year(2023),
          PlaceAnswer.movedLater,
          day(2024),
        ),
        'This changes where Feeder 4 was up to Dec 31, 2023. Maps that '
        'change: 2023 and earlier.',
      );
      expect(
        sentence(
          dated,
          const MapShown.year(2023),
          PlaceAnswer.movedLater,
          day(2024),
        ),
        'This changes where Feeder 4 was from Jun 14, 2022 to Dec 31, 2023. '
        'Maps that change: 2022 to 2023.',
      );
    });

    test('QA S05-13 AC8: "Fix position" on today\'s place, from Mar 3, '
        '2024: until today, today\'s map too', () {
      expect(
        sentence(h, MapShown.today, PlaceAnswer.fix),
        'This changes where Feeder 4 was from Mar 3, 2024 until today. '
        "Today's map changes too. Maps that change: 2024 to 2026, and "
        "today's.",
      );
    });

    test('QA S05-13 AC5, AC8: "It wasn\'t there yet" on 2023, Jan 1, 2024: '
        'it comes off 2023 and earlier ones (design 6.1)', () {
      final only = history([place('a', null, spot(1))]);
      expect(
        sentence(
          only,
          const MapShown.year(2023),
          PlaceAnswer.notThereYet,
          day(2024),
        ),
        'This changes where Feeder 4 was up to Dec 31, 2023. Maps that '
        'change: 2023 and earlier.',
      );
    });

    test('QA S05-13 AC5, AC8: "No longer there" on 2023, Jan 1, 2023: it '
        'comes off 2023 and every later one, today\'s included', () {
      final only = history([place('a', null, spot(1))]);
      final dates = changedDates(
        _ask(only, const MapShown.year(2023)),
        PlaceAnswer.noLongerThere,
        date: day(2023),
      );
      expect(
        mapsThatChangeLine(dates.maps),
        "Maps that change: 2023 to 2026, and today's.",
      );
      expect(dates.first, day(2023));
      expect(dates.includesToday, isTrue);
    });

    test('QA S05-13 AC5, AC8 (design 6.1): "It\'s back" today after a '
        'removal in 2025 changes 2026 and today\'s, and leaves 2025', () {
      final removed = history([
        place('a', null, spot(1)),
        gone('b', day(2025, 6, 2)),
      ]);
      final dates = changedDates(
        _ask(removed, const MapShown.year(2025)),
        PlaceAnswer.back,
        date: _today,
      );
      expect(
        mapsThatChangeLine(dates.maps),
        "Maps that change: 2026, and today's.",
      );
      expect(dates.maps.contains(2025), isFalse);
    });

    test('QA S05-13 AC8: a very long name and one with quotes go in as they '
        'are', () {
      final name = 'Feeder "${'N' * 120}" ✓';
      final dates = changedDates(_ask(h, MapShown.today), PlaceAnswer.fix);
      expect(
        changesSentence(FeatureSubject(name, GeometryKind.point), dates),
        startsWith('This changes where $name was from Mar 3, 2024'),
      );
    });
  });

  group('QA S05-13 (round 4): the boundary\'s "Add to the 2023 map?"', () {
    String line(PlaceHistory h) {
      final add = offerYearAdd(h, const MapShown.year(2023), _today)!;
      return mapsThatChangeLine(yearAddDates(h, add, _today).maps);
    }

    test('QA S05-13 AC2: no boundary at all: every year and today\'s', () {
      expect(line(history([])), "Maps that change: every year, and today's.");
    });

    test('QA S05-13 AC2: an outline that begins on Jan 1, 2024: up to Dec '
        '31, 2023, "the maps of 2023 and earlier"', () {
      final h = history([boundaryRow('b', day(2024), outline(1))]);
      final add = offerYearAdd(h, const MapShown.year(2023), _today)!;
      expect(add.from, isNull);
      expect(yearAddDates(h, add, _today).last, day(2023, 12, 31));
      expect(line(h), 'Maps that change: 2023 and earlier.');
    });

    test('QA S05-13 AC2: removed before 2023: from Jan 1, 2023 until today, '
        '"the maps of 2023 to 2026, and today\'s"', () {
      final h = history([
        boundaryRow('a', null, outline(1)),
        boundaryRow('b', day(2022, 6, 1), null),
      ]);
      final add = offerYearAdd(h, const MapShown.year(2023), _today)!;
      expect(add.from, day(2023));
      expect(line(h), "Maps that change: 2023 to 2026, and today's.");
    });
  });
}
