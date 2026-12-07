import 'package:drift/drift.dart';

import 'common.dart';
import 'map_features.dart';
import 'properties.dart';

/// Where a map feature was over time (MAP-15 to MAP-18; S05-1, D35; map
/// history design 6.2): each row says "from this date, this shape" or
/// "from this date, not there", and no date means from the beginning.
///
/// The placement made with its feature, and the one the schema 5 upgrade
/// made for each feature, has the id `firstPlacementId(featureId)` (D1,
/// D9); every later row is a UUID v4. There is no UNIQUE constraint (D8).
///
/// `effective_from` and `geometry` are each their own merge field, so the
/// CHECKs never join them (D8): one phone can fix a place's shape while
/// another changes its date. Both are plain text with no converter, read
/// tolerantly (D16). `map_features.geometry` is a derived copy of the
/// latest placement that has a shape (D36, D7). The names are permanent
/// (D6).
@TableIndex(name: 'map_feature_placements_property', columns: {#propertyId})
@TableIndex(name: 'map_feature_placements_feature', columns: {#mapFeatureId})
class MapFeaturePlacements extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get mapFeatureId => text().references(MapFeatures, #id)();

  /// The first day the row holds, a work date `YYYY-MM-DD` (D2), or null
  /// for "from the beginning".
  TextColumn get effectiveFrom => text().nullable()();

  /// The shape from that day, as GeoJSON in D15's written form, or null
  /// for "not there from this date".
  TextColumn get geometry => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (effective_from IS NULL OR effective_from GLOB '
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (geometry IS NULL OR json_valid(geometry))',
  ];
}
