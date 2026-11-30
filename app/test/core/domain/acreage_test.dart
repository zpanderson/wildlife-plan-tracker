// S02-8 AC1 and AC5: the acreage rules and the minimum acreage note, with
// fixture data (not the real values).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

// The shared labels' "Minimum acreage note", as written there.
const explanation =
    "Under the Texas Comptroller's guidelines (96-354), a minimum applies only "
    'to a tract that is smaller than it was on Jan 1 last year. Tracts in a '
    'wildlife management property association, or managed for an endangered '
    'or threatened species or species of concern, have a lower minimum that '
    'applies every year. Other tracts have no minimum acreage.';
const blacklandNote =
    'Appraisal districts in the Blackland Prairies set a minimum between 12.5 '
    'and 16.7 acres; check yours.';
const blacklandHelper =
    'Appraisal districts in the Blackland Prairies set a minimum between 12.5 '
    'and 16.7 acres.';
const edwardsNote =
    'The Comptroller splits the Edwards Plateau in two: appraisal districts in '
    'the eastern part set a minimum between 14.3 and 20 acres, and in the '
    'western part between 25 and 50 acres; check yours.';
const edwardsHelper =
    'The Comptroller splits the Edwards Plateau in two: appraisal districts in '
    'the eastern part set a minimum between 14.3 and 20 acres, and in the '
    'western part between 25 and 50 acres.';
const gulfNote =
    'The Comptroller splits the Gulf Prairies and Marshes in two: appraisal '
    'districts on the upper coast set a minimum between 12.5 and 16.7 acres, '
    'and on the lower coast between 25 and 50 acres; check yours.';

Map<String, Object?> range(String region, num min, num max, [String? part]) => {
  'region': region,
  'part': part,
  'min': min,
  'max': max,
  'source': 'fixture',
};

/// AC5's fixture: Blackland Prairies 12.5–16.7; Edwards Plateau 14.3–20
/// "in the eastern part" and 25–50 "in the western part"; Llano Uplift with
/// none; Gulf Prairies and Marshes split by coast; and Trans Pecos, whose
/// 100 acres is the highest max.
final data = parseEcoregionData(
  jsonEncode({
    'format': 1,
    'version': 1,
    'updated': '2026-11-30',
    'sources': [
      {
        'id': 'fixture',
        'name': 'Fixture',
        'url': 'https://comptroller.texas.gov/fixture.pdf',
        'retrievedOn': '2026-11-30',
      },
    ],
    'ecoregions': [
      for (final (key, name, ranges) in [
        (
          'blackland_prairies',
          'Blackland Prairies',
          [range('Blackland Prairie', 12.5, 16.7)],
        ),
        (
          'edwards_plateau',
          'Edwards Plateau',
          [
            range('Edwards Plateau (Eastern)', 14.3, 20, 'in the eastern part'),
            range('Edwards Plateau (Western)', 25, 50, 'in the western part'),
          ],
        ),
        (
          'gulf_prairies_and_marshes',
          'Gulf Prairies and Marshes',
          [
            range(
              'Gulf Prairies and Marshes (Upper Coast)',
              12.5,
              16.7,
              'on the upper coast',
            ),
            range(
              'Gulf Prairies and Marshes (Lower Coast)',
              25,
              50,
              'on the lower coast',
            ),
          ],
        ),
        ('llano_uplift', 'Llano Uplift', <Map<String, Object?>>[]),
        ('trans_pecos', 'Trans Pecos', [range('Trans Pecos', 33.3, 100)]),
      ])
        {
          'key': key,
          'name': name,
          'source': 'fixture',
          'recheck': true,
          'guidelinesUrl': null,
          'minimumAcresRanges': ranges,
        },
    ],
  }),
  knownFips: const [],
);

AcreageNotice? notice(String acres, String? key) =>
    minimumAcreageNotice(wildlifeAcres: acres, ecoregionKey: key, data: data);

AcreageNotice note(String text) => AcreageNotice(AcreageNoticeKind.note, text);
AcreageNotice helper(String text) =>
    AcreageNotice(AcreageNoticeKind.helper, text);

void main() {
  test('S02-8 AC1: acreageErrors gives each field\'s error', () {
    const cant = "Wildlife acres can't be more than total acres";
    for (final (total, wildlife, totalError, wildlifeError) in [
      ('', '', null, null),
      ('800', '', null, null),
      ('800', '800', null, null),
      ('800', '900', null, cant),
      ('1,250', '1,250.01', null, cant),
      ('', '50', 'Enter the total acres', null),
      ('abc', '50', 'Enter a number greater than 0', null),
      ('800', '0', null, 'Enter a number greater than 0'),
    ]) {
      final errors = acreageErrors(totalAcres: total, wildlifeAcres: wildlife);
      expect(errors.total, totalError, reason: '"$total", "$wildlife"');
      expect(errors.wildlife, wildlifeError, reason: '"$total", "$wildlife"');
    }
  });

  group('S02-8 AC5: minimumAcreageNotice', () {
    test('S02-8 AC5: Blackland Prairies below its top gives the note; at or above, the helper', () {
      for (final acres in ['10', '16.69']) {
        expect(
          notice(acres, 'blackland_prairies'),
          note('$blacklandNote $explanation'),
          reason: acres,
        );
      }
      for (final acres in ['16.7', '200', '1,250']) {
        expect(
          notice(acres, 'blackland_prairies'),
          helper(blacklandHelper),
          reason: acres,
        );
      }
    });

    test('S02-8 AC5: Edwards Plateau gives both halves, compared with the higher top', () {
      expect(
        notice('30', 'edwards_plateau'),
        note('$edwardsNote $explanation'),
      );
      expect(
        notice('10', 'edwards_plateau'),
        note('$edwardsNote $explanation'),
      );
      expect(notice('50', 'edwards_plateau'), helper(edwardsHelper));
      expect(
        notice('30', 'gulf_prairies_and_marshes'),
        note('$gulfNote $explanation'),
      );
    });

    test('S02-8 AC5: no ecoregion gives the explanation and "Set the ecoregion …" below the highest max, else nothing', () {
      expect(
        notice('10', null),
        note('$explanation Set the ecoregion to see its range.'),
      );
      expect(
        notice('99.99', null),
        note('$explanation Set the ecoregion to see its range.'),
      );
      expect(notice('100', null), isNull);
      expect(notice('150', null), isNull);
      // A key the data doesn't have counts as no ecoregion (D02-5).
      expect(
        notice('10', 'hill_country'),
        note('$explanation Set the ecoregion to see its range.'),
      );
    });

    test('S02-8 AC5: an ecoregion with no range gives the explanation and "Check with your appraisal district …"', () {
      expect(
        notice('10', 'llano_uplift'),
        note(
          '$explanation Check with your appraisal district for its minimum.',
        ),
      );
      expect(notice('100', 'llano_uplift'), isNull);
    });

    test('S02-8 AC5: empty or invalid wildlife acres give nothing', () {
      for (final acres in ['', '  ', 'abc', '0', '-5', '1.005']) {
        expect(notice(acres, 'blackland_prairies'), isNull, reason: acres);
        expect(notice(acres, null), isNull, reason: acres);
      }
    });

    test('S02-8 AC5: never a county, never one number as "the minimum"', () {
      for (final key in [
        null,
        'blackland_prairies',
        'edwards_plateau',
        'llano_uplift',
      ]) {
        for (final acres in ['1', '15', '30', '60']) {
          final text = notice(acres, key)?.text ?? '';
          expect(text, isNot(contains('County')), reason: '$key $acres');
          expect(
            text,
            isNot(matches(RegExp(r'minimum (is|of) \d'))),
            reason: '$key $acres',
          );
          expect(text, isNot(contains('warning')));
        }
      }
    });
  });
}
