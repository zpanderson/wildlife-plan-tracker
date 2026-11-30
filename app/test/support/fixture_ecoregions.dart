// Fixture ecoregion data for widget tests (not the real values). Four
// ecoregions sorted by name: Blackland Prairies with one range (12.5–16.7
// acres), Edwards Plateau with two ("in the eastern part" 14.3–20, "in the
// western part" 25–50), South Texas Plains (25–50) and Trans-Pecos
// (33.3–100, the highest max). It also lists two counties' ecoregions, Llano
// (Edwards Plateau) and Travis (Edwards Plateau and Blackland Prairies), which
// the app must not use to suggest anything (S02-6 AC7, Q81).
import 'dart:convert';
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';

/// The bundled county directory, read from disk.
CountyDirectory diskCountyDirectory() => parseCountyDirectory(
  File('assets/catalog/counties.json').readAsStringSync(),
);

Map<String, Object?> _range(
  String region,
  double min,
  double max, [
  String? part,
]) => {
  'region': region,
  'part': part,
  'min': min,
  'max': max,
  'source': 'fixture_ranges',
};

Map<String, Object?> _ecoregion(
  String key,
  String name,
  List<Map<String, Object?>> ranges,
) => {
  'key': key,
  'name': name,
  'source': 'fixture_ranges',
  'recheck': true,
  'guidelinesUrl': null,
  'minimumAcresRanges': ranges,
};

/// The fixture as JSON, so tests can change it before parsing.
Map<String, Object?> fixtureEcoregionJson() => {
  'format': 1,
  'version': 1,
  'updated': '2026-11-30',
  'sources': [
    <String, Object?>{
      'id': 'fixture_ranges',
      'name': 'Fixture ranges',
      'url': 'https://comptroller.texas.gov/fixture.pdf',
      'retrievedOn': '2026-11-30',
    },
  ],
  'ecoregions': [
    _ecoregion('blackland_prairies', 'Blackland Prairies', [
      _range('Blackland Prairie', 12.5, 16.7),
    ]),
    _ecoregion('edwards_plateau', 'Edwards Plateau', [
      _range('Edwards Plateau (Eastern)', 14.3, 20, 'in the eastern part'),
      _range('Edwards Plateau (Western)', 25, 50, 'in the western part'),
    ]),
    _ecoregion('south_texas_plains', 'South Texas Plains', [
      _range('South Texas Plains', 25, 50),
    ]),
    _ecoregion('trans_pecos', 'Trans-Pecos', [
      _range('Trans Pecos', 33.3, 100),
    ]),
  ],
  'counties': [
    <String, Object?>{
      'fips': '48299',
      'ecoregions': ['edwards_plateau'],
    },
    <String, Object?>{
      'fips': '48453',
      'ecoregions': ['edwards_plateau', 'blackland_prairies'],
    },
  ],
};

/// The fixture, parsed against the bundled county codes.
EcoregionData fixtureEcoregionData() => parseEcoregionData(
  jsonEncode(fixtureEcoregionJson()),
  knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
);
