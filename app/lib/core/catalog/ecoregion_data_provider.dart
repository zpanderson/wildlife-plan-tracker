import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'county_directory_provider.dart';
import 'ecoregion_data.dart';

/// Asset path of the bundled ecoregion data (declared in `pubspec.yaml`).
const ecoregionDataAssetPath = 'assets/catalog/ecoregions.json';

/// TPWD's ecoregions, each county's ecoregions and minimum acreage (CAD-3),
/// loaded once from the asset bundle and checked against S02-1's county
/// codes.
///
/// It never retries: reading the same bundled asset again can't fix a parse
/// error, so a broken file becomes an `AsyncError` at once (D01-1).
final ecoregionDataProvider = FutureProvider<EcoregionData>((ref) async {
  final directory = await ref.watch(countyDirectoryProvider.future);
  final json = await rootBundle.loadString(ecoregionDataAssetPath);
  return parseEcoregionData(
    json,
    knownFips: [for (final county in directory.counties) county.fips],
  );
}, retry: (_, _) => null);
