// QA round 4, S02-2: the bundled ecoregions.json against QA's own reading of
// the Comptroller's 96-354 Exhibit 3 (PDF page 9, printed page 7, retrieved
// 2026-11-30 01:26 UTC, SHA-256 eea2f54f…0c645) and the Texas A&M
// publication's Table 1 (p. 5), the build inputs in tool/ecoregions, and more
// malformed files for the parser. The values below were read by QA from the
// rendered page, independently of the developer's CSVs and tests.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';

const _comptrollerUrl =
    'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf';

// dart format off
/// Exhibit 3, "Wildlife Use Requirement Ranges for Appraisal Districts (when
/// applicable*)", as QA read it: region, then the standard acreage min and
/// max, then the WMPA/ES min and max (not used by the app).
const _exhibit3 = <(String, double, double, double, double)>[
  ('Blackland Prairie', 12.5, 16.7, 10, 11.1),
  ('Cross Timbers and Prairies', 14.3, 20, 11.1, 12.5),
  ('Edwards Plateau (Eastern)', 14.3, 20, 11.1, 12.5),
  ('Edwards Plateau (Western)', 25, 50, 16.7, 20),
  ('Gulf Prairies and Marshes (Lower Coast)', 25, 50, 16.7, 20),
  ('Gulf Prairies and Marshes (Upper Coast)', 12.5, 16.7, 10, 11.1),
  ('High Plains', 25, 50, 16.7, 25),
  ('Pineywoods', 12.5, 16.7, 10, 11.1),
  ('Post Oak Savannah', 12.5, 16.7, 10, 11.1),
  ('Rolling Plains', 25, 50, 16.7, 20),
  ('South Texas Plains', 25, 50, 16.7, 20),
  ('Trans Pecos', 33.3, 100, 20, 25),
];

/// The Texas A&M publication's Table 1 (standard acreages), as QA read it,
/// with the Exhibit 3 region each row names in its own wording.
const _aandmTable1 = <(String, String, double, double)>[
  ('Trans Pecos', 'Trans Pecos', 33.3, 100),
  ('High Plains', 'High Plains', 25, 50),
  ('Lower Gulf Prairies and Marshes', 'Gulf Prairies and Marshes (Lower Coast)', 25, 50),
  ('Rolling Plains', 'Rolling Plains', 25, 50),
  ('South Texas Plains', 'South Texas Plains', 25, 50),
  ('Western Edwards Plateau', 'Edwards Plateau (Western)', 25, 50),
  ('Eastern Edwards Plateau', 'Edwards Plateau (Eastern)', 14.3, 20),
  ('Cross Timbers and Prairies', 'Cross Timbers and Prairies', 14.3, 20),
  ('Blackland Prairie', 'Blackland Prairie', 12.5, 16.7),
  ('Post Oak Savannah', 'Post Oak Savannah', 12.5, 16.7),
  ('Pineywoods', 'Pineywoods', 12.5, 16.7),
  ('Upper Gulf Prairies and Marshes', 'Gulf Prairies and Marshes (Upper Coast)', 12.5, 16.7),
];
// dart format on

/// AC3's four parts, by the half of the region they name.
const _parts = {
  '(Eastern)': 'in the eastern part',
  '(Western)': 'in the western part',
  '(Upper Coast)': 'on the upper coast',
  '(Lower Coast)': 'on the lower coast',
};

final _text = File('assets/catalog/ecoregions.json').readAsStringSync();
final _knownFips = [
  for (final c in parseCountyDirectory(
    File('assets/catalog/counties.json').readAsStringSync(),
  ).counties)
    c.fips,
];

EcoregionData _parse(Object doc) =>
    parseEcoregionData(jsonEncode(doc), knownFips: _knownFips);

Map<String, Object?> _bundled() => jsonDecode(_text) as Map<String, Object?>;

List<Map<String, Object?>> _list(Object? value) =>
    (value! as List<Object?>).cast<Map<String, Object?>>();

/// The rows of a CSV under tool/ecoregions, without `#` comments.
List<Map<String, String>> _toolCsv(String name) {
  final lines = File('../tool/ecoregions/$name')
      .readAsLinesSync()
      .where((l) => l.trim().isNotEmpty && !l.startsWith('#'))
      .toList();
  final header = lines.first.split(',');
  return [
    for (final line in lines.skip(1))
      {for (final (i, cell) in line.split(',').indexed) header[i]: cell.trim()},
  ];
}

Matcher _refused(List<String> parts) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf([for (final p in parts) contains(p)]),
  ),
);

void main() {
  final data = parseEcoregionData(_text, knownFips: _knownFips);

  group('QA S02-2: the bundled file', () {
    test('QA S02-2 AC1 AC2 AC3: the file has exactly the notes\' shape, one source, and the build script\'s formatting', () {
      final raw = _bundled();
      expect(raw.keys.toList(), [
        'format', // S02-22 AC1
        'version',
        'updated',
        'sources',
        'ecoregions',
      ]);
      // Since the Q84 re-check (2026-11-30): 96-354 for the ranges, plus
      // TPWD's seven planning guidelines for the names.
      expect(raw['version'], 1);
      expect(raw['updated'], '2026-11-30');
      final sources = _list(raw['sources']);
      expect(sources, hasLength(8));
      expect(sources.first, {
        'id': 'comptroller_96_354',
        'name':
            'Texas Comptroller of Public Accounts, Guidelines for '
            'Qualification of Agricultural Land in Wildlife Management Use '
            '(96-354), Exhibit 3',
        'url': _comptrollerUrl,
        'retrievedOn': '2026-11-30',
      });
      for (final s in sources.skip(1)) {
        expect(s['id'], startsWith('tpwd_guidelines_'));
        expect(
          s['url'],
          startsWith('https://tpwd.texas.gov/publications/pwdpubs/media/'),
        );
        expect(s['retrievedOn'], '2026-11-30');
      }
      for (final e in _list(raw['ecoregions'])) {
        expect(e.keys.toList(), [
          'key',
          'name',
          'source',
          'recheck',
          'guidelinesUrl',
          'minimumAcresRanges',
        ], reason: '${e['key']}');
        expect(
          e['guidelinesUrl'],
          startsWith(
            'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
          ),
          reason: '${e['key']}',
        );
        expect(e['recheck'], isFalse, reason: '${e['key']}');
        expect(
          e['source'],
          startsWith('tpwd_guidelines_'),
          reason: '${e['key']}',
        );
        for (final r in _list(e['minimumAcresRanges'])) {
          expect(r.keys.toList(), [
            'region',
            'part',
            'min',
            'max',
            'source',
          ], reason: '${e['key']}');
          expect(r['min'], isA<num>());
          expect(r['max'], isA<num>());
        }
      }
      // Round 1's fields are gone, and there is no county list (AC4).
      for (final gone in [
        'counties',
        'minimumAcres',
        'minimumAcresRange',
        'verified',
        'note',
      ]) {
        expect(_text.contains('"$gone"'), isFalse, reason: gone);
      }
      // Written by JsonEncoder.withIndent('  ') with a final newline, as
      // build_ecoregions.dart writes it: not edited by hand.
      expect(_text, '${const JsonEncoder.withIndent('  ').convert(raw)}\n');
    });

    test('QA S02-2 AC3 AC7: the ranges are Exhibit 3\'s standard columns as QA read them (never the WMPA/ES columns), each region used once', () {
      final ranges = [for (final e in data.ecoregions) ...e.minimumAcresRanges];
      expect(
        {for (final r in ranges) r.region: (r.min, r.max)},
        {for (final row in _exhibit3) row.$1: (row.$2, row.$3)},
      );
      // Each of the 12 regions is in the file exactly once.
      expect(ranges, hasLength(12));
      expect({for (final r in ranges) r.region}, hasLength(12));
      for (final (region, _, _, wmpaMin, wmpaMax) in _exhibit3) {
        final r = ranges.singleWhere((r) => r.region == region);
        expect((r.min, r.max), isNot((wmpaMin, wmpaMax)), reason: region);
        expect(r.source, 'comptroller_96_354', reason: region);
      }
      // Texas A&M's Table 1 gives the same standard ranges.
      for (final (aandm, region, min, max) in _aandmTable1) {
        final r = ranges.singleWhere((r) => r.region == region);
        expect((r.min, r.max), (min, max), reason: aandm);
      }
      expect(data.highestMinimumAcresMax, 100);
    });

    test('QA S02-2 AC3: a split ecoregion\'s parts are AC3\'s four, matching their halves; a single range has no part and its region is the ecoregion\'s name', () {
      for (final e in data.ecoregions) {
        final ranges = e.minimumAcresRanges;
        if (ranges.length == 1) {
          expect(ranges.single.part, isNull, reason: e.key);
          // TPWD's "Trans-Pecos" is Exhibit 3's "Trans Pecos" (Q84).
          expect(
            ranges.single.region,
            e.key == 'trans_pecos' ? 'Trans Pecos' : e.name,
            reason: e.key,
          );
          continue;
        }
        expect(ranges, hasLength(2), reason: e.key);
        for (final r in ranges) {
          final half = _parts.keys.singleWhere((h) => r.region.endsWith(h));
          expect(r.part, _parts[half], reason: r.region);
          expect(r.region, '${e.name} $half', reason: r.region);
        }
      }
      expect({
        for (final e in data.ecoregions)
          for (final r in e.minimumAcresRanges)
            if (r.part != null) r.part!,
      }, _parts.values.toSet());
      // In the file's order: eastern before western, upper before lower
      // coast, as Q79's table lists them.
      expect(
        data.minimumAcresRangesFor('edwards_plateau')!.map((r) => r.part),
        ['in the eastern part', 'in the western part'],
      );
      expect(
        data
            .minimumAcresRangesFor('gulf_prairies_and_marshes')!
            .map((r) => r.part),
        ['on the upper coast', 'on the lower coast'],
      );
    });

    test('QA S02-2 AC2 AC8: Q79\'s permanent keys, unique names, file order by name, and the lookups on the real file', () {
      expect(data.ecoregions.map((e) => e.key), [
        'blackland_prairies',
        'cross_timbers_and_prairies',
        'edwards_plateau',
        'gulf_prairies_and_marshes',
        'high_plains',
        'pineywoods',
        'post_oak_savannah',
        'rolling_plains',
        'south_texas_plains',
        'trans_pecos',
      ]);
      expect({
        for (final e in data.ecoregions) e.name.toLowerCase(),
      }, hasLength(10));
      for (final e in data.ecoregions) {
        expect(data.byKey(e.key), same(e));
        expect(data.matchName('  ${e.name.toUpperCase()}\t')?.key, e.key);
        expect(data.minimumAcresRangesFor(e.key), e.minimumAcresRanges);
      }
      // Lookups are exact: keys are case-sensitive, and other wordings
      // match no name. Since the Q84 re-check the file has TPWD's
      // "Trans-Pecos", so 96-354's "Trans Pecos" no longer matches, and
      // Exhibit 4's "Blackland Prairies" still doesn't.
      expect(data.minimumAcresRangesFor('EDWARDS_PLATEAU'), isNull);
      expect(data.minimumAcresRangesFor('llano_uplift'), isNull);
      expect(data.matchName('Trans-Pecos')?.key, 'trans_pecos');
      expect(data.matchName('Trans Pecos'), isNull);
      expect(data.matchName('Blackland Prairies'), isNull);
      expect(data.matchName('Edwards Plateau (Eastern)'), isNull);
      // No county list: every one of the 254 counties gets [].
      for (final fips in _knownFips) {
        expect(data.ecoregionsForCounty(fips), isEmpty, reason: fips);
      }
    });

    test('QA S02-2 AC6: the build inputs in tool/ecoregions agree with the bundled file, and every value records PDF page 9 (printed page 7)', () {
      final ranges = _toolCsv('exhibit3_ranges.csv');
      expect(ranges, hasLength(12));
      for (final row in ranges) {
        final r = [for (final e in data.ecoregions) ...e.minimumAcresRanges]
            .singleWhere((r) => r.region == row['region']);
        expect(r.min, double.parse(row['min']!), reason: row['region']);
        expect(r.max, double.parse(row['max']!), reason: row['region']);
        expect((row['pdf_page'], row['printed_page']), ('9', '7'));
      }
      final mapping = _toolCsv('ecoregions.csv');
      String? key;
      final regionsByKey = <String, List<(String, String?)>>{};
      for (final row in mapping) {
        if (row['key']!.isNotEmpty) {
          key = row['key'];
          final e = data.byKey(key!)!;
          expect(row['name'], e.name);
          // Since the Q84 re-check: the TPWD guideline the name was read
          // in, and that PDF's page.
          expect(row['name_source'], e.source);
          expect(row['name_source'], startsWith('tpwd_guidelines_'));
          expect(int.parse(row['name_pdf_page']!), greaterThan(0));
        }
        final part = row['part'] ?? '';
        regionsByKey.putIfAbsent(key!, () => []).add((
          row['region']!,
          part.isEmpty ? null : part,
        ));
      }
      expect(regionsByKey, {
        for (final e in data.ecoregions)
          e.key: [for (final r in e.minimumAcresRanges) (r.region, r.part)],
      });
    });
  });

  group('QA S02-2 AC5: more malformed files', () {
    Map<String, Object?> doc() => _bundled();
    Map<String, Object?> ecoregion(Map<String, Object?> d, String key) =>
        _list(d['ecoregions']).singleWhere((e) => e['key'] == key);

    test('QA S02-2 AC5: the bundled file is the valid baseline', () {
      expect(_parse(doc()).ecoregions, hasLength(10));
    });

    test('QA S02-2 AC5: padded or empty names, regions and parts, and values of the wrong type, name the ecoregion', () {
      final cases = <(String, void Function(Map<String, Object?>))>[
        ('name', (e) => e['name'] = ' Trans Pecos'),
        ('name', (e) => e['name'] = ''),
        ('name', (e) => e['name'] = null),
        ('recheck', (e) => e['recheck'] = 'true'),
        ('recheck', (e) => e['recheck'] = null),
        (
          'guidelinesUrl',
          (e) => e['guidelinesUrl'] = 'http://tpwd.texas.gov/x',
        ),
        ('guidelinesUrl', (e) => e['guidelinesUrl'] = 'https://'),
        ('guidelinesUrl', (e) => e['guidelinesUrl'] = 5),
        ('minimumAcresRanges', (e) => e['minimumAcresRanges'] = null),
        ('minimumAcresRanges', (e) => e['minimumAcresRanges'] = {'min': 1}),
        ('region', (e) => _list(e['minimumAcresRanges']).single['region'] = ''),
        (
          'region',
          (e) =>
              _list(e['minimumAcresRanges']).single['region'] = 'Trans Pecos ',
        ),
        ('part', (e) => _list(e['minimumAcresRanges']).single['part'] = ''),
        ('min', (e) => _list(e['minimumAcresRanges']).single['min'] = '33.3'),
        ('max', (e) => _list(e['minimumAcresRanges']).single['max'] = true),
        ('min', (e) => _list(e['minimumAcresRanges']).single.remove('min')),
        (
          'source',
          (e) => _list(e['minimumAcresRanges']).single.remove('source'),
        ),
      ];
      for (final (field, edit) in cases) {
        final d = doc();
        edit(ecoregion(d, 'trans_pecos'));
        expect(
          () => _parse(d),
          _refused(['trans_pecos', 'index 9']),
          reason: field,
        );
      }
    });

    test('QA S02-2 AC5: recheck false is refused unless the name\'s source is on https://tpwd.texas.gov/ (look-alike hosts too)', () {
      for (final url in [
        _comptrollerUrl,
        'https://tpwd.texas.gov.evil.example/list',
        'https://evil.example/tpwd.texas.gov/',
        'https://www.tpwd.texas.gov/list',
        'https://TPWD.texas.gov/list',
      ]) {
        final d = doc();
        // Since the Q84 re-check the file has eight sources: change the
        // one Pineywoods' name comes from.
        final id = ecoregion(d, 'pineywoods')['source'];
        _list(d['sources']).singleWhere((s) => s['id'] == id)['url'] = url;
        ecoregion(d, 'pineywoods')['recheck'] = false;
        expect(
          () => _parse(d),
          _refused(['pineywoods', 'recheck']),
          reason: url,
        );
      }
      final d = doc();
      _list(d['sources']).add({
        'id': 'tpwd_ecoregions',
        'name': 'TPWD ecoregions',
        'url':
            'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
        'retrievedOn': '2026-11-29',
      });
      ecoregion(d, 'pineywoods')
        ..['source'] = 'tpwd_ecoregions'
        ..['recheck'] = false;
      expect(_parse(d).byKey('pineywoods')!.recheck, isFalse);
    });

    test('QA S02-2 AC5: range edges: 0.01 and 1,000 are accepted, 1,000 to 1,000 and 0.001 are not; Infinity from JSON is refused', () {
      void setRange(Map<String, Object?> d, Object? min, Object? max) {
        final r = _list(ecoregion(d, 'trans_pecos')['minimumAcresRanges']);
        r.single['min'] = min;
        r.single['max'] = max;
      }

      var d = doc();
      setRange(d, 0.01, 1000);
      expect(_parse(d).minimumAcresRangesFor('trans_pecos')!.single.max, 1000);
      d = doc();
      setRange(d, 999.99, 1000);
      expect(_parse(d).minimumAcresRangesFor('trans_pecos'), hasLength(1));
      for (final (min, max) in <(Object?, Object?)>[
        (1000, 1000),
        (0.001, 1),
        (16.7, 16.7),
        (100, 33.3),
        (-0.0, 10),
      ]) {
        d = doc();
        setRange(d, min, max);
        expect(() => _parse(d), _refused(['trans_pecos']), reason: '$min–$max');
      }
      // JSON can carry 1e400, which Dart reads as Infinity.
      final text = jsonEncode(doc()).replaceFirst('"max":100.0', '"max":1e400');
      expect(text, contains('1e400'));
      expect(
        () => parseEcoregionData(text, knownFips: _knownFips),
        _refused(['trans_pecos', 'max']),
      );
    });

    test('QA S02-2 AC5: a duplicate source id, a source with padding, version 1.0 or "1", and dates that aren\'t real are refused', () {
      final cases =
          // The Comptroller's source is the first of the file's eight since
          // the Q84 re-check, and `updated` is 2026-11-30.
          <(String, void Function(Map<String, Object?>), List<String>)>[
            (
              'duplicate source',
              (d) => _list(d['sources']).add({..._list(d['sources']).first}),
              ['comptroller_96_354', 'duplicate'],
            ),
            (
              'padded source name',
              (d) => _list(d['sources']).first['name'] = 'Comptroller ',
              ['comptroller_96_354', 'name'],
            ),
            (
              'source id with a capital',
              (d) => _list(d['sources']).first['id'] = 'Comptroller',
              ['Comptroller', 'id'],
            ),
            ('version 1.0', (d) => d['version'] = 1.0, ['version']),
            ('version "1"', (d) => d['version'] = '1', ['version']),
            ('updated Nov 31', (d) => d['updated'] = '2026-11-31', ['updated']),
            (
              'updated padded',
              (d) => d['updated'] = ' 2026-11-29',
              ['updated'],
            ),
            (
              'retrievedOn Feb 29 2026',
              (d) => _list(d['sources']).first['retrievedOn'] = '2026-02-29',
              ['comptroller_96_354', 'retrievedOn'],
            ),
            (
              'retrievedOn the day after updated',
              (d) => _list(d['sources']).first['retrievedOn'] = '2026-12-01',
              ['comptroller_96_354', 'retrievedOn'],
            ),
            (
              'an ecoregion that is not an object',
              (d) => (d['ecoregions']! as List<Object?>).add('trans_pecos'),
              ['index 10'],
            ),
          ];
      for (final (name, edit, parts) in cases) {
        final d = doc();
        edit(d);
        expect(() => _parse(d), _refused(parts), reason: name);
      }
      expect(
        () => parseEcoregionData('null', knownFips: _knownFips),
        throwsFormatException,
      );
      expect(
        () => parseEcoregionData(
          _text.substring(0, _text.length ~/ 2),
          knownFips: _knownFips,
        ),
        throwsFormatException,
      );
    });
  });
}
