// QA probe for the S02-2 re-check (round 6b, Q84): each ecoregion's name,
// source and guidelines page as QA read them on TPWD's site on 2026-11-30
// (the agricultural land page's list, each guideline page and the cover of
// each complete PDF, in QA's own downloads outside the repository).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';

const _agLand =
    'https://tpwd.texas.gov/landwater/land/private/agricultural_land/';
const _media = 'https://tpwd.texas.gov/publications/pwdpubs/media/';

/// TPWD's seven guidelines: id, the PDF the guideline page links as the
/// complete document, the guideline page, and the ecoregion names on the
/// PDF's cover ("Ecological Region(s)" left out).
const _guidelines = {
  'tpwd_guidelines_epxt': (
    '${_media}pwd_bk_w7000_0788.pdf',
    '${_agLand}epxt2010/',
    'Edwards Plateau and Cross Timbers & Prairies',
  ),
  'tpwd_guidelines_gpm': (
    '${_media}pwd_bk_w7000_0792.pdf',
    '${_agLand}gpm2010/',
    'Gulf Prairies and Marshes',
  ),
  'tpwd_guidelines_hprp': (
    '${_media}pwd_bk_w7000_0793.pdf',
    '${_agLand}hprp2010/',
    'High Plains and Rolling Plains',
  ),
  'tpwd_guidelines_pwood': (
    '${_media}pwd_bk_w7000_0790.pdf',
    '${_agLand}pwood2010/',
    'Pineywoods',
  ),
  'tpwd_guidelines_pobl': (
    '${_media}pwd_bk_w7000_0789.pdf',
    '${_agLand}pobl2010/',
    'Post Oak Savannah and Blackland Prairie',
  ),
  'tpwd_guidelines_stx': (
    '${_media}pwd_bk_w7000_0791.pdf',
    '${_agLand}stx2010/',
    'South Texas Plains',
  ),
  'tpwd_guidelines_tp': (
    '${_media}pwd_bk_w7000_0794.pdf',
    '${_agLand}tp2010/',
    'Trans-Pecos',
  ),
};

/// Q79's permanent keys, round 4's names (from 96-354) and the names and
/// guideline QA found on TPWD's site.
const _names = [
  (
    'blackland_prairies',
    'Blackland Prairie',
    'Blackland Prairie',
    'tpwd_guidelines_pobl',
  ),
  (
    'cross_timbers_and_prairies',
    'Cross Timbers and Prairies',
    'Cross Timbers and Prairies',
    'tpwd_guidelines_epxt',
  ),
  (
    'edwards_plateau',
    'Edwards Plateau',
    'Edwards Plateau',
    'tpwd_guidelines_epxt',
  ),
  (
    'gulf_prairies_and_marshes',
    'Gulf Prairies and Marshes',
    'Gulf Prairies and Marshes',
    'tpwd_guidelines_gpm',
  ),
  ('high_plains', 'High Plains', 'High Plains', 'tpwd_guidelines_hprp'),
  ('pineywoods', 'Pineywoods', 'Pineywoods', 'tpwd_guidelines_pwood'),
  (
    'post_oak_savannah',
    'Post Oak Savannah',
    'Post Oak Savannah',
    'tpwd_guidelines_pobl',
  ),
  (
    'rolling_plains',
    'Rolling Plains',
    'Rolling Plains',
    'tpwd_guidelines_hprp',
  ),
  (
    'south_texas_plains',
    'South Texas Plains',
    'South Texas Plains',
    'tpwd_guidelines_stx',
  ),
  ('trans_pecos', 'Trans Pecos', 'Trans-Pecos', 'tpwd_guidelines_tp'),
];

void main() {
  final data = parseEcoregionData(
    File('assets/catalog/ecoregions.json').readAsStringSync(),
    knownFips: [
      for (final c in parseCountyDirectory(
        File('assets/catalog/counties.json').readAsStringSync(),
      ).counties)
        c.fips,
    ],
  );

  test('QA S02-2 AC2 (Q84): each ecoregion keeps its Q79 key and has the name, guideline and guideline page QA read on TPWD\'s site; only Trans-Pecos changed its name', () {
    expect(data.ecoregions.map((e) => e.key).toList(), [
      for (final row in _names) row.$1,
    ]);
    for (final (key, round4Name, tpwdName, guideline) in _names) {
      final e = data.byKey(key)!;
      expect(e.name, tpwdName, reason: key);
      expect(e.name == round4Name, key != 'trans_pecos', reason: key);
      expect(e.recheck, isFalse, reason: key);
      expect(e.source, guideline, reason: key);
      final (pdf, page, coverNames) = _guidelines[guideline]!;
      expect(data.sourceById(guideline)!.url, pdf, reason: key);
      expect(e.guidelinesUrl, page, reason: key);
      // The name is one of the guideline's own ecoregions, as its cover and
      // the agricultural land page's list write them ("&" there for
      // Cross Timbers; the file follows TPWD's text, which mostly writes
      // "and").
      expect(coverNames.replaceAll('&', 'and'), contains(e.name), reason: key);
    }
  });

  test('QA S02-2 AC1 (Q84): the sources are 96-354 for the ranges and the seven TPWD guidelines, each named with its cover title', () {
    expect(data.sources.map((s) => s.id).toList(), [
      'comptroller_96_354',
      ..._guidelines.keys,
    ]);
    for (final MapEntry(:key, value: (pdf, _, coverNames))
        in _guidelines.entries) {
      final source = data.sourceById(key)!;
      expect(source.url, pdf, reason: key);
      final plural =
          const {
            'tpwd_guidelines_epxt',
            'tpwd_guidelines_hprp',
            'tpwd_guidelines_pobl',
          }.contains(key)
          ? 'Regions'
          : 'Region';
      expect(
        source.name,
        'Texas Parks and Wildlife Department, Comprehensive Wildlife '
        'Management Planning Guidelines for the $coverNames Ecological '
        '$plural',
        reason: key,
      );
    }
    // Each guideline is used by at least one name, and no name uses 96-354.
    expect({
      for (final e in data.ecoregions) e.source,
    }, _guidelines.keys.toSet());
  });
}
