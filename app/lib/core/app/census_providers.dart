import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/species_provider.dart';
import '../data/census_mappers.dart';
import '../data/providers.dart';
import '../data/watch_providers.dart';
import '../domain/census/species.dart';
import '../domain/census/species_list.dart';

/// Property [propertyId]'s `property_species` rows (S07-4 AC10) as the
/// species rules read them, emitted again on each change.
final propertySpeciesRowsProvider = StreamProvider.autoDispose
    .family<List<PropertySpeciesChoice>, String>(
      (ref, propertyId) => ref
          .watch(propertySpeciesRepositoryProvider)
          .watchSpeciesFor(propertyId)
          .map(
            (rows) => [for (final row in rows) row.toPropertySpeciesChoice()],
          ),
      retry: noRetry,
    );

/// Property [propertyId]'s species list (S07-5; CEN-7, D59): the species
/// file with the property's rows applied. The one place the listed set is
/// worked out: a species with no row is listed when the file says so,
/// else as its row says (`listedSpecies`). Property details' "Species"
/// row, the "Species" screen and the forms' species picker read it.
///
/// An error when the species file or the rows can't be read; the screens
/// say "The species list couldn't be loaded." for either.
final propertySpeciesListProvider = Provider.autoDispose
    .family<AsyncValue<PropertySpeciesList>, String>((ref, propertyId) {
      final catalog = ref.watch(speciesCatalogProvider);
      final rows = ref.watch(propertySpeciesRowsProvider(propertyId));
      if (catalog case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (rows case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!catalog.hasValue || !rows.hasValue) return const AsyncLoading();
      return AsyncData(
        PropertySpeciesList.of(catalog.requireValue, rows.requireValue),
      );
    });
