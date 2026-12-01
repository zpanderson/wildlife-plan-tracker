import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';

import '../../core/app/current_property.dart';
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geojson.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/map/base_layer.dart';
import '../../core/map/map_credit.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_surface.dart';
import '../../core/platform/location_service.dart';
import '../../core/widgets/add_property_prompt.dart';
import 'add_sheet.dart';
import 'crosshair.dart';
import 'feature_form_screen.dart';
import 'feature_sheet.dart';
import 'map_data.dart';
import 'move_point.dart';

/// The banner shown offline, or when tiles fail to load (S03-8 AC8).
const offlineBannerText =
    "You're offline. Imagery you viewed recently still shows, and other "
    'areas stay blank until you reconnect. Your map features and GPS still '
    'work.';

/// The card shown with nothing to fit (S03-8 AC6).
const emptyMapTitle = 'Put your property on the map';
const emptyMapMessage =
    'Draw your boundary or add a point, and the map will show it here.';

/// The card's button that opens "Add to the map" (S03-9 AC1).
const addPointLabel = 'Add a point';

/// The map's FAB, which opens "Add to the map" (S03-9 AC1).
const addLabel = 'Add';

/// Shown while "Point at my location" waits for a fix (S03-9 AC2).
const findingPositionText = 'Finding your position…';

/// "Go to my location"'s messages (S03-9 AC3).
const locationDeniedMessage =
    'Location is off for Wildlife Plan Tracker. Allow it in Android '
    'Settings, or long-press the map to place the point.';
const locationOffMessage =
    "Turn on location in Android's quick settings, or long-press the map to "
    'place the point.';
const locationTimeoutMessage =
    "Couldn't find your position. Try again in the open, or long-press the "
    'map.';

/// The Map tab (S03-8): the current property on the satellite base layer,
/// with its boundary and features.
///
/// With [focusFeatureId] (`/map?propertyId=…&featureId=…`, S03-10 AC9), it
/// centres on that feature of property [focusPropertyId] and opens its
/// sheet; a shape this version can't read opens the sheet without moving
/// the camera.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key, this.focusPropertyId, this.focusFeatureId});

  final String? focusPropertyId;
  final String? focusFeatureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentPropertyProvider);
    if (current.hasValue) {
      final property = current.value;
      if (property != null) {
        final focus = focusFeatureId;
        return _PropertyMap(
          property: property,
          // Once the route's property is current (F10).
          focusFeatureId:
              focusPropertyId == null || focusPropertyId == property.id
              ? focus
              : null,
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Map')),
        body: const AddPropertyPrompt(message: 'Add a property to get started'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Map')),
      body: Center(
        child: current.hasError
            ? const Text("Your properties couldn't be loaded.")
            : const CircularProgressIndicator(),
      ),
    );
  }
}

class _PropertyMap extends ConsumerStatefulWidget {
  const _PropertyMap({required this.property, this.focusFeatureId});

  final Property property;

  /// The feature to centre on with its sheet open (S03-10 AC9).
  final String? focusFeatureId;

  @override
  ConsumerState<_PropertyMap> createState() => _PropertyMapState();
}

class _PropertyMapState extends ConsumerState<_PropertyMap> {
  final _controller = MapSurfaceController();

  /// The property the camera last fitted, so it fits again only when the
  /// tab opens or the current property changes (S03-8 AC6).
  String? _fittedPropertyId;

  /// The network check said the tile server can't be reached.
  var _offline = false;

  /// The surface said tiles failed to load.
  var _tilesFailing = false;

  /// "Go to my location"'s dot; it doesn't follow the phone (NFR-8).
  GeoPoint? _myLocation;
  var _locating = false;

  /// "Point at my location" is waiting for a fix (S03-9 AC2).
  var _findingPosition = false;

  /// "Point at the centre of the map": the crosshair shows (S03-9 AC4).
  var _placingAtCentre = false;

  /// The feature form is open, so a second gesture doesn't open another.
  var _formOpen = false;

  /// The feature whose sheet is open, drawn selected (S03-10 AC1).
  String? _selected;

  /// "Move": the point being moved, and where it is now (S03-10 AC5).
  MapFeatureInfo? _moving;
  GeoPoint? _movedTo;

  /// The route's feature, waiting for the features to load (S03-10 AC9).
  String? _focus;

  /// One position request at a time, from either button.
  bool get _busy => _locating || _findingPosition;

  @override
  void initState() {
    super.initState();
    _focus = widget.focusFeatureId;
    unawaited(_checkNetwork());
  }

  @override
  void didUpdateWidget(_PropertyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final focus = widget.focusFeatureId;
    if (focus != null && focus != oldWidget.focusFeatureId) _focus = focus;
  }

  /// Centres on the route's feature and opens its sheet, once the
  /// features are loaded (S03-10 AC9). A feature that isn't one of this
  /// property's, or is deleted, opens nothing.
  void _focusOnce(List<MapFeatureInfo> features) {
    final id = _focus;
    if (id == null) return;
    _focus = null;
    // The route is done with: the same feature can be asked for again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      GoRouter.maybeOf(context)?.go(AppRoutes.mapOf(widget.property.id));
      MapFeatureInfo? feature;
      for (final f in features) {
        if (f.id == id) feature = f;
      }
      if (feature == null) return;
      // A sheet already open (another feature's) closes first.
      Navigator.of(context).popUntil((route) => route.settings is Page);
      final shape = feature.geometry;
      if (shape != null) {
        _fittedPropertyId = widget.property.id;
        _controller.move(switch (shape) {
          PointGeometry(:final point) => CentreOn(point, pointZoom),
          _ => FitToBounds(boundsOf(shape)),
        });
      }
      _openFeature(feature.id);
    });
  }

  /// A feature tapped on the map: its sheet (S03-10 AC1).
  Future<void> _openFeature(String featureId) async {
    if (_moving != null || _placingAtCentre || _formOpen) return;
    setState(() => _selected = featureId);
    final result = await showFeatureSheet(
      context,
      propertyId: widget.property.id,
      featureId: featureId,
    );
    if (!mounted) return;
    setState(() => _selected = null);
    if (result != FeatureSheetResult.move) return;
    final features = ref.read(mapFeaturesProvider(widget.property.id)).value;
    for (final feature in features ?? const <MapFeatureInfo>[]) {
      if (feature.id == featureId && feature.geometry is PointGeometry) {
        setState(() {
          _moving = feature;
          _movedTo = null;
        });
      }
    }
  }

  /// The point's marker while it is dragged (S03-10 AC5).
  void _onMarkerDrag(String featureId, GeoPoint point) {
    if (_moving?.id != featureId) return;
    setState(() => _movedTo = point);
  }

  /// On release: "Move Feeder 4 here?" (S03-10 AC5).
  void _onMarkerDragEnd(String featureId) {
    final to = _movedTo;
    if (_moving?.id != featureId || to == null) return;
    _confirmMove(to);
  }

  /// "Use my location": one fix, then the dialog with its accuracy (S03-10
  /// AC5, S03-9 AC2).
  Future<void> _moveToMyLocation() async {
    if (_busy || _moving == null) return;
    setState(() => _findingPosition = true);
    final LocationResult result;
    try {
      result = await ref
          .read(locationServiceProvider)
          .currentPosition(timeout: locationTimeout);
    } finally {
      if (mounted) setState(() => _findingPosition = false);
    }
    if (!mounted || _moving == null) return;
    if (result case LocationFound(
      :final latitude,
      :final longitude,
      :final accuracyMetres,
    )) {
      final point = GeoPoint(latitude, longitude);
      setState(() => _movedTo = point);
      _controller.move(CentreOn(point, _controller.zoom ?? pointZoom));
      await _confirmMove(point, accuracyMetres: accuracyMetres);
    } else {
      _showLocationError(result);
    }
  }

  /// "Move Feeder 4 here?" with "Cancel" and "Move" (S03-10 AC5). "Move"
  /// saves the point there; "Cancel" puts it back and keeps moving.
  Future<void> _confirmMove(GeoPoint to, {double? accuracyMetres}) async {
    final feature = _moving;
    if (feature == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => MovePointDialog(
        name: feature.name,
        to: to,
        accuracyMetres: accuracyMetres,
      ),
    );
    if (!mounted || _moving?.id != feature.id) return;
    if (confirmed != true) {
      setState(() => _movedTo = null);
      return;
    }
    try {
      await ref
          .read(mapFeatureRepositoryProvider)
          .setGeometry(feature.id, toGeoJson(PointGeometry(to)));
    } on Exception {
      _showMessage(MoveTexts.saveFailed);
      return;
    }
    if (mounted) _cancelMove();
  }

  void _cancelMove() => setState(() {
    _moving = null;
    _movedTo = null;
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Asks the network check once whether the tile server answers (S02-4).
  Future<void> _checkNetwork() async {
    try {
      final layers = await ref.read(baseLayersProvider.future);
      final online = await ref
          .read(networkCheckProvider)
          .isOnline(layers.defaultLayer.origin);
      if (!mounted || online) return;
      setState(() => _offline = true);
    } on Object {
      // No banner from the check; the tiles still report failures.
    }
  }

  void _onTilesFailed() {
    if (mounted) setState(() => _tilesFailing = true);
  }

  void _onTilesRecovered() {
    if (!mounted) return;
    setState(() {
      _tilesFailing = false;
      _offline = false;
    });
  }

  /// Fits the camera to [target] once per property (S03-8 AC6).
  void _fitOnce(String propertyId, GeoBounds? target) {
    if (_fittedPropertyId == propertyId) return;
    _fittedPropertyId = propertyId;
    _myLocation = null;
    final move = switch (target) {
      null => CentreOn(texasCentre, texasZoom),
      final bounds when bounds.isPoint => CentreOn(bounds.southWest, pointZoom),
      final bounds => FitToBounds(bounds),
    };
    if (_controller.view == null) {
      // Before the surface is on screen: it starts there.
      _controller.move(move);
    } else {
      // Moving the camera notifies listeners, which can't happen in build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.move(move);
      });
    }
  }

  Future<void> _goToMyLocation() async {
    if (_busy) return;
    setState(() => _locating = true);
    final LocationResult result;
    try {
      result = await ref.read(locationServiceProvider).currentPosition();
    } finally {
      if (mounted) setState(() => _locating = false);
    }
    if (!mounted) return;
    switch (result) {
      case LocationFound(:final latitude, :final longitude):
        final point = GeoPoint(latitude, longitude);
        setState(() => _myLocation = point);
        _controller.move(CentreOn(point, pointZoom));
      case LocationPermissionDenied() ||
          LocationPermissionDeniedForever() ||
          LocationOff() ||
          LocationTimedOut():
        _showLocationError(result);
    }
  }

  /// S03-9 AC3's message for a request that found no position.
  void _showLocationError(LocationResult result) {
    switch (result) {
      case LocationPermissionDenied() || LocationPermissionDeniedForever():
        _showMessage(locationDeniedMessage);
      case LocationOff():
        _showMessage(locationOffMessage);
      case LocationTimedOut():
        _showMessage(locationTimeoutMessage);
      case LocationFound():
        break;
    }
  }

  /// "Add" and the card's "Add a point" (S03-9 AC1).
  Future<void> _openAddSheet() async {
    if (_busy || _formOpen) return;
    final choice = await showAddToMapSheet(context);
    if (!mounted || choice == null) return;
    switch (choice) {
      case AddToMapChoice.pointAtMyLocation:
        await _addPointAtMyLocation();
      case AddToMapChoice.pointAtCentre:
        setState(() => _placingAtCentre = true);
    }
  }

  /// One fix, with a 30-second timeout, then the form at it (S03-9 AC2).
  Future<void> _addPointAtMyLocation() async {
    if (_busy) return;
    setState(() => _findingPosition = true);
    final LocationResult result;
    try {
      result = await ref
          .read(locationServiceProvider)
          .currentPosition(timeout: locationTimeout);
    } finally {
      if (mounted) setState(() => _findingPosition = false);
    }
    if (!mounted) return;
    if (result case LocationFound(
      :final latitude,
      :final longitude,
      :final accuracyMetres,
    )) {
      await _openForm(
        GeoPoint(latitude, longitude),
        accuracyMetres: accuracyMetres,
      );
    } else {
      _showLocationError(result);
    }
  }

  /// A long-press places a point there (S03-9 AC4).
  void _onLongPress(GeoPoint point) {
    if (_busy || _moving != null) return;
    _openForm(point);
  }

  /// "Place point": a point at the camera's centre (S03-9 AC4).
  void _placeAtCentre() {
    final centre = _controller.centre;
    setState(() => _placingAtCentre = false);
    if (centre != null) _openForm(centre);
  }

  void _cancelPlacing() => setState(() => _placingAtCentre = false);

  /// Opens the feature form for a point at [point], and says "Feeder 4
  /// added" once it is saved (S03-9 AC6).
  Future<void> _openForm(GeoPoint point, {double? accuracyMetres}) async {
    if (_formOpen) return;
    _formOpen = true;
    final String? name;
    try {
      name = await context.push<String>(
        AppRoutes.newMapFeature(
          widget.property.id,
          geometry: toGeoJson(PointGeometry(point)),
          accuracyMetres: accuracyMetres,
        ),
      );
    } finally {
      _formOpen = false;
    }
    if (!mounted || name == null) return;
    _showMessage(FeatureFormTexts.added(name));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;
    final layers = ref.watch(baseLayersProvider);
    final view = ref.watch(
      mapViewProvider((propertyId: property.id, selection: _selected)),
    );
    final Widget body;
    if (layers.hasError) {
      body = const _Centered("The map's imagery settings couldn't be read.");
    } else if (view.hasError) {
      body = const _Centered("The map couldn't be loaded.");
    } else if (!layers.hasValue || !view.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final mapView = view.requireValue;
      _fitOnce(property.id, mapView.target);
      if (_focus != null) {
        _focusOnce(ref.read(mapFeaturesProvider(property.id)).value ?? []);
      }
      final moving = _moving;
      body = _MapBody(
        layer: layers.requireValue.defaultLayer,
        view: moving == null
            ? mapView
            : MapView(
                scene: mapView.scene.withMovingPoint(
                  movingScenePoint(moving, _movedTo),
                ),
                target: mapView.target,
              ),
        controller: _controller,
        myLocation: _myLocation,
        offline: _offline || _tilesFailing,
        locating: _locating,
        busy: _busy,
        findingPosition: _findingPosition,
        placingAtCentre: _placingAtCentre,
        onGoToMyLocation: _goToMyLocation,
        onTilesFailed: _onTilesFailed,
        onTilesRecovered: _onTilesRecovered,
        onLongPress: _onLongPress,
        onAddPoint: _openAddSheet,
        onPlaceAtCentre: _placeAtCentre,
        showAdd: !_placingAtCentre && _moving == null,
        onCancelPlacing: _cancelPlacing,
        onFeatureTap: _openFeature,
        onMarkerDrag: _onMarkerDrag,
        onMarkerDragEnd: _onMarkerDragEnd,
        movingBar: moving == null
            ? null
            : CrosshairBar(
                prompt: MoveTexts.prompt(moving.name),
                actionLabel: MoveTexts.useMyLocation,
                onCancel: _cancelMove,
                onAction: _moveToMyLocation,
              ),
      );
    }
    // Its own messenger, so messages show above the map's buttons.
    return ScaffoldMessenger(
      child: Scaffold(
        appBar: AppBar(title: Text(property.name)),
        body: body,
      ),
    );
  }
}

class _MapBody extends StatelessWidget {
  const _MapBody({
    required this.layer,
    required this.view,
    required this.controller,
    required this.myLocation,
    required this.offline,
    required this.locating,
    required this.busy,
    required this.findingPosition,
    required this.placingAtCentre,
    required this.showAdd,
    required this.onGoToMyLocation,
    required this.onTilesFailed,
    required this.onTilesRecovered,
    required this.onLongPress,
    required this.onAddPoint,
    required this.onPlaceAtCentre,
    required this.onCancelPlacing,
    this.onFeatureTap,
    this.onMarkerDrag,
    this.onMarkerDragEnd,
    this.movingBar,
  });

  final BaseLayer layer;
  final MapView view;
  final MapSurfaceController controller;
  final GeoPoint? myLocation;
  final bool offline;
  final bool locating;

  /// A position request is running: the location buttons wait.
  final bool busy;
  final bool findingPosition;
  final bool placingAtCentre;

  /// Whether the "Add" button shows (not while the crosshair does).
  final bool showAdd;
  final VoidCallback onGoToMyLocation;
  final VoidCallback onTilesFailed;
  final VoidCallback onTilesRecovered;
  final ValueChanged<GeoPoint> onLongPress;
  final VoidCallback onAddPoint;
  final VoidCallback onPlaceAtCentre;
  final VoidCallback onCancelPlacing;

  /// A feature was tapped (S03-10 AC1); the moved point is dragged (AC5).
  final ValueChanged<String>? onFeatureTap;
  final void Function(String featureId, GeoPoint point)? onMarkerDrag;
  final ValueChanged<String>? onMarkerDragEnd;

  /// "Move"'s bar (S03-10 AC5), shown where the crosshair's bar shows.
  final Widget? movingBar;

  @override
  Widget build(BuildContext context) {
    // While placing a point the crosshair bar shows; while moving one, the
    // move bar (S03-10 AC5).
    final bar = placingAtCentre
        ? CrosshairBar(
            actionLabel: CrosshairTexts.placePoint,
            onCancel: onCancelPlacing,
            onAction: onPlaceAtCentre,
          )
        : movingBar;
    // The tree keeps one shape in every mode, so the surface (and its
    // camera) is never rebuilt from scratch: a column of the map and, while
    // placing or moving a point, its bar under it.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: MapSurface(
                  layer: layer,
                  scene: view.scene.withMyLocation(myLocation),
                  controller: controller,
                  onLongPress: onLongPress,
                  onFeatureTap: onFeatureTap,
                  onMarkerDrag: onMarkerDrag,
                  onMarkerDragEnd: onMarkerDragEnd,
                  onTilesFailed: onTilesFailed,
                  onTilesRecovered: onTilesRecovered,
                ),
              ),
              // Over the map, outside the surface, at its centre (S03-9
              // AC4).
              if (placingAtCentre)
                const Positioned.fill(
                  key: ValueKey('map-crosshair-layer'),
                  child: MapCrosshair(key: ValueKey('map-crosshair')),
                ),
              Positioned.fill(
                key: const ValueKey('map-overlays'),
                child: _MapOverlays(
                  attribution: layer.attribution,
                  statusCards: [
                    if (findingPosition) const _FindingPosition(),
                    if (offline) const _OfflineBanner(),
                  ],
                  // The card steps aside while a point is being placed,
                  // moved or a position found: the user is already at it.
                  bottomCard:
                      bar == null && !findingPosition && view.target == null
                      ? _EmptyMapCard(onAddPoint: busy ? null : onAddPoint)
                      : null,
                  buttons: _MapButtons(
                    controller: controller,
                    locating: locating,
                    enabled: !busy,
                    onGoToMyLocation: onGoToMyLocation,
                  ),
                  action: showAdd
                      ? FloatingActionButton.extended(
                          heroTag: null,
                          onPressed: busy ? null : onAddPoint,
                          icon: const Icon(Icons.add_location_alt),
                          label: const Text(addLabel),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
        // While placing (S03-9 AC4) or moving (S03-10 AC5) a point the bar
        // sits under the map, not over it: the map, with its credit along
        // its bottom, ends above the bar, and the crosshair stays at the
        // map's centre (D03-111).
        ?bar,
      ],
    );
  }
}

/// The space between the map's edges, the credit and the overlays.
const _overlayMargin = 8.0;

/// The least height the status cards keep above the empty map card: the
/// banner's icon and first lines, the rest a scroll away (D03-111).
const _minStatusHeight = 120.0;

/// Everything drawn over the map, laid out so nothing covers the credit or
/// another overlay at any text size (D03-111). Over the map, above the
/// credit (measured by [MapCredit.heightFor], plus 8 dp):
///
/// - [statusCards], top left: messages about the map's state ("Finding
///   your position…", the offline banner), in one column that scrolls when
///   larger text makes it too tall. New status messages go here.
/// - [bottomCard], bottom left: the card that invites the first step ("Put
///   your property on the map"). It keeps its full height first, and the
///   status cards keep at least [_minStatusHeight]; past that it scrolls,
///   anchored at its bottom so its buttons stay in view.
/// - [buttons], bottom right: the map's own buttons, in a column beside the
///   two above, so neither runs under them. New map buttons go in
///   `_MapButtons`.
/// - [action], along the bottom, at the end: the screen's main action (the
///   "Add" button), in a row of its own under everything else.
///
/// Bars that replace the actions while a tool runs (the crosshair bar) go
/// under the map, not over it: see `_MapBody`.
class _MapOverlays extends StatelessWidget {
  const _MapOverlays({
    required this.attribution,
    required this.statusCards,
    required this.bottomCard,
    required this.buttons,
    required this.action,
  });

  /// The base layer's credit, which the surface draws along the bottom.
  final String attribution;
  final List<Widget> statusCards;
  final Widget? bottomCard;
  final Widget buttons;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: EdgeInsets.fromLTRB(
          _overlayMargin,
          _overlayMargin,
          _overlayMargin,
          MapCredit.heightFor(context, attribution, constraints.maxWidth) +
              _overlayMargin,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _CardsColumn(
                      statusCards: statusCards,
                      bottomCard: bottomCard,
                    ),
                  ),
                  const SizedBox(width: _overlayMargin),
                  Align(alignment: Alignment.bottomCenter, child: buttons),
                ],
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: _overlayMargin),
              Align(alignment: AlignmentDirectional.centerEnd, child: action),
            ],
          ],
        ),
      ),
    );
  }
}

/// [_MapOverlays]' left column: the status cards at the top and the bottom
/// card at the bottom.
class _CardsColumn extends StatelessWidget {
  const _CardsColumn({required this.statusCards, required this.bottomCard});

  final List<Widget> statusCards;
  final Widget? bottomCard;

  @override
  Widget build(BuildContext context) {
    final bottomCard = this.bottomCard;
    final hasStatus = statusCards.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final cardMax = hasStatus
            ? math.max(0.0, height - _overlayMargin - _minStatusHeight)
            : height;
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasStatus)
              Flexible(
                child: _Scrolling(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: statusCards,
                  ),
                ),
              )
            else
              const SizedBox.shrink(),
            if (hasStatus && bottomCard != null)
              const SizedBox(height: _overlayMargin),
            if (bottomCard != null)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: cardMax),
                // Anchored at its bottom, so its buttons stay in view.
                child: _Scrolling(fromBottom: true, child: bottomCard),
              ),
          ],
        );
      },
    );
  }
}

/// [child] at its own height, scrolling when there isn't room for it. With
/// [fromBottom], it is anchored at its bottom: its end shows first and its
/// start scrolls into view.
class _Scrolling extends StatelessWidget {
  const _Scrolling({required this.child, this.fromBottom = false});

  final Widget child;
  final bool fromBottom;

  @override
  Widget build(BuildContext context) =>
      SingleChildScrollView(primary: false, reverse: fromBottom, child: child);
}

/// "Finding your position…" while "Point at my location" waits (S03-9
/// AC2).
class _FindingPosition extends StatelessWidget {
  const _FindingPosition();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: const ValueKey('finding-position'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                findingPositionText,
                style: TextStyle(color: colors.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "+", "−" and "Go to my location" (S03-8 AC9, AC14), 48 dp each.
class _MapButtons extends StatelessWidget {
  const _MapButtons({
    required this.controller,
    required this.locating,
    required this.enabled,
    required this.onGoToMyLocation,
  });

  final MapSurfaceController controller;
  final bool locating;

  /// Whether "Go to my location" can be pressed (no request running).
  final bool enabled;
  final VoidCallback onGoToMyLocation;

  @override
  Widget build(BuildContext context) {
    const size = Size(48, 48);
    final style = IconButton.styleFrom(minimumSize: size, fixedSize: size);
    return ListenableBuilder(
      listenable: controller,
      // A column; when the map is too short for one (large text on a small
      // phone, with the crosshair bar up), the buttons wrap into a second
      // column to its left rather than scroll out of view (D03-111).
      builder: (context, _) => Wrap(
        direction: Axis.vertical,
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
          IconButton.filledTonal(
            style: style,
            tooltip: 'Zoom in',
            onPressed: controller.canZoomIn ? controller.zoomIn : null,
            icon: const Icon(Icons.add),
          ),
          IconButton.filledTonal(
            style: style,
            tooltip: 'Zoom out',
            onPressed: controller.canZoomOut ? controller.zoomOut : null,
            icon: const Icon(Icons.remove),
          ),
          IconButton.filled(
            style: style,
            tooltip: 'Go to my location',
            onPressed: enabled ? onGoToMyLocation : null,
            icon: locating
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.cloud_off, color: colors.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                offlineBannerText,
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Put your property on the map" (S03-8 AC6), with "Add a point" (S03-9
/// AC1). S03-12 adds "Draw boundary".
class _EmptyMapCard extends StatelessWidget {
  const _EmptyMapCard({required this.onAddPoint});

  /// Opens "Add to the map"; null while a position request runs.
  final VoidCallback? onAddPoint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emptyMapTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(emptyMapMessage, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonalIcon(
                onPressed: onAddPoint,
                icon: const Icon(Icons.add_location_alt),
                label: const Text(addPointLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
