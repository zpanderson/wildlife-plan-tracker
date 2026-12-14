// S07-5 (notes): the one provider of a property's listed species: the
// file's `listed` for a species with no row, else the row's, following
// the rows as they change.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';

import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

void main() {
  Future<PropertySpeciesList> listOf(
    ProviderContainer container,
    String propertyId,
  ) async {
    for (var i = 0; i < 100; i++) {
      final value = container.read(propertySpeciesListProvider(propertyId));
      if (value.hasError) fail('${value.error}');
      if (value.hasValue) return value.requireValue;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('the list never loaded');
  }

  test("S07-5 notes: the listed set is the file's for a species with no "
      "row, else the row's, and follows the rows", () async {
    final app = TestApp();
    final repository = TestSpeciesRepository(app);
    final ranch = (await app.addProperty('Home Ranch')).id;
    final other = (await app.addProperty('Hilltop Ranch')).id;
    final container = ProviderContainer(
      overrides: [...app.overrides, ...speciesOverrides(repository)],
    );
    addTearDown(container.dispose);
    for (final id in [ranch, other]) {
      final keep = container.listen(propertySpeciesListProvider(id), (_, _) {});
      addTearDown(keep.close);
    }

    expect((await listOf(container, ranch)).listedCount, 6);
    await repository.setListed(ranch, 'mule_deer', listed: true);
    await repository.setListed(ranch, 'coyote', listed: false);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final list = await listOf(container, ranch);
    expect(list.isListed('mule_deer'), isTrue);
    expect(list.isListed('coyote'), isFalse);
    expect(list.listedCount, 6);
    // Another property's list is its own.
    final otherList = await listOf(container, other);
    expect(otherList.isListed('coyote'), isTrue);
    expect(otherList.isListed('mule_deer'), isFalse);
  });

  test("S07-5 AC9: the species file that can't be read makes the list an "
      'error', () async {
    final app = TestApp(speciesCatalog: () => throw const FormatException());
    final ranch = (await app.addProperty('Home Ranch')).id;
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(container.dispose);
    final keep = container.listen(
      propertySpeciesListProvider(ranch),
      (_, _) {},
    );
    addTearDown(keep.close);
    for (var i = 0; i < 100; i++) {
      if (container.read(propertySpeciesListProvider(ranch)).hasError) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('the list never failed');
  });
}
