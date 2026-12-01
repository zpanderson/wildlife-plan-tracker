import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/current_property.dart';
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/map/base_layer.dart';
import '../../core/map/map_credit.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_surface.dart';
import '../../core/platform/location_service.dart';
import '../../core/widgets/add_property_prompt.dart';
import 'map_data.dart';

/// The banner shown offline, or when tiles fail to load (S03-8 AC8).
const offlineBannerText =
    "You're offline. Imagery you viewed recently still shows, and other "
    'areas stay blank until you reconnect. Your map features and GPS still '
    'work.';

/// The card shown with nothing to fit (S03-8 AC6).
const emptyMapTitle = 'Put your property on the map';
const emptyMapMessage =
    'Draw your boundary or add a point, and the map will show it here.';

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
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentPropertyProvider);
    if (current.hasValue) {
      final property = current.value;
      if (property != null) return _PropertyMap(property: property);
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
  const _PropertyMap({required this.property});

  final Property property;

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

  @override
  void initState() {
    super.initState();
    unawaited(_checkNetwork());
  }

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
    if (_locating) return;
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
      case LocationPermissionDenied() || LocationPermissionDeniedForever():
        _showMessage(locationDeniedMessage);
      case LocationOff():
        _showMessage(locationOffMessage);
      case LocationTimedOut():
        _showMessage(locationTimeoutMessage);
    }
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
      mapViewProvider((propertyId: property.id, selection: null)),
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
      body = _MapBody(
        layer: layers.requireValue.defaultLayer,
        view: mapView,
        controller: _controller,
        myLocation: _myLocation,
        offline: _offline || _tilesFailing,
        locating: _locating,
        onGoToMyLocation: _goToMyLocation,
        onTilesFailed: _onTilesFailed,
        onTilesRecovered: _onTilesRecovered,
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
    required this.onGoToMyLocation,
    required this.onTilesFailed,
    required this.onTilesRecovered,
  });

  final BaseLayer layer;
  final MapView view;
  final MapSurfaceController controller;
  final GeoPoint? myLocation;
  final bool offline;
  final bool locating;
  final VoidCallback onGoToMyLocation;
  final VoidCallback onTilesFailed;
  final VoidCallback onTilesRecovered;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: MapSurface(
            layer: layer,
            scene: view.scene.withMyLocation(myLocation),
            controller: controller,
            onTilesFailed: onTilesFailed,
            onTilesRecovered: onTilesRecovered,
          ),
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) => Padding(
              // Above the credit the surface draws along the bottom, however
              // tall larger text makes it (S03-8 AC2, D03-111).
              padding: EdgeInsets.fromLTRB(
                _overlayMargin,
                _overlayMargin,
                _overlayMargin,
                MapCredit.heightFor(
                      context,
                      layer.attribution,
                      constraints.maxWidth,
                    ) +
                    _overlayMargin,
              ),
              child: _MapOverlays(
                offline: offline,
                showEmptyCard: view.target == null,
                buttons: _MapButtons(
                  controller: controller,
                  locating: locating,
                  onGoToMyLocation: onGoToMyLocation,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The space between the map's edges, the credit and the overlays.
const _overlayMargin = 8.0;

/// The least height the offline banner keeps beside the card: its icon and
/// first lines, the rest a scroll away (D03-111).
const _minBannerHeight = 120.0;

/// The map's buttons in a column at the bottom right, and to their left the
/// offline banner at the top and the "Put your property on the map" card at
/// the bottom, so none covers another or the credit below them at any text
/// size (D03-111). Whatever larger text makes taller than its share of the
/// map scrolls: the card keeps its full height first, so its buttons (S03-9,
/// S03-12) stay in reach, and the banner keeps at least [_minBannerHeight].
class _MapOverlays extends StatelessWidget {
  const _MapOverlays({
    required this.offline,
    required this.showEmptyCard,
    required this.buttons,
  });

  final bool offline;
  final bool showEmptyCard;
  final Widget buttons;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final cardMax = offline
            ? math.max(0.0, height - _overlayMargin - _minBannerHeight)
            : height;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (offline)
                    const Flexible(child: _Scrolling(child: _OfflineBanner()))
                  else
                    const SizedBox.shrink(),
                  if (offline && showEmptyCard)
                    const SizedBox(height: _overlayMargin),
                  if (showEmptyCard)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: cardMax),
                      child: const _Scrolling(child: _EmptyMapCard()),
                    ),
                ],
              ),
            ),
            const SizedBox(width: _overlayMargin),
            Align(
              alignment: Alignment.bottomCenter,
              child: _Scrolling(child: buttons),
            ),
          ],
        );
      },
    );
  }
}

/// [child] at its own height, scrolling when there isn't room for it.
class _Scrolling extends StatelessWidget {
  const _Scrolling({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      SingleChildScrollView(primary: false, child: child);
}

/// "+", "−" and "Go to my location" (S03-8 AC9, AC14), 48 dp each.
class _MapButtons extends StatelessWidget {
  const _MapButtons({
    required this.controller,
    required this.locating,
    required this.onGoToMyLocation,
  });

  final MapSurfaceController controller;
  final bool locating;
  final VoidCallback onGoToMyLocation;

  @override
  Widget build(BuildContext context) {
    const size = Size(48, 48);
    final style = IconButton.styleFrom(minimumSize: size, fixedSize: size);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
            style: style,
            tooltip: 'Zoom in',
            onPressed: controller.canZoomIn ? controller.zoomIn : null,
            icon: const Icon(Icons.add),
          ),
          const SizedBox(height: 8),
          IconButton.filledTonal(
            style: style,
            tooltip: 'Zoom out',
            onPressed: controller.canZoomOut ? controller.zoomOut : null,
            icon: const Icon(Icons.remove),
          ),
          const SizedBox(height: 16),
          IconButton.filled(
            style: style,
            tooltip: 'Go to my location',
            onPressed: locating ? null : onGoToMyLocation,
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

/// "Put your property on the map" (S03-8 AC6). S03-9 adds "Add a point" and
/// S03-12 "Draw boundary".
class _EmptyMapCard extends StatelessWidget {
  const _EmptyMapCard();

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
