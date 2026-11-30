// QA round 4, S02-8 AC5 (the minimum acreage note) with the real
// ecoregions.json from S02-2, and its edges. The texts are QA's own copy of
// the shared labels' "Minimum acreage note" in docs/backlog/sprint-02.md.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

const _explanation =
    "Under the Texas Comptroller's guidelines (96-354), a minimum applies only "
    'to a tract that is smaller than it was on Jan 1 last year. Tracts in a '
    'wildlife management property association, or managed for an endangered '
    'or threatened species or species of concern, have a lower minimum that '
    'applies every year. Other tracts have no minimum acreage.';
const _setEnding = 'Set the ecoregion to see its range.';
const _checkEnding = 'Check with your appraisal district for its minimum.';

// dart format off
/// Each bundled ecoregion: its key, its range sentence without the ending,
/// and the top of its range.
const _sentences = <(String, String, double)>[
  ('blackland_prairies', 'Appraisal districts in the Blackland Prairie set a minimum between 12.5 and 16.7 acres', 16.7),
  ('cross_timbers_and_prairies', 'Appraisal districts in the Cross Timbers and Prairies set a minimum between 14.3 and 20 acres', 20),
  ('edwards_plateau', 'The Comptroller splits the Edwards Plateau in two: appraisal districts in the eastern part set a minimum between 14.3 and 20 acres, and in the western part between 25 and 50 acres', 50),
  ('gulf_prairies_and_marshes', 'The Comptroller splits the Gulf Prairies and Marshes in two: appraisal districts on the upper coast set a minimum between 12.5 and 16.7 acres, and on the lower coast between 25 and 50 acres', 50),
  ('high_plains', 'Appraisal districts in the High Plains set a minimum between 25 and 50 acres', 50),
  ('pineywoods', 'Appraisal districts in the Pineywoods set a minimum between 12.5 and 16.7 acres', 16.7),
  ('post_oak_savannah', 'Appraisal districts in the Post Oak Savannah set a minimum between 12.5 and 16.7 acres', 16.7),
  ('rolling_plains', 'Appraisal districts in the Rolling Plains set a minimum between 25 and 50 acres', 50),
  ('south_texas_plains', 'Appraisal districts in the South Texas Plains set a minimum between 25 and 50 acres', 50),
  // TPWD's "Trans-Pecos" since the Q84 re-check (2026-11-30).
  ('trans_pecos', 'Appraisal districts in the Trans-Pecos set a minimum between 33.3 and 100 acres', 100),
];
// dart format on

final _fips = [
  for (final c in parseCountyDirectory(
    File('assets/catalog/counties.json').readAsStringSync(),
  ).counties)
    c.fips,
];

Map<String, Object?> _json() =>
    jsonDecode(File('assets/catalog/ecoregions.json').readAsStringSync())
        as Map<String, Object?>;

EcoregionData _parse(Map<String, Object?> json) =>
    parseEcoregionData(jsonEncode(json), knownFips: _fips);

AcreageNotice _note(String text) => AcreageNotice(AcreageNoticeKind.note, text);
AcreageNotice _helper(String text) =>
    AcreageNotice(AcreageNoticeKind.helper, text);

/// [acres] written as the user would type it, e.g. "16.69", "1,000".
String _typed(num acres) {
  final text = acres == acres.roundToDouble()
      ? acres.toStringAsFixed(0)
      : acres.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  return text;
}

void main() {
  final data = _parse(_json());

  AcreageNotice? notice(String acres, String? key, [EcoregionData? d]) =>
      minimumAcreageNotice(
        wildlifeAcres: acres,
        ecoregionKey: key,
        data: d ?? data,
      );

  test('QA S02-8 AC5: with the bundled ecoregions.json, every ecoregion\'s note (below the top) and helper (at or above it) are the shared labels\' texts', () {
    expect(
      [for (final (key, _, _) in _sentences) key],
      [for (final e in data.ecoregions) e.key],
    );
    for (final (key, sentence, top) in _sentences) {
      final note = _note('$sentence; check yours. $_explanation');
      final helper = _helper('$sentence.');
      final range = data.minimumAcresRangesFor(key)!;
      final bottom = range.map((r) => r.min).reduce((a, b) => a < b ? a : b);
      for (final acres in [0.01, 1, bottom, top - 0.01]) {
        expect(notice(_typed(acres), key), note, reason: '$key $acres');
      }
      for (final acres in [top, top + 0.01, 1000, 10000000]) {
        expect(notice(_typed(acres), key), helper, reason: '$key $acres');
      }
    }
  });

  test('QA S02-8 AC5: with no ecoregion, or a key the data doesn\'t have, below 100 acres the explanation and "Set the ecoregion…"; at 100 or more nothing', () {
    const note = AcreageNotice(
      AcreageNoticeKind.note,
      '$_explanation $_setEnding',
    );
    for (final key in [null, 'llano_uplift', 'EDWARDS_PLATEAU', '']) {
      for (final acres in ['0.01', '10', '16.7', '50', '99.99']) {
        expect(notice(acres, key), note, reason: '$key $acres');
      }
      for (final acres in ['100', '100.01', '5,000']) {
        expect(notice(acres, key), isNull, reason: '$key $acres');
      }
    }
  });

  test('QA S02-8 AC5: an ecoregion with no range gives the explanation and "Check with your appraisal district…" below the file\'s highest max, and nothing at it; a file with no ranges gives nothing', () {
    final json = _json();
    for (final e
        in (json['ecoregions']! as List<Object?>)
            .cast<Map<String, Object?>>()) {
      if (e['key'] == 'pineywoods') e['minimumAcresRanges'] = <Object?>[];
    }
    final noPineywoods = _parse(json);
    expect(
      notice('99.99', 'pineywoods', noPineywoods),
      _note('$_explanation $_checkEnding'),
    );
    expect(notice('100', 'pineywoods', noPineywoods), isNull);
    // Trans Pecos still sets the highest max.
    expect(noPineywoods.highestMinimumAcresMax, 100);

    // Without Trans Pecos's range, the highest max is 50.
    final lower = _json();
    for (final e
        in (lower['ecoregions']! as List<Object?>)
            .cast<Map<String, Object?>>()) {
      if (e['key'] == 'trans_pecos') e['minimumAcresRanges'] = <Object?>[];
    }
    final lowerData = _parse(lower);
    expect(lowerData.highestMinimumAcresMax, 50);
    expect(
      notice('49.99', null, lowerData),
      _note('$_explanation $_setEnding'),
    );
    expect(notice('50', null, lowerData), isNull);
    expect(
      notice('60', 'trans_pecos', lowerData),
      isNull,
      reason: 'no range, and over the highest max',
    );

    final none = _json();
    for (final e
        in (none['ecoregions']! as List<Object?>)
            .cast<Map<String, Object?>>()) {
      e['minimumAcresRanges'] = <Object?>[];
    }
    final noRanges = _parse(none);
    expect(noRanges.highestMinimumAcresMax, isNull);
    for (final key in [null, 'pineywoods']) {
      expect(notice('0.01', key, noRanges), isNull, reason: '$key');
    }
  });

  test('QA S02-8 AC5: empty or invalid wildlife acres give nothing; digits with commas, spaces or a leading or trailing point are read', () {
    for (final key in [null, 'blackland_prairies', 'edwards_plateau']) {
      for (final text in [
        '',
        '   ',
        ',',
        '0',
        '0.00',
        '-0',
        '-5',
        'abc',
        '12.345',
        '10,000,000.01',
        '1e3',
        '+5',
        '５',
        'Infinity',
        'NaN',
        '1.2.3',
      ]) {
        expect(notice(text, key), isNull, reason: '$key "$text"');
      }
    }
    final blackland = _sentences.first.$2;
    expect(
      notice(' 10 ', 'blackland_prairies'),
      _note('$blackland; check yours. $_explanation'),
    );
    expect(
      notice('.5', 'blackland_prairies'),
      _note('$blackland; check yours. $_explanation'),
    );
    expect(
      notice('16.', 'blackland_prairies'),
      _note('$blackland; check yours. $_explanation'),
    );
    expect(notice('1,000', 'blackland_prairies'), _helper('$blackland.'));
    // A decimal comma is a thousands comma (S02-7 observation 27): "16,5"
    // reads as 165, over the top, so it gets the helper.
    expect(notice('16,5', 'blackland_prairies'), _helper('$blackland.'));
  });

  test('QA S02-8 AC5: no text names a county, says what the minimum "is", or gives a number outside a "between … and … acres" range', () {
    final texts = <String>{};
    for (final key in [
      null,
      'llano_uplift',
      for (final e in data.ecoregions) e.key,
    ]) {
      for (final acres in ['1', '15', '30', '75', '99', '150']) {
        final n = notice(acres, key);
        if (n != null) texts.add(n.text);
      }
    }
    expect(texts.length, greaterThan(10));
    for (final text in texts) {
      expect(text, isNot(contains('County')), reason: text);
      expect(text.toLowerCase(), isNot(contains('minimum is')), reason: text);
      expect(text.toLowerCase(), isNot(contains('minimum of')), reason: text);
      final rest = text
          .replaceAll(RegExp(r'between \d+(\.\d+)? and \d+(\.\d+)? acres'), '')
          .replaceAll('(96-354)', '')
          .replaceAll('Jan 1 ', '');
      expect(rest, isNot(matches(RegExp(r'\d'))), reason: text);
      // Nothing asks the user anything.
      expect(text, isNot(contains('?')), reason: text);
    }
    // Only the two kinds exist: never a warning or an error.
    expect(AcreageNoticeKind.values, [
      AcreageNoticeKind.helper,
      AcreageNoticeKind.note,
    ]);
    expect(minimumAcreageExplanation, _explanation);
    expect(setEcoregionEnding, _setEnding);
    expect(checkDistrictEnding, _checkEnding);
  });
}
