// S02-3 AC5 and AC10: the optional `tpwdRef` and `references` fields.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';

/// A valid one-practice catalog whose practice [edit] may change.
String onePractice(void Function(Map<String, Object?> p) edit) {
  final p = <String, Object?>{
    'key': 'prescribed_burning',
    'activity': 'habitatControl',
    'name': 'Prescribed burning',
    'defaultUnit': 'acres',
    'defaultWindow': {'startMonth': 12, 'endMonth': 3},
    'defaultFrequency': {'kind': 'once'},
  };
  edit(p);
  return jsonEncode({
    'format': 1,
    'version': 2,
    'updated': '2026-11-29',
    'source': 'Test',
    'practices': [p],
  });
}

Map<String, Object?> link(String title, String url) => {
  'title': title,
  'url': url,
};

const guide =
    'https://tpwd.texas.gov/publications/pwdpubs/media/guide.pdf#page=14';
const page = 'https://tpwd.texas.gov/landwater/land/habitats/fire/';

/// The message format of S01-3: the practice's key and index, and the field.
Matcher catalogErrorFor(String field, [String? detail]) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf([
      startsWith('Catalog practice "prescribed_burning" (index 0): '),
      contains('invalid "$field"'),
      if (detail != null) contains(detail),
    ]),
  ),
);

CatalogPractice parsed(void Function(Map<String, Object?> p) edit) =>
    parseCatalog(onePractice(edit)).practices.single;

void main() {
  group('S02-3 AC5: tpwdRef', () {
    test('S02-3 AC5: absent gives null; a trimmed string is kept', () {
      expect(parsed((_) {}).tpwdRef, isNull);
      expect(
        parsed((p) => p['tpwdRef'] = 'Edwards Plateau guidelines, p. 14')
            .tpwdRef,
        'Edwards Plateau guidelines, p. 14',
      );
    });

    test('S02-3 AC5: an empty, padded or non-string value throws in S01-3\'s format', () {
      for (final bad in <Object?>[
        '',
        '   ',
        ' Edwards Plateau guidelines',
        'Edwards Plateau guidelines ',
        14,
        true,
        <Object?>['p. 14'],
        <String, Object?>{},
        null,
      ]) {
        expect(
          () => parseCatalog(onePractice((p) => p['tpwdRef'] = bad)),
          catalogErrorFor('tpwdRef'),
          reason: '$bad',
        );
      }
    });
  });

  group('S02-3 AC10: references', () {
    test('S02-3 AC10: absent gives no links; links are kept in order', () {
      expect(parsed((_) {}).references, isEmpty);
      final practice = parsed(
        (p) => p['references'] = [
          link('Prescribed Burning', page),
          link('Edwards Plateau guidelines', guide),
        ],
      );
      expect(practice.references, const [
        CatalogReference(title: 'Prescribed Burning', url: page),
        CatalogReference(title: 'Edwards Plateau guidelines', url: guide),
      ]);
      expect(practice.references.last.uri.fragment, 'page=14');
      expect(
        () => practice.references.add(practice.references.first),
        throwsUnsupportedError,
      );
    });

    test('S02-3 AC10: a title of exactly 100 characters is allowed', () {
      final title = 'T' * 100;
      expect(
        parsed((p) => p['references'] = [link(title, page)])
            .references
            .single
            .title,
        title,
      );
    });

    test(
      'S02-3 AC10: references that aren\'t a non-empty list of objects throw',
      () {
        for (final bad in <Object?>[
          null,
          <Object?>[],
          'https://tpwd.texas.gov/',
          <String, Object?>{'title': 'x', 'url': page},
          <Object?>[page],
          <Object?>[null],
        ]) {
          expect(
            () => parseCatalog(onePractice((p) => p['references'] = bad)),
            catalogErrorFor('references'),
            reason: '$bad',
          );
        }
      },
    );

    test('S02-3 AC10: a missing, empty, padded or over-long title throws', () {
      for (final bad in <Object?>[
        null,
        '',
        '  ',
        ' Prescribed Burning',
        'Prescribed Burning ',
        'T' * 101,
        7,
      ]) {
        expect(
          () => parseCatalog(
            onePractice(
              (p) => p['references'] = [
                {'title': bad, 'url': page},
              ],
            ),
          ),
          catalogErrorFor('references', 'link 1'),
          reason: '$bad',
        );
      }
    });

    test('S02-3 AC10: a URL outside https://tpwd.texas.gov/ or with a space throws', () {
      for (final bad in <Object?>[
        null,
        '',
        'http://tpwd.texas.gov/landwater/',
        'https://www.tpwd.texas.gov/landwater/',
        'https://tpwd.texas.gov.example.com/',
        'https://example.com/https://tpwd.texas.gov/',
        'https://tpwd.texas.gov/land water/',
        'https://tpwd.texas.gov/landwater/ ',
        3,
      ]) {
        expect(
          () => parseCatalog(
            onePractice(
              (p) => p['references'] = [
                link('Prescribed Burning', page),
                {'title': 'Guide', 'url': bad},
              ],
            ),
          ),
          catalogErrorFor('references', 'link 2'),
          reason: '$bad',
        );
      }
    });

    test('S02-3 AC10: the same URL twice in a practice throws', () {
      expect(
        () => parseCatalog(
          onePractice(
            (p) => p['references'] = [
              link('Prescribed Burning', page),
              link('Prescribed burning again', page),
            ],
          ),
        ),
        catalogErrorFor('references', 'repeats'),
      );
      // Two pages of one PDF are two different links.
      expect(
        parsed(
          (p) => p['references'] = [
            link('Guide, p. 14', guide),
            link('Guide, p. 20', guide.replaceFirst('14', '20')),
          ],
        ).references,
        hasLength(2),
      );
    });

    test('S02-3 AC10: two practices may share a URL', () {
      final doc = jsonDecode(
        onePractice((p) => p['references'] = [link('Guide', guide)]),
      ) as Map<String, Object?>;
      (doc['practices']! as List<Object?>).add({
        'key': 'brush_management',
        'activity': 'habitatControl',
        'name': 'Brush management',
        'defaultUnit': 'acres',
        'defaultWindow': {'startMonth': 8, 'endMonth': 2},
        'defaultFrequency': {'kind': 'once'},
        'references': [link('Guide', guide)],
      });
      expect(parseCatalog(jsonEncode(doc)).practices, hasLength(2));
    });
  });
}
