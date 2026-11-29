// S02-6: the county, district and ecoregion rules behind the pickers,
// with fixture ecoregion data.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/property_location.dart';

import '../../support/fixture_ecoregions.dart';

void main() {
  final directory = diskCountyDirectory();
  final data = fixtureEcoregionData();
  final llano = directory.byFips('48299')!;
  final travis = directory.byFips('48453')!;
  final loving = directory.byFips('48301')!;
  final motley = directory.byFips('48345')!;
  final edwards = data.byKey('edwards_plateau')!;
  final blackland = data.byKey('blackland_prairies')!;
  final southTexas = data.byKey('south_texas_plains')!;

  PropertyLocation pick(PropertyLocation from, String fips) => from.pickCounty(
    directory.byFips(fips)!,
    countyEcoregions: data.ecoregionsForCounty(fips),
  );

  test(
    'S02-6 AC2 AC4: picking a county fills in its name, FIPS code and district',
    () {
      final picked = pick(const PropertyLocation(), '48299');
      expect(picked.county, 'Llano County');
      expect(picked.countyFips, '48299');
      expect(picked.district, 'Llano Appraisal District');
      expect(picked.districtWebsite, llano.appraisalDistrict.website);
      expect(picked.districtPhone, llano.appraisalDistrict.phone);
      expect(picked.districtAddress, llano.appraisalDistrict.address);
      final m = pick(const PropertyLocation(), motley.fips);
      expect(m.districtWebsite, isNull);
    },
  );

  test('S02-6 AC2: picking the same county again changes nothing', () {
    final picked = pick(
      const PropertyLocation(),
      '48299',
    ).chooseEcoregion(blackland);
    expect(pick(picked, '48299'), picked);
  });

  test('S02-6 AC3: clearing the county clears the district and keeps the ecoregion', () {
    final cleared = pick(const PropertyLocation(), '48299').clearCounty();
    expect(
      cleared,
      const PropertyLocation(
        ecoregion: 'Edwards Plateau',
        ecoregionKey: 'edwards_plateau',
      ),
    );
  });

  test(
    'S02-6 AC5: Sprint 1 county text is replaced, with the district, by a pick',
    () {
      const old = PropertyLocation(county: 'llano', district: 'Llano CAD');
      expect(old.hasUnpickedCounty, isTrue);
      final picked = pick(old, '48299');
      expect(picked.hasUnpickedCounty, isFalse);
      expect(picked.district, 'Llano Appraisal District');
    },
  );

  test('S02-6 AC7: one ecoregion is set; several keep a matching choice or clear it; none leaves it', () {
    expect(
      pick(const PropertyLocation(), '48299').ecoregionKey,
      'edwards_plateau',
    );
    final onEdwards = const PropertyLocation().chooseEcoregion(edwards);
    expect(pick(onEdwards, '48453').ecoregionKey, 'edwards_plateau');
    final onSouth = const PropertyLocation().chooseEcoregion(southTexas);
    final travisPicked = pick(onSouth, '48453');
    expect(travisPicked.ecoregionKey, isNull);
    expect(travisPicked.ecoregion, isNull);
    expect(pick(onSouth, loving.fips).ecoregionKey, 'south_texas_plains');
    const freeText = PropertyLocation(ecoregion: 'Hill Country');
    expect(pick(freeText, loving.fips).ecoregion, 'Hill Country');
    expect(pick(freeText, '48299').ecoregionKey, 'edwards_plateau');
  });

  test('S02-6 AC7 AC8: the ecoregion helper', () {
    final llanoPicked = pick(const PropertyLocation(), '48299');
    expect(
      ecoregionHelper(
        llanoPicked,
        county: 'Llano County',
        countyEcoregions: data.ecoregionsForCounty(llano.fips),
      ),
      'Suggested for Llano County',
    );
    final travisSouth = pick(
      const PropertyLocation(),
      travis.fips,
    ).chooseEcoregion(southTexas);
    expect(
      ecoregionHelper(
        travisSouth,
        county: 'Travis County',
        countyEcoregions: data.ecoregionsForCounty(travis.fips),
      ),
      "Not one of Travis County's ecoregions in TPWD's list.",
    );
    final travisEdwards = travisSouth.chooseEcoregion(edwards);
    expect(
      ecoregionHelper(
        travisEdwards,
        county: 'Travis County',
        countyEcoregions: data.ecoregionsForCounty(travis.fips),
      ),
      isNull,
    );
    expect(
      severalEcoregionsNote('Travis County'),
      'Travis County spans more than one ecoregion. Choose the one your plan '
      'follows.',
    );
  });

  test('S02-6 AC9: Sprint 1 ecoregion text matching a name is selected; other text stays, with its helper', () {
    final matched = const PropertyLocation(ecoregion: 'edwards plateau ')
        .matchEcoregionText(data);
    expect(matched.ecoregionKey, 'edwards_plateau');
    expect(matched.ecoregion, 'Edwards Plateau');
    const hill = PropertyLocation(ecoregion: 'Hill Country');
    expect(hill.matchEcoregionText(data), hill);
    expect(
      ecoregionHelper(hill),
      'Saved as "Hill Country". Choose an ecoregion from the list.',
    );
  });

  test('S02-6 AC2: the district source line', () {
    expect(
      districtSourceLine('Nov 30, 2026'),
      "From the Texas Comptroller's directory, retrieved Nov 30, 2026. The "
      "directory doesn't list the district's own name, so it is named after "
      'the county.',
    );
    expect(
      notInDirectory,
      'Not in the directory. Check with your appraisal district.',
    );
  });
}
