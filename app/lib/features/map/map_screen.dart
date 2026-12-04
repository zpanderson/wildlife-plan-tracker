import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';

import '../../core/app/current_property.dart';
import '../../core/app/map_overview.dart';
import '../../core/app/property_labels.dart' show placeOnMapLabel;
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/drawing.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geojson.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/map/base_layer.dart';
import '../../core/map/map_credit.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';
import '../../core/map/map_surface.dart';
import '../../core/platform/address_lookup.dart';
import '../../core/platform/location_service.dart';
import '../../core/widgets/add_property_prompt.dart';
import '../../core/widgets/property_title.dart';
import 'add_sheet.dart';
import 'boundary_sheet.dart';
import 'crosshair.dart';
import 'drawing/drawing_bar.dart';
import 'drawing/drawing_scene.dart';
import 'feature_form_screen.dart';
import 'feature_sheet.dart';
import 'filters_sheet.dart';
import 'legend_card.dart';
import 'map_data.dart';
import 'move_point.dart';
import 'overview_map.dart';

/// The banner shown offline, or when tiles fail to load (S03-8 AC8, as
/// S03-28 AC4 words it now that imagery can be saved).
const offlineBannerText =
    "You're offline. Imagery you've viewed or saved still shows, and other "
    'areas stay blank until you reconnect. Your map features and GPS still '
    'work.';

/// The card shown with nothing to fit (S03-8 AC6, S04-4 AC5). S04-11
/// removed S04-4's longer address sentence; S04-3 AC10 brings back
/// [emptyMapAddressSentence], only where suggestions can work.
const emptyMapTitle = 'Put your property on the map';
const emptyMapMessage =
    'Draw your boundary or add a point, and the map will show it here.';

/// The card's sentence after [emptyMapMessage], only while the address
/// lookup is available and the offline banner isn't showing (S04-3 AC10).
const emptyMapAddressSentence =
    'Or type its address in Edit property and pick a suggestion.';

/// The card's button that opens "Add to the map" (S03-9 AC1).
const addPointLabel = 'Add a point';

/// The map's FAB, which opens "Add to the map" (S03-9 AC1).
const addLabel = 'Add';

/// The card's button that draws the boundary (S03-12 AC1).
const drawBoundaryLabel = 'Draw boundary';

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
/// with its boundary and features, or, after "All properties", the
/// overview of every property (S04-14, D28).
///
/// With [focusFeatureId] (`/map?propertyId=…&featureId=…`, S03-10 AC9), it
/// centers on that feature of property [focusPropertyId] and opens its
/// sheet; a shape this version can't read opens the sheet without moving
/// the camera. Such a route ends the overview (S04-14 AC5).
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key, this.focusPropertyId, this.focusFeatureId});

  final String? focusPropertyId;
  final String? focusFeatureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentPropertyProvider);
    final overview = ref.watch(mapOverviewProvider);
    if (current.hasValue) {
      final property = current.value;
      if (property != null) {
        final focus = focusFeatureId;
        if (overview) {
          // The overview is its own widget, so no tool of the property's
          // map can run in it, and leaving it builds a fresh property map
          // that starts where mapStart says (overview design 4.1).
          if (focus == null) return const OverviewMap();
          // A route that names a feature ends the overview here, since
          // OpensForProperty selects only when it first opens (R6.4). A
          // provider can't change while the tree builds; the property's
          // map shows from this frame on.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) ref.read(mapOverviewProvider.notifier).end();
          });
        }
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

  /// The feature to center on with its sheet open (S03-10 AC9).
  final String? focusFeatureId;

  @override
  ConsumerState<_PropertyMap> createState() => _PropertyMapState();
}

class _PropertyMapState extends ConsumerState<_PropertyMap> {
  final _controller = MapSurfaceController();

  /// The property the camera last fitted, so it fits again only when the
  /// tab opens or the current property changes (S03-8 AC6).
  String? _fittedPropertyId;

  /// The property's map point (placed or the address's) when the camera
  /// last looked at it, so the camera moves when it is set, moved or
  /// removed (S04-4 AC6).
  GeoPoint? _seenPropertyPoint;

  /// The network check said the tile server can't be reached.
  var _offline = false;

  /// The phone's address lookup said it is available, so the empty card
  /// may speak of suggestions (S04-3 AC10).
  var _lookupAvailable = false;

  /// The surface said tiles failed to load.
  var _tilesFailing = false;

  /// A tile has loaded from the network since the tab opened, so a late
  /// "offline" from the network check is out of date (S03-32 AC10).
  var _tileLoaded = false;

  /// The height of the snack bar showing, as the Scaffold lays it out, so
  /// the overlays sit above it (S03-32 AC6).
  final _snackBarHeight = ValueNotifier<double>(0);
  late final _snackBarProbe = _SnackBarProbe((height) {
    if (mounted) _snackBarHeight.value = height;
  });

  /// The Map tab's own messenger, below this state's context, so its
  /// messages show in the Map tab's Scaffold, which lifts the overlays over
  /// them (S03-32 AC6). `ScaffoldMessenger.of(context)` here would find the
  /// app's messenger above it.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  /// "Go to my location"'s dot; it doesn't follow the phone (NFR-8).
  GeoPoint? _myLocation;
  var _locating = false;

  /// "Point at my location" is waiting for a fix (S03-9 AC2).
  var _findingPosition = false;

  /// "Point at the center of the map": the crosshair shows (S03-9 AC4).
  var _placingAtCenter = false;

  /// The feature form is open, so a second gesture doesn't open another.
  var _formOpen = false;

  /// The feature whose sheet is open, drawn selected (S03-10 AC1).
  String? _selected;

  /// The legend card shows (S03-13 AC6).
  var _legendOpen = false;

  /// "Move": the point being moved, and where it is now (S03-10 AC5).
  MapFeatureInfo? _moving;
  GeoPoint? _movedTo;

  /// The route's feature, waiting for the features to load (S03-10 AC9).
  String? _focus;

  /// A line, an area or the boundary being drawn (S03-11, S03-12), and the
  /// accuracy of its last point from "Add my position".
  Drawing? _drawing;
  double? _drawingAccuracy;

  /// A shape whose points are being moved (S03-11 AC6): the edit, the id of
  /// what it belongs to (a feature's, or [boundaryId]), the feature (null
  /// for the boundary), and whether a handle is held.
  ShapeEdit? _edit;
  String? _editId;
  MapFeatureInfo? _editFeature;
  var _handleHeld = false;
  var _savingShape = false;

  /// The boundary was deleted: the camera fits the features once the map
  /// has caught up (S03-12 AC7).
  var _refitWithoutBoundary = false;

  /// The scene without the shape being edited, worked out once per scene
  /// and shape, so the layers under the moving shape stay as they are
  /// (map design 3.7).
  ({MapScene from, String id, MapScene scene})? _hidden;

  /// One position request at a time, from either button.
  bool get _busy => _locating || _findingPosition;

  /// A drawing or editing tool is running: taps add points, features and
  /// the boundary aren't opened, and double-tap zoom is off (S03-11 AC1).
  bool get _toolRunning => _drawing != null || _edit != null;

  @override
  void initState() {
    super.initState();
    _focus = widget.focusFeatureId;
    unawaited(_checkNetwork());
    unawaited(_checkAddressLookup());
  }

  /// Asks once whether the phone's address lookup is available (S04-3
  /// AC10). It sends nothing.
  Future<void> _checkAddressLookup() async {
    try {
      final available = await ref.read(addressLookupProvider).isAvailable();
      if (mounted && available) setState(() => _lookupAvailable = true);
    } on Object {
      // No sentence.
    }
  }

  @override
  void didUpdateWidget(_PropertyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final focus = widget.focusFeatureId;
    if (focus != null && focus != oldWidget.focusFeatureId) _focus = focus;
    if (widget.property.id != oldWidget.property.id) {
      // Another property is current, by any route: every tool belonged to
      // the last one, so each ends and nothing is saved to it (D25, A6,
      // S04-5 AC4).
      _endDrawing();
      _endEdit();
      _moving = null;
      _movedTo = null;
      _placingAtCenter = false;
      _selected = null;
      // An open feature sheet, the "Add to the map" sheet or a dialog of
      // the last property's closes; its caller then sees no result.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.settings is Page);
      });
    }
  }

  /// Whether this property's map is what the user sees (S04-30): the Map
  /// tab is the shell's current branch, this map is built (not the
  /// overview, nor another property's), and no route is pushed over it,
  /// in the tab's navigator (a sheet) or over the shell (a screen or a
  /// dialog). A position found while it isn't showing is dropped, as if
  /// the user had canceled (S04-30 AC1).
  bool get _showing {
    if (!mounted) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell == null) return true;
    final branches = shell.route.branches;
    final index = shell.currentIndex;
    if (index < 0 || index >= branches.length) return false;
    final navigator = Navigator.maybeOf(context);
    if (navigator == null ||
        !identical(branches[index].navigatorKey.currentState, navigator)) {
      return false;
    }
    return ModalRoute.of(shell.context)?.isCurrent ?? true;
  }

  /// Whether the Map tab's title may open "Switch property": not while a
  /// drawing, a shape edit, "Move" or the crosshair runs (S04-5 AC3), as
  /// the legend button.
  bool get _canSwitchProperty =>
      !_toolRunning && _moving == null && !_placingAtCenter;

  /// Centers on the route's feature and opens its sheet, once the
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
          PointGeometry(:final point) => CenterOn(point, pointZoom),
          _ => FitToBounds(boundsOf(shape)),
        });
      }
      _openFeature(feature.id);
    });
  }

  /// A feature tapped on the map: its sheet (S03-10 AC1).
  Future<void> _openFeature(String featureId) async {
    if (_moving != null || _placingAtCenter || _formOpen || _toolRunning) {
      return;
    }
    setState(() => _selected = featureId);
    final result = await showFeatureSheet(
      context,
      propertyId: widget.property.id,
      featureId: featureId,
      // The sheet's messages show in the Map tab, over "Add" (S04-32 AC1).
      onMessage: _showMessage,
    );
    if (!mounted) return;
    setState(() => _selected = null);
    if (result == null) return;
    final features = ref.read(mapFeaturesProvider(widget.property.id)).value;
    MapFeatureInfo? feature;
    for (final f in features ?? const <MapFeatureInfo>[]) {
      if (f.id == featureId) feature = f;
    }
    if (feature == null) return;
    switch (result) {
      case FeatureSheetResult.move:
        if (feature.geometry is PointGeometry) {
          setState(() {
            _moving = feature;
            _movedTo = null;
          });
        }
      case FeatureSheetResult.editShape:
        _startEdit(feature.id, feature.geometry, feature: feature);
    }
  }

  // -------------------------------------------------------------------------
  // Drawing a line, an area or the boundary (S03-11 AC1 to AC5, S03-12 AC1,
  // AC2)

  void _startDrawing(DrawingTarget target) {
    if (_toolRunning || _moving != null) return;
    setState(() {
      _placingAtCenter = false;
      _selected = null;
      _drawing = Drawing(target);
      _drawingAccuracy = null;
    });
  }

  void _endDrawing() {
    _drawing = null;
    _drawingAccuracy = null;
  }

  void _setDrawing(Drawing drawing, {double? accuracyMeters}) => setState(() {
    _drawing = drawing;
    _drawingAccuracy = accuracyMeters;
  });

  /// A tap, a long-press or "Add point" adds a point there.
  void _addPoint(GeoPoint point) {
    final drawing = _drawing;
    if (drawing == null || _formOpen) return;
    _setDrawing(drawing.add(point));
  }

  /// "Add point": a point at the crosshair, the camera's center.
  void _addPointAtCenter() {
    final center = _controller.center;
    if (center != null) _addPoint(center);
  }

  /// "Add my position": one fix, with a 30-second timeout (NFR-8), and its
  /// accuracy line; S03-9 AC3's messages when there is none (S03-11 AC1).
  Future<void> _addMyPosition() async {
    if (_busy || _drawing == null) return;
    setState(() => _findingPosition = true);
    final LocationResult result;
    try {
      result = await ref
          .read(locationServiceProvider)
          .currentPosition(timeout: locationTimeout);
    } finally {
      if (mounted) setState(() => _findingPosition = false);
    }
    final drawing = _drawing;
    // The map isn't showing as the fix comes: no point and no message, as
    // if the user had canceled (S04-30 AC1).
    if (!_showing || drawing == null) return;
    if (result case LocationFound(
      :final latitude,
      :final longitude,
      :final accuracyMeters,
    )) {
      final point = GeoPoint(latitude, longitude);
      _setDrawing(drawing.add(point), accuracyMeters: accuracyMeters);
      // The point is in view, at the zoom the user chose.
      _controller.move(CenterOn(point, _controller.zoom ?? pointZoom));
    } else {
      _showLocationError(result);
    }
  }

  void _undoPoint() {
    final drawing = _drawing;
    if (drawing != null) _setDrawing(drawing.undo());
  }

  /// "Discard this drawing?" with "Keep drawing" and "Discard" (S03-11 AC4);
  /// true for "Discard".
  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(DrawingTexts.discardTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(DrawingTexts.keepDrawing),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(DrawingTexts.discard),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  /// "Cancel", or system back: with points, asks first (S03-11 AC4).
  Future<void> _cancelDrawing() async {
    final drawing = _drawing;
    if (drawing == null) return;
    if (drawing.points.isNotEmpty && !await _confirmDiscard()) return;
    if (mounted && identical(_drawing, drawing)) setState(_endDrawing);
  }

  /// "Points", "Rectangle" or "Circle": with points drawn, asks first
  /// (S03-11 AC5).
  Future<void> _changeTool(DrawingTool tool) async {
    final drawing = _drawing;
    if (drawing == null || drawing.tool == tool) return;
    if (drawing.points.isNotEmpty && !await _confirmDiscard()) return;
    if (mounted && identical(_drawing, drawing)) {
      _setDrawing(drawing.withTool(tool));
    }
  }

  /// "Finish" (S03-11 AC2, S03-12 AC2): an error goes in the bar and
  /// drawing goes on; otherwise the feature form, or for the boundary its
  /// sheet. Leaving either without saving goes back to the drawing.
  Future<void> _finishDrawing() async {
    final drawing = _drawing;
    if (drawing == null || _formOpen) return;
    final finished = drawing.finish();
    final geometry = finished.geometry;
    if (geometry == null) {
      _setDrawing(finished.drawing!, accuracyMeters: _drawingAccuracy);
      return;
    }
    if (drawing.target == DrawingTarget.boundary) {
      await _saveBoundary(drawing, geometry as AreaGeometry);
      return;
    }
    final saved = await _pushForm(geometry);
    if (!mounted || saved == null || !identical(_drawing, drawing)) return;
    setState(_endDrawing);
    _announceAdded(saved);
  }

  /// The boundary's sheet "Property boundary" with its acreage; "Save"
  /// stores it, fits the camera to it, and offers its acreage as total
  /// acres (S03-12 AC2, AC3).
  Future<void> _saveBoundary(Drawing drawing, AreaGeometry area) async {
    _formOpen = true;
    final bool? save;
    try {
      save = await showBoundaryFinishSheet(context, area: area);
    } finally {
      _formOpen = false;
    }
    if (!mounted || save != true || !identical(_drawing, drawing)) return;
    final repository = ref.read(propertyRepositoryProvider);
    if (!await _written(repository.setBoundary(widget.property.id, area))) {
      _showMessage(BoundaryTexts.saveFailed);
      return;
    }
    if (!mounted) return;
    setState(_endDrawing);
    _controller.move(FitToBounds(boundsOf(area)));
    await _offerBoundaryAcres(areaAcres(area));
  }

  /// S03-12 AC3's offer, with the property as stored now.
  Future<void> _offerBoundaryAcres(double? acres) async {
    final property = await ref
        .read(propertyRepositoryProvider)
        .getById(widget.property.id);
    if (!mounted || property == null) return;
    await useBoundaryAcres(
      context,
      ref,
      property: property,
      boundaryAcres: acres,
      onMessage: _showMessage,
    );
  }

  // -------------------------------------------------------------------------
  // The boundary's sheet (S03-12 AC6, AC7)

  /// The boundary tapped, or "Edit property boundary": its sheet.
  Future<void> _openBoundary() async {
    if (_moving != null || _placingAtCenter || _formOpen || _toolRunning) {
      return;
    }
    final result = await showBoundarySheet(
      context,
      propertyId: widget.property.id,
      onMessage: _showMessage,
    );
    if (!mounted || result == null) return;
    switch (result) {
      case BoundarySheetResult.editShape:
        final reading = await ref
            .read(propertyRepositoryProvider)
            .getBoundary(widget.property.id);
        if (!mounted) return;
        _startEdit(boundaryId, reading.area);
      case BoundarySheetResult.deleted:
        setState(() => _refitWithoutBoundary = true);
    }
  }

  // -------------------------------------------------------------------------
  // Moving a shape's points (S03-11 AC6, S03-12 AC6)

  /// "Edit shape" on a line or an area of one part, a feature's (with
  /// [feature]) or the boundary's ([boundaryId]).
  void _startEdit(String id, Geometry? shape, {MapFeatureInfo? feature}) {
    if (!canEditShape(shape)) return;
    setState(() {
      _edit = switch (shape) {
        final LineGeometry line => ShapeEdit.line(line),
        final AreaGeometry area => ShapeEdit.area(area),
        _ => null,
      };
      _editId = id;
      _editFeature = feature;
      _handleHeld = false;
    });
  }

  void _endEdit() {
    _edit = null;
    _editId = null;
    _editFeature = null;
    _handleHeld = false;
    _savingShape = false;
  }

  /// A handle moves: the shape and its measurement follow, and only its two
  /// edges are checked. The first position of a drag starts a move that
  /// "Undo" takes back.
  void _onVertexDrag(String id, int index, GeoPoint point) {
    final edit = _edit;
    if (edit == null || id != _editId || index >= edit.points.length) return;
    final start = !_handleHeld;
    setState(() {
      _handleHeld = true;
      _edit = edit.drag(index, point, start: start);
    });
  }

  void _onVertexDragEnd(String id, int index) {
    if (id == _editId) _handleHeld = false;
  }

  void _undoMove() {
    final edit = _edit;
    if (edit != null) setState(() => _edit = edit.undo());
  }

  /// "Cancel", or system back: the shape stays as it was saved.
  void _cancelEdit() => setState(_endEdit);

  /// "Save": the full check, then one write, so the shape's history gets
  /// one change (S03-7 AC17). The boundary's acreage is then offered when
  /// it changed (S03-12 AC6).
  Future<void> _saveEdit() async {
    final edit = _edit;
    final id = _editId;
    if (edit == null || id == null || _savingShape) return;
    final saved = edit.save();
    final geometry = saved.geometry;
    if (geometry == null) {
      setState(() => _edit = saved.edit);
      return;
    }
    if (!edit.changed) {
      setState(_endEdit);
      return;
    }
    setState(() => _savingShape = true);
    final Future<Object> write = id == boundaryId
        ? ref
              .read(propertyRepositoryProvider)
              .setBoundary(widget.property.id, geometry as AreaGeometry)
        : ref
              .read(mapFeatureRepositoryProvider)
              .setGeometry(id, toGeoJson(geometry));
    if (!await _written(write)) {
      if (mounted) setState(() => _savingShape = false);
      _showMessage(DrawingTexts.saveFailed);
      return;
    }
    if (!mounted) return;
    setState(_endEdit);
    if (id == boundaryId) {
      final before = areaAcres(edit.original as AreaGeometry);
      final after = areaAcres(geometry as AreaGeometry);
      final changed =
          before == null ||
          after == null ||
          roundAcres(before) != roundAcres(after);
      if (changed) await _offerBoundaryAcres(after);
    }
  }

  /// Whether [write] succeeded. A refusal from the write path (an
  /// `ArgumentError` for a rule, a `StateError` for a row that's gone) or a
  /// failed write gives false; the screen says so and the tool goes on.
  static Future<bool> _written(Future<Object> write) async {
    try {
      await write;
      return true;
    } on Exception {
      return false;
    } on ArgumentError {
      return false;
    } on StateError {
      return false;
    }
  }

  /// System back while a tool runs does what its "Cancel" does (S03-11
  /// AC4), and so it does while the crosshair of "Point at the center of
  /// the map" shows (S03-32 AC7).
  void _onBack() {
    if (_placingAtCenter) {
      _cancelPlacing();
    } else if (_drawing != null) {
      unawaited(_cancelDrawing());
    } else if (_edit != null) {
      _cancelEdit();
    }
  }

  /// The scene with the shape being drawn or edited over it.
  MapScene _sceneWithTool(MapScene scene) {
    final drawing = _drawing;
    if (drawing != null) {
      return scene.withSketch(drawingSketch(drawing), drawingHandles(drawing));
    }
    final edit = _edit;
    final id = _editId;
    if (edit == null || id == null) return scene;
    var hidden = _hidden;
    if (hidden == null || !identical(hidden.from, scene) || hidden.id != id) {
      hidden = _hidden = (
        from: scene,
        id: id,
        scene: id == boundaryId
            ? scene.hiding(withoutBoundary: true)
            : scene.hiding(featureId: id),
      );
    }
    return hidden.scene.withSketch(
      editSketch(edit, feature: _editFeature),
      editHandles(edit, id),
    );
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
    // The map isn't showing as the fix comes: no dialog and no message, as
    // if the user had canceled (S04-30 AC1).
    if (!_showing || _moving == null) return;
    if (result case LocationFound(
      :final latitude,
      :final longitude,
      :final accuracyMeters,
    )) {
      final point = GeoPoint(latitude, longitude);
      setState(() => _movedTo = point);
      _controller.move(CenterOn(point, _controller.zoom ?? pointZoom));
      await _confirmMove(point, accuracyMeters: accuracyMeters);
    } else {
      _showLocationError(result);
    }
  }

  /// "Move Feeder 4 here?" with "Cancel" and "Move" (S03-10 AC5). "Move"
  /// saves the point there; "Cancel" puts it back and keeps moving.
  Future<void> _confirmMove(GeoPoint to, {double? accuracyMeters}) async {
    final feature = _moving;
    if (feature == null) return;
    final propertyId = widget.property.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => MovePointDialog(
        name: feature.name,
        to: to,
        accuracyMeters: accuracyMeters,
      ),
    );
    // Another property became current while the dialog was open: the move
    // ended with it, and nothing is saved to the last one's point (S04-5
    // AC4).
    if (!mounted ||
        _moving?.id != feature.id ||
        widget.property.id != propertyId) {
      return;
    }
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
    _snackBarHeight.dispose();
    super.dispose();
  }

  /// Asks the network check once whether the tile server answers (S02-4).
  Future<void> _checkNetwork() async {
    try {
      final layers = await ref.read(baseLayersProvider.future);
      final online = await ref
          .read(networkCheckProvider)
          .isOnline(layers.defaultLayer.origin);
      // An answer that comes after a tile has loaded from the network is
      // out of date: the tiles got through (S03-32 AC10).
      if (!mounted || online || _tileLoaded) return;
      setState(() => _offline = true);
    } on Object {
      // No banner from the check; the tiles still report failures.
    }
  }

  void _onTilesFailed() {
    if (mounted) setState(() => _tilesFailing = true);
  }

  /// The first tile from the network since the tab opened, or the first
  /// after failures (S03-8 AC8).
  void _onTilesRecovered() {
    if (!mounted) return;
    setState(() {
      _tileLoaded = true;
      _tilesFailing = false;
      _offline = false;
    });
  }

  /// Moves the camera to where [view] starts once per property (S03-8 AC6,
  /// S04-4 AC1), and again when the property's map point is set, moved or
  /// removed while it has no boundary and no feature with a shape (S04-4
  /// AC6). Adding, moving or deleting a feature never moves it.
  void _fitOnce(String propertyId, MapView view) {
    final point = view.propertyPoint;
    if (_fittedPropertyId == propertyId) {
      if (point == _seenPropertyPoint) return;
      _seenPropertyPoint = point;
      if (view.start is MapStartPropertyPoint || view.start is MapStartTexas) {
        _fitTo(view.start);
      }
      return;
    }
    _fittedPropertyId = propertyId;
    _seenPropertyPoint = point;
    _myLocation = null;
    _fitTo(view.start);
  }

  /// Moves the camera to [start] (S04-4 AC1): the bounds, one point at
  /// zoom 17, the property's map point at zoom 15, or Texas.
  void _fitTo(MapStart start) {
    final move = startMove(start);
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
        _controller.move(CenterOn(point, pointZoom));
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

  /// "Add" and the card's "Add a point" (S03-9 AC1): points, lines and
  /// areas (S03-11), and the boundary (S03-12), or its sheet when there is
  /// one ("Edit property boundary").
  Future<void> _openAddSheet() async {
    if (_busy || _formOpen || _toolRunning) return;
    final hasBoundary = widget.property.boundary != null;
    final choice = await showAddToMapSheet(context, hasBoundary: hasBoundary);
    if (!mounted || choice == null) return;
    switch (choice) {
      case AddToMapChoice.pointAtMyLocation:
        await _addPointAtMyLocation();
      case AddToMapChoice.pointAtCenter:
        setState(() => _placingAtCenter = true);
      case AddToMapChoice.line:
        _startDrawing(DrawingTarget.line);
      case AddToMapChoice.area:
        _startDrawing(DrawingTarget.area);
      case AddToMapChoice.boundary:
        if (hasBoundary) {
          await _openBoundary();
        } else {
          _startDrawing(DrawingTarget.boundary);
        }
    }
  }

  /// One fix, with a 30-second timeout, then the form at it (S03-9 AC2).
  Future<void> _addPointAtMyLocation() async {
    if (_busy) return;
    final propertyId = widget.property.id;
    setState(() => _findingPosition = true);
    final LocationResult result;
    try {
      result = await ref
          .read(locationServiceProvider)
          .currentPosition(timeout: locationTimeout);
    } finally {
      if (mounted) setState(() => _findingPosition = false);
    }
    // Another property became current while the phone looked: the point
    // was for the last one, so no form opens (S04-5 AC4). Nor does one
    // when the map isn't showing as the fix comes (another tab, a pushed
    // screen, a sheet or dialog over it): no form and no message, as if
    // the user had canceled (S04-30 AC1).
    if (!_showing || widget.property.id != propertyId) return;
    if (result case LocationFound(
      :final latitude,
      :final longitude,
      :final accuracyMeters,
    )) {
      await _openForm(
        GeoPoint(latitude, longitude),
        accuracyMeters: accuracyMeters,
      );
    } else {
      _showLocationError(result);
    }
  }

  /// A long-press places a point there (S03-9 AC4). While drawing it adds
  /// a point, as a tap does (S03-11 AC1); while editing it does nothing.
  /// While the crosshair of "Point at the center of the map" shows, it ends
  /// that first (S03-32 AC8).
  void _onLongPress(GeoPoint point) {
    if (_drawing != null) return _addPoint(point);
    if (_busy || _moving != null || _edit != null) return;
    if (_placingAtCenter) setState(() => _placingAtCenter = false);
    _openForm(point);
  }

  /// A tap adds a point while drawing (S03-11 AC1).
  void _onTap(GeoPoint point) {
    if (_drawing != null) _addPoint(point);
  }

  /// "Place point": a point at the camera's center (S03-9 AC4).
  void _placeAtCenter() {
    final center = _controller.center;
    setState(() => _placingAtCenter = false);
    if (center != null) _openForm(center);
  }

  void _cancelPlacing() => setState(() => _placingAtCenter = false);

  /// Opens the feature form for a point at [point], and says "Feeder 4
  /// added" once it is saved (S03-9 AC6). A point saved outside what the
  /// map shows is brought to its center, at the same zoom (S03-32 AC5).
  Future<void> _openForm(GeoPoint point, {double? accuracyMeters}) async {
    final saved = await _pushForm(
      PointGeometry(point),
      accuracyMeters: accuracyMeters,
    );
    if (!mounted || saved == null) return;
    final at = switch (saved.feature.geometry) {
      PointGeometry(:final point) => point,
      _ => point,
    };
    final bounds = _controller.visibleBounds;
    final zoom = _controller.zoom;
    if (bounds != null && zoom != null && !bounds.contains(at)) {
      _controller.move(CenterOn(at, zoom));
    }
    _announceAdded(saved);
  }

  /// The feature form for a new feature of [geometry] (S03-9 AC5, S03-11
  /// AC2); the saved feature, or null when it was left unsaved.
  Future<NewFeatureSaved?> _pushForm(
    Geometry geometry, {
    double? accuracyMeters,
  }) async {
    if (_formOpen) return null;
    _formOpen = true;
    try {
      final result = await context.push<Object?>(
        AppRoutes.newMapFeature(
          widget.property.id,
          geometry: toGeoJson(geometry),
          accuracyMeters: accuracyMeters,
        ),
      );
      return result is NewFeatureSaved ? result : null;
    } finally {
      _formOpen = false;
    }
  }

  /// "Feeder 4 added" (S03-9 AC6); when the filters hide the new feature,
  /// "Feeder 4 added. Your filters hide it." with "Show", which shows its
  /// activity and type again and sets any year (S03-13 AC5, S04-31 AC1).
  void _announceAdded(NewFeatureSaved saved) {
    final id = widget.property.id;
    final filter = ref.read(mapFilterProvider(id)).value ?? MapFilter.none();
    final years = ref.read(entryYearsByFeatureProvider(id)).value ?? const {};
    final feature = saved.feature;
    if (visibleFeatures([feature], filter, years).isNotEmpty) {
      _showMessage(FeatureFormTexts.added(saved.name));
      return;
    }
    _showMessage(
      MapFilterTexts.addedButHidden(saved.name),
      action: SnackBarAction(
        label: MapFilterTexts.show,
        onPressed: () => unawaited(showHiddenFeature(ref, id, feature)),
      ),
    );
  }

  /// Saves [filter] for property [propertyId] on this phone (S03-7 AC7);
  /// the map follows it.
  void _saveFilter(String propertyId, MapFilter filter) {
    unawaited(
      ref
          .read(mapFilterStoreProvider)
          .save(propertyId, filter)
          .catchError((Object _) {}),
    );
  }

  /// "Filters" (S03-13 AC1), drawn with the property's icon [choices]
  /// (S04-6 AC6).
  Future<void> _openFilters(SymbolChoices choices) async {
    final id = widget.property.id;
    await showMapFiltersSheet(
      context,
      propertyId: id,
      filter: ref.read(mapFilterProvider(id)).value ?? MapFilter.none(),
      choices: choices,
    );
  }

  /// Shows [message] in the Map tab's own messenger, replacing the one
  /// showing, so the overlays and a tool's bar lift over it (S03-32 AC6,
  /// S04-32). The feature and boundary sheets show theirs here too: while
  /// a sheet is open, its message waits under it, and its time starts when
  /// the sheet closes and the map is current again (S04-32 AC1).
  void _showMessage(String message, {SnackBarAction? action}) {
    // The map has gone while a sheet was open (no property is left).
    if (!mounted) return;
    (_messengerKey.currentState ?? ScaffoldMessenger.of(context))
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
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
      _fitOnce(property.id, mapView);
      if (_focus != null) {
        _focusOnce(ref.read(mapFeaturesProvider(property.id)).value ?? []);
      }
      if (_refitWithoutBoundary && mapView.scene.boundary.isEmpty) {
        // The boundary is gone: the camera fits the features (S03-12 AC7).
        _refitWithoutBoundary = false;
        _fitTo(mapView.start);
      }
      final moving = _moving;
      final drawing = _drawing;
      final edit = _edit;
      var scene = mapView.scene;
      if (moving != null) {
        scene = scene.withMovingPoint(
          movingScenePoint(moving, _movedTo, mapView.choices),
        );
      }
      scene = _sceneWithTool(scene);
      final idle = !_toolRunning && moving == null && !_placingAtCenter;
      body = _MapBody(
        layer: layers.requireValue.defaultLayer,
        view: identical(scene, mapView.scene)
            ? mapView
            : mapView.withScene(scene),
        legendOpen: _legendOpen,
        onCloseLegend: () => setState(() => _legendOpen = false),
        // The property the map shows (D25, S04-9 AC6).
        onChangeIcons: () => context.push(AppRoutes.mapIcons(property.id)),
        onClearFilters: () => _saveFilter(property.id, MapFilter.none()),
        controller: _controller,
        myLocation: _myLocation,
        offline: _offline || _tilesFailing,
        lookupAvailable: _lookupAvailable,
        snackBarHeight: _snackBarHeight,
        locating: _locating,
        busy: _busy,
        findingPosition: _findingPosition,
        placingAtCenter: _placingAtCenter,
        showCrosshair: _placingAtCenter || drawing != null,
        doubleTapZoom: !_toolRunning,
        onGoToMyLocation: _goToMyLocation,
        onTilesFailed: _onTilesFailed,
        onTilesRecovered: _onTilesRecovered,
        onTap: drawing == null ? null : _onTap,
        onLongPress: _onLongPress,
        onAddPoint: _openAddSheet,
        onDrawBoundary: () => _startDrawing(DrawingTarget.boundary),
        onPlaceOnMap: () =>
            context.push(AppRoutes.placeOnMap(widget.property.id)),
        onPlaceAtCenter: _placeAtCenter,
        showAdd: idle,
        onCancelPlacing: _cancelPlacing,
        // A feature the filters hide isn't in the scene, so the surface
        // can't report a tap on it (S03-13 AC5).
        onFeatureTap: _toolRunning ? null : _openFeature,
        onBoundaryTap: idle ? _openBoundary : null,
        onMarkerDrag: _onMarkerDrag,
        onMarkerDragEnd: _onMarkerDragEnd,
        onVertexDrag: edit == null ? null : _onVertexDrag,
        onVertexDragEnd: edit == null ? null : _onVertexDragEnd,
        // The drawing and shape-editing bars lift over a message (S04-32
        // AC2); the crosshair's and "Move"'s keep their place (S03-32 AC6).
        liftToolBar: drawing != null || edit != null,
        toolBar: switch ((drawing, edit, moving)) {
          (final drawing?, _, _) => DrawingBar(
            drawing: drawing,
            accuracyMeters: _drawingAccuracy,
            locating: _busy,
            onUndo: _undoPoint,
            onCancel: _cancelDrawing,
            onFinish: _finishDrawing,
            onAddPoint: _addPointAtCenter,
            onAddMyPosition: _addMyPosition,
            onTool: _changeTool,
          ),
          (_, final edit?, _) => ShapeEditBar(
            edit: edit,
            saving: _savingShape,
            onUndo: _undoMove,
            onCancel: _cancelEdit,
            onSave: _saveEdit,
          ),
          (_, _, final moving?) => CrosshairBar(
            prompt: MoveTexts.prompt(moving.name),
            actionLabel: MoveTexts.useMyLocation,
            onCancel: _cancelMove,
            onAction: _moveToMyLocation,
          ),
          _ => null,
        },
      );
    }
    // Its own messenger, so messages show above the map's buttons. While a
    // drawing or editing tool runs, or the crosshair of "Point at the
    // center of the map" shows, system back does what its "Cancel" does
    // (S03-11 AC4, S03-32 AC7).
    return PopScope(
      canPop: !_toolRunning && !_placingAtCenter,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: ScaffoldMessenger(
        key: _messengerKey,
        child: Scaffold(
          appBar: AppBar(
            // The property picker (S04-5, D25).
            title: PropertyTitle(
              name: property.name,
              enabled: _canSwitchProperty,
              // "All properties" (S04-14 AC2).
              offerAllProperties: true,
            ),
            actions: [
              if (view.hasValue && layers.hasValue) ...[
                IconButton(
                  tooltip: MapFilterTexts.action,
                  onPressed: () => _openFilters(view.requireValue.choices),
                  icon: const Icon(Icons.filter_list),
                ),
                IconButton(
                  tooltip: LegendTexts.action,
                  isSelected: _legendOpen,
                  // The legend steps aside while a tool's bar shows.
                  onPressed: _toolRunning || _moving != null || _placingAtCenter
                      ? null
                      : () => setState(() => _legendOpen = !_legendOpen),
                  icon: const Icon(Icons.legend_toggle),
                ),
              ],
            ],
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

/// Where the Scaffold puts its floating action button, used only to hear
/// the height of the snack bar it lays out, as it does to lift a floating
/// action button over it (S03-32 AC6). The screen's button is an empty
/// box; the map's own buttons are overlays, which `_MapOverlays` lifts.
///
/// The height is reported after the frame, since the Scaffold works it out
/// during layout, and changes while the snack bar slides in and out.
class _SnackBarProbe extends FloatingActionButtonLocation {
  _SnackBarProbe(this.onHeight);

  final ValueChanged<double> onHeight;
  double _reported = 0;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final height = scaffoldGeometry.snackBarSize.height;
    if (height != _reported) {
      _reported = height;
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(_reported));
    }
    return Offset(0, scaffoldGeometry.contentBottom);
  }
}

class _MapBody extends StatelessWidget {
  const _MapBody({
    required this.layer,
    required this.view,
    required this.controller,
    required this.myLocation,
    required this.offline,
    required this.lookupAvailable,
    required this.snackBarHeight,
    required this.locating,
    required this.busy,
    required this.findingPosition,
    required this.placingAtCenter,
    required this.showAdd,
    required this.onGoToMyLocation,
    required this.onTilesFailed,
    required this.onTilesRecovered,
    required this.onLongPress,
    required this.onAddPoint,
    required this.onPlaceAtCenter,
    required this.onCancelPlacing,
    this.legendOpen = false,
    this.onCloseLegend,
    this.onChangeIcons,
    this.onClearFilters,
    this.showCrosshair = false,
    this.doubleTapZoom = true,
    this.onTap,
    this.onDrawBoundary,
    this.onPlaceOnMap,
    this.onFeatureTap,
    this.onBoundaryTap,
    this.onMarkerDrag,
    this.onMarkerDragEnd,
    this.onVertexDrag,
    this.onVertexDragEnd,
    this.toolBar,
    this.liftToolBar = false,
  });

  final BaseLayer layer;
  final MapView view;
  final MapSurfaceController controller;
  final GeoPoint? myLocation;
  final bool offline;

  /// Whether the phone's address lookup is available (S04-3 AC10).
  final bool lookupAvailable;

  /// The height of the snack bar showing at the body's bottom, or 0 (S03-32
  /// AC6).
  final ValueListenable<double> snackBarHeight;
  final bool locating;

  /// A position request is running: the location buttons wait.
  final bool busy;
  final bool findingPosition;
  final bool placingAtCenter;

  /// Whether the "Add" button shows (not while the crosshair does).
  final bool showAdd;

  /// Whether the legend shows (S03-13 AC6), unless a tool's bar does.
  final bool legendOpen;

  /// The legend's "Close legend".
  final VoidCallback? onCloseLegend;

  /// The legend's "Change icons" (S04-9 AC6).
  final VoidCallback? onChangeIcons;

  /// The filter bar's "Clear" (S03-13 AC2).
  final VoidCallback? onClearFilters;
  final VoidCallback onGoToMyLocation;
  final VoidCallback onTilesFailed;
  final VoidCallback onTilesRecovered;
  final ValueChanged<GeoPoint> onLongPress;
  final VoidCallback onAddPoint;
  final VoidCallback onPlaceAtCenter;
  final VoidCallback onCancelPlacing;

  /// The crosshair shows: placing a point (S03-9 AC4) or drawing (S03-11
  /// AC1).
  final bool showCrosshair;

  /// Off while drawing or editing (S03-11 AC1).
  final bool doubleTapZoom;

  /// A tap on the map: while drawing, it adds a point (S03-11 AC1).
  final ValueChanged<GeoPoint>? onTap;

  /// The card's "Draw boundary" (S03-12 AC1).
  final VoidCallback? onDrawBoundary;

  /// The card's "Place on map" (S04-4 AC5).
  final VoidCallback? onPlaceOnMap;

  /// A feature was tapped (S03-10 AC1); the moved point is dragged (AC5).
  final ValueChanged<String>? onFeatureTap;

  /// The boundary's outline was tapped (S03-12 AC6).
  final VoidCallback? onBoundaryTap;
  final void Function(String featureId, GeoPoint point)? onMarkerDrag;
  final ValueChanged<String>? onMarkerDragEnd;

  /// A handle of the shape being edited moves (S03-11 AC6).
  final void Function(String id, int index, GeoPoint point)? onVertexDrag;
  final void Function(String id, int index)? onVertexDragEnd;

  /// The bar of the tool that is running, shown where the crosshair's bar
  /// shows: "Move"'s (S03-10 AC5), the drawing bar (S03-11 AC1) or the
  /// shape-editing bar (S03-11 AC6).
  final Widget? toolBar;

  /// Whether [toolBar] lifts over a snack bar, as the overlays do (S04-32
  /// AC2): the drawing and shape-editing bars. The snack bar's height then
  /// comes out of the map, not the bar, so "Cancel" and "Finish" (or
  /// "Save") sit above the message and can be tapped while it shows. The
  /// crosshair bar of "Point at the center of the map" and "Move"'s bar
  /// keep their place under a message (S03-32 AC6's checks).
  final bool liftToolBar;

  /// The map's height that a tool's bar leaves at least, when the body has
  /// room for it: the credit at its largest, the margins and the three map
  /// buttons in one column at the right edge, clear of the crosshair
  /// (D03-140).
  static const minMapHeight = 240.0;

  /// The least share of the body a bar may take, on a body too short for
  /// [minMapHeight] (landscape).
  static const minBarShare = 0.4;

  /// The most height a tool's bar takes in a body [bodyHeight] tall: what
  /// leaves the map [minMapHeight], but at least [minBarShare] of the body.
  /// Past it, the bar scrolls its text and keeps its buttons whole.
  static double maxBarHeight(double bodyHeight) =>
      math.max(bodyHeight * minBarShare, bodyHeight - minMapHeight);

  @override
  Widget build(BuildContext context) {
    // While placing a point the crosshair bar shows; otherwise the running
    // tool's bar, if any.
    final bar = placingAtCenter
        ? CrosshairBar(
            actionLabel: CrosshairTexts.placePoint,
            onCancel: onCancelPlacing,
            onAction: onPlaceAtCenter,
          )
        : toolBar;
    // The tree keeps one shape in every mode, so the surface (and its
    // camera) is never rebuilt from scratch: a column of the map and, while
    // a tool runs, its bar under it.
    return LayoutBuilder(
      builder: (context, constraints) => Column(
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
                    doubleTapZoom: doubleTapZoom,
                    onTap: onTap,
                    onLongPress: onLongPress,
                    onFeatureTap: onFeatureTap,
                    onBoundaryTap: onBoundaryTap,
                    onMarkerDrag: onMarkerDrag,
                    onMarkerDragEnd: onMarkerDragEnd,
                    onVertexDrag: onVertexDrag,
                    onVertexDragEnd: onVertexDragEnd,
                    onTilesFailed: onTilesFailed,
                    onTilesRecovered: onTilesRecovered,
                  ),
                ),
                // Over the map, outside the surface, at its center (S03-9
                // AC4, S03-11 AC1).
                if (showCrosshair)
                  const Positioned.fill(
                    key: ValueKey('map-crosshair-layer'),
                    child: MapCrosshair(key: ValueKey('map-crosshair')),
                  ),
                Positioned.fill(
                  key: const ValueKey('map-overlays'),
                  child: _MapOverlays(
                    attribution: layer.attribution,
                    snackBarHeight: snackBarHeight,
                    bodyHeight: constraints.maxHeight,
                    keepCenterClear: bar != null,
                    bottomCardYields: bar == null && legendOpen,
                    statusCards: [
                      if (view.counts.hidesAny)
                        _FilterBar(
                          shown: view.counts.shown,
                          total: view.counts.total,
                          onClear: onClearFilters,
                        ),
                      if (findingPosition) const _FindingPosition(),
                      if (offline) const _OfflineBanner(),
                    ],
                    // The legend, while open, takes the card's place. Both
                    // step aside while a tool runs; the card does too while
                    // a position is found: the user is already at it.
                    bottomCard: bar != null
                        ? null
                        : legendOpen
                        ? MapLegendCard(
                            legend: view.legend,
                            choices: view.choices,
                            onClose: onCloseLegend ?? () {},
                            onChangeIcons: onChangeIcons,
                          )
                        : !findingPosition && view.isEmpty
                        ? _EmptyMapCard(
                            // Suggestions need the lookup and signal.
                            addressSentence: lookupAvailable && !offline,
                            onAddPoint: busy ? null : onAddPoint,
                            onDrawBoundary: busy ? null : onDrawBoundary,
                            onPlaceOnMap: busy ? null : onPlaceOnMap,
                          )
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
          // While a tool runs (placing or moving a point, drawing, editing a
          // shape) its bar sits under the map, not over it: the map, with
          // its credit along its bottom, ends above the bar, and the
          // crosshair stays at the map's center (D03-111). Every bar scrolls
          // its own text, so it is capped at [maxBarHeight] and the map
          // keeps room for its buttons beside the crosshair (D03-140).
          // A bar that lifts sits above the snack bar showing, and is capped
          // in the body less the snack bar, so the map keeps that room too
          // (S04-32 AC2).
          if (bar != null)
            ValueListenableBuilder<double>(
              valueListenable: snackBarHeight,
              builder: (context, snackBar, _) {
                final lift = liftToolBar
                    ? math.min(snackBar, constraints.maxHeight)
                    : 0.0;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: maxBarHeight(constraints.maxHeight - lift),
                      ),
                      child: bar,
                    ),
                    SizedBox(
                      key: const ValueKey('tool-bar-lift'),
                      height: lift,
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

/// The space between the map's edges, the credit and the overlays.
const _overlayMargin = 8.0;

/// The least height the status cards keep above the empty map card: the
/// banner's icon and first lines, the rest a scroll away (D03-111).
const _minStatusHeight = 120.0;

/// The least height a bottom card that yields to the status cards (the
/// legend) keeps: its "Close legend" and a row above it (S03-13). The empty
/// map card keeps it too when a snack bar leaves little room (S03-32 AC6):
/// its "Add a point" and a little above it.
const _minYieldingCardHeight = 96.0;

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
///   anchored at its bottom so its last button ("Add a point") stays in
///   view, and "Draw boundary" above it is at most a scroll away. With
///   [bottomCardYields] (the legend, S03-13 AC6, which the user opened and
///   can close), it is the other way round: the status cards keep their
///   full height first and the card at least [_minYieldingCardHeight],
///   still anchored at its bottom, so "Close legend" stays in view.
/// - [buttons], bottom right: the map's own buttons, in a column beside the
///   two above, so neither runs under them. New map buttons go in
///   `_MapButtons`.
/// - [action], along the bottom, at the end: the screen's main action (the
///   "Add" button), in a row of its own under everything else.
///
/// With [keepCenterClear] (a tool's bar shows: the crosshair while placing a
/// point or drawing, the point being moved, which "Move" starts at the
/// center, or the shape being edited), the status cards end above a 48 dp
/// square at the map's center, with 8 dp to spare, and scroll within that
/// space, so nothing covers the crosshair or the point and a drag there pans
/// the map or moves the point (D03-140). The buttons sit at the right edge and the bottom card
/// and the action step aside while a tool runs, so they stay clear of it.
///
/// Bars that replace the actions while a tool runs (the crosshair bar,
/// "Move"'s bar, the drawing and shape-editing bars) go under the map, not
/// over it: see `_MapBody`.
class _MapOverlays extends StatelessWidget {
  const _MapOverlays({
    required this.attribution,
    required this.snackBarHeight,
    required this.bodyHeight,
    required this.statusCards,
    required this.bottomCard,
    required this.buttons,
    required this.action,
    this.keepCenterClear = false,
    this.bottomCardYields = false,
  });

  /// The base layer's credit, which the surface draws along the bottom.
  final String attribution;

  /// The snack bar showing at the bottom of the body, which is
  /// [bodyHeight] tall: what it covers of the map (all of it, less a tool's
  /// bar under the map) lifts the overlays, as the Scaffold lifts a
  /// floating action button (S03-32 AC6). The credit stays where it is.
  final ValueListenable<double> snackBarHeight;
  final double bodyHeight;
  final List<Widget> statusCards;
  final Widget? bottomCard;
  final Widget buttons;
  final Widget? action;

  /// Whether the map's center (the crosshair, or the point being moved)
  /// must stay clear (D03-140).
  final bool keepCenterClear;

  /// Whether [bottomCard] gives way to the status cards (the legend).
  final bool bottomCardYields;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return LayoutBuilder(
      builder: (context, constraints) => ValueListenableBuilder<double>(
        valueListenable: snackBarHeight,
        builder: (context, snackBar, _) => _layout(
          context,
          constraints,
          action,
          // Under the map, a tool's bar takes the snack bar's first part.
          covered: math.max(
            0.0,
            snackBar - (bodyHeight - constraints.maxHeight),
          ),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    BoxConstraints constraints,
    Widget? action, {
    required double covered,
  }) => Padding(
    padding: EdgeInsets.fromLTRB(
      _overlayMargin,
      _overlayMargin,
      _overlayMargin,
      math.max(
            MapCredit.heightFor(context, attribution, constraints.maxWidth),
            covered,
          ) +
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
                  bottomCardYields: bottomCardYields,
                  // The crosshair's top, less the top margin and 8 dp
                  // to spare, in the column's own coordinates.
                  statusMaxHeight: keepCenterClear
                      ? math.max(
                          0.0,
                          constraints.maxHeight / 2 -
                              MapCrosshair.size / 2 -
                              2 * _overlayMargin,
                        )
                      : double.infinity,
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
  );
}

/// [_MapOverlays]' left column: the status cards at the top and the bottom
/// card at the bottom.
class _CardsColumn extends StatelessWidget {
  const _CardsColumn({
    required this.statusCards,
    required this.bottomCard,
    this.statusMaxHeight = double.infinity,
    this.bottomCardYields = false,
  });

  final List<Widget> statusCards;
  final Widget? bottomCard;

  /// Whether [bottomCard] gives way to the status cards (the legend).
  final bool bottomCardYields;

  /// The most height the status cards take before they scroll: the space
  /// above the crosshair while it shows (D03-140).
  final double statusMaxHeight;

  @override
  Widget build(BuildContext context) {
    final bottomCard = this.bottomCard;
    final hasStatus = statusCards.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        if (bottomCardYields && hasStatus && bottomCard != null) {
          // The status cards first, up to all but the card's least height;
          // the card takes what is left.
          final statusMax = math.min(
            statusMaxHeight,
            math.max(0.0, height - _overlayMargin - _minYieldingCardHeight),
          );
          return Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: statusMax),
                child: _Scrolling(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: statusCards,
                  ),
                ),
              ),
              const SizedBox(height: _overlayMargin),
              Flexible(child: _Scrolling(fromBottom: true, child: bottomCard)),
            ],
          );
        }
        // The card keeps its full height first, and the status cards at
        // least [_minStatusHeight]; when a snack bar leaves too little room
        // for both (S03-32 AC6), the card keeps at least
        // [_minYieldingCardHeight], so its last button stays whole, and the
        // status cards scroll in what is left.
        final cardMax = hasStatus
            ? math.min(
                math.max(0.0, height - _overlayMargin),
                math.max(
                  _minYieldingCardHeight,
                  height - _overlayMargin - _minStatusHeight,
                ),
              )
            : height;
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasStatus)
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: statusMaxHeight),
                  child: _Scrolling(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: statusCards,
                    ),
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

/// "Showing 8 of 12 features" with "Clear", while the filters hide
/// something (S03-13 AC2).
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.shown,
    required this.total,
    required this.onClear,
  });

  final int shown;
  final int total;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: const ValueKey('map-filter-bar'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        // "Clear" beside the count while it fits; with larger text, on a
        // line of its own under it, so it is never squeezed out of view.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.filter_list, color: colors.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      MapFilterTexts.showing(shown, total),
                      style: TextStyle(color: colors.onSurface),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onClear,
              child: const Text(MapFilterTexts.clear),
            ),
          ],
        ),
      ),
    );
  }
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
/// AC1), "Draw boundary" (S03-12 AC1) and "Place on map" (S04-4 AC5). It
/// shows only for a property with no boundary, no feature with a shape and
/// no map point (`MapView.isEmpty`).
class _EmptyMapCard extends StatelessWidget {
  const _EmptyMapCard({
    required this.addressSentence,
    required this.onAddPoint,
    required this.onDrawBoundary,
    required this.onPlaceOnMap,
  });

  /// Whether [emptyMapAddressSentence] follows the first sentence: only
  /// while the lookup is available and the offline banner isn't showing
  /// (S04-3 AC10).
  final bool addressSentence;

  /// Opens "Add to the map"; null while a position request runs.
  final VoidCallback? onAddPoint;

  /// Starts drawing the boundary; null while a position request runs.
  final VoidCallback? onDrawBoundary;

  /// Opens "Place on map"; null while a position request runs.
  final VoidCallback? onPlaceOnMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Kept tight, so offline on a 360 x 640 dp phone at 1.0x text the card
    // fits under the offline banner with its title in view (S04-11 AC2).
    // Each button's padded 48 dp tap target already keeps 4 dp above and
    // below its 40 dp body, so the gaps between the texts and the buttons,
    // and between the buttons' rows, still read as 8 dp.
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emptyMapTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(emptyMapMessage, style: theme.textTheme.bodyMedium),
            if (addressSentence) ...[
              const SizedBox(height: 4),
              Text(emptyMapAddressSentence, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 4),
            // "Add a point" last: when large text makes the card scroll, it
            // is anchored at its end, so this one is always whole and the
            // others at most a scroll away (D03-111).
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onDrawBoundary,
                  icon: const Icon(Icons.fence),
                  label: const Text(drawBoundaryLabel),
                ),
                FilledButton.tonalIcon(
                  onPressed: onPlaceOnMap,
                  icon: const Icon(Icons.push_pin),
                  label: const Text(placeOnMapLabel),
                ),
                FilledButton.tonalIcon(
                  onPressed: onAddPoint,
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text(addPointLabel),
                ),
              ],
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
