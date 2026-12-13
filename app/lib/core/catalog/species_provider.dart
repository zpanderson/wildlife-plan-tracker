import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'species.dart';

/// Asset path of the bundled species file (declared in `pubspec.yaml` with
/// the whole catalog folder).
const speciesAssetPath = 'assets/catalog/species.json';

/// The species file (S07-2 AC6), loaded once from the asset bundle.
///
/// It never retries: reading the same bundled asset again can't fix a
/// parse error, so a broken or newer-format file becomes an `AsyncError`
/// at once (D01-1), and the screens that need it say
/// [speciesListLoadFailedMessage].
final speciesCatalogProvider = FutureProvider<SpeciesCatalog>(
  (ref) async =>
      parseSpeciesCatalog(await rootBundle.loadString(speciesAssetPath)),
  retry: (_, _) => null,
);
