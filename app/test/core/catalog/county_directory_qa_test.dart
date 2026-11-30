// QA tests for S02-1, the county directory (CAD-1). They read the bundled
// file from disk; the provider is covered in
// county_directory_provider_qa_test.dart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/data_file_checks.dart';

const countiesPath = 'assets/catalog/counties.json';
const directoryPage =
    'https://comptroller.texas.gov/taxes/property-tax/county-directory/';

String bundledText() => File(countiesPath).readAsStringSync();

Map<String, Object?> bundledJson() =>
    jsonDecode(bundledText()) as Map<String, Object?>;

List<Map<String, Object?>> rawCounties(Map<String, Object?> doc) =>
    (doc['counties']! as List<Object?>).cast<Map<String, Object?>>();

Map<String, Object?> districtOf(Map<String, Object?> county) =>
    county['appraisalDistrict']! as Map<String, Object?>;

/// The bundled file with [edit] applied to its JSON, encoded again.
String editedBundle(void Function(Map<String, Object?> doc) edit) {
  final doc = bundledJson();
  edit(doc);
  return jsonEncode(doc);
}

/// A small valid directory: DeWitt, Llano, Loving.
Map<String, Object?> fixtureDoc() => {
  'format': 1,
  'version': 1,
  'updated': '2026-11-30',
  'source': <String, Object?>{
    'name':
        'Texas Comptroller of Public Accounts, appraisal district directory',
    'url': directoryPage,
    'retrievedOn': '2026-11-30',
  },
  'counties': [
    for (final (fips, name) in [
      ('48123', 'DeWitt'),
      ('48299', 'Llano'),
      ('48301', 'Loving'),
    ])
      <String, Object?>{
        'fips': fips,
        'name': name,
        'appraisalDistrict': <String, Object?>{
          'name': '$name Appraisal District',
          'website': 'https://example-cad.org/',
          'phone': '(325) 247-3065',
          'address': '103 E. Sandstone St., Llano, TX 78643',
        },
        'sourceUrl': '$directoryPage${name.toLowerCase()}.php',
        'suggestedReportDue': null,
      },
  ],
};

/// The fixture with [edit] applied to Llano (index 1).
String withLlano(void Function(Map<String, Object?> county) edit) {
  final doc = fixtureDoc();
  edit(rawCounties(doc)[1]);
  return jsonEncode(doc);
}

String withLlanoDistrict(void Function(Map<String, Object?> district) edit) =>
    withLlano((c) => edit(districtOf(c)));

String withSource(void Function(Map<String, Object?> source) edit) {
  final doc = fixtureDoc();
  edit(doc['source']! as Map<String, Object?>);
  return jsonEncode(doc);
}

Matcher formatErrorWith(List<String> parts) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf([for (final part in parts) contains(part)]),
  ),
);

/// Independent oracle for AC6: the counties with a space-separated word
/// that starts with [query] (already lower case), by name ignoring case.
List<String> expectedSearch(List<County> counties, String query) {
  final names = [
    for (final c in counties)
      if (_wordStartMatch(c.name.toLowerCase(), query)) c.name,
  ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return names;
}

bool _wordStartMatch(String name, String query) {
  final words = name.split(' ');
  for (var i = 0; i < words.length; i++) {
    if (words.sublist(i).join(' ').startsWith(query)) return true;
  }
  return false;
}

void main() {
  late CountyDirectory directory;
  setUpAll(() => directory = parseCountyDirectory(bundledText()));

  group('QA S02-1 AC1', () {
    test('QA S02-1 AC1: updated and retrievedOn are the real build date, and source.url is the directory page', () {
      final raw = bundledJson();
      final source = raw['source']! as Map<String, Object?>;
      expect(raw['version'], 1);
      expect(raw['updated'], '2026-11-29');
      expect(source['retrievedOn'], '2026-11-29');
      expect(parseIsoDate(raw['updated']! as String), directory.updated);
      expect(
        parseIsoDate(source['retrievedOn']! as String),
        directory.source.retrievedOn,
      );
      expect(directory.updated.isUtc, isTrue);
      expect(directory.source.retrievedOn.isUtc, isTrue);
      expect(directory.source.url, directoryPage);
      expect(source.keys.toSet(), {'name', 'url', 'retrievedOn'});
      // S02-22 AC1: plus `format`.
      expect(raw.keys.toSet(), {
        'format',
        'version',
        'updated',
        'source',
        'counties',
      });
    });

    test('QA S02-1 AC1: retrievedOn equal to updated is accepted, one day later is not; leap days are checked', () {
      expect(
        parseCountyDirectory(withSource((s) => s['retrievedOn'] = '2026-11-30'))
            .source
            .retrievedOn,
        DateTime.utc(2026, 11, 30),
      );
      expect(
        () => parseCountyDirectory(
          withSource((s) => s['retrievedOn'] = '2026-12-01'),
        ),
        formatErrorWith(['retrievedOn']),
      );
      final leap = fixtureDoc()
        ..['updated'] = '2028-02-29'
        ..['source'] = {
          ...(fixtureDoc()['source']! as Map<String, Object?>),
          'retrievedOn': '2028-02-29',
        };
      expect(
        parseCountyDirectory(jsonEncode(leap)).updated,
        DateTime.utc(2028, 2, 29),
      );
      for (final bad in [
        '2026-02-29',
        '2026-11-31',
        '2026-00-10',
        '26-11-29',
      ]) {
        final doc = fixtureDoc()..['updated'] = bad;
        expect(
          () => parseCountyDirectory(jsonEncode(doc)),
          formatErrorWith(['updated']),
          reason: bad,
        );
      }
    });
  });

  group('QA S02-1 AC3', () {
    test('QA S02-1 AC3: every county object has exactly the five fields of the notes', () {
      for (final c in rawCounties(bundledJson())) {
        expect(c.keys.toSet(), {
          'fips',
          'name',
          'appraisalDistrict',
          'sourceUrl',
          'suggestedReportDue',
        }, reason: '${c['fips']}');
        expect(c['suggestedReportDue'], isNull, reason: '${c['fips']}');
      }
    });

    test('QA S02-1 AC3: no value holds HTML, entities, odd spaces or control characters', () {
      final html = RegExp(r'[<>]|&[a-zA-Z]+;|&#');
      final oddSpace = RegExp('[ ​  ﻿\t\r\n]');
      final control = RegExp(r'[\x00-\x1f\x7f]');
      for (final c in directory.counties) {
        final d = c.appraisalDistrict;
        for (final value in [
          c.name,
          d.name,
          ?d.website,
          ?d.phone,
          ?d.address,
        ]) {
          expect(html.hasMatch(value), isFalse, reason: '${c.fips}: $value');
          expect(
            oddSpace.hasMatch(value),
            isFalse,
            reason: '${c.fips}: $value',
          );
          expect(control.hasMatch(value), isFalse, reason: '${c.fips}: $value');
        }
      }
    });

    test('QA S02-1 AC3: every address is a Texas mailing address ending in a ZIP code', () {
      final ending = RegExp(r', TX \d{5}(-\d{4})?$');
      for (final c in directory.counties) {
        final address = c.appraisalDistrict.address;
        expect(address, isNotNull, reason: c.fips);
        expect(
          ending.hasMatch(address!),
          isTrue,
          reason: '${c.fips}: $address',
        );
      }
    });

    test('QA S02-1 D02-1: every address has its lines joined by ", " (a street or box line, the city, then TX and the ZIP)', () {
      final joinedBySpace = [
        for (final c in directory.counties)
          // "<street or box>, <city>, TX <zip>": at least three parts.
          if (c.appraisalDistrict.address!.split(', ').length < 3)
            '${c.name} (${c.fips}): ${c.appraisalDistrict.address}',
      ];
      // Today: ['Terrell (48443): P.O. Box 747 Sanderson, TX 79848-0747'].
      expect(joinedBySpace, isEmpty);
    });

    test('QA S02-1 AC3: every address keeps the mailing address, not the street address, where they differ', () {
      // Harris, Loving, Travis, Montague and Potter have a P.O. Box for mail
      // and a street office; the file holds the box (Q22).
      for (final name in ['Harris', 'Loving', 'Travis', 'Montague', 'Potter']) {
        expect(
          directory.matchCounty(name)!.appraisalDistrict.address,
          startsWith('P.O. Box '),
          reason: name,
        );
      }
      final boxes = directory.counties
          .where((c) => c.appraisalDistrict.address!.startsWith('P.O. Box'))
          .length;
      expect(boxes, greaterThan(50));
    });

    test('QA S02-1 AC3: every website has a real host, and every phone a valid area code', () {
      for (final c in directory.counties) {
        final website = c.appraisalDistrict.website;
        if (website != null) {
          final uri = Uri.parse(website);
          expect(uri.scheme, anyOf('http', 'https'), reason: c.fips);
          expect(uri.host, contains('.'), reason: '${c.fips}: $website');
          expect(uri.host, isNot(contains('comptroller')), reason: c.fips);
        }
        final phone = c.appraisalDistrict.phone!;
        // North American numbers: area code and exchange start with 2-9.
        expect(
          RegExp(r'^\([2-9]\d{2}\) [2-9]\d{2}-\d{4}$').hasMatch(phone),
          isTrue,
          reason: '${c.fips}: $phone',
        );
      }
      final schemes = [
        for (final c in directory.counties)
          if (c.appraisalDistrict.website case final w?) Uri.parse(w).scheme,
      ];
      // The handoff: 232 http, 21 https, Motley none.
      expect(schemes.where((s) => s == 'http'), hasLength(232));
      expect(schemes.where((s) => s == 'https'), hasLength(21));
    });

    test('QA S02-1 AC3: only Potter and Randall, and Floyd and Motley, share an office', () {
      Map<String, List<String>> shared(String? Function(AppraisalDistrict) of) {
        final byValue = <String, List<String>>{};
        for (final c in directory.counties) {
          final value = of(c.appraisalDistrict);
          if (value != null) byValue.putIfAbsent(value, () => []).add(c.name);
        }
        return {
          for (final MapEntry(:key, :value) in byValue.entries)
            if (value.length > 1) key: value,
        };
      }

      expect(shared((d) => d.website), {
        'http://www.prad.org/': ['Potter', 'Randall'],
      });
      expect(shared((d) => d.phone), {
        '(806) 983-5256': ['Floyd', 'Motley'],
        '(806) 358-1601': ['Potter', 'Randall'],
      });
      expect(shared((d) => d.address), {
        'P.O. Box 249, Floydada, TX 79235-0249': ['Floyd', 'Motley'],
        'P.O. Box 7190, Amarillo, TX 79114-7190': ['Potter', 'Randall'],
      });
      // Every county has its own page and its own district name.
      expect({for (final c in directory.counties) c.sourceUrl}, hasLength(254));
      expect({
        for (final c in directory.counties) c.appraisalDistrict.name,
      }, hasLength(254));
    });

    test('QA S02-1 AC3: each sourceUrl is the directory page\'s <slug>.php, Dimmit\'s being dimmitt.php', () {
      final slug = RegExp(r'^[a-z]+\.php$');
      for (final c in directory.counties) {
        final url = c.sourceUrl!;
        expect(url, startsWith(directoryPage), reason: c.fips);
        final page = url.substring(directoryPage.length);
        expect(slug.hasMatch(page), isTrue, reason: '${c.fips}: $page');
        if (c.name != 'Dimmit') {
          expect(
            page,
            '${c.name.toLowerCase().replaceAll(' ', '')}.php',
            reason: c.fips,
          );
        }
      }
      expect(
        directory.byFips('48127')!.sourceUrl,
        '${directoryPage}dimmitt.php',
      );
    });
  });

  test('QA S02-1 AC4: the counties checked against the Comptroller\'s pages on 2026-11-29 keep those values', () {
    // QA opened each county page (curl, 2026-11-29 ~20:15 UTC) and read the
    // district column by hand. The phone is normalized as the notes say.
    const checked = {
      'Llano': (
        'Llano Appraisal District',
        'http://www.llanocad.net',
        '(325) 247-3065',
        '103 E. Sandstone St., Llano, TX 78643-2039',
      ),
      'Harris': (
        'Harris Appraisal District',
        'http://www.hcad.org/',
        '(713) 957-7800',
        'P.O. Box 924208, Houston, TX 77292-4208',
      ),
      'Loving': (
        'Loving Appraisal District',
        'http://www.lovingcad.org',
        '(432) 377-2201',
        'P.O. Box 352, Mentone, TX 79754-0352',
      ),
      'El Paso': (
        'El Paso Appraisal District',
        'http://www.epcad.org/',
        '(915) 780-2131',
        '5801 Trowbridge Dr., El Paso, TX 79925-3345',
      ),
      'DeWitt': (
        'DeWitt Appraisal District',
        'http://www.dewittcad.org/',
        '(361) 275-5753',
        '103 E. Bailey St., Cuero, TX 77954-2400',
      ),
      'Dimmit': (
        'Dimmit Appraisal District',
        'http://www.dimmit-cad.org/',
        '(830) 876-3420',
        '203 W Houston St., Carrizo Springs, TX 78834',
      ),
      'Motley': (
        'Motley Appraisal District',
        null,
        '(806) 983-5256',
        'P.O. Box 249, Floydada, TX 79235-0249',
      ),
      'Somervell': (
        'Somervell Appraisal District',
        'http://www.somervellcad.net',
        '(254) 897-4094',
        '112 Allen Dr., Glen Rose, TX 76043-4526',
      ),
      'Sabine': (
        'Sabine Appraisal District',
        'https://www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD',
        '(409) 787-2777',
        'P.O. Box 137, Hemphill, TX 75948-0137',
      ),
      'Travis': (
        'Travis Appraisal District',
        'http://www.traviscad.org/',
        '(512) 834-9317',
        'P.O. Box 149012, Austin, TX 78714-9012',
      ),
      'Montague': (
        'Montague Appraisal District',
        'https://iswdataclient.azurewebsites.net/webindex.aspx?dbkey=montaguecad&time=202105131421006',
        '(940) 894-6011',
        'P.O. Box 121, Montague, TX 76251-0121',
      ),
      'Potter': (
        'Potter Appraisal District',
        'http://www.prad.org/',
        '(806) 358-1601',
        'P.O. Box 7190, Amarillo, TX 79114-7190',
      ),
    };
    for (final MapEntry(key: name, value: (district, website, phone, address))
        in checked.entries) {
      final d = directory.matchCounty(name)!.appraisalDistrict;
      expect(
        (d.name, d.website, d.phone, d.address),
        (district, website, phone, address),
        reason: name,
      );
    }
  });

  group('QA S02-1 AC5', () {
    test('QA S02-1 AC5: an error in the last county of the bundled file names 48507 and index 253', () {
      Map<String, Object?> zavala(Map<String, Object?> doc) =>
          rawCounties(doc).last;
      final cases = <String, void Function(Map<String, Object?>)>{
        'phone': (doc) => districtOf(zavala(doc))['phone'] = '830-374-5848',
        'website': (doc) =>
            districtOf(zavala(doc))['website'] = 'zavalacad.com',
        'address': (doc) => districtOf(zavala(doc))['address'] = '',
        'appraisalDistrict.name': (doc) =>
            districtOf(zavala(doc))['name'] = ' Zavala Appraisal District',
        'name': (doc) => zavala(doc)['name'] = 'Anderson',
        'suggestedReportDue': (doc) =>
            zavala(doc)['suggestedReportDue'] = {'month': 2, 'day': 30},
      };
      expect(zavala(bundledJson())['fips'], '48507');
      for (final MapEntry(key: field, value: edit) in cases.entries) {
        expect(
          () => parseCountyDirectory(editedBundle(edit)),
          formatErrorWith(['"48507"', 'index 253', field]),
          reason: field,
        );
      }
      // A duplicate of the first county's code, at the end.
      expect(
        () => parseCountyDirectory(
          editedBundle((doc) => zavala(doc)['fips'] = '48001'),
        ),
        formatErrorWith(['"48001"', 'index 253', 'duplicate']),
      );
    });

    test('QA S02-1 AC5: websites with whitespace anywhere, no host, or another type are refused', () {
      for (final bad in <Object>[
        'https://llanocad.net/\t',
        'https://llanocad.net/\n',
        ' https://llanocad.net/',
        'https://llanocad.net/ ',
        'https://llano cad.net/',
        'https://',
        'http:///path',
        'https//llanocad.net',
        'javascript:alert(1)',
        42,
        true,
        <Object?>[],
      ]) {
        expect(
          () => parseCountyDirectory(
            withLlanoDistrict((d) => d['website'] = bad),
          ),
          formatErrorWith(['"48299"', 'index 1', 'website']),
          reason: '$bad',
        );
      }
    });

    test('QA S02-1 AC5: phones with padding, a newline, a loose extension or another type are refused', () {
      for (final bad in <Object>[
        ' (325) 247-3065',
        '(325) 247-3065 ',
        '(325) 247-3065\n',
        '(325)  247-3065',
        '(325) 247-3065 ext.12',
        '(325) 247-3065 ext 12',
        '(325) 247-3065 EXT. 12',
        '(325) 247-3065 ext. 12a',
        '(325) 247–3065', // en dash
        '+1 (325) 247-3065',
        3252473065,
        <String, Object?>{},
      ]) {
        expect(
          () =>
              parseCountyDirectory(withLlanoDistrict((d) => d['phone'] = bad)),
          formatErrorWith(['"48299"', 'index 1', 'phone']),
          reason: '$bad',
        );
      }
    });

    test('QA S02-1 AC5: addresses, names and district names that are padded, placeholders or another type are refused', () {
      for (final bad in <Object>[
        ' 103 Main St.',
        '103 Main St. ',
        'none',
        'TBD',
        '--',
        7,
      ]) {
        expect(
          () => parseCountyDirectory(
            withLlanoDistrict((d) => d['address'] = bad),
          ),
          formatErrorWith(['"48299"', 'address']),
          reason: '$bad',
        );
      }
      for (final bad in <Object?>[
        null,
        7,
        'N/A',
        'Llano  Appraisal District',
      ]) {
        expect(
          () => parseCountyDirectory(withLlanoDistrict((d) => d['name'] = bad)),
          formatErrorWith(['"48299"', 'appraisalDistrict.name']),
          reason: '$bad',
        );
      }
      for (final bad in <Object?>[null, 7, 'Llano\t', 'Llano County']) {
        expect(
          () => parseCountyDirectory(withLlano((c) => c['name'] = bad)),
          formatErrorWith(['"48299"', 'name']),
          reason: '$bad',
        );
      }
      for (final bad in <Object?>[null, 'district', <Object?>[]]) {
        expect(
          () => parseCountyDirectory(
            withLlano((c) => c['appraisalDistrict'] = bad),
          ),
          formatErrorWith(['"48299"', 'appraisalDistrict']),
          reason: '$bad',
        );
      }
    });

    test('QA S02-1 AC5: FIPS codes with spaces or outside 48001-48507 are refused, naming the value or index', () {
      for (final bad in [
        ' 48299',
        '48299 ',
        '48 299',
        '48001.0',
        '48509',
        '48999',
        '48000',
        '00299',
      ]) {
        expect(
          () => parseCountyDirectory(withLlano((c) => c['fips'] = bad)),
          formatErrorWith(['"$bad"', 'index 1', 'fips']),
          reason: '"$bad"',
        );
      }
      for (final bad in <Object?>[null, '', 48299.0, <Object?>[]]) {
        expect(
          () => parseCountyDirectory(withLlano((c) => c['fips'] = bad)),
          formatErrorWith(['index 1']),
          reason: '$bad',
        );
      }
      // The first and last codes are accepted.
      final doc = fixtureDoc();
      rawCounties(doc)[0]['fips'] = '48001';
      rawCounties(doc)[2]['fips'] = '48507';
      expect(
        parseCountyDirectory(jsonEncode(doc)).counties.map((c) => c.fips),
        ['48001', '48299', '48507'],
      );
    });

    test('QA S02-1 AC5: a suggestedReportDue that is not {month, day} integers naming a real day is refused', () {
      for (final bad in <Object>[
        '02-15',
        <String, Object?>{'month': 2},
        <String, Object?>{'day': 15},
        <String, Object?>{'month': 2.0, 'day': 15},
        <String, Object?>{'month': 2, 'day': '15'},
        <String, Object?>{'month': 0, 'day': 1},
        <String, Object?>{'month': 6, 'day': 31},
        <String, Object?>{'month': 12, 'day': 32},
        <String, Object?>{'month': -1, 'day': 1},
      ]) {
        expect(
          () => parseCountyDirectory(
            withLlano((c) => c['suggestedReportDue'] = bad),
          ),
          formatErrorWith(['"48299"', 'suggestedReportDue']),
          reason: '$bad',
        );
      }
      for (final (month, day) in [(1, 31), (12, 31), (4, 30), (2, 29)]) {
        final due = parseCountyDirectory(
          withLlano(
            (c) => c['suggestedReportDue'] = {'month': month, 'day': day},
          ),
        ).byFips('48299')!.suggestedReportDue!;
        expect((due.month, due.day), (month, day));
      }
      // Leaving the field out is the same as null.
      expect(
        parseCountyDirectory(withLlano((c) => c.remove('suggestedReportDue')))
            .byFips('48299')!
            .suggestedReportDue,
        isNull,
      );
    });

    test('QA S02-1 AC5: a source.url that only looks like the Comptroller\'s, or a source name that is padded, is refused', () {
      for (final bad in <Object?>[
        'https://comptroller.texas.gov',
        'https://comptroller.texas.gov@evil.example/',
        'HTTPS://comptroller.texas.gov/taxes/',
        'https://comptroller.texas.gov/taxes/ property-tax/',
        'https://www.comptroller.texas.gov/taxes/',
        null,
        7,
      ]) {
        expect(
          () => parseCountyDirectory(withSource((s) => s['url'] = bad)),
          formatErrorWith(['source', 'url']),
          reason: '$bad',
        );
      }
      for (final bad in <Object?>[null, '', ' Texas Comptroller', 7]) {
        expect(
          () => parseCountyDirectory(withSource((s) => s['name'] = bad)),
          formatErrorWith(['source', 'name']),
          reason: '$bad',
        );
      }
      expect(
        () => parseCountyDirectory(withSource((s) => s['retrievedOn'] = null)),
        formatErrorWith(['source', 'retrievedOn']),
      );
    });
  });

  group('QA S02-1 AC6', () {
    List<String> names(String text) =>
        directory.search(text).map((c) => c.name).toList();

    test('QA S02-1 AC6: every prefix of every word of every county matches the independent oracle', () {
      var queries = 0;
      final seen = <String>{};
      for (final c in directory.counties) {
        final lower = c.name.toLowerCase();
        final words = lower.split(' ');
        for (var w = 0; w < words.length; w++) {
          final rest = words.sublist(w).join(' ');
          for (var n = 1; n <= rest.length; n++) {
            final query = rest.substring(0, n);
            // Surrounding spaces are ignored, so "san " is the same as "san".
            if (query.endsWith(' ') || !seen.add(query)) continue;
            queries++;
            final found = names(query);
            expect(
              found,
              expectedSearch(directory.counties, query),
              reason: query,
            );
            expect(found, contains(c.name), reason: query);
            // Case, padding and a trailing " county" don't change the result.
            expect(names('  ${query.toUpperCase()}  '), found, reason: query);
            expect(names('$query County'), found, reason: query);
            expect(names('$query '), found, reason: query);
          }
        }
      }
      expect(queries, greaterThan(1000));
    });

    test('QA S02-1 AC6: names that share a start, Mc, El, La and two-word counties', () {
      expect(names('mc'), ['McCulloch', 'McLennan', 'McMullen']);
      expect(names('el'), ['El Paso', 'Ellis']);
      expect(names('la'), ['La Salle', 'Lamar', 'Lamb', 'Lampasas', 'Lavaca']);
      expect(names('san a'), ['San Augustine']);
      expect(names('jim   hogg'), ['Jim Hogg']);
      expect(names('jim\thogg'), ['Jim Hogg']);
      expect(names('Jim Hogg County'), ['Jim Hogg']);
      expect(names('smith county'), ['Deaf Smith', 'Smith']);
      expect(names('oak'), ['Live Oak']);
      expect(names('green'), ['Tom Green']);
      expect(names('river'), ['Red River']);
      expect(names('de'), ['Deaf Smith', 'Delta', 'Denton', 'DeWitt']);
      expect(names('zz'), isEmpty);
      expect(names('llano co'), isEmpty);
      expect(names('ll'), ['Llano']);
    });

    test('QA S02-1 AC6: "" and blank text give all 254 sorted ignoring case, each once', () {
      for (final blank in ['', ' ', '\t', '  \n ']) {
        final all = names(blank);
        expect(all, hasLength(254), reason: '"$blank"');
        expect(all.toSet(), hasLength(254));
        for (var i = 1; i < all.length; i++) {
          expect(
            all[i - 1].toLowerCase().compareTo(all[i].toLowerCase()),
            lessThan(0),
            reason: '${all[i - 1]} before ${all[i]}',
          );
        }
      }
      final all = names('');
      expect(all.indexOf('DeWitt'), lessThan(all.indexOf('Dickens')));
      expect(all.indexOf('Delta'), lessThan(all.indexOf('DeWitt')));
      expect(all.indexOf('Van Zandt'), lessThan(all.indexOf('Victoria')));
    });
  });

  group('QA S02-1 AC7', () {
    test('QA S02-1 AC7: every county is found by its name and its display name, in any case and with padding', () {
      for (final c in directory.counties) {
        for (final text in [
          c.name,
          c.displayName,
          c.name.toUpperCase(),
          c.name.toLowerCase(),
          '  ${c.displayName.toUpperCase()}  ',
          c.name.replaceAll(' ', '  '),
        ]) {
          expect(directory.matchCounty(text), same(c), reason: '"$text"');
        }
        expect(directory.byFips(c.fips), same(c));
        expect(c.displayName, '${c.name} County');
      }
    });

    test('QA S02-1 AC7: near misses give null', () {
      for (final text in [
        'De Witt',
        'Llano Countys',
        'Llano County County',
        'Llano Co',
        'Lla',
        'county',
        ' County',
        'Sanaugustine',
        'Dimmitt',
      ]) {
        expect(directory.matchCounty(text), isNull, reason: '"$text"');
      }
      for (final code in [' 48299', '48299 ', '299', '048299', '']) {
        expect(directory.byFips(code), isNull, reason: '"$code"');
      }
    });
  });
}
