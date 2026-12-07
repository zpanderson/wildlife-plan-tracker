// S05-8: the property boundary's boxes (`core/domain/map/boundary_changes
// .dart`): their texts as "Texts and labels" gives them (AC1, AC2, AC5),
// the line of "Add to the 2023 map?" (AC5), and which changes alter
// today's boundary, for the acreage offer (AC4); the lines that say why an
// answer isn't offered (AC11, 2026-12-07). Today is Dec 5, 2026.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

void main() {
  final today = day(2026, 12, 5);

  /// The question about [rows]' outline on [view].
  PlaceQuestion question(
    List<Placement> rows,
    MapShown view, {
    DateTime? addedOn,
  }) {
    final h = history(rows);
    return PlaceQuestion(
      shown: h.shownIn(view)!,
      view: view,
      today: today,
      addedOn: addedOn,
    );
  }

  group('S05-8 AC1, AC2, AC5: the texts of "Texts and labels"', () {
    test('S05-8 AC1: "Save the new property boundary?", "The property '
        'changed" with "From today. Earlier dates keep the old boundary." '
        '(the date chosen after "Change date"), and "Fix the outline" with '
        '"It was always this shape."', () {
      expect(BoundaryBoxTexts.saveTitle, 'Save the new property boundary?');
      expect(BoundaryBoxTexts.propertyChanged, 'The property changed');
      expect(
        BoundaryBoxTexts.propertyChangedLine(today, today: today),
        'From today. Earlier dates keep the old boundary.',
      );
      expect(
        BoundaryBoxTexts.propertyChangedLine(day(2026, 11, 20), today: today),
        'From Nov 20, 2026. Earlier dates keep the old boundary.',
      );
      expect(BoundaryBoxTexts.fixOutline, 'Fix the outline');
      expect(BoundaryBoxTexts.fixLine, 'It was always this shape.');
    });

    test('S05-8 AC2: "Delete the property boundary?" (today\'s), "No '
        'boundary from" with "From today. Earlier dates keep the '
        'boundary.", "Remove it from every year" with "It was a mistake. It '
        'goes from every year.", and today\'s "Total acres stays as it '
        'is."', () {
      expect(BoundaryBoxTexts.deleteTitle, 'Delete the property boundary?');
      expect(BoundaryBoxTexts.noBoundaryFrom, 'No boundary from');
      expect(
        BoundaryBoxTexts.noBoundaryFromLine(today, today: today),
        'From today. Earlier dates keep the boundary.',
      );
      expect(
        BoundaryBoxTexts.noBoundaryFromLine(day(2026, 11, 20), today: today),
        'From Nov 20, 2026. Earlier dates keep the boundary.',
      );
      expect(BoundaryBoxTexts.removeFromEveryYear, 'Remove it from every year');
      expect(
        BoundaryBoxTexts.removeFromEveryYearLine,
        'It was a mistake. It goes from every year.',
      );
      expect(BoundaryBoxTexts.totalAcresStays, 'Total acres stays as it is.');
    });

    test('S05-8 AC5: a past year\'s lines: "It changed later", "No boundary '
        'yet", "No boundary from", "Add to the 2023 map?"', () {
      expect(BoundaryBoxTexts.changedLater, 'It changed later');
      expect(
        BoundaryBoxTexts.changedLaterLine(day(2024)),
        'The property had this boundary until it changed on Jan 1, 2024.',
      );
      expect(BoundaryBoxTexts.noBoundaryYet, 'No boundary yet');
      expect(
        BoundaryBoxTexts.noBoundaryYetLine(day(2024)),
        'The property had no boundary until Jan 1, 2024.',
      );
      expect(
        BoundaryBoxTexts.noBoundaryYetSecondLine(2023, day(2024)),
        'It comes off the 2023 map and earlier ones. From Jan 1, 2024 '
        'nothing changes.',
      );
      expect(
        BoundaryBoxTexts.noBoundaryFromPastLine(day(2023)),
        'The property had no boundary from Jan 1, 2023.',
      );
      expect(BoundaryBoxTexts.yearAddTitle(2023), 'Add to the 2023 map?');
      expect(BoundaryBoxTexts.add, 'Add');
      expect(BoundaryBoxTexts.cancel, 'Cancel');
    });

    test('S05-8 AC5: "It changed later"\'s second line is S05-13\'s, for '
        'the boundary: "This changes the property boundary up to Dec 31, '
        '2023. From Jan 1, 2024 nothing changes."', () {
      final q = question([boundaryRow('b', null, outline(1))], _y2023);
      final dates = changedDates(q, PlaceAnswer.movedLater, date: day(2024));
      expect(
        laterUnchangedSentence(const BoundarySubject(), dates, from: day(2024)),
        'This changes the property boundary up to Dec 31, 2023. From Jan 1, '
        '2024 nothing changes.',
      );
      expect(
        mapsThatChangeLine(dates.maps),
        'Maps that change: 2023 and '
        'earlier.',
      );
    });

    test(
      'S05-8 AC5 (S05-14 AC8, QA observation 29): "No boundary from"\'s '
      'second line names the first year whose map changes: Jan 1, 2023 '
      'on the 2023 map, Jun 2, 2023, and a date after Jan 1 of this year',
      () {
        final q = question([boundaryRow('b', null, outline(1))], _y2023);
        String second(DateTime date) => noLongerThereSecondLine(
          changedDates(q, PlaceAnswer.noLongerThere, date: date).maps,
        );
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
          second(day(2026, 3, 1)),
          "It comes off today's map. Earlier maps keep it.",
        );
      },
    );
  });

  group('S05-8 AC5: "Add to the 2023 map?" for the boundary names its '
      'dates and maps', () {
    String line(List<Placement> rows) {
      final h = history(rows);
      final add = offerYearAdd(h, _y2023, today)!;
      return boundaryYearAddLine(yearAddDates(h, add, today));
    }

    test('S05-8 AC5: no boundary in any year: "in every year, today\'s '
        'included"', () {
      expect(
        line(const []),
        "The boundary will be on the map in every year, today's included.",
      );
    });

    test('S05-8 AC5: the first outline begins later: "up to Dec 31, 2023: '
        'the maps of 2023 and earlier."', () {
      expect(
        line([boundaryRow('b', day(2024), outline(1))]),
        'The boundary will be on the map up to Dec 31, 2023: the maps of '
        '2023 and earlier.',
      );
    });

    test('S05-8 AC5: removed before: "from Jan 1, 2023 until today: the '
        'maps of 2023 to 2026, and today\'s."', () {
      expect(
        line([
          boundaryRow('b', null, outline(1)),
          boundaryRow('none', day(2022, 6, 1), null, order: 1),
        ]),
        'The boundary will be on the map from Jan 1, 2023 until today: the '
        "maps of 2023 to 2026, and today's.",
      );
    });

    test('S05-8 AC5: removed before and drawn again later: "from Jan 1, '
        '2023 to Dec 31, 2024: the maps of 2023 to 2024."; one year: "the '
        '2023 map only."', () {
      expect(
        line([
          boundaryRow('b', null, outline(1)),
          boundaryRow('none', day(2022, 6, 1), null, order: 1),
          boundaryRow('again', day(2025), outline(2), order: 2),
        ]),
        'The boundary will be on the map from Jan 1, 2023 to Dec 31, 2024: '
        'the maps of 2023 to 2024.',
      );
      expect(
        line([
          boundaryRow('b', null, outline(1)),
          boundaryRow('none', day(2022, 6, 1), null, order: 1),
          boundaryRow('again', day(2024), outline(2), order: 2),
        ]),
        'The boundary will be on the map from Jan 1, 2023 to Dec 31, 2023: '
        'the 2023 map only.',
      );
    });
  });

  group("S05-8 AC4: which changes alter today's boundary", () {
    final rows = [
      boundaryRow('b', null, outline(1)),
      boundaryRow('now', day(2024), outline(2), order: 1),
    ];

    test('S05-8 AC4: "The property changed" and today\'s "Fix the outline" '
        'do', () {
      final q = question(rows, MapShown.today);
      expect(
        changesTodaysBoundary(q, PlaceAnswer.moved, date: day(2026, 11, 1)),
        isTrue,
      );
      expect(changesTodaysBoundary(q, PlaceAnswer.fix), isTrue);
    });

    test('S05-8 AC4: on a past year, "It changed later" doesn\'t, and "Fix '
        'the outline" does only when the outline shown holds until today', () {
      final before = question(rows, _y2023);
      expect(changesTodaysBoundary(before, PlaceAnswer.fix), isFalse);
      expect(
        changesTodaysBoundary(
          before,
          PlaceAnswer.movedLater,
          date: day(2023, 7, 1),
        ),
        isFalse,
      );
      final held = question([boundaryRow('b', null, outline(1))], _y2023);
      expect(changesTodaysBoundary(held, PlaceAnswer.fix), isTrue);
      expect(
        changesTodaysBoundary(held, PlaceAnswer.movedLater, date: day(2024)),
        isFalse,
      );
    });
  });

  group('S05-8 AC1, AC9: the plain case on the boundary', () {
    test('S05-8 AC1: on the day the boundary was first drawn, or the day the '
        'outline shown began, the box is plain; on a later day it asks', () {
      final drawnToday = question(
        [boundaryRow('b', null, outline(1))],
        MapShown.today,
        addedOn: today,
      );
      expect(changeIsPlainFix(drawnToday), isTrue);
      expect(offerMoved(drawnToday).isOffered, isFalse);
      final beganToday = question(
        [
          boundaryRow('b', null, outline(1)),
          boundaryRow('now', today, outline(2), order: 1),
        ],
        MapShown.today,
        addedOn: day(2024),
      );
      expect(changeIsPlainFix(beganToday), isTrue);
      final earlier = question(
        [boundaryRow('b', null, outline(1))],
        MapShown.today,
        addedOn: day(2026, 12, 4),
      );
      expect(changeIsPlainFix(earlier), isFalse);
      expect(
        offerMoved(earlier),
        Offered(defaultDate: today, limits: DateLimits(null, today)),
      );
    });
  });

  group("S05-8 AC11: why a boundary answer isn't offered, in the "
      "boundary's words", () {
    /// The lines of the Save box (with [delete] false) or the delete box
    /// on [view] about [rows]' outline shown.
    List<String> lines(
      List<Placement> rows,
      MapShown view, {
      required bool delete,
    }) {
      final q = question(rows, view);
      return boundaryWhyNotOfferedLines(
        delete
            ? [offerNotThereYet(q), offerNoLongerThere(q)]
            : [offerMoved(q), offerMovedLater(q)],
      );
    }

    test("S05-8 AC11: each of S05-13's reasons has the boundary's line of "
        '"Texts and labels"', () {
      String line(WhyNotOfferedKind kind, DateTime date, {int? year}) =>
          boundaryWhyNotOfferedLine(WhyNotOffered(kind, date, year: year));
      final lines = {
        for (final kind in WhyNotOfferedKind.values)
          kind: switch (kind) {
            WhyNotOfferedKind.removedSoDidNotMoveAfter => line(
              kind,
              day(2023, 6, 2),
            ),
            WhyNotOfferedKind.somewhereElseBefore => line(
              kind,
              day(2022, 6, 14),
            ),
            WhyNotOfferedKind.removedSoPutInBefore => line(
              kind,
              day(2023, 6, 2),
            ),
            WhyNotOfferedKind.movedSoStillThereAfter => line(
              kind,
              day(2024, 3, 3),
              year: 2023,
            ),
            WhyNotOfferedKind.alreadyRemoved => line(kind, day(2025, 6, 2)),
            WhyNotOfferedKind.lastYearBeforeMove => line(
              kind,
              day(2024),
              year: 2023,
            ),
            WhyNotOfferedKind.beganToday => line(kind, today),
          },
      };
      expect(lines, {
        WhyNotOfferedKind.removedSoDidNotMoveAfter:
            'The property had no boundary from Jun 2, 2023, so this '
            "boundary didn't change after that.",
        WhyNotOfferedKind.somewhereElseBefore:
            "This boundary began on Jun 14, 2022, so it wasn't the "
            "property's first.",
        WhyNotOfferedKind.removedSoPutInBefore:
            'The property had no boundary from Jun 2, 2023, so it had this '
            'boundary before that.',
        WhyNotOfferedKind.movedSoStillThereAfter:
            'The boundary changed on Mar 3, 2024, so the property still had '
            'one after 2023.',
        WhyNotOfferedKind.alreadyRemoved:
            'The property already has no boundary from Jun 2, 2025.',
        WhyNotOfferedKind.lastYearBeforeMove:
            'The boundary changed on Jan 1, 2024, so 2023 was its last year '
            'with this outline.',
        WhyNotOfferedKind.beganToday:
            'The property has had this boundary since today, so "No '
            'boundary from" can be chosen from tomorrow.',
      });
    });

    test('S05-8 AC11: on a past year, "It changed later" for an outline '
        'removed in the year, and "No boundary yet" and "No boundary from" '
        'for one that was not the first and changed later, each have their '
        'line; no "Where it\'s been" line follows', () {
      final removed = [
        boundaryRow('b', null, outline(1)),
        boundaryRow('none', day(2023, 6, 2), null, order: 1),
      ];
      expect(lines(removed, _y2023, delete: false), [
        'The property had no boundary from Jun 2, 2023, so this boundary '
            "didn't change after that.",
      ]);
      expect(lines(removed, _y2023, delete: true), [
        'The property had no boundary from Jun 2, 2023, so it had this '
            'boundary before that.',
        'The property already has no boundary from Jun 2, 2023.',
      ]);
      final middle = [
        boundaryRow('a', null, outline(1)),
        boundaryRow('b', day(2022, 6, 14), outline(2), order: 1),
        boundaryRow('c', day(2024, 3, 3), outline(3), order: 2),
      ];
      final delete = lines(middle, _y2023, delete: true);
      expect(delete, [
        "This boundary began on Jun 14, 2022, so it wasn't the property's "
            'first.',
        'The boundary changed on Mar 3, 2024, so the property still had one '
            'after 2023.',
      ]);
      expect(delete, isNot(contains(useWhereItsBeenLine)));
      expect(
        lines(middle, _y2023, delete: false),
        isEmpty,
        reason: '"It changed later" is offered',
      );
    });

    test('S05-8 AC11: an outline that ended on Dec 31 with a change on Jan '
        '1 after it gives its line once in each box', () {
      final rows = [
        boundaryRow('a', null, outline(1)),
        boundaryRow('b', day(2024), outline(2), order: 1),
      ];
      const line =
          'The boundary changed on Jan 1, 2024, so 2023 was its last year '
          'with this outline.';
      expect(lines(rows, _y2023, delete: false), [line]);
      expect(lines(rows, _y2023, delete: true), [line], reason: 'once');
    });

    test("S05-8 AC11: on today's map, on the day the outline shown began, "
        '"No boundary from" gives "The property has had this boundary since '
        'today, …"; the day after, it is offered and nothing shows', () {
      final rows = [
        boundaryRow('a', null, outline(1)),
        boundaryRow('b', today, outline(2), order: 1),
      ];
      for (final view in [MapShown.today, const MapShown.year(2026)]) {
        expect(lines(rows, view, delete: true), [
          'The property has had this boundary since today, so "No boundary '
              'from" can be chosen from tomorrow.',
        ], reason: '$view');
      }
      final yesterday = [
        boundaryRow('a', null, outline(1)),
        boundaryRow('b', day(2026, 12, 4), outline(2), order: 1),
      ];
      expect(lines(yesterday, MapShown.today, delete: true), isEmpty);
    });

    test('S05-8 AC11: an answer not offered with no reason shows no line: '
        "today's Save box never has one, and today's delete box has none "
        'while "No boundary from" is offered', () {
      final plain = question(
        [boundaryRow('b', null, outline(1))],
        MapShown.today,
        addedOn: today,
      );
      expect(offerMoved(plain), const NotOffered());
      expect(
        lines(
          [boundaryRow('b', null, outline(1))],
          MapShown.today,
          delete: false,
        ),
        isEmpty,
      );
      expect(
        boundaryWhyNotOfferedLines([offerMoved(plain), offerMovedLater(plain)]),
        isEmpty,
      );
      expect(
        lines(
          [boundaryRow('b', null, outline(1))],
          MapShown.today,
          delete: true,
        ),
        isEmpty,
      );
    });
  });

  group('QA S05-8 (round 12): "No boundary yet"\'s second line, by date', () {
    // The box builds it as `noBoundaryYetSecondLine(maps.last ?? year,
    // date)` (`boundary_change_box.dart`), with `changedDates` for
    // `PlaceAnswer.notThereYet` on the 2023 map.
    final q = question([boundaryRow('b', null, outline(1))], _y2023);
    MapYears maps(DateTime date) =>
        changedDates(q, PlaceAnswer.notThereYet, date: date).maps;

    test('QA S05-8 AC5 (round 12, reading 8): Jan 1, 2024 names 2023; Jun '
        '2, 2024 names 2023 too (2024\'s map keeps the outline from Jun 2); '
        'Jan 1, 2025 names 2024; none of them changes today\'s map', () {
      expect(maps(day(2024)), const MapYears(last: 2023, today: false));
      expect(maps(day(2024, 6, 2)), const MapYears(last: 2023, today: false));
      expect(maps(day(2025)), const MapYears(last: 2024, today: false));
      expect(
        BoundaryBoxTexts.noBoundaryYetSecondLine(
          maps(day(2024, 6, 2)).last!,
          day(2024, 6, 2),
        ),
        'It comes off the 2023 map and earlier ones. From Jun 2, 2024 '
        'nothing changes.',
      );
      expect(
        mapsThatChangeLine(maps(day(2025))),
        'Maps that change: 2024 and earlier.',
      );
    });

    test('QA S05-8 AC5 (round 12): its date runs from Jan 1, 2024 to today, '
        'Jan 1, 2024 by default; "It changed later" has the same limits', () {
      expect(
        offerNotThereYet(q),
        Offered(defaultDate: day(2024), limits: DateLimits(day(2024), today)),
      );
      expect(offerMovedLater(q), offerNotThereYet(q));
    });
  });
}

const _y2023 = MapShown.year(2023);
