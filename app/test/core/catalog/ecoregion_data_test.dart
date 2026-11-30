// S02-2 AC4, AC5 and AC8 with fixture data (not the real values). The tests
// on the bundled ecoregions.json are in ecoregion_data_bundled_test.dart.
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

Map<String, Object?> range(
  String region,
  num min,
  num max, {
  String? part,
  String source = 'comptroller_96_354',
}) => {
  'region': region,
  'part': part,
  'min': min,
  'max': max,
  'source': source,
};

/// A valid fixture: Blackland Prairies with one range, Edwards Plateau with
/// two, Llano Uplift with none, and Trans-Pecos with the highest max (100).
Map<String, Object?> fixture() => {
  'format': 1,
  'version': 1,
  'updated': '2026-12-01',
  'sources': [
    <String, Object?>{
      'id': 'comptroller_96_354',
      'name': 'Fixture Comptroller guidelines',
      'url': 'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf',
      'retrievedOn': '2026-11-30',
    },
    <String, Object?>{
      'id': 'tpwd_ecoregions',
      'name': 'Fixture TPWD list',
      'url': 'https://tpwd.texas.gov/landwater/fixture/',
      'retrievedOn': '2026-12-01',
    },
  ],
  'ecoregions': [
    <String, Object?>{
      'key': 'blackland_prairies',
      'name': 'Blackland Prairies',
      'source': 'tpwd_ecoregions',
      'recheck': false,
      'guidelinesUrl': 'https://tpwd.texas.gov/fixture/blackland.pdf',
      'minimumAcresRanges': [range('Blackland Prairie', 12.5, 16.7)],
    },
    <String, Object?>{
      'key': 'edwards_plateau',
      'name': 'Edwards Plateau',
      'source': 'comptroller_96_354',
      'recheck': true,
      'guidelinesUrl': null,
      'minimumAcresRanges': [
        range(
          'Edwards Plateau (Eastern)',
          14.3,
          20,
          part: 'in the eastern part',
        ),
        range('Edwards Plateau (Western)', 25, 50, part: 'in the western part'),
      ],
    },
    <String, Object?>{
      'key': 'llano_uplift',
      'name': 'Llano Uplift',
      'source': 'comptroller_96_354',
      'recheck': true,
      'guidelinesUrl': null,
      'minimumAcresRanges': <Object?>[],
    },
    <String, Object?>{
      'key': 'trans_pecos',
      'name': 'Trans Pecos',
      'source': 'comptroller_96_354',
      'recheck': true,
      'guidelinesUrl': null,
      'minimumAcresRanges': [range('Trans Pecos', 33.3, 100)],
    },
  ],
};

/// The fixture with a county list.
Map<String, Object?> withCounties() => fixture()
  ..['counties'] = [
    <String, Object?>{
      'fips': '48299',
      'ecoregions': ['edwards_plateau', 'llano_uplift'],
    },
    <String, Object?>{
      'fips': '48453',
      'ecoregions': ['edwards_plateau', 'blackland_prairies'],
    },
  ];

EcoregionData parse(Map<String, Object?> doc) =>
    parseEcoregionData(jsonEncode(doc), knownFips: knownFips);

List<Map<String, Object?>> listOf(Map<String, Object?> doc, String key) =>
    (doc[key]! as List<Object?>).cast<Map<String, Object?>>();

/// The fixture with ecoregion [key] edited by [edit].
Map<String, Object?> withEcoregion(
  String key,
  void Function(Map<String, Object?> ecoregion) edit,
) {
  final doc = fixture();
  edit(listOf(doc, 'ecoregions').firstWhere((e) => e['key'] == key));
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
    expect(data.ecoregions.map((e) => e.key), [
      'blackland_prairies',
      'edwards_plateau',
      'llano_uplift',
      'trans_pecos',
    ]);
    final edwards = data.byKey('edwards_plateau')!;
    expect(edwards.recheck, isTrue);
    expect(edwards.minimumAcresRanges, const [
      MinimumAcresRange(
        region: 'Edwards Plateau (Eastern)',
        part: 'in the eastern part',
        min: 14.3,
        max: 20,
        source: 'comptroller_96_354',
      ),
      MinimumAcresRange(
        region: 'Edwards Plateau (Western)',
        part: 'in the western part',
        min: 25,
        max: 50,
        source: 'comptroller_96_354',
      ),
    ]);
    expect(data.byKey('blackland_prairies')!.recheck, isFalse);
    expect(data.counties, isEmpty);
  });

  group('S02-2 AC4: counties are optional, and have no minimum', () {
    test(
      'S02-2 AC4: a file without counties has none; one with them keeps them',
      () {
        expect(parse(fixture()).counties, isEmpty);
        final data = parse(withCounties());
        expect(data.counties.map((c) => c.fips), ['48299', '48453']);
      },
    );

    test('S02-2 AC4: a county with minimumAcres is refused', () {
      final doc = withCounties();
      listOf(doc, 'counties')[0]['minimumAcres'] = <Object?>[];
      expect(() => parse(doc), formatErrorWith(['48299', 'minimumAcres']));
      listOf(doc, 'counties')[0]['minimumAcres'] = null;
      expect(() => parse(doc), formatErrorWith(['48299', 'minimumAcres']));
    });

    test(
      'S02-2 AC4: county ecoregions must be known keys with no duplicates',
      () {
        var doc = withCounties();
        listOf(doc, 'counties')[1]['ecoregions'] = ['hill_country'];
        expect(() => parse(doc), formatErrorWith(['48453', 'hill_country']));
        doc = withCounties();
        listOf(doc, 'counties')[1]['ecoregions'] = [
          'edwards_plateau',
          'edwards_plateau',
        ];
        expect(() => parse(doc), formatErrorWith(['48453', 'duplicate']));
      },
    );
  });

  group('S02-2 AC5: malformed files throw a FormatException naming the county, ecoregion or source', () {
    test(
      'S02-2 AC5: an unknown or duplicate ecoregion key, or a name used twice',
      () {
        var doc = fixture();
        listOf(doc, 'ecoregions')[3]['key'] = 'edwards_plateau';
        expect(
          () => parse(doc),
          formatErrorWith(['edwards_plateau', 'index 3', 'duplicate key']),
        );
        doc = fixture();
        listOf(doc, 'ecoregions')[3]['name'] = 'edwards plateau';
        expect(
          () => parse(doc),
          formatErrorWith(['trans_pecos', 'duplicate name']),
        );
        for (final bad in ['Edwards-Plateau', '1st', '']) {
          expect(
            () => parse(withEcoregion('trans_pecos', (e) => e['key'] = bad)),
            throwsFormatException,
            reason: bad,
          );
        }
        expect(
          () => parse(withEcoregion('trans_pecos', (e) => e.remove('key'))),
          formatErrorWith(['index 3']),
        );
      },
    );

    test('S02-2 AC5: a FIPS code not in S02-1\'s list, or listed twice', () {
      for (final bad in ['48002', '48509', '47001', '4829']) {
        final doc = withCounties();
        listOf(doc, 'counties')[0]['fips'] = bad;
        expect(() => parse(doc), formatErrorWith([bad]), reason: bad);
      }
      final doc = withCounties();
      listOf(doc, 'counties')[1]['fips'] = '48299';
      expect(() => parse(doc), formatErrorWith(['48299', 'duplicate']));
      final missing = withCounties();
      listOf(missing, 'counties')[1].remove('fips');
      expect(() => parse(missing), formatErrorWith(['index 1']));
    });

    test('S02-2 AC5: an unknown source id, a URL that isn\'t https://, or a retrievedOn that isn\'t a real date', () {
      expect(
        () => parse(withEcoregion('trans_pecos', (e) => e['source'] = 'nope')),
        formatErrorWith(['trans_pecos', 'source']),
      );
      expect(
        () => parse(
          withEcoregion(
            'trans_pecos',
            (e) => e['minimumAcresRanges'] = [
              range('Trans Pecos', 33.3, 100, source: 'nope'),
            ],
          ),
        ),
        formatErrorWith(['trans_pecos', 'nope']),
      );
      for (final (field, value) in <(String, Object?)>[
        ('url', 'http://comptroller.texas.gov/x.pdf'),
        ('url', 'https://comptroller.texas.gov/a b.pdf'),
        ('retrievedOn', '2026-13-45'),
        ('retrievedOn', '2026-12-02'),
        ('name', ''),
      ]) {
        final doc = fixture();
        listOf(doc, 'sources')[0][field] = value;
        expect(
          () => parse(doc),
          formatErrorWith(['comptroller_96_354', field]),
          reason: '$field = $value',
        );
      }
    });

    test('S02-2 AC5: a min or max of 0, -5, 1,000.01 or 12.345, or a min not below its max', () {
      for (final bad in [0, -5, 1000.01, 12.345]) {
        expect(
          () => parse(
            withEcoregion(
              'trans_pecos',
              (e) => e['minimumAcresRanges'] = [range('Trans Pecos', bad, 100)],
            ),
          ),
          formatErrorWith(['trans_pecos', 'min']),
          reason: 'min $bad',
        );
        expect(
          () => parse(
            withEcoregion(
              'trans_pecos',
              (e) => e['minimumAcresRanges'] = [range('Trans Pecos', 0.5, bad)],
            ),
          ),
          formatErrorWith(['trans_pecos', 'max']),
          reason: 'max $bad',
        );
      }
      for (final (min, max) in [(20, 20), (50, 25)]) {
        expect(
          () => parse(
            withEcoregion(
              'trans_pecos',
              (e) => e['minimumAcresRanges'] = [range('Trans Pecos', min, max)],
            ),
          ),
          formatErrorWith(['trans_pecos', 'below']),
          reason: '$min–$max',
        );
      }
      expect(
        parse(
          withEcoregion(
            'trans_pecos',
            (e) => e['minimumAcresRanges'] = [range('Trans Pecos', 0.01, 1000)],
          ),
        ).minimumAcresRangesFor('trans_pecos')!.single.max,
        1000,
      );
    });

    test('S02-2 AC5: more than two ranges, two without a part each, or one with a part', () {
      expect(
        () => parse(
          withEcoregion(
            'edwards_plateau',
            (e) => (e['minimumAcresRanges']! as List<Object?>).add(
              range('Edwards Plateau (Central)', 20, 25, part: 'in the middle'),
            ),
          ),
        ),
        formatErrorWith(['edwards_plateau', 'more than two']),
      );
      expect(
        () => parse(
          withEcoregion(
            'edwards_plateau',
            (e) => e['minimumAcresRanges'] = [
              range(
                'Edwards Plateau (Eastern)',
                14.3,
                20,
                part: 'in the eastern part',
              ),
              range('Edwards Plateau (Western)', 25, 50),
            ],
          ),
        ),
        formatErrorWith(['edwards_plateau', 'part']),
      );
      expect(
        () => parse(
          withEcoregion(
            'trans_pecos',
            (e) => e['minimumAcresRanges'] = [
              range('Trans Pecos', 33.3, 100, part: 'in the west'),
            ],
          ),
        ),
        formatErrorWith(['trans_pecos', 'part']),
      );
    });

    test('S02-2 AC5: recheck false for a name whose source isn\'t on https://tpwd.texas.gov/', () {
      expect(
        () => parse(withEcoregion('trans_pecos', (e) => e['recheck'] = false)),
        formatErrorWith(['trans_pecos', 'recheck']),
      );
      expect(
        () => parse(withEcoregion('trans_pecos', (e) => e.remove('recheck'))),
        formatErrorWith(['trans_pecos', 'recheck']),
      );
      // A TPWD name may be either.
      expect(
        parse(withEcoregion('blackland_prairies', (e) => e['recheck'] = true))
            .byKey('blackland_prairies')!
            .recheck,
        isTrue,
      );
    });

    test('S02-2 AC5: a county with minimumAcres', () {
      final doc = withCounties();
      listOf(doc, 'counties')[1]['minimumAcres'] = [<String, Object?>{}];
      expect(() => parse(doc), formatErrorWith(['48453', 'minimumAcres']));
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
        (doc) => doc['counties'] = 'none',
      ]) {
        final doc = fixture();
        edit(doc);
        expect(() => parse(doc), throwsFormatException);
      }
    });
  });

  group('S02-2 AC8: lookups', () {
    test('S02-2 AC8: ecoregionsForCounty is [] without counties, and in file order with them', () {
      expect(parse(fixture()).ecoregionsForCounty('48299'), isEmpty);
      final data = parse(withCounties());
      expect(data.ecoregionsForCounty('48453').map((e) => e.key), [
        'edwards_plateau',
        'blackland_prairies',
      ]);
      expect(data.ecoregionsForCounty('48299').map((e) => e.key), [
        'edwards_plateau',
        'llano_uplift',
      ]);
      expect(data.ecoregionsForCounty('48001'), isEmpty);
      expect(data.ecoregionsForCounty('99999'), isEmpty);
    });

    test('S02-2 AC8: minimumAcresRangesFor gives the ranges in file order, [] for none, null for an unknown key', () {
      final data = parse(fixture());
      expect(
        data.minimumAcresRangesFor('edwards_plateau')!.map((r) => r.part),
        ['in the eastern part', 'in the western part'],
      );
      expect(
        data.minimumAcresRangesFor('blackland_prairies')!.single.max,
        16.7,
      );
      expect(data.minimumAcresRangesFor('llano_uplift'), isEmpty);
      expect(data.minimumAcresRangesFor('hill_country'), isNull);
    });

    test(
      'S02-2 AC8: highestMinimumAcresMax is the largest max in the file',
      () {
        expect(parse(fixture()).highestMinimumAcresMax, 100);
        final noRanges = fixture();
        for (final e in listOf(noRanges, 'ecoregions')) {
          e['minimumAcresRanges'] = <Object?>[];
        }
        expect(parse(noRanges).highestMinimumAcresMax, isNull);
      },
    );

    test('S02-2: matchName ignores case and surrounding spaces', () {
      final data = parse(fixture());
      expect(data.matchName('edwards plateau ')?.key, 'edwards_plateau');
      expect(data.matchName('Hill Country'), isNull);
    });
  });
}
