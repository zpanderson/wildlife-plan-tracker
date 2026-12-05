import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/providers.dart';
import '../../core/map/map_providers.dart';

/// Whether a map shows its offline banner (S03-8 AC8): the network check,
/// asked once when the map opens (S02-4), and the surface's reports of
/// tiles failing and loading again. Both maps mix it into their state, so
/// they decide alike (overview design 4.1, finding V5).
///
/// The map's state calls [checkNetwork] from `initState` and passes
/// [onTilesFailed] and [onTilesRecovered] to its `MapSurface`.
mixin MapNetworkWatch<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  /// The network check said the tile server can't be reached.
  var _offline = false;

  /// The surface said tiles failed to load.
  var _tilesFailing = false;

  /// A tile has loaded from the network since the tab opened, so a late
  /// "offline" from the network check is out of date (S03-32 AC10).
  var _tileLoaded = false;

  /// Whether the offline banner shows.
  bool get mapOffline => _offline || _tilesFailing;

  /// Asks the network check once whether the tile server answers (S02-4).
  Future<void> checkNetwork() async {
    try {
      // No check: the base layer and the network are the same whatever
      // property or view shows, so the answer is kept while the map is
      // mounted.
      final layers = await ref.read(baseLayersProvider.future);
      // No check: as above.
      final online = await ref
          .read(networkCheckProvider)
          .isOnline(layers.defaultLayer.origin);
      // An answer that comes after a tile has loaded from the network is
      // out of date: the tiles got through (S03-32 AC10).
      if (!mounted || online || _tileLoaded) return;
      setState(() => _offline = true);
    } on Object {
      // No banner from the check; the tiles still report failures.
    }
  }

  void onTilesFailed() {
    if (mounted) setState(() => _tilesFailing = true);
  }

  /// The first tile from the network since the tab opened, or the first
  /// after failures (S03-8 AC8).
  void onTilesRecovered() {
    if (!mounted) return;
    setState(() {
      _tileLoaded = true;
      _tilesFailing = false;
      _offline = false;
    });
  }
}
