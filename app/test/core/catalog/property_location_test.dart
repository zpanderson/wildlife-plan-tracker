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

  PropertyLocation pick(PropertyLocation from, String fips) =>
      from.pickCounty(directory.byFips(fips)!);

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
    final cleared = pick(
      const PropertyLocation().chooseEcoregion(edwards),
      '48299',
    ).clearCounty();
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

  // Changed on 2026-11-29 (Q81): a county suggests nothing, even when the
  // fixture lists its ecoregions.
  test('S02-6 AC7: picking, changing or clearing a county keeps the ecoregion as it is', () {
    expect(data.ecoregionsForCounty('48299'), isNotEmpty);
    expect(pick(const PropertyLocation(), '48299').ecoregionKey, isNull);
    final onSouth = const PropertyLocation().chooseEcoregion(southTexas);
    for (final fips in ['48299', '48453', loving.fips]) {
      final picked = pick(onSouth, fips);
      expect(picked.ecoregionKey, 'south_texas_plains', reason: fips);
      expect(picked.ecoregion, 'South Texas Plains', reason: fips);
      expect(picked.clearCounty().ecoregionKey, 'south_texas_plains');
    }
    final changed = pick(pick(onSouth, '48299'), '48453');
    expect(changed.ecoregionKey, 'south_texas_plains');
    const freeText = PropertyLocation(ecoregion: 'Hill Country');
    expect(pick(freeText, '48299').ecoregion, 'Hill Country');
    expect(pick(freeText, '48299').ecoregionKey, isNull);
  });

  test('S02-6 AC7 AC8: the only ecoregion helper is for unmatched text; none compares with the county', () {
    for (final ecoregion in [edwards, blackland, southTexas]) {
      for (final fips in ['48299', '48453', llano.fips, travis.fips]) {
        final location = pick(
          const PropertyLocation(),
          fips,
        ).chooseEcoregion(ecoregion);
        expect(ecoregionHelper(location, data: data), isNull);
        expect(ecoregionHelper(location), isNull);
      }
    }
    expect(
      ecoregionHelper(const PropertyLocation(ecoregion: 'Hill Country')),
      'Saved as "Hill Country". Choose an ecoregion from the list.',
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

  test('S02-6 D02-8: a saved key the data has takes the data\'s current name; a matching name is unchanged', () {
    const renamed = PropertyLocation(
      county: 'Llano County',
      ecoregion: 'Edwards Plateau (old name)',
      ecoregionKey: 'edwards_plateau',
    );
    final matched = renamed.matchEcoregionText(data);
    expect(matched.ecoregionKey, 'edwards_plateau');
    expect(matched.ecoregion, 'Edwards Plateau');
    expect(matched.county, 'Llano County');
    expect(matched.isUnmatchedIn(data), isFalse);

    // A key with no saved name gets the name too.
    const nameless = PropertyLocation(ecoregionKey: 'edwards_plateau');
    expect(nameless.matchEcoregionText(data).ecoregion, 'Edwards Plateau');

    // Already the data's name: the same location comes back.
    const current = PropertyLocation(
      ecoregion: 'Edwards Plateau',
      ecoregionKey: 'edwards_plateau',
    );
    expect(identical(current.matchEcoregionText(data), current), isTrue);

    // A key the data doesn't have is still matched by name or kept (D02-5).
    const unknown = PropertyLocation(
      ecoregion: 'Llano Uplift',
      ecoregionKey: 'llano_uplift',
    );
    expect(unknown.matchEcoregionText(data), unknown);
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
