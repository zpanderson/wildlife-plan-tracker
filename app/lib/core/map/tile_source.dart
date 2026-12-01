// Where the map's imagery tiles come from (M7, D20). The app's tile store
// implements it; widget tests use a fake that serves a blank tile and makes
// no network request. Pure Dart.
import 'dart:typed_data';

import 'base_layer.dart';

/// Whether getting a tile needed the network, and how that went.
enum TileFetch {
  /// The tile came from the store; nothing was asked of the server.
  notTried,

  /// The server answered: with the tile, or that it has none there.
  succeeded,

  /// The server couldn't be reached or gave no usable tile (S03-8 AC8).
  failed,
}

/// A tile's image bytes, or none to show (blank), and how it was got.
final class TileResult {
  const TileResult(this.bytes, this.fetch);

  /// A tile from the store, with no request.
  const TileResult.stored(Uint8List this.bytes) : fetch = TileFetch.notTried;

  /// No tile, and the server couldn't give one.
  const TileResult.failed() : bytes = null, fetch = TileFetch.failed;

  /// The image (PNG or JPEG), or null for a blank tile.
  final Uint8List? bytes;
  final TileFetch fetch;
}

/// Gives the map its tiles, by layer, zoom, x and y.
abstract interface class TileSource {
  /// The tile [z]/[x]/[y] of [layer]. Never throws: a tile that can't be
  /// got is a blank result with [TileFetch.failed].
  Future<TileResult> tile(BaseLayer layer, int z, int x, int y);
}

/// What Property details shows and clears (S03-8 AC13): the imagery saved
/// on this phone, for every property.
abstract interface class SavedImagery {
  /// The bytes the saved tiles take.
  Future<int> sizeBytes();

  /// Deletes every saved tile. Map features aren't affected.
  Future<void> clear();
}

/// A 1×1 transparent PNG: a blank tile.
final transparentTile = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);
