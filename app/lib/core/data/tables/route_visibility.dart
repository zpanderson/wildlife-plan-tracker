import 'package:drift/drift.dart';

import 'common.dart';
import 'map_features.dart';
import 'properties.dart';

/// A spotlight route's visible acres, by date (CEN-3; S07-1, D61; census
/// design 6.2): each row says "from this date (or from the beginning),
/// these visible acres", entered or worked out from visibility readings.
///
/// The route's first row has the id `firstRouteVisibilityId(featureId)`
/// (D1, as D35's placements); every later row is a UUID v4. There is no
/// UNIQUE constraint (D8). `{visible_acres, readings, route_miles}` is one
/// merge group, so a measurement merges whole; `effective_from` is its own
/// field, as a placement's date is. `readings` is a JSON list of `[left,
/// right]` yards, read tolerantly (D16). Each number column states its type
/// and its widest range in one CHECK (D63). The names are permanent (D6).
@DataClassName('RouteVisibilityRow')
@TableIndex(name: 'route_visibility_feature', columns: {#mapFeatureId})
class RouteVisibility extends Table with CommonColumns {
  @override
  String get tableName => 'route_visibility';

  TextColumn get propertyId => text().references(Properties, #id)();

  /// The route, a line.
  TextColumn get mapFeatureId => text().references(MapFeatures, #id)();

  /// The first day the row holds, a work date `YYYY-MM-DD` (D2), or null
  /// for "from the beginning".
  TextColumn get effectiveFrom => text().nullable()();
  RealColumn get visibleAcres => real().nullable()();
  TextColumn get readings => text().nullable()();

  /// The miles driven while reading.
  RealColumn get routeMiles => real().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (effective_from IS NULL OR effective_from GLOB '
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (visible_acres IS NULL OR (typeof(visible_acres) = \'real\' '
        'AND visible_acres > 0 AND visible_acres <= 10000000))',
    'CHECK (readings IS NULL OR json_valid(readings))',
    'CHECK (route_miles IS NULL OR (typeof(route_miles) = \'real\' '
        'AND route_miles > 0 AND route_miles <= 100000))',
  ];
}
