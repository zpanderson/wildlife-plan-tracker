// S13-3 (B3), S13-4 (B4): the map pages in a really built PDF: its words, its imagery's
// bytes, and its size with the most tiles a page has.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_map.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart'
    show mapBytesEstimate;
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';
import 'package:wildlife_plan_tracker/core/report/render_isolate.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/pdf_bytes.dart';
import '../../../support/report_copy_fakes.dart';
import '../../../support/report_fixtures.dart';
import '../../../support/report_map_fixtures.dart';

/// What a tile is taken to be, on the high side for a 256 by 256 JPEG of
/// aerial imagery. Not measured on the real layer.
const _tileBytes = 20000;

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('s13_3_pdf_'));
  tearDown(() => folder.deleteSync(recursive: true));

  final fonts = bundledFormFonts();
  final brush = planPractice(
    'brush',
    Activity.habitatControl,
    description: 'Brush management',
  );

  Future<Uint8List> built(
    YearReport report, {
    Map<TileId, Uint8List> tiles = const {},
    Iterable<TileId>? onPhone,
  }) async {
    final path = p.join(folder.path, 'report.pdf');
    await const PdfReportRenderer().render(
      reportRenderJob(
        report,
        fonts,
        mapImagery: ranchImagery(onPhone ?? tiles.keys),
        mapTiles: tiles,
      ),
      path,
    );
    return File(path).readAsBytesSync();
  }

  Map<TileId, Uint8List> jpegsFor(ReportMap map, {int bytes = 2000}) => {
    for (final (i, tile) in ranchImagery().tilesFor(map).indexed)
      tile: headerJpeg(256, 256, payload: bytes, seed: i + 1),
  };

  /// The file's JPEG streams.
  List<Uint8List> jpegsIn(PdfBytes pdf) => [
    for (final image in pdf.images.values)
      if (image.head.contains('/DCTDecode')) image.data!,
  ];

  String mapPageOf(PdfBytes pdf) =>
      pdf.pageTexts.singleWhere((text) => text.contains('2026 map'));

  test('S13-3: each JPEG tile goes into the PDF byte for byte, once', () async {
    final report = ranchReport();
    final tiles = jpegsFor(report.map!);
    final jpegs = jpegsIn(PdfBytes(await built(report, tiles: tiles)));
    expect(jpegs, hasLength(tiles.length));
    for (final MapEntry(key: tile, value: bytes) in tiles.entries) {
      expect(
        jpegs.where((jpeg) => _same(jpeg, bytes)),
        hasLength(1),
        reason: '$tile',
      );
    }
  });

  test('S13-3: the size of a map page with at least 30 tiles is its tiles '
      'and under 50 KB more, under 1 MB in all', () async {
    // A square ranch, 1.35 times the invented one, whose page has the most
    // tiles.
    final report = ranchReport(
      boundary: const BoundaryReading.none(),
      places: [
        for (final (i, (east, north)) in [
          (0.0, 0.0), (1.35, 0.0), (1.35, 2.0), (0.0, 2.0), //
        ].indexed)
          ranchPlace(
            '$i',
            MapFeatureType.feeder,
            PointGeometry(ranchPoint(east, north)),
          ),
      ],
    );
    final tiles = jpegsFor(report.map!, bytes: _tileBytes);
    expect(tiles.length, greaterThanOrEqualTo(30));
    final tileBytes = tiles.values.fold(0, (sum, tile) => sum + tile.length);

    final none = await built(
      ranchReport(places: [], boundary: const BoundaryReading.none()),
    );
    final plain = await built(report);
    final imagery = await built(report, tiles: tiles);
    // ignore: avoid_print
    print(
      'S13-3: ${tiles.length} tiles of $tileBytes bytes; the map page adds '
      '${imagery.length - none.length} bytes with imagery, '
      '${plain.length - none.length} without',
    );
    final page = imagery.length - none.length;
    expect(page - tileBytes, inInclusiveRange(0, 50 * 1000));
    expect(page, lessThan(1000 * 1000));
    // The estimate the review shows is near it.
    expect(page, inInclusiveRange(mapBytesEstimate ~/ 2, mapBytesEstimate * 2));
  });

  test("S13-3: the page's words: the title, the north arrow, the scale, "
      'every number, the credit, the legend and the list', () async {
    final report = ranchReport();
    final text = mapPageOf(
      PdfBytes(await built(report, tiles: jpegsFor(report.map!))),
    );
    for (final words in [
      'Home Ranch · 2026 map',
      'N',
      '2,000 ft',
      'Imagery: Test imagery credit',
      'Work logged in 2026',
      'No work logged in 2026',
      'Property boundary',
      'Box 1',
      'North plot',
      'Night route',
      'Feeder 4',
      'Main gate',
    ]) {
      expect(text, contains(words));
    }
    for (var number = 1; number <= 5; number++) {
      // On the map and in the list.
      expect(
        RegExp('(?<![0-9])$number(?![0-9])').allMatches(text).length,
        greaterThanOrEqualTo(2),
        reason: '$number',
      );
    }
    expect(text, isNot(contains("wasn't on this phone")));
  });

  test(
    'S13-3: on a plain ground, no picture, and the line that says so',
    () async {
      final pdf = PdfBytes(await built(ranchReport()));
      expect(jpegsIn(pdf), isEmpty);
      expect(
        _words(mapPageOf(pdf)),
        contains(
          "Aerial imagery wasn't on this phone when this report was built.",
        ),
      );
    },
  );

  test("S13-3: a tile that can't be read, or whose bytes are missing, "
      "doesn't fail the build: the others are drawn", () async {
    final report = ranchReport();
    final tiles = jpegsFor(report.map!);
    final all = tiles.keys.toList();
    tiles[all[0]] = Uint8List.fromList(utf8.encode('not a picture'));
    tiles[all[1]] = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
    tiles.remove(all[2]);
    final pdf = PdfBytes(await built(report, tiles: tiles, onPhone: all));
    expect(jpegsIn(pdf), hasLength(all.length - 3));
    expect(mapPageOf(pdf), contains('Main gate'));
  });

  group('S13-4: the key and the close-ups', () {
    test('S13-4: a worst-case report, 500 entries with notes and the longest details at '
        '40 places, with '
        'imagery on all five maps: built within the time limit, the maps '
        'under 2 MB, each tile in it once', () async {
      final places = fortyPlaces();
      final report = reportOf(
        practices: [brush],
        features: places,
        boundary: BoundaryReading.readable(tenPlacesBoundary),
        entries: [
          for (var i = 0; i < 500; i++)
            workEntry(
              'e$i',
              DateTime.utc(2026, 1 + i % 12, 1 + i % 28),
              practice: brush,
              amount: 1.5,
              featureIds: [
                for (var j = 0; j < 20; j++) places[(i + j) % 40].info.id,
              ],
              notes: 'Note $i. ${'Fence line checked and repaired. ' * 20}',
            ),
        ],
        details: {for (var i = 0; i < 500; i++) 'e$i': longAnswers(i)},
      );
      final map = report.map!;
      expect(map.closeUps, hasLength(4));
      final tiles = jpegsFor(map, bytes: _tileBytes);
      final tileBytes = tiles.values.fold(0, (sum, t) => sum + t.length);
      final path = p.join(folder.path, 'worst.pdf');
      final clock = Stopwatch()..start();
      final job = reportRenderJob(
        report,
        fonts,
        mapImagery: ranchImagery(tiles.keys),
        mapTiles: tiles,
      );
      final run = await RenderRun.start(const PdfReportRenderer(), job, path);
      final outcome = await run.outcome;
      clock.stop();
      expect(outcome, isA<RenderDone>());
      final rendered = (outcome as RenderDone).report;
      final plain = await const PdfReportRenderer().render(
        reportRenderJob(report, fonts),
        p.join(folder.path, 'plain.pdf'),
      );
      final maps = rendered.bytes - plain.bytes;
      // ignore: avoid_print
      print(
        'S13-4: five maps, ${tiles.length} tiles of $tileBytes bytes; '
        '${rendered.pageCount} pages, ${rendered.bytes} bytes, laid out and '
        'rendered in ${clock.elapsedMilliseconds} ms; the imagery adds $maps',
      );
      expect(clock.elapsed, lessThan(renderTimeLimit));
      expect(maps - tileBytes, inInclusiveRange(0, 50 * 1000));
      expect(maps, lessThan(2000 * 1000));
      final pdf = PdfBytes(File(path).readAsBytesSync());
      expect(jpegsIn(pdf), hasLength(tiles.length));
      final words = [for (final text in pdf.pageTexts) _words(text)];
      final mapPages = [
        for (final text in words)
          if (text.contains('2026 map') || text.contains('Close-up ')) text,
      ].where((text) => text.contains('Imagery: Test imagery credit'));
      expect(mapPages, hasLength(5));
    });

    test('S13-4: each number of the main map and of each close-up is '
        'printed on its page', () async {
      final report = ranchReport(places: fortyPlaces(), worked: fortyWorked());
      final pages = [
        for (final text in PdfBytes(await built(report)).pageTexts)
          _words(text),
      ];
      final map = report.map!;
      for (final (title, view) in [
        ('2026 map', map.view),
        for (final c in map.closeUps) ('Close-up ${c.number}: ', c.view),
      ]) {
        final page = pages.singleWhere((text) => text.contains(title));
        for (final marker in view.markers) {
          expect(page, contains(marker.number), reason: title);
        }
      }
    });

    test("S13-4: a place's photo is drawn once in the file, in the key, and "
        "an entry's once in the appendix", () async {
      final report = reportOf(
        practices: [brush],
        features: ranchPlaces,
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: [
          for (final (id, entry, place) in [
            ('p1', 'e1', null),
            ('p2', null, 'feeder'),
          ])
            ReportPhoto(
              id: id,
              entryId: entry,
              featureId: place,
              position: 1,
              origin: PhotoOrigin.camera,
              includeInReport: true,
              addedOn: DateTime.utc(2026, 5, 5),
              caption: 'Caption of $id',
              isOnPhone: true,
            ),
        ],
      );
      ReportImageCopy copy(String id, int seed) {
        final bytes = headerJpeg(1280, 960, payload: 3000, seed: seed);
        final file = File(p.join(folder.path, '$id.jpg'))
          ..writeAsBytesSync(bytes);
        return ReportImageCopy(
          path: file.path,
          width: 1280,
          height: 960,
          bytes: bytes.length,
        );
      }

      final path = p.join(folder.path, 'photos.pdf');
      await const PdfReportRenderer().render(
        reportRenderJob(
          report,
          fonts,
          images: ReportImages(
            photos: {'p1': copy('p1', 1), 'p2': copy('p2', 2)},
          ),
        ),
        path,
      );
      final pdf = PdfBytes(File(path).readAsBytesSync());
      expect(jpegsIn(pdf), hasLength(2));
      final words = [for (final text in pdf.pageTexts) _words(text)];
      final all = words.join(' ');
      expect('Caption of p1'.allMatches(all), hasLength(1));
      expect('Caption of p2'.allMatches(all), hasLength(1));
      final inKey = words.singleWhere((t) => t.contains('Caption of p2'));
      expect(inKey, contains('Main gate'));
      expect(inKey, isNot(contains('Caption of p1')));
    });
  });
}

String _words(String text) => text.replaceAll(RegExp(r'\s+'), ' ');

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
