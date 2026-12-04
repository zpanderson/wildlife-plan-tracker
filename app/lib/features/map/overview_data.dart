import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/overview.dart';
import '../../core/domain/property_input.dart';

/// The overview's data (S04-15; overview design 4.2): every live property,
/// in `propertiesProvider`'s order (by name), split by S04-12's placement,
/// with each property's row by id, so a marker's sheet reads its rows from
/// the live list (overview design 4.3).
final class OverviewData {
  OverviewData._(this.placement, this._rows, this._placed);

  /// Each property in [properties] through `propertyMapPoint` once
  /// (`placeOverviewProperties`, S04-12 AC1).
  factory OverviewData.of(List<Property> properties) {
    final placement = placeOverviewProperties([
      for (final property in properties)
        OverviewPropertyInput(
          id: property.id,
          name: property.name,
          boundary: property.boundary,
          mapPoint: property.mapPoint,
          addressPoint: property.addressPoint,
        ),
    ]);
    return OverviewData._(
      placement,
      {for (final property in properties) property.id: property},
      {for (final placed in placement.placed) placed.id: placed},
    );
  }

  final OverviewPlacement placement;
  final Map<String, Property> _rows;
  final Map<String, PlacedProperty> _placed;

  /// The properties on the map, in name order.
  List<PlacedProperty> get placed => placement.placed;

  /// The live property [id], or null when it has gone.
  Property? row(String id) => _rows[id];

  /// The property [id] as placed on the map, or null when it isn't on it
  /// (or has gone).
  PlacedProperty? placedById(String id) => _placed[id];

  /// Property [id]'s second line, "Llano County · 1,250 acres", as on the
  /// Properties tab (`propertySubtitle`), or null.
  String? subtitle(String id) {
    final row = _rows[id];
    return row == null
        ? null
        : propertySubtitle(county: row.county, totalAcres: row.totalAcres);
  }

  /// What the camera fits: each placed property's point by id. The camera
  /// fits again only when this changes (a property placed, moved, removed
  /// or added; S04-15 AC7), never for a rename or new acres.
  Map<String, Object> get fitKey => {
    for (final placed in placement.placed) placed.id: placed.point,
  };
}

/// The overview's data, from the live property list. Worked out again once
/// per change of the properties table, and only while the overview watches
/// it (overview design 4.7).
final overviewDataProvider = Provider.autoDispose<AsyncValue<OverviewData>>(
  (ref) => ref.watch(propertiesProvider).whenData(OverviewData.of),
);
