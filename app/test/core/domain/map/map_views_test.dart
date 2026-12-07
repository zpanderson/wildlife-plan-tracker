// S05-3: the map's views read for the property map (map_views.dart): the
// view a filter shows, each feature and the boundary as the view draws
// them, the sheet's line for the place shown, "nothing in any year", and
// "Show" through design 6.3's table. Pure Dart; today and years are given.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_views.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart'
    show PlaceQuestion;
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

import '../../../support/placement_helpers.dart';

/// Feeder [id] with [rows] (none: handed out with no row).
MapFeatureInfo feeder(
  String id,
  List<Placement>? rows, {
  Geometry? stored,
  String? unreadable,
  Activity? activity = Activity.supplementalFood,
}) => MapFeatureInfo(
  id: id,
  type: MapFeatureType.feeder,
  name: 'Feeder $id',
  geometry: stored,
  activity: activity,
  unreadableReason: unreadable,
  placements: rows,
);

/// The ids in [shown], with each one's shape.
Map<String, Geometry?> drawnIn(List<PlaceShown<MapFeatureInfo>> shown) => {
  for (final item in shown) item.item.id: item.item.geometry,
};

final today = DateTime.utc(2026, 11, 28);

/// A place from the beginning, for a question about a view.
final _anyPlace = history([place('a0', null, spot(1))]).places.first;

void main() {
  group('S05-3 AC1: the view a filter shows', () {
    test('S05-3 AC1: "Any year" shows today\'s map; a year, that year\'s '
        'map, the current year included', () {
      expect(mapShownBy(MapFilter()), MapShown.today);
      expect(mapShownBy(MapFilter(year: 2023)), MapShown.year(2023));
      expect(mapShownBy(MapFilter(year: 2026)), MapShown.year(2026));
      expect(
        mapShownBy(MapFilter(year: 2023, onlyWithWork: false)),
        MapShown.year(2023),
      );
    });

    test('S05-3 AC5, AC7: only a year before today\'s is a past year: not '
        'today\'s map, the current year or a later one', () {
      expect(isPastYear(MapShown.year(2023), today), isTrue);
      expect(isPastYear(MapShown.year(2025), today), isTrue);
      expect(isPastYear(MapShown.year(2026), today), isFalse);
      expect(isPastYear(MapShown.year(2027), today), isFalse);
      expect(isPastYear(MapShown.today, today), isFalse);
      expect(isPastYear(MapShown.on(DateTime.utc(2023, 3, 3)), today), isFalse);
    });

    test('D05-4: "Clear" keeps the year on any year\'s map, the current '
        'year included, so the view it saves is the view shown; elsewhere '
        'it clears everything', () {
      for (final view in [
        MapShown.year(2023),
        MapShown.year(2026),
        MapShown.today,
      ]) {
        expect(mapShownBy(clearedFilter(view)), view, reason: '$view');
      }
      expect(
        clearedFilter(MapShown.year(2026)),
        MapFilter(year: 2026, onlyWithWork: false),
      );
      expect(clearedFilter(MapShown.today), MapFilter.none());
      expect(
        clearedFilter(MapShown.on(DateTime.utc(2023, 3, 3))),
        MapFilter.none(),
      );
    });
  });

  group('S05-3 AC1: each feature where it last stood in the view', () {
    // Feeder a: from the beginning at 1, moved Jun 14, 2023 to 2, and Mar
    // 2, 2025 to 3. Feeder b: put in Jun 1, 2024. Feeder c: taken down Jun
    // 2, 2025. Feeder d: taken down Apr 1, 2026 (this year).
    final features = [
      feeder('a', [
        place('a0', null, spot(1)),
        place('a1', day(2023, 6, 14), spot(2)),
        place('a2', day(2025, 3, 2), spot(3)),
      ]),
      feeder('b', [place('b0', day(2024, 6, 1), spot(4))]),
      feeder('c', [place('c0', null, spot(5)), gone('c1', day(2025, 6, 2))]),
      feeder('d', [place('d0', null, spot(6)), gone('d1', day(2026, 4, 1))]),
    ];

    test('S05-3 AC1: a year\'s map draws each feature where it last stood '
        'that year, and leaves out what wasn\'t there', () {
      expect(drawnIn(featuresIn(MapShown.year(2023), features)), {
        'a': spot(2),
        'c': spot(5),
        'd': spot(6),
      });
      expect(drawnIn(featuresIn(MapShown.year(2022), features)), {
        'a': spot(1),
        'c': spot(5),
        'd': spot(6),
      });
      expect(drawnIn(featuresIn(MapShown.year(2025), features)), {
        'a': spot(3),
        'b': spot(4),
        'c': spot(5),
        'd': spot(6),
      });
    });

    test('S05-3 AC1: "Any year" is today\'s map; the current year is '
        'today\'s map and what was taken down earlier this year', () {
      expect(drawnIn(featuresIn(MapShown.today, features)), {
        'a': spot(3),
        'b': spot(4),
      });
      expect(drawnIn(featuresIn(MapShown.year(2026), features)), {
        'a': spot(3),
        'b': spot(4),
        'd': spot(6),
      });
    });

    test('S05-3 AC1: the order is the order given, and each comes with '
        'its place shown and its placements', () {
      final shown = featuresIn(MapShown.year(2023), features);
      expect([for (final s in shown) s.item.id], ['a', 'c', 'd']);
      expect(shown.first.place.id, 'a1');
      expect(shown.first.item.placements, features.first.placements);
      expect(shown.first.item.name, 'Feeder a');
      expect(shown.first.item.activity, Activity.supplementalFood);
    });

    test('S05-3 AC1 (QA round 4, observation 30): a feature handed out '
        'with no row reads as one place from the beginning holding its '
        'stored shape, in every view', () {
      final bare = feeder('e', const [], stored: spot(7));
      expect(defaultPlacementFor(bare).id, firstPlacementId('e'));
      expect(defaultPlacementFor(bare).geometry, spot(7));
      expect(defaultPlacementFor(bare).effectiveFrom, isNull);
      for (final view in [
        MapShown.today,
        MapShown.year(2019),
        MapShown.year(2026),
      ]) {
        expect(drawnIn(featuresIn(view, [bare])), {
          'e': spot(7),
        }, reason: '$view');
      }
      // One built with no placements at all: its own default.
      final built = feeder('f', null, stored: spot(8));
      expect(drawnIn(featuresIn(MapShown.year(2020), [built])), {'f': spot(8)});
    });
  });

  group('S05-3 AC9: a place this version can\'t read', () {
    test('S05-3 AC9 (D16): the year\'s placement has a shape this version '
        'can\'t read: the feature is listed, with no shape and the reason, '
        "so it isn't drawn", () {
      final odd = feeder('g', [
        place('g0', null, spot(1)),
        place('g1', day(2023, 1, 1), null, unreadable: 'A circle'),
        place('g2', day(2024, 1, 1), spot(2)),
      ]);
      final shown = featuresIn(MapShown.year(2023), [odd]);
      expect(shown, hasLength(1));
      expect(shown.single.item.geometry, isNull);
      expect(shown.single.item.unreadableReason, 'A circle');
      expect(shown.single.place.isDrawn, isFalse);
      expect(
        visibleFeatures([shown.single.item], MapFilter(), const {}),
        isEmpty,
      );
      // The year before and the year after draw their own places.
      expect(drawnIn(featuresIn(MapShown.year(2022), [odd])), {'g': spot(1)});
      expect(drawnIn(featuresIn(MapShown.year(2024), [odd])), {'g': spot(2)});
    });
  });

  group('S05-3 AC6: the sheet\'s line for the place shown', () {
    final history = PlaceHistory([
      place('p0', null, spot(1)),
      place('p1', day(2022, 6, 14), spot(2)),
      place('p2', day(2024, 3, 3), spot(3)),
      gone('p3', day(2025, 6, 2)),
    ]);

    test('S05-3 AC6: on a year\'s map, by the place\'s dates: "Here until", '
        '"Here from … to …" and "Removed …"', () {
      expect(
        placeLine(history.inYear(2021)!, MapShown.year(2021)),
        'Here until Jun 13, 2022',
      );
      expect(
        placeLine(history.inYear(2023)!, MapShown.year(2023)),
        'Here from Jun 14, 2022 to Mar 2, 2024',
      );
      expect(
        placeLine(history.inYear(2025)!, MapShown.year(2025)),
        'Removed Jun 2, 2025',
      );
    });

    test('S05-3 AC6: "Here since …" until today, and "Here in every year" '
        'for the only place', () {
      final moved = PlaceHistory([
        place('m0', null, spot(1)),
        place('m1', day(2024, 6, 14), spot(2)),
      ]);
      expect(
        placeLine(moved.inYear(2025)!, MapShown.year(2025)),
        'Here since Jun 14, 2024',
      );
      final only = PlaceHistory([place('o0', null, spot(1))]);
      expect(
        placeLine(only.inYear(2023)!, MapShown.year(2023)),
        'Here in every year',
      );
      final dated = PlaceHistory([place('d0', day(2022, 6, 14), spot(1))]);
      expect(
        placeLine(dated.inYear(2023)!, MapShown.year(2023)),
        'Here since Jun 14, 2022',
      );
    });

    test('S05-3 AC6: on today\'s map only "Here since …", and no line for '
        'a feature with one place and no date', () {
      final moved = PlaceHistory([
        place('m0', null, spot(1)),
        place('m1', day(2024, 6, 14), spot(2)),
      ]);
      expect(
        placeLine(moved.today!, MapShown.today),
        'Here since Jun 14, 2024',
      );
      final only = PlaceHistory([place('o0', null, spot(1))]);
      expect(placeLine(only.today!, MapShown.today), isNull);
    });

    test('S05-3 AC6: "Removed …" in every view where the place is followed '
        'by "not there"', () {
      final removed = PlaceHistory([
        place('r0', null, spot(1)),
        gone('r1', day(2026, 4, 1)),
      ]);
      final shown = removed.inYear(2026)!;
      for (final view in [
        MapShown.year(2026),
        MapShown.today,
        MapShown.on(DateTime.utc(2026, 3, 1)),
      ]) {
        expect(placeLine(shown, view), 'Removed Apr 1, 2026', reason: '$view');
      }
    });
  });

  group('S05-3 AC4: the boundary in the view', () {
    test('S05-3 AC4: on a year\'s map the boundary is that year\'s, from '
        'its rows; on today\'s map today\'s stored one', () {
      final rows = [
        boundaryRow('b0', null, outline(1)),
        boundaryRow('b1', day(2024, 1, 1), outline(2)),
      ];
      final todays = BoundaryReading.readable(outline(2));
      BoundaryReading inView(MapShown view) =>
          boundaryIn(view, propertyId: 'p', today: todays, rows: rows);
      expect(inView(MapShown.year(2023)).area, outline(1));
      expect(inView(MapShown.year(2024)).area, outline(2));
      expect(inView(MapShown.year(2026)).area, outline(2));
      expect(inView(MapShown.today).area, outline(2));
    });

    test('S05-3 AC4: a year before the boundary was drawn, or after it was '
        'taken away, has none; one this version can\'t read is kept with '
        'its reason (D16)', () {
      final rows = [
        boundaryRow('b0', day(2023, 5, 1), outline(1)),
        boundaryRow('b1', day(2024, 1, 1), null),
        place('b2', day(2025, 1, 1), null, unreadable: 'Not an area'),
      ];
      BoundaryReading inYear(int year) => boundaryIn(
        MapShown.year(year),
        propertyId: 'p',
        today: const BoundaryReading.unreadable('Not an area'),
        rows: rows,
      );
      expect(inYear(2022).area, isNull);
      expect(inYear(2022).isUnreadable, isFalse);
      expect(inYear(2023).area, outline(1));
      expect(inYear(2024).area, isNull);
      expect(inYear(2024).isUnreadable, isFalse);
      expect(inYear(2025).isUnreadable, isTrue);
      expect(inYear(2025).reason, 'Not an area');
    });

    test(
      'S05-3 AC4: a property with no boundary row reads today\'s stored '
      'boundary as one from the beginning; with none stored, no boundary',
      () {
        final stored = BoundaryReading.readable(outline(3));
        expect(
          boundaryIn(
            MapShown.year(2020),
            propertyId: 'p',
            today: stored,
            rows: const [],
          ).area,
          outline(3),
        );
        expect(defaultBoundaryPlacement('p', stored)!.id, firstBoundaryId('p'));
        expect(
          defaultBoundaryPlacement('p', const BoundaryReading.none()),
          isNull,
        );
        expect(
          boundaryIn(
            MapShown.year(2020),
            propertyId: 'p',
            today: const BoundaryReading.none(),
            rows: const [],
          ).area,
          isNull,
        );
      },
    );
  });

  group('S05-3 AC3: nothing in any year', () {
    final point = GeoPoint(30.7, -98.6);

    test('S05-3 AC3: a feature or a boundary in any year, or a map point, '
        'is something; only a property with none of them has nothing', () {
      expect(
        nothingInAnyYear(
          todaysBoundary: null,
          boundaryRows: const [],
          features: const [],
          mapPoint: null,
        ),
        isTrue,
      );
      // A feeder taken down in 2024: not on today's map, still something.
      expect(
        nothingInAnyYear(
          todaysBoundary: null,
          boundaryRows: const [],
          features: [
            feeder('a', [place('a0', null, spot(1)), gone('a1', day(2024))]),
          ],
          mapPoint: null,
        ),
        isFalse,
      );
      // A boundary in 2023 only.
      expect(
        nothingInAnyYear(
          todaysBoundary: null,
          boundaryRows: [
            boundaryRow('b0', day(2023), outline(1)),
            boundaryRow('b1', day(2024), null),
          ],
          features: const [],
          mapPoint: null,
        ),
        isFalse,
      );
      expect(
        nothingInAnyYear(
          todaysBoundary: outline(1),
          boundaryRows: const [],
          features: const [],
          mapPoint: null,
        ),
        isFalse,
      );
      expect(
        nothingInAnyYear(
          todaysBoundary: null,
          boundaryRows: const [],
          features: const [],
          mapPoint: point,
        ),
        isFalse,
      );
    });

    test('S05-3 AC3 (D16): a feature whose every shape this version can\'t '
        'read is nothing to show, as before (S04-35 AC6)', () {
      expect(
        nothingInAnyYear(
          todaysBoundary: null,
          boundaryRows: [place('b0', null, null, unreadable: 'x')],
          features: [
            feeder('a', [place('a0', null, null, unreadable: 'A circle')]),
          ],
          mapPoint: null,
        ),
        isTrue,
      );
    });
  });

  group('S05-3 AC8: "Show" follows design 6.3\'s table', () {
    // Feeder "on": on today's map since the beginning. Feeder "gone":
    // taken down Jun 2, 2024. Feeder "new": put in Mar 1, 2025.
    final onMap = feeder('on', [place('on0', null, spot(1))]);
    final gone2024 = feeder('gone', [
      place('g0', null, spot(2)),
      gone('g1', day(2024, 6, 2)),
    ]);
    final put2025 = feeder('new', [place('n0', day(2025, 3, 1), spot(3))]);
    final hidden = MapFilter(
      hiddenActivities: [Activity.supplementalFood, Activity.census],
    );

    MapFilter show(
      MapFilter filter,
      MapFeatureInfo feature, [
      Map<String, Set<int>> years = const {},
    ]) => showingInView(
      filter,
      feature,
      entryYearsByFeature: years,
      currentYear: 2026,
    );

    test('S05-3 AC8: any year, on today\'s map: its activity and type '
        'shown, nothing more', () {
      expect(
        show(hidden, onMap),
        MapFilter(hiddenActivities: [Activity.census]),
      );
    });

    test(
      'S05-3 AC8: any year, not on today\'s map: the year becomes the '
      'last year it was there, and the switch goes off with no work then',
      () {
        expect(
          show(hidden, gone2024),
          MapFilter(
            hiddenActivities: [Activity.census],
            year: 2024,
            onlyWithWork: false,
          ),
        );
        expect(
          show(hidden, gone2024, {
            'gone': {2024},
          }),
          MapFilter(hiddenActivities: [Activity.census], year: 2024),
        );
      },
    );

    test('S05-3 AC8 (S04-38, O38): a year it was there with work in it: '
        'the year stays', () {
      expect(
        show(hidden.withYear(2023), onMap, {
          'on': {2023},
        }),
        MapFilter(hiddenActivities: [Activity.census], year: 2023),
      );
    });

    test('S05-3 AC8: a year it was there with no work in it: "Only '
        'features with work logged" goes off and the year stays', () {
      expect(
        show(hidden.withYear(2023), onMap, {
          'on': {2025},
        }),
        MapFilter(
          hiddenActivities: [Activity.census],
          year: 2023,
          onlyWithWork: false,
        ),
      );
      // The current year too, for a feature taken down earlier this year.
      final gone2026 = feeder('g26', [
        place('x0', null, spot(4)),
        gone('x1', day(2026, 4, 1)),
      ]);
      expect(
        show(MapFilter(year: 2026), gone2026),
        MapFilter(year: 2026, onlyWithWork: false),
      );
    });

    test('S05-3 AC8: a year it wasn\'t there, on today\'s map: "Any year"', () {
      expect(show(MapFilter(year: 2024), put2025), MapFilter());
    });

    test('S05-3 AC8: a year it wasn\'t there, not on today\'s map: the last '
        'year it was there', () {
      expect(
        show(MapFilter(year: 2025), gone2024, {
          'gone': {2024},
        }),
        MapFilter(year: 2024),
      );
      expect(
        show(MapFilter(year: 2025), gone2024),
        MapFilter(year: 2024, onlyWithWork: false),
      );
    });

    test('S05-3 AC8 (QA round 4, observation 25): where it last stood and '
        'its last year come from the rows, not the stored shape', () {
      final history = featureHistory(gone2024);
      expect(lastStood(history)!.id, 'g0');
      expect(lastYearThere(history, currentYear: 2026), 2024);
      expect(lastYearThere(featureHistory(onMap), currentYear: 2026), 2026);
      final never = feeder('never', [place('z0', null, null, unreadable: 'x')]);
      expect(lastStood(featureHistory(never))!.isDrawn, isFalse);
      // A stored shape that disagrees with the rows changes nothing.
      final drifted = feeder('gone', gone2024.placements, stored: spot(9));
      expect(lastStood(featureHistory(drifted))!.shape, spot(2));
    });
  });

  group('S05-12: the map on a date', () {
    final visit = MapShown.on(DateTime.utc(2023, 2, 3));

    test("S05-12 AC3: on a date the year in \"Filters\" doesn't apply and the "
        'other filters do; elsewhere the saved filter applies as it is', () {
      final saved = MapFilter(
        year: 2024,
        hiddenActivities: [Activity.census],
        hiddenTypes: [MapFeatureType.gate],
        hideNoActivity: true,
      );
      expect(
        filterIn(visit, saved),
        MapFilter(
          hiddenActivities: [Activity.census],
          hiddenTypes: [MapFeatureType.gate],
          hideNoActivity: true,
        ),
      );
      expect(filterIn(MapShown.today, saved), saved);
      expect(filterIn(MapShown.year(2023), saved), saved);
      // With "Any year" saved, the visit applies it as it is.
      expect(filterIn(visit, MapFilter()), MapFilter());
    });

    test('S05-12 AC3: "Show" on a date shows its activity and type, and '
        'keeps the year and the switch as saved', () {
      final saved = MapFilter(
        year: 2024,
        onlyWithWork: true,
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hiddenTypes: [MapFeatureType.feeder],
      );
      final shown = showingOnDate(saved, feeder('a', null, stored: spot(1)));
      expect(
        shown,
        MapFilter(
          year: 2024,
          hiddenActivities: [Activity.census],
          onlyWithWork: true,
        ),
      );
      // A feature with no activity: "No activity" is shown again.
      final none = showingOnDate(
        MapFilter(year: 2024, hideNoActivity: true),
        feeder('b', null, stored: spot(2), activity: null),
      );
      expect(none, MapFilter(year: 2024));
    });

    // Changed on 2026-12-07 by S05-14, which turns the sheet's "Remove"
    // and "It's back" on on a past year and on a date, the last tools
    // `toolsOnIn` kept off; the function went with them. The sheet's tests
    // check both on in every view (`feature_sheet_remove_test.dart`, S05-14
    // AC4 and AC5). Was "S05-12 AC5: the map's tools are off on a date and
    // on a past year, on on today's map and the current year", with
    // `toolsOnIn` false on a visit, a date and 2025, true on today's map
    // and 2026.
    test('S05-12 AC5, S05-14: a change asks about a date and 2025 as not '
        "today's map, and about today's map and 2026 as today's", () {
      for (final view in [visit, MapShown.on(today), MapShown.year(2025)]) {
        expect(
          PlaceQuestion(shown: _anyPlace, view: view, today: today).isTodays,
          isFalse,
          reason: '$view',
        );
      }
      for (final view in [MapShown.today, MapShown.year(2026)]) {
        expect(
          PlaceQuestion(shown: _anyPlace, view: view, today: today).isTodays,
          isTrue,
          reason: '$view',
        );
      }
      expect(isPastYear(MapShown.year(2025), today), isTrue);
      expect(isPastYear(visit, today), isFalse);
      expect(isPastYear(MapShown.year(2026), today), isFalse);
    });

    test('S05-11 AC8: "Add" is on on today\'s map and on every year\'s, a '
        'past year included; never on a date', () {
      expect(addOnIn(MapShown.today), isTrue);
      expect(addOnIn(MapShown.year(2026)), isTrue);
      expect(addOnIn(MapShown.year(2023)), isTrue);
      expect(addOnIn(visit), isFalse);
      expect(addOnIn(MapShown.on(today)), isFalse);
    });
  });

  // QA Sprint 5 round 6 (2026-12-06): the year's end, a feature with no
  // row in every view, and the lines on a date.
  group('QA S05-3, S05-12 (round 6)', () {
    // Changed on 2026-12-07 by S05-14: `toolsOnIn` is gone (the sheet's
    // tools are on in every view), so its two lines went; `isPastYear`'s,
    // which the year's card and every past year's box read, stay. Was also
    // `toolsOnIn` false for 2026 and true for 2027 on both days.
    test('QA S05-3 AC5, AC7 (round 6): on Jan 1 last year is past and this '
        'year isn\'t; on Dec 31 the same, and next year reads as today', () {
      for (final day in [DateTime.utc(2027), DateTime.utc(2027, 12, 31)]) {
        expect(isPastYear(MapShown.year(2026), day), isTrue, reason: '$day');
        expect(isPastYear(MapShown.year(2027), day), isFalse, reason: '$day');
        expect(isPastYear(MapShown.year(2028), day), isFalse, reason: '$day');
      }
      // A local time late on Dec 31 is still that year.
      final lateLocal = DateTime(2026, 12, 31, 23, 59);
      expect(isPastYear(MapShown.year(2026), lateLocal), isFalse);
    });

    test('QA S05-3 AC1, S05-12 (round 6, observation 30): a feature with no '
        'row is drawn at its stored shape in every view, a date long ago '
        'included, and its line on a year or a date is "Here in every '
        'year"', () {
      final bare = feeder('z', const [], stored: spot(9));
      for (final view in [
        MapShown.today,
        MapShown.year(2001),
        MapShown.year(2026),
        MapShown.on(DateTime.utc(1990, 6, 1)),
        MapShown.on(today),
      ]) {
        final shown = featuresIn(view, [bare]);
        expect(drawnIn(shown), {'z': spot(9)}, reason: '$view');
        expect(shown.single.place.id, firstPlacementId('z'), reason: '$view');
        expect(
          placeLine(shown.single.place, view),
          view is TodaysMap ? isNull : 'Here in every year',
          reason: '$view',
        );
      }
      // With no stored shape either, nothing is drawn and nothing is there.
      expect(featuresIn(MapShown.today, [feeder('y', const [])]), isEmpty);
    });

    test('QA S05-12 (round 6): on a date the line follows the place\'s '
        'dates, as on a year\'s map', () {
      final moved = feeder('m', [
        place('m0', null, spot(1)),
        place('m1', day(2024, 6, 14), spot(2)),
        place('m2', day(2025, 3, 2), spot(3)),
        gone('m3', day(2026, 4, 1)),
      ]);
      String? lineOn(DateTime date) {
        final view = MapShown.on(date);
        return placeLine(featuresIn(view, [moved]).single.place, view);
      }

      expect(lineOn(day(2023, 12, 31)), 'Here until Jun 13, 2024');
      expect(lineOn(day(2024, 6, 14)), 'Here from Jun 14, 2024 to Mar 1, 2025');
      expect(lineOn(day(2025, 3, 2)), 'Removed Apr 1, 2026');
      expect(featuresIn(MapShown.on(day(2026, 4, 1)), [moved]), isEmpty);
    });
  });
}
