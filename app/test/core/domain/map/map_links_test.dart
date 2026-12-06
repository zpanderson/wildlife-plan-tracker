// S05-12: what a Map route that names a feature opens (map_links.dart): the
// route's date (AC1) and design 6.1's "What an entry's link opens", row by
// row (AC2). Pure Dart; today is Nov 28, 2026.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_links.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

final today = DateTime.utc(2026, 11, 28);

/// Feeder [id] with [rows] (none: handed out with no row, holding
/// [stored]).
MapFeatureInfo feeder(String id, List<Placement>? rows, {Geometry? stored}) =>
    MapFeatureInfo(
      id: id,
      type: MapFeatureType.feeder,
      name: 'Feeder $id',
      geometry: stored,
      activity: Activity.supplementalFood,
      placements: rows,
    );

/// What a link to [feature] on [date] opens, with [saved] the saved view.
FeatureLinkOpening opens(
  MapFeatureInfo feature,
  DateTime? date, {
  MapShown saved = MapShown.today,
}) => featureLinkOpens(feature, date: date, saved: saved, today: today);

void main() {
  group('S05-12 AC1: the route can carry a date', () {
    test('S05-12 AC1: the route carries the date as YYYY-MM-DD, and the map '
        'reads it back', () {
      final location = AppRoutes.mapFeature(
        'p1',
        'f1',
        on: DateTime.utc(2023, 2, 3),
      );
      final query = Uri.parse(location).queryParameters;
      expect(query[AppRoutes.featureIdParam], 'f1');
      expect(query[AppRoutes.mapDateParam], '2023-02-03');
      expect(
        readMapLinkDate(query[AppRoutes.mapDateParam], today: today),
        DateTime.utc(2023, 2, 3),
      );
      // Only its calendar date: a local time keeps its own day.
      expect(
        Uri.parse(
          AppRoutes.mapFeature('p1', 'f1', on: DateTime(2023, 2, 3, 23, 30)),
        ).queryParameters[AppRoutes.mapDateParam],
        '2023-02-03',
      );
    });

    test('S05-12 AC1: without a date the route is as before', () {
      expect(
        AppRoutes.mapFeature('p1', 'f1'),
        '/map?propertyId=p1&featureId=f1',
      );
      expect(readMapLinkDate(null, today: today), isNull);
    });

    test("S05-12 AC1: a date that isn't a real date reads as none", () {
      for (final text in [
        '',
        'yesterday',
        '2023-02-30',
        '2023-13-01',
        '2023-00-10',
        '2023-2-3',
        '20230203',
        '2023-02-03T00:00:00Z',
        ' 2023-02-03',
      ]) {
        expect(readMapLinkDate(text, today: today), isNull, reason: text);
      }
    });

    test('S05-12 AC1: a date in the future reads as none; today and earlier '
        'days are read', () {
      expect(readMapLinkDate('2026-11-29', today: today), isNull);
      expect(readMapLinkDate('2027-01-01', today: today), isNull);
      expect(readMapLinkDate('2026-11-28', today: today), today);
      expect(
        readMapLinkDate('2026-11-28', today: DateTime.utc(2026, 11, 28, 23)),
        today,
      );
      expect(
        readMapLinkDate('1999-12-31', today: today),
        DateTime.utc(1999, 12, 31),
      );
    });
  });

  group("S05-12 AC2: what a link opens (design 6.1, \"What an entry's link "
      'opens")', () {
    // Moved in June: from the beginning at 1, from Jun 14, 2024 at 2.
    final moved = feeder('m', [
      place('m0', null, spot(1)),
      place('m1', day(2024, 6, 14), spot(2)),
    ]);
    // Put in later: from May 1, 2025 at 3.
    final later = feeder('l', [place('l0', day(2025, 5, 1), spot(3))]);
    // Taken down: from the beginning at 4, gone from Mar 1, 2024.
    final down = feeder('d', [
      place('d0', null, spot(4)),
      gone('d1', day(2024, 3, 1)),
    ]);
    // Moved, then taken down: at 5 from the beginning, at 6 from Jun 1,
    // 2022, gone from Jun 2, 2025.
    final movedThenDown = feeder('x', [
      place('x0', null, spot(5)),
      place('x1', day(2022, 6, 1), spot(6)),
      gone('x2', day(2025, 6, 2)),
    ]);

    test('S05-12 AC2 (a): there on the date at the place the saved view has '
        'it: the saved view, with no visit and no line', () {
      final opening = opens(moved, day(2025, 2, 3));
      expect(opening.place?.id, 'm1');
      expect(opening.visit, isNull);
      expect(opening.notThereOn, isNull);
      // A year's map that has it at that place.
      final inYear = opens(moved, day(2023, 2, 3), saved: MapShown.year(2023));
      expect(inYear.place?.id, 'm0');
      expect(inYear.visit, isNull);
      expect(inYear.notThereOn, isNull);
    });

    test('S05-12 AC2 (b): a feature moved in June: a February date opens a '
        'visit at the old place, a July date the new one', () {
      final february = opens(moved, day(2024, 2, 3));
      expect(february.place?.id, 'm0');
      expect(february.place?.shape, spot(1));
      expect(february.visit, MapShown.on(day(2024, 2, 3)));
      expect(february.notThereOn, isNull);

      final july = opens(moved, day(2024, 7, 3));
      expect(july.place?.id, 'm1');
      expect(july.place?.shape, spot(2));
      // Today's map has it there: as today.
      expect(july.visit, isNull);
      // The day it moved is the new place's.
      expect(opens(moved, day(2024, 6, 14)).place?.id, 'm1');
      expect(opens(moved, day(2024, 6, 13)).place?.id, 'm0');
    });

    test('S05-12 AC2 (b): the saved view doesn\'t have the feature: a visit '
        'to the date', () {
      // Taken down in 2024: today's map hasn't it; on Feb 3, 2023 it was
      // at 4.
      final opening = opens(down, day(2023, 2, 3));
      expect(opening.place?.id, 'd0');
      expect(opening.visit, MapShown.on(day(2023, 2, 3)));
      expect(opening.notThereOn, isNull);
      // Put in in 2025: 2023's map hasn't it; on Jun 1, 2025 it was there.
      final put = opens(later, day(2025, 6, 1), saved: MapShown.year(2023));
      expect(put.place?.id, 'l0');
      expect(put.visit, MapShown.on(day(2025, 6, 1)));
    });

    test('S05-12 AC2: with 2023 chosen and a feature moved in 2024, a 2026 '
        'date opens a visit, not the 2023 map', () {
      final opening = opens(moved, day(2026, 3, 1), saved: MapShown.year(2023));
      expect(opening.place?.id, 'm1');
      expect(opening.visit, MapShown.on(day(2026, 3, 1)));
      expect(opening.notThereOn, isNull);
    });

    test("S05-12 AC2 (c): it wasn't there yet: its place now, as today when "
        'the saved view has it there, with the line', () {
      final opening = opens(later, day(2021, 3, 3));
      expect(opening.place?.id, 'l0');
      expect(opening.visit, isNull);
      expect(opening.notThereOn, day(2021, 3, 3));
    });

    test("S05-12 AC2 (c): it wasn't there yet, and the saved view hasn't "
        "it there: a visit to that place's last day, today for one that "
        'holds until today', () {
      final opening = opens(later, day(2021, 3, 3), saved: MapShown.year(2023));
      expect(opening.place?.id, 'l0');
      expect(opening.visit, MapShown.on(today));
      expect(opening.notThereOn, day(2021, 3, 3));
    });

    test('S05-12 AC2 (c): it had been taken down: where it last stood, as a '
        "visit to that place's last day, with the line", () {
      final opening = opens(down, day(2025, 3, 3));
      expect(opening.place?.id, 'd0');
      expect(opening.visit, MapShown.on(day(2024, 2, 29)));
      expect(opening.notThereOn, day(2025, 3, 3));

      // Moved before it was taken down: its latest place, not its first.
      final last = opens(movedThenDown, day(2026, 1, 1));
      expect(last.place?.id, 'x1');
      expect(last.place?.shape, spot(6));
      expect(last.visit, MapShown.on(day(2025, 6, 1)));
      expect(last.notThereOn, day(2026, 1, 1));
    });

    test('S05-12 AC2 (c): taken down, and the saved year has it at its last '
        'place: that year, no visit, with the line', () {
      final opening = opens(
        movedThenDown,
        day(2026, 1, 1),
        saved: MapShown.year(2024),
      );
      expect(opening.place?.id, 'x1');
      expect(opening.visit, isNull);
      expect(opening.notThereOn, day(2026, 1, 1));
      // A year with it at an earlier place: a visit to the last day.
      final earlier = opens(
        movedThenDown,
        day(2026, 1, 1),
        saved: MapShown.year(2021),
      );
      expect(earlier.place?.id, 'x1');
      expect(earlier.visit, MapShown.on(day(2025, 6, 1)));
    });

    test('S05-12 AC2: a feature with no row reads as its one place from the '
        'beginning, so any date opens it as today', () {
      final legacy = feeder('o', null, stored: spot(7));
      final opening = opens(legacy, day(2001, 1, 1));
      expect(opening.place?.shape, spot(7));
      expect(opening.visit, isNull);
      expect(opening.notThereOn, isNull);
    });

    test('S05-12 AC2: with no date, the saved view; where it last stood when '
        'the saved view hasn\'t it (QA round 4, observation 25)', () {
      expect(opens(moved, null).place?.id, 'm1');
      expect(opens(moved, null).visit, isNull);
      expect(opens(moved, null, saved: MapShown.year(2023)).place?.id, 'm0');
      final gone = opens(movedThenDown, null);
      expect(gone.place?.id, 'x1');
      expect(gone.visit, isNull);
      expect(gone.notThereOn, isNull);
    });
  });
}
