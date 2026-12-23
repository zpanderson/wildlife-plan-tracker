// S13-3 (B3): what the report's map page holds and where it goes: the
// year's places by number, imagery for all of it or none, and its credit.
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
  MapPage pageOf(ReportMap map, [MapImagery? imagery]) => layoutMapPage(
    map,
    numberFont: bundledFormFonts()[FormFontFile.sansBold],
    imagery: imagery,
  );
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
}
