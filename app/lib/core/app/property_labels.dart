/// Labels of the property screens that other features name too, e.g. in
/// Home's overflow menu (S01-7, S03-1 AC4).
library;

import '../domain/map/inner_point.dart';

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
/// AC4) say it alike.
const fromBoundaryLabel = 'From the property boundary';
const placedOnMapLabel = 'Placed on the map';
const fromAddressLabel = 'From the address (approximate)';

/// The text for a map point from [source].
String mapPointSourceLabel(MapPointSource source) => switch (source) {
  MapPointSource.boundary => fromBoundaryLabel,
  MapPointSource.placed => placedOnMapLabel,
  MapPointSource.address => fromAddressLabel,
};
