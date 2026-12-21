import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';

import '../../core/app/current_property.dart';
import '../../core/app/form_guards.dart';
import '../../core/app/map_overview.dart';
import '../../core/app/property_labels.dart' show placeOnMapLabel;
import '../../core/app/today.dart';
import '../../core/data/database.dart';
import '../../core/data/location_service_provider.dart';
import '../../core/data/place_writes.dart' show ShownDates;
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart' show zoomButtonsProvider;
import '../../core/domain/form_changes.dart' show DiscardTexts;
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/boundary_changes.dart';
import '../../core/domain/map/change_box.dart';
import '../../core/domain/map/drawing.dart';
import '../../core/domain/map/feature_details.dart' show ToolDiscardTexts;
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geojson.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/map_links.dart';
import '../../core/domain/map/map_shown.dart';
import '../../core/domain/map/map_views.dart';
import '../../core/domain/map/placement_changes.dart';
import '../../core/domain/map/placement_texts.dart' show FeatureSubject;
import '../../core/domain/map/symbol_library.dart';
import '../../core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import '../../core/domain/write_refusal.dart';
import '../../core/map/base_layer.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';
import '../../core/map/map_surface.dart';
import '../../core/platform/address_lookup.dart';
import '../../core/platform/location_service.dart';
import '../../core/widgets/add_property_prompt.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/property_title.dart';
import 'add_sheet.dart';
import 'boundary_change_box.dart';
import 'boundary_sheet.dart';
import 'crosshair.dart';
import 'drawing/drawing_bar.dart';
import 'drawing/drawing_scene.dart';
import 'feature_form_screen.dart';
import 'feature_sheet.dart';
import 'filters_sheet.dart';
import 'legend_card.dart';
import 'map_data.dart';
import 'map_buttons.dart';
import 'map_layers_sheet.dart';
import 'map_overlays.dart';
import 'move_point.dart';
import 'place_change_box.dart';
import 'places_sheet.dart';
import 'network_watch.dart';
import 'offline_banner.dart';
import 'overview_map.dart';
import 'property_marker_sheet.dart';
import '../../core/widgets/destructive.dart';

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

/// The map's button under "Go to my location" that brings the property
/// back into view: its tooltip and screen reader label (S05-26 AC2, O59).
const showPropertyLabel = 'Show property';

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
/// the camera. Such a route ends the overview (S04-14 AC5). With
/// [focusDate] too (`&date=2023-02-03`, S05-12), the feature opens where
/// it stood that day, as `featureLinkOpens` says: in the saved view, or on
/// a visit to a date.
class MapScreen extends ConsumerWidget {
  const MapScreen({
    super.key,
    this.focusPropertyId,
    this.focusFeatureId,
    this.focusDate,
  });

  final String? focusPropertyId;
  final String? focusFeatureId;

  /// The route's date as given (S05-12 AC1); the map reads it with today's
  /// date (`readMapLinkDate`).
  final String? focusDate;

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
        // Once the route's property is current (F10).
        final routesProperty =
            focusPropertyId == null || focusPropertyId == property.id;
        return _PropertyMap(
          property: property,
          focusFeatureId: routesProperty ? focus : null,
          focusDate: routesProperty && focus != null ? focusDate : null,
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
  const _PropertyMap({
    required this.property,
    this.focusFeatureId,
    this.focusDate,
  });

  final Property property;

  /// The feature to center on with its sheet open (S03-10 AC9).
  final String? focusFeatureId;

  /// The route's date for [focusFeatureId], as given (S05-12 AC1).
  final String? focusDate;

  @override
  ConsumerState<_PropertyMap> createState() => _PropertyMapState();
}

class _PropertyMapState extends ConsumerState<_PropertyMap>
    with MapNetworkWatch<_PropertyMap>, MapAsking<_PropertyMap> {
  final _controller = MapSurfaceController();

  /// The property the camera last fitted, so it fits again only when the
  /// tab opens or the current property changes (S03-8 AC6).
  String? _fittedPropertyId;

  /// The property's map point (placed or the address's) when the camera
  /// last looked at it, so the camera moves when it is set, moved or
  /// removed (S04-4 AC6).
  GeoPoint? _seenPropertyPoint;

  /// The phone's address lookup said it is available, so the empty card
  /// may speak of suggestions (S04-3 AC10).
  var _lookupAvailable = false;

  /// The height of the snack bar showing, as the Scaffold lays it out, so
  /// the overlays sit above it (S03-32 AC6).
  final _snackBarHeight = ValueNotifier<double>(0);
  late final _snackBarProbe = MapSnackBarProbe((height) {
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

  /// The run of "Move" (D44): from the point's "Move" until it is saved,
  /// canceled, or another property becomes current.
  ToolRun? _moveRun;

  /// "Move" was started from "Where it's been" (S05-6): for a fix, or for
  /// "Add an earlier place". Null for the sheet's "Move".
  _FromPlaces? _moveFrom;

  /// The route's feature, waiting for the features to load (S03-10 AC9),
  /// and its date as given (S05-12 AC1).
  String? _focus;
  String? _focusDate;

  /// The date the map visits (S05-12; design 6.1, "On a date"), or null
  /// for the view the saved filter chooses. It lasts for the visit, in
  /// this state only, and is never stored: its card's button, another
  /// property becoming current (D25) and the overview (D28, which replaces
  /// this state) end it.
  MapOnDate? _visit;

  /// A line, an area or the boundary being drawn (S03-11, S03-12), and the
  /// accuracy of its last point from "Add my position".
  Drawing? _drawing;
  double? _drawingAccuracy;

  /// The drawing's run (D44): from its start until it is saved or
  /// discarded, or another property becomes current. Points added and
  /// the tool changed don't end it.
  ToolRun? _drawingRun;

  /// A shape whose points are being moved (S03-11 AC6): the edit, the id of
  /// what it belongs to (a feature's, or [boundaryId]), the feature (null
  /// for the boundary), and whether a handle is held.
  ShapeEdit? _edit;
  String? _editId;
  MapFeatureInfo? _editFeature;

  /// The shape edit was started from "Where it's been" (S05-6), as
  /// [_moveFrom].
  _FromPlaces? _editFrom;
  var _handleHeld = false;
  var _savingShape = false;

  /// The shape edit's run (D44): from "Edit shape" until it is saved or
  /// canceled, or another property becomes current. Drags don't end it.
  ToolRun? _editRun;

  /// "Discard changes to this shape?" while it shows, shared by Cancel,
  /// Back, and a change of property or of view that come while it shows,
  /// so the user sees one dialog (S04-33 AC3; S05-20, which replaced S04-33
  /// AC4's reminder; as S04-19's guard, D04-12).
  Future<bool>? _askingShape;

  /// Save's question about a feature's changed shape ("It changed" or "Fix
  /// the outline", S05-4 AC3) is showing: a second Save opens no second
  /// box.
  var _askingSave = false;

  /// "Discard this drawing?" while it shows (Cancel, Back or a tool
  /// change), shared by a change of property or of view that comes while
  /// it shows, so the user sees one dialog (S05-20; as [_askingShape]).
  Future<bool>? _askingDrawing;

  /// S05-20's question while it shows ("Discard your drawing on Home
  /// Ranch?"), shared by a second change that comes while it shows.
  Future<bool>? _askingTool;

  /// The write of the boundary just drawn, or of the moved point, runs: the
  /// tool holds nothing unsaved then (S05-20 AC5), as a shape edit whose
  /// Save writes ([_savingShape]).
  var _savingBoundary = false;
  var _savingMove = false;

  /// The registry of the map's tools (D43, S05-20), asked before another
  /// property becomes current. This map registers while it is mounted, and
  /// the registry reads its tools' state each time it asks. Read once:
  /// `ref` can't be read in [dispose].
  late final ToolGuards _tools;

  /// This map's tools as the registry knows them.
  late final ToolGuard _toolGuard = ToolGuard(
    propertyId: () => widget.property.id,
    holds: () => mounted && _unsavedToolTitle != null,
    ask: _askToDiscardTool,
  );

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
    _tools = ref.read(toolGuardsProvider)..register(this, _toolGuard);
    _focus = widget.focusFeatureId;
    _focusDate = widget.focusDate;
    unawaited(checkNetwork());
    unawaited(_checkAddressLookup());
  }

  /// Asks once whether the phone's address lookup is available (S04-3
  /// AC10). It sends nothing.
  Future<void> _checkAddressLookup() async {
    try {
      // No check: the phone's lookup is the same whatever property or view
      // shows, so its answer is kept while this map is mounted.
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
    if (focus != null &&
        (focus != oldWidget.focusFeatureId ||
            widget.focusDate != oldWidget.focusDate)) {
      _focus = focus;
      _focusDate = widget.focusDate;
    }
    if (widget.property.id != oldWidget.property.id) {
      // Another property is current, by any route: every tool belonged to
      // the last one, so each ends and nothing is saved to it (D25, A6,
      // S04-5 AC4). One with unsaved work was asked first, in D25's one
      // function (D43, S05-20 AC1), and its "Discard" ended it already. A
      // visit to a date was the last one's too (S05-12 AC4).
      _visit = null;
      _endDrawing();
      _endEdit();
      _endMove();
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

  /// The property this map shows now (D44): another property becomes
  /// current by any route, and this state then shows that one
  /// (`didUpdateWidget`).
  @override
  String get shownPropertyId => widget.property.id;

  /// The view this map shows now (S05-3, S05-12): the date it visits, else
  /// today's map or the year chosen in "Filters". A token taken before a
  /// wait is stale once the view has changed, a visit begun or ended
  /// included, so an answer for one view's place is never used on
  /// another's (D44, S05-3 AC6).
  @override
  MapShown get shownView => _visit ?? _savedView;

  /// Whether "Add" is off: on a date only (S05-12 AC5, S05-11 AC8), where
  /// it is never offered. On a past year the form asks when the feature was
  /// there (S05-11). "Move" and "Edit shape" are on in every view since
  /// S05-10, and the boundary's tools by [_boundaryToolsOff].
  bool get _addOff => !addOnIn(shownView);

  /// Whether the boundary's tools are off: on a date only (S05-12 AC5;
  /// design 6.5). On a past year they ask about the dates they change
  /// (S05-8).
  bool get _boundaryToolsOff => shownView is MapOnDate;

  /// The boundary in the view shown (S05-8): its rows and the outline the
  /// view draws, read as a box opens (D40, design 6.10). Null while they
  /// load.
  BoundaryInView? _boundaryInView() => ref
      .read(
        mapBoundaryInViewProvider((
          propertyId: widget.property.id,
          visit: _visit,
        )),
      )
      .value;

  /// The saved view changed (S05-3; QA round 1, observation 5): every tool
  /// ran on the last view's places, so each ends and nothing is saved from
  /// it, as when another property becomes current. Its tokens are stale
  /// already; this puts the bars and `_savingShape` back too. During a
  /// visit the view shown is the visit's, which a saved change doesn't
  /// change (S05-12 AC3). The changes this map makes ask first
  /// ([_askBeforeView]), so a tool with unsaved work has ended by then;
  /// what is left ends with no question (S05-20 AC9).
  void _viewChanged(MapShown? before, MapShown? after) {
    if (before == null || after == null || before == after || !mounted) {
      return;
    }
    if (_visit != null) return;
    setState(_endTools);
  }

  /// Ends every running tool, with nothing saved: the view it ran on is
  /// gone.
  void _endTools() {
    if (!_toolRunning && _moving == null && !_placingAtCenter) return;
    _endDrawing();
    _endEdit();
    _endMove();
    _placingAtCenter = false;
  }

  // -------------------------------------------------------------------------
  // A tool's unsaved work (D43, S05-20)

  /// The title of S05-20's question for the tool that holds unsaved work
  /// now, or null when none does (AC1, AC5): a drawing with at least one
  /// point, a "Move" whose point has moved, a changed shape edit. A tool
  /// whose write runs holds none: what it writes is saved.
  String? get _unsavedToolTitle {
    final property = widget.property.name;
    if (_drawing case final drawing?
        when drawing.points.isNotEmpty && !_savingBoundary) {
      return ToolDiscardTexts.drawing(property);
    }
    if (_moving case final moving? when _movedTo != null && !_savingMove) {
      return ToolDiscardTexts.move(moving.name, property);
    }
    if (_edit != null && _shapeChanged) {
      return _editId == boundaryId
          ? ToolDiscardTexts.boundary(property)
          : ToolDiscardTexts.shape(_editFeature?.name ?? '', property);
    }
    return null;
  }

  /// Asks whether the running tool's unsaved work may be dropped, before
  /// another property becomes current (the registry's question, S05-20
  /// AC1) or the view shown changes (AC9). "Discard" ends every tool,
  /// writing nothing, and is true; "Keep editing" leaves the tool as it
  /// was and is false. With nothing unsaved, true at once.
  ///
  /// A question about dropping the same work that already shows (Cancel's
  /// or Back's "Discard this drawing?" or "Discard changes to this
  /// shape?", or this one) answers for it too, so the user sees one
  /// dialog. A box over the tool (S05-4's "Move Feeder 4 here?" or Save's)
  /// stays under this question: "Keep editing" goes back to it.
  Future<bool> _askToDiscardTool() async {
    final title = _unsavedToolTitle;
    if (!mounted || title == null) return true;
    final asked = ask();
    final discard =
        await (_askingShape ?? _askingDrawing ?? _askDiscardTool(title));
    // The map has gone, or shows another property or view, meanwhile: its
    // tools have ended with it.
    if (!asked.still) return discard;
    if (discard) setState(_endTools);
    return discard;
  }

  /// S05-20's question (AC1, AC8): [title], the forms' sentence, "Keep
  /// editing" and "Discard". True for "Discard"; "Keep editing", system
  /// back and a tap outside are false.
  Future<bool> _askDiscardTool(String title) => _askingTool ??= () async {
    try {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const ValueKey('tool-discard-dialog'),
          scrollable: true,
          title: Text(title),
          content: const Text(DiscardTexts.text),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(DiscardTexts.keepEditing),
            ),
            TextButton(
              style: destructiveTextStyle(context),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(DiscardTexts.discard),
            ),
          ],
        ),
      );
      return discard ?? false;
    } finally {
      _askingTool = null;
    }
  }();

  /// The view this map shows once the saved filter is [saved]: a visit's
  /// date stays (S05-12 AC3), else the view the filter chooses.
  MapShown _shownWith(MapFilter saved) => _visit ?? mapShownBy(saved);

  /// The question the filter's and the cards' changes of the view shown go
  /// through before they save the filter or set the visit (D43, S05-20
  /// AC9). A Map link asks in [_openLink] instead, whatever view it opens
  /// (S05-27 AC3), and "Where it's been" opens only from a sheet, while no
  /// tool runs (S05-6). When [next] isn't the view shown and a tool holds
  /// unsaved work, S05-20's question ([_askToDiscardTool]): true for
  /// "Discard" (every tool has ended), false for "Keep editing" (the caller
  /// changes nothing). Null when nothing is asked, so the caller goes on at
  /// once: a filter that keeps the view (AC10), or no tool with unsaved
  /// work (a tool with nothing unsaved and the crosshair then end with the
  /// view, as S05-3 and S05-12 built them).
  Future<bool>? _askBeforeView(MapShown next) {
    if (next == shownView || _unsavedToolTitle == null) return null;
    return _askToDiscardTool();
  }

  /// Saves [filter] for this property (the filter bar's "Clear", the year
  /// card's "Show today"), once [_askBeforeView] has allowed the view it
  /// shows (S05-20 AC9). "Keep editing" saves nothing.
  Future<void> _saveFilterAsking(MapFilter filter) async {
    final asking = _askBeforeView(_shownWith(filter));
    if (asking != null) {
      final asked = ask();
      final discard = await asking;
      if (!asked.still || !discard) return;
    }
    _saveFilter(widget.property.id, filter);
  }

  /// [_setVisit] once [_askBeforeView] has allowed it (S05-20 AC9): the
  /// visit card's button. "Keep editing" changes nothing.
  Future<void> _setVisitAsking(MapOnDate? visit) async {
    final asking = _askBeforeView(visit ?? _savedView);
    if (asking != null) {
      final asked = ask();
      final discard = await asking;
      if (!asked.still || !discard) return;
    }
    _setVisit(visit);
  }

  /// The view the saved filter chooses, as [shownView] reads it with no
  /// visit.
  MapShown get _savedView =>
      ref.read(mapShownProvider(widget.property.id)).value ?? MapShown.today;

  /// Begins a visit to [visit]'s date, or ends the visit for null (S05-12).
  /// When that changes the view shown, every running tool ends with
  /// nothing saved, as a change of the saved view does (S05-3), and the
  /// tokens taken for the last view are stale (D44). Nothing is saved.
  /// It asks nothing itself; a tool with unsaved work has ended before it
  /// runs. The visit card's button calls it through [_setVisitAsking],
  /// once [_askBeforeView] has allowed it; [_showOpening] ends every tool
  /// before it, after [_openLink]'s question or for "Where it's been",
  /// which opens only from a sheet, while no tool runs (S05-6).
  void _setVisit(MapOnDate? visit) {
    if (visit == _visit || !mounted) return;
    final before = shownView;
    setState(() {
      _visit = visit;
      if (shownView != before) _endTools();
    });
  }

  /// Whether this property's map is what the user sees (S04-30): the Map
  /// tab is the shell's current branch, this map is built (not the
  /// overview, nor another property's), and no route is pushed over it,
  /// in the tab's navigator (a sheet) or over the shell (a screen or a
  /// dialog). A token taken `onScreen` for a position is stale while it
  /// isn't showing, so the position is dropped, as if the user had
  /// canceled (S04-30 AC1).
  @override
  bool get isOnScreen {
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
  /// features and the saved view are loaded (S03-10 AC9). A feature that
  /// isn't one of this property's, or is deleted, opens nothing. Where it
  /// opens is `featureLinkOpens`' (S05-12 AC2, S05-27 AC1; design 6.1,
  /// "What an entry's link opens"): in the saved view, any visit ended, or
  /// as a visit to a date; with no date, in the saved view when it has the
  /// feature, else where the feature last stood. The camera goes to the
  /// place it opens at.
  void _focusOnce(MapShownFeatures features) {
    final id = _focus;
    if (id == null) return;
    final saved = ref.read(mapShownProvider(widget.property.id)).value;
    if (saved == null) return;
    _focus = null;
    final today = ref.read(todayProvider);
    final date = readMapLinkDate(_focusDate, today: today);
    _focusDate = null;
    // The route is done with: the same feature can be asked for again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      GoRouter.maybeOf(context)?.go(AppRoutes.mapOf(widget.property.id));
      final feature = features.stored(id);
      if (feature == null) return;
      final opening = featureLinkOpens(
        feature,
        date: date,
        saved: saved,
        today: today,
      );
      unawaited(_openLink(feature.id, opening));
    });
  }

  /// Opens what a Map route that names a feature opens ([_focusOnce]). Its
  /// sheet opens only once every tool has ended (taps belong to a tool,
  /// [_openFeature]), so a tool with unsaved work asks first, whatever view
  /// the link opens (D43; S05-20 AC9 for a link that changes the view shown,
  /// S05-27 AC3 for one that keeps it): "Keep editing" drops the route, so
  /// no visit begins, the camera stays, no sheet opens and the tool goes
  /// on. "Discard" has ended every tool, writing nothing. Another property
  /// made current, or the view changed, while the question shows opens
  /// nothing (D44, S05-27 AC4). A tool with nothing unsaved and the
  /// crosshair end with no question.
  Future<void> _openLink(String featureId, FeatureLinkOpening opening) async {
    if (_unsavedToolTitle != null) {
      final asked = ask();
      final discard = await _askToDiscardTool();
      if (!asked.still || !discard || !mounted) return;
    }
    _showOpening(opening);
    await _openFeature(featureId, notThereOn: opening.notThereOn);
  }

  /// Shows what [opening] names, with no question (a link's, once
  /// [_openLink] has asked; "Where it's been"'s, S05-6): every tool ends, a
  /// sheet already open closes, the visit begins or ends, and the camera
  /// goes to the place.
  void _showOpening(FeatureLinkOpening opening) {
    setState(_endTools);
    // A sheet already open (another feature's) closes first.
    Navigator.of(context).popUntil((route) => route.settings is Page);
    _setVisit(opening.visit);
    if (opening.place?.shape case final shape?) {
      _fittedPropertyId = widget.property.id;
      _controller.move(switch (shape) {
        PointGeometry(:final point) => CenterOn(point, pointZoom),
        _ => FitToBounds(boundsOf(shape)),
      });
    }
  }

  /// What "Where it's been" chose for feature [featureId] (S05-6), once the
  /// list and the sheet have closed, about the row's place as stored now
  /// (D40; a place gone or with no shape meanwhile starts nothing). The
  /// place shows as `placeShowOpens` says: in the view on screen when it
  /// has the feature there, else the saved view, else a visit to the
  /// place's last day, with the camera on it.
  /// - "Show" (AC1): the feature's sheet opens over it, as a link's does.
  /// - "Fix position" / "Fix the outline" (AC4): "Move" or "Edit shape"
  ///   starts for a fix, whose box offers that one answer with the row's
  ///   dates in every view.
  /// - "Add an earlier place" (AC2): "Move" or "Edit shape" starts from the
  ///   place that was earliest, whose box offers "It moved later" alone on
  ///   the day chosen.
  Future<void> _fromPlaces(String featureId, PlaceListAction action) async {
    final stored = ref
        .read(
          mapShownFeaturesProvider((
            propertyId: widget.property.id,
            visit: _visit,
          )),
        )
        .value
        ?.stored(featureId);
    if (stored == null) return;
    final place = featureHistory(stored).placeWithId(action.placeId);
    if (place == null || !place.isDrawn) return;
    final opening = placeShowOpens(
      place,
      onScreen: shownView,
      saved: _savedView,
      today: ref.read(todayProvider),
    );
    final from = switch (action) {
      PlaceListShow() => null,
      PlaceListFix() => const _FromPlaces.fix(),
      PlaceListAddEarlier(:final date) => _FromPlaces.earlier(date),
    };
    if (from == null) {
      await _openLink(featureId, opening);
      return;
    }
    _showOpening(opening);
    final feature = featureAt(stored, place);
    switch (feature.geometry) {
      case PointGeometry():
        setState(() => _startMove(feature, from: from));
      case final shape:
        _startEdit(feature.id, shape, feature: feature, from: from);
    }
  }

  /// A feature tapped on the map: its sheet (S03-10 AC1). Opened from a
  /// link, with [notThereOn] when the feature wasn't on the map on the
  /// link's date (S05-12 AC2 (c)).
  Future<void> _openFeature(String featureId, {DateTime? notThereOn}) async {
    if (_moving != null || _placingAtCenter || _formOpen || _toolRunning) {
      return;
    }
    setState(() => _selected = featureId);
    final asked = ask();
    final result = await showFeatureSheet(
      context,
      propertyId: widget.property.id,
      featureId: featureId,
      // The feature as the visit draws it, if there is one (S05-12).
      visit: _visit,
      notThereOn: notThereOn,
      // The sheet's messages show in the Map tab, over "Add" (S04-32 AC1).
      onMessage: _showMessage,
    );
    // Another property became current meanwhile: the sheet closed with no
    // result, and nothing is selected on this map (`didUpdateWidget`). Or
    // the view changed while the sheet was open: its answer was for the
    // last view's place, so neither "Move" nor "Edit shape" starts (S05-3
    // AC6), and the feature isn't selected any more.
    if (!asked.still) {
      if (mounted && _selected == featureId) setState(() => _selected = null);
      return;
    }
    setState(() => _selected = null);
    // "Move" and "Edit shape" are on in every view (S05-10): on a past year
    // and on a date, their boxes name the dates they change.
    if (result == null) return;
    // "Where it's been"'s choice names its place (S05-6).
    if (result case FeatureSheetPlaces(:final action)) {
      await _fromPlaces(featureId, action);
      return;
    }
    // The feature as the view draws it: "Move" and "Edit shape" start from
    // that shape (S05-3 AC6). One the view hasn't starts nothing.
    final feature = ref
        .read(
          mapShownFeaturesProvider((
            propertyId: widget.property.id,
            visit: _visit,
          )),
        )
        .value
        ?.inView(featureId)
        ?.item;
    if (feature == null) return;
    switch (result) {
      case FeatureSheetMove():
        if (feature.geometry is PointGeometry) {
          setState(() => _startMove(feature));
        }
      case FeatureSheetEditShape():
        _startEdit(feature.id, feature.geometry, feature: feature);
      case FeatureSheetPlaces():
        return;
    }
  }

  /// "Move" for the point [feature] as the view draws it (S03-10 AC5), in
  /// a new run (D44); [from] when "Where it's been" started it (S05-6).
  /// Call inside `setState`.
  void _startMove(MapFeatureInfo feature, {_FromPlaces? from}) {
    _moving = feature;
    _movedTo = null;
    _moveFrom = from;
    _moveRun?.end();
    _moveRun = ToolRun();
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
      _drawingRun?.end();
      _drawingRun = ToolRun();
    });
  }

  void _endDrawing() {
    _drawing = null;
    _drawingAccuracy = null;
    _savingBoundary = false;
    _drawingRun?.end();
    _drawingRun = null;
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
    // For this drawing, while the map shows: points added meanwhile keep
    // it current (S05-18 AC1).
    final asked = ask(run: _drawingRun, onScreen: true);
    setState(() => _findingPosition = true);
    final LocationResult result;
    try {
      result = await ref
          .read(locationServiceProvider)
          .currentPosition(timeout: locationTimeout);
    } finally {
      if (mounted) setState(() => _findingPosition = false);
    }
    // The drawing ended, or the map isn't showing as the fix comes: no
    // point and no message, as if the user had canceled (S04-30 AC1).
    if (!asked.still) return;
    final drawing = _drawing;
    if (drawing == null) return;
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
  /// true for "Discard". S05-20's question that comes while it shows
  /// shares it ([_askingDrawing]).
  Future<bool> _confirmDiscard() => _askingDrawing ??= () async {
    try {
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
              style: destructiveTextStyle(context),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(DrawingTexts.discard),
            ),
          ],
        ),
      );
      return discard ?? false;
    } finally {
      _askingDrawing = null;
    }
  }();

  /// "Cancel", or system back: with points, asks first (S03-11 AC4).
  Future<void> _cancelDrawing() async {
    final drawing = _drawing;
    if (drawing == null) return;
    final asked = ask(run: _drawingRun);
    if (drawing.points.isNotEmpty && !await _confirmDiscard()) return;
    // The same drawing, still running: not ended meanwhile.
    if (asked.still) setState(_endDrawing);
  }

  /// "Points", "Rectangle" or "Circle": with points drawn, asks first
  /// (S03-11 AC5).
  Future<void> _changeTool(DrawingTool tool) async {
    final drawing = _drawing;
    if (drawing == null || drawing.tool == tool) return;
    final asked = ask(run: _drawingRun);
    if (drawing.points.isNotEmpty && !await _confirmDiscard()) return;
    if (asked.still) _setDrawing(drawing.withTool(tool));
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
      await _saveBoundary(geometry as AreaGeometry);
      return;
    }
    final asked = ask(run: _drawingRun);
    final saved = await _pushForm(geometry);
    if (!asked.still || saved == null) return;
    setState(_endDrawing);
    _announceAdded(saved);
  }

  /// The boundary's sheet "Property boundary" with its acreage; "Save"
  /// stores it, fits the camera to it, and offers its acreage as total
  /// acres (S03-12 AC2, AC3). On a past year with no boundary, "Save" asks
  /// "Add to the 2023 map?" first, with the dates the outline will hold,
  /// and its acreage is offered only when today's boundary is among them
  /// (S05-8 AC4, AC5).
  Future<void> _saveBoundary(AreaGeometry area) async {
    // The property whose boundary this is, kept from before the sheet and
    // the write: by the time either ends, another property may be current
    // (D04-13).
    final asked = ask(run: _drawingRun);
    _formOpen = true;
    final bool? save;
    try {
      save = await showBoundaryFinishSheet(context, area: area);
    } finally {
      _formOpen = false;
    }
    if (!asked.still || save != true) return;
    final repository = ref.read(propertyRepositoryProvider);
    // A past year with no boundary: "Add to the 2023 map?" (S05-8 AC5),
    // about the rows as the box opens (D40).
    final today = ref.read(todayProvider);
    if (asked.view case YearMap(:final year) when year < today.year) {
      final inView = _boundaryInView();
      final yearAdd = inView == null
          ? null
          : offerYearAdd(inView.history, inView.view, today);
      if (inView == null || yearAdd == null) {
        // The year has a boundary now: nothing is written to another
        // year's (D40).
        _showMessage(BoundaryTexts.saveFailed);
        return;
      }
      if (!mounted) return;
      final dates = yearAddDates(inView.history, yearAdd, today);
      final add = await showDialog<bool>(
        context: context,
        builder: (context) => BoundaryYearAddDialog(year: year, dates: dates),
      );
      if (!asked.still || add != true) return;
      _savingBoundary = true;
      final bool added;
      try {
        added = await _written(
          repository.boundaryPlaces.addToYear(
            asked.propertyId!,
            yearAdd,
            year: year,
            shape: area,
          ),
        );
      } finally {
        if (_drawingRun == asked.run) _savingBoundary = false;
      }
      if (!asked.still || !added) {
        if (!added) _showMessage(BoundaryTexts.saveFailed);
        return;
      }
      setState(_endDrawing);
      _controller.move(FitToBounds(boundsOf(area)));
      // Total acres is one number: offered only when today's map gets
      // this outline (S05-8 AC4).
      if (dates.includesToday) {
        await _offerBoundaryAcres(asked.withoutRun(), areaAcres(area));
      }
      return;
    }
    // While it writes, the drawing holds nothing unsaved (S05-20 AC5).
    _savingBoundary = true;
    final bool written;
    try {
      written = await _written(repository.setBoundary(asked.propertyId!, area));
    } finally {
      // The same drawing only: a drawing begun since has its own write.
      if (_drawingRun == asked.run) _savingBoundary = false;
    }
    if (!asked.still) {
      // Another property became current meanwhile: its map isn't fitted to
      // this boundary, and nothing is offered to it (D04-13). A failed
      // write still says so.
      if (!written) _showMessage(BoundaryTexts.saveFailed);
      return;
    }
    if (!written) {
      _showMessage(BoundaryTexts.saveFailed);
      return;
    }
    setState(_endDrawing);
    _controller.move(FitToBounds(boundsOf(area)));
    await _offerBoundaryAcres(asked.withoutRun(), areaAcres(area));
  }

  /// S03-12 AC3's offer for the property [asked] names, whose boundary was
  /// just saved, with the property as stored now. Offered only while that
  /// property is still current, so the offer never names or writes to
  /// another one (D04-13).
  Future<void> _offerBoundaryAcres(Asked asked, double? acres) async {
    final property = await ref
        .read(propertyRepositoryProvider)
        .getById(asked.propertyId!);
    if (!asked.still || property == null) return;
    await _useBoundaryAcres(asked, property, acres);
  }

  /// [useBoundaryAcres] from this map, once [asked]'s check has passed (so
  /// this state is mounted).
  Future<void> _useBoundaryAcres(
    Asked asked,
    Property property,
    double? acres,
  ) => useBoundaryAcres(
    context,
    ref,
    asked: asked,
    property: property,
    boundaryAcres: acres,
    onMessage: _showMessage,
  );

  // -------------------------------------------------------------------------
  // The boundary's sheet (S03-12 AC6, AC7)

  /// The boundary tapped, or "Edit property boundary": its sheet.
  Future<void> _openBoundary() async {
    if (_moving != null || _placingAtCenter || _formOpen || _toolRunning) {
      return;
    }
    // The property whose boundary the sheet shows, kept from before the
    // sheet and the read: by the time either ends, another property may be
    // current, and its map never opens an edit of this one's boundary
    // (D04-14).
    final asked = ask();
    final propertyId = asked.propertyId!;
    final result = await showBoundarySheet(
      context,
      propertyId: propertyId,
      // That day's boundary on a visit (S05-12).
      visit: _visit,
      // On today's map and a past year (S05-8), off on a date (S05-12
      // AC5).
      changeable: !_boundaryToolsOff,
      onMessage: _showMessage,
    );
    if (!asked.still || result == null) return;
    switch (result) {
      case BoundarySheetResult.editShape:
        // The outline the view draws: on a past year, that year's (S05-8
        // AC5).
        final reading = ref
            .read(
              mapShownBoundaryProvider((propertyId: propertyId, visit: _visit)),
            )
            .value;
        _startEdit(boundaryId, reading?.area);
      case BoundarySheetResult.deleted:
        setState(() => _refitWithoutBoundary = true);
    }
  }

  // -------------------------------------------------------------------------
  // Moving a shape's points (S03-11 AC6, S03-12 AC6)

  /// "Edit shape" on a line or an area of one part, a feature's (with
  /// [feature]) or the boundary's ([boundaryId]); [from] when "Where it's
  /// been" started it (S05-6).
  void _startEdit(
    String id,
    Geometry? shape, {
    MapFeatureInfo? feature,
    _FromPlaces? from,
  }) {
    if (!canEditShape(shape)) return;
    setState(() {
      _edit = switch (shape) {
        final LineGeometry line => ShapeEdit.line(line),
        final AreaGeometry area => ShapeEdit.area(area),
        _ => null,
      };
      _editId = id;
      _editFeature = feature;
      _editFrom = from;
      _handleHeld = false;
      _editRun?.end();
      _editRun = ToolRun();
    });
  }

  void _endEdit() {
    _edit = null;
    _editId = null;
    _editFeature = null;
    _editFrom = null;
    _handleHeld = false;
    _savingShape = false;
    _editRun?.end();
    _editRun = null;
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

  /// The handle is let go: an area's full S03-6 AC4 check runs once, so a
  /// crossing anywhere keeps its message until it is fixed (S04-33 AC1).
  void _onVertexDragEnd(String id, int index) {
    if (id != _editId) return;
    final held = _handleHeld;
    _handleHeld = false;
    final edit = _edit;
    if (edit == null || !held) return;
    setState(() => _edit = edit.dragEnded());
  }

  void _undoMove() {
    final edit = _edit;
    if (edit != null) setState(() => _edit = edit.undo());
  }

  /// Whether the edit holds moves that "Cancel" would drop: its points
  /// differ from those when it began, and Save isn't writing them (S04-33
  /// AC3). Moves that put every point back are no change.
  bool get _shapeChanged => (_edit?.changed ?? false) && !_savingShape;

  /// "Discard changes to this shape?" with "Keep editing" and "Discard";
  /// true for "Discard" (S04-33 AC3). Cancel, Back, and S05-20's question
  /// that comes while it shows, share it.
  Future<bool> _askDiscardShape() => _askingShape ??= () async {
    try {
      return await askDiscardChanges(
        context,
        title: DrawingTexts.discardShapeTitle,
      );
    } finally {
      _askingShape = null;
    }
  }();

  /// "Cancel", or system back: the shape stays as it was saved. With the
  /// shape changed, "Discard changes to this shape?" first: "Discard" puts
  /// the shape back, and "Keep editing" stays in the edit with the moves
  /// (S04-33 AC3).
  Future<void> _cancelEdit() async {
    if (_edit == null) return;
    final asked = ask(run: _editRun);
    if (_shapeChanged && !await _askDiscardShape()) return;
    // The same edit, still running: not ended meanwhile by a reminder's
    // "Discard", another property or Save.
    if (!asked.still) return;
    setState(_endEdit);
  }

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
    // The property whose shape this is, kept from before the first wait:
    // by the time an answer lands, another property may be current
    // (D04-13), or the edit may have ended (D44).
    final asked = ask(run: _editRun);
    if (id == boundaryId) {
      await _saveBoundaryEdit(asked, edit, geometry as AreaGeometry);
      return;
    }
    // A feature's changed shape asks after the full check and before the
    // write, about the place the view shows as the box opens (D40): "It
    // changed" or "Fix the outline" on today's map (S05-4 AC3), "It changed
    // later" or "Fix the outline" on a past year (S05-10 AC6), "Fix the
    // outline" alone on a date (AC8); today's plain case asks nothing and
    // is a fix (S05-4 AC4). The boundary's is [_saveBoundaryEdit] (S05-8).
    // Started from "Where it's been" (S05-6), the view shows the row's
    // place (`placeShowOpens`), and the box asks about it in every view:
    // "Fix the outline" alone (AC4), or "It changed later" alone for "Add
    // an earlier place" (AC2), the plain case included.
    final from = _editFrom;
    final question = _questionFor(id);
    final feature = _editFeature;
    var answer = const ChangeAnswer.fix();
    if (question != null &&
        (from != null || changeBoxFor(question) != ChangeBox.plain)) {
      // One box at a time. While it shows, the edit still counts as
      // changed, so a tapped reminder asks "Discard changes to this
      // shape?" (S04-33 AC4, S05-4 AC7).
      if (_askingSave) return;
      _askingSave = true;
      final ChangeAnswer? picked;
      try {
        picked = await showDialog<ChangeAnswer>(
          context: context,
          builder: (context) => ShapeChangeDialog(
            name: feature?.name ?? '',
            featureId: id,
            kind: geometry.kind,
            question: question,
            fixOnly: from?.isFix ?? false,
            earlierOn: from?.earlierOn,
          ),
        );
      } finally {
        _askingSave = false;
      }
      // "Cancel" goes back to the edit with its moves; an edit ended
      // meanwhile (a reminder's "Discard", another property) writes
      // nothing (S05-4 AC6, AC7).
      if (!asked.still || picked == null) return;
      answer = picked;
    }
    // Save is disabled only while the write runs (S04-33 AC3).
    setState(() => _savingShape = true);
    final written = await _written(
      _writePlace(id, question, answer, geometry, from: from),
    );
    if (!asked.still) {
      // Another property became current meanwhile: the edit ended with it,
      // another property's tools are untouched, and nothing is offered to
      // the property now shown (D04-13). A failed write still says so.
      if (!written) _showMessage(DrawingTexts.saveFailed);
      return;
    }
    if (!written) {
      setState(() => _savingShape = false);
      _showMessage(DrawingTexts.saveFailed);
      return;
    }
    setState(_endEdit);
    // The view stays and the camera doesn't move; off today's map, and for
    // a change started from "Where it's been", a message repeats the dates
    // the box named (S05-10 AC7, S05-6 AC4).
    if (feature != null) {
      _announceChange(question, answer, feature, fixOnly: from?.isFix ?? false);
    }
  }

  /// The boundary's Save (S05-8 AC1, AC5, AC9), after the full check: about
  /// the outline the view shows as the box opens (D40), "Save the new
  /// property boundary?" on today's map ("The property changed" or "Fix the
  /// outline"), "Change the 2023 map?" on a past year ("It changed later" or
  /// "Fix the outline"). Today's plain case (the day the boundary was first
  /// drawn, or the day the outline shown began) asks nothing and is a fix;
  /// its added date is the one the write reads
  /// (`PropertyRepository.boundaryAddedOn`), so the box never offers what
  /// the write refuses. "Cancel" goes back to the edit with its moves. The
  /// acreage is offered when the outline's acreage changed and today's
  /// boundary is the one changed (S03-12 AC6, S05-8 AC4). A failed or
  /// refused write says "The boundary couldn't be saved." and the edit
  /// goes on.
  Future<void> _saveBoundaryEdit(
    Asked asked,
    ShapeEdit edit,
    AreaGeometry area,
  ) async {
    // One box at a time. While it shows, the edit still counts as changed,
    // so a tapped reminder asks first (S04-33 AC4, S05-20).
    if (_askingSave) return;
    _askingSave = true;
    PlaceQuestion? question;
    var answer = const ChangeAnswer.fix();
    try {
      final addedOn = await ref
          .read(propertyRepositoryProvider)
          .boundaryAddedOn(asked.propertyId!);
      if (!asked.still) return;
      question = _boundaryInView()?.question(
        ref.read(todayProvider),
        addedOn: addedOn,
      );
      final box = question;
      if (box != null && changeBoxFor(box) != ChangeBox.plain && mounted) {
        final picked = await showDialog<ChangeAnswer>(
          context: context,
          builder: (context) => BoundarySaveDialog(question: box),
        );
        // "Cancel" goes back to the edit with its moves; an edit ended
        // meanwhile (a reminder's "Discard", another property) writes
        // nothing.
        if (!asked.still || picked == null) return;
        answer = picked;
      }
    } finally {
      _askingSave = false;
    }
    // Save is disabled only while the write runs (S04-33 AC3).
    setState(() => _savingShape = true);
    final written = await _written(
      _writeBoundary(asked.propertyId!, question, answer, area),
    );
    if (!asked.still) {
      // Another property became current meanwhile: the edit ended with it,
      // and nothing is offered to the property now shown (D04-13). A
      // failed write still says so.
      if (!written) _showMessage(BoundaryTexts.saveFailed);
      return;
    }
    if (!written) {
      setState(() => _savingShape = false);
      _showMessage(BoundaryTexts.saveFailed);
      return;
    }
    setState(_endEdit);
    // Total acres is one number: offered only when today's boundary
    // changed (S05-8 AC4).
    if (question != null &&
        !changesTodaysBoundary(question, answer.answer, date: answer.date)) {
      return;
    }
    final before = areaAcres(edit.original as AreaGeometry);
    final after = areaAcres(area);
    final changed =
        before == null ||
        after == null ||
        roundAcres(before) != roundAcres(after);
    if (changed) await _offerBoundaryAcres(asked.withoutRun(), after);
  }

  /// The boundary's write for [answer] about [question]'s outline of
  /// property [propertyId], with [shape] (S05-8, S05-9): "Fix the outline"
  /// (and the plain case) changes the outline shown; "The property
  /// changed" adds an outline from its date; "It changed later" gives the
  /// outline shown the shape up to the day before its date, on the view
  /// the box asked about. Each names the outline shown with the dates the
  /// box showed (D40). With no outline shown, a refusal.
  Future<Object> _writeBoundary(
    String propertyId,
    PlaceQuestion? question,
    ChangeAnswer answer,
    AreaGeometry shape,
  ) async {
    if (question == null) {
      throw const WriteRefused(
        WriteRefusalReason.gone,
        'No boundary in the view',
      );
    }
    final places = ref.read(propertyRepositoryProvider).boundaryPlaces;
    final shown = ShownDates.of(question.shown);
    return switch ((answer.answer, answer.date)) {
      (PlaceAnswer.moved, final date?) => places.moved(
        propertyId,
        shown,
        date: date,
        shape: shape,
      ),
      (PlaceAnswer.movedLater, final date?) => places.movedLater(
        propertyId,
        shown,
        date: date,
        shape: shape,
        view: question.view,
      ),
      _ => places.fix(propertyId, shown, shape),
    };
  }

  /// Whether [write] succeeded. A refusal from the write path (an
  /// `ArgumentError` for a rule, a `StateError` for a row that's gone) or a
  /// failed write gives false ([writeSucceeded], S04-35 AC16); the screen
  /// says so and the tool goes on. Any other error surfaces.
  static Future<bool> _written(Future<Object> write) =>
      writeSucceeded(() => write);

  /// System back while a tool runs does what its "Cancel" does (S03-11
  /// AC4), and so it does while the crosshair of "Point at the center of
  /// the map" shows (S03-32 AC7).
  void _onBack() {
    if (_placingAtCenter) {
      _cancelPlacing();
    } else if (_drawing != null) {
      unawaited(_cancelDrawing());
    } else if (_edit != null) {
      unawaited(_cancelEdit());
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
    // For this move, while the map shows: a drag meanwhile keeps it
    // current (S05-18 AC1).
    final asked = ask(run: _moveRun, onScreen: true);
    setState(() => _findingPosition = true);
    final LocationResult result;
    try {
      result = await ref
          .read(locationServiceProvider)
          .currentPosition(timeout: locationTimeout);
    } finally {
      if (mounted) setState(() => _findingPosition = false);
    }
    // The move ended, or the map isn't showing as the fix comes: no dialog
    // and no message, as if the user had canceled (S04-30 AC1).
    if (!asked.still) return;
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

  /// "Move Feeder 4 here?" (S03-10 AC5, S05-4 AC1): "It moved" adds a
  /// place from its date, "Fix position" changes the place shown; on the
  /// day the feature was added or last moved, today's "Move", a fix (AC4).
  /// "Cancel" (or Back, or a tap outside) puts the point back and keeps
  /// moving; a box closed from outside keeps the drag (D05-6).
  Future<void> _confirmMove(GeoPoint to, {double? accuracyMeters}) async {
    final feature = _moving;
    if (feature == null) return;
    // The place shown, read from the view as the box opens: what the box
    // asks about and the write names (D40, design 6.10). Started from
    // "Where it's been", the view shows the row's place (S05-6 AC2, AC4).
    final from = _moveFrom;
    final question = _questionFor(feature.id);
    final asked = ask(run: _moveRun);
    final closed = await showDialog<Object?>(
      context: context,
      builder: (context) => MovePointDialog(
        name: feature.name,
        to: to,
        accuracyMeters: accuracyMeters,
        featureId: feature.id,
        question: question,
        fixOnly: from?.isFix ?? false,
        earlierOn: from?.earlierOn,
      ),
    );
    // Another property became current while the dialog (or its date
    // picker) was open: the move ended with it, and nothing is saved to
    // the last one's point (S04-5 AC4, S05-4 AC6).
    if (!asked.still) return;
    if (closed is! ChangeAnswer) {
      // A box closed from outside (a reminder for this property, whose
      // `closeRootPopups` closes it with null) keeps the drag, so "Move" is
      // there as left (S05-20 AC4, D05-6), as Save's box keeps an edit's
      // moves.
      if (closed == MoveBoxClosed.canceled) setState(() => _movedTo = null);
      return;
    }
    final answer = closed;
    // A refusal (an `ArgumentError`, a `StateError` or a `WriteRefused`,
    // S04-34 AC2, S05-4 AC6) says so as a failed write does, and moving
    // goes on with the drag kept.
    // While it writes, the move holds nothing unsaved (S05-20 AC5).
    _savingMove = true;
    final write = _writePlace(
      feature.id,
      question,
      answer,
      PointGeometry(to),
      from: from,
    );
    final written = await _written(write);
    if (!asked.still) {
      // This move ended meanwhile (another property became current): a
      // move begun since is left as it is (S05-18 AC5). A failed write
      // still says so.
      if (!written) _showMessage(MoveTexts.saveFailed);
      return;
    }
    _savingMove = false;
    if (!written) {
      _showMessage(MoveTexts.saveFailed);
      return;
    }
    _cancelMove();
    // The view stays and the camera doesn't move; off today's map, and for
    // a change started from "Where it's been", a message repeats the dates
    // the box named (S05-10 AC7, S05-6 AC4).
    _announceChange(question, answer, feature, fixOnly: from?.isFix ?? false);
  }

  /// The message after [answer] about [question]'s place of [feature] is
  /// saved, when it has one (S05-10 AC7, `changeSavedMessage`): "Feeder 4
  /// was here until Dec 31, 2023." or "Fixed where Feeder 4 was from Jun
  /// 14, 2022 to Mar 2, 2024.", with the dates the box named (D40). Today's
  /// "It moved" and "Fix position" say nothing more than today.
  void _announceChange(
    PlaceQuestion? question,
    ChangeAnswer answer,
    MapFeatureInfo feature, {
    bool fixOnly = false,
  }) {
    final kind = feature.geometry?.kind;
    if (question == null || kind == null) return;
    final message = changeSavedMessage(
      question,
      answer.answer,
      date: answer.date,
      subject: FeatureSubject(feature.name, kind),
      fixOnly: fixOnly,
    );
    if (message != null) _showMessage(message);
  }

  /// The question a box asks about feature [featureId] (S05-4; D40,
  /// design 6.10): the place the view shows now, taken each time a box
  /// opens, with the view, today and the day the feature was added. Null
  /// when the view hasn't the feature.
  PlaceQuestion? _questionFor(String featureId) {
    final features = ref
        .read(
          mapShownFeaturesProvider((
            propertyId: widget.property.id,
            visit: _visit,
          )),
        )
        .value;
    final shown = features?.inView(featureId);
    if (features == null || shown == null) return null;
    return PlaceQuestion(
      shown: shown.place,
      view: features.view,
      today: ref.read(todayProvider),
      addedOn: shown.item.addedOn,
    );
  }

  /// The write for [answer] about [question]'s place of feature
  /// [featureId] with [shape] (S05-4, S05-9, S05-10): "Fix position" /
  /// "Fix the outline" (and the plain case) changes the place shown; "It
  /// moved" / "It changed" adds a place from its date; "It moved later" /
  /// "It changed later" gives the place shown the shape up to the day
  /// before its date, on the view the box asked about. Each names the
  /// place shown with the dates the box showed (D40). With no place shown,
  /// a refusal. For "Add an earlier place" ([from], S05-6 AC2), "It moved
  /// later" is S05-9's `movedLater` with no view: the day is inside the
  /// earliest place's own limits, whatever the view.
  Future<Object> _writePlace(
    String featureId,
    PlaceQuestion? question,
    ChangeAnswer answer,
    Geometry shape, {
    _FromPlaces? from,
  }) async {
    if (question == null) {
      throw StateError('Feature $featureId is not in the view');
    }
    final places = ref.read(mapFeatureRepositoryProvider).places;
    final shown = ShownDates.of(question.shown);
    return switch ((answer.answer, answer.date)) {
      (PlaceAnswer.moved, final date?) => places.moved(
        featureId,
        shown,
        date: date,
        shape: shape,
      ),
      (PlaceAnswer.movedLater, final date?) => places.movedLater(
        featureId,
        shown,
        date: date,
        shape: shape,
        view: from?.earlierOn == null ? question.view : null,
      ),
      _ => places.fix(featureId, shown, shape),
    };
  }

  void _cancelMove() => setState(_endMove);

  void _endMove() {
    _moving = null;
    _movedTo = null;
    _moveFrom = null;
    _savingMove = false;
    _moveRun?.end();
    _moveRun = null;
  }

  /// The property marker tapped (S04-18 AC1): its sheet, with where its
  /// point came from and "Place on map", which opens that route once the
  /// sheet has closed. Only while no tool runs (AC2): then the surface has
  /// no `onPropertyTap`, and a tap on the marker reaches the tool.
  Future<void> _openPropertySheet(String propertyId) async {
    if (_moving != null || _placingAtCenter || _formOpen || _toolRunning) {
      return;
    }
    final asked = ask();
    final router = GoRouter.of(context);
    final placeOnMap = await showPropertyMarkerSheet(
      context,
      propertyId: propertyId,
    );
    // Another property became current while the sheet was open: it closed
    // with no answer (S04-5 AC4).
    if (!asked.still || placeOnMap != true) return;
    await router.push<Object?>(AppRoutes.placeOnMap(propertyId));
  }

  @override
  void dispose() {
    _tools.unregister(this);
    _controller.dispose();
    _snackBarHeight.dispose();
    super.dispose();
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

  /// "Go to my location" (S03-9 AC3): one position, and the camera moves
  /// there; a failure's message shows only while the map is what the user
  /// sees (S05-16).
  Future<void> _goToMyLocation() async {
    if (_busy) return;
    final asked = ask();
    // The same, current only while the map shows: for the failure's
    // message (S05-16 AC1).
    final showing = ask(onScreen: true);
    setState(() => _locating = true);
    final LocationResult result;
    try {
      result = await ref.read(locationServiceProvider).currentPosition();
    } finally {
      if (mounted) setState(() => _locating = false);
    }
    // Another property became current meanwhile: its map doesn't move to
    // a position asked for on this one's.
    if (!asked.still) return;
    switch (result) {
      case LocationFound(:final latitude, :final longitude):
        final point = GeoPoint(latitude, longitude);
        setState(() => _myLocation = point);
        _controller.move(CenterOn(point, pointZoom));
      case LocationPermissionDenied() ||
          LocationPermissionDeniedForever() ||
          LocationOff() ||
          LocationTimedOut():
        // The Map tab was left (or covered) before the answer came: no
        // message, as for the three requests that show "Finding your
        // position…" (S05-16 AC1, S04-30 AC1).
        if (!showing.still) return;
        _showLocationError(result);
    }
  }

  /// "Show property" (S05-26 AC2, O59): one camera move to [target], the
  /// view's [MapView.propertyTarget], through the start's [startMove], on
  /// the tap itself (D46). It moves the camera only and waits for nothing:
  /// a running tool goes on with its work and its bar, nothing is asked
  /// and nothing is saved (AC5). Off while a position is being found, as
  /// "Go to my location" is, so the two moves never race.
  void _showProperty(MapStart target) {
    if (_busy) return;
    _controller.move(startMove(target));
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
    // Never offered on a date (S05-12 AC5); on a past year since S05-11.
    if (_busy || _formOpen || _toolRunning || _addOff) return;
    // The boundary the view draws (S05-8): its sheet when there is one,
    // else drawing it, which on a past year asks "Add to the 2023 map?".
    final shownBoundary = ref
        .read(
          mapShownBoundaryProvider((
            propertyId: widget.property.id,
            visit: _visit,
          )),
        )
        .value;
    final hasBoundary = shownBoundary == null
        ? widget.property.boundary != null
        : shownBoundary.area != null || shownBoundary.isUnreadable;
    final asked = ask();
    final choice = await showAddToMapSheet(context, hasBoundary: hasBoundary);
    if (!asked.still || choice == null) return;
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
    final asked = ask(onScreen: true);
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
    if (!asked.still) return;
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
    // "Add" is never offered on a date (S05-12 AC5); on a past year since
    // S05-11.
    if (_busy || _moving != null || _edit != null || _addOff) return;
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
    final asked = ask();
    final saved = await _pushForm(
      PointGeometry(point),
      accuracyMeters: accuracyMeters,
    );
    if (!asked.still || saved == null) return;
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
  /// AC2); the saved feature, or null when it was left unsaved. On a past
  /// year the route carries the year in view, and the form adds to that
  /// year's map (S05-11 AC1, AC6).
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
          year: offerPastYearAdd(shownView, ref.read(todayProvider))?.year,
        ),
      );
      return result is NewFeatureSaved ? result : null;
    } finally {
      _formOpen = false;
    }
  }

  /// "Feeder 4 added" (S03-9 AC6); when the view or the filters hide the
  /// new feature, "Feeder 4 added. Your filters hide it." with "Show",
  /// which makes the smallest change that shows it (S03-13 AC5, S04-31
  /// AC1, S05-3 AC8).
  ///
  /// A past year's "Add" says "Feeder 9 added to the 2023 map."; when the
  /// view hides it (its dates keep it off the year, or "Only features with
  /// work logged"), "Show" follows design 6.3's table (S05-11 AC5, AC10).
  void _announceAdded(NewFeatureSaved saved) {
    final id = widget.property.id;
    final filter = ref.read(mapFilterProvider(id)).value ?? MapFilter.none();
    final years = ref.read(entryYearsByFeatureProvider(id)).value ?? const {};
    final feature = saved.feature;
    final inView = featuresIn(mapShownBy(filter), [feature]);
    if (inView.isNotEmpty &&
        visibleFeatures([inView.single.item], filter, years).isNotEmpty) {
      _showMessage(switch (saved.year) {
        final year? => FeatureFormTexts.addedToYear(saved.name, year),
        null => FeatureFormTexts.added(saved.name),
      });
      return;
    }
    _showMessage(
      MapFilterTexts.addedButHidden(saved.name),
      action: SnackBarAction(
        label: MapFilterTexts.show,
        onPressed: () => unawaited(_showHidden(id, feature)),
      ),
    );
  }

  /// The snack bar's "Show" (S03-13 AC5): a filter that can't be saved
  /// says so, and the map stays as it was (S04-34 AC6).
  Future<void> _showHidden(String propertyId, MapFeatureInfo feature) async {
    // A filter that changes the view shown asks first while a tool holds
    // unsaved work (S05-20 AC9).
    //
    // No check: only a failure is said, in the Map tab, whatever shows by
    // then; the filter is the property's own (S04-34 AC6).
    final shown = await showHiddenFeature(
      ref,
      propertyId,
      feature,
      // Only for the property this map shows: another's filter changes no
      // view here.
      askBefore: (filter) => mounted && propertyId == widget.property.id
          ? _askBeforeView(_shownWith(filter))
          : null,
    );
    if (!shown) _showMessage(photoChangeFailedMessage);
  }

  /// Saves [filter] for property [propertyId] on this phone (S03-7 AC7);
  /// the map follows it. One that can't be saved says so, and the map
  /// stays as it was (S04-34 AC6).
  void _saveFilter(String propertyId, MapFilter filter) {
    unawaited(() async {
      // No check: only a failure is said, in the Map tab, whatever shows by
      // then; the filter is the property's own (S04-34 AC6).
      final saved = await saveMapFilter(ref, propertyId, filter);
      if (!saved) _showMessage(photoChangeFailedMessage);
    }());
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
      // A save refused once the sheet has closed says so here, as the
      // feature and boundary sheets' failures do (S04-35 AC15).
      onMessage: _showMessage,
      // A year that changes the view shown asks first while a tool holds
      // unsaved work; the chips that keep it ask nothing (S05-20 AC9,
      // AC10).
      askBefore: (filter) => _askBeforeView(_shownWith(filter)),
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
    ref.listen(
      mapShownProvider(property.id),
      (before, after) => _viewChanged(before?.value, after.value),
    );
    final layers = ref.watch(baseLayersProvider);
    final view = ref.watch(
      mapViewProvider((
        propertyId: property.id,
        visit: _visit,
        selection: _selected,
      )),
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
        if (ref
                .read(
                  mapShownFeaturesProvider((
                    propertyId: property.id,
                    visit: _visit,
                  )),
                )
                .value
            case final features?) {
          _focusOnce(features);
        }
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
        zoomButtons: ref.watch(zoomButtonsProvider).value ?? false,
        layer: layers.requireValue.defaultLayer,
        view: identical(scene, mapView.scene)
            ? mapView
            : mapView.withScene(scene),
        legendOpen: _legendOpen,
        onCloseLegend: () => setState(() => _legendOpen = false),
        // The property the map shows (D25, S04-9 AC6).
        onChangeIcons: () => context.push(AppRoutes.mapIcons(property.id)),
        // "Clear" never changes the view (D05-4): see [clearedFilter]. It
        // goes through the one function all the same (S05-20 AC9).
        onClearFilters: () =>
            unawaited(_saveFilterAsking(clearedFilter(mapView.shown))),
        // "Show today": "Any year", the other filters kept (S05-3 AC5).
        // Asks first when a tool holds unsaved work (S05-20 AC9; tools run
        // on a past year from S05-10).
        onShowToday: () =>
            unawaited(_saveFilterAsking(mapView.filter.withYear(null))),
        // The date card's "Show today" or "Show 2024" ends the visit and
        // saves nothing (S05-12 AC3, AC4); asks first as "Show today"
        // does.
        onEndVisit: () => unawaited(_setVisitAsking(null)),
        controller: _controller,
        myLocation: _myLocation,
        offline: mapOffline,
        lookupAvailable: _lookupAvailable,
        snackBarHeight: _snackBarHeight,
        locating: _locating,
        busy: _busy,
        findingPosition: _findingPosition,
        placingAtCenter: _placingAtCenter,
        showCrosshair: _placingAtCenter || drawing != null,
        doubleTapZoom: !_toolRunning,
        onGoToMyLocation: _goToMyLocation,
        onShowProperty: _showProperty,
        onTilesFailed: onTilesFailed,
        onTilesRecovered: onTilesRecovered,
        onTap: drawing == null ? null : _onTap,
        onLongPress: _onLongPress,
        onAddPoint: _openAddSheet,
        onDrawBoundary: () => _startDrawing(DrawingTarget.boundary),
        onPlaceOnMap: () =>
            context.push(AppRoutes.placeOnMap(widget.property.id)),
        onPlaceAtCenter: _placeAtCenter,
        // "Add" is never offered on a date (S05-12 AC5); on a past year
        // since S05-11.
        showAdd: idle && mapView.changeable,
        onCancelPlacing: _cancelPlacing,
        // A feature the filters hide isn't in the scene, so the surface
        // can't report a tap on it (S03-13 AC5).
        onFeatureTap: _toolRunning ? null : _openFeature,
        onBoundaryTap: idle ? _openBoundary : null,
        // The marker's sheet, only while no tool runs (S04-18 AC1, AC2).
        // With it the real surface makes the marker a button of its own
        // (S04-13 AC2, S04-18 AC3).
        onPropertyTap: idle ? _openPropertySheet : null,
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
                // The zoom buttons' switch (S08-12, Q285).
                IconButton(
                  key: const ValueKey('map-layers'),
                  tooltip: MapLayersTexts.title,
                  onPressed: () => showMapLayersSheet(context, overview: false),
                  icon: const Icon(Icons.layers),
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

/// A "Move" or "Edit shape" started from "Where it's been" (S05-6), on a
/// view that shows the row's place: for a fix (AC4), or for "Add an
/// earlier place" with [earlierOn], the day the feature moved from the
/// earlier place (AC2).
final class _FromPlaces {
  const _FromPlaces.fix() : earlierOn = null;
  const _FromPlaces.earlier(DateTime this.earlierOn);

  final DateTime? earlierOn;

  /// Whether it is a fix: its box offers "Fix position" (or "Fix the
  /// outline") alone.
  bool get isFix => earlierOn == null;
}

class _MapBody extends StatelessWidget {
  const _MapBody({
    required this.zoomButtons,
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
    this.onShowToday,
    this.onEndVisit,
    this.onShowProperty,
    this.showCrosshair = false,
    this.doubleTapZoom = true,
    this.onTap,
    this.onDrawBoundary,
    this.onPlaceOnMap,
    this.onFeatureTap,
    this.onBoundaryTap,
    this.onPropertyTap,
    this.onMarkerDrag,
    this.onMarkerDragEnd,
    this.onVertexDrag,
    this.onVertexDragEnd,
    this.toolBar,
    this.liftToolBar = false,
  });

  /// Whether "+" and "−" show (S08-12, Q285).
  final bool zoomButtons;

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

  /// The past year's card's "Show today" (S05-3 AC5).
  final VoidCallback? onShowToday;

  /// The date card's button, which ends the visit (S05-12 AC3).
  final VoidCallback? onEndVisit;
  final VoidCallback onGoToMyLocation;

  /// "Show property" (S05-26): moves the camera to the view's
  /// [MapView.propertyTarget].
  final ValueChanged<MapStart>? onShowProperty;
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

  /// The property marker was tapped (S04-18 AC1); null while a tool runs.
  final ValueChanged<String>? onPropertyTap;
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

  /// The map's height that a tool's bar leaves, where the body allows it:
  /// the credit at its largest, the margins and the three map buttons in
  /// one column at the right edge, clear of the crosshair (D03-140). It is
  /// what the bar's cap ([maxBarHeight]) aims at, not a promise: a bar's
  /// buttons keep their height first, so on a short body (a phone turned
  /// sideways, or a lifting bar over a long message) the map has less, down
  /// to nothing (D47, S05-30).
  static const minMapHeight = 240.0;

  /// The least share of the body a bar's cap allows, on a body too short
  /// for [minMapHeight] (landscape).
  static const minBarShare = 0.4;

  /// The cap on a tool's bar in a body [bodyHeight] tall: what leaves the
  /// map [minMapHeight], but at least [minBarShare] of the body. It caps
  /// the bar's text, never its buttons (D47; D05-15, D05-16): past it, the
  /// text scrolls ([ToolBarText]), down to none, and the buttons keep the
  /// height their layout gives them, so a bar whose padding, gap and
  /// buttons need more than the cap is that tall.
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
                    onPropertyTap: onPropertyTap,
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
                  child: MapOverlays(
                    attribution: layer.attribution,
                    snackBarHeight: snackBarHeight,
                    bodyHeight: constraints.maxHeight,
                    keepCenterClear: bar != null,
                    bottomCardYields: bar == null && legendOpen,
                    statusCards: [
                      // A date: one card, with the count when the
                      // filters hide something (S05-12 AC3).
                      if (view.visit case final visit?)
                        _VisitCard(
                          date: visit.date,
                          savedYear: view.filter.year,
                          onEnd: onEndVisit,
                          counts: view.counts.hidesAny ? view.counts : null,
                        )
                      // A past year: one card, with the count and "Clear"
                      // when the filters hide something (S05-3 AC5).
                      else if (view.pastYearShown case final year?)
                        _YearCard(
                          year: year,
                          onShowToday: onShowToday,
                          counts: view.counts.hidesAny ? view.counts : null,
                          onClear: onClearFilters,
                        )
                      else if (view.counts.hidesAny)
                        _FilterBar(
                          shown: view.counts.shown,
                          total: view.counts.total,
                          onClear: onClearFilters,
                        ),
                      if (findingPosition) const _FindingPosition(),
                      if (offline) const OfflineBanner(text: offlineBannerText),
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
                            // "Add" is never offered on a date (S05-12
                            // AC5); on a past year since S05-11, where the
                            // form asks "Add to the 2023 map?" (S05-11
                            // AC3). "Draw boundary" is on on a past
                            // year, where Save asks "Add to the 2023 map?"
                            // (S05-8 AC5).
                            onAddPoint: busy || !view.changeable
                                ? null
                                : onAddPoint,
                            onDrawBoundary: busy || !view.boundaryChangeable
                                ? null
                                : onDrawBoundary,
                            onPlaceOnMap: busy ? null : onPlaceOnMap,
                          )
                        : null,
                    buttons: MapButtons(
                      controller: controller,
                      zoomButtons: zoomButtons,
                      last: IconButton.filled(
                        style: mapButtonStyle(),
                        tooltip: 'Go to my location',
                        onPressed: busy ? null : onGoToMyLocation,
                        icon: locating
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location),
                      ),
                      more: [
                        // Only with a boundary or a point to show (S05-26
                        // AC3): with none, nothing here makes it work.
                        if ((view.propertyTarget, onShowProperty) case (
                          final target?,
                          final onShow?,
                        ))
                          IconButton.filled(
                            key: const ValueKey('map-show-property'),
                            style: mapButtonStyle(),
                            tooltip: showPropertyLabel,
                            onPressed: busy ? null : () => onShow(target),
                            // The property marker's house (S04-4 AC3).
                            icon: const Icon(Icons.home),
                          ),
                      ],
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
          // its own text, which is capped to keep the bar within
          // [maxBarHeight], so the map keeps room for its buttons beside the
          // crosshair where the body allows (D03-140).
          // A bar that lifts sits above the snack bar showing, and is capped
          // in the body less the snack bar, so the map keeps that room too
          // (S04-32 AC2).
          // D47 (S05-30): the body is shared in a fixed order. The bar is
          // bounded by the body, not by its cap, so its buttons get their
          // height first, as laid out; the cap limits only its text
          // ([ToolBarCap], [ToolBarText]). The lift under a lifting bar asks
          // for the message's height and takes what the body leaves after
          // the bar, so the buttons stay whole, and above the message
          // whenever both fit; past that, the message covers the bar until
          // it goes. The map takes the rest, down to nothing.
          if (bar != null)
            ValueListenableBuilder<double>(
              valueListenable: snackBarHeight,
              builder: (context, snackBar, _) {
                final body = constraints.maxHeight;
                final lift = liftToolBar ? math.min(snackBar, body) : 0.0;
                final cap = maxBarHeight(body - lift);
                return ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: body),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ToolBarCap(
                        overCap: math.max(0.0, body - cap),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: body),
                          child: bar,
                        ),
                      ),
                      Flexible(
                        child: SizedBox(
                          key: const ValueKey('tool-bar-lift'),
                          height: lift,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context) => Card(
    key: const ValueKey('map-filter-bar'),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: _CardLine(
        icon: Icons.filter_list,
        text: MapFilterTexts.showing(shown, total),
        action: MapFilterTexts.clear,
        onAction: onClear,
      ),
    ),
  );
}

/// One line of a status card: an icon, [text], and a text button,
/// [action], beside it while it fits; with larger text, on a line of its
/// own under it, so it is never squeezed out of view. With no [action],
/// the text alone.
class _CardLine extends StatelessWidget {
  const _CardLine({
    super.key,
    required this.icon,
    required this.text,
    this.action,
    this.onAction,
    this.actionKey,
  });

  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: colors.onSurfaceVariant),
              const SizedBox(width: 12),
              Flexible(
                child: Text(text, style: TextStyle(color: colors.onSurface)),
              ),
            ],
          ),
        ),
        if (action case final action?)
          TextButton(key: actionKey, onPressed: onAction, child: Text(action)),
      ],
    );
  }
}

/// "Showing the 2023 map" with "Show today", while a past year shows
/// (S05-3 AC5), and under it "Showing 8 of 12 features" with "Clear" while
/// the filters hide something: one card, not two. It stays while a tool
/// runs, with the other status cards.
class _YearCard extends StatelessWidget {
  const _YearCard({
    required this.year,
    required this.onShowToday,
    required this.counts,
    required this.onClear,
  });

  final int year;
  final VoidCallback? onShowToday;

  /// The count, when the filters hide something.
  final FeatureCounts? counts;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final counts = this.counts;
    return Card(
      key: const ValueKey('map-year-card'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardLine(
              icon: Icons.history,
              text: MapFilterTexts.showingYearMap(year),
              action: MapFilterTexts.showToday,
              actionKey: const ValueKey('map-year-card-show-today'),
              onAction: onShowToday,
            ),
            if (counts != null)
              _CardLine(
                icon: Icons.filter_list,
                text: MapFilterTexts.showing(counts.shown, counts.total),
                action: MapFilterTexts.clear,
                actionKey: const ValueKey('map-year-card-clear'),
                onAction: onClear,
              ),
          ],
        ),
      ),
    );
  }
}

/// "Showing the map on Feb 3, 2023" with one button, "Show today", or "Show
/// 2024" when a year is chosen in "Filters" (S05-12 AC3): it ends the visit
/// and saves nothing. Under it "Showing 8 of 12 features" while the
/// filters other than the year hide something, with no button: the card
/// has one, and "Clear" would change the saved filter the button goes
/// back to. One card, as the past year's (S05-3 AC5).
class _VisitCard extends StatelessWidget {
  const _VisitCard({
    required this.date,
    required this.savedYear,
    required this.onEnd,
    required this.counts,
  });

  final DateTime date;

  /// The year chosen in "Filters", or null for "Any year".
  final int? savedYear;
  final VoidCallback? onEnd;

  /// The count, when the filters hide something.
  final FeatureCounts? counts;

  @override
  Widget build(BuildContext context) {
    final counts = this.counts;
    final year = savedYear;
    return Card(
      key: const ValueKey('map-visit-card'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardLine(
              icon: Icons.event_outlined,
              text: MapFilterTexts.showingMapOn(date),
              action: year == null
                  ? MapFilterTexts.showToday
                  : MapFilterTexts.showYear(year),
              actionKey: const ValueKey('map-visit-card-end'),
              onAction: onEnd,
            ),
            if (counts != null)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _CardLine(
                  key: const ValueKey('map-visit-card-count'),
                  icon: Icons.filter_list,
                  text: MapFilterTexts.showing(counts.shown, counts.total),
                ),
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
