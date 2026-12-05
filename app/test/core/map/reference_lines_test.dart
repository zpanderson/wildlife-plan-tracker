// S04-17 (unit): the outline of Texas and the county lines' data. The
// asset against the Census Bureau cut-out it is generated from (AC1), the
// strict parser (AC2), the counties against counties.json (AC3), the
// scene's reference line (AC4), the lines the overview draws by zoom (AC5,
// AC7), texasBounds (AC8), and the asset read with no request (AC5, AC6).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';

import '../../../tool/generate_reference_lines.dart';
import '../../support/fixture_ecoregions.dart' show diskCountyDirectory;
import '../../support/import_rules.dart' show directiveUris;

const assetPath = 'assets/map/reference_lines.json';

String assetText() => File(assetPath).readAsStringSync();
String cutOutText() => File(referenceLinesCutOut).readAsStringSync();

Map<String, Object?> decode(String text) =>
    jsonDecode(text) as Map<String, Object?>;

ReferenceLinesData shipped() => parseReferenceLines(assetText());

/// A small valid file: two counties and three lines (an edge, a border
/// and a closed island), which tests change one thing in.
Map<String, Object?> small() => {
  'format': 1,
  'version': 1,
  'source': {
    'name': 'Fixture lines',
    'url': 'https://lines.example/2023/',
    'retrieved': '2026-12-05',
    'license': 'Fixture terms',
  },
  'maxZoom': 10,
  'counties': [
    {
      'fips': '48001',
      'name': 'Anderson',
      'labelPoint': [-95.67, 31.85],
      'labelRadiusM': 21300,
    },
    {
      'fips': '48003',
      'name': 'Andrews',
      'labelPoint': [-102.77, 32.30],
      'labelRadiusM': 24300,
    },
  ],
  'lines': [
    {
      'counties': ['48001'],
      'points': [
        [-95.0, 31.0],
        [-95.1, 31.1],
      ],
    },
    {
      'counties': ['48001', '48003'],
      'points': [
        [-96.0, 31.0],
        [-96.1, 31.1],
        [-96.2, 31.0],
      ],
    },
    {
      'counties': ['48003'],
      'points': [
        [-97.0, 27.0],
        [-97.1, 27.1],
        [-97.2, 27.0],
        [-97.0, 27.0],
      ],
    },
  ],
};

ReferenceLinesData parse(Map<String, Object?> file) =>
    parseReferenceLines(jsonEncode(file));

/// Expects [file] to fail with a message containing every one of [words].
void expectError(Map<String, Object?> file, List<String> words) {
  expect(
    () => parse(file),
    throwsA(
      isA<FormatException>().having(
        (e) => e.message,
        'message',
        allOf([for (final w in words) contains(w)]),
      ),
    ),
  );
}

Map<String, Object?> sourceOf(Map<String, Object?> file) =>
    file['source']! as Map<String, Object?>;
List<Object?> countiesOf(Map<String, Object?> file) =>
    file['counties']! as List<Object?>;
List<Object?> linesOf(Map<String, Object?> file) =>
    file['lines']! as List<Object?>;
Map<String, Object?> countyAt(Map<String, Object?> file, int i) =>
    countiesOf(file)[i]! as Map<String, Object?>;
Map<String, Object?> lineAt(Map<String, Object?> file, int i) =>
    linesOf(file)[i]! as Map<String, Object?>;

/// A file with [lineCount] lines of [pointsEach] points each (one county
/// on each), and [countyCount] counties.
Map<String, Object?> sized({
  int countyCount = 1,
  int lineCount = 1,
  int pointsEach = 2,
}) {
  final file = small();
  file['counties'] = [
    for (var i = 0; i < countyCount; i++)
      {
        'fips': '${10000 + i}',
        'name': 'County $i',
        'labelPoint': [-99.0, 31.0],
        'labelRadiusM': 1000,
      },
  ];
  file['lines'] = [
    for (var i = 0; i < lineCount; i++)
      {
        'counties': ['10000'],
        'points': [
          for (var j = 0; j < pointsEach; j++) [-99.0 + j * 1e-5, 31.0],
        ],
      },
  ];
  return file;
}

void main() {
  group('S04-17 AC1: the asset is generated from the cut-out', () {
    test(
      'S04-17 AC1: assets/map/reference_lines.json is what '
      'tool/generate_reference_lines.dart writes from the Census cut-out',
      () {
        expect(generateReferenceLines(cutOutText()), assetText());
      },
    );

    test('S04-17 AC1: its counties, lines, maxZoom, retrieved and license '
        'are the cut-out\'s; the test fails when any differs', () {
      final asset = decode(assetText());
      final cutOut = decode(cutOutText());
      expect(asset['counties'], cutOut['counties']);
      expect(asset['lines'], cutOut['lines']);
      expect(asset['maxZoom'], cutOut['maxZoom']);
      final source = asset['source']! as Map<String, Object?>;
      expect(source['retrieved'], cutOut['retrieved']);
      expect(source['license'], cutOut['license']);

      // A cut-out changed in any of them writes another asset.
      for (final change in <void Function(Map<String, Object?>)>[
        (c) => c['maxZoom'] = 12.5,
        (c) => c['retrieved'] = '2027-01-05',
        (c) => c['license'] = '${c['license']} Changed.',
        (c) => (countiesOf(c).first! as Map)['name'] = 'Andersen',
        (c) => ((lineAt(c, 0)['points']! as List).first! as List)[0] = -95.0,
      ]) {
        final changed = decode(cutOutText());
        change(changed);
        expect(generateReferenceLines(jsonEncode(changed)), isNot(assetText()));
      }
    });

    test('S04-17 AC1: format 1, version 1, its source (About\'s row text, the '
        'Bureau\'s directory for the 2023 files, retrieved Dec 5, 2026), '
        'maxZoom 10, 254 counties and 796 lines: 123 with one county and 673 '
        'with two, 19,231 points to 5 decimal places', () {
      final asset = decode(assetText());
      expect(asset.keys, [
        'format',
        'version',
        'source',
        'maxZoom',
        'counties',
        'lines',
      ]);
      expect(asset['format'], 1);
      expect(asset['version'], 1);
      expect(asset['maxZoom'], 10);
      final source = asset['source']! as Map<String, Object?>;
      expect(source.keys, ['name', 'url', 'retrieved', 'license']);
      expect(
        source['name'],
        'State outline and county lines: U.S. Census Bureau, 2023 '
        'cartographic boundary files',
      );
      expect(source['url'], 'https://www2.census.gov/geo/tiger/GENZ2023/shp/');
      expect(source['retrieved'], '2026-12-05');
      expect(source['license'], contains('U.S. Census Bureau'));
      expect(source['license'], contains('1:500,000'));
      expect(source['license'], isNot(contains('public domain')));

      final counties = countiesOf(asset);
      expect(counties, hasLength(254));
      for (final county in counties) {
        expect((county! as Map).keys, [
          'fips',
          'name',
          'labelPoint',
          'labelRadiusM',
        ]);
      }
      final lines = linesOf(asset);
      expect(lines, hasLength(796));
      final byCount = <int, int>{};
      var points = 0;
      for (final line in lines) {
        final map = line! as Map<String, Object?>;
        expect(map.keys, ['counties', 'points']);
        final n = (map['counties']! as List).length;
        byCount[n] = (byCount[n] ?? 0) + 1;
        points += (map['points']! as List).length;
      }
      expect(byCount, {1: 123, 2: 673});
      expect(points, 19231);

      // Every coordinate in the file has at most 5 decimal places, and
      // most have 5.
      final numbers = RegExp(r'-?\d+\.(\d+)')
          .allMatches(assetText().substring(assetText().indexOf('"counties"')));
      expect(numbers.length, greaterThan(2 * 19231));
      expect(numbers.every((m) => m[1]!.length <= 5), isTrue);
      expect(
        numbers.where((m) => m[1]!.length == 5).length,
        greaterThan(30000),
      );
    });

    test('S04-17 AC1: the file is under 500 KB', () {
      final bytes = File(assetPath).lengthSync();
      expect(bytes, lessThan(500000));
      debugPrint('S04-17 AC1: reference_lines.json is $bytes bytes');
    });
  });

  group('S04-17 AC2: the parser is strict', () {
    test('S04-17 AC2: the shipped asset parses, as does the small file', () {
      final data = shipped();
      expect(data.format, 1);
      expect(data.version, 1);
      expect(data.maxZoom, 10);
      expect(data.counties, hasLength(254));
      expect(data.lines, hasLength(796));
      expect(data.stateEdge, hasLength(123));
      expect(data.countyLines, hasLength(673));
      expect(data.source.retrieved, DateTime.utc(2026, 12, 5));
      expect(
        data.source.url,
        'https://www2.census.gov/geo/tiger/GENZ2023/shp/',
      );
      final anderson = data.counties.first;
      expect(anderson.fips, '48001');
      expect(anderson.name, 'Anderson');
      expect(anderson.labelPoint, GeoPoint(31.85825, -95.67242));
      expect(anderson.labelRadiusM, 21300);
      expect(parse(small()).lines, hasLength(3));
    });

    test('S04-17 AC2: a closed line (its first point repeated as its last) '
        'is valid', () {
      final line = parse(small()).lines.last;
      expect(line.points.first, line.points.last);
      expect(line.isStateEdge, isTrue);
      expect(
        shipped().stateEdge.where((l) => l.points.first == l.points.last),
        hasLength(27),
      );
    });

    test('S04-17 AC2: an unknown format', () {
      expectError(small()..['format'] = 2, ['"format"', '2']);
      expectError(small()..remove('format'), ['"format"', 'missing']);
    });

    test('S04-17 AC2: a missing key, at each level, is named', () {
      for (final key in ['version', 'source', 'maxZoom', 'counties', 'lines']) {
        expectError(small()..remove(key), ['"$key" is missing']);
      }
      for (final key in ['name', 'url', 'retrieved', 'license']) {
        final file = small();
        sourceOf(file).remove(key);
        expectError(file, ['"source"', '"$key" is missing']);
      }
      for (final key in ['fips', 'name', 'labelPoint', 'labelRadiusM']) {
        final file = small();
        countyAt(file, 1).remove(key);
        expectError(file, ['county', '"$key" is missing']);
      }
      for (final key in ['counties', 'points']) {
        final file = small();
        lineAt(file, 2).remove(key);
        expectError(file, ['line 2', '"$key" is missing']);
      }
      expectError(small()..['extra'] = 1, ['unknown key "extra"']);
    });

    test('S04-17 AC2: a coordinate out of range, in a line or a label '
        'point', () {
      var file = small();
      (lineAt(file, 1)['points']! as List)[1] = [-181.0, 31.0];
      expectError(file, ['line 1 point 1', 'longitude', 'out of range']);
      file = small();
      (lineAt(file, 0)['points']! as List)[0] = [-95.0, 90.5];
      expectError(file, ['line 0 point 0', 'latitude', 'out of range']);
      file = small();
      countyAt(file, 0)['labelPoint'] = [-95.0, -91.0];
      expectError(file, ['county 48001', 'labelPoint', 'latitude']);
      file = small();
      countyAt(file, 0)['labelPoint'] = [-95.0];
      expectError(file, ['labelPoint', '[longitude, latitude]']);
      // The ends of the ranges are in range.
      file = small();
      (lineAt(file, 0)['points']! as List)[0] = [-180.0, -90.0];
      (lineAt(file, 0)['points']! as List)[1] = [180.0, 90.0];
      expect(parse(file).lines.first.points.last, GeoPoint(90, 180));
    });

    test('S04-17 AC2: a fips that repeats', () {
      final file = small();
      countyAt(file, 1)['fips'] = '48001';
      expectError(file, ['48001', 'repeats']);
    });

    test('S04-17 AC2: a line that names a county the file doesn\'t have, or '
        'the same county twice', () {
      var file = small();
      lineAt(file, 1)['counties'] = ['48001', '48999'];
      expectError(file, ['line 1', '48999', "isn't a county in the file"]);
      file = small();
      lineAt(file, 1)['counties'] = ['48003', '48003'];
      expectError(file, ['line 1', '48003', 'twice']);
    });

    test('S04-17 AC2: a line with no county or more than two', () {
      var file = small();
      lineAt(file, 0)['counties'] = <String>[];
      expectError(file, ['line 0', 'one or two counties']);
      file = small()
        ..['counties'] = [
          ...countiesOf(small()),
          {
            'fips': '48005',
            'name': 'Angelina',
            'labelPoint': [-94.6, 31.2],
            'labelRadiusM': 18800,
          },
        ];
      lineAt(file, 1)['counties'] = ['48001', '48003', '48005'];
      expectError(file, ['line 1', 'one or two counties']);
    });

    test('S04-17 AC2: a line with fewer than 2 points', () {
      final file = small();
      lineAt(file, 0)['points'] = [
        [-95.0, 31.0],
      ];
      expectError(file, ['line 0', '"points"', '2 or more']);
    });

    test('S04-17 AC2: a labelRadiusM that isn\'t above 0', () {
      for (final radius in [0, -100, 'wide']) {
        final file = small();
        countyAt(file, 1)['labelRadiusM'] = radius;
        expectError(file, ['county 48003', 'labelRadiusM', 'above 0']);
      }
    });

    test('S04-17 AC2: a maxZoom that isn\'t a multiple of 0.5 from 0 to 22 '
        '(10.5 passes and 10.25 fails)', () {
      for (final zoom in [0, 0.5, 10, 10.5, 12.5, 22]) {
        expect(
          parse(small()..['maxZoom'] = zoom).maxZoom,
          zoom,
          reason: '$zoom',
        );
      }
      for (final zoom in [10.25, 10.1, -0.5, 22.5, 23, '10']) {
        expectError(small()..['maxZoom'] = zoom, [
          '"maxZoom"',
          'multiple of 0.5',
        ]);
      }
    });

    test('S04-17 AC2: at most 30,000 points (30,000 pass and 30,001 '
        'fail)', () {
      final atCap = sized(lineCount: 15, pointsEach: 2000);
      expect(
        parse(atCap).lines.fold<int>(0, (n, l) => n + l.points.length),
        maxReferencePoints,
      );
      expect(maxReferencePoints, 30000);
      final over = sized(lineCount: 15, pointsEach: 2000);
      ((lineAt(over, 14)['points']! as List)).add([-98.0, 31.0]);
      expectError(over, ['more than 30000 points']);
    });

    test('S04-17 AC2: at most 2,000 lines (2,000 pass and 2,001 fail)', () {
      expect(maxReferenceLines, 2000);
      expect(parse(sized(lineCount: 2000)).lines, hasLength(2000));
      expectError(sized(lineCount: 2001), ['2001 lines', 'at most 2000']);
    });

    test('S04-17 AC2: at most 1,000 counties (1,000 pass and 1,001 fail)', () {
      expect(maxReferenceCounties, 1000);
      expect(parse(sized(countyCount: 1000)).counties, hasLength(1000));
      expectError(sized(countyCount: 1001), ['1001 counties', 'at most 1000']);
    });

    test('S04-17 AC2: other malformed values are named', () {
      expectError(small()..['version'] = 0, ['"version"']);
      var file = small();
      sourceOf(file)['url'] = 'http://lines.example/';
      expectError(file, ['"url"', 'https://']);
      file = small();
      sourceOf(file)['retrieved'] = '2026-02-30';
      expectError(file, ['"retrieved"', 'real date']);
      file = small();
      countyAt(file, 0)['fips'] = '4801';
      expectError(file, ['"fips"', 'five digits']);
      expect(() => parseReferenceLines('[]'), throwsA(isA<FormatException>()));
      expect(() => parseReferenceLines('{'), throwsA(isA<FormatException>()));
    });
  });

  group('S04-17 AC3: the counties are counties.json\'s', () {
    test('S04-17 AC3: the 254 counties\' FIPS codes and names equal '
        'counties.json\'s, spelling included (CAD-1)', () {
      final lines = {for (final c in shipped().counties) c.fips: c.name};
      final directory = {
        for (final c in diskCountyDirectory().counties) c.fips: c.name,
      };
      expect(lines, hasLength(254));
      expect(lines, directory);
    });
  });

  group('S04-17 AC4: SceneReferenceLine\'s color and width', () {
    final ring = [GeoPoint(30, -98), GeoPoint(31, -98)];

    test('S04-17 AC4: they default to opaque white and 1.5 dp; '
        'referenceLineColor is 0xFFFFFFFF', () {
      expect(referenceLineColor, 0xFFFFFFFF);
      expect(referenceLineWidth, 1.5);
      final line = SceneReferenceLine(id: 'texas', rings: [ring]);
      expect(line.color, 0xFFFFFFFF);
      expect(line.width, 1.5);
    });

    test('S04-17 AC4: both are part of == and hashCode', () {
      final line = SceneReferenceLine(id: 'texas', rings: [ring]);
      final same = SceneReferenceLine(id: 'texas', rings: [ring.toList()]);
      expect(same, line);
      expect(same.hashCode, line.hashCode);
      final colored = SceneReferenceLine(
        id: 'texas',
        rings: [ring],
        color: 0xFFBDBDBD,
      );
      final wide = SceneReferenceLine(id: 'texas', rings: [ring], width: 1);
      expect(colored, isNot(line));
      expect(colored.hashCode, isNot(line.hashCode));
      expect(wide, isNot(line));
      expect(wide.hashCode, isNot(line.hashCode));
      expect(
        SceneReferenceLine(id: 'texas', rings: [ring.reversed.toList()]),
        isNot(line),
      );
      expect(SceneReferenceLine(id: 'other', rings: [ring]), isNot(line));
    });
  });

  group('S04-17 AC5, AC7: the overview\'s lines, made once', () {
    final lines = OverviewReferenceLines(shipped());

    test('S04-17 AC5: the lines with one county are one reference line '
        '"texas", 1.5 dp, opaque white; the lines with two aren\'t in it', () {
      final texas = lines.texas;
      expect(texas.id, 'texas');
      expect(texas.color, 0xFFFFFFFF);
      expect(texas.width, 1.5);
      expect(stateEdgeColor, 0xFFFFFFFF);
      expect(stateEdgeWidth, 1.5);
      expect(texas.rings, hasLength(123));
      expect(texas.rings.fold<int>(0, (n, r) => n + r.length), 6130);
      expect([for (final l in shipped().stateEdge) l.points], texas.rings);
    });

    test('S04-17 AC5: shown while the grouping zoom is at most maxZoom (10): '
        'at a camera zoom of 10.4 (10.0) and not at 10.5; none before the '
        'camera has a zoom', () {
      double group(double zoom) => (zoom * 2).floorToDouble() / 2;
      expect(lines.at(group(10.4)), [lines.texas]);
      expect(lines.at(group(5.2)), [lines.texas]);
      expect(lines.at(10), [lines.texas]);
      expect(lines.at(group(10.5)), isEmpty);
      expect(lines.at(15), isEmpty);
      expect(lines.at(null), isEmpty);
    });

    test('S04-17 AC7: the same objects every time, in the same list', () {
      final first = lines.at(6);
      expect(identical(lines.at(9.5), first), isTrue);
      expect(identical(first.single, lines.texas), isTrue);
      expect(identical(lines.at(10.5), lines.at(14)), isTrue);
    });
  });

  group('S04-17 AC8: texasBounds holds the asset', () {
    test('S04-17 AC8: every point of every line and every label point of '
        'the asset is inside texasBounds, unchanged', () {
      expect(
        texasBounds,
        isA<Object>().having(
          (b) => (texasBounds.southWest, texasBounds.northEast),
          'corners',
          (GeoPoint(25.8, -106.7), GeoPoint(36.6, -93.5)),
        ),
      );
      final data = shipped();
      var points = 0;
      for (final line in data.lines) {
        for (final point in line.points) {
          expect(texasBounds.contains(point), isTrue, reason: '$point');
          points++;
        }
      }
      for (final county in data.counties) {
        expect(
          texasBounds.contains(county.labelPoint),
          isTrue,
          reason: county.name,
        );
      }
      expect(points, 19231);
    });

    test('S04-17 AC8: the two Natural Earth files are gone from '
        'docs/design/data/, and the Census cut-out is there', () {
      expect(
        File('../docs/design/data/texas-counties-natural-earth-10m.json')
            .existsSync(),
        isFalse,
      );
      expect(
        File('../docs/design/data/texas-outline-natural-earth-50m.json')
            .existsSync(),
        isFalse,
      );
      expect(File(referenceLinesCutOut).existsSync(), isTrue);
    });
  });

  group('S04-17 AC5, AC6: the lines come from the app\'s own assets', () {
    test('S04-17 AC5: no request is made for the lines: their parser and '
        'provider import nothing that reaches the network, and the provider '
        'reads the bundled asset', () {
      for (final path in [
        'lib/core/map/reference_lines.dart',
        'lib/core/map/reference_lines_provider.dart',
        'lib/core/domain/map/reference_data.dart',
      ]) {
        final source = File(path).readAsStringSync();
        for (final uri in directiveUris(source)) {
          expect(
            uri,
            isNot(
              anyOf(
                startsWith('package:http'),
                equals('dart:io'),
                contains('tile_store'),
                contains('tile_source'),
              ),
            ),
            reason: path,
          );
        }
      }
      final provider = File('lib/core/map/reference_lines_provider.dart')
          .readAsStringSync();
      expect(provider, contains('rootBundle.load(referenceLinesAssetPath)'));
      expect(provider, contains("'assets/map/reference_lines.json'"));
      // assets/map/ is bundled.
      expect(File('pubspec.yaml').readAsStringSync(), contains('assets/map/'));
    });
  });
}
