import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/inner_point.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/map/base_layer.dart';
import '../../core/map/map_credit.dart';
import '../../core/map/map_crosshair.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';
import '../../core/map/map_surface.dart';
import 'property_texts.dart';

/// The property's features, for the map under the cross.
final _placeOnMapFeaturesProvider = StreamProvider.autoDispose
    .family<List<MapFeatureInfo>, String>(
      (ref, propertyId) => ref
          .watch(mapFeatureRepositoryProvider)
          .watchForProperty(propertyId)
          .map((rows) => [for (final row in rows) row.info]),
      retry: noRetry,
    );

/// The height of the bar's buttons, as the Map tab's crosshair bar.
const _barButtonHeight = 56.0;

/// "Place on map" at `/properties/<id>/place-on-map` (S03-29 AC20): the
/// Map tab's map with a cross fixed at its center. "Save" stores the map's
/// center as the property's map point and returns; closing changes
/// nothing.
///
/// It starts at the placed point, or where the Map tab starts (`mapStart`,
/// S04-4 AC2): the boundary, or the property's features, or the address's
/// point, or Texas. Every feature is drawn, whatever the Map tab's filter
/// (Q140).
class PlaceOnMapScreen extends ConsumerStatefulWidget {
  const PlaceOnMapScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  ConsumerState<PlaceOnMapScreen> createState() => _PlaceOnMapScreenState();
}

class _PlaceOnMapScreenState extends ConsumerState<PlaceOnMapScreen> {
  final _controller = MapSurfaceController();
  var _started = false;
  var _saving = false;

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
    // The placed point first, whatever else there is, so it can be
    // adjusted; at the zoom for one point, as before (S03-29 AC20).
    final placed = propertyMapPoint(
      boundary: null,
      mapPoint: property.mapPoint,
      addressPoint: null,
    ).point;
    if (placed != null) {
      _controller.move(CenterOn(placed, pointZoom));
      return;
    }
    final reading = propertyMapPoint(
      boundary: property.boundary,
      mapPoint: property.mapPoint,
      addressPoint: property.addressPoint,
    );
    _controller.move(
      startMove(
        mapStart(
          boundary: boundary,
          features: features,
          visible: features,
          mapPoint: reading.source == MapPointSource.address
              ? reading.point
              : null,
        ),
      ),
    );
  }

  Future<void> _save() async {
    final center = _controller.center;
    if (center == null || _saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(propertyRepositoryProvider)
          .setMapPoint(widget.propertyId, center);
    } on Object catch (error) {
      // A refusal or a failed save; anything else is a bug and surfaces
      // (S05-21 AC3).
      if (!isWriteRefusal(error)) rethrow;
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(mapPointSaveFailedMessage)),
        );
      return;
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final property = ref.watch(propertyProvider(widget.propertyId));
    final layers = ref.watch(baseLayersProvider);
    final features = ref.watch(_placeOnMapFeaturesProvider(widget.propertyId));
    final failed = property.hasError || layers.hasError || features.hasError;
    final Widget body;
    if (property.hasValue && property.value == null) {
      body = const _Message(propertyMissingMessage);
    } else if (failed) {
      body = const _Message(propertyLoadFailedMessage);
    } else if (property.value case final Property found?
        when layers.hasValue && features.hasValue) {
      final boundary = readBoundary(found.boundary).area;
      final featureList = features.requireValue;
      _start(found, boundary, featureList);
      body = _Body(
        layer: layers.requireValue.defaultLayer,
        scene: buildMapScene(
          featureList,
          boundary,
          MapFilter.none(),
          null,
          // The property's own icons (S04-9); the defaults while they load.
          choices: ref.watch(
            symbolChoicesOrDefaultsProvider(widget.propertyId),
          ),
        ),
        controller: _controller,
        saving: _saving,
        onCancel: () => context.pop(),
        onSave: _save,
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }
    return Scaffold(
      appBar: AppBar(title: const Text(placeOnMapTitle)),
      body: body,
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
    required this.saving,
    required this.onCancel,
    required this.onSave,
  });

  final BaseLayer layer;
  final MapScene scene;
  final MapSurfaceController controller;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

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
                      child: _ZoomButtons(controller: controller),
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
              saving: saving,
              onCancel: onCancel,
              onSave: onSave,
            ),
          ),
        ],
      ),
    );
  }
}

/// "+" and "−", 48 dp each, for one-handed zoom (S03-8 AC14).
class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons({required this.controller});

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

/// The hint, "Cancel" and "Save", each button 56 dp high.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.controller,
    required this.saving,
    required this.onCancel,
    required this.onSave,
  });

  final MapSurfaceController controller;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const buttonSize = Size(0, _barButtonHeight);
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
                  child: Text(placeOnMapHint, style: theme.textTheme.bodyLarge),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                      onPressed: onCancel,
                      child: const Text(cancelLabel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => FilledButton(
                        style: FilledButton.styleFrom(minimumSize: buttonSize),
                        // Once the map is on screen, so it has a center.
                        onPressed: controller.view == null || saving
                            ? null
                            : onSave,
                        child: const Text(saveLabel),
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
