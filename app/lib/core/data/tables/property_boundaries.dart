import 'package:drift/drift.dart';

import 'common.dart';
import 'properties.dart';

/// A property's boundary over time (MAP-15 to MAP-18; S05-1, D36; map
/// history design 6.2, 6.5): each row says "from this date, this outline"
/// or "from this date, no boundary", and no date means from the beginning.
///
/// The property's first row has the id `firstBoundaryId(propertyId)` (D1,
/// D9): drawing a boundary when no live row exists writes that row, or
/// restores it, so two phones that each draw the first boundary make one
/// row. Every later row is a UUID v4. There is no UNIQUE constraint (D8).
///
/// `effective_from` and `boundary` are each their own merge field, so the
/// CHECKs never join them (D8). Both are plain text with no converter,
/// read tolerantly (D16). `properties.boundary` is a derived copy of the
/// latest row's outline (D36, D7). The names are permanent (D6).
@TableIndex(name: 'property_boundaries_property', columns: {#propertyId})
class PropertyBoundaries extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The first day the row holds, a work date `YYYY-MM-DD` (D2), or null
  /// for "from the beginning".
  TextColumn get effectiveFrom => text().nullable()();

  /// The outline from that day, a GeoJSON `Polygon` or `MultiPolygon` in
  /// D15's written form, or null for "no boundary from this date".
  TextColumn get boundary => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (effective_from IS NULL OR effective_from GLOB '
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (boundary IS NULL OR json_valid(boundary))',
  ];
}
