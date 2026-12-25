/// A property's map under a cross fixed at its center, with "Cancel" and
/// one action: "Place on map" (S03-29 AC20) and a new point placed from
/// "Log work" (S12-3) share it.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/providers.dart';
import '../data/watch_providers.dart';
import '../domain/map/boundary.dart';
import '../domain/map/geo_point.dart';
import '../domain/map/geometry.dart';
import '../domain/map/inner_point.dart';
import '../domain/map/map_feature.dart';
import '../domain/map/map_filter.dart';
import 'base_layer.dart';
import 'map_credit.dart';
import 'map_crosshair.dart';
import 'map_providers.dart';
import 'map_scene.dart';
import 'map_surface.dart';

const propertyMissingMessage = 'This property no longer exists.';
const propertyLoadFailedMessage = "This property couldn't be loaded.";

/// The property's features, for the map under the cross.
final _featuresProvider = StreamProvider.autoDispose
    .family<List<MapFeatureInfo>, String>(
      (ref, propertyId) => ref
          .watch(mapFeatureRepositoryProvider)
          .watchForProperty(propertyId)
          .map((rows) => [for (final row in rows) row.info]),
      retry: noRetry,
    );

/// Where the map of [property] starts, as the Map tab does (`mapStart`,
/// S04-4 AC2): its [boundary], or its [features], or its own point, or
/// Texas.
CameraMove propertyStartMove(
  Property property,
  AreaGeometry? boundary,
  List<MapFeatureInfo> features,
) {
  final reading = propertyMapPoint(
    boundary: property.boundary,
    mapPoint: property.mapPoint,
    addressPoint: property.addressPoint,
  );
  return startMove(
    mapStart(
      boundary: boundary,
      features: features,
      visible: features,
      mapPoint: switch (reading.source) {
        MapPointSource.address || MapPointSource.placed => reading.point,
        _ => null,
      },
    ),
  );
}

/// The height of the bar's buttons, as the Map tab's crosshair bar.
const _buttonHeight = 56.0;

/// The map of [propertyId] with the cross. It starts where the Map tab does
/// (`mapStart`, S04-4 AC2): the boundary, or the property's features, or its
/// own point, or Texas; with [startAtMapPoint], at the point placed for the
/// property first, so it can be adjusted. Every feature is drawn, whatever
/// the Map tab's filter (Q140).
class PropertyCrosshair extends ConsumerStatefulWidget {
  const PropertyCrosshair({
    super.key,
    required this.propertyId,
    required this.hint,
    required this.actionLabel,
    required this.onAction,
    required this.onCancel,
    this.startAtMapPoint = false,
    this.busy = false,
  });

  final String propertyId;

  /// What to do, above the buttons.
  final String hint;
  final String actionLabel;

  /// Given the map's center.
  final ValueChanged<GeoPoint> onAction;
  final VoidCallback onCancel;
  final bool startAtMapPoint;

  /// Whether the action is running, so it isn't offered again.
  final bool busy;

  @override
  ConsumerState<PropertyCrosshair> createState() => _PropertyCrosshairState();
}

class _PropertyCrosshairState extends ConsumerState<PropertyCrosshair> {
  final _controller = MapSurfaceController();
  var _started = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Moves the camera to where the screen starts, once.
  void _start(
    Property property,
    AreaGeometry? boundary,
    List<MapFeatureInfo> features,
  ) {
    if (_started) return;
    _started = true;
    // At the zoom for one point (S03-29 AC20).
    final placed = widget.startAtMapPoint
        ? propertyMapPoint(
            boundary: null,
            mapPoint: property.mapPoint,
            addressPoint: null,
          ).point
        : null;
    if (placed != null) {
      _controller.move(CenterOn(placed, pointZoom));
      return;
    }
    _controller.move(propertyStartMove(property, boundary, features));
  }

  void _act() {
    final center = _controller.center;
    if (center != null) widget.onAction(center);
  }

  @override
  Widget build(BuildContext context) {
    final property = ref.watch(propertyProvider(widget.propertyId));
    final layers = ref.watch(baseLayersProvider);
    final features = ref.watch(_featuresProvider(widget.propertyId));
    final failed = property.hasError || layers.hasError || features.hasError;
    if (property.hasValue && property.value == null) {
      return const _Message(propertyMissingMessage);
    }
    if (failed) return const _Message(propertyLoadFailedMessage);
    final found = property.value;
    if (found == null || !layers.hasValue || !features.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final boundary = readBoundary(found.boundary).area;
    final featureList = features.requireValue;
    _start(found, boundary, featureList);
    return _Body(
      layer: layers.requireValue.defaultLayer,
      scene: buildMapScene(
        featureList,
        boundary,
        MapFilter.none(),
        null,
        // The property's own icons (S04-9); the defaults while they load.
        choices: ref.watch(symbolChoicesOrDefaultsProvider(widget.propertyId)),
      ),
      controller: _controller,
      hint: widget.hint,
      actionLabel: widget.actionLabel,
      busy: widget.busy,
      onCancel: widget.onCancel,
      onAction: _act,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}

/// The map with the cross and the zoom buttons, and the bar under it.
class _Body extends StatelessWidget {
  const _Body({
    required this.layer,
    required this.scene,
    required this.controller,
    required this.hint,
    required this.actionLabel,
    required this.busy,
    required this.onCancel,
    required this.onAction,
  });

  final BaseLayer layer;
  final MapScene scene;
  final MapSurfaceController controller;
  final String hint;
  final String actionLabel;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, mapConstraints) {
                final credit = MapCredit.heightFor(
                  context,
                  layer.attribution,
                  mapConstraints.maxWidth,
                );
                return Stack(
                  children: [
                    Positioned.fill(
                      child: MapSurface(
                        layer: layer,
                        scene: scene,
                        controller: controller,
                      ),
                    ),
                    const Positioned.fill(
                      child: MapCrosshair(
                        key: ValueKey('place-on-map-crosshair'),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: credit + 8,
                      child: MapZoomButtons(controller: controller),
                    ),
                  ],
                );
              },
            ),
          ),
          // The bar keeps at least half the screen for the map; its hint
          // scrolls at large text sizes and the buttons stay whole.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
            child: _Bar(
              controller: controller,
              hint: hint,
              actionLabel: actionLabel,
              busy: busy,
              onCancel: onCancel,
              onAction: onAction,
            ),
          ),
        ],
      ),
    );
  }
}

/// "+" and "−", 48 dp each, for one-handed zoom (S03-8 AC14).
class MapZoomButtons extends StatelessWidget {
  const MapZoomButtons({super.key, required this.controller});

  final MapSurfaceController controller;

  @override
  Widget build(BuildContext context) {
    const size = Size.square(48);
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
        ],
      ),
    );
  }
}

/// The hint, "Cancel" and the action, each button 56 dp high.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.controller,
    required this.hint,
    required this.actionLabel,
    required this.busy,
    required this.onCancel,
    required this.onAction,
  });

  final MapSurfaceController controller;
  final String hint;
  final String actionLabel;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const buttonSize = Size(0, _buttonHeight);
    return Material(
      key: const ValueKey('place-on-map-bar'),
      color: theme.colorScheme.surfaceContainer,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  primary: false,
                  child: Text(hint, style: theme.textTheme.bodyLarge),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                      onPressed: onCancel,
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => FilledButton(
                        style: FilledButton.styleFrom(minimumSize: buttonSize),
                        // Once the map is on screen, so it has a center.
                        onPressed: controller.view == null || busy
                            ? null
                            : onAction,
                        child: Text(actionLabel, textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
