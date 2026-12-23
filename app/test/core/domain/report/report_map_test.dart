// S13-3 (B3), S13-4 (B4): what the report's map page holds and where it goes: the
// year's places by number, imagery for all of it or none, and its credit.
import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_fit.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart'
    show SymbolChoices;
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart'
    show FormFontFile;
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_map.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/report_map_fixtures.dart';

void main() {
  ReportMap? mapOf({
    AreaGeometry? boundary,
    List<ReportFeature> places = const [],
    Set<String> worked = const {},
  }) => reportMapOf(
    choices: SymbolChoices.none,
    year: 2026,
    boundary: boundary,
    features: [for (final place in places) place.info],
    workedIds: worked,
  );
  MapPage pageOf(ReportMap map, [MapImagery? imagery]) =>
      layoutMapPage(map, imagery: imagery);
  ReportFeature unreadable(String id, String name) => ReportFeature(
    MapFeatureInfo(
      id: id,
      type: MapFeatureType.feeder,
      name: name,
      geometry: null,
      unreadableReason: 'Circle',
    ),
  );

  group('S13-3: what is on the map', () {
    test('S13-3: nothing with no boundary and no place, or only places '
        "whose shape can't be read; a boundary alone or a place alone is a "
        'map', () {
      expect(mapOf(), isNull);
      expect(mapOf(places: [unreadable('u', 'Old feeder')]), isNull);
      final boundaryOnly = mapOf(boundary: ranchBoundary)!;
      expect(boundaryOnly.places, isEmpty);
      expect(pageOf(boundaryOnly).markers, isEmpty);
      expect(mapOf(places: [ranchPlaces.first])!.places, hasLength(1));
    });

    test('S13-3: places are numbered in rows from the north, west to east; '
        'those linked to an entry are marked as worked', () {
      final map = mapOf(
        boundary: ranchBoundary,
        places: ranchPlaces,
        worked: {'box', 'route', 'not on the map'},
      )!;
      expect(
        [for (final p in map.places) (p.number, p.feature.id, p.worked)],
        [
          (1, 'box', true),
          (2, 'plot', false),
          (3, 'route', true),
          (4, 'feeder', false),
          (5, 'gate', false),
        ],
      );
    });

    test("S13-3: a place whose shape can't be read is listed after the "
        'others, by name, with no number', () {
      final map = mapOf(
        places: [
          unreadable('u2', 'south feeder'),
          ranchPlaces.first,
          unreadable('u1', 'North feeder'),
        ],
        worked: {'u2'},
      )!;
      expect(
        [for (final p in map.places) (p.number, p.feature.name, p.worked)],
        [
          (1, 'Main gate', false),
          (null, 'North feeder', false),
          (null, 'south feeder', true),
        ],
      );
      expect([for (final p in map.drawn) p.number], [1]);
      expect(pageOf(map).markers, hasLength(1));
    });

    test('S13-3: a marker is at a point, halfway along a line, and inside '
        'an area', () {
      final corner = LineGeometry([
        ranchPoint(0, 0),
        ranchPoint(0.6, 0),
        ranchPoint(0.8, 0),
      ]);
      final middle = markerPoint(corner);
      expect(middle.longitude, closeTo(ranchPoint(0.4, 0).longitude, 1e-9));
      expect(
        markerPoint(PointGeometry(ranchPoint(0.3, 0.3))),
        ranchPoint(0.3, 0.3),
      );
      // A "U": its box's center is outside it.
      final u = ranchArea([
        (0, 0), (0.9, 0), (0.9, 0.9), (0.8, 0.9), //
        (0.8, 0.1), (0.1, 0.1), (0.1, 0.9), (0, 0.9),
      ]);
      expect(containsPoint(u, markerPoint(u)), isTrue);
    });

    test('S13-3: the whole property is on the page, with room round it for '
        "each place's ring and number", () {
      for (final area in [
        ranchBoundary,
        ranchArea([(0, 0), (4, 0), (4, 0.2), (0, 0.2)]),
        ranchArea([(0, 0), (0.1, 0), (0.1, 4), (0, 4)]),
        ranchArea([(0, 0), (0.001, 0), (0.001, 0.001), (0, 0.001)]),
      ]) {
        final map = mapOf(
          boundary: area,
          places: [
            for (final (i, corner) in area.allPoints.indexed)
              ranchPlace('$i', MapFeatureType.feeder, PointGeometry(corner)),
          ],
        )!;
        expect(map.fit.width, mapPageWidth);
        expect(
          map.fit.height,
          inInclusiveRange(mapPageMinHeight, mapPageMaxHeight),
        );
        final page = pageOf(map);
        for (final marker in page.markers) {
          expect(marker.x, inInclusiveRange(29.999, mapPageWidth - 29.999));
          expect(marker.y, inInclusiveRange(29.999, map.fit.height - 29.999));
          final box = marker.numberBox;
          expect(
            box.overlap(page.frame),
            closeTo(box.width * box.height, 1e-6),
          );
        }
      }
    });

    test('S13-3: numbers of places side by side keep off each other and off '
        "the other places' discs", () {
      final page = pageOf(
        mapOf(
          boundary: ranchBoundary,
          places: [
            for (var i = 0; i < 12; i++)
              ranchPlace(
                '$i',
                MapFeatureType.nestBox,
                PointGeometry(ranchPoint(0.2 + 0.055 * i, 0.5)),
              ),
          ],
        )!,
      );
      expect(page.markers, hasLength(12));
      for (final a in page.markers) {
        for (final b in page.markers) {
          if (identical(a, b)) continue;
          final disc = MapBox(
            b.x - mapDiscRadius,
            b.y - mapDiscRadius,
            b.x + mapDiscRadius,
            b.y + mapDiscRadius,
          );
          expect(
            a.numberBox.overlap(b.numberBox),
            0,
            reason: '${a.number} ${b.number}',
          );
          expect(a.numberBox.overlap(disc), 0, reason: a.number);
        }
      }
    });
  });

  group('S13-3: imagery for all of the map, or none', () {
    final map = mapOf(boundary: ranchBoundary, places: ranchPlaces)!;
    final all = ranchImagery().tilesFor(map);
    final needed = ranchImagery().neededFor(map);

    test('S13-3: the page needs the tiles that fill it, about 20 to 40, and '
        'those under the property are among them', () {
      expect(all.length, inInclusiveRange(12, 42));
      expect(all, containsAll(needed));
      expect(needed.length, lessThan(all.length));
      expect({for (final tile in all) tile.z}, hasLength(1));
    });

    test('S13-3: with every tile, the whole map is on imagery, with the '
        "layer's credit", () {
      final page = pageOf(map, ranchImagery(all));
      expect(page.hasImagery, isTrue);
      expect([for (final t in page.tiles) t.tile], all);
      expect(page.credit, 'Test imagery credit');
      expect(page.frame, MapBox(0, 0, map.fit.width, map.fit.height));
    });

    test('S13-3: with those under the property only, which is what "Save '
        'imagery for offline use" keeps, the map ends where they do, with '
        'none of it bare', () {
      final page = pageOf(map, ranchImagery(needed));
      expect([for (final t in page.tiles) t.tile], needed);
      expect(page.credit, 'Test imagery credit');
      final area = page.frame.width * page.frame.height;
      expect(area, lessThan(map.fit.width * map.fit.height));
      expect(
        page.tiles.fold(0.0, (sum, t) => sum + t.box.overlap(page.frame)),
        closeTo(area, 1e-3),
      );
      // The property is all in it.
      final property = map.fit.boxOf(map.bounds);
      expect(
        property.overlap(page.frame),
        closeTo(property.width * property.height, 1e-3),
      );
    });

    test('S13-3: with one tile under the property missing, a plain ground: '
        'no tile and no credit', () {
      for (final lost in needed) {
        final page = pageOf(
          map,
          ranchImagery(all.where((tile) => tile != lost)),
        );
        expect(page.hasImagery, isFalse, reason: '$lost');
        expect(page.tiles, isEmpty);
        expect(page.credit, isNull);
        expect(page.frame, MapBox(0, 0, map.fit.width, map.fit.height));
      }
      expect(pageOf(map).hasImagery, isFalse);
      expect(pageOf(map, ranchImagery()).hasImagery, isFalse);
    });

    test('S13-3: what "Save imagery for offline use" keeps is enough for '
        'imagery', () {
      final saved = planTiles(ranchBoundary, maxNativeZoom: 16, minZoom: 12);
      expect(pageOf(map, ranchImagery(saved.tiles)).hasImagery, isTrue);
    });
  });

  test('S13-4: a number is as wide as the bold face sets it', () {
    final bold = bundledFormFonts()[FormFontFile.sansBold];
    for (final text in ['7', '40', '5 to 9', '5, 6', '2, 14 to 109']) {
      expect(
        mapNumberWidth(text),
        closeTo(bold.width(text, mapNumberSize), 0.05),
        reason: text,
      );
    }
  });

  test('S13-4: numbers in few words', () {
    expect(numbersText([7]), '7');
    expect(numbersText([5, 6]), '5, 6');
    expect(numbersText([5, 6, 7, 8, 9]), '5 to 9');
    expect(numbersText([2, 5, 6, 7, 9]), '2, 5 to 7, 9');
  });

  group('S13-4: places that cover each other, and the close-ups', () {
    /// [count] boxes around ([east], [north]), too near to tell apart on
    /// the whole map.
    List<ReportFeature> cluster(
      String id,
      double east,
      double north, {
      int count = 3,
      double apart = 0.004,
    }) => [
      for (var i = 0; i < count; i++)
        ranchPlace(
          '$id$i',
          MapFeatureType.nestBox,
          PointGeometry(ranchPoint(east + apart * i, north)),
        ),
    ];
    ReportMap ranch(
      List<ReportFeature> places, [
      Set<String> worked = const {},
    ]) => mapOf(boundary: ranchBoundary, places: places, worked: worked)!;
    List<String> numbersOn(MapView view) => [
      for (final marker in view.markers) marker.number,
    ];

    test('S13-4: with every place clear of the others, no close-up', () {
      final map = ranch([for (final place in tenPlaces()) place]);
      expect(numbersOn(map.view), [for (var i = 1; i <= 10; i++) '$i']);
      expect(map.closeUps, isEmpty);
    });

    test('S13-4: places that cover each other share a marker, numbered one '
        'after the other, and a close-up shows them apart', () {
      final map = ranch(
        [...cluster('c', 0.3, 0.6), ranchPlaces.first, ranchPlaces.last],
        {'c1'},
      );
      expect(numbersOn(map.view), ['1', '2 to 4', '5']);
      final shared = map.view.markers[1];
      expect([for (final p in shared.places) p.feature.id], ['c0', 'c1', 'c2']);
      expect(shared.worked, isTrue);
      final closeUp = map.closeUps.single;
      expect((closeUp.number, closeUp.numbers), (1, '2 to 4'));
      expect(numbersOn(closeUp.view), ['2', '3', '4']);
      expect(closeUp.view.fit.zoom, greaterThan(map.fit.zoom));
      expect(map.closeUpOf(shared), same(closeUp));
    });

    test('S13-4: four close-ups at most, those with the most worked places '
        'first, then the most places, in the order of their numbers; the '
        'others keep a shared marker', () {
      final places = [
        ...cluster('a', 0.1, 0.9, count: 2),
        ...cluster('b', 0.8, 0.9, count: 5),
        ...cluster('c', 0.1, 0.5, count: 4),
        ...cluster('d', 0.8, 0.5, count: 3),
        ...cluster('e', 0.1, 0.1, count: 6),
        ...cluster('f', 0.8, 0.1, count: 2, apart: 0.003),
      ];
      List<String> closeUpsWith(Set<String> worked) => [
        for (final c in ranch(places, worked).closeUps)
          '${c.number}: ${c.numbers}',
      ];
      expect(numbersOn(ranch(places).view), [
        '1, 2',
        '3 to 7',
        '8 to 11',
        '12 to 14',
        '15 to 20',
        '21, 22',
      ]);
      // One worked place each: the most places.
      expect(closeUpsWith({'a0', 'b0', 'c0', 'd0', 'e0', 'f0'}), [
        '1: 3 to 7',
        '2: 8 to 11',
        '3: 12 to 14',
        '4: 15 to 20',
      ]);
      // Two worked in each small group: before a bigger one with one.
      expect(closeUpsWith({'a0', 'a1', 'b0', 'c0', 'd0', 'e0', 'f0', 'f1'}), [
        '1: 1, 2',
        '2: 3 to 7',
        '3: 15 to 20',
        '4: 21, 22',
      ]);
    });

    test('S13-4: a group with no work that year has no close-up, however '
        'few there are; it keeps its shared marker', () {
      final places = [
        ...cluster('a', 0.1, 0.9, count: 6),
        ...cluster('b', 0.8, 0.5, count: 2),
      ];
      final map = ranch(places, {'b1'});
      expect(numbersOn(map.view), ['1 to 6', '7, 8']);
      expect(map.closeUps.single.numbers, '7, 8');
      expect(map.closeUpOf(map.view.markers.first), isNull);
      expect(ranch(places).closeUps, isEmpty);
    });

    test('S13-4: two groups near each other share one close-up', () {
      final map = ranch(
        [
          ...cluster('a', 0.5, 0.5, count: 2, apart: 0.02),
          ...cluster('b', 0.5, 0.42, count: 2, apart: 0.02),
        ],
        {'a0', 'b0'},
      );
      expect(numbersOn(map.view), ['1, 2', '3, 4']);
      expect(map.closeUps.single.numbers, '1 to 4');
      expect(numbersOn(map.closeUps.single.view), ['1', '2', '3', '4']);
    });

    test(
      'S13-4: places at one spot have no close-up: none could part them',
      () {
        final map = ranch(
          [
            for (final id in ['a', 'b', 'c'])
              ranchPlace(
                id,
                MapFeatureType.feeder,
                PointGeometry(ranchPoint(0.4, 0.4)),
              ),
          ],
          {'a', 'b', 'c'},
        );
        expect(numbersOn(map.view), ['1 to 3']);
        expect(map.closeUps, isEmpty);
      },
    );

    test('S13-4: with 40 places, and with other crowded ranches, every '
        'place has one number, on every map it is on; every shared '
        'marker with work has a close-up with some of its places apart, '
        'unless there are four already', () {
      final random = Random(9);
      final ranches = [
        fortyPlaces(),
        for (var round = 0; round < 30; round++)
          [
            for (var i = 0; i < 20 + 4 * round; i++)
              ranchPlace(
                '$i',
                i.isEven ? MapFeatureType.nestBox : MapFeatureType.feeder,
                PointGeometry(
                  ranchPoint(
                    0.1 + 0.8 * random.nextDouble(),
                    0.1 + 0.8 * random.nextDouble(),
                  ),
                ),
              ),
          ],
      ];
      for (final (index, places) in ranches.indexed) {
        final map = ranch(places, {
          for (final (i, place) in places.indexed)
            if (i % 3 != 1) place.info.id,
        });
        final numbers = {for (final p in map.drawn) p.feature.id: p.number};
        expect(numbers.values.toSet(), {
          for (var i = 1; i <= places.length; i++) i,
        });
        expect(
          [for (final m in map.view.markers) ...m.places.map((p) => p.number)],
          [for (var i = 1; i <= places.length; i++) i],
          reason: 'ranch $index: every place is on the main map, in order',
        );
        expect(map.closeUps.length, lessThanOrEqualTo(maxCloseUps));
        for (final view in map.views) {
          for (final marker in view.markers) {
            for (final place in marker.places) {
              expect(place.number, numbers[place.feature.id]);
            }
          }
        }
        for (final marker in map.view.markers.where((m) => m.isShared)) {
          final closeUp = map.closeUpOf(marker);
          if (!marker.worked) {
            expect(closeUp, isNull, reason: 'ranch $index');
            continue;
          }
          if (closeUp == null) {
            expect(
              map.closeUps,
              hasLength(maxCloseUps),
              reason: 'ranch $index',
            );
            continue;
          }
          final apart = closeUp.view.markers.where(
            (m) => m.places.any(marker.places.contains),
          );
          expect(apart.length, greaterThan(1), reason: 'ranch $index');
          expect({
            for (final m in apart) ...m.places.map((p) => p.number),
          }, containsAll([for (final p in marker.places) p.number]));
        }
      }
    });

    test('S13-4: the tiles are those of every map, each once; a close-up has '
        'imagery by its own tiles alone', () {
      final map = ranch(fortyPlaces(), fortyWorked().toSet());
      expect(map.closeUps, hasLength(4));
      final imagery = ranchImagery();
      final all = imagery.tilesFor(map);
      expect(all.toSet(), hasLength(all.length));
      expect(all.toSet(), {
        for (final view in map.views) ...imagery.tilesOf(view),
      });
      expect(all, containsAll(imagery.neededFor(map)));

      final closeUp = map.closeUps.first.view;
      final onPhone = ranchImagery(imagery.tilesOf(closeUp));
      expect(
        layoutMapPage(map, view: closeUp, imagery: onPhone).credit,
        'Test imagery credit',
      );
      expect(layoutMapPage(map, imagery: onPhone).hasImagery, isFalse);
    });

    test('S13-4: what "Save imagery for offline use" keeps is enough for '
        'the close-ups too', () {
      final map = ranch(fortyPlaces(), fortyWorked().toSet());
      final saved = planTiles(ranchBoundary, maxNativeZoom: 16, minZoom: 12);
      for (final view in map.views) {
        expect(
          layoutMapPage(
            map,
            view: view,
            imagery: ranchImagery(saved.tiles),
          ).hasImagery,
          isTrue,
        );
      }
    });
  });
}
