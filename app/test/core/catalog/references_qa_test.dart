// QA round 5, S02-19 AC1 and AC6 (the file side): references.json as QA read
// its sources on 2026-11-30, and parseReferences on inputs the developer's
// tests leave out.
//
// QA's reading of the sources (Needs network; done in this round):
// - 96-354 (https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf,
//   HTTP 200, 26 pages, July 2023 edition): the cover says "Guidelines for
//   Qualification of Agricultural Land in Wildlife Management Use", the back
//   cover "PUBLICATION #96-354", and the PDF's Author is "Texas Comptroller
//   of Public Accounts". PDF page 4 is printed page 2 and quotes Tax Code
//   Section 23.51(7): "... in at least three of the following ways ...",
//   followed by the seven practices.
// - The county directory page's <title> and <h1> are both "Local Property
//   Appraisal and Tax Information".
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/references.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';

const _guidelinesUrl =
    'https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf';

Map<String, Object?> _reference([Map<String, Object?> changes = const {}]) => {
  'id': 'some_source',
  'title': 'Some source',
  'url': 'https://example.gov/source.pdf',
  'publisher': 'Some agency',
  'retrievedOn': '2026-11-29',
  ...changes,
};

String _file(
  List<Object?> references, {
  Object? version = 1,
  Object? updated = '2026-11-30',
}) => jsonEncode({
  'format': 1,
  'version': version,
  'updated': updated,
  'references': references,
});

Matcher _formatError(String containing) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    contains(containing),
  ),
);

void main() {
  final bundled = parseReferences(
    File('assets/catalog/references.json').readAsStringSync(),
  );
  // S07-3 (2026-12-12): version 1 as QA checked it; AC17's version 2 keeps
  // these three first and adds TPWD's census references
  // (references_test.dart).
  final v1 = parseReferences(
    File('test/core/catalog/fixtures/references_v1.json').readAsStringSync(),
  );

  test('QA S02-19 AC1 AC6: the bundled file holds exactly the three references QA checked on their sources, in this order, each retrieved on 2026-11-30 (version 1, a fixture since S07-3 AC17)', () {
    final bundled = v1;
    expect(bundled.version, 1);
    expect(bundled.updated, DateTime.utc(2026, 11, 30));
    expect(
      [
        for (final r in bundled.references)
          (r.id, r.title, r.url, r.publisher, r.retrievedOn),
      ],
      [
        (
          'comptroller_96_354',
          'Guidelines for Qualification of Agricultural Land in Wildlife '
              'Management Use (96-354)',
          _guidelinesUrl,
          'Texas Comptroller of Public Accounts',
          DateTime.utc(2026, 11, 30),
        ),
        (
          'three_of_seven_rule',
          'Tax Code §23.51(7): at least three of the seven wildlife '
              "management practices (Comptroller's guidelines 96-354, p. 2)",
          '$_guidelinesUrl#page=4',
          'Texas Comptroller of Public Accounts',
          DateTime.utc(2026, 11, 30),
        ),
        (
          'comptroller_county_directory',
          'Local Property Appraisal and Tax Information',
          'https://comptroller.texas.gov/taxes/property-tax/county-directory/',
          'Texas Comptroller of Public Accounts',
          DateTime.utc(2026, 11, 30),
        ),
      ],
    );
  });

  test('QA S02-19 AC6: the rule\'s link is 96-354 itself opened at PDF page 4 (printed page 2), and every link is https on comptroller.texas.gov', () {
    final rule = bundled.byId(ReferenceIds.threeOfSevenRule)!;
    final guidelines = bundled.byId(ReferenceIds.comptroller96354)!;
    expect(rule.uri.fragment, 'page=4');
    expect(rule.uri.removeFragment(), guidelines.uri);
    expect(guidelines.uri.hasFragment, isFalse);
    // The title names the printed page; the link opens the PDF page.
    expect(rule.title, endsWith('96-354, p. 2)'));
    for (final r in bundled.references) {
      expect(r.uri.scheme, 'https', reason: r.id);
      // S07-3 (2026-12-12): AC17 adds TPWD's census references, on
      // tpwd.texas.gov.
      expect(
        r.uri.host,
        r.id.startsWith('tpwd_') ? 'tpwd.texas.gov' : 'comptroller.texas.gov',
        reason: r.id,
      );
      expect(r.uri.userInfo, isEmpty, reason: r.id);
      expect(r.uri.hasPort, isFalse, reason: r.id);
      expect(r.title.length, lessThanOrEqualTo(maxReferenceTitle));
    }
    // The rule's title. S07-3 (2026-12-12): since AC17 the longest is the
    // guidelines' "Census", 133, still under the limit.
    expect(rule.title.length, 117);
    expect(
      bundled.references
          .map((r) => r.title.length)
          .reduce((a, b) => a > b ? a : b),
      133,
    );
  });

  test('QA S02-19 AC1: every id the app cites resolves, and the list and lookups can\'t be changed by a caller', () {
    for (final id in [
      ReferenceIds.comptroller96354,
      ReferenceIds.threeOfSevenRule,
    ]) {
      expect(bundled.byId(id)?.id, id);
    }
    expect(bundled.byId(''), isNull);
    expect(bundled.byId('THREE_OF_SEVEN_RULE'), isNull);
    expect(bundled.byId(' three_of_seven_rule'), isNull);
    expect(
      () => bundled.references.add(bundled.references.first),
      throwsUnsupportedError,
    );
  });

  group('QA S02-19 AC1: parseReferences edges', () {
    test('QA S02-19 AC1: retrievedOn on the updated day and leap days are accepted; a date that doesn\'t exist, a time or a short date is not', () {
      expect(
        parseReferences(
          _file([
            _reference({'retrievedOn': '2026-11-30'}),
          ]),
        ).references.single.retrievedOn,
        DateTime.utc(2026, 11, 30),
      );
      expect(
        parseReferences(
          _file([
            _reference({'retrievedOn': '2028-02-29'}),
          ], updated: '2028-02-29'),
        ).references.single.retrievedOn,
        DateTime.utc(2028, 2, 29),
      );
      // Dec 31 of one year with the file updated Jan 1 of the next.
      expect(
        parseReferences(
          _file([
            _reference({'retrievedOn': '2026-12-31'}),
          ], updated: '2027-01-01'),
        ).references.single.retrievedOn,
        DateTime.utc(2026, 12, 31),
      );
      for (final date in [
        '2027-02-29',
        '2026-11-31',
        '2026-00-10',
        '2026-11-30T00:00:00Z',
        '2026-1-30',
        ' 2026-11-30',
        '30/11/2026',
        '2027-01-01',
      ]) {
        expect(
          () => parseReferences(
            _file([
              _reference({'retrievedOn': date}),
            ]),
          ),
          _formatError('Reference some_source: "retrievedOn"'),
          reason: date,
        );
      }
      expect(
        () => parseReferences(_file([_reference()], updated: '2026-02-29')),
        throwsFormatException,
      );
    });

    test('QA S02-19 AC1: urls must start "https://" exactly, with a host and no whitespace anywhere', () {
      for (final url in [
        'https://example.gov',
        'https://example.gov/a%20b.pdf#page=12',
        'https://example.gov:8443/a?b=c',
      ]) {
        expect(
          parseReferences(
            _file([
              _reference({'url': url}),
            ]),
          ).references.single.url,
          url,
        );
      }
      for (final url in [
        'HTTPS://example.gov/a.pdf',
        ' https://example.gov/a.pdf',
        'https://example.gov/a.pdf ',
        'https://example.gov/a\tb.pdf',
        'https://example.gov/a\nb.pdf',
        'https://example.gov/a b.pdf',
        'https:example.gov/a.pdf',
        'https://',
        'ftp://example.gov/a.pdf',
        'javascript:alert(1)',
        '',
      ]) {
        expect(
          () => parseReferences(
            _file([
              _reference({'url': url}),
            ]),
          ),
          _formatError('Reference some_source: "url"'),
          reason: jsonEncode(url),
        );
      }
    });

    test('QA S02-19 AC1: ids are lowercase words joined by "_"; a trailing newline or a non-ASCII letter names the index', () {
      for (final id in ['a', 'a1', 'rule_2', 'x__y', 'tax_code_23_51_7']) {
        expect(
          parseReferences(
            _file([
              _reference({'id': id}),
            ]),
          ).references.single.id,
          id,
        );
      }
      for (final id in ['abc\n', 'é_rule', '_rule', 'rule id', 'Rule', '']) {
        expect(
          () => parseReferences(
            _file([
              _reference({'id': id}),
            ]),
          ),
          _formatError('Reference 0:'),
          reason: jsonEncode(id),
        );
      }
    });

    test('QA S02-19 AC1: titles and publishers of spaces only, or with a newline around them, are refused; 150 characters with accents and § are accepted', () {
      for (final (key, value) in [
        ('title', '   '),
        ('title', 'Title\n'),
        ('title', '\tTitle'),
        ('publisher', ' '),
        ('publisher', 'Agency\n'),
        ('publisher', 7),
      ]) {
        expect(
          () => parseReferences(
            _file([
              _reference({key: value}),
            ]),
          ),
          _formatError('Reference some_source: "$key"'),
          reason: '$key ${jsonEncode(value)}',
        );
      }
      final title = 'Tax Code §23.51(7): é ${'x' * 128}';
      expect(title.length, 150);
      expect(
        parseReferences(
          _file([
            _reference({'title': title}),
          ]),
        ).references.single.title,
        title,
      );
    });

    test('QA S02-19 AC1: a null or non-object entry names its index; the version must be a positive integer (S02-22 AC3); an empty list parses', () {
      expect(
        () => parseReferences(_file([null])),
        _formatError('Reference 0: must be an object'),
      );
      expect(
        () => parseReferences(_file([_reference(), 3])),
        _formatError('Reference 1: must be an object'),
      );
      for (final version in ['1', 0, -1, 1.5, null]) {
        expect(
          () => parseReferences(_file([_reference()], version: version)),
          _formatError('"version"'),
          reason: '$version',
        );
      }
      expect(
        () => parseReferences(
          jsonEncode({'format': 1, 'version': 1, 'updated': '2026-11-30'}),
        ),
        _formatError('"references" must be a list'),
      );
      final empty = parseReferences(_file([]));
      expect(empty.references, isEmpty);
      expect(empty.byId(ReferenceIds.threeOfSevenRule), isNull);
    });

    test(
      'QA S02-19 AC1: a repeated id is refused even when the copies differ',
      () {
        expect(
          () => parseReferences(
            _file([
              _reference(),
              _reference({
                'title': 'Another title',
                'retrievedOn': '2026-11-01',
              }),
            ]),
          ),
          _formatError('Reference some_source: the id is repeated'),
        );
      },
    );
  });
}
