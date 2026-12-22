import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/data/database.dart';
import '../../core/data/location_service_provider.dart';
import '../../core/data/providers.dart';
import '../../core/domain/map/feature_form.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/inner_point.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/platform/location_service.dart';
import '../../core/widgets/destructive.dart';
import '../../core/widgets/form_validation.dart';
import 'property_texts.dart';

/// Property details' "Place on map" row (S03-29 AC19, AC21; S04-2 AC7):
/// the property's map point and where it came from (`propertyMapPoint`).
///
/// - With a boundary: its inner point, "From the property boundary", and
///   no buttons (it is worked out, never stored), whatever points are
///   stored.
/// - With a placed point: it, "Placed on the map", and "Place on map",
///   "Use my current location" and "Remove", which removes the placed
///   point; an address's point stored under it then shows.
/// - With only an address's point: it, "From the address (approximate)",
///   and the same three buttons; "Remove" clears the address's point and
///   keeps the address.
/// - With none: "Not placed", "Place on map" and "Use my current
///   location".
///
/// A position from the phone less accurate than 100 ft is stored anyway,
/// and the row adds "Accurate to about 650 ft" as a warning while it shows
/// that point (the accuracy isn't stored).
class MapPointRow extends ConsumerStatefulWidget {
  const MapPointRow({super.key, required this.property});

  final Property property;

  @override
  ConsumerState<MapPointRow> createState() => _MapPointRowState();
}

class _MapPointRowState extends ConsumerState<MapPointRow> {
  var _locating = false;

  /// The last position stored from the phone, and its accuracy in meters.
  GeoPoint? _fixPoint;
  double? _fixAccuracy;

  String get _propertyId => widget.property.id;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _useMyLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final result = await ref.read(locationServiceProvider).currentPosition();
    if (!mounted) return;
    if (result is! LocationFound) {
      setState(() => _locating = false);
      _showMessage(locationFailedMessage);
      return;
    }
    final point = GeoPoint(result.latitude, result.longitude);
    try {
      await ref
          .read(propertyRepositoryProvider)
          .setMapPoint(_propertyId, point);
    } on Object catch (error) {
      // A refusal or a failed save; anything else is a bug and surfaces
      // (S05-21 AC3).
      if (!isWriteRefusal(error)) rethrow;
      if (!mounted) return;
      setState(() => _locating = false);
      _showMessage(mapPointSaveFailedMessage);
      return;
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      _fixPoint = point;
      _fixAccuracy = result.accuracyMeters;
    });
  }

  /// "Remove": the placed point when one is stored, else the address's
  /// point (the address is kept).
  Future<void> _remove() async {
    final repository = ref.read(propertyRepositoryProvider);
    try {
      if (widget.property.mapPoint != null) {
        await repository.clearMapPoint(_propertyId);
      } else {
        await repository.clearAddressPoint(_propertyId);
      }
    } on Object catch (error) {
      // As above (S05-21 AC3).
      if (!isWriteRefusal(error)) rethrow;
      if (mounted) _showMessage(mapPointSaveFailedMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reading = propertyMapPoint(
      boundary: widget.property.boundary,
      mapPoint: widget.property.mapPoint,
      addressPoint: widget.property.addressPoint,
    );
    final point = reading.point;
    final fromBoundary = reading.source == MapPointSource.boundary;
    final stored =
        widget.property.mapPoint != null ||
        widget.property.addressPoint != null;
    // "Accurate to about 650 ft" while the phone's rough fix shows, and
    // none for an accuracy too large to show (S04-37 AC4).
    final fixAccuracy = _fixAccuracy;
    final roughFixLabel =
        !fromBoundary &&
            point != null &&
            point == _fixPoint &&
            fixAccuracy != null &&
            fixAccuracy > roughPositionMeters
        ? accuracyLabel(fixAccuracy)
        : null;
    final value = switch (reading) {
      PropertyMapPoint(point: final point?) => formatCoordinates(point),
      PropertyMapPoint(reason: _?) => unreadableShapeLabel,
      _ => notPlacedLabel,
    };
    // The texts come from `core/app/property_labels.dart`, as the
    // overview's sheets say them (S04-16 AC1).
    final source = switch (reading.source) {
      final MapPointSource source => mapPointSourceLabel(source),
      null => null,
    };
    return Padding(
      key: const ValueKey('map-point-row'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  placeOnMapLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  key: const ValueKey('map-point-value'),
                  style: theme.textTheme.bodyLarge,
                ),
                if (source != null)
                  Text(
                    source,
                    key: const ValueKey('map-point-source'),
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
          if (roughFixLabel != null)
            FieldWarning(
              roughFixLabel,
              key: const ValueKey('map-point-accuracy'),
            ),
          if (!fromBoundary)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    key: const ValueKey('place-on-map-button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _locating
                        ? null
                        : () => context.push(AppRoutes.placeOnMap(_propertyId)),
                    child: const Text(placeOnMapLabel),
                  ),
                  OutlinedButton(
                    key: const ValueKey('use-my-location-button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _locating ? null : _useMyLocation,
                    child: Text(
                      _locating ? findingPositionLabel : useMyLocationLabel,
                    ),
                  ),
                  if (stored)
                    TextButton(
                      key: const ValueKey('remove-map-point-button'),
                      style: destructiveTextStyle(context).merge(
                        TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      ),
                      onPressed: _locating ? null : _remove,
                      child: const Text(removeMapPointLabel),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
