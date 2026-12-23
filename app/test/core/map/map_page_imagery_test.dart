// S13-3 (B3): getting the report map page's tiles before a build, with
// `http`'s MockClient, a temporary folder and tiles made here. No network.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/map_page_imagery.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import '../../support/report_copy_fakes.dart' show headerJpeg;
import '../../support/report_map_fixtures.dart';

final _layer = BaseLayer(
  id: 'test_imagery',
  name: 'Test imagery',
  tileUrl: 'https://tiles.example.com/tile/{z}/{y}/{x}',
  minZoom: 0,
  maxNativeZoom: 16,
  tileSize: 256,
  attribution: 'Test imagery credit',
  attributionUrl: 'https://tiles.example.com/',
  source: 'https://tiles.example.com/?f=json',
  retrieved: DateTime.utc(2026, 12, 1),
);

final _tile = headerJpeg(256, 256, payload: 200);

void main() {
  late Directory support;
  setUp(() => support = Directory.systemTemp.createTempSync('s13_3_tiles_'));
  tearDown(() => support.deleteSync(recursive: true));

  final map = ranchReport().map!;
  final wanted = ranchImagery().tilesFor(map);
  final needed = ranchImagery().neededFor(map);

  late List<String> requests;
  setUp(() => requests = []);

  /// The page's imagery over a server that answers with [answer].
  MapPageImagery imagery(
    Future<http.Response> Function(http.Request request) answer, {
    Duration limit = const Duration(seconds: 30),
    Future<BaseLayer> Function()? layer,
  }) {
    final store = TileStore(
      client: MockClient((request) {
        requests.add(request.url.path);
        return answer(request);
      }),
      supportFolder: () async => support,
      clock: () => DateTime.utc(2026, 12, 23),
    );
    return MapPageImagery(
      store: store,
      downloader: TileStoreDownloader(store),
      layer: layer ?? () async => _layer,
      limit: limit,
    );
  }

  Future<http.Response> tile(http.Request _) async =>
      http.Response.bytes(_tile, 200, headers: {'content-type': 'image/jpeg'});
  Future<http.Response> offline(http.Request request) =>
      throw http.ClientException('No connection', request.url);

  String pathOf(TileId tile) => '/tile/${tile.z}/${tile.y}/${tile.x}';

  Future<void> keep(Iterable<TileId> tiles, {Uint8List? bytes}) async {
    final store = imagery(offline).store;
    for (final tile in tiles) {
      final file = await store.fileFor(_layer.id, tile.z, tile.x, tile.y);
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes ?? _tile);
    }
  }

  test('S13-3: the tiles the store lacks are fetched, no other, and the '
      "page gets them all with the layer's credit", () async {
    await keep(wanted.take(3));
    final page = (await imagery(tile).tilesFor(map))!;
    expect(requests.toSet(), {for (final t in wanted.skip(3)) pathOf(t)});
    expect(requests, hasLength(wanted.length - 3));
    expect(page.bytes.keys.toSet(), wanted.toSet());
    expect(page.imagery.onPhone, wanted.toSet());
    expect(page.imagery.attribution, 'Test imagery credit');
    expect(page.bytes.values, everyElement(orderedEquals(_tile)));
  });

  test('S13-3: with every tile on the phone, nothing is requested', () async {
    await keep(wanted);
    final page = (await imagery(offline).tilesFor(map))!;
    expect(requests, isEmpty);
    expect(page.bytes, hasLength(wanted.length));
  });

  test("S13-3: a stored file that isn't an image is fetched again", () async {
    await keep(wanted);
    await keep([wanted[4]], bytes: Uint8List.fromList(List.filled(80, 65)));
    final page = (await imagery(tile).tilesFor(map))!;
    expect(requests, [pathOf(wanted[4])]);
    expect(page.bytes, hasLength(wanted.length));
  });

  test('S13-3: with no signal, it gives what the phone has and never '
      'throws', () async {
    await keep(needed);
    final page = (await imagery(offline).tilesFor(map))!;
    expect(page.imagery.onPhone, needed.toSet());
    expect(page.bytes.keys.toSet(), needed.toSet());
  });

  test("S13-3: at most two requests are open at once, the tile store's own "
      'limit', () async {
    var open = 0;
    var most = 0;
    await imagery((request) async {
      open++;
      if (open > most) most = open;
      await Future<void>.delayed(const Duration(milliseconds: 1));
      open--;
      return tile(request);
    }).tilesFor(map);
    expect(most, 2);
  });

  test('S13-3: a server that never answers holds a build no longer than the '
      'limit, 60 seconds in the app', () async {
    await keep(needed.take(2));
    final page = await imagery(
      (_) => Completer<http.Response>().future,
      limit: const Duration(milliseconds: 50),
    ).tilesFor(map).timeout(const Duration(seconds: 10));
    expect(page!.bytes, hasLength(2));
    final store = imagery(offline).store;
    expect(
      MapPageImagery(
        store: store,
        downloader: TileStoreDownloader(store),
        layer: () async => _layer,
      ).limit,
      const Duration(seconds: 60),
    );
  });

  test('S13-3: "Stop" ends the wait at once, and no other tile is '
      'requested', () async {
    final stopped = Completer<void>();
    final gates = <Completer<void>>[];
    final getting = imagery((request) async {
      final gate = Completer<void>();
      gates.add(gate);
      await gate.future;
      return tile(request);
    }).tilesFor(map, stopped: stopped.future);
    while (gates.length < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    stopped.complete();
    await getting.timeout(const Duration(seconds: 10));
    for (final gate in gates.toList()) {
      gate.complete();
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(requests, hasLength(2));
  });

  test("S13-3: a layer file that can't be read gives none", () async {
    expect(
      await imagery(
        tile,
        layer: () async => throw const FormatException('Not JSON'),
      ).tilesFor(map),
      isNull,
    );
    expect(requests, isEmpty);
  });

  test('S13-3: the map has its imagery on the phone when every tile under '
      'the property is there; asking requests nothing', () async {
    final page = imagery(tile);
    expect(await page.isOnPhone(map), isFalse);
    await keep(needed.skip(1));
    expect(await page.isOnPhone(map), isFalse);
    await keep(needed.take(1));
    expect(await page.isOnPhone(map), isTrue);
    expect(requests, isEmpty);
  });

  test("S13-4: a build gets every map's tiles, the close-ups' too", () async {
    final crowded = ranchReport(
      places: fortyPlaces(),
      worked: fortyWorked(),
    ).map!;
    final every = ranchImagery().tilesFor(crowded);
    expect({for (final t in every) t.z}.length, greaterThan(1));
    final page = (await imagery(tile).tilesFor(crowded))!;
    expect(requests.toSet(), {for (final t in every) pathOf(t)});
    expect(requests, hasLength(every.length));
    expect(page.bytes.keys.toSet(), every.toSet());
    expect(await imagery(offline).isOnPhone(crowded), isTrue);
  });
}
