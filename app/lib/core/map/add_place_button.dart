import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_routes.dart';
import '../app/app_theme.dart';
import '../data/location_service_provider.dart';
import '../data/providers.dart';
import '../data/repositories/map_feature_repository.dart';
import '../domain/map/boundary.dart';
import '../domain/map/geo_point.dart';
import '../domain/map/geojson.dart';
import '../domain/map/geometry.dart';
import '../domain/map/inner_point.dart';
import '../domain/map/logged_site.dart' show findingPositionLabel;
import '../domain/map/map_feature.dart';
import '../domain/map/near_property.dart';
import '../domain/map/new_feature_saved.dart';
import '../domain/map/picked_places.dart';
import '../domain/map/practice_on_map.dart' show nameFromPlanWords;
import '../platform/location_service.dart';
import '../widgets/asked.dart';
import 'map_providers.dart';

/// How long "Add a box here" waits for the phone's position before it opens
/// the map instead.
const addPlacePositionWait = Duration(seconds: 10);

/// "Add a box here" (S12-3; docs/design/map-work.md 4.1): opens the feature
/// form with the phone's position, the practice's type and the next name.
/// Without a position, or with one off the property, it opens the
/// property's map under a cross instead. For an area or a line it is "Draw a
/// food plot" (S15-2), which opens the drawing screen and needs no position.
/// With [mapToo] a point has two buttons (S15-6): "Place one on the map",
/// which opens the map at once, and "Add one where I'm standing".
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
    this.mapToo = false,
    this.planWords,
  });

  static const onMapLabel = 'Place one on the map';
  static const standingLabel = "Add one where I'm standing";

  final String propertyId;

  /// What the practice picks.
  final PlaceWords words;
  final ValueChanged<MapFeatureInfo> onAdded;

  /// Whether a point may also be placed on the map without the phone's
  /// position: a plan is set up at a desk.
  final bool mapToo;

  /// Where the plan says the practice is done: the first place added starts
  /// with it as its name (S15-7, D104).
  final String? planWords;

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
    if (here == null) return _placeOnMap();
    await _open(
      AppRoutes.newMapFeature(
        widget.propertyId,
        geometry: toGeoJson(
          PointGeometry(GeoPoint(here.latitude, here.longitude)),
        ),
        accuracyMeters: here.accuracyMeters,
        type: widget.words.addedType.name,
        name: _name(),
      ),
    );
  }

  /// The property's map under a cross.
  Future<void> _placeOnMap() async {
    if (_finding || _opened) return;
    await _open(
      AppRoutes.placeNewPoint(
        widget.propertyId,
        type: widget.words.addedType.name,
        name: _name(),
      ),
    );
  }

  /// The plan's words while no place has them as its name, else the next
  /// numbered name among the property's places.
  String _name() {
    final names = [
      for (final feature
          in ref.read(propertyMapFeaturesProvider(widget.propertyId)).value ??
              const <StoredMapFeature>[])
        if (feature.deletedAt == null) feature.info.name,
    ];
    return nameFromPlanWords(widget.planWords, names) ??
        widget.words.newName(names);
  }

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
  Widget build(BuildContext context) {
    final two = widget.mapToo && widget.words.drawn == null;
    final add = _button(
      key: const ValueKey('places-add'),
      onPressed: _add,
      finding: _finding,
      label: two ? AddPlaceButton.standingLabel : widget.words.addLabel,
    );
    if (!two) return add;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _button(
          key: const ValueKey('places-add-on-map'),
          onPressed: _placeOnMap,
          label: AddPlaceButton.onMapLabel,
        ),
        add,
      ],
    );
  }

  /// One of the buttons; both wait while the phone looks for its position.
  Widget _button({
    required Key key,
    required VoidCallback onPressed,
    required String label,
    bool finding = false,
  }) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      key: key,
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
      ),
      onPressed: _finding ? null : onPressed,
      icon: finding
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.add),
      label: Text(finding ? findingPositionLabel : label),
    ),
  );
}
