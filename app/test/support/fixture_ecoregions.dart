// Fixture ecoregion data for widget tests (not the real values; S02-2's
// data is still to come). Llano County is in Edwards Plateau only, with a
// 14-acre minimum; Travis County spans Edwards Plateau and Blackland
// Prairies, with 14 and 12.5 acres; Loving County has no ecoregions and no
// minimum.
import 'dart:convert';
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';

/// The bundled county directory, read from disk.
CountyDirectory diskCountyDirectory() => parseCountyDirectory(
  File('assets/catalog/counties.json').readAsStringSync(),
);

/// The fixture as JSON, so tests can change it before parsing.
Map<String, Object?> fixtureEcoregionJson({bool llanoVerified = true}) => {
  'version': 1,
  'updated': '2026-11-30',
  'sources': [
    <String, Object?>{
      'id': 'tpwd_ecoregions',
      'name': 'Fixture TPWD source',
      'url': 'https://tpwd.texas.gov/fixture/',
      'retrievedOn': '2026-11-30',
    },
  ],
  'ecoregions': [
    for (final (key, name) in [
      ('edwards_plateau', 'Edwards Plateau'),
      ('blackland_prairies', 'Blackland Prairies'),
      ('south_texas_plains', 'South Texas Plains'),
    ])
      <String, Object?>{
        'key': key,
        'name': name,
        'source': 'tpwd_ecoregions',
        'guidelinesUrl': null,
        'minimumAcresRange': null,
      },
  ],
  'counties': [
    _county(
      '48299',
      ['edwards_plateau'],
      [
        _minimum(
          14,
          verified: llanoVerified,
          note: llanoVerified ? null : 'TPWD gives 14, the A&M chart 20',
        ),
      ],
    ),
    _county('48301', [], null),
    _county(
      '48453',
      ['edwards_plateau', 'blackland_prairies'],
      [
        _minimum(14, ecoregion: 'edwards_plateau'),
        _minimum(12.5, ecoregion: 'blackland_prairies'),
      ],
    ),
  ],
};

Map<String, Object?> _county(
  String fips,
  List<String> ecoregions,
  List<Map<String, Object?>>? minimums,
) => {
  'fips': fips,
  'ecoregions': ecoregions,
  'ecoregionSource': 'tpwd_ecoregions',
  'minimumAcres': minimums,
};

Map<String, Object?> _minimum(
  double acres, {
  String? ecoregion,
  bool verified = true,
  String? note,
}) => {
  'ecoregion': ecoregion,
  'acres': acres,
  'source': 'tpwd_ecoregions',
  'verified': verified,
  'note': note,
};

/// The fixture, parsed against the bundled county codes.
EcoregionData fixtureEcoregionData({bool llanoVerified = true}) =>
    parseEcoregionData(
      jsonEncode(fixtureEcoregionJson(llanoVerified: llanoVerified)),
      knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
    );
