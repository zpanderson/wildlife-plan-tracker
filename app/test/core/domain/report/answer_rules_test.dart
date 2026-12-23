// S06-4: the answers' rules (core/domain/report/answer_rules.dart): which
// keys take an answer, the values each holds, what "Start from last year"
// copies, and the one validation the editor and the repository call (D11).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

final bundled = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

/// A small form: a choice with options other than yes and no, a field of
/// a kind this build doesn't know, and a catalog practice two items list.
FormDefinition smallForm() => FormDefinition(
  format: 1,
  version: 1,
  form: 'fixture',
  number: 'FIX 1',
  revision: '01/26',
  source: FormSource(
    name: 'Fixture',
    publisher: 'Fixture',
    title: 'Fixture form',
    code: 'FIX-1',
    url: 'https://forms.example/fixture.doc',
    sha256: 'a' * 64,
    retrieved: DateTime.utc(2026, 11, 20),
    credit: 'Information courtesy Fixture',
    terms: 'Fixture terms',
  ),
  logo: null,
  catalogNotOnForm: const [],
  parts: const [
    FormPart(
      key: 'part4.habitat',
      title: 'HABITAT',
      items: [
        FormItem(
          key: 'habitat.brush',
          title: 'Brush.',
          catalogKeys: ['brush', 'shared'],
          fields: [
            FormFieldDef(
              key: 'density',
              fullKey: 'fixture.habitat.brush.density',
              kind: FormFieldKind.choice,
              kindName: 'choice',
              carry: true,
              options: [
                FormOption(key: 'low', label: 'Low', wordField: 1),
                FormOption(key: 'high', label: 'High', wordField: 2),
              ],
            ),
            FormFieldDef(
              key: 'drawing',
              fullKey: 'fixture.habitat.brush.drawing',
              kind: FormFieldKind.unknown,
              kindName: 'drawing',
              carry: true,
            ),
          ],
        ),
        FormItem(key: 'habitat.burn', title: 'Burn.', catalogKeys: ['shared']),
      ],
    ),
  ],
);

final today = DateTime.utc(2026, 3, 14);

AnswerProblem? problemOf(
  String key,
  String? value, {
  FormDefinition? form,
  int year = 2026,
}) => answerProblem(
  form ?? bundled,
  key: key,
  value: value,
  year: year,
  today: today,
);

void main() {
  group('S06-4 AC2: the answer validations', () {
    const text = 'pwd888.part3.association_name';
    const longText = 'pwd888.habitat.brush_management.additional';
    const check = 'pwd888.habitat.brush_management.mechanical';
    const choice = 'pwd888.part3.member';

    test('S06-4 AC2: the bundled form\'s keys are text, longText, check and '
        'choice with their limits and values', () {
      expect(answerSpec(bundled, text)!.kind, FormFieldKind.text);
      expect(answerSpec(bundled, text)!.maxLength, 200);
      expect(answerSpec(bundled, longText)!.kind, FormFieldKind.longText);
      expect(answerSpec(bundled, longText)!.maxLength, 2000);
      expect(answerSpec(bundled, check)!.values, ['yes', 'no']);
      expect(answerSpec(bundled, choice)!.values, ['yes', 'no', '']);
      expect(answerSpec(bundled, choice)!.maxLength, isNull);
    });

    test('S06-4 AC2: a text answer over 200 characters is refused; 200 is '
        'taken', () {
      expect(problemOf(text, 'a' * 200), isNull);
      expect(problemOf(text, 'a' * 201), AnswerProblem.tooLong);
    });

    test('S06-4 AC2: a longText answer over 2,000 characters is refused; '
        '2,000 is taken', () {
      expect(problemOf(longText, 'a' * 2000), isNull);
      expect(problemOf(longText, 'a' * 2001), AnswerProblem.tooLong);
    });

    test('S06-4 AC2: length counts user-perceived characters: an emoji '
        'counts one', () {
      // 🦌 is two UTF-16 units; 👩‍🌾 is three code points and five units.
      expect(problemOf(text, '🦌' * 200), isNull);
      expect(problemOf(text, '🦌' * 201), AnswerProblem.tooLong);
      expect(problemOf(longText, '👩‍🌾' * 2000), isNull);
      expect(problemOf(longText, '👩‍🌾' * 2001), AnswerProblem.tooLong);
      expect(problemOf(text, 'É' * 200), isNull);
    });

    test('S06-4 AC2: spaces around a text answer are not counted, as it is '
        'stored trimmed', () {
      expect(problemOf(text, '  ${'a' * 200}\n '), isNull);
      final spec = answerSpec(bundled, text)!;
      expect(cleanAnswer(spec, '  Hill Country WMA \n'), 'Hill Country WMA');
      expect(cleanAnswer(spec, '   '), '');
      expect(cleanAnswer(spec, null), isNull);
    });

    test('S06-4 AC2: an empty text or longText (blank on purpose) is '
        'accepted', () {
      expect(problemOf(text, ''), isNull);
      expect(problemOf(longText, ''), isNull);
    });

    test('S06-4 AC2: a check value other than yes or no is refused', () {
      expect(problemOf(check, 'yes'), isNull);
      expect(problemOf(check, 'no'), isNull);
      for (final value in ['', 'Yes', ' yes', 'true', '1', 'x', 'perhaps']) {
        expect(problemOf(check, value), AnswerProblem.notAValue, reason: value);
      }
      final spec = answerSpec(bundled, check)!;
      expect(cleanAnswer(spec, ' yes'), ' yes', reason: 'never trimmed');
    });

    test('S06-4 AC2: a choice value that isn\'t one of its options is '
        'refused; the option\'s key is taken (Q228 (a))', () {
      expect(problemOf(choice, 'yes'), isNull);
      expect(problemOf(choice, 'no'), isNull);
      expect(problemOf(choice, 'Yes'), AnswerProblem.notAValue);
      expect(problemOf(choice, 'maybe'), AnswerProblem.notAValue);
      final form = smallForm();
      const key = 'fixture.habitat.brush.density';
      expect(problemOf(key, 'low', form: form), isNull);
      expect(problemOf(key, 'high', form: form), isNull);
      expect(problemOf(key, 'yes', form: form), AnswerProblem.notAValue);
      expect(problemOf(key, 'Low', form: form), AnswerProblem.notAValue);
    });

    test('S06-4 AC2, Q228 (a): a choice may be empty, "neither box, on '
        'purpose"; a check box may not', () {
      expect(choiceNeither, '');
      expect(problemOf(choice, ''), isNull);
      expect(answerSpec(bundled, choice)!.values, ['yes', 'no', '']);
      const key = 'fixture.habitat.brush.density';
      expect(problemOf(key, '', form: smallForm()), isNull);
      for (final value in [' ', '\n', ' yes']) {
        expect(
          problemOf(choice, value),
          AnswerProblem.notAValue,
          reason: value,
        );
      }
      expect(problemOf(check, ''), AnswerProblem.notAValue);
      final spec = answerSpec(bundled, choice)!;
      expect(cleanAnswer(spec, ''), '');
      expect(cleanAnswer(spec, ' '), ' ', reason: 'never trimmed');
    });

    test('S06-4 AC2: a key that isn\'t well formed is refused', () {
      for (final key in [
        '',
        ' ',
        'pwd888..part3',
        'pwd888.Part3.member',
        'pwd888.part3.member ',
        '.pwd888.part3',
        'pwd888.part3.',
        'pwd888/part3',
        'pwd888.part3.member\n',
      ]) {
        expect(
          problemOf(key, 'yes'),
          AnswerProblem.malformedKey,
          reason: '"$key"',
        );
        expect(answerSpec(bundled, key), isNull, reason: '"$key"');
      }
    });

    test('S06-4 AC2: a well-formed key this build doesn\'t know, or a field '
        'of a kind it doesn\'t know, is refused, so such a row is never '
        'rewritten (D16)', () {
      expect(
        problemOf('pwd888.part3.nothing', 'yes'),
        AnswerProblem.unknownKey,
      );
      expect(problemOf('pwd999.part3.member', 'yes'), AnswerProblem.unknownKey);
      expect(problemOf('pwd888.part3.nothing', null), AnswerProblem.unknownKey);
      expect(
        problemOf('fixture.habitat.brush.drawing', 'x', form: smallForm()),
        AnswerProblem.unknownKey,
      );
    });

    test('S06-4 AC2: a year after today\'s is refused; this year and earlier '
        'years are taken', () {
      expect(problemOf(text, 'x', year: 2027), AnswerProblem.futureYear);
      expect(problemOf(text, null, year: 2027), AnswerProblem.futureYear);
      expect(problemOf(text, 'x', year: 2026), isNull);
      expect(problemOf(text, 'x', year: 1990), isNull);
    });

    test('S06-4 AC2: "Use the app\'s value" (null) is taken for every key '
        'this build knows', () {
      for (final key in [text, longText, check, choice]) {
        expect(problemOf(key, null), isNull, reason: key);
      }
      expect(problemOf(packageDocumentKey('d0c'), null), isNull);
    });

    test('S06-4 AC2: package.document.<id> takes yes or no, and carries '
        '(O68: there is no package.include_form)', () {
      const id = '3f2b9c1e-7a4d-4e8f-9b0a-1c2d3e4f5a6b';
      final key = packageDocumentKey(id);
      expect(key, 'package.document.$id');
      expect(packageDocumentIdOf(key), id);
      expect(problemOf(key, 'yes'), isNull);
      expect(problemOf(key, 'no'), isNull);
      expect(problemOf(key, 'Yes'), AnswerProblem.notAValue);
      expect(problemOf(key, ''), AnswerProblem.notAValue);
      expect(answerSpec(bundled, key)!.carry, isTrue);
      expect(problemOf('package.document', 'yes'), AnswerProblem.unknownKey);
      expect(
        problemOf('package.document.a.b', 'yes'),
        AnswerProblem.unknownKey,
      );
      expect(problemOf('package.include_form', 'no'), AnswerProblem.unknownKey);
      expect(packageDocumentIdOf('package.include_form'), isNull);
    });

    test('S06-4 AC2, Q228 (b): pwd888.item_for.<catalogKey>.<itemKey> '
        'takes yes or no, as a check box, and carries', () {
      final key = itemForKey(
        bundled,
        'riparian_wetland_management',
        'habitat.riparian_management',
      );
      expect(
        key,
        'pwd888.item_for.riparian_wetland_management.'
        'habitat.riparian_management',
      );
      expect(itemForPartsOf(bundled, key), (
        catalogKey: 'riparian_wetland_management',
        itemKey: 'habitat.riparian_management',
      ));
      final spec = answerSpec(bundled, key)!;
      expect(spec.kind, FormFieldKind.check);
      expect(spec.values, ['yes', 'no']);
      expect(spec.carry, isTrue);
      expect(problemOf(key, 'yes'), isNull);
      expect(problemOf(key, 'no'), isNull);
      expect(problemOf(key, null), isNull);
      for (final value in ['', 'Yes', 'habitat.riparian_management', ' no']) {
        expect(problemOf(key, value), AnswerProblem.notAValue, reason: value);
      }
      // Every candidate of every practice the form lists in several items.
      for (final (catalogKey, items) in [
        (
          'riparian_wetland_management',
          ['habitat.riparian_management', 'habitat.wetland_enhancement'],
        ),
        (
          'forage_grazing_burning_reseeding',
          [
            'food.grazing_management',
            'food.prescribed_burning',
            'food.range_enhancement',
          ],
        ),
        (
          'nongame_species_surveys',
          ['census.protected_species', 'census.nongame'],
        ),
      ]) {
        expect([
          for (final i in candidateItems(bundled, catalogKey)) i.key,
        ], items);
        for (final item in items) {
          expect(
            problemOf(itemForKey(bundled, catalogKey, item), 'yes'),
            isNull,
            reason: '$catalogKey $item',
          );
        }
      }
      expect(candidateItems(bundled, 'predator_management'), hasLength(7));
    });

    test('S06-4 AC2, Q228 (b): an item_for answer is refused when the form has '
        'no such item, or that item\'s catalogKeys lacks the catalog key', () {
      for (final key in [
        // No such item.
        'pwd888.item_for.riparian_wetland_management.habitat.no_such_item',
        // The item doesn't list the catalog key.
        'pwd888.item_for.riparian_wetland_management.habitat.brush_management',
        'pwd888.item_for.no_such_practice.habitat.riparian_management',
        // Not the shape: no item, or no catalog key.
        'pwd888.item_for.riparian_wetland_management',
        'pwd888.item_for',
        // Another form's segment.
        'pwd999.item_for.riparian_wetland_management.'
            'habitat.riparian_management',
      ]) {
        expect(problemOf(key, 'yes'), AnswerProblem.unknownKey, reason: key);
        expect(answerSpec(bundled, key), isNull, reason: key);
      }
      expect(itemForPartsOf(bundled, 'pwd888.item_for.x'), isNull);
      expect(itemForPartsOf(bundled, 'pwd888.part3.member'), isNull);
      // An item that is the practice's only one is a pair the form has.
      expect(
        problemOf(
          itemForKey(bundled, 'brush_management', 'habitat.brush_management'),
          'yes',
        ),
        isNull,
      );
      final form = smallForm();
      expect(
        problemOf('fixture.item_for.shared.habitat.burn', 'yes', form: form),
        isNull,
      );
      expect(
        problemOf('fixture.item_for.brush.habitat.burn', 'yes', form: form),
        AnswerProblem.unknownKey,
      );
    });
  });

  group('S06-4 AC5: what carries', () {
    test('S06-4 AC5: nothing of Part I, Part II, an item\'s own box, amounts '
        'or dates carries on the bundled form', () {
      for (final field in bundled.allFields) {
        final spec = answerSpec(bundled, field.fullKey);
        if (spec == null) continue;
        final key = field.fullKey;
        final rule = field.fill?.known?.name;
        // A field the app fills from the year's facts (its own box, an
        // amount, dates, Part I and II) never carries; "Additional
        // Information" (`workSummary`) does. S07-14 (2026-12-17): so do the
        // census items' blanks and boxes, whose copied answer the review
        // compares with this year's records (design 6.7; S07-14 AC5).
        const census = {
          'censusSpecies',
          'routeLength',
          'routeVisibility',
          'censusSummary',
          'observedFrom',
          'harvestHas',
        };
        final isFact =
            key.startsWith('pwd888.part1.') ||
            key.startsWith('pwd888.part2.') ||
            field.key == 'checked' ||
            (rule != null &&
                rule != 'workSummary' &&
                // S10-3 (2026-12-22, O89): the food plots' "Size:" is of
                // what stands, so an answer to it carries.
                rule != 'placesAmount' &&
                // S13-2 (2026-12-23): nest boxes, bat houses and raptor
                // poles stand too, and carried before the map gave them.
                !key.startsWith('pwd888.shelter.nest_boxes.') &&
                !census.contains(rule));
        if (isFact) expect(spec.carry, isFalse, reason: key);
      }
      expect(answerSpec(bundled, 'pwd888.part3.member')!.carry, isTrue);
      expect(
        answerSpec(
          bundled,
          'pwd888.habitat.brush_management.additional',
        )!.carry,
        isTrue,
      );
      expect(
        answerSpec(bundled, 'pwd888.census.spotlight.route_length')!.carry,
        isTrue,
      );
    });

    test('S06-4 AC5: a stored value reads as an answer only when it isn\'t '
        'null, its key is known and it is one the key can hold', () {
      expect(readsAsAnswer(bundled, 'pwd888.part3.member', 'yes'), isTrue);
      expect(
        readsAsAnswer(bundled, 'pwd888.part3.association_name', ''),
        isTrue,
      );
      expect(readsAsAnswer(bundled, 'pwd888.part3.member', null), isFalse);
      expect(readsAsAnswer(bundled, 'pwd888.part3.member', 'perhaps'), isFalse);
      expect(readsAsAnswer(bundled, 'pwd999.part3.member', 'yes'), isFalse);
      expect(
        readsAsAnswer(bundled, 'pwd888.part3.association_name', 'a' * 201),
        isFalse,
      );
    });
  });

  group('QA S06-4 (round 2)', () {
    final catalogKeys = [
      for (final practice
          in ((jsonDecode(
                    File('assets/catalog/practices.json').readAsStringSync(),
                  ) as Map<String, Object?>)['practices']!
                  as List<Object?>)
              .cast<Map<String, Object?>>())
        practice['key']! as String,
    ];

    test('QA S06-4 AC2 (round 2): on the bundled form, every item and each '
        'catalog key it lists make an item_for key that reads back to the '
        'pair and takes yes or no; every other catalog practice with that '
        'item is refused', () {
      var pairs = 0;
      var refused = 0;
      for (final item in bundled.allItems) {
        for (final catalogKey in item.catalogKeys) {
          pairs++;
          final key = itemForKey(bundled, catalogKey, item.key);
          expect(isWellFormedFormKey(key), isTrue, reason: key);
          expect(itemForPartsOf(bundled, key), (
            catalogKey: catalogKey,
            itemKey: item.key,
          ));
          expect(problemOf(key, 'yes'), isNull, reason: key);
          expect(problemOf(key, 'no'), isNull, reason: key);
          expect(problemOf(key, ''), AnswerProblem.notAValue, reason: key);
          expect(answerSpec(bundled, key)!.carry, isTrue, reason: key);
          expect(readsAsAnswer(bundled, key, 'no'), isTrue, reason: key);
        }
        for (final catalogKey in catalogKeys) {
          if (item.catalogKeys.contains(catalogKey)) continue;
          refused++;
          final key = itemForKey(bundled, catalogKey, item.key);
          expect(problemOf(key, 'yes'), AnswerProblem.unknownKey, reason: key);
          expect(readsAsAnswer(bundled, key, 'yes'), isFalse, reason: key);
        }
      }
      expect(pairs, greaterThan(50));
      expect(refused, greaterThan(1000));
    });

    test('QA S06-4 AC2, AC5 (round 2): pwd888.certification.date is a '
        "200-character text with no rule that doesn't carry, and nothing of "
        'Part V carries', () {
      const date = 'pwd888.certification.date';
      final spec = answerSpec(bundled, date)!;
      expect(spec.kind, FormFieldKind.text);
      expect(spec.maxLength, 200);
      expect(spec.carry, isFalse);
      expect(spec.field!.fill, isNull);
      expect(problemOf(date, 'a' * 200), isNull);
      expect(problemOf(date, 'a' * 201), AnswerProblem.tooLong);
      for (final field in bundled.allFields) {
        if (field.fullKey.startsWith('pwd888.part5.') ||
            field.fullKey.startsWith('pwd888.certification.')) {
          expect(field.carry, isFalse, reason: field.fullKey);
        }
      }
    });

    test('QA S06-4 AC2 (round 2): a package document key whose id has '
        'capitals or spaces is not well formed, and is refused', () {
      for (final id in [
        '3F2B9C1E-7A4D-4E8F-9B0A-1C2D3E4F5A6B',
        ' 3f2b9c1e-7a4d-4e8f-9b0a-1c2d3e4f5a6b',
        '3f2b9c1e 7a4d',
      ]) {
        expect(
          problemOf(packageDocumentKey(id), 'yes'),
          AnswerProblem.malformedKey,
          reason: id,
        );
      }
    });
  });
}
