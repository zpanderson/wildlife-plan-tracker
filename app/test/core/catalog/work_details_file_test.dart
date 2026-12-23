// S10-2: the parser of the questions file (docs/design/log-details.md 6.2).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_file.dart';

/// A small file with one question of each shape the parser reads.
Map<String, Object?> _json() => {
  'format': 1,
  'version': 3,
  'updated': '2026-12-22',
  'form': 'pwd888',
  'sets': [
    {
      'key': 'brush',
      'catalogKeys': ['brush_management'],
      'about': 'your brush',
      'questions': [
        {
          'key': 'method',
          'kind': 'choices',
          'ask': 'more',
          'label': 'How?',
          'options': [
            {'key': 'dozer', 'label': 'Dozer'},
            {'key': 'chemical', 'label': 'Herbicide'},
          ],
        },
        {
          'key': 'herbicide',
          'kind': 'text',
          'label': 'Herbicide',
          'hint': 'Remedy',
          'showWhen': {
            'question': 'method',
            'options': ['chemical'],
          },
        },
      ],
      'yearFirst': [
        {
          'label': 'Which system?',
          'fields': ['habitat.brush.a', 'habitat.brush.b'],
        },
        {
          'fields': ['habitat.brush.c'],
        },
      ],
    },
    {
      'key': 'snags',
      'catalogKeys': ['snags', 'other_snags'],
      'questions': [
        {
          'key': 'species',
          'kind': 'text',
          'ask': 'first',
          'label': 'Tree species',
        },
      ],
    },
  ],
};

Map<String, Object?> _set(Map<String, Object?> json, int index) =>
    (json['sets']! as List<Object?>)[index]! as Map<String, Object?>;

Map<String, Object?> _question(Map<String, Object?> json, int set, int index) =>
    (_set(json, set)['questions']! as List<Object?>)[index]!
        as Map<String, Object?>;

WorkDetails _parse([void Function(Map<String, Object?> json)? edit]) {
  final json = jsonDecode(jsonEncode(_json())) as Map<String, Object?>;
  edit?.call(json);
  return parseWorkDetails(jsonEncode(json));
}

void main() {
  test('S10-2: the parser reads sets, questions, options, conditions and '
      "the form's lines", () {
    final details = _parse();
    expect(details.format, 1);
    expect(details.version, 3);
    expect(details.updated, DateTime.utc(2026, 12, 22));
    final brush = details.setFor('brush_management')!;
    expect(brush.about, 'your brush');
    final [method, herbicide] = brush.questions;
    expect(method.detailKey, 'brush.method');
    expect(method.kind, DetailKind.choices);
    expect(method.ask, DetailAsk.more);
    expect(method.showWhen, isNull);
    expect(
      [for (final o in method.options) (o.key, o.label)],
      [('dozer', 'Dozer'), ('chemical', 'Herbicide')],
    );
    expect(herbicide.hint, 'Remedy');
    expect(herbicide.showWhen!.question, 'method');
    expect(herbicide.showWhen!.options, {'chemical'});
    // A revealed question shows where the one that reveals it does.
    expect(herbicide.ask, DetailAsk.more);
    expect(
      [for (final lines in brush.yearFirst) (lines.label, lines.fields)]
          .toString(),
      [
        ('Which system?', ['pwd888.habitat.brush.a', 'pwd888.habitat.brush.b']),
        (null, ['pwd888.habitat.brush.c']),
      ].toString(),
    );
  });

  test('S10-2: a set is found by any of its catalog keys and a question by '
      'its detail key; anything else, or no key, finds none', () {
    final details = _parse();
    expect(details.setFor('snags')!.key, 'snags');
    expect(details.setFor('other_snags'), same(details.setFor('snags')));
    expect(details.setFor('spotlight_counts'), isNull);
    expect(details.setFor(null), isNull);
    expect(details.questionFor('snags.species')!.label, 'Tree species');
    expect(details.questionFor('snags.age'), isNull);
    expect(details.questionFor('species'), isNull);
  });

  test("S11-4: a question's help is read; anything but clean text is left "
      'out and the file still loads', () {
    String? read(Object? value) =>
        _parse((json) => _question(json, 0, 1)['help'] = value)
            .questionFor('brush.herbicide')!
            .help;
    expect(_parse().questionFor('brush.herbicide')!.help, isNull);
    expect(read("The product's name."), "The product's name.");
    for (final bad in <Object?>[
      null,
      '',
      ' padded',
      3,
      ['x'],
    ]) {
      expect(read(bad), isNull, reason: '$bad');
    }
  });

  test('S10-2 (D16): an unknown property is ignored, an unknown "ask" reads '
      'as folded, and a question of an unknown kind is kept without one', () {
    final details = _parse((json) {
      json['note'] = 1;
      _set(json, 1)['color'] = 'green';
      _question(json, 1, 0)
        ..['ask'] = 'later'
        ..['limit'] = 5;
      _question(json, 0, 0)
        ..['kind'] = 'slider'
        ..remove('options');
    });
    expect(details.questionFor('snags.species')!.ask, DetailAsk.more);
    expect(details.questionFor('brush.method')!.kind, isNull);
    // What it reveals can't be checked, and is kept too.
    expect(details.questionFor('brush.herbicide')!.kind, DetailKind.text);
  });

  group('S10-2: a file that fails a check is refused, naming why', () {
    void refuses(
      String name,
      String message,
      void Function(Map<String, Object?> json) edit,
    ) => test('S10-2: $name', () {
      expect(
        () => _parse(edit),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            allOf(startsWith('work_details.json'), contains(message)),
          ),
        ),
      );
    });

    refuses('another format', '"format" is 2', (json) => json['format'] = 2);
    refuses('no real date', '"updated"', (j) => j['updated'] = '2026-02-30');
    refuses('no form', '"form"', (json) => json.remove('form'));
    refuses('no sets', '"sets"', (json) => json.remove('sets'));
    refuses(
      'a malformed set key',
      '"Brush"',
      (json) => _set(json, 0)['key'] = 'Brush',
    );
    refuses(
      'S12-2 (D90): the reserved set name entry',
      'the set name entry is reserved',
      (json) => _set(json, 1)['key'] = 'entry',
    );
    refuses(
      'a repeated set',
      'the set brush is repeated',
      (json) => _set(json, 1)['key'] = 'brush',
    );
    refuses(
      'a practice in two sets',
      'brush_management is named twice',
      (json) => _set(json, 1)['catalogKeys'] = ['brush_management'],
    );
    refuses(
      'a set with no practice',
      '"catalogKeys" of the set snags is empty',
      (json) => _set(json, 1)['catalogKeys'] = <String>[],
    );
    refuses(
      'a malformed question key',
      '"brush.how"',
      (json) => _question(json, 0, 0)['key'] = 'brush.how',
    );
    refuses(
      'a repeated question',
      'brush.method is repeated',
      (json) => _question(json, 0, 1)['key'] = 'method',
    );
    refuses(
      'a question with no label',
      'snags.species has no "label"',
      (json) => _question(json, 1, 0).remove('label'),
    );
    refuses(
      'a question that says neither where nor when it shows',
      'snags.species has no "ask"',
      (json) => _question(json, 1, 0).remove('ask'),
    );
    refuses(
      'a choice with no options',
      'brush.method has no options',
      (json) => _question(json, 0, 0)['options'] = <Object?>[],
    );
    refuses(
      'a repeated option',
      'repeats the option dozer',
      (json) => _question(json, 0, 0)['options'] = [
        {'key': 'dozer', 'label': 'Dozer'},
        {'key': 'dozer', 'label': 'Bulldozer'},
      ],
    );
    refuses(
      'a condition on a question that comes later or not at all',
      'no earlier question',
      (json) => _question(json, 0, 1)['showWhen'] = {
        'question': 'herbicide',
        'options': ['chemical'],
      },
    );
    refuses(
      'a condition on an option the question lacks',
      'brush.method lacks: goats',
      (json) => _question(json, 0, 1)['showWhen'] = {
        'question': 'method',
        'options': ['chemical', 'goats'],
      },
    );
    refuses(
      'a malformed field of the form',
      'malformed field Habitat..a',
      (json) => _set(json, 0)['yearFirst'] = [
        {
          'fields': ['Habitat..a'],
        },
      ],
    );
    refuses(
      'yearFirst with no words for the row',
      'no "about"',
      (json) => _set(json, 0).remove('about'),
    );

    test('S10-2: text that is no JSON object', () {
      expect(() => parseWorkDetails('{'), throwsFormatException);
      expect(() => parseWorkDetails('[]'), throwsFormatException);
    });
  });
}
