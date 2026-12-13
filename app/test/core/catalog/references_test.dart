import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/references.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';

/// A valid reference, with [changes] applied (a null value removes the key).
Map<String, Object?> reference([Map<String, Object?> changes = const {}]) {
  final map = <String, Object?>{
    'id': 'some_source',
    'title': 'Some source',
    'url': 'https://example.gov/source.pdf',
    'publisher': 'Some agency',
    'retrievedOn': '2026-11-29',
  };
  for (final MapEntry(:key, :value) in changes.entries) {
    if (value == null) {
      map.remove(key);
    } else {
      map[key] = value;
    }
  }
  return map;
}

String file(
  List<Object?> references, {
  Object? version = 1,
  Object? updated = '2026-11-30',
}) => jsonEncode({
  'format': 1,
  'version': ?version,
  'updated': ?updated,
  'references': references,
});

Matcher formatError(String containing) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    contains(containing),
  ),
);

void main() {
  final bundled = File('assets/catalog/references.json').readAsStringSync();

  group('S02-19 AC1: parseReferences', () {
    // S07-3 (2026-12-12): AC17 raised the bundled file to version 2, so
    // version 1 is read from its fixture; the bundled file passes the same
    // checks below.
    test('S02-19 AC1: the bundled file is version 1 with 96-354 and the 3-of-7 rule (version 1 as a fixture since S07-3 AC17 raised it to 2)', () {
      final v1 = parseReferences(
        File('test/core/catalog/fixtures/references_v1.json')
            .readAsStringSync(),
      );
      expect(v1.version, 1);
      expect(v1.updated, DateTime.utc(2026, 11, 30));
      expect([
        for (final r in v1.references) r.id,
      ], containsAll(['comptroller_96_354', 'three_of_seven_rule']));
      // The bundled file passes the same checks.
      final parsed = parseReferences(bundled);
      final ids = [for (final r in parsed.references) r.id];
      expect(ids, containsAll(['comptroller_96_354', 'three_of_seven_rule']));
      expect(ids.toSet(), hasLength(ids.length));
      for (final r in parsed.references) {
        expect(r.id, matches(referenceIdPattern), reason: r.id);
        expect(r.title, isNotEmpty);
        expect(r.title.trim(), r.title);
        expect(r.title.runes.length, lessThanOrEqualTo(maxReferenceTitle));
        expect(r.url, startsWith('https://'));
        expect(r.url, isNot(contains(' ')));
        expect(r.publisher, isNotEmpty);
        expect(r.retrievedOn.isAfter(parsed.updated), isFalse);
      }
      expect(parsed.byId('no_such_source'), isNull);
    });

    test(
      'S02-19 AC1: the app\'s reference ids are all in the bundled file',
      () {
        final parsed = parseReferences(bundled);
        for (final id in [
          ReferenceIds.comptroller96354,
          ReferenceIds.threeOfSevenRule,
        ]) {
          expect(parsed.byId(id), isNotNull, reason: id);
        }
      },
    );

    test('S02-19 AC1: a valid file reads every field', () {
      final parsed = parseReferences(file([reference()]));
      final r = parsed.references.single;
      expect(r.id, 'some_source');
      expect(r.title, 'Some source');
      expect(r.url, 'https://example.gov/source.pdf');
      expect(r.uri.host, 'example.gov');
      expect(r.publisher, 'Some agency');
      expect(r.retrievedOn, DateTime.utc(2026, 11, 29));
      expect(parsed.byId('some_source'), same(r));
    });

    test(
      'S02-19 AC1: a title of exactly 150 characters is accepted, 151 is not',
      () {
        expect(
          parseReferences(
            file([
              reference({'title': '§' * 150}),
            ]),
          ).references.single.title.runes.length,
          150,
        );
        expect(
          () => parseReferences(
            file([
              reference({'title': '§' * 151}),
            ]),
          ),
          formatError('Reference some_source: "title"'),
        );
      },
    );

    test('S02-19 AC1: a bad field names the reference\'s id', () {
      final bad = <String, Map<String, Object?>>{
        'empty title': {'title': ''},
        'untrimmed title': {'title': ' Some source'},
        'title not text': {'title': 3},
        'missing title': {'title': null},
        'http url': {'url': 'http://example.gov/a.pdf'},
        'url with a space': {'url': 'https://example.gov/a b.pdf'},
        'url with no host': {'url': 'https:///a.pdf'},
        'missing url': {'url': null},
        'empty publisher': {'publisher': ''},
        'untrimmed publisher': {'publisher': 'Some agency '},
        'missing publisher': {'publisher': null},
        'not a real date': {'retrievedOn': '2026-02-30'},
        'not a date': {'retrievedOn': 'yesterday'},
        'after updated': {'retrievedOn': '2026-12-01'},
        'missing date': {'retrievedOn': null},
        'unknown field': {'note': 'x'},
      };
      for (final MapEntry(:key, :value) in bad.entries) {
        expect(
          () => parseReferences(file([reference(value)])),
          formatError('Reference some_source:'),
          reason: key,
        );
      }
    });

    test('S02-19 AC1: a missing or malformed id names the index', () {
      for (final id in [null, '', 'Some_source', '1source', 'some-source', 7]) {
        expect(
          () => parseReferences(
            file([
              reference({'id': 'first'}),
              reference({'id': id}),
            ]),
          ),
          formatError('Reference 1:'),
          reason: '$id',
        );
      }
      expect(
        () => parseReferences(file([reference(), 'not an object'])),
        formatError('Reference 1:'),
      );
    });

    test('S02-19 AC1: ids are unique', () {
      expect(
        () => parseReferences(file([reference(), reference()])),
        formatError('Reference some_source: the id is repeated'),
      );
    });

    test('S02-19 AC1 (S02-22 AC3): the file needs a positive integer version, a real updated date and a list', () {
      // S02-22 AC3: version is the data's revision, so 2 is read.
      expect(parseReferences(file([reference()], version: 2)).version, 2);
      expect(
        () => parseReferences(file([reference()], version: 0)),
        throwsFormatException,
      );
      expect(
        () => parseReferences(file([reference()], version: null)),
        throwsFormatException,
      );
      expect(
        () => parseReferences(file([reference()], updated: '2026-13-01')),
        throwsFormatException,
      );
      expect(
        () => parseReferences(file([reference()], updated: null)),
        throwsFormatException,
      );
      expect(
        () => parseReferences(
          '{"format": 1, "version": 1, "updated": "2026-11-30"}',
        ),
        throwsFormatException,
      );
      expect(() => parseReferences('[]'), throwsFormatException);
      expect(() => parseReferences('{'), throwsFormatException);
    });
  });

  test('S02-19 AC6: three_of_seven_rule cites Tax Code §23.51(7) as 96-354 states it and opens 96-354 at that page', () {
    final parsed = parseReferences(bundled);
    final rule = parsed.byId(ReferenceIds.threeOfSevenRule)!;
    // 96-354 (July 2023), printed page 2 (PDF page 4): "Tax Code Section
    // 23.51(7) defines wildlife management as: Actively using land ... in
    // at least three of the following ways ..." (seven listed).
    expect(rule.title, contains('Tax Code §23.51(7)'));
    expect(rule.title, contains('at least three of the seven'));
    expect(rule.title, contains('96-354, p. 2'));
    expect(
      rule.url,
      'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf#page=4',
    );
    expect(rule.publisher, 'Texas Comptroller of Public Accounts');

    final guidelines = parsed.byId(ReferenceIds.comptroller96354)!;
    expect(
      guidelines.title,
      'Guidelines for Qualification of Agricultural Land in Wildlife '
      'Management Use (96-354)',
    );
    expect(
      guidelines.url,
      'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf',
    );
  });

  // S07-3 (2026-12-12): AC17 adds TPWD's five census references, version 2.
  group('S07-3 AC17: TPWD\'s census references (Q257)', () {
    final parsed = parseReferences(bundled);
    const tpwd = 'Texas Parks and Wildlife Department';
    const b =
        'https://tpwd.texas.gov/landwater/land/private/agricultural_land/'
        'epxt2010/';
    const p = 'https://tpwd.texas.gov/publications/pwdpubs/media/';

    test('S07-3 AC17: version 2, updated 2026-12-12, version 1\'s three '
        'references first and unchanged', () {
      expect(parsed.version, 2);
      expect(parsed.updated, DateTime.utc(2026, 12, 12));
      final v1 = parseReferences(
        File('test/core/catalog/fixtures/references_v1.json')
            .readAsStringSync(),
      );
      expect(
        [
          for (final r in parsed.references.take(3))
            (r.id, r.title, r.url, r.publisher, r.retrievedOn),
        ],
        [
          for (final r in v1.references)
            (r.id, r.title, r.url, r.publisher, r.retrievedOn),
        ],
      );
    });

    test('S07-3 AC17: the five census references with their ids, titles, '
        'addresses, publisher and retrievedOn, in order', () {
      expect(
        [
          for (final r in parsed.references.skip(3))
            (r.id, r.title, r.url, r.publisher, r.retrievedOn),
        ],
        [
          (
            'tpwd_guidelines_epxt_appendix_a_census',
            'Appendix A: Census (Edwards Plateau and Cross Timbers & '
                'Prairies)',
            '${b}app_a_census.pdf',
            tpwd,
            DateTime.utc(2026, 12, 12),
          ),
          (
            'tpwd_guidelines_epxt_appendix_l',
            'Appendix L: Conducting White-tailed Deer Spotlight Surveys in '
                'Central Texas',
            '${b}Appendix%20L%20Conducting%20White-tailed%20Deer%20'
                'Spotlight%20Surveys%20in%20Central%20Texas.pdf',
            tpwd,
            DateTime.utc(2026, 12, 12),
          ),
          (
            'tpwd_guidelines_epxt_appendix_m',
            'Appendix M: Herd Composition: An Essential Element of '
                'White-tailed Deer Population and Harvest Management in '
                'Central Texas',
            '${b}Appendix%20M%20Herd%20Composition-%20An%20Essential%20'
                'Element%20of%20White-tailed%20Deer%20Population%20and%20'
                'Harvest%20Management%20in%20Central%20Texas%20.pdf',
            tpwd,
            DateTime.utc(2026, 12, 12),
          ),
          (
            'tpwd_guidelines_epxt_census',
            'Comprehensive Wildlife Management Planning Guidelines for the '
                'Edwards Plateau and Cross Timbers & Prairies Ecological '
                'Regions: Census',
            '${p}pwd_bk_w7000_0788.pdf#page=35',
            tpwd,
            DateTime.utc(2026, 12, 12),
          ),
          (
            'tpwd_deer_census_techniques',
            'Deer Census Techniques (PWD BK W7000-083)',
            '${p}pwd_bk_w7000_0083.pdf#page=3',
            tpwd,
            DateTime.utc(2026, 12, 12),
          ),
        ],
      );
      for (final r in parsed.references.skip(3)) {
        expect(r.uri.host, 'tpwd.texas.gov', reason: r.id);
      }
      expect(
        [for (final r in parsed.references) r.title.length]
            .reduce((a, b) => a > b ? a : b),
        133,
      );
    });

    test('S07-3 AC17: every census reference id the app names is in the '
        'bundled file', () {
      for (final id in [
        ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
        ReferenceIds.tpwdGuidelinesEpxtAppendixL,
        ReferenceIds.tpwdGuidelinesEpxtAppendixM,
        ReferenceIds.tpwdGuidelinesEpxtCensus,
        ReferenceIds.tpwdDeerCensusTechniques,
      ]) {
        expect(parsed.byId(id)?.id, id);
      }
    });
  });
}
