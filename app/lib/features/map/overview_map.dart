import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/current_property.dart';
import '../../core/app/map_overview.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/overview.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';
import '../../core/map/map_surface.dart';
import '../../core/widgets/property_switcher_sheet.dart';
import '../../core/widgets/property_title.dart';
import 'map_buttons.dart';
import 'map_overlays.dart';
import 'network_watch.dart';
import 'not_on_map_sheet.dart';
import 'offline_banner.dart';
import 'overview_data.dart';
import 'overview_sheet.dart';

/// The overview's offline banner (S04-15 AC8; overview design 4.6): with no
/// imagery the markers, their names and sheets still work.
const overviewOfflineBannerText =
    "You're offline. Imagery you've viewed or saved still shows, and other "
    'areas stay blank until you reconnect. Your properties still show.';

/// The camera move for the overview's start (S04-12 AC4, overview design
/// 4.5).
CameraMove overviewCameraMove(OverviewStart start) => switch (start) {
  OverviewFit(:final bounds, :final padding, :final maxZoom) => FitToBounds(
    bounds,
    padding: padding,
    maxZoom: maxZoom,
  ),
  OverviewCenter(:final point, :final zoom) => CenterOn(point, zoom),
};

/// The zoom the markers are grouped at for the camera's [zoom]: rounded
/// down to a half level (S04-15 AC3; overview design 4.2). Markers are
/// grouped again only when it changes, so a pinch within one half level
/// doesn't regroup them, and the real spacing is never tighter than the
/// grouping assumed.
double overviewGroupingZoom(double zoom) => (zoom * 2).floorToDouble() / 2;

/// The Map tab's overview of all properties (MAP-14, D28, D29; S04-14,
/// S04-15).
///
/// A widget of its own, not a mode of the property's map, so no tool of
/// that map can run here, and leaving builds a fresh property map
/// (overview design 4.1). Its title reads "All properties" and opens
/// "Switch property"; there is no "Filters" and no legend, which belong to
/// one property. System back ends the overview and stays on the Map tab.
///
/// It draws one marker per placed property or group (S04-12), grouped at
/// the camera's zoom rounded down to a half level, and fits the camera by
/// `overviewStart` when it opens, when the placed points change and on
/// "Show all properties". A tap on a marker opens its sheet and changes
/// nothing; "Open map" there chooses the property (Q176). Its buttons are
/// "+", "−" and "Show all properties": no "Add", long-press, crosshair or
/// "Go to my location", and it asks for no position (NFR-8).
///
/// While any property isn't on the map, a card at the top left says how
/// many, and its "Show" opens "Not on the map", where each can be placed
/// (S04-16). With none placed, the camera shows Texas with the card.
class OverviewMap extends ConsumerStatefulWidget {
  const OverviewMap({super.key});

  @override
  ConsumerState<OverviewMap> createState() => _OverviewMapState();
}

class _OverviewMapState extends ConsumerState<OverviewMap>
    with MapNetworkWatch<OverviewMap> {
  final _controller = MapSurfaceController();

  /// The zoom the markers are grouped at, or null before the camera has
  /// one (S04-15 AC3).
  double? _groupZoom;

  /// The placed points the camera last fitted, by property id, so it fits
  /// again only when they change (S04-15 AC7).
  Map<String, GeoPoint>? _fittedPoints;

  /// The anchor of the marker whose sheet is open, drawn selected (S04-15
  /// AC4). The overview's own state: nothing about it is stored.
  String? _selection;

  /// The scene last built, and what it was built from.
  ({OverviewData data, double? zoom, String? selection})? _builtFrom;
  List<OverviewMarker> _markers = const [];
  MapScene _scene = buildOverviewScene(const []);

  /// The height of the snack bar showing, so the overlays sit above it
  /// (S03-32 AC6), as on the property's map.
  final _snackBarHeight = ValueNotifier<double>(0);
  late final _snackBarProbe = MapSnackBarProbe((height) {
    if (mounted) _snackBarHeight.value = height;
  });

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onCamera);
    unawaited(checkNetwork());
  }

  @override
  void dispose() {
    _controller.removeListener(_onCamera);
    _controller.dispose();
    _snackBarHeight.dispose();
    super.dispose();
  }

  /// The camera moved: the markers are grouped again when the half level
  /// changes (S04-15 AC3).
  void _onCamera() {
    final zoom = _controller.zoom;
    if (zoom == null || !mounted) return;
    final level = overviewGroupingZoom(zoom);
    if (level != _groupZoom) setState(() => _groupZoom = level);
  }

  /// Fits the camera to every placed property (S04-12 AC4).
  void _fitAll(OverviewData data) {
    _fittedPoints = _placedPoints(data);
    _move(
      overviewCameraMove(overviewStart([for (final p in data.placed) p.point])),
    );
  }

  /// Fits when the overview opens and again when the placed points change:
  /// a property placed, moved, removed or added (S04-15 AC7). A rename or
  /// new acres leaves them as they are.
  void _fitWhenPlacedChange(OverviewData data) {
    final fitted = _fittedPoints;
    if (fitted != null && mapEquals(fitted, _placedPoints(data))) return;
    _fitAll(data);
  }

  static Map<String, GeoPoint> _placedPoints(OverviewData data) => {
    for (final placed in data.placed) placed.id: placed.point,
  };

  void _move(CameraMove move) {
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

  /// The scene for [data] at the grouping zoom, built again only when the
  /// data, the zoom or the selection changes. No marker shows before the
  /// camera has a zoom, so none is grouped for a zoom it isn't at.
  MapScene _sceneFor(OverviewData data) {
    final from = _builtFrom;
    if (from != null &&
        identical(from.data, data) &&
        from.zoom == _groupZoom &&
        from.selection == _selection) {
      return _scene;
    }
    final zoom = _groupZoom;
    _markers = zoom == null
        ? const []
        : groupOverviewMarkers(data.placed, zoom);
    _scene = buildOverviewScene(_markers, selection: _selection);
    _builtFrom = (data: data, zoom: zoom, selection: _selection);
    return _scene;
  }

  /// A marker was tapped: its sheet, with the marker drawn selected while
  /// it is open (S04-15 AC4). The tap itself changes nothing.
  Future<void> _openMarker(String anchorId) async {
    if (_selection != null) return;
    OverviewMarker? marker;
    for (final m in _markers) {
      if (m.anchor.id == anchorId) marker = m;
    }
    if (marker == null) return;
    setState(() => _selection = anchorId);
    final result = await showOverviewMarkerSheet(
      context,
      propertyIds: marker.memberIds,
    );
    if (!mounted) return;
    setState(() => _selection = null);
    switch (result) {
      case OverviewZoomIn(:final points):
        // No deeper than propertyZoom (S04-15 AC6).
        _move(overviewCameraMove(overviewStart(points)));
      case OverviewOpenMap(:final propertyId):
        await _openMap(propertyId);
      case null:
        break;
    }
  }

  /// "Open map": the property becomes current, which ends the overview
  /// (D28), and the Map tab shows its map where `mapStart` says (S04-15
  /// AC5), the property that was already current included. The overview
  /// ends once the choice is read back (`CurrentPropertySelector.select`),
  /// so the property that was current isn't drawn on the way.
  Future<void> _openMap(String propertyId) =>
      selectCurrentProperty(ref, propertyId);

  @override
  Widget build(BuildContext context) {
    final layers = ref.watch(baseLayersProvider);
    final data = ref.watch(overviewDataProvider);
    final Widget body;
    if (layers.hasError) {
      body = const _Centered("The map's imagery settings couldn't be read.");
    } else if (data.hasError) {
      body = const _Centered("Your properties couldn't be loaded.");
    } else if (!layers.hasValue || !data.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final overview = data.requireValue;
      _fitWhenPlacedChange(overview);
      final layer = layers.requireValue.defaultLayer;
      final offline = mapOffline;
      body = LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            Positioned.fill(
              child: MapSurface(
                layer: layer,
                scene: _sceneFor(overview),
                controller: _controller,
                onPropertyTap: _openMarker,
                onTilesFailed: onTilesFailed,
                onTilesRecovered: onTilesRecovered,
              ),
            ),
            Positioned.fill(
              key: const ValueKey('map-overlays'),
              child: MapOverlays(
                attribution: layer.attribution,
                snackBarHeight: _snackBarHeight,
                bodyHeight: constraints.maxHeight,
                statusCards: [
                  if (overview.placement.notOnMap case final missing
                      when missing.isNotEmpty)
                    NotOnMapCard(
                      count: missing.length,
                      onShow: () => showNotOnMapSheet(context),
                    ),
                  if (offline)
                    const OfflineBanner(text: overviewOfflineBannerText),
                ],
                bottomCard: null,
                buttons: MapButtons(
                  controller: _controller,
                  last: IconButton.filled(
                    style: mapButtonStyle(),
                    tooltip: OverviewTexts.showAll,
                    onPressed: () => _fitAll(overview),
                    icon: const Icon(Icons.zoom_out_map),
                  ),
                ),
                action: null,
                // The fit centers the markers, and a single marker or group
                // sits at the map's center: the status cards (S04-16's card
                // and the offline banner) end above it and scroll, as they
                // do above the crosshair (D03-140), so it can be tapped at
                // any text size.
                keepCenterClear: true,
              ),
            ),
          ],
        ),
      );
    }
    // System back returns to the current property's map (S04-14 AC4).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(mapOverviewProvider.notifier).end();
      },
      child: ScaffoldMessenger(
        child: Scaffold(
          appBar: AppBar(
            title: const PropertyTitle(
              name: allPropertiesLabel,
              offerAllProperties: true,
            ),
          ),
          body: body,
          // Not a button: it reports the snack bar's height (S03-32 AC6).
          floatingActionButton: const SizedBox.shrink(),
          floatingActionButtonLocation: _snackBarProbe,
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
