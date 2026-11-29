// S02-2 tests with fixture data (not the real values). The tests on the
// bundled ecoregions.json (AC1–AC4, AC6) wait for TPWD's sources; see the
// story's handoff.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';

/// S02-1's 254 county codes, from the bundled directory.
final knownFips = [
  for (final c in parseCountyDirectory(
    File('assets/catalog/counties.json').readAsStringSync(),
  ).counties)
    c.fips,
];

Map<String, Object?> minimum(
  double acres, {
  String? ecoregion,
  bool verified = true,
  String? note,
  String source = 'minimum_acreage',
}) => {
  'ecoregion': ecoregion,
  'acres': acres,
  'source': source,
  'verified': verified,
  'note': note,
};

Map<String, Object?> countyEntry(
  String fips,
  List<String> ecoregions, [
  List<Map<String, Object?>>? minimums,
]) => {
  'fips': fips,
  'ecoregions': ecoregions,
  'ecoregionSource': 'tpwd_ecoregions',
  'minimumAcres': minimums,
};

/// A valid fixture: Llano in Edwards Plateau with one county-wide minimum,
/// Travis in two ecoregions with different minimums, Bexar in two with
/// equal minimums, Harris with no ecoregions and no minimum.
Map<String, Object?> fixture() => {
  'version': 1,
  'updated': '2026-12-01',
  'sources': [
    <String, Object?>{
      'id': 'tpwd_ecoregions',
      'name': 'TPWD fixture ecoregions',
      'url': 'https://tpwd.texas.gov/landwater/land/private/fixture/',
      'retrievedOn': '2026-12-01',
    },
    <String, Object?>{
      'id': 'minimum_acreage',
      'name': 'Fixture minimum acreage chart',
      'url': 'https://example.org/minimum-acreage.pdf',
      'retrievedOn': '2026-11-30',
    },
  ],
  'ecoregions': [
    <String, Object?>{
      'key': 'edwards_plateau',
      'name': 'Edwards Plateau',
      'source': 'tpwd_ecoregions',
      'guidelinesUrl': 'https://tpwd.texas.gov/fixture/edwards.pdf',
      'minimumAcresRange': {'min': 12.5, 'max': 50},
    },
    <String, Object?>{
      'key': 'blackland_prairies',
      'name': 'Blackland Prairies',
      'source': 'tpwd_ecoregions',
      'guidelinesUrl': null,
      'minimumAcresRange': null,
    },
    <String, Object?>{
      'key': 'south_texas_plains',
      'name': 'South Texas Plains',
      'source': 'tpwd_ecoregions',
      'guidelinesUrl': null,
      'minimumAcresRange': null,
    },
  ],
  'counties': [
    countyEntry(
      '48029',
      ['south_texas_plains', 'blackland_prairies'],
      [
        minimum(15, ecoregion: 'south_texas_plains'),
        minimum(15, ecoregion: 'blackland_prairies'),
      ],
    ),
    countyEntry('48201', []),
    countyEntry('48299', ['edwards_plateau'], [minimum(14)]),
    countyEntry(
      '48453',
      ['edwards_plateau', 'blackland_prairies'],
      [
        minimum(14, ecoregion: 'edwards_plateau'),
        minimum(
          12.5,
          ecoregion: 'blackland_prairies',
          verified: false,
          note: 'TPWD gives 12.5, the chart 14',
        ),
      ],
    ),
  ],
};

EcoregionData parse(Map<String, Object?> doc) =>
    parseEcoregionData(jsonEncode(doc), knownFips: knownFips);

List<Map<String, Object?>> listOf(Map<String, Object?> doc, String key) =>
    (doc[key]! as List<Object?>).cast<Map<String, Object?>>();

/// The fixture with the county [fips] edited by [edit].
Map<String, Object?> withCounty(
  String fips,
  void Function(Map<String, Object?> county) edit,
) {
  final doc = fixture();
  edit(listOf(doc, 'counties').firstWhere((c) => c['fips'] == fips));
  return doc;
}

Matcher formatErrorWith(List<String> parts) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf([for (final part in parts) contains(part)]),
  ),
);

void main() {
  test('S02-2 AC5: the fixture parses', () {
    final data = parse(fixture());
    expect(data.version, 1);
    expect(data.updated, DateTime.utc(2026, 12, 1));
    expect(data.sources.map((s) => s.id), [
      'tpwd_ecoregions',
      'minimum_acreage',
    ]);
    expect(data.ecoregions.map((e) => e.key), [
      'edwards_plateau',
      'blackland_prairies',
      'south_texas_plains',
    ]);
    expect(
      data.byKey('edwards_plateau')!.minimumAcresRange,
      const AcreageRange(12.5, 50),
    );
    expect(data.counties, hasLength(4));
    expect(data.county('48201')!.minimumAcres, isNull);
  });

  group('S02-2 AC5: malformed files throw a FormatException naming the county, ecoregion or source', () {
    test('S02-2 AC5: an unknown or duplicate ecoregion key', () {
      expect(
        () => parse(
          withCounty('48299', (c) => c['ecoregions'] = ['hill_country']),
        ),
        formatErrorWith(['48299', 'hill_country']),
      );
      expect(
        () => parse(
          withCounty(
            '48299',
            (c) => c['ecoregions'] = ['edwards_plateau', 'edwards_plateau'],
          ),
        ),
        formatErrorWith(['48299', 'duplicate']),
      );
      final doc = fixture();
      listOf(doc, 'ecoregions')[2]['key'] = 'edwards_plateau';
      expect(() => parse(doc), formatErrorWith(['edwards_plateau', 'index 2']));
    });

    test('S02-2 AC5: ecoregion keys, names and sources are checked', () {
      for (final (field, value, expected) in <(String, Object?, String)>[
        ('key', 'Edwards-Plateau', 'Edwards-Plateau'),
        ('key', null, 'index 0'),
        ('name', '', 'edwards_plateau'),
        ('name', ' Edwards Plateau', 'edwards_plateau'),
        ('name', 'Blackland Prairies', 'duplicate name'),
        ('source', 'nope', 'edwards_plateau'),
        ('source', 'minimum_acreage', 'tpwd.texas.gov'),
        ('guidelinesUrl', 'http://tpwd.texas.gov/x.pdf', 'guidelinesUrl'),
        ('minimumAcresRange', {'min': 20, 'max': 10}, 'minimumAcresRange'),
      ]) {
        final doc = fixture();
        listOf(doc, 'ecoregions')[0][field] = value;
        expect(
          () => parse(doc),
          formatErrorWith([expected]),
          reason: '$field = $value',
        );
      }
    });

    test('S02-2 AC5: a FIPS code not in S02-1\'s list, or listed twice', () {
      for (final bad in ['48002', '48509', '47001', '4829']) {
        expect(
          () => parse(withCounty('48299', (c) => c['fips'] = bad)),
          formatErrorWith([bad]),
          reason: bad,
        );
      }
      expect(
        () => parse(withCounty('48453', (c) => c['fips'] = '48299')),
        formatErrorWith(['48299', 'duplicate']),
      );
      expect(
        () => parse(withCounty('48299', (c) => c.remove('fips'))),
        formatErrorWith(['index 2']),
      );
    });

    test('S02-2 AC5: an unknown source id, a URL that isn\'t https://, or a retrievedOn that isn\'t a real date', () {
      expect(
        () => parse(withCounty('48299', (c) => c['ecoregionSource'] = 'x')),
        formatErrorWith(['48299', 'ecoregionSource']),
      );
      expect(
        () => parse(
          withCounty(
            '48299',
            (c) => c['minimumAcres'] = [minimum(14, source: 'a_and_m')],
          ),
        ),
        formatErrorWith(['48299', 'a_and_m']),
      );
      for (final (field, value) in <(String, Object?)>[
        ('url', 'http://tpwd.texas.gov/x/'),
        ('url', 'https://tpwd.texas.gov/a b/'),
        ('url', 'https://'),
        ('retrievedOn', '2026-13-45'),
        ('retrievedOn', '2026-12-02'),
        ('name', ''),
      ]) {
        final doc = fixture();
        listOf(doc, 'sources')[1][field] = value;
        expect(
          () => parse(doc),
          formatErrorWith(['minimum_acreage', field]),
          reason: '$field = $value',
        );
      }
      final doc = fixture();
      listOf(doc, 'sources')[1]['id'] = 'tpwd_ecoregions';
      expect(
        () => parse(doc),
        formatErrorWith(['tpwd_ecoregions', 'duplicate']),
      );
    });

    test('S02-2 AC5: acres of 0, -5, 1,000.01 or 12.345', () {
      for (final acres in [0, -5, 1000.01, 12.345]) {
        expect(
          () => parse(
            withCounty(
              '48299',
              (c) => c['minimumAcres'] = [minimum(acres.toDouble())],
            ),
          ),
          formatErrorWith(['48299', 'acres']),
          reason: '$acres',
        );
      }
      for (final acres in [0.01, 16.7, 33.3, 1000]) {
        expect(
          parse(
            withCounty(
              '48299',
              (c) => c['minimumAcres'] = [
                minimum(
                  acres.toDouble(),
                  verified: false,
                  note: 'Outside the range',
                ),
              ],
            ),
          ).minimumAcresFor('48299').acres,
          acres,
        );
      }
    });

    test('S02-2 AC5: a minimum for an ecoregion the county doesn\'t list', () {
      expect(
        () => parse(
          withCounty(
            '48299',
            (c) => c['minimumAcres'] = [
              minimum(14, ecoregion: 'blackland_prairies'),
            ],
          ),
        ),
        formatErrorWith(['48299', 'blackland_prairies']),
      );
    });

    test('S02-2 AC5: both a whole-county and a per-ecoregion minimum', () {
      expect(
        () => parse(
          withCounty(
            '48453',
            (c) => (c['minimumAcres']! as List<Object?>).add(minimum(14)),
          ),
        ),
        formatErrorWith(['48453', 'both']),
      );
      expect(
        () => parse(
          withCounty(
            '48299',
            (c) => c['minimumAcres'] = [minimum(14), minimum(15)],
          ),
        ),
        formatErrorWith(['48299', 'whole-county']),
      );
      expect(
        () => parse(
          withCounty(
            '48453',
            (c) => c['minimumAcres'] = [
              minimum(14, ecoregion: 'edwards_plateau'),
              minimum(15, ecoregion: 'edwards_plateau'),
            ],
          ),
        ),
        formatErrorWith(['48453', 'more than one value']),
      );
      expect(
        () => parse(withCounty('48299', (c) => c['minimumAcres'] = [])),
        formatErrorWith(['48299', 'minimumAcres']),
      );
    });

    test('S02-2 AC5: verified false without a note', () {
      expect(
        () => parse(
          withCounty(
            '48299',
            (c) => c['minimumAcres'] = [minimum(14, verified: false)],
          ),
        ),
        formatErrorWith(['48299', 'note']),
      );
      expect(
        () => parse(
          withCounty(
            '48299',
            (c) =>
                c['minimumAcres'] = [minimum(14, verified: false, note: ' ')],
          ),
        ),
        formatErrorWith(['48299', 'note']),
      );
    });

    test('S02-2 AC5: a verified value outside its ecoregion\'s range', () {
      expect(
        () => parse(
          withCounty(
            '48453',
            (c) =>
                c['minimumAcres'] = [minimum(10, ecoregion: 'edwards_plateau')],
          ),
        ),
        formatErrorWith(['48453', 'range']),
      );
    });

    test('S02-2 AC5: top-level problems', () {
      expect(
        () => parseEcoregionData('[]', knownFips: knownFips),
        throwsFormatException,
      );
      for (final edit in <void Function(Map<String, Object?>)>[
        (doc) => doc['version'] = 0,
        (doc) => doc['updated'] = '2026-13-45',
        (doc) => doc['sources'] = <Object?>[],
        (doc) => doc['ecoregions'] = <Object?>[],
        (doc) => doc['counties'] = null,
      ]) {
        final doc = fixture();
        edit(doc);
        expect(() => parse(doc), throwsFormatException);
      }
    });
  });

  group('S02-2 AC8: lookups', () {
    late EcoregionData data;
    setUp(() => data = parse(fixture()));

    test('S02-2 AC8: ecoregionsForCounty returns the county\'s ecoregions in file order, [] when unknown', () {
      expect(data.ecoregionsForCounty('48453').map((e) => e.name), [
        'Edwards Plateau',
        'Blackland Prairies',
      ]);
      expect(data.ecoregionsForCounty('48029').map((e) => e.key), [
        'south_texas_plains',
        'blackland_prairies',
      ]);
      expect(data.ecoregionsForCounty('48201'), isEmpty);
      expect(data.ecoregionsForCounty('48001'), isEmpty);
      expect(data.ecoregionsForCounty('99999'), isEmpty);
    });

    test('S02-2 AC8: minimumAcresFor with an ecoregion: its value, else the whole-county value, else null', () {
      expect(data.minimumAcresFor('48453', 'edwards_plateau').acres, 14);
      final blackland = data.minimumAcresFor('48453', 'blackland_prairies');
      expect(blackland.acres, 12.5);
      expect(blackland.value!.verified, isFalse);
      expect(blackland.value!.note, 'TPWD gives 12.5, the chart 14');
      expect(data.minimumAcresFor('48299', 'edwards_plateau').acres, 14);
      expect(data.minimumAcresFor('48299', 'blackland_prairies').acres, 14);
      expect(data.minimumAcresFor('48453', 'south_texas_plains').acres, isNull);
      expect(data.minimumAcresFor('48201', 'edwards_plateau').acres, isNull);
      expect(data.minimumAcresFor('99999', 'edwards_plateau').acres, isNull);
    });

    test('S02-2 AC8: with no ecoregion: the whole-county value, or the per-ecoregion value when all are equal; else needsEcoregion', () {
      final llano = data.minimumAcresFor('48299');
      expect(llano.acres, 14);
      expect(llano.needsEcoregion, isFalse);

      final bexar = data.minimumAcresFor('48029');
      expect(bexar.acres, 15);
      expect(bexar.needsEcoregion, isFalse);

      final travis = data.minimumAcresFor('48453');
      expect(travis.acres, isNull);
      expect(travis.value, isNull);
      expect(travis.needsEcoregion, isTrue);

      final harris = data.minimumAcresFor('48201');
      expect(harris.acres, isNull);
      expect(harris.needsEcoregion, isFalse);
      expect(data.minimumAcresFor('99999').needsEcoregion, isFalse);
    });

    test('S02-2: matchName ignores case and surrounding spaces', () {
      expect(data.matchName('edwards plateau ')?.key, 'edwards_plateau');
      expect(data.matchName('Hill Country'), isNull);
    });
  });

  test('S02-2 (QA note): a verified whole-county value outside one of the county\'s ecoregion ranges is refused', () {
    // Llano is in Edwards Plateau, whose fixture range is 12.5–50.
    expect(
      () =>
          parse(withCounty('48299', (c) => c['minimumAcres'] = [minimum(10)])),
      formatErrorWith(['48299', 'range']),
    );
    expect(
      parse(
        withCounty(
          '48299',
          (c) => c['minimumAcres'] = [
            minimum(10, verified: false, note: 'Below the region\'s range'),
          ],
        ),
      ).minimumAcresFor('48299').acres,
      10,
    );
    expect(
      parse(withCounty('48299', (c) => c['minimumAcres'] = [minimum(50)]))
          .minimumAcresFor('48299')
          .acres,
      50,
    );
  });

  test('S02-2 AC8 (QA note): with no ecoregion chosen, equal per-ecoregion values count only when every one of the county\'s ecoregions has one', () {
    // Travis lists two ecoregions but has a value for only one of them.
    final data = parse(
      withCounty(
        '48453',
        (c) => c['minimumAcres'] = [minimum(14, ecoregion: 'edwards_plateau')],
      ),
    );
    final none = data.minimumAcresFor('48453');
    expect(none.acres, isNull);
    expect(none.needsEcoregion, isTrue);
    expect(data.minimumAcresFor('48453', 'edwards_plateau').acres, 14);
    expect(data.minimumAcresFor('48453', 'blackland_prairies').acres, isNull);
    // Bexar has equal values for both of its ecoregions.
    expect(data.minimumAcresFor('48029').acres, 15);
  });
}
