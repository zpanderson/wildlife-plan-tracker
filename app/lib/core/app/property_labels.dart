/// Labels of the property screens that other features name too, e.g. in
/// Home's overflow menu (S01-7, S03-1 AC4).
library;

import '../domain/map/geometry.dart' show unreadableShapeLabel;
import '../domain/map/inner_point.dart';
import '../domain/map/overview.dart' show NotOnMapReason;

export '../domain/map/geometry.dart' show unreadableShapeLabel;

/// "Property details": Home's menu item and the screen (S03-1 AC4).
const propertyDetailsLabel = 'Property details';

/// "Edit property": Home's menu item and the form's title (S01-7).
const editPropertyLabel = 'Edit property';

/// "Place on map": Property details' map point button (S03-29 AC20) and
/// the empty map card's (S04-4 AC5), which both open
/// `AppRoutes.placeOnMap`.
const placeOnMapLabel = 'Place on map';

/// Where a property's map point comes from (S03-29 AC19, S04-2 AC7):
/// Property details' map point row and the overview's marker sheet (S04-15
/// AC4) say it alike, from here (S04-16 AC1, finding V4).
const fromBoundaryLabel = 'From the property boundary';
const placedOnMapLabel = 'Placed on the map';
const fromAddressLabel = 'From the address (approximate)';

/// The text for a map point from [source].
String mapPointSourceLabel(MapPointSource source) => switch (source) {
  MapPointSource.boundary => fromBoundaryLabel,
  MapPointSource.placed => placedOnMapLabel,
  MapPointSource.address => fromAddressLabel,
};

/// A property with no map point: Property details' map point row (S03-29
/// AC19) and the overview's "Not on the map" sheet (S04-16 AC3).
const notPlacedLabel = 'Not placed';

/// Why a property isn't on the map, as Property details' row says it
/// (S04-2 AC4, S04-16 AC3): "Not placed" with no point (none stored, or
/// only a boundary this version can't read, which falls through, D22), and
/// [unreadableShapeLabel] for a stored point this version can't read.
String notOnMapReasonLabel(NotOnMapReason reason) => switch (reason) {
  NotOnMapReason.noPoint => notPlacedLabel,
  NotOnMapReason.unreadable => unreadableShapeLabel,
};
