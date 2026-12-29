// S06-2: the bundled form file, assets/forms/pwd_888.json, and its logo,
// against the catalog and against the Word file's list of fields as
// S06-17's reader measured it (docs/design/data/forms/pwd-888-measured.json).
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

final form = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);
final catalog = parseCatalog(
  File('assets/catalog/practices.json').readAsStringSync(),
);
final measured = jsonDecode(
  File('../docs/design/data/forms/pwd-888-measured.json').readAsStringSync(),
) as Map<String, Object?>;

/// The Word file's fields as S06-17's reader lists them: number to kind
/// (`box`, `blank` or `hidden`).
final wordFields = {
  for (final f
      in (measured['fields']! as List<Object?>).cast<Map<String, Object?>>())
    f['n'] as int: f['kind'] as String,
};

/// The block each Word field is in.
final wordFieldBlock = {
  for (final f
      in (measured['fields']! as List<Object?>).cast<Map<String, Object?>>())
    f['n'] as int: f['block'] as int,
};

/// A block's printed text, whitespace collapsed and field marks dropped.
String _printed(String text) => text
    .replaceAll(RegExp(r'[\[{<]\d+[\]}>]'), ' ')
    .replaceAll('<logo>', ' ')
    .replaceAll(' | ', ' ')
    .replaceAll('\f', ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .join(' ');

final blockText = {
  for (final b
      in (measured['blocks']! as List<Object?>).cast<Map<String, Object?>>())
    b['n'] as int: _printed(b['text'] as String),
};

final formText = [for (final n in blockText.keys.toList()..sort()) blockText[n]]
    .join(' ');

/// Every box's and blank's place among the Word file's fields, with what
/// it is in the form's file.
List<(int, String, String)> places() => [
  for (final field in form.allFields)
    if (field.kind == FormFieldKind.choice)
      for (final option in field.options)
        (option.wordField, 'box', '${field.fullKey}=${option.key}')
    else
      (
        field.wordField!,
        field.kind == FormFieldKind.check ? 'box' : 'blank',
        field.fullKey,
      ),
];

/// Section 7's items, in the form's order, and the items this file adds
/// for the form's lines that belong to no one practice (the predator
/// block's two "Method of control:" sets and its one "Additional
/// Information" line; the certification's date).
const itemKeys = [
  'part1',
  'part2',
  'part3',
  'habitat.grazing_management',
  'habitat.prescribed_burning',
  'habitat.range_enhancement',
  'habitat.brush_management',
  'habitat.fence_modification',
  'habitat.riparian_management',
  'habitat.wetland_enhancement',
  'habitat.species_of_concern',
  'habitat.prescribed_control',
  'habitat.wildlife_restoration',
  'erosion.pond_construction',
  'erosion.gully_shaping',
  'erosion.revegetation',
  'erosion.critical_areas',
  'erosion.dike_levee',
  'erosion.water_diversion',
  'predator.fire_ants',
  'predator.cowbirds',
  'predator.grackle_starling_sparrow',
  'predator.bird_control_method',
  'predator.coyotes',
  'predator.feral_hogs',
  'predator.raccoon',
  'predator.skunk',
  'predator.bobcat',
  'predator.mountain_lion',
  'predator.rat_snakes',
  'predator.feral_cats_dogs',
  'predator.predator_control_method',
  'predator.general',
  'water.marsh_wetland',
  'water.watering_facilities',
  'water.spring_development',
  'food.grazing_management',
  'food.prescribed_burning',
  'food.range_enhancement',
  'food.food_plots',
  'food.feeders_minerals',
  'food.tame_pasture',
  'food.transition_management',
  'shelter.nest_boxes',
  'shelter.brush_piles',
  'shelter.fence_line',
  'shelter.hay_meadow',
  'shelter.half_cutting',
  'shelter.woody_plant',
  'shelter.snags',
  'census.spotlight',
  'census.incidental',
  'census.stand_counts',
  'census.aerial',
  'census.track_counts',
  'census.daylight_counts',
  'census.harvest_data',
  'census.browse_surveys',
  'census.protected_species',
  'census.nongame',
  'census.miscellaneous',
  'part5',
  'certification',
];

/// Section 7's "The app proposes" column: every fill rule but each item's
/// own box (`workLogged`) and its "Additional Information" (`workSummary`).
const proposed = {
  'pwd888.part1.year': 'year',
  'pwd888.part1.account_number': 'accounts',
  'pwd888.part1.owner_name': 'ownerNames',
  'pwd888.part1.mailing_address': 'ownerStreet',
  'pwd888.part1.city_state_zip': 'ownerCityStateZip',
  'pwd888.part1.phone': 'ownerPhone',
  'pwd888.part1.tract_name': 'propertyName',
  'pwd888.part1.majority_county': 'propertyCounty',
  'pwd888.part1.additional_counties': 'propertyAdditionalCounties',
  'pwd888.part2.habitat_control': 'anyChecked habitatControl',
  'pwd888.part2.erosion_control': 'anyChecked erosionControl',
  'pwd888.part2.predator_control': 'anyChecked predatorControl',
  'pwd888.part2.census': 'anyChecked census',
  'pwd888.part2.supplemental_water': 'anyChecked supplementalWater',
  'pwd888.part2.supplemental_food': 'anyChecked supplementalFood',
  'pwd888.part2.supplemental_shelter': 'anyChecked supplementalShelter',
  'pwd888.habitat.prescribed_burning.acres': 'loggedAmount acres',
  'pwd888.habitat.prescribed_burning.burn_date': 'workDates',
  'pwd888.habitat.range_enhancement.acres': 'loggedAmount acres',
  'pwd888.habitat.range_enhancement.date': 'workDates',
  'pwd888.habitat.brush_management.acres': 'loggedAmount acres',
  'pwd888.erosion.pond_construction.date': 'workDates',
  'pwd888.erosion.gully_shaping.acres_annually': 'loggedAmount acres',
  'pwd888.erosion.gully_shaping.date': 'workDates',
  'pwd888.erosion.revegetation.date': 'workDates',
  'pwd888.water.marsh_wetland.date': 'workDates',
  // S10-3 (2026-12-22, O89): never the two seasons' acres added.
  // S13-2 (2026-12-23): each plot once, when plots were picked.
  'pwd888.food.food_plots.size': 'placesAmount acres',
  'pwd888.food.food_plots.cool_season': 'workLogged food_plots_cool_season',
  'pwd888.food.food_plots.warm_season': 'workLogged food_plots_warm_season',
  'pwd888.food.feeders_minerals.feeders': 'featureCount feeder',
  // S13-2: from the map.
  // S17-8: what the year's boxes are for.
  'pwd888.shelter.nest_boxes.target_species': 'boxTargetSpecies',
  'pwd888.shelter.nest_boxes.cavity': 'featureAny nestBox',
  'pwd888.shelter.nest_boxes.cavity.number': 'featureCount nestBox',
  'pwd888.shelter.nest_boxes.bat_boxes': 'featureAny batHouse',
  'pwd888.shelter.nest_boxes.bat_boxes.number': 'featureCount batHouse',
  'pwd888.shelter.nest_boxes.raptor_poles': 'featureAny raptorPole',
  'pwd888.shelter.nest_boxes.raptor_poles.number': 'featureCount raptorPole',
  'pwd888.census.stand_counts.stands': 'placesAmount blindOrStand',
  'pwd888.shelter.fence_line.length': 'loggedAmount miles',
  'pwd888.shelter.hay_meadow.acres': 'loggedAmount acres',
  'pwd888.shelter.half_cutting.acreage': 'loggedAmount acres',
  'pwd888.shelter.woody_plant.acreage': 'loggedAmount acres',
  'pwd888.census.spotlight.date_a': 'workDate 1',
  'pwd888.census.spotlight.date_b': 'workDate 2',
  'pwd888.census.spotlight.date_c': 'workDate 3',
  'pwd888.census.incidental.dates': 'workDates',
  'pwd888.census.stand_counts.dates': 'workDates',
  'pwd888.census.miscellaneous.remote_detection': 'workLogged',
  'pwd888.predator.general.additional': 'workSummary activity',
  'pwd888.part5.attachments': 'attachments',
};

String describe(FillRule rule) => [
  rule.name,
  ?rule.unit,
  ?rule.number?.toString(),
  ?rule.featureType,
  ?rule.activity?.name,
  ...rule.catalogKeys,
  ?rule.scope,
].join(' ');

/// The Dart files under [dir] that name the logo's asset.
List<String> logoNamers(Directory dir) => [
  for (final file in dir.listSync(recursive: true))
    if (file is File &&
        file.path.endsWith('.dart') &&
        file.readAsStringSync().contains('pwd_888_logo'))
      file.path,
];

/// The Word files that may be in the repository, by SHA-256: an invented form
/// ("Our Test Form") saved by LibreOffice for S14-2's reader tests, holding
/// nothing of TPWD's or of anyone's plan. A new or changed file fails the
/// checks below until someone has looked inside it and named it here.
const _ourWordSamples = {
  'form.doc':
      '4437f4c5a692041fdfe70c96f4603e5eeca0e59df16e6ff55b27f655bdbfc368',
  'form.docx':
      '207d317d2641363154169cce277cd1975d1bdf4be5207f2af323f3e970a8a38c',
  'form_password.doc':
      'e60023306e0a75f3ee8e05e278c7c5d2a2d2aa1e1ffa361d64efabcf4614be35',
  'form_password.docx':
      'ce3a140fc9e88d6b0b3f309899f5ba55113d229818a64e839e01f2da4378ca5c',
};

bool _isOurWordSample(File file) =>
    _ourWordSamples[file.uri.pathSegments.last] ==
    sha256.convert(file.readAsBytesSync()).toString();

void main() {
  group('S06-2 AC1: the bundled form file', () {
    test('S06-2 AC1: format 1, version 5, form pwd888, number "PWD 888-W7000" '
        'and revision "07/08"', () {
      expect(form.format, 1);
      // S07-14 (2026-12-17): version 2 adds the census items' fill rules
      // (AC2 below holds that nothing else changed). S10-3 (2026-12-22):
      // version 3 adds the rules over what entries say (O89, O90). S13-2
      // (2026-12-23): version 4 adds those over the map (map-work.md 4.4).
      // S17-4 (2026-12-29): version 5 adds a practice to the nongame census.
      expect(form.version, 5);
      expect(form.form, 'pwd888');
      expect(form.number, 'PWD 888-W7000');
      expect(form.revision, '07/08');
    });

    test('S06-2 AC1: the source block: TPWD\'s name, the address, the source '
        'file\'s SHA-256 (the one S06-17\'s reader read), retrieved '
        '2026-12-07, the credit and the terms', () {
      final source = form.source;
      expect(
        source.name,
        'Texas Parks and Wildlife Department: Wildlife Management Annual '
        'Report (PWD-888)',
      );
      expect(source.publisher, 'Texas Parks and Wildlife Department');
      expect(source.title, 'Wildlife Management Annual Report');
      expect(source.code, 'PWD-888');
      expect(
        source.url,
        'https://tpwd.texas.gov/publications/pwdforms/media/'
        'pwd_888_w7000_wildlife_management_appraisal_report.doc',
      );
      expect(source.sha256, startsWith('9c7675'));
      expect(source.sha256, endsWith('ac96'));
      expect(
        source.sha256,
        (measured['source']! as Map<String, Object?>)['sha256'],
      );
      expect(source.retrieved, DateTime.utc(2026, 12, 7));
      expect(
        source.credit,
        'Information courtesy Texas Parks and Wildlife Department © 2008',
      );
      expect(
        source.terms,
        allOf(
          contains('https://tpwd.texas.gov/site/policies/copyright-policy'),
          contains('noncommercial use with full credit'),
          contains('O63'),
        ),
      );
    });

    test('S06-2 AC1: the logo entry: asset, SHA-256, pixels, where it came '
        'from and its credit', () {
      final logo = form.logo!;
      expect(logo.asset, 'assets/forms/pwd_888_logo.png');
      expect(logo.sha256, startsWith('cc5d2b'));
      expect(logo.sha256, endsWith('4a0b'));
      expect((logo.width, logo.height), (669, 669));
      expect(logo.from, contains('byte 343'));
      expect(
        logo.credit,
        'Artwork courtesy Texas Parks and Wildlife Department © 2008',
      );
    });

    test('S06-2 AC1: the parts in the form\'s order: Parts I to III, Part '
        'IV\'s heading and its seven activities in the form\'s order, then '
        'Part V', () {
      expect(
        [for (final p in form.parts) p.key],
        [
          'part1',
          'part2',
          'part3',
          'part4',
          'part4.habitat',
          'part4.erosion',
          'part4.predator',
          'part4.water',
          'part4.food',
          'part4.shelter',
          'part4.census',
          'part5',
        ],
      );
      expect(
        [for (final p in form.parts) ?p.activity],
        [
          Activity.habitatControl,
          Activity.erosionControl,
          Activity.predatorControl,
          Activity.supplementalWater,
          Activity.supplementalFood,
          Activity.supplementalShelter,
          Activity.census,
        ],
      );
    });

    test('S06-2 AC1: the items are section 7\'s, in the form\'s order', () {
      expect([for (final i in form.allItems) i.key], itemKeys);
    });

    test('S06-2 AC1: Part I\'s, Part II\'s and Part III\'s keys are '
        'section 7\'s, Part II in the form\'s order (census fourth)', () {
      List<String> keysOf(String item) => [
        for (final f in form.allFields)
          if (f.fullKey.startsWith('pwd888.$item.')) f.fullKey,
      ];
      expect(keysOf('part1'), [
        'pwd888.part1.year',
        'pwd888.part1.account_number',
        'pwd888.part1.owner_name',
        'pwd888.part1.mailing_address',
        'pwd888.part1.city_state_zip',
        'pwd888.part1.phone',
        'pwd888.part1.tract_name',
        'pwd888.part1.majority_county',
        'pwd888.part1.additional_counties',
      ]);
      expect(keysOf('part2'), [
        'pwd888.part2.habitat_control',
        'pwd888.part2.erosion_control',
        'pwd888.part2.predator_control',
        'pwd888.part2.census',
        'pwd888.part2.supplemental_water',
        'pwd888.part2.supplemental_food',
        'pwd888.part2.supplemental_shelter',
      ]);
      expect(keysOf('part3'), [
        'pwd888.part3.member',
        'pwd888.part3.association_name',
      ]);
      final member = form.fieldByKey('pwd888.part3.member')!;
      expect(member.kind, FormFieldKind.choice);
      expect([for (final o in member.options) o.key], ['yes', 'no']);
    });

    test('S06-2 AC1: every item of Part IV with a box of its own has it as '
        '"checked", filled by workLogged, and every "Additional '
        'Information:" line is a longText filled by workSummary and '
        'carried', () {
      for (final item in form.allItems) {
        if (!item.key.contains('.')) continue;
        final ownBox = item.fields.where((f) => f.key == 'checked');
        if (ownBox.isEmpty) continue;
        expect(item.fields.first.key, 'checked', reason: item.key);
        expect(ownBox.single.kind, FormFieldKind.check);
        expect(ownBox.single.fill!.known, FillRuleName.workLogged);
        expect(ownBox.single.fill!.catalogKeys, isEmpty);
        expect(ownBox.single.carry, isFalse, reason: item.key);
      }
      final additional = [
        for (final f in form.allFields)
          if (f.key == 'additional') f,
      ];
      expect(additional, hasLength(42));
      // S07-14 (2026-12-17): the spotlight counts', the incidental
      // observations' and the harvest data's are `censusSummary`, which
      // gives `workSummary`'s sentence with no census record behind them.
      const census = {
        'pwd888.census.spotlight.additional',
        'pwd888.census.incidental.additional',
        'pwd888.census.harvest_data.additional',
      };
      for (final field in additional) {
        expect(field.kind, FormFieldKind.longText, reason: field.fullKey);
        expect(field.label, 'Additional Information:');
        expect(
          field.fill!.known,
          census.contains(field.fullKey)
              ? FillRuleName.censusSummary
              : FillRuleName.workSummary,
          reason: field.fullKey,
        );
        expect(field.carry, isTrue);
      }
      expect(
        [
          for (final i in form.allItems)
            if (i.key.contains('.') &&
                i.fields.every((f) => f.key != 'checked'))
              i.key,
        ],
        [
          'predator.bird_control_method',
          'predator.predator_control_method',
          'predator.general',
        ],
      );
    });

    test('S06-2 AC1: the fill rules are section 7\'s "The app proposes", '
        'and no other field has one', () {
      // S07-14 (2026-12-17): the census rules are pinned by S07-14 AC2.
      // S10-3 (2026-12-22): the detail rules by its cross-file test.
      final rules = {
        for (final f in form.allFields)
          if (f.fill != null &&
              f.key != 'checked' &&
              f.key != 'additional' &&
              !_censusRules.contains(f.fill!.known) &&
              !_detailRules.contains(f.fill!.known))
            f.fullKey: describe(f.fill!),
        'pwd888.predator.general.additional': describe(
          form.fieldByKey('pwd888.predator.general.additional')!.fill!,
        ),
      };
      expect(rules, proposed);
      for (final f in form.allFields) {
        if (f.fill != null) {
          expect(f.fill!.known, isNotNull, reason: f.fullKey);
        }
      }
    });

    test('S06-2 AC1: "carry": Part III, the detail boxes and blanks and '
        '"Additional Information" copy forward; Part I, Part II, each '
        'item\'s own box and what a rule fills (amounts, dates) don\'t', () {
      for (final f in form.allFields) {
        // S07-14 (2026-12-17): a census rule's field is carried too (design
        // 6.7), so a copied answer can be compared (S07-14 AC5).
        final ruled =
            f.fill != null &&
            f.key != 'additional' &&
            !_censusRules.contains(f.fill!.known);
        // S10-3 (2026-12-22, Q292, Q293): the food plots' "Size:" is what
        // stands, so an answer to it carries; what a job fills doesn't.
        // S13-2 (2026-12-23): so are the nest boxes and the count stands,
        // which carried before the map filled them.
        final carried =
            f.fullKey == 'pwd888.food.food_plots.size' ||
            f.fullKey == 'pwd888.census.stand_counts.stands' ||
            f.fullKey.startsWith('pwd888.shelter.nest_boxes.') &&
                f.key != 'checked' ||
            !ruled &&
                !f.fullKey.startsWith('pwd888.part1.') &&
                !f.fullKey.startsWith('pwd888.part2.') &&
                f.fullKey != 'pwd888.certification.date';
        expect(f.carry, carried, reason: f.fullKey);
      }
      expect(form.fieldByKey('pwd888.part3.member')!.carry, isTrue);
      expect(form.fieldByKey('pwd888.part3.association_name')!.carry, isTrue);
    });

    test('S06-2 AC1: kinds: a box is a check, a Yes and No pair is a choice, '
        'a blank is text and "Additional Information" and Part V\'s box '
        'are longText', () {
      final kinds = <FormFieldKind, int>{};
      for (final f in form.allFields) {
        kinds[f.kind] = (kinds[f.kind] ?? 0) + 1;
        expect(f.kind, isNot(FormFieldKind.unknown), reason: f.fullKey);
      }
      expect(kinds[FormFieldKind.choice], 8);
      expect(kinds[FormFieldKind.longText], 43);
      expect(
        form.fieldByKey('pwd888.part5.attachments')!.kind,
        FormFieldKind.longText,
      );
      for (final f in form.allFields.where(
        (f) => f.kind == FormFieldKind.choice,
      )) {
        expect(
          {for (final o in f.options) o.key},
          {'yes', 'no'},
          reason: f.fullKey,
        );
      }
    });

    test('S06-2 AC1: every part and item title, note, group and label is '
        'TPWD\'s printed text (whitespace collapsed), and each field\'s '
        'label is printed beside its Word field', () {
      for (final part in form.parts) {
        expect(formText, contains(part.title), reason: part.key);
        if (part.note != null) expect(formText, contains(part.note));
        for (final item in part.items) {
          expect(formText, contains(item.title), reason: item.key);
          if (item.note != null) expect(formText, contains(item.note));
        }
      }
      for (final field in form.allFields) {
        if (field.group != null) {
          expect(formText, contains(field.group), reason: field.fullKey);
        }
        final label = field.label;
        if (label == null) continue;
        final place = field.wordField ?? field.options.first.wordField;
        final block = wordFieldBlock[place]!;
        final near = [
          for (final n in [block - 1, block, block + 1]) ?blockText[n],
        ];
        // The certification's date is labeled under the signature line,
        // three blocks below its blank.
        if (field.fullKey == 'pwd888.certification.date') {
          expect(formText, contains('Signature Date'));
          continue;
        }
        expect(
          near.any((t) => t.contains(label)),
          isTrue,
          reason: '${field.fullKey}: "$label" not by Word field $place',
        );
      }
      for (final field in form.allFields) {
        for (final option in field.options) {
          final block = wordFieldBlock[option.wordField]!;
          expect(blockText[block], contains(option.label));
        }
      }
    });
  });

  group('S06-2 AC3: keys, the catalog and the count of boxes and blanks', () {
    test('S06-2 AC3: every key starts "pwd888.", uses only lowercase '
        'letters, digits, "_", "-" and dots, and is unique', () {
      final keys = [for (final f in form.allFields) f.fullKey];
      expect(keys, hasLength(439));
      for (final key in keys) {
        expect(key, startsWith('pwd888.'));
        expect(isWellFormedFormKey(key), isTrue, reason: key);
        expect(RegExp(r'^[a-z0-9_.\-]+$').hasMatch(key), isTrue);
      }
      expect(keys.toSet(), hasLength(keys.length));
      final items = [for (final i in form.allItems) 'pwd888.${i.key}'];
      expect(items.toSet(), hasLength(items.length));
      for (final key in items) {
        expect(isWellFormedFormKey(key), isTrue, reason: key);
      }
      final parts = [for (final p in form.parts) p.key];
      expect(parts.toSet(), hasLength(parts.length));
    });

    test('S06-2 AC3: every catalogKeys entry is a key in practices.json', () {
      for (final item in form.allItems) {
        for (final key in item.catalogKeys) {
          expect(catalog.byKey(key), isNotNull, reason: '${item.key}: $key');
        }
      }
      for (final f in form.allFields) {
        for (final key in f.fill?.catalogKeys ?? const <String>[]) {
          expect(catalog.byKey(key), isNotNull, reason: f.fullKey);
        }
      }
    });

    test('S06-2 AC3: every catalog practice is in some item\'s catalogKeys '
        'or in the list of practices the form doesn\'t have, and that '
        'list is forest_management and pond_tank_improvements', () {
      expect(form.catalogNotOnForm, [
        'forest_management',
        'pond_tank_improvements',
      ]);
      final mapped = {for (final i in form.allItems) ...i.catalogKeys};
      for (final practice in catalog.practices) {
        expect(
          mapped.contains(practice.key) ||
              form.catalogNotOnForm.contains(practice.key),
          isTrue,
          reason: practice.key,
        );
      }
      for (final key in form.catalogNotOnForm) {
        expect(mapped, isNot(contains(key)));
        expect(catalog.byKey(key), isNotNull);
      }
    });

    test('S06-2 AC3: an item\'s practices are of its part\'s activity', () {
      for (final part in form.parts.where((p) => p.activity != null)) {
        for (final item in part.items) {
          for (final key in item.catalogKeys) {
            expect(
              catalog.byKey(key)!.activity,
              part.activity,
              reason: '${item.key}: $key',
            );
          }
        }
      }
    });

    test('S06-2 AC3: the fields account for all 280 boxes and 167 blanks, a '
        'choice taking one box for each option', () {
      final all = places();
      expect(all.where((p) => p.$2 == 'box'), hasLength(280));
      expect(all.where((p) => p.$2 == 'blank'), hasLength(167));
    });
  });

  group('S06-2 AC4: each box, blank and option has its place among the '
      'Word file\'s 476 fields', () {
    test('S06-2 AC4: no number is used twice, all 447 are used, and the 29 '
        'left are exactly the one-point fields the reader lists', () {
      final numbers = [for (final p in places()) p.$1];
      expect(numbers, hasLength(447));
      expect(numbers.toSet(), hasLength(447));
      expect(wordFields.keys.toSet(), {for (var n = 1; n <= 476; n++) n});
      final hidden = {
        for (final MapEntry(:key, :value) in wordFields.entries)
          if (value == 'hidden') key,
      };
      expect(hidden, hasLength(29));
      expect(
        {for (var n = 1; n <= 476; n++) n}.difference(numbers.toSet()),
        hidden,
      );
    });

    test('S06-2 AC4: each box and option is one of the reader\'s boxes and '
        'each blank one of its blanks, in document order', () {
      final all = places();
      for (final (number, kind, key) in all) {
        expect(wordFields[number], kind, reason: '$key is Word field $number');
      }
      final numbers = [for (final p in all) p.$1];
      expect(numbers, [...numbers]..sort(), reason: 'the form\'s order');
    });
  });

  group('S06-2 AC5: the logo asset', () {
    test('S06-2 AC5: assets/forms/pwd_888_logo.png has the logo entry\'s '
        'SHA-256 (cc5d2b…4a0b) and is 669 by 669 pixels: the picture inside '
        'TPWD\'s Word file, unchanged', () {
      final bytes = File(form.logo!.asset).readAsBytesSync();
      expect(sha256.convert(bytes).toString(), form.logo!.sha256);
      expect(
        form.logo!.sha256,
        'cc5d2b8202ff4fb91cc7a75d5e5e30af82918537f994e26d84c30b668cb64a0b',
      );
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      int be32(int at) =>
          (bytes[at] << 24) |
          (bytes[at + 1] << 16) |
          (bytes[at + 2] << 8) |
          bytes[at + 3];
      expect(String.fromCharCodes(bytes.sublist(12, 16)), 'IHDR');
      expect((be32(16), be32(20)), (669, 669));
      expect(bytes, hasLength(3240));
      expect(
        (measured['logo']! as Map<String, Object?>)['sha256'],
        form.logo!.sha256,
        reason: 'the reader took it from the Word file',
      );
    });
  });

  group('S06-2 AC6: only the form\'s file names the logo', () {
    test('S06-2 AC6: no Dart file under lib/ names the logo\'s asset '
        '(pwd_888_logo)', () {
      expect(logoNamers(Directory('lib')), isEmpty);
      expect(
        File('assets/forms/pwd_888.json').readAsStringSync(),
        contains('assets/forms/pwd_888_logo.png'),
      );
    });

    test('S06-2 AC6: the scan finds a Dart file that names it', () {
      final dir = Directory.systemTemp.createTempSync('s06_2_ac6_');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}/a.dart').writeAsStringSync('const a = 1;\n');
      Directory('${dir.path}/deep').createSync();
      File('${dir.path}/deep/b.dart')
          .writeAsStringSync("const logo = 'assets/forms/pwd_888_logo.png';\n");
      File('${dir.path}/c.json').writeAsStringSync('"pwd_888_logo"');
      expect(logoNamers(dir), [endsWith('b.dart')]);
    });
  });

  group('S06-2 AC9: TPWD\'s files are not in the repository', () {
    test('S14-2: the only Word files are our four samples, each held to its '
        'contents', () {
      for (final name in _ourWordSamples.keys) {
        expect(_isOurWordSample(File('test/support/word/$name')), isTrue);
      }
      final dir = Directory.systemTemp.createTempSync('word_sample');
      addTearDown(() => dir.deleteSync(recursive: true));
      final sample = File('test/support/word/form.doc').readAsBytesSync();
      final other = File('${dir.path}/other.doc')..writeAsBytesSync(sample);
      final changed = File('${dir.path}/form.doc')
        ..writeAsBytesSync([...sample, 0]);
      expect(_isOurWordSample(other), isFalse, reason: 'another name');
      expect(_isOurWordSample(changed), isFalse, reason: 'other contents');
    });

    test('S06-2 AC9: no .doc or .docx file and no copy of TPWD\'s PWD-885 '
        'PDF is in the checkout', () {
      final root = Directory('..');
      expect(File('../CLAUDE.md').existsSync(), isTrue);
      const pwd885PdfHash =
          '426efb0d2d09715a278223ebd47faa3c55ba2287454ee2f7d2bfeffd950d6141';
      final found = <String>[];
      void visit(Directory dir) {
        for (final entity in dir.listSync(followLinks: false)) {
          final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
          if (entity is Directory) {
            // Dot folders (.git, .dart_tool, agents' worktrees) and build
            // output aren't the repository's files.
            if (name.startsWith('.') || name == 'build') continue;
            visit(entity);
          } else if (entity is File) {
            final lower = name.toLowerCase();
            if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
              if (!_isOurWordSample(entity)) found.add(entity.path);
            } else if (lower.endsWith('.pdf')) {
              final hash = sha256.convert(entity.readAsBytesSync()).toString();
              if (hash == pwd885PdfHash || lower.contains('885')) {
                found.add(entity.path);
              }
            }
          }
        }
      }

      visit(root);
      expect(found, isEmpty);
    });
  });

  group('QA S06-2 (round 1)', () {
    /// What [definition] breaks of version 1's keys
    /// (`test/support/forms/pwd_888_keys_v1.txt`): a key gone, or one whose
    /// kind or options changed. Keys it adds break nothing.
    List<String> brokenKeys(FormDefinition definition, List<String> v1) {
      final now = {
        for (final f in definition.allFields)
          f.fullKey: [
            f.kindName,
            if (f.kind == FormFieldKind.choice)
              [for (final o in f.options) o.key].join('/'),
          ].join(' '),
      };
      return [
        for (final line in v1)
          if (now[line.split(' ').first] != line.split(' ').skip(1).join(' '))
            line,
      ];
    }

    final v1 = [
      for (final line in File(
        'test/support/forms/pwd_888_keys_v1.txt',
      ).readAsLinesSync())
        if (line.isNotEmpty && !line.startsWith('#')) line,
    ];

    test("QA S06-2 AC1, AC3 (round 1): version 1's 439 keys, written out "
        'once, are all in the file with the same kind and options, so a '
        'key can only be added, never renamed, dropped or given another '
        'kind (D6)', () {
      expect(v1, hasLength(439));
      expect({for (final l in v1) l.split(' ').first}, hasLength(439));
      expect(brokenKeys(form, v1), isEmpty);
      // Today's file is version 1 exactly, in the same order.
      expect(
        [for (final f in form.allFields) f.fullKey],
        [for (final l in v1) l.split(' ').first],
      );
    });

    test('QA S06-2 AC1 (round 1): the check above catches a renamed key, '
        'a changed kind and a choice with other options, and lets an added '
        'key through', () {
      final json = File('assets/forms/pwd_888.json').readAsStringSync();
      final decoded = jsonDecode(json) as Map<String, Object?>;
      void edit(void Function(Map<String, Object?> field) change, String key) {
        void walk(List<Object?> fields, String prefix) {
          for (final f in fields.cast<Map<String, Object?>>()) {
            final full = '$prefix.${f['key']}';
            if (full == key) change(f);
            walk((f['fields'] as List<Object?>?) ?? const [], full);
          }
        }

        for (final part
            in (decoded['parts']! as List<Object?>)
                .cast<Map<String, Object?>>()) {
          for (final item
              in (part['items']! as List<Object?>)
                  .cast<Map<String, Object?>>()) {
            walk(
              (item['fields'] as List<Object?>?) ?? const [],
              'pwd888.${item['key']}',
            );
          }
        }
      }

      // An added detail key breaks nothing.
      edit(
        (f) =>
            (f['fields'] ??= <Object?>[]) as List<Object?>
              ..add({'key': 'qa_added', 'kind': 'text', 'wordField': 999}),
        'pwd888.part3.association_name',
      );
      expect(brokenKeys(parseFormDefinition(jsonEncode(decoded)), v1), isEmpty);
      edit(
        (f) => f['key'] = 'grubbers',
        'pwd888.habitat.brush_management'
        '.mechanical.grubber',
      );
      edit((f) => f['kind'] = 'longText', 'pwd888.part3.association_name');
      edit(
        (f) => (f['options']! as List<Object?>).removeLast(),
        'pwd888.part3.member',
      );
      expect(brokenKeys(parseFormDefinition(jsonEncode(decoded)), v1), [
        'pwd888.part3.member choice yes/no',
        'pwd888.part3.association_name text',
        'pwd888.habitat.brush_management.mechanical.grubber check',
      ]);
    });

    test('QA S06-2 AC9 (round 1): no file in the checkout, whatever its '
        "name, is one of TPWD's three files (by SHA-256) or a Word file (an "
        'OLE2 compound file, or a zip holding word/document.xml)', () {
      const tpwd = {
        '9c7675501badc52a353ca15bf9110466c88c928f8f25019b7ce389bd0079ac96',
        '22e5151bb6de2d89f122247f76a8973cac977746126d8c95a187b2da9bb9d66b',
        '426efb0d2d09715a278223ebd47faa3c55ba2287454ee2f7d2bfeffd950d6141',
      };
      const ole2 = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
      final found = <String>[];
      var files = 0;
      void visit(Directory dir) {
        for (final entity in dir.listSync(followLinks: false)) {
          final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
          if (entity is Directory) {
            if (name.startsWith('.') || name == 'build') continue;
            visit(entity);
          } else if (entity is File) {
            files++;
            final bytes = entity.readAsBytesSync();
            final isOle2 =
                bytes.length >= 8 &&
                [for (var i = 0; i < 8; i++) bytes[i] == ole2[i]]
                    .every((same) => same);
            final isDocx =
                bytes.length > 4 &&
                bytes[0] == 0x50 &&
                bytes[1] == 0x4B &&
                latin1.decode(bytes).contains('word/document.xml');
            if (((isOle2 || isDocx) && !_isOurWordSample(entity)) ||
                tpwd.contains(sha256.convert(bytes).toString())) {
              found.add(entity.path);
            }
          }
        }
      }

      visit(Directory('..'));
      expect(files, greaterThan(1000), reason: 'the whole checkout');
      expect(found, isEmpty);
    });
  });

  group("S07-14 AC2: version 2, the census items' fill rules", () {
    /// The six census rules (S07-14 AC1).
    const censusRules = {
      'censusSpecies',
      'routeLength',
      'routeVisibility',
      'censusSummary',
      'observedFrom',
      'harvestHas',
    };

    /// Every field with one of [censusRules], as `key rule parameter`.
    List<String> censusFills(Map<String, Object?> decoded) {
      final found = <String>[];
      void walk(List<Object?> fields, String prefix) {
        for (final f in fields.cast<Map<String, Object?>>()) {
          final key = '$prefix.${f['key']}';
          final fill = f['fill'] as Map<String, Object?>?;
          if (fill != null && censusRules.contains(fill['rule'])) {
            found.add(
              [key, fill['rule'], ?fill['from'], ?fill['what']].join(' '),
            );
          }
          walk((f['fields'] as List<Object?>?) ?? const [], key);
        }
      }

      for (final part
          in (decoded['parts']! as List<Object?>)
              .cast<Map<String, Object?>>()) {
        for (final item
            in (part['items']! as List<Object?>).cast<Map<String, Object?>>()) {
          walk(
            (item['fields'] as List<Object?>?) ?? const [],
            'pwd888.${item['key']}',
          );
        }
      }
      return found;
    }

    /// [decoded] as version 1 had it: no `version`, each census rule taken
    /// back out (`censusSummary` back to `workSummary`), and what version 3
    /// changed put back (S10-3, 2026-12-22): a detail rule's field carries
    /// again, "Size:" adds the seasons' acres, and no item has `placeBy`.
    /// What version 4 added comes out too (S13-2, 2026-12-23): the rules over
    /// the map, each on a field that carries. So does version 5's practice
    /// (S17-4, 2026-12-29) and its rule over the boxes (S17-8).
    Map<String, Object?> asVersionOne(Map<String, Object?> decoded) {
      void walk(List<Object?> fields) {
        for (final f in fields.cast<Map<String, Object?>>()) {
          final fill = f['fill'] as Map<String, Object?>?;
          if (fill != null && censusRules.contains(fill['rule'])) {
            if (fill['rule'] == 'censusSummary') {
              f['fill'] = {'rule': 'workSummary'};
            } else {
              f.remove('fill');
            }
          }
          if ({for (final r in _detailRules) r.name}.contains(fill?['rule'])) {
            // `carry` stood where the rule stands.
            final entries = f.entries.toList();
            f.clear();
            for (final MapEntry(:key, :value) in entries) {
              key == 'fill' ? f['carry'] = true : f[key] = value;
            }
          } else if (fill?['rule'] == 'placesAmount' &&
              fill?['unit'] == 'acres') {
            f['fill'] = {'rule': 'loggedAmount', 'unit': 'acres'};
            f.remove('carry');
          } else if (f['carry'] == true &&
              const {
                'featureAny',
                'featureCount',
                'placesAmount',
                'boxTargetSpecies',
              }.contains(fill?['rule'])) {
            f.remove('fill');
          }
          walk((f['fields'] as List<Object?>?) ?? const []);
        }
      }

      for (final part
          in (decoded['parts']! as List<Object?>)
              .cast<Map<String, Object?>>()) {
        for (final item
            in (part['items']! as List<Object?>).cast<Map<String, Object?>>()) {
          item.remove('placeBy');
          (item['catalogKeys'] as List<Object?>?)?.remove('nest_box_checks');
          walk((item['fields'] as List<Object?>?) ?? const []);
        }
      }
      return decoded..remove('version');
    }

    final text = File('assets/forms/pwd_888.json').readAsStringSync();

    test('S07-14 AC2: format 1; the census blanks and boxes of '
        "design 6.7's table name the new rules; the items' dates keep "
        '`workDate` and `workDates`', () {
      final decoded = jsonDecode(text) as Map<String, Object?>;
      expect(decoded['format'], 1);
      expect(decoded['version'], 5);
      expect(censusFills(decoded), [
        'pwd888.census.spotlight.species censusSpecies',
        'pwd888.census.spotlight.route_length routeLength',
        'pwd888.census.spotlight.visibility routeVisibility',
        'pwd888.census.spotlight.additional censusSummary',
        'pwd888.census.incidental.species censusSpecies',
        'pwd888.census.incidental.feeders observedFrom feeder',
        'pwd888.census.incidental.food_plots observedFrom foodPlot',
        'pwd888.census.incidental.blinds observedFrom blind',
        'pwd888.census.incidental.vehicle observedFrom vehicle',
        'pwd888.census.incidental.other observedFrom other',
        'pwd888.census.incidental.additional censusSummary',
        'pwd888.census.aerial.species censusSpecies',
        'pwd888.census.harvest_data.deer harvestHas deer',
        'pwd888.census.harvest_data.game_birds harvestHas gameBirds',
        'pwd888.census.harvest_data.age harvestHas age',
        'pwd888.census.harvest_data.weight harvestHas weight',
        'pwd888.census.harvest_data.sex harvestHas sex',
        'pwd888.census.harvest_data.antler_data harvestHas antlerData',
        'pwd888.census.harvest_data.harvest_date harvestHas harvestDate',
        'pwd888.census.harvest_data.additional censusSummary',
        'pwd888.census.protected_species.species censusSpecies',
        'pwd888.census.nongame.species censusSpecies',
        'pwd888.census.miscellaneous.species censusSpecies',
      ]);
      String rule(String key) =>
          form.allFields.singleWhere((f) => f.fullKey == key).fill!.name;
      for (final date in ['date_a', 'date_b', 'date_c']) {
        expect(rule('pwd888.census.spotlight.$date'), 'workDate');
      }
      expect(rule('pwd888.census.incidental.dates'), 'workDates');
      // Every census rule is one this build knows, its parameter read.
      for (final field in form.allFields) {
        if (censusRules.contains(field.fill?.name)) {
          expect(field.fill!.known, isNotNull, reason: field.fullKey);
        }
      }
    });

    test('S07-14 AC2, S10-3: nothing else changed: with the census rules '
        'and version 3\'s and 4\'s rules taken back out, the file is version 1 to the byte (its decoded text '
        'hashed as it was at v0.6.0), `layout` included', () {
      final canonical = jsonEncode(
        asVersionOne(jsonDecode(text) as Map<String, Object?>),
      );
      expect(sha256.convert(utf8.encode(canonical)).toString(), _versionOne);
    });
  });
}

/// The SHA-256 of version 1 (`sprint-07` at `2eac358`) decoded and encoded
/// again without its `version` (S07-14 AC2).
const _versionOne =
    'ae34bce5823e5aaa20692c6c83e4c002a4d3c83ecfbb9e2836cfee00ac24c129';

/// The rules over what entries say (S10-3), whose fields a job fills.
const _detailRules = {
  FillRuleName.detailChecked,
  FillRuleName.detailText,
  FillRuleName.detailChoice,
  FillRuleName.detailSum,
  FillRuleName.detailEach,
  FillRuleName.amountWhere,
};

/// The census fill rules (S07-14), whose fields are carried.
const _censusRules = {
  FillRuleName.censusSpecies,
  FillRuleName.routeLength,
  FillRuleName.routeVisibility,
  FillRuleName.censusSummary,
  FillRuleName.observedFrom,
  FillRuleName.harvestHas,
};
