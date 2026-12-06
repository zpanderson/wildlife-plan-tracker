// S05-4: which box today's "Move" and "Edit shape" ask (AC1, AC4, AC8),
// and the boxes' texts ("Texts and labels"; design 6.1, 6.11).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/change_box.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_texts.dart';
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

  // Added on 2026-12-06 by S05-10.
  group('S05-10: the box in every view, its title and the message after', () {
    // Moved on Jun 14, 2022 and on Mar 3, 2024.
    final rows = [
      place('a', null, spot(1)),
      place('b', day(2022, 6, 14), spot(2)),
      place('c', day(2024, 3, 3), spot(3)),
    ];
    const y2023 = MapShown.year(2023);
    final onDate = MapShown.on(day(2023, 2, 3));
    const feeder = FeatureSubject('Feeder 4', GeometryKind.point);
    const plot = FeatureSubject('Food plot 2', GeometryKind.area);

    test('S05-10 AC1, AC8: a past year asks its own box; a date asks "Fix '
        'position" alone; today\'s map and the current year ask S05-4\'s', () {
      expect(changeBoxFor(question(rows, view: y2023)), ChangeBox.pastYear);
      expect(changeBoxFor(question(rows, view: onDate)), ChangeBox.fixOnly);
      expect(changeBoxFor(question(rows)), ChangeBox.movedOrFix);
      expect(
        changeBoxFor(question(rows, view: const MapShown.year(2026))),
        ChangeBox.movedOrFix,
      );
      // Added today: today's plain case.
      expect(changeBoxFor(question(rows, addedOn: today)), ChangeBox.plain);
      // Taken down this year, on the current year's map (S05-4 AC8).
      expect(
        changeBoxFor(
          question([
            place('a', null, spot(1)),
            gone('d', day(2026, 4, 1)),
          ], view: const MapShown.year(2026)),
        ),
        ChangeBox.fixOnly,
      );
    });

    test('S05-10 AC8: a tool started for a fix ("Where it\'s been") asks '
        '"Fix position" alone in every view, the plain case included', () {
      for (final view in [MapShown.today, y2023, onDate]) {
        expect(
          changeBoxFor(question(rows, view: view), fixOnly: true),
          ChangeBox.fixOnly,
          reason: '$view',
        );
      }
      expect(
        changeBoxFor(question(rows, addedOn: today), fixOnly: true),
        ChangeBox.fixOnly,
      );
    });

    test('S05-10 AC1, AC8: the title is "Change the 2023 map?" on a past '
        'year, else the tool\'s own', () {
      expect(
        changeBoxTitle(question(rows, view: y2023), 'Move Feeder 4 here?'),
        'Change the 2023 map?',
      );
      expect(
        changeBoxTitle(question(rows, view: onDate), 'Move Feeder 4 here?'),
        'Move Feeder 4 here?',
      );
      expect(
        changeBoxTitle(
          question(rows, view: const MapShown.year(2026)),
          'Save the new shape of Food plot 2?',
        ),
        'Save the new shape of Food plot 2?',
      );
      expect(ChangeBoxTexts.pastYearTitle(2021), 'Change the 2021 map?');
    });

    test('S05-10 AC2, AC6: "It moved later" and "It changed later", and '
        'their first line with the day of the move', () {
      expect(ChangeBoxTexts.movedLater(GeometryKind.point), 'It moved later');
      expect(ChangeBoxTexts.movedLater(GeometryKind.line), 'It changed later');
      expect(ChangeBoxTexts.movedLater(GeometryKind.area), 'It changed later');
      expect(
        ChangeBoxTexts.movedLaterLine(day(2024), kind: GeometryKind.point),
        'It was here until it moved on Jan 1, 2024.',
      );
      expect(
        ChangeBoxTexts.movedLaterLine(day(2024, 2, 1), kind: GeometryKind.area),
        'It had this shape until it changed on Feb 1, 2024.',
      );
    });

    test('S05-10 AC7: the message after a change, with the dates the box '
        'named', () {
      final past = question(rows, view: y2023);
      expect(
        changeSavedMessage(
          past,
          PlaceAnswer.movedLater,
          date: day(2024),
          subject: feeder,
        ),
        'Feeder 4 was here until Dec 31, 2023.',
      );
      expect(
        changeSavedMessage(
          past,
          PlaceAnswer.movedLater,
          date: day(2024, 2, 1),
          subject: plot,
        ),
        'Food plot 2 had this shape until Jan 31, 2024.',
      );
      expect(
        changeSavedMessage(past, PlaceAnswer.fix, subject: feeder),
        'Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(
        changeSavedMessage(
          question(rows, view: onDate),
          PlaceAnswer.fix,
          subject: plot,
        ),
        'Fixed the shape of Food plot 2 from Jun 14, 2022 to Mar 2, 2024.',
      );
      // Started for a fix on today's map ("Where it's been").
      expect(
        changeSavedMessage(
          question(rows),
          PlaceAnswer.fix,
          subject: feeder,
          fixOnly: true,
        ),
        'Fixed where Feeder 4 was from Mar 3, 2024 until today.',
      );
    });

    test('S05-10 AC7: today\'s "It moved" and "Fix position" say nothing '
        'more than today, the current year and the plain case too', () {
      for (final q in [
        question(rows),
        question(rows, view: const MapShown.year(2026)),
        question(rows, addedOn: today),
      ]) {
        expect(changeSavedMessage(q, PlaceAnswer.fix, subject: feeder), isNull);
        expect(
          changeSavedMessage(
            q,
            PlaceAnswer.moved,
            date: day(2026, 11, 20),
            subject: feeder,
          ),
          isNull,
        );
      }
    });
  });
}
