import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';

Map<String, Object?> layerJson([Map<String, Object?> changes = const {}]) => {
  'id': 'usgs_imagery_only',
  'name': 'USGS imagery',
  'tileUrl':
      'https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/'
      'MapServer/tile/{z}/{y}/{x}',
  'minZoom': 0,
  'maxNativeZoom': 16,
  'tileSize': 256,
  'attribution': 'USDA, USGS The National Map: Orthoimagery.',
  'attributionUrl':
      'https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/'
      'MapServer',
  'source':
      'https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/'
      'MapServer?f=json',
  'retrieved': '2026-12-01',
  ...changes,
};

String fileJson({
  Object? format = 1,
  Object? version = 1,
  Object? layers,
  Map<String, Object?> extra = const {},
}) => jsonEncode({
  'format': ?format,
  'version': ?version,
  'layers': layers ?? [layerJson()],
  ...extra,
});

Matcher throwsFormat(String part) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(part)),
);

void main() {
  group('S03-8 AC7: base_layer.json', () {
    test('S03-8 AC7: the bundled file parses, and its first layer is the '
        'default', () {
      final layers = parseBaseLayers(
        File('assets/map/base_layer.json').readAsStringSync(),
      );
      expect(layers.format, 1);
      expect(layers.version, greaterThanOrEqualTo(1));
      expect(layers.layers, isNotEmpty);
      expect(layers.defaultLayer, same(layers.layers.first));
    });

    test('S03-8 AC15: the bundled layer holds the values read from the '
        'USGS service on 2026-12-01', () {
      final layer = parseBaseLayers(
        File('assets/map/base_layer.json').readAsStringSync(),
      ).defaultLayer;
      expect(layer.id, 'usgs_imagery_only');
      expect(
        layer.tileUrl,
        'https://basemap.nationalmap.gov/arcgis/rest/services/'
        'USGSImageryOnly/MapServer/tile/{z}/{y}/{x}',
      );
      expect(layer.minZoom, 0);
      expect(layer.maxNativeZoom, 16);
      expect(layer.tileSize, 256);
      expect(
        layer.attribution,
        'USDA, USGS The National Map: Orthoimagery. Data refreshed June, '
        '2024.v1.2',
      );
      expect(layer.retrieved, DateTime.utc(2026, 12, 1));
      // The tile address puts y before x (ArcGIS's z/y/x).
      expect(
        layer.tileUri(16, 14803, 26880).toString(),
        'https://basemap.nationalmap.gov/arcgis/rest/services/'
        'USGSImageryOnly/MapServer/tile/16/26880/14803',
      );
      expect(layer.origin.toString(), 'https://basemap.nationalmap.gov/');
    });

    test('S03-8 AC7: every field is read', () {
      final layer = parseBaseLayers(fileJson()).defaultLayer;
      expect(layer.id, 'usgs_imagery_only');
      expect(layer.name, 'USGS imagery');
      expect(layer.minZoom, 0);
      expect(layer.maxNativeZoom, 16);
      expect(layer.tileSize, 256);
      expect(layer.attribution, 'USDA, USGS The National Map: Orthoimagery.');
      expect(layer.attributionUrl, startsWith('https://'));
      expect(layer.source, endsWith('?f=json'));
      expect(layer.retrieved, DateTime.utc(2026, 12, 1));
    });

    test("S03-8 AC7: the map's deepest zoom is maxNativeZoom plus 3", () {
      final layer = parseBaseLayers(fileJson()).defaultLayer;
      expect(layer.maxZoom, 19);
      final deeper = parseBaseLayers(
        fileJson(
          layers: [
            layerJson({'maxNativeZoom': 18}),
          ],
        ),
      ).defaultLayer;
      expect(deeper.maxZoom, 21);
    });

    test('S03-8 AC7: the first of several layers is the default', () {
      final layers = parseBaseLayers(
        fileJson(
          layers: [
            layerJson({'id': 'first'}),
            layerJson({'id': 'second'}),
          ],
        ),
      );
      expect(layers.layers.map((l) => l.id), ['first', 'second']);
      expect(layers.defaultLayer.id, 'first');
    });

    test('S03-8 AC7: a tileUrl that is not https fails the parse', () {
      for (final url in [
        'http://basemap.nationalmap.gov/tile/{z}/{y}/{x}',
        'ftp://example.com/{z}/{y}/{x}',
        '//basemap.nationalmap.gov/tile/{z}/{y}/{x}',
        'https:// spaced.example.com/{z}/{y}/{x}',
      ]) {
        expect(
          () => parseBaseLayers(
            fileJson(
              layers: [
                layerJson({'tileUrl': url}),
              ],
            ),
          ),
          throwsFormat('"tileUrl" must be an https:// address'),
          reason: url,
        );
      }
    });

    test('S03-8 AC7: a tileUrl without {z}, {x} or {y} fails the parse', () {
      expect(
        () => parseBaseLayers(
          fileJson(
            layers: [
              layerJson({'tileUrl': 'https://example.com/tile/{z}/{x}'}),
            ],
          ),
        ),
        throwsFormat('must contain {y}'),
      );
    });

    test('S03-8 AC7: a missing field fails the parse', () {
      for (final key in layerJson().keys) {
        final layer = layerJson()..remove(key);
        expect(
          () => parseBaseLayers(fileJson(layers: [layer])),
          throwsA(isA<FormatException>()),
          reason: key,
        );
      }
      expect(
        () => parseBaseLayers(fileJson(format: null)),
        throwsFormat('"format" is missing'),
      );
      expect(
        () => parseBaseLayers(fileJson(version: null)),
        throwsFormat('"version"'),
      );
      expect(
        () => parseBaseLayers(jsonEncode({'format': 1, 'version': 1})),
        throwsFormat('"layers"'),
      );
    });

    test('S03-8 AC7: other bad values fail the parse (D13)', () {
      final cases = <String, Object?>{
        'format 2': fileJson(format: 2),
        'version 0': fileJson(version: 0),
        'no layers': fileJson(layers: []),
        'unknown top field': fileJson(extra: {'extra': true}),
        'unknown layer field': fileJson(
          layers: [
            layerJson({'extra': 1}),
          ],
        ),
        'bad id': fileJson(
          layers: [
            layerJson({'id': '../tiles'}),
          ],
        ),
        'repeated id': fileJson(layers: [layerJson(), layerJson()]),
        'blank name': fileJson(
          layers: [
            layerJson({'name': ' '}),
          ],
        ),
        'minZoom -1': fileJson(
          layers: [
            layerJson({'minZoom': -1}),
          ],
        ),
        'maxNativeZoom below minZoom': fileJson(
          layers: [
            layerJson({'minZoom': 10, 'maxNativeZoom': 9}),
          ],
        ),
        'maxNativeZoom 23': fileJson(
          layers: [
            layerJson({'maxNativeZoom': 23}),
          ],
        ),
        'maxNativeZoom 16.5': fileJson(
          layers: [
            layerJson({'maxNativeZoom': 16.5}),
          ],
        ),
        'tileSize 0': fileJson(
          layers: [
            layerJson({'tileSize': 0}),
          ],
        ),
        'attributionUrl http': fileJson(
          layers: [
            layerJson({'attributionUrl': 'http://example.com'}),
          ],
        ),
        'retrieved not a date': fileJson(
          layers: [
            layerJson({'retrieved': '2026-02-30'}),
          ],
        ),
        'not JSON': '{',
        'not an object': '[]',
      };
      for (final MapEntry(:key, :value) in cases.entries) {
        expect(
          () => parseBaseLayers(value! as String),
          throwsA(isA<FormatException>()),
          reason: key,
        );
      }
    });
  });
}
