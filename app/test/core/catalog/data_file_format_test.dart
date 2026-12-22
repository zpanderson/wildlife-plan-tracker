// S02-22: every bundled data file carries `format` (the structure this app
// reads, always 1) and `version` (the data's revision, which only goes up),
// and the catalog's version 3 moves warm-season food plots to Apr-May.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/data_file_checks.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/catalog/references.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_file.dart';

const _files = [
  'practices.json',
  'counties.json',
  'ecoregions.json',
  'references.json',
  // S07-2: the species file follows the same rules.
  'species.json',
  // S10-2: what Log work asks.
  'work_details.json',
];

String _text(String file) => File('assets/catalog/$file').readAsStringSync();

Map<String, Object?> _json(String file) =>
    jsonDecode(_text(file)) as Map<String, Object?>;

final _knownFips = [
  for (final c in parseCountyDirectory(_text('counties.json')).counties) c.fips,
];

/// Parses [json] as the bundled [file] would be, returning its format and
/// version.
(int, int) _parse(String file, String json) => switch (file) {
  'practices.json' => (parseCatalog(json).format, parseCatalog(json).version),
  'counties.json' => (
    parseCountyDirectory(json).format,
    parseCountyDirectory(json).version,
  ),
  'ecoregions.json' => (
    parseEcoregionData(json, knownFips: _knownFips).format,
    parseEcoregionData(json, knownFips: _knownFips).version,
  ),
  'references.json' => (
    parseReferences(json).format,
    parseReferences(json).version,
  ),
  'species.json' => (
    parseSpeciesCatalog(json).format,
    parseSpeciesCatalog(json).version,
  ),
  'work_details.json' => (
    parseWorkDetails(json).format,
    parseWorkDetails(json).version,
  ),
  _ => throw ArgumentError(file),
};

/// The bundled [file] with [edit] applied, as JSON text.
String _edited(String file, void Function(Map<String, Object?> json) edit) {
  final json = _json(file);
  edit(json);
  return jsonEncode(json);
}

/// FNV-1a (64-bit) of [file]'s data: the file decoded, without `format`,
/// and encoded again, so whitespace doesn't count.
int _dataHash(Map<String, Object?> json) {
  final data = {...json}..remove('format');
  var hash = 0xcbf29ce484222325;
  for (final byte in utf8.encode(jsonEncode(data))) {
    hash ^= byte;
    hash *= 0x100000001b3;
  }
  return hash;
}

Matcher _formatErrorFor(String file, String value) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf(
      contains(file),
      contains('"format"'),
      contains(value),
      contains('this app reads format 1'),
    ),
  ),
);

void main() {
  test(
    'S02-22 AC1: each bundled data file has "format": 1 as its first field',
    () {
      for (final file in _files) {
        final json = _json(file);
        expect(json.keys.first, 'format', reason: file);
        expect(json['format'], 1, reason: file);
        expect(_text(file), startsWith('{\n  "format": 1,\n'), reason: file);
      }
    },
  );

  group('S02-22 AC2: a missing or unsupported format is refused', () {
    const bad = <(Object?, String)>[
      ('1', '"1"'),
      (1.0, '1.0'),
      (0, '0'),
      (2, '2'),
      (-1, '-1'),
      (null, 'null'),
      (true, 'true'),
    ];
    for (final file in _files) {
      test('S02-22 AC2: $file names the file, the field and the value', () {
        expect(
          () => _parse(file, _edited(file, (json) => json.remove('format'))),
          _formatErrorFor(file, 'missing'),
        );
        for (final (value, shown) in bad) {
          expect(
            () => _parse(file, _edited(file, (json) => json['format'] = value)),
            _formatErrorFor(file, shown),
            reason: '$value',
          );
        }
      });

      test('S02-22 AC2: $file reads nothing else once the format is wrong', () {
        // Every other field is broken too; the error is still the format.
        final broken = jsonEncode({
          'format': 2,
          'version': 'x',
          'updated': 'never',
          'source': null,
          'sources': null,
          'practices': null,
          'counties': null,
          'ecoregions': null,
          'references': null,
          'retrievedOn': null,
          'classLabels': null,
          'groups': null,
          'species': null,
          'sets': null,
        });
        expect(() => _parse(file, broken), _formatErrorFor(file, '2'));
        expect(
          () => _parse(file, jsonEncode({'format': 0})),
          _formatErrorFor(file, '0'),
        );
      });
    }

    test('S02-22 AC2: checkDataFormat, the shared check', () {
      expect(checkDataFormat({'format': 1}, 'a.json'), 1);
      expect(supportedDataFormat, 1);
      expect(
        () => checkDataFormat({}, 'a.json'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'a.json: "format" is missing; this app reads format 1',
          ),
        ),
      );
      expect(
        () => checkDataFormat({'format': '1'}, 'b.json'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'b.json: "format" is "1"; this app reads format 1',
          ),
        ),
      );
    });
  });

  group('S02-22 AC3: version is the data revision', () {
    for (final file in _files) {
      test(
        'S02-22 AC3: $file accepts any positive integer version and exposes format and version',
        () {
          final bundled = _json(file);
          expect(_parse(file, _text(file)), (1, bundled['version']));
          for (final version in [1, 2, 7, 1000]) {
            expect(
              _parse(file, _edited(file, (json) => json['version'] = version)),
              (1, version),
              reason: '$version',
            );
          }
          for (final version in [0, -1, '1', 1.5, null]) {
            expect(
              () => _parse(
                file,
                _edited(file, (json) => json['version'] = version),
              ),
              throwsA(
                isA<FormatException>().having(
                  (e) => e.message,
                  'message',
                  contains('"version"'),
                ),
              ),
              reason: '$version',
            );
          }
          expect(
            () => _parse(file, _edited(file, (json) => json.remove('version'))),
            throwsFormatException,
          );
        },
      );
    }
  });

  group('S02-22 AC4: practices.json version 3', () {
    // Version 3 as it was bundled; S03-32 AC3's version 4 changes only its
    // `source`.
    final v3Text = File('test/core/catalog/fixtures/practices_v3.json')
        .readAsStringSync();
    final v3 = jsonDecode(v3Text) as Map<String, Object?>;
    final v2 = jsonDecode(
      File('test/core/catalog/fixtures/practices_v2.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final catalog = parseCatalog(v3Text);

    Map<String, Object?> practice(Map<String, Object?> json, String key) =>
        (json['practices']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .singleWhere((p) => p['key'] == key);

    test('S02-22 AC4: version 3, updated on the day of the change, with Apr–May for warm-season food plots', () {
      expect(catalog.version, 3);
      expect(catalog.updated, '2026-11-30');
      final warm = catalog.byKey('food_plots_warm_season')!;
      expect(warm.defaultWindow.startMonth, 4);
      expect(warm.defaultWindow.endMonth, 5);
      expect(warm.defaultWindow.label, 'Apr–May');
      expect(
        catalog.byKey('prescribed_burning')!.defaultWindow.label,
        'Dec–Mar',
      );
      expect(catalog.byKey('camera_survey')!.defaultWindow.label, 'Aug–Sep');
      expect(catalog.byKey('spotlight_counts')!.defaultWindow.label, 'Aug–Oct');
    });

    test('S02-22 AC4: source adds one sentence on the warm-season window', () {
      final source = v3['source']! as String;
      final old = v2['source']! as String;
      expect(source, startsWith('$old '));
      final added = source.substring(old.length + 1);
      expect(added, contains('Warm-season food plots'));
      expect(added, contains('Apr–May'));
      expect(added, contains('Appendix N'));
      expect(added, contains('Most plantings should be made after April 15th'));
      expect(added, contains("owner's decision of 2026-11-30"));
      expect(added, endsWith('.'));
      // One sentence: no full stop before the end, outside the quote.
      expect(
        added.replaceAll(RegExp(r'"[^"]*"'), '').indexOf('.'),
        added.replaceAll(RegExp(r'"[^"]*"'), '').length - 1,
      );
    });

    test('S02-22 AC4: against version 2, field by field, only format, version, updated, source and the one window differ', () {
      expect(v2['version'], 2);
      expect(v2.containsKey('format'), isFalse);
      expect(v3.keys.toList(), ['format', ...v2.keys]);
      expect(v3['format'], 1);
      expect(v3['version'], 3);
      expect(v3['updated'], '2026-11-30');
      expect(v3['source'], isNot(v2['source']));

      final practices2 = (v2['practices']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final practices3 = (v3['practices']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(
        [for (final p in practices3) p['key']],
        [for (final p in practices2) p['key']],
      );
      final differences = <String>[];
      for (var i = 0; i < practices2.length; i++) {
        final before = practices2[i];
        final after = practices3[i];
        final key = before['key'];
        expect(after.keys.toList(), before.keys.toList(), reason: '$key');
        for (final field in before.keys) {
          if (jsonEncode(after[field]) != jsonEncode(before[field])) {
            differences.add('$key.$field');
          }
        }
      }
      expect(differences, ['food_plots_warm_season.defaultWindow']);
      expect(practice(v2, 'food_plots_warm_season')['defaultWindow'], {
        'startMonth': 3,
        'endMonth': 5,
      });
      expect(practice(v3, 'food_plots_warm_season')['defaultWindow'], {
        'startMonth': 4,
        'endMonth': 5,
      });
    });
  });

  test('S02-22 AC5: counties.json, ecoregions.json and references.json keep version 1 and their data (references.json\'s version 1 as a fixture since S07-3 AC17 raised it to 2)', () {
    // FNV-1a of each file's data (without `format`) as it was before S02-22,
    // at ea3d5fa. A data revision changes the data and raises `version`.
    const before = {
      'counties.json': -3078769326642994539,
      'ecoregions.json': 7619605564613184201,
      'references.json': 5474786005657619167,
    };
    // S07-3 (2026-12-12): references.json's version 1 as it was bundled
    // until S07-3 AC17 (2363380).
    final referencesV1 = jsonDecode(
      File('test/core/catalog/fixtures/references_v1.json').readAsStringSync(),
    ) as Map<String, Object?>;
    for (final MapEntry(key: file, value: hash) in before.entries) {
      final json = file == 'references.json' ? referencesV1 : _json(file);
      expect(json['version'], 1, reason: file);
      expect(_dataHash(json), hash, reason: file);
    }
    expect(_json('counties.json')['updated'], '2026-11-29');
    expect(_json('ecoregions.json')['updated'], '2026-11-30');
    expect(referencesV1['updated'], '2026-11-30');
    // S07-3 AC17: the data changed, so the version went up, and version 1's
    // references are kept as they were, first.
    final references = _json('references.json');
    expect(references['version'], 2);
    expect(references['updated'], '2026-12-12');
    expect(
      (references['references']! as List<Object?>).take(3).toList(),
      referencesV1['references'],
    );
  });
}
