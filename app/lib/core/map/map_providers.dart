import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/providers.dart';
import '../data/repositories/map_feature_repository.dart';
import '../data/watch_providers.dart';
import '../domain/map/boundary.dart';
import '../domain/map/symbol_library.dart';
import 'base_layer.dart';
import 'tile_source.dart';
import 'tile_store.dart';

/// Asset path of the imagery layers (declared in `pubspec.yaml`, M8).
const baseLayerAssetPath = 'assets/map/base_layer.json';

/// The imagery layers, loaded once from the asset bundle (S03-8 AC7). The
/// first is the one every map uses. It never retries: reading the same
/// bundled file again can't fix a parse error.
final baseLayersProvider = FutureProvider<BaseLayers>(
  (ref) async =>
      parseBaseLayers(await rootBundle.loadString(baseLayerAssetPath)),
  retry: (_, _) => null,
);

/// The app's tile store, under the app support folder (M7, D20). Created
/// when the map, Property details or start-up first needs it.
final tileStoreProvider = Provider<TileStore>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return TileStore(
    client: client,
    supportFolder: getApplicationSupportDirectory,
    clock: ref.watch(clockProvider),
  );
});

/// Where the map's tiles come from: the tile store. Widget tests of the
/// real surface override it with a fake that serves a blank tile and makes
/// no network request (S03-8 AC7).
final tileSourceProvider = Provider<TileSource>(
  (ref) => ref.watch(tileStoreProvider),
);

/// The property's boundary (S03-7 AC6): the map draws it, and Property
/// details saves the imagery over it (S03-28).
final mapBoundaryProvider = StreamProvider.autoDispose
    .family<BoundaryReading, String>(
      (ref, propertyId) =>
          ref.watch(propertyRepositoryProvider).watchBoundary(propertyId),
      retry: noRetry,
    );

/// Every map feature of the property with this id, deleted ones included,
/// so the entry form can name a deleted feature an entry is linked to
/// (S03-10 AC8), and the lists of places to choose (S15-6).
final propertyMapFeaturesProvider = StreamProvider.autoDispose
    .family<List<StoredMapFeature>, String>(
      (ref, propertyId) => ref
          .watch(mapFeatureRepositoryProvider)
          .watchForProperty(propertyId, includeDeleted: true),
      retry: noRetry,
    );

/// The saved imagery Property details shows and clears (S03-8 AC13).
/// Widget tests override it with a fake.
final savedImageryProvider = Provider<SavedImagery>(
  (ref) => ref.watch(tileStoreProvider),
);

/// Property [propertyId]'s own map icons (S04-9, O31; design 4.6), read
/// from the database and emitted again on each change. The map waits for
/// them (`MapView`); other screens read [symbolChoicesOrDefaultsProvider].
final symbolChoicesProvider = StreamProvider.autoDispose
    .family<SymbolChoices, String>(
      (ref, propertyId) =>
          ref.watch(mapSymbolChoiceRepositoryProvider).watchChoices(propertyId),
      retry: noRetry,
    );

/// [symbolChoicesProvider]'s choices, or every default while they load or
/// if they can't be read: the feature form, the feature sheet, the log's
/// location picker and "Place on map" draw with it and wait for nothing
/// (S04-9 notes).
final symbolChoicesOrDefaultsProvider = Provider.autoDispose
    .family<SymbolChoices, String>(
      (ref, propertyId) =>
          ref.watch(symbolChoicesProvider(propertyId)).value ??
          SymbolChoices.none,
    );
