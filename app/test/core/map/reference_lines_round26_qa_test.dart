// QA round 26 (v0.4.0): S04-17, the outline of Texas and the county lines'
// data. What the developer's reference_lines_test.dart leaves open: more
// malformed files (each value of the wrong type or shape, at each level),
// oversized ones (one line over the cap, a cap reached by the last line,
// label points not counted), the generator given a cut-out that lacks a
// key, the shipped data's shape for S04-45 (each county closed by its
// lines, its label point inside them, the state's edge closed), and
// `at`'s edges for other `maxZoom` values.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';

import '../../../tool/generate_reference_lines.dart';
import 'reference_lines_test.dart'
    show
        countyAt,
        cutOutText,
        expectError,
        lineAt,
        parse,
        shipped,
        sized,
        small,
        sourceOf;

/// Expects the raw [json] to fail with a message containing every one of
/// [words].
void expectRawError(String json, List<String> words) {
  expect(
    () => parseReferenceLines(json),
    throwsA(
      isA<FormatException>().having(
        (e) => e.message,
        'message',
        allOf([for (final w in words) contains(w)]),
      ),
    ),
  );
}

/// [small]'s JSON with [from] replaced by [to] once.
String smallWith(String from, String to) {
  final json = jsonEncode(small());
  expect(json, contains(from));
  return json.replaceFirst(from, to);
}

/// [small] decoded from its JSON, so any value of any type can be put in.
Map<String, Object?> loose() =>
    jsonDecode(jsonEncode(small())) as Map<String, Object?>;

/// The shipped asset's counties and lines, as the file has them.
Map<String, Object?> shippedJson() =>
    jsonDecode(File('assets/map/reference_lines.json').readAsStringSync())
        as Map<String, Object?>;

String key(GeoPoint p) => '${p.longitude},${p.latitude}';

void main() {
  group('QA S04-17 AC2: malformed files are refused, naming what is '
      'wrong', () {
    test('QA S04-17 AC2: not a JSON object', () {
      expectRawError('', ['not valid JSON']);
      expectRawError('"lines"', ['must be a JSON object']);
      expectRawError('42', ['must be a JSON object']);
      expectRawError('null', ['must be a JSON object']);
    });

    test('QA S04-17 AC2: format and version of the wrong type', () {
      for (final format in ['1', 1.0, null, true]) {
        expectError(loose()..['format'] = format, ['"format"']);
      }
      for (final version in [1.5, '1', true, -1, null]) {
        expectError(loose()..['version'] = version, [
          '"version"',
          'positive whole number',
        ]);
      }
    });

    test('QA S04-17 AC2: a fips that isn\'t five ASCII digits', () {
      for (final fips in [
        '480011',
        '4800a',
        ' 48001',
        '48001 ',
        '',
        '٤٨٠٠١', // Arabic-Indic digits.
        48001,
        null,
      ]) {
        final file = loose();
        countyAt(file, 0)['fips'] = fips;
        // The line that names 48001 would fail later: the fips is first.
        expectError(file, ['"fips"', 'five digits']);
      }
    });

    test('QA S04-17 AC2: a county name that isn\'t clean text', () {
      for (final name in ['Anderson  County', ' Anderson', 'Anderson ', '']) {
        final file = loose();
        countyAt(file, 0)['name'] = name;
        expectError(file, ['county 48001', '"name"']);
      }
      final file = loose();
      countyAt(file, 0)['name'] = 7;
      expectError(file, ['"name"']);
    });

    test('QA S04-17 AC2: infinite numbers (1e400 decodes to infinity) are '
        'refused as out of range', () {
      expectRawError(smallWith('"maxZoom":10', '"maxZoom":1e400'), [
        '"maxZoom"',
      ]);
      expectRawError(
        smallWith('"labelRadiusM":21300', '"labelRadiusM":1e400'),
        ['labelRadiusM', 'above 0'],
      );
      expectRawError(smallWith('[-95.0,31.0]', '[-1e400,31.0]'), [
        'line 0 point 0',
        'longitude',
        'out of range',
      ]);
      expectRawError(smallWith('[-95.0,31.0]', '[-95.0,1e400]'), [
        'line 0 point 0',
        'latitude',
        'out of range',
      ]);
    });

    test('QA S04-17 AC2: maxZoom of the wrong type', () {
      for (final zoom in [true, null, <int>[], 0.499]) {
        expectError(loose()..['maxZoom'] = zoom, ['"maxZoom"']);
      }
    });

    test('QA S04-17 AC2: points of the wrong shape', () {
      for (final point in [
        [-95.0, 31.0, 0.0],
        ['-95.0', '31.0'],
        [-95.0],
        null,
        '-95.0,31.0',
        {'lon': -95.0, 'lat': 31.0},
      ]) {
        final file = loose();
        (lineAt(file, 1)['points']! as List)[2] = point;
        expectError(file, ['line 1 point 2', '[longitude, latitude]']);
      }
      final file = loose();
      lineAt(file, 1)['points'] = 'none';
      expectError(file, ['line 1', '"points"', '2 or more']);
    });

    test('QA S04-17 AC2: a line\'s counties of the wrong type', () {
      for (final counties in [
        [48001],
        [null],
        ['48001', 48003],
      ]) {
        final file = loose();
        lineAt(file, 1)['counties'] = counties;
        expectError(file, ['line 1', "isn't a county in the file"]);
      }
      for (final counties in ['48001', null, <String, Object?>{}]) {
        final file = loose();
        lineAt(file, 1)['counties'] = counties;
        expectError(file, ['line 1', 'one or two counties']);
      }
    });

    test('QA S04-17 AC2: an unknown key at each level', () {
      var file = loose();
      sourceOf(file)['publisher'] = 'Someone';
      expectError(file, ['"source"', 'unknown key "publisher"']);
      file = loose();
      countyAt(file, 1)['area'] = 1;
      expectError(file, ['county 48003', 'unknown key "area"']);
      file = loose();
      lineAt(file, 2)['closed'] = true;
      expectError(file, ['line 2', 'unknown key "closed"']);
    });

    test('QA S04-17 AC2: a source, a county or a line that isn\'t an '
        'object, and empty or missing lists', () {
      expectError(loose()..['source'] = 'Census', ['"source"', 'object']);
      var file = loose();
      (file['counties']! as List)[1] = '48003';
      expectError(file, ['county 1 must be an object']);
      file = loose();
      (file['lines']! as List)[0] = 3;
      expectError(file, ['line 0 must be an object']);
      expectError(loose()..['counties'] = <Object?>[], ['"counties"']);
      expectError(loose()..['counties'] = <String, Object?>{}, ['"counties"']);
      expectError(loose()..['lines'] = <Object?>[], ['"lines"']);
    });

    test('QA S04-17 AC2: the source\'s url, date and license', () {
      for (final url in [
        'https://',
        'ftp://lines.example/',
        'www2.census.gov/geo/',
        '',
      ]) {
        final file = loose();
        sourceOf(file)['url'] = url;
        expectError(file, ['"source"', '"url"']);
      }
      for (final date in ['2026-12-5', '05/12/2026', '2026-13-01', '']) {
        final file = loose();
        sourceOf(file)['retrieved'] = date;
        expectError(file, ['"source"', '"retrieved"']);
      }
      final file = loose();
      sourceOf(file)['license'] = '';
      expectError(file, ['"source"', '"license"']);
    });
  });

  group('QA S04-17 AC2: oversized files', () {
    test('QA S04-17 AC2: 30,000 points pass with 1,000 counties: label '
        'points aren\'t counted', () {
      final file = sized(countyCount: 1000, lineCount: 15, pointsEach: 2000);
      final data = parse(file);
      expect(data.counties, hasLength(1000));
      expect(
        data.lines.fold<int>(0, (n, l) => n + l.points.length),
        maxReferencePoints,
      );
    });

    test('QA S04-17 AC2: one line of 30,001 points fails, naming the '
        'line', () {
      expectError(sized(pointsEach: 30001), [
        'more than 30000 points',
        'line 0',
        '30001',
      ]);
    });

    test('QA S04-17 AC2: a cap passed by the last line fails, naming that '
        'line', () {
      final file = sized(lineCount: 2, pointsEach: 2);
      lineAt(file, 0)['points'] = [
        for (var j = 0; j < 29999; j++) [-99.0 + j * 1e-5, 31.0],
      ];
      expectError(file, ['more than 30000 points', 'line 1', '30001']);
    });

    test('QA S04-17 AC2: a file far over every cap (200,000 points in one '
        'line) fails, and soon', () {
      final watch = Stopwatch()..start();
      expectError(sized(pointsEach: 200000), ['more than 30000 points']);
      expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    });

    test('QA S04-17 AC2: 2,000 lines of 15 points (30,000) pass, and the '
        '1,000th county may be named by a line', () {
      final file = sized(countyCount: 1000, lineCount: 2000, pointsEach: 15);
      lineAt(file, 1999)['counties'] = ['10000', '10999'];
      final data = parse(file);
      expect(data.lines, hasLength(2000));
      expect(data.lines.last.counties, ['10000', '10999']);
      expect(data.countyLines, hasLength(1));
    });
  });

  group('QA S04-17 AC1: the generator', () {
    test('QA S04-17 AC1: a cut-out without its maxZoom, retrieved or '
        'license can\'t be generated from (it throws rather than writing '
        'an asset without them)', () {
      for (final key in ['maxZoom', 'retrieved', 'license', 'counties']) {
        final cutOut = jsonDecode(cutOutText()) as Map<String, Object?>;
        cutOut.remove(key);
        expect(
          () => generateReferenceLines(jsonEncode(cutOut)),
          throwsA(anything),
          reason: key,
        );
      }
    });

    test('QA S04-17 AC1: a county with a key the cut-out added is copied '
        'without it, so the asset still parses; a cut-out maxZoom of 10.25 '
        'writes an asset the parser refuses', () {
      final cutOut = jsonDecode(cutOutText()) as Map<String, Object?>;
      ((cutOut['counties']! as List).first! as Map)['area'] = 1;
      expect(
        parseReferenceLines(generateReferenceLines(jsonEncode(cutOut)))
            .counties,
        hasLength(254),
      );
      cutOut['maxZoom'] = 10.25;
      expect(
        () => parseReferenceLines(generateReferenceLines(jsonEncode(cutOut))),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('QA S04-17 (for S04-45): the shipped lines\' shape', () {
    test('QA S04-17: each county is closed by its own lines (every end '
        'point meets an even number of them), and its label point lies '
        'inside them', () {
      final data = shipped();
      final byCounty = <String, List<ReferenceBorder>>{};
      for (final line in data.lines) {
        for (final fips in line.counties) {
          (byCounty[fips] ??= []).add(line);
        }
      }
      expect(byCounty.keys.toSet(), {for (final c in data.counties) c.fips});
      for (final county in data.counties) {
        final lines = byCounty[county.fips]!;
        final ends = <String, int>{};
        for (final line in lines) {
          for (final p in [line.points.first, line.points.last]) {
            ends[key(p)] = (ends[key(p)] ?? 0) + 1;
          }
        }
        expect(
          ends.values.where((n) => n.isOdd),
          isEmpty,
          reason: '${county.fips} ${county.name} is not closed',
        );
        // Even-odd: a ray east from the label point crosses its lines an
        // odd number of times.
        final x = county.labelPoint.longitude;
        final y = county.labelPoint.latitude;
        var inside = false;
        for (final line in lines) {
          for (var i = 1; i < line.points.length; i++) {
            final a = line.points[i - 1];
            final b = line.points[i];
            if ((a.latitude > y) != (b.latitude > y)) {
              final at =
                  a.longitude +
                  (y - a.latitude) *
                      (b.longitude - a.longitude) /
                      (b.latitude - a.latitude);
              if (at > x) inside = !inside;
            }
          }
        }
        expect(inside, isTrue, reason: '${county.name}\'s label point');
      }
    });

    test('QA S04-17: the state\'s edge is closed (each end point of a '
        'one-county line meets another), with 27 islands; no line repeats '
        'a point in a row', () {
      final data = shipped();
      final ends = <String, int>{};
      for (final line in data.stateEdge) {
        for (final p in [line.points.first, line.points.last]) {
          ends[key(p)] = (ends[key(p)] ?? 0) + 1;
        }
      }
      expect(ends.values.where((n) => n.isOdd), isEmpty);
      final closed = [
        for (final line in data.lines)
          if (line.points.first == line.points.last) line,
      ];
      expect(closed, hasLength(27));
      expect(closed.every((l) => l.isStateEdge), isTrue);
      expect(closed.every((l) => l.points.length >= 4), isTrue);
      for (final line in data.lines) {
        for (var i = 1; i < line.points.length; i++) {
          expect(line.points[i], isNot(line.points[i - 1]));
        }
      }
    });

    test('QA S04-17: the asset\'s top-level keys are the six of AC1, and '
        'its source names the Bureau\'s 2023 directory only', () {
      final json = shippedJson();
      expect(json.keys.toList(), [
        'format',
        'version',
        'source',
        'maxZoom',
        'counties',
        'lines',
      ]);
      final source = json['source']! as Map<String, Object?>;
      expect(source['url'], 'https://www2.census.gov/geo/tiger/GENZ2023/shp/');
      expect(source['license'], contains('U.S. Census Bureau'));
      expect(source['license'], contains('1:500,000'));
      expect(json['maxZoom'], 10);
    });
  });

  group('QA S04-17 AC5: at() for other maxZoom values', () {
    ReferenceLinesData withMaxZoom(num zoom) =>
        parse(loose()..['maxZoom'] = zoom);

    test('QA S04-17 AC5: maxZoom 0 shows at 0 only; 22 at every zoom; 10.5 '
        'at 10.5 and not 11', () {
      var lines = OverviewReferenceLines(withMaxZoom(0));
      expect(lines.at(0), [lines.texas]);
      expect(lines.at(0.5), isEmpty);
      lines = OverviewReferenceLines(withMaxZoom(22));
      expect(lines.at(22), [lines.texas]);
      lines = OverviewReferenceLines(withMaxZoom(10.5));
      expect(lines.at(10.5), [lines.texas]);
      expect(lines.at(11), isEmpty);
      expect(lines.at(null), isEmpty);
    });

    test('QA S04-17 AC5: the texas line is the one-county lines in file '
        'order, opaque white and 1.5 dp, and equals one made again from '
        'the same file', () {
      final data = shipped();
      final a = OverviewReferenceLines(data).texas;
      final b = OverviewReferenceLines(data).texas;
      expect(identical(a, b), isFalse);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.color, 0xFFFFFFFF);
      expect(a.width, 1.5);
      expect(a.rings, [for (final l in data.stateEdge) l.points]);
      final moved = SceneReferenceLine(
        id: a.id,
        rings:
            [
                for (final ring in a.rings) [...ring],
              ]
              ..last = [
                ...a.rings.last.take(a.rings.last.length - 1),
                GeoPoint(0, 0),
              ],
      );
      expect(moved == a, isFalse);
    });
  });
}
