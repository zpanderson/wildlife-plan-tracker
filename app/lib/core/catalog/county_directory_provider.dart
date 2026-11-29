import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'county_directory.dart';

/// Asset path of the bundled county directory (declared in `pubspec.yaml`).
const countyDirectoryAssetPath = 'assets/catalog/counties.json';

/// The bundled county directory (CAD-1), loaded once from the asset bundle.
///
/// It never retries: reading the same bundled asset again can't fix a parse
/// error, so a broken file becomes an `AsyncError` at once (D01-1).
final countyDirectoryProvider = FutureProvider<CountyDirectory>((ref) async {
  final json = await rootBundle.loadString(countyDirectoryAssetPath);
  return parseCountyDirectory(json);
}, retry: (_, _) => null);
