import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/data/database.dart' show Property;
import '../../core/data/location_service_provider.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/boundary_saved.dart';
import '../../core/domain/map/drawing.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geojson.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/map_shown.dart';
import '../../core/domain/map/map_views.dart' show featuresIn;
import '../../core/domain/map/new_feature_saved.dart';
import '../../core/map/map_credit.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';
import '../../core/map/map_surface.dart';
import '../../core/map/property_crosshair.dart';
import '../../core/platform/location_service.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/destructive.dart';
import '../../core/widgets/discard_guard.dart';
import 'boundary_sheet.dart' show BoundaryTexts, showBoundaryFinishSheet;
import 'crosshair.dart';
import 'drawing/drawing_bar.dart';
import 'drawing/drawing_controller.dart';
import 'drawing/drawing_scene.dart';
import 'map_data.dart' show mapFeaturesProvider;
import 'map_screen.dart'
    show
        findingPositionText,
        locationDeniedMessage,
        locationOffMessage,
        locationTimeoutMessage;
import 'network_watch.dart';

/// The drawing screen's own texts; the bar's are [DrawingTexts].
abstract final class DrawScreenTexts {
  /// In the bar while the imagery can't be reached, until the first point:
  /// after that its room is the acres' and the buttons'.
  static const noSignal =
      'No signal. Walk it with "Add my position", or draw it later.';

  /// Opened for a boundary the property has: only the Map tab changes one.
  static const hasBoundary =
      'This property has a boundary. Change it on the Map tab.';
}

/// Draws an area, a line or the boundary of a property for a screen outside
/// the Map tab (S15-1; D106), with the Map tab's own bar.
///
/// For a place, "Finish" opens the feature form with [type] and [name]
/// filled in; once that saves, this closes with what it gave. Leaving the
/// form comes back here, with the drawing as it was. The boundary is saved
/// here, and this closes with a [BoundarySaved]; total acres isn't touched.
///
/// Until then nothing is written, so a drawing that the phone cuts short
/// leaves nothing behind.
class DrawScreen extends ConsumerStatefulWidget {
  const DrawScreen({
    super.key,
    required this.propertyId,
    required this.target,
    this.type,
    this.name,
  });

  final String propertyId;
  final DrawingTarget target;

  /// A place's type and name as the form opens. Null for the user to choose.
  final MapFeatureType? type;
  final String? name;

  @override
  ConsumerState<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends ConsumerState<DrawScreen>
    with SheetAsking<DrawScreen>, MapNetworkWatch<DrawScreen> {
  final _map = MapSurfaceController();
  late final _drawing = DrawingController(widget.target);

  /// Leaving with points drawn, a tapped reminder included, and the
  /// boundary's save.
  late final _session = FormSession(
    inputs: () => [
      FormInput(_drawing.hasPoints, listenables: [_drawing]),
    ],
    ask: _confirmDiscard,
  );

  /// Set once the property is read: where the map starts, and whether it has
  /// a boundary already.
  var _started = false;
  var _hasBoundary = false;
  var _formOpen = false;

  /// "Discard this drawing?" while it shows.
  Future<bool>? _asking;

  @override
  void initState() {
    super.initState();
    unawaited(checkNetwork());
  }

  @override
  void dispose() {
    _session.dispose();
    _drawing.dispose();
    _map.dispose();
    super.dispose();
  }

  void _start(
    Property property,
    AreaGeometry? boundary,
    List<MapFeatureInfo> places,
  ) {
    if (_started) return;
    _started = true;
    _hasBoundary = property.boundary != null;
    _map.move(propertyStartMove(property, boundary, places));
  }

  void _addAtCenter() {
    if (_map.center case final center?) _drawing.add(center);
  }

  /// "Add my position". The answer is used only while this screen is what
  /// the user sees and the drawing still wants it.
  Future<void> _addMyPosition() async {
    if (_drawing.locating) return;
    final asked = ask();
    final finding = _drawing.startFinding();
    var wanted = false;
    final LocationResult result;
    try {
      result = await ref
          .read(locationServiceProvider)
          .currentPosition(timeout: locationTimeout);
    } finally {
      wanted = _drawing.endFinding(finding);
    }
    if (!asked.still || !wanted) return;
    switch (result) {
      case LocationFound(
        :final latitude,
        :final longitude,
        :final accuracyMeters,
      ):
        final point = GeoPoint(latitude, longitude);
        _drawing.add(point, accuracyMeters: accuracyMeters);
        _map.move(CenterOn(point, _map.zoom ?? pointZoom));
      case LocationPermissionDenied() || LocationPermissionDeniedForever():
        _say(locationDeniedMessage);
      case LocationOff():
        _say(locationOffMessage);
      case LocationTimedOut():
        _say(locationTimeoutMessage);
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// "Discard this drawing?": true for "Discard".
  Future<bool> _confirmDiscard() => _asking ??= showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(DrawingTexts.discardTitle),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(DrawingTexts.keepDrawing),
        ),
        TextButton(
          style: destructiveTextStyle(context),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(DrawingTexts.discard),
        ),
      ],
    ),
  ).then((discard) => discard ?? false).whenComplete(() => _asking = null);

  /// "Cancel" does what Back does.
  void _cancel() => unawaited(
    _session.back(() async {
      if (mounted) context.pop();
    }),
  );

  /// Another tool starts again, so with points drawn it asks first.
  Future<void> _changeTool(DrawingTool tool) async {
    if (_drawing.drawing.tool == tool) return;
    final asked = ask();
    if (_drawing.hasPoints && !await _confirmDiscard()) return;
    if (asked.still) _drawing.useTool(tool);
  }

  void _finish() {
    if (_formOpen || !_session.canSave) return;
    final geometry = _drawing.finish();
    if (geometry == null) return;
    if (geometry is AreaGeometry && widget.target == DrawingTarget.boundary) {
      unawaited(_saveBoundary(geometry));
    } else {
      unawaited(_openForm(geometry));
    }
  }

  Future<void> _openForm(Geometry geometry) async {
    final asked = ask();
    _formOpen = true;
    final Object? saved;
    try {
      saved = await context.push<Object?>(
        AppRoutes.newMapFeature(
          widget.propertyId,
          geometry: toGeoJson(geometry),
          type: widget.type?.name,
          name: widget.name,
        ),
      );
    } finally {
      _formOpen = false;
    }
    if (!asked.still || saved is! NewFeatureSaved) return;
    _session.leave();
    if (mounted) context.pop(saved);
  }

  /// "Property boundary" with what it measures; "Save" there writes it.
  Future<void> _saveBoundary(AreaGeometry area) => _session.save(
    confirm: () => showBoundaryFinishSheet(
      context,
      area: area,
    ).then((save) => save ?? false),
    write: () => ref
        .read(propertyRepositoryProvider)
        .setBoundary(widget.propertyId, area),
    refused: BoundaryTexts.saveFailed,
    done: (_) {
      _session.leave();
      context.pop(BoundarySaved(areaAcres(area)));
    },
  );

  /// The map as it is today, or what shows instead of it.
  Widget _body(BuildContext context) {
    final property = ref.watch(propertyProvider(widget.propertyId));
    final layers = ref.watch(baseLayersProvider);
    final features = ref.watch(mapFeaturesProvider(widget.propertyId));
    if (property.hasValue && property.value == null) {
      return const _Message(propertyMissingMessage);
    }
    if (property.hasError || layers.hasError || features.hasError) {
      return const _Message(propertyLoadFailedMessage);
    }
    final found = property.value;
    if (found == null || !layers.hasValue || !features.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final boundary = readBoundary(found.boundary).area;
    // Today's map, whatever year or filter the Map tab shows: what is drawn
    // here is added to today's.
    final places = [
      for (final place in featuresIn(MapShown.today, features.requireValue))
        place.item,
    ];
    _start(found, boundary, places);
    if (_blocked) return const _Message(DrawScreenTexts.hasBoundary);
    final layer = layers.requireValue.defaultLayer;
    final scene = buildMapScene(
      places,
      boundary,
      MapFilter.none(),
      null,
      choices: ref.watch(symbolChoicesOrDefaultsProvider(widget.propertyId)),
    );
    final zoomButtons = ref.watch(zoomButtonsProvider).value ?? false;
    return LayoutBuilder(
      builder: (context, constraints) => ListenableBuilder(
        listenable: _drawing,
        builder: (context, _) => Stack(
          children: [
            Positioned.fill(
              child: MapSurface(
                layer: layer,
                scene: scene.withSketch(
                  drawingSketch(_drawing.drawing),
                  drawingHandles(_drawing.drawing),
                ),
                controller: _map,
                doubleTapZoom: false,
                onTap: _drawing.add,
                onLongPress: _drawing.add,
                onTilesFailed: onTilesFailed,
                onTilesRecovered: onTilesRecovered,
              ),
            ),
            const Positioned.fill(
              child: MapCrosshair(key: ValueKey('draw-crosshair')),
            ),
            if (_drawing.locating)
              const Positioned(top: 8, left: 8, right: 8, child: _Finding()),
            if (zoomButtons)
              Positioned(
                right: 16,
                bottom:
                    MapCredit.heightFor(
                      context,
                      layer.attribution,
                      constraints.maxWidth,
                    ) +
                    8,
                child: MapZoomButtons(controller: _map),
              ),
          ],
        ),
      ),
    );
  }

  /// The property has a boundary, so there is none to draw here.
  bool get _blocked => _hasBoundary && widget.target == DrawingTarget.boundary;

  @override
  Widget build(BuildContext context) {
    final body = _body(context);
    return DiscardGuard(
      session: _session,
      child: Scaffold(
        appBar: AppBar(title: Text(drawTitle(widget.target, widget.type))),
        body: body,
        // Under the map, so a message shows over the map and never over
        // "Cancel" and "Finish".
        bottomNavigationBar: !_started || _blocked
            ? null
            : _CappedBar(
                above: MediaQuery.paddingOf(context).top + kToolbarHeight,
                child: ListenableBuilder(
                  listenable: _drawing,
                  builder: (context, _) => DrawingBar(
                    drawing: _drawing.drawing,
                    note: mapOffline && !_drawing.hasPoints
                        ? DrawScreenTexts.noSignal
                        : null,
                    accuracyMeters: _drawing.accuracyMeters,
                    locating: _drawing.locating,
                    onUndo: _drawing.undo,
                    onCancel: _cancel,
                    onFinish: _finish,
                    onAddPoint: _addAtCenter,
                    onAddMyPosition: _addMyPosition,
                    onTool: _changeTool,
                  ),
                ),
              ),
      ),
    );
  }
}

/// Keeps the map its room under a tall bar, as on the Map tab (D47): the
/// bar's text scrolls past the cap, and its buttons stay whole.
class _CappedBar extends StatelessWidget {
  const _CappedBar({required this.above, required this.child});

  /// What the map keeps where the screen allows it, and the least share of
  /// the space the bar may take where it doesn't: the Map tab's figures.
  static const _minMapHeight = 240.0;
  static const _minBarShare = 0.4;

  /// The height of the status bar and the app bar. Given, since the
  /// Scaffold hides the status bar's from this widget.
  final double above;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = math.max(0.0, constraints.maxHeight - above);
      final cap = math.max(room * _minBarShare, room - _minMapHeight);
      return ToolBarCap(overCap: constraints.maxHeight - cap, child: child);
    },
  );
}

/// "Finding your position…" at the top of the map.
class _Finding extends StatelessWidget {
  const _Finding();

  @override
  Widget build(BuildContext context) => const Card(
    key: ValueKey('finding-position'),
    child: Padding(
      padding: EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(width: 12),
          Expanded(child: Text(findingPositionText)),
        ],
      ),
    ),
  );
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
