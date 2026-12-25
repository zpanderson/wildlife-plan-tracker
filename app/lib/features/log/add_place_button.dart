import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/data/location_service_provider.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geojson.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/inner_point.dart';
import '../../core/domain/map/logged_site.dart' show findingPositionLabel;
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/near_property.dart';
import '../../core/domain/map/new_feature_saved.dart';
import '../../core/domain/map/picked_places.dart';
import '../../core/platform/location_service.dart';
import '../../core/widgets/asked.dart';
import 'entry_providers.dart';

/// How long "Add a box here" waits for the phone's position before it opens
/// the map instead.
const addPlacePositionWait = Duration(seconds: 10);

/// "Add a box here" (S12-3; docs/design/map-work.md 4.1): opens the feature
/// form with the phone's position, the practice's type and the next name.
/// Without a position, or with one off the property, it opens the
/// property's map under a cross instead. For an area or a line it is "Draw a
/// food plot" (S15-2), which opens the drawing screen and needs no position.
/// The place is saved as its own row by that form, and [onAdded] gets it.
///
/// This tap is what may show Android's location prompt; nothing here asks
/// before it.
class AddPlaceButton extends ConsumerStatefulWidget {
  const AddPlaceButton({
    super.key,
    required this.propertyId,
    required this.words,
    required this.onAdded,
  });

  final String propertyId;

  /// What the practice picks.
  final PlaceWords words;
  final ValueChanged<MapFeatureInfo> onAdded;

  @override
  ConsumerState<AddPlaceButton> createState() => _AddPlaceButtonState();
}

class _AddPlaceButtonState extends ConsumerState<AddPlaceButton>
    with SheetAsking<AddPlaceButton> {
  var _finding = false;
  var _opened = false;

  Future<void> _add() async {
    if (_finding || _opened) return;
    if (widget.words.drawn case final target?) {
      await _open(
        AppRoutes.drawOnMap(
          widget.propertyId,
          target,
          type: widget.words.addedType,
          name: _name(),
        ),
      );
      return;
    }
    final asked = ask();
    setState(() => _finding = true);
    final LocationFound? here;
    try {
      here = await _onProperty();
    } finally {
      if (mounted) setState(() => _finding = false);
    }
    // The form or the list was left while the phone looked.
    if (!asked.still || !mounted) return;
    final type = widget.words.addedType.name;
    final name = _name();
    await _open(
      here == null
          ? AppRoutes.placeNewPoint(widget.propertyId, type: type, name: name)
          : AppRoutes.newMapFeature(
              widget.propertyId,
              geometry: toGeoJson(
                PointGeometry(GeoPoint(here.latitude, here.longitude)),
              ),
              accuracyMeters: here.accuracyMeters,
              type: type,
              name: name,
            ),
    );
  }

  /// The next name among the property's places.
  String _name() => widget.words.newName([
    for (final feature
        in ref.read(propertyMapFeaturesProvider(widget.propertyId)).value ??
            const <StoredMapFeature>[])
      if (feature.deletedAt == null) feature.info.name,
  ]);

  /// Opens [route], and hands on the place it saved.
  Future<void> _open(String route) async {
    _opened = true;
    final Object? saved;
    try {
      saved = await context.push<Object?>(route);
    } finally {
      _opened = false;
    }
    if (mounted && saved is NewFeatureSaved) widget.onAdded(saved.feature);
  }

  /// The phone's position, unless it is away from the property: a box logged
  /// from the kitchen table isn't at the table.
  Future<LocationFound?> _onProperty() async {
    final location = ref.read(locationServiceProvider);
    final properties = ref.read(propertyRepositoryProvider);
    final found = await location.currentPosition(timeout: addPlacePositionWait);
    if (found is! LocationFound) return null;
    final property = await properties.getById(widget.propertyId);
    if (!mounted) return null;
    final atProperty = isAtProperty(
      GeoPoint(found.latitude, found.longitude),
      boundary: readBoundary(property?.boundary).area,
      places: [
        for (final feature
            in ref.read(propertyMapFeaturesProvider(widget.propertyId)).value ??
                const <StoredMapFeature>[])
          if (feature.deletedAt == null) feature.info,
      ],
      point: propertyMapPoint(
        boundary: property?.boundary,
        mapPoint: property?.mapPoint,
        addressPoint: property?.addressPoint,
      ).point,
    );
    return atProperty ? found : null;
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      key: const ValueKey('places-add'),
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
      ),
      onPressed: _finding ? null : _add,
      icon: _finding
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.add),
      label: Text(_finding ? findingPositionLabel : widget.words.addLabel),
    ),
  );
}
