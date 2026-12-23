// S13-3 (B3): the map page in a really built PDF: its words, its imagery's
// bytes, and its size with the most tiles a page has.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_map.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart'
    show mapBytesEstimate;
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/pdf_bytes.dart';
import '../../../support/report_copy_fakes.dart';
import '../../../support/report_map_fixtures.dart';

/// What a tile is taken to be, on the high side for a 256 by 256 JPEG of
/// aerial imagery. Not measured on the real layer.
const _tileBytes = 20000;

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('s13_3_pdf_'));
  tearDown(() => folder.deleteSync(recursive: true));

  final fonts = bundledFormFonts();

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
}

String _words(String text) => text.replaceAll(RegExp(r'\s+'), ' ');

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
