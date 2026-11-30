import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'references.dart';

/// Asset path of the bundled references (declared in `pubspec.yaml`).
const referencesAssetPath = 'assets/catalog/references.json';

/// The sources advice cites (S02-19), loaded once from the asset bundle.
///
/// It never retries: reading the same bundled asset again can't fix a
/// parse error, so a broken file becomes an `AsyncError` at once (D01-1).
/// Advice shown meanwhile, or after a failure, has no link.
final referencesProvider = FutureProvider<References>(
  (ref) async =>
      parseReferences(await rootBundle.loadString(referencesAssetPath)),
  retry: (_, _) => null,
);
