import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';

const countiesPath = 'assets/catalog/counties.json';

// dart format off
/// The 254 counties in FIPS order (code after 48), from S02-1's notes.
const notesCounties = [
  '001 Anderson', '003 Andrews', '005 Angelina', '007 Aransas', '009 Archer',
  '011 Armstrong', '013 Atascosa', '015 Austin', '017 Bailey', '019 Bandera',
  '021 Bastrop', '023 Baylor', '025 Bee', '027 Bell', '029 Bexar',
  '031 Blanco', '033 Borden', '035 Bosque', '037 Bowie', '039 Brazoria',
  '041 Brazos', '043 Brewster', '045 Briscoe', '047 Brooks', '049 Brown',
  '051 Burleson', '053 Burnet', '055 Caldwell', '057 Calhoun', '059 Callahan',
  '061 Cameron', '063 Camp', '065 Carson', '067 Cass', '069 Castro',
  '071 Chambers', '073 Cherokee', '075 Childress', '077 Clay', '079 Cochran',
  '081 Coke', '083 Coleman', '085 Collin', '087 Collingsworth', '089 Colorado',
  '091 Comal', '093 Comanche', '095 Concho', '097 Cooke', '099 Coryell',
  '101 Cottle', '103 Crane', '105 Crockett', '107 Crosby', '109 Culberson',
  '111 Dallam', '113 Dallas', '115 Dawson', '117 Deaf Smith', '119 Delta',
  '121 Denton', '123 DeWitt', '125 Dickens', '127 Dimmit', '129 Donley',
  '131 Duval', '133 Eastland', '135 Ector', '137 Edwards', '139 Ellis',
  '141 El Paso', '143 Erath', '145 Falls', '147 Fannin', '149 Fayette',
  '151 Fisher', '153 Floyd', '155 Foard', '157 Fort Bend', '159 Franklin',
  '161 Freestone', '163 Frio', '165 Gaines', '167 Galveston', '169 Garza',
  '171 Gillespie', '173 Glasscock', '175 Goliad', '177 Gonzales', '179 Gray',
  '181 Grayson', '183 Gregg', '185 Grimes', '187 Guadalupe', '189 Hale',
  '191 Hall', '193 Hamilton', '195 Hansford', '197 Hardeman', '199 Hardin',
  '201 Harris', '203 Harrison', '205 Hartley', '207 Haskell', '209 Hays',
  '211 Hemphill', '213 Henderson', '215 Hidalgo', '217 Hill', '219 Hockley',
  '221 Hood', '223 Hopkins', '225 Houston', '227 Howard', '229 Hudspeth',
  '231 Hunt', '233 Hutchinson', '235 Irion', '237 Jack', '239 Jackson',
  '241 Jasper', '243 Jeff Davis', '245 Jefferson', '247 Jim Hogg',
  '249 Jim Wells', '251 Johnson', '253 Jones', '255 Karnes', '257 Kaufman',
  '259 Kendall', '261 Kenedy', '263 Kent', '265 Kerr', '267 Kimble',
  '269 King', '271 Kinney', '273 Kleberg', '275 Knox', '277 Lamar', '279 Lamb',
  '281 Lampasas', '283 La Salle', '285 Lavaca', '287 Lee', '289 Leon',
  '291 Liberty', '293 Limestone', '295 Lipscomb', '297 Live Oak', '299 Llano',
  '301 Loving', '303 Lubbock', '305 Lynn', '307 McCulloch', '309 McLennan',
  '311 McMullen', '313 Madison', '315 Marion', '317 Martin', '319 Mason',
  '321 Matagorda', '323 Maverick', '325 Medina', '327 Menard', '329 Midland',
  '331 Milam', '333 Mills', '335 Mitchell', '337 Montague', '339 Montgomery',
  '341 Moore', '343 Morris', '345 Motley', '347 Nacogdoches', '349 Navarro',
  '351 Newton', '353 Nolan', '355 Nueces', '357 Ochiltree', '359 Oldham',
  '361 Orange', '363 Palo Pinto', '365 Panola', '367 Parker', '369 Parmer',
  '371 Pecos', '373 Polk', '375 Potter', '377 Presidio', '379 Rains',
  '381 Randall', '383 Reagan', '385 Real', '387 Red River', '389 Reeves',
  '391 Refugio', '393 Roberts', '395 Robertson', '397 Rockwall', '399 Runnels',
  '401 Rusk', '403 Sabine', '405 San Augustine', '407 San Jacinto',
  '409 San Patricio', '411 San Saba', '413 Schleicher', '415 Scurry',
  '417 Shackelford', '419 Shelby', '421 Sherman', '423 Smith', '425 Somervell',
  '427 Starr', '429 Stephens', '431 Sterling', '433 Stonewall', '435 Sutton',
  '437 Swisher', '439 Tarrant', '441 Taylor', '443 Terrell', '445 Terry',
  '447 Throckmorton', '449 Titus', '451 Tom Green', '453 Travis',
  '455 Trinity', '457 Tyler', '459 Upshur', '461 Upton', '463 Uvalde',
  '465 Val Verde', '467 Van Zandt', '469 Victoria', '471 Walker', '473 Waller',
  '475 Ward', '477 Washington', '479 Webb', '481 Wharton', '483 Wheeler',
  '485 Wichita', '487 Wilbarger', '489 Willacy', '491 Williamson',
  '493 Wilson', '495 Winkler', '497 Wise', '499 Wood', '501 Yoakum',
  '503 Young', '505 Zapata', '507 Zavala',
];
// dart format on

String bundledText() => File(countiesPath).readAsStringSync();

Map<String, Object?> bundledJson() =>
    jsonDecode(bundledText()) as Map<String, Object?>;

/// A county object for fixtures.
Map<String, Object?> county(
  String fips,
  String name, {
  String? district,
  Object? website = 'https://example-cad.org/',
  Object? phone = '(325) 247-3065',
  Object? address = '103 E. Sandstone St., Llano, TX 78643',
}) => {
  'fips': fips,
  'name': name,
  'appraisalDistrict': {
    'name': district ?? '$name Appraisal District',
    'website': website,
    'phone': phone,
    'address': address,
  },
  'sourceUrl':
      'https://comptroller.texas.gov/taxes/property-tax/county-directory/'
      '${name.toLowerCase().replaceAll(' ', '')}.php',
  'suggestedReportDue': null,
};

/// A valid directory document with [counties] (default: three counties);
/// [edit] may change it.
String directoryJson({
  List<Map<String, Object?>>? counties,
  void Function(Map<String, Object?> doc)? edit,
}) {
  final doc = <String, Object?>{
    'format': 1,
    'version': 1,
    'updated': '2026-11-30',
    'source': <String, Object?>{
      'name':
          'Texas Comptroller of Public Accounts, appraisal district directory',
      'url':
          'https://comptroller.texas.gov/taxes/property-tax/county-directory/',
      'retrievedOn': '2026-11-30',
    },
    'counties':
        counties ??
        [
          county('48123', 'DeWitt'),
          county('48299', 'Llano'),
          county('48301', 'Loving'),
        ],
  };
  edit?.call(doc);
  return jsonEncode(doc);
}

/// A directory with one county edited by [edit].
String withCounty(void Function(Map<String, Object?> county) edit) {
  final edited = county('48299', 'Llano');
  edit(edited);
  return directoryJson(counties: [county('48123', 'DeWitt'), edited]);
}

/// The fixture's Llano district, edited by [edit].
String withDistrict(void Function(Map<String, Object?> district) edit) =>
    withCounty((c) => edit(c['appraisalDistrict']! as Map<String, Object?>));

Matcher formatErrorWith(List<String> parts) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf([for (final part in parts) contains(part)]),
  ),
);

void main() {
  late CountyDirectory directory;
  setUpAll(() => directory = parseCountyDirectory(bundledText()));

  test('S02-1 AC1: the bundled file parses to 254 counties, version 1, with its source', () {
    expect(directory.counties, hasLength(254));
    expect(directory.version, 1);
    // The build date of the file in this commit.
    expect(directory.updated, DateTime.utc(2026, 11, 29));
    expect(
      directory.source.name,
      'Texas Comptroller of Public Accounts, appraisal district directory',
    );
    expect(
      directory.source.url,
      'https://comptroller.texas.gov/taxes/property-tax/county-directory/',
    );
    expect(directory.source.url, startsWith('https://comptroller.texas.gov/'));
    final raw = bundledJson()['source']! as Map<String, Object?>;
    expect(raw['retrievedOn'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(directory.source.retrievedOn.isAfter(directory.updated), isFalse);
  });

  test('S02-1 AC2: FIPS codes are the odd numbers 48001 to 48507 in file order, with the notes\' names', () {
    expect(notesCounties, hasLength(254));
    expect(directory.counties.map((c) => c.fips).toList(), [
      for (var n = 1; n <= 507; n += 2) '48${n.toString().padLeft(3, '0')}',
    ]);
    expect([
      for (final c in directory.counties) '${c.fips.substring(2)} ${c.name}',
    ], notesCounties);
  });

  test('S02-1 AC3: every county has a district name; missing contact fields are null', () {
    final placeholders = {'', 'n/a', 'na', 'none', 'unknown', 'tbd', '-'};
    final missing = <String>[];
    for (final raw
        in (bundledJson()['counties']! as List<Object?>)
            .cast<Map<String, Object?>>()) {
      final district = raw['appraisalDistrict']! as Map<String, Object?>;
      expect(district.keys.toSet(), {'name', 'website', 'phone', 'address'});
      final name = district['name'];
      expect(name, isA<String>(), reason: '${raw['fips']}');
      expect((name! as String).trim(), isNotEmpty, reason: '${raw['fips']}');
      for (final field in ['website', 'phone', 'address']) {
        final value = district[field];
        if (value == null) {
          missing.add('${raw['name']} (${raw['fips']}): $field');
          continue;
        }
        expect(value, isA<String>(), reason: '${raw['fips']} $field');
        expect(
          placeholders.contains((value as String).trim().toLowerCase()),
          isFalse,
          reason: '${raw['fips']} $field is "$value"',
        );
      }
    }
    // The handoff lists these.
    expect(missing, ['Motley (48345): website']);
    for (final c in directory.counties) {
      expect(c.sourceUrl, startsWith(comptrollerOrigin), reason: c.fips);
      expect(c.suggestedReportDue, isNull, reason: c.fips);
    }
  });

  test('S02-1 AC3: the parsed values are trimmed, single-spaced text', () {
    for (final c in directory.counties) {
      final d = c.appraisalDistrict;
      for (final value in [d.name, ?d.website, ?d.phone, ?d.address]) {
        expect(value, value.trim(), reason: c.fips);
        expect(value.contains('  '), isFalse, reason: c.fips);
      }
    }
  });

  group(
    'S02-1 AC5: malformed files throw a FormatException naming the county',
    () {
      test('S02-1 AC5: the valid fixture parses', () {
        expect(parseCountyDirectory(directoryJson()).counties, hasLength(3));
      });

      test('S02-1 AC5: a duplicate FIPS code', () {
        expect(
          () => parseCountyDirectory(
            directoryJson(
              counties: [county('48299', 'Llano'), county('48299', 'Mason')],
            ),
          ),
          formatErrorWith(['48299', 'index 1', 'duplicate']),
        );
      });

      test('S02-1 AC5: an even code and a non-Texas code', () {
        expect(
          () => parseCountyDirectory(withCounty((c) => c['fips'] = '48002')),
          formatErrorWith(['48002']),
        );
        expect(
          () => parseCountyDirectory(withCounty((c) => c['fips'] = '47001')),
          formatErrorWith(['47001']),
        );
        for (final bad in ['48509', '48000', '4829', '48A01', '482990']) {
          expect(
            () => parseCountyDirectory(withCounty((c) => c['fips'] = bad)),
            formatErrorWith([bad]),
            reason: bad,
          );
        }
      });

      test('S02-1 AC5: a missing code names the index', () {
        expect(
          () => parseCountyDirectory(withCounty((c) => c.remove('fips'))),
          formatErrorWith(['index 1']),
        );
        expect(
          () => parseCountyDirectory(withCounty((c) => c['fips'] = 48299)),
          formatErrorWith(['index 1']),
        );
      });

      test('S02-1 AC5: an empty, padded or duplicate name', () {
        for (final bad in ['', '   ', ' Llano', 'Llano ', 'San  Saba']) {
          expect(
            () => parseCountyDirectory(withCounty((c) => c['name'] = bad)),
            formatErrorWith(['48299', 'name']),
            reason: '"$bad"',
          );
        }
        expect(
          () => parseCountyDirectory(
            directoryJson(
              counties: [county('48123', 'DeWitt'), county('48299', 'Dewitt')],
            ),
          ),
          formatErrorWith(['48299', 'duplicate name']),
        );
      });

      test('S02-1 AC5: an empty district name', () {
        expect(
          () => parseCountyDirectory(withDistrict((d) => d['name'] = '')),
          formatErrorWith(['48299', 'appraisalDistrict.name']),
        );
        expect(
          () => parseCountyDirectory(withDistrict((d) => d.remove('name'))),
          formatErrorWith(['48299', 'appraisalDistrict.name']),
        );
      });

      test(
        'S02-1 AC5: a website that isn\'t http:// or https://, or has a space',
        () {
          for (final bad in [
            'www.llanocad.net',
            'ftp://llanocad.net',
            'http://www.llano cad.net',
            'https://llanocad.net/ tax',
            '',
            'N/A',
          ]) {
            expect(
              () =>
                  parseCountyDirectory(withDistrict((d) => d['website'] = bad)),
              formatErrorWith(['48299', 'website']),
              reason: '"$bad"',
            );
          }
          for (final ok in [
            'http://www.llanocad.net',
            'https://llanocad.net/',
          ]) {
            expect(
              parseCountyDirectory(withDistrict((d) => d['website'] = ok))
                  .byFips('48299')!
                  .appraisalDistrict
                  .website,
              ok,
            );
          }
        },
      );

      test('S02-1 AC5: a phone not matching (ddd) ddd-dddd with an optional extension', () {
        for (final bad in [
          '325-247-3065',
          '(325)247-3065',
          '(325) 247-306',
          '(325) 247-3065 x12',
          '(325) 247-3065 ext. ',
          '(325) 247-3065 ext. 123456',
          '',
          'N/A',
        ]) {
          expect(
            () => parseCountyDirectory(withDistrict((d) => d['phone'] = bad)),
            formatErrorWith(['48299', 'phone']),
            reason: '"$bad"',
          );
        }
        for (final ok in [
          '(325) 247-3065',
          '(325) 247-3065 ext. 1',
          '(325) 247-3065 ext. 12345',
        ]) {
          expect(
            parseCountyDirectory(withDistrict((d) => d['phone'] = ok))
                .byFips('48299')!
                .appraisalDistrict
                .phone,
            ok,
          );
        }
      });

      test('S02-1 AC5: an empty address', () {
        for (final bad in ['', '  ', 'N/A']) {
          expect(
            () => parseCountyDirectory(withDistrict((d) => d['address'] = bad)),
            formatErrorWith(['48299', 'address']),
            reason: '"$bad"',
          );
        }
        final noValues = parseCountyDirectory(
          withDistrict((d) {
            d['website'] = null;
            d['phone'] = null;
            d['address'] = null;
          }),
        ).byFips('48299')!.appraisalDistrict;
        expect(noValues.website, isNull);
        expect(noValues.phone, isNull);
        expect(noValues.address, isNull);
      });

      test('S02-1 AC5: a source URL outside the Comptroller, or a retrievedOn that isn\'t a real date', () {
        for (final bad in [
          'https://example.com/county-directory/',
          'http://comptroller.texas.gov/taxes/property-tax/county-directory/',
          'https://comptroller.texas.gov.example.com/',
        ]) {
          expect(
            () => parseCountyDirectory(
              directoryJson(
                edit: (doc) =>
                    (doc['source']! as Map<String, Object?>)['url'] = bad,
              ),
            ),
            formatErrorWith(['source', 'url']),
            reason: bad,
          );
        }
        for (final bad in ['2026-13-45', '2026-02-30', '30/11/2026', '']) {
          expect(
            () => parseCountyDirectory(
              directoryJson(
                edit: (doc) =>
                    (doc['source']! as Map<String, Object?>)['retrievedOn'] =
                        bad,
              ),
            ),
            formatErrorWith(['source', 'retrievedOn']),
            reason: bad,
          );
        }
        expect(
          () => parseCountyDirectory(
            directoryJson(
              edit: (doc) =>
                  (doc['source']! as Map<String, Object?>)['retrievedOn'] =
                      '2026-12-01',
            ),
          ),
          formatErrorWith(['retrievedOn', 'no later than']),
        );
        expect(
          () => parseCountyDirectory(
            withCounty((c) => c['sourceUrl'] = 'https://example.com/llano.php'),
          ),
          formatErrorWith(['48299', 'sourceUrl']),
        );
      });

      test('S02-1 AC5: a suggestedReportDue of (2, 30) or (13, 1)', () {
        for (final (month, day) in [(2, 30), (13, 1), (4, 31), (1, 0)]) {
          expect(
            () => parseCountyDirectory(
              withCounty(
                (c) => c['suggestedReportDue'] = {'month': month, 'day': day},
              ),
            ),
            formatErrorWith(['48299', 'suggestedReportDue']),
            reason: '($month, $day)',
          );
        }
        expect(
          parseCountyDirectory(
            withCounty(
              (c) => c['suggestedReportDue'] = {'month': 2, 'day': 29},
            ),
          ).byFips('48299')!.suggestedReportDue,
          MonthDay(2, 29),
        );
      });

      test('S02-1 AC5: top-level problems', () {
        expect(() => parseCountyDirectory('not json'), throwsFormatException);
        expect(() => parseCountyDirectory('[]'), throwsFormatException);
        for (final edit in <void Function(Map<String, Object?>)>[
          (doc) => doc['version'] = 0,
          (doc) => doc['updated'] = '2026-13-45',
          (doc) => doc['source'] = 'Comptroller',
          (doc) => doc['counties'] = null,
          (doc) => doc['counties'] = [null],
        ]) {
          expect(
            () => parseCountyDirectory(directoryJson(edit: edit)),
            throwsFormatException,
          );
        }
      });
    },
  );

  group('S02-1 AC6: search', () {
    List<String> names(String text) =>
        directory.search(text).map((c) => c.name).toList();

    test('S02-1 AC6: "san" gives the four San counties', () {
      expect(names('san'), [
        'San Augustine',
        'San Jacinto',
        'San Patricio',
        'San Saba',
      ]);
    });

    test('S02-1 AC6: "hogg" matches the start of a later word', () {
      expect(names('hogg'), ['Jim Hogg']);
    });

    test('S02-1 AC6: " Llano county " ignores case, spaces and "county"', () {
      expect(names(' Llano county '), ['Llano']);
      expect(names('LLANO COUNTY'), ['Llano']);
    });

    test('S02-1 AC6: "" gives all 254, sorted by name case-insensitively', () {
      final all = names('');
      expect(all, hasLength(254));
      final sorted = [...all]
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      expect(all, sorted);
      expect(all.indexOf('El Paso'), lessThan(all.indexOf('Ellis')));
      expect(all.indexOf('La Salle'), lessThan(all.indexOf('Lamar')));
      expect(all.indexOf('Maverick'), lessThan(all.indexOf('McCulloch')));
      expect(all.first, 'Anderson');
      expect(all.last, 'Zavala');
    });

    test('S02-1 AC6: only word starts match, and multi-word text works', () {
      expect(names('lano'), isEmpty);
      expect(names('jim'), ['Jim Hogg', 'Jim Wells']);
      expect(names('jim w'), ['Jim Wells']);
      expect(names('smith'), ['Deaf Smith', 'Smith']);
      expect(names('dew'), ['DeWitt']);
      expect(names('   '), hasLength(254));
    });
  });

  test(
    'D02-1: Terrell\'s mailing address keeps the ", " after the P.O. box',
    () {
      expect(
        directory.byFips('48443')!.appraisalDistrict.address,
        'P.O. Box 747, Sanderson, TX 79848-0747',
      );
      // No address runs two of the page's lines together.
      for (final c in directory.counties) {
        final address = c.appraisalDistrict.address;
        if (address == null) continue;
        expect(
          RegExp(r'Box \d+ [A-Za-z]').hasMatch(address),
          isFalse,
          reason: '${c.name}: $address',
        );
      }
    },
  );

  test('S02-1 AC7: matchCounty, byFips and displayName', () {
    expect(directory.matchCounty('llano county')?.fips, '48299');
    expect(directory.matchCounty('Llano')?.fips, '48299');
    expect(directory.matchCounty('LLANO COUNTY ')?.fips, '48299');
    expect(directory.matchCounty('Dewitt')?.name, 'DeWitt');
    expect(directory.matchCounty('Llano Co.'), isNull);
    expect(directory.matchCounty('Lla'), isNull);
    expect(directory.matchCounty(''), isNull);
    expect(directory.byFips('48299')?.name, 'Llano');
    expect(directory.byFips('48298'), isNull);
    expect(directory.byFips('99999'), isNull);
    expect(directory.byFips('48299')!.displayName, 'Llano County');
    expect(directory.matchCounty('dewitt')!.displayName, 'DeWitt County');
  });
}
