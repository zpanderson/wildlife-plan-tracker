// S02-2 AC1–AC3 and AC6: the bundled ecoregions.json, built from the
// Comptroller's 96-354 Exhibit 3 through Q79's table (embedded below), with
// the names checked against TPWD's planning guidelines on 2026-11-30 (Q84).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';

const comptroller =
    'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf';

// dart format off
/// Q79's table: key, name, then each range as (region, min, max, part).
const q79 = <(String, String, List<(String, double, double, String?)>)>[
  ('blackland_prairies', 'Blackland Prairie', [('Blackland Prairie', 12.5, 16.7, null)]),
  ('cross_timbers_and_prairies', 'Cross Timbers and Prairies', [('Cross Timbers and Prairies', 14.3, 20, null)]),
  ('edwards_plateau', 'Edwards Plateau', [
    ('Edwards Plateau (Eastern)', 14.3, 20, 'in the eastern part'),
    ('Edwards Plateau (Western)', 25, 50, 'in the western part'),
  ]),
  ('gulf_prairies_and_marshes', 'Gulf Prairies and Marshes', [
    ('Gulf Prairies and Marshes (Upper Coast)', 12.5, 16.7, 'on the upper coast'),
    ('Gulf Prairies and Marshes (Lower Coast)', 25, 50, 'on the lower coast'),
  ]),
  ('high_plains', 'High Plains', [('High Plains', 25, 50, null)]),
  ('pineywoods', 'Pineywoods', [('Pineywoods', 12.5, 16.7, null)]),
  ('post_oak_savannah', 'Post Oak Savannah', [('Post Oak Savannah', 12.5, 16.7, null)]),
  ('rolling_plains', 'Rolling Plains', [('Rolling Plains', 25, 50, null)]),
  ('south_texas_plains', 'South Texas Plains', [('South Texas Plains', 25, 50, null)]),
  // TPWD spells it "Trans-Pecos"; Exhibit 3's region is "Trans Pecos".
  ('trans_pecos', 'Trans-Pecos', [('Trans Pecos', 33.3, 100, null)]),
];
// dart format on

void main() {
  final text = File('assets/catalog/ecoregions.json').readAsStringSync();
  final knownFips = [
    for (final c in parseCountyDirectory(
      File('assets/catalog/counties.json').readAsStringSync(),
    ).counties)
      c.fips,
  ];
  late EcoregionData data;
  setUpAll(() => data = parseEcoregionData(text, knownFips: knownFips));

  test('S02-2 AC1: version 1, the build date, and the Comptroller\'s 96-354 as the source of every range', () {
    expect(data.version, 1);
    expect(data.updated, DateTime.utc(2026, 11, 30));
    expect(data.sources, isNotEmpty);
    for (final source in data.sources) {
      expect(source.url, startsWith('https://'));
      expect(source.retrievedOn.isAfter(data.updated), isFalse);
    }
    final comptrollerSource = data.sources.singleWhere(
      (s) => s.url == comptroller,
    );
    expect(comptrollerSource.id, 'comptroller_96_354');
    for (final ecoregion in data.ecoregions) {
      expect(
        data.sourceById(ecoregion.source),
        isNotNull,
        reason: ecoregion.key,
      );
      for (final range in ecoregion.minimumAcresRanges) {
        expect(range.source, comptrollerSource.id, reason: ecoregion.key);
      }
    }
  });

  test('S02-2 AC2: the 10 ecoregions of Q79\'s table, sorted by name, each with its name from TPWD\'s guidelines', () {
    expect(data.ecoregions, hasLength(10));
    final names = data.ecoregions.map((e) => e.name).toList();
    final sorted = [...names]
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    expect(names, sorted);
    expect(
      {for (final e in data.ecoregions) e.key},
      {for (final row in q79) row.$1},
    );
    for (final (key, name, _) in q79) {
      final ecoregion = data.byKey(key)!;
      expect(ecoregion.name, name, reason: key);
      // Checked against TPWD's planning guidelines on 2026-11-30 (Q84).
      expect(ecoregion.recheck, isFalse, reason: key);
      expect(
        data.sourceById(ecoregion.source)!.url,
        startsWith('https://tpwd.texas.gov/publications/pwdpubs/media/'),
        reason: key,
      );
      expect(
        ecoregion.guidelinesUrl,
        startsWith(
          'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
        ),
        reason: key,
      );
      expect(RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(key), isTrue);
    }
  });

  test('S02-2 AC3: each ecoregion\'s ranges are Exhibit 3\'s standard ranges, as in Q79\'s table', () {
    for (final (key, _, ranges) in q79) {
      expect(
        [
          for (final r in data.minimumAcresRangesFor(key)!)
            (r.region, r.min, r.max, r.part),
        ],
        ranges,
        reason: key,
      );
    }
    expect(data.highestMinimumAcresMax, 100);
  });

  test('S02-2 AC4 AC6: the bundled file has no counties, and every ecoregion has a range', () {
    final raw = jsonDecode(text) as Map<String, Object?>;
    expect(raw.containsKey('counties'), isFalse);
    expect(data.counties, isEmpty);
    expect(data.ecoregionsForCounty('48299'), isEmpty);
    for (final ecoregion in data.ecoregions) {
      expect(ecoregion.minimumAcresRanges, isNotEmpty, reason: ecoregion.key);
    }
  });
}
