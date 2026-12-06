// S05-4: which box today's "Move" and "Edit shape" ask (AC1, AC4, AC8),
// and the boxes' texts ("Texts and labels"; design 6.1, 6.11).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/change_box.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

final today = day(2026, 11, 28);

/// The question about [view]'s place of [rows], the feature added on
/// [addedOn].
PlaceQuestion question(
  List<Placement> rows, {
  MapShown view = MapShown.today,
  DateTime? addedOn,
}) {
  final shown = history(rows).shownIn(view)!;
  return PlaceQuestion(
    shown: shown,
    view: view,
    today: today,
    addedOn: addedOn ?? day(2025, 3, 1),
  );
}

void main() {
  group('S05-4 AC1, AC4, AC8: the box a change asks on today\'s map', () {
    test('S05-4 AC1: a feature added before today, on its only place or '
        'after a move before today: "It moved" or "Fix position"', () {
      expect(
        todaysChangeBox(question([place('a', null, spot(1))])),
        TodaysChangeBox.movedOrFix,
      );
      expect(
        todaysChangeBox(
          question([
            place('a', null, spot(1)),
            place('b', day(2026, 6, 1), spot(2)),
          ]),
        ),
        TodaysChangeBox.movedOrFix,
      );
    });

    test('S05-4 AC4: on the day the feature was added, or the day of its '
        'latest move, the plain case: today\'s box, a fix', () {
      expect(
        todaysChangeBox(question([place('a', null, spot(1))], addedOn: today)),
        TodaysChangeBox.plain,
      );
      expect(
        todaysChangeBox(
          question([place('a', null, spot(1)), place('b', today, spot(2))]),
        ),
        TodaysChangeBox.plain,
      );
      // Added today with an earlier "On the property since": still plain.
      expect(
        todaysChangeBox(
          question([place('a', day(2022, 6, 14), spot(1))], addedOn: today),
        ),
        TodaysChangeBox.plain,
      );
    });

    test('S05-4 AC8: the current year chosen in "Filters" counts as today: '
        'a feature on today\'s map gets the two answers, and one taken down '
        'earlier this year "Fix position" alone', () {
      final rows = [place('a', null, spot(1))];
      expect(
        todaysChangeBox(question(rows, view: MapShown.year(2026))),
        TodaysChangeBox.movedOrFix,
      );
      final takenDown = [
        place('a', day(2025, 3, 1), spot(1)),
        gone('g', day(2026, 4, 1)),
      ];
      expect(
        todaysChangeBox(question(takenDown, view: MapShown.year(2026))),
        TodaysChangeBox.fixOnly,
      );
      // Taken down today: the place shown didn't begin today (S05-13 AC4
      // reads the place's own date), so still "Fix position" alone.
      expect(
        todaysChangeBox(
          question([
            place('a', day(2026, 4, 1), spot(1)),
            gone('g', today),
          ], view: MapShown.year(2026)),
        ),
        TodaysChangeBox.fixOnly,
      );
    });
  });

  group('S05-4 AC1 to AC3: the boxes\' texts', () {
    test('S05-4 AC1: a point\'s answers and lines', () {
      expect(ChangeBoxTexts.moved(GeometryKind.point), 'It moved');
      expect(ChangeBoxTexts.fix(GeometryKind.point), 'Fix position');
      expect(ChangeBoxTexts.fixLine(GeometryKind.point), 'It was always here.');
      expect(
        ChangeBoxTexts.movedLine(today, today: today, kind: GeometryKind.point),
        'From today. Earlier dates keep the old place.',
      );
      expect(moveFeatureTitle('Feeder 4'), 'Move Feeder 4 here?');
    });

    test('S05-4 AC2: after "Change date", "today" reads as the date chosen; '
        'the picker\'s helper', () {
      expect(
        ChangeBoxTexts.movedLine(
          day(2026, 11, 20),
          today: today,
          kind: GeometryKind.point,
        ),
        'From Nov 20, 2026. Earlier dates keep the old place.',
      );
      // A local date is read by its own fields (D2).
      expect(
        ChangeBoxTexts.movedLine(
          DateTime(2026, 11, 28),
          today: today,
          kind: GeometryKind.point,
        ),
        'From today. Earlier dates keep the old place.',
      );
      expect(ChangeBoxTexts.changeDate, 'Change date');
      expect(
        ChangeBoxTexts.changeDateHelp,
        'Not sure of the day? Use Jan 1 of that year.',
      );
    });

    test('S05-4 AC3: a line\'s or an area\'s title, answers and lines', () {
      expect(
        saveShapeTitle('Food plot 2'),
        'Save the new shape of Food plot 2?',
      );
      for (final kind in [GeometryKind.line, GeometryKind.area]) {
        expect(ChangeBoxTexts.moved(kind), 'It changed');
        expect(ChangeBoxTexts.fix(kind), 'Fix the outline');
        expect(ChangeBoxTexts.fixLine(kind), 'It was always this shape.');
        expect(
          ChangeBoxTexts.movedLine(today, today: today, kind: kind),
          'From today. Earlier dates keep the old shape.',
        );
        expect(
          ChangeBoxTexts.movedLine(day(2026, 11, 20), today: today, kind: kind),
          'From Nov 20, 2026. Earlier dates keep the old shape.',
        );
      }
    });
  });
}
