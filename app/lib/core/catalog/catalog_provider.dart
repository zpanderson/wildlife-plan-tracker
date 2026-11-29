import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'catalog.dart';

/// Asset path of the bundled starter catalog (declared in `pubspec.yaml`).
const catalogAssetPath = 'assets/catalog/practices.json';

/// The starter practice catalog, loaded once from the app's asset bundle.
///
/// It never retries: reading the same bundled asset again can't fix a parse
/// error, so a broken catalog becomes an `AsyncError` at once (D01-1).
final catalogProvider = FutureProvider<Catalog>(
  (ref) async {
    final json = await rootBundle.loadString(catalogAssetPath);
    return parseCatalog(json);
  },
  retry: (_, _) => null,
);
