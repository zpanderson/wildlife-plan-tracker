// QA round 2 for S02-1: AC9 (district names built from the county's name,
// Q80) and AC4's re-check against the Comptroller's pages after D02-1's fix.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';

import 'county_directory_test.dart' show notesCounties;

void main() {
  final directory = parseCountyDirectory(
    File('assets/catalog/counties.json').readAsStringSync(),
  );

  test('QA S02-1 AC9: every district name is "<County> Appraisal District", built from the name in the notes\' FIPS list', () {
    expect(notesCounties, hasLength(254));
    expect(directory.counties, hasLength(254));
    for (final (i, county) in directory.counties.indexed) {
      final notesName = notesCounties[i].substring(4);
      expect(
        county.appraisalDistrict.name,
        '$notesName Appraisal District',
        reason: '${county.fips} ${county.name}',
      );
    }
    for (final (fips, name) in [
      ('48299', 'Llano Appraisal District'),
      ('48123', 'DeWitt Appraisal District'),
      ('48141', 'El Paso Appraisal District'),
      ('48127', 'Dimmit Appraisal District'),
      ('48283', 'La Salle Appraisal District'),
      ('48307', 'McCulloch Appraisal District'),
    ]) {
      expect(directory.byFips(fips)!.appraisalDistrict.name, name);
    }
  });

  test('QA S02-1 AC9: counties that share an office each keep their own built name for the same office', () {
    for (final (a, b) in [('48375', '48381'), ('48153', '48345')]) {
      final first = directory.byFips(a)!;
      final second = directory.byFips(b)!;
      expect(first.appraisalDistrict.name, '${first.name} Appraisal District');
      expect(
        second.appraisalDistrict.name,
        '${second.name} Appraisal District',
      );
      expect(first.appraisalDistrict.phone, second.appraisalDistrict.phone);
      expect(first.appraisalDistrict.address, second.appraisalDistrict.address);
    }
    // No district carries a name of its own ("Central", "CAD", "County").
    for (final county in directory.counties) {
      final name = county.appraisalDistrict.name;
      expect(name, isNot(contains('Central')), reason: name);
      expect(name, isNot(contains('CAD')), reason: name);
      expect(name, isNot(contains('County')), reason: name);
      expect(name.toLowerCase(), isNot(contains('official')), reason: name);
    }
  });

  test('QA S02-1 AC4: the 14 counties re-checked against the Comptroller\'s pages on 2026-11-29 at 21:09 UTC keep those values', () {
    // (fips, website, phone, mailing address), read from each page's
    // district column by QA's own script; names follow AC9.
    const checked = [
      (
        '48299',
        'http://www.llanocad.net',
        '(325) 247-3065',
        '103 E. Sandstone St., Llano, TX 78643-2039',
      ),
      (
        '48201',
        'http://www.hcad.org/',
        '(713) 957-7800',
        'P.O. Box 924208, Houston, TX 77292-4208',
      ),
      (
        '48301',
        'http://www.lovingcad.org',
        '(432) 377-2201',
        'P.O. Box 352, Mentone, TX 79754-0352',
      ),
      (
        '48141',
        'http://www.epcad.org/',
        '(915) 780-2131',
        '5801 Trowbridge Dr., El Paso, TX 79925-3345',
      ),
      (
        '48123',
        'http://www.dewittcad.org/',
        '(361) 275-5753',
        '103 E. Bailey St., Cuero, TX 77954-2400',
      ),
      (
        '48443',
        'http://www.terrellcad.org/',
        '(432) 345-2251',
        'P.O. Box 747, Sanderson, TX 79848-0747',
      ),
      (
        '48127',
        'http://www.dimmit-cad.org/',
        '(830) 876-3420',
        '203 W Houston St., Carrizo Springs, TX 78834',
      ),
      (
        '48375',
        'http://www.prad.org/',
        '(806) 358-1601',
        'P.O. Box 7190, Amarillo, TX 79114-7190',
      ),
      (
        '48381',
        'http://www.prad.org/',
        '(806) 358-1601',
        'P.O. Box 7190, Amarillo, TX 79114-7190',
      ),
      (
        '48153',
        'http://www.floydcad.org',
        '(806) 983-5256',
        'P.O. Box 249, Floydada, TX 79235-0249',
      ),
      (
        '48345',
        null,
        '(806) 983-5256',
        'P.O. Box 249, Floydada, TX 79235-0249',
      ),
      (
        '48337',
        'https://iswdataclient.azurewebsites.net/webindex.aspx?dbkey=montaguecad&time=202105131421006',
        '(940) 894-6011',
        'P.O. Box 121, Montague, TX 76251-0121',
      ),
      (
        '48363',
        'https://azurefrontdoor-gwbqhvc2fyhaghgf.z01.azurefd.net/webindex.aspx?dbkey=PALOPINTOCAD',
        '(940) 659-1281',
        'P.O. Box 250, Palo Pinto, TX 76484-0250',
      ),
      (
        '48403',
        'https://www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD',
        '(409) 787-2777',
        'P.O. Box 137, Hemphill, TX 75948-0137',
      ),
    ];
    for (final (fips, website, phone, address) in checked) {
      final county = directory.byFips(fips)!;
      final district = county.appraisalDistrict;
      expect(district.name, '${county.name} Appraisal District', reason: fips);
      expect(district.website, website, reason: fips);
      expect(district.phone, phone, reason: fips);
      expect(district.address, address, reason: fips);
    }
    // Dimmit: spelled as its page's heading, at the directory's dimmitt.php.
    expect(directory.byFips('48127')!.name, 'Dimmit');
  });
}
