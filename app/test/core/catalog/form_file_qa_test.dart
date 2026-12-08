// QA's tests of the form file's parser (core/catalog/form_file.dart), on
// small files written here (T1: this unit's one QA file).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';

/// A small form file with [parts] (each a part's key and its items' keys);
/// every item has one box, `checked`.
String formWith(List<(String, List<String>)> parts) => jsonEncode({
  'format': 1,
  'version': 1,
  'form': 'fixture',
  'number': 'FIX 1',
  'revision': '01/26',
  'source': {
    'name': 'Fixture publisher: Fixture form',
    'publisher': 'Fixture publisher',
    'title': 'Fixture form',
    'code': 'FIX-1',
    'url': 'https://forms.example/fixture.doc',
    'sha256': 'a' * 64,
    'retrieved': '2026-11-20',
    'credit': 'Information courtesy Fixture',
    'terms': 'Fixture terms',
  },
  'parts': [
    for (final (key, items) in parts)
      {
        'key': key,
        'title': 'Part $key',
        'items': [
          for (final item in items)
            {
              'key': item,
              'title': 'Item $item',
              'fields': [
                {'key': 'checked', 'kind': 'check', 'wordField': 1},
              ],
            },
        ],
      },
  ],
});

void main() {
  group('QA S06-4 AC7 (round 2): repeated part keys', () {
    test('QA S06-4 AC7 (round 2): the fixture itself, with two parts of '
        'their own keys, is read', () {
      final form = parseFormDefinition(
        formWith([
          ('part1', ['part1.owner']),
          ('part2', ['part2.habitat']),
        ]),
      );
      expect([for (final p in form.parts) p.key], ['part1', 'part2']);
    });

    test(
      'QA S06-4 AC7 (round 2, D06-1): a form file with a part key used '
      'twice is refused, as a repeated field key is, even when the two '
      "parts' items differ",
      () {
        expect(
          () => parseFormDefinition(
            formWith([
              ('part4.habitat', ['habitat.brush']),
              ('part4.habitat', ['habitat.burning']),
            ]),
          ),
          throwsFormatException,
        );
      },
      skip:
          'D06-1: the parser checks field keys for repeats, not part keys '
          '(S06-4 AC7)',
    );
  });
}
