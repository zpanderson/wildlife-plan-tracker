import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/current_property.dart';
import '../../core/app/map_overview.dart';
import '../../core/data/watch_providers.dart'
    show countyLinesProvider, zoomButtonsProvider;
import '../../core/domain/map/county_names.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/overview.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';
import '../../core/map/map_surface.dart';
import '../../core/map/reference_lines.dart';
import '../../core/map/reference_lines_provider.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/property_switcher_sheet.dart';
import '../../core/widgets/property_title.dart';
import 'map_buttons.dart';
import 'map_layers_sheet.dart';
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
/// 4.5). A fit takes [topPadding] at the top when it is given, so its
/// markers sit below the status cards (`overviewFitTopPadding`, S04-46
/// AC3); without it, the start's padding all round. A center is unchanged:
/// `keepCenterClear` keeps the map's center clear of the cards.
CameraMove overviewCameraMove(OverviewStart start, {double? topPadding}) =>
    switch (start) {
      OverviewFit(:final bounds, :final padding, :final maxZoom) => FitToBounds(
        bounds,
        padding: padding,
        topPadding: topPadding,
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
/// "+", "−", "Show all properties" and, once the lines' file is read,
/// "Map layers" (S04-45 AC1): no "Add", long-press, crosshair or "Go to my
/// location", and it asks for no position (NFR-8).
///
/// Under the markers it draws the outline of Texas from the bundled file,
/// with and without signal, while the grouping zoom is at most the file's
/// `maxZoom` (S04-17 AC5). The file is read when the overview first needs
/// it, and nothing waits for it: until it is read, or if it can't be, the
/// overview shows without it and without "Map layers" (AC6; S04-45 AC10).
/// With "County lines and names" on (a setting on this phone, D34), it
/// draws the county lines under the outline and the counties' names that
/// the names' rule places clear of the markers, worked out again only when
/// the markers regroup or change (S04-45 AC3, AC9; D33).
///
/// While any property isn't on the map, a card at the top left says how
/// many, and its "Show" opens "Not on the map", where each can be placed
/// (S04-16). With none placed, the camera shows Texas with the card. Each
/// fit keeps the markers below the status cards (the card and the offline
/// banner) as they are laid out when the camera moves (S04-46). When the
/// banner shows after a fit that didn't count it, and the camera is still
/// where that fit put it, the same fit is made again counting it (S04-50).
class OverviewMap extends ConsumerStatefulWidget {
  const OverviewMap({super.key});

  @override
  ConsumerState<OverviewMap> createState() => _OverviewMapState();
}

class _OverviewMapState extends ConsumerState<OverviewMap>
    with MapNetworkWatch<OverviewMap>, MapAsking<OverviewMap> {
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

  /// The markers last grouped, and the data and zoom they were grouped
  /// from.
  ({OverviewData data, double? zoom})? _groupedFrom;
  List<OverviewMarker> _markers = const [];

  /// The counties' names last placed, and what they were placed from: the
  /// file's lines, the grouping zoom, the text scale and the markers'
  /// boxes (S04-45 AC9).
  ({
    OverviewReferenceLines lines,
    double zoom,
    double textScale,
    List<WorldBox> markerBoxes,
    List<SceneReferenceLabel> labels,
  })?
  _named;

  /// The scene last built, and what it was built from.
  ({
    List<OverviewMarker> markers,
    String? selection,
    List<SceneReferenceLine> reference,
    List<SceneReferenceLabel> labels,
  })?
  _builtFrom;
  MapScene _scene = buildOverviewScene(const []);

  /// Where the status cards end, measured after layout for the fit's top
  /// padding (S04-46 AC3).
  final _statusCards = MapStatusCardsMeasure();

  /// Whether the last build showed a status card.
  var _hasStatusCards = false;

  /// Whether the last build showed the offline banner: the status cards a
  /// fit made after that build's layout measures (S04-50).
  var _bannerShown = false;

  /// The overview's last fit, kept to make it again below the offline
  /// banner (S04-50), or null before the first.
  _LastFit? _lastFit;

  /// How many fits are waiting for the frame's layout (`_move`).
  var _fitsWaiting = 0;

  /// Whether the surface is built. When the overview opens with a status
  /// card, it is built from the frame after the cards are first laid out,
  /// so its first view is the fit that counts them, and it never asks for
  /// tiles of a view the user doesn't see (S04-46 AC3). With no status
  /// card it is built at once.
  var _surfaceReady = false;

  /// Whether the frame that measures the cards before the surface is
  /// built has been asked for.
  var _awaitingCards = false;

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
    _noteCamera();
    final level = overviewGroupingZoom(zoom);
    if (level != _groupZoom) setState(() => _groupZoom = level);
  }

  /// Fits the camera to every placed property (S04-12 AC4), below the
  /// status cards (S04-46 AC3). With [now], the move is made at once: only
  /// after layout.
  void _fitAll(OverviewData data, {bool now = false}) {
    _fittedPoints = _placedPoints(data);
    final start = overviewStart([for (final p in data.placed) p.point]);
    if (now) {
      _moveNow(start);
    } else {
      _move(start);
    }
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

  /// Moves the camera to [start]. With [again], the move is that fit made
  /// again below the offline banner (S04-50), dropped if another fit or
  /// the user has moved the camera since it was asked for.
  void _move(OverviewStart start, {_LastFit? again}) {
    if (_controller.view == null && !_hasStatusCards) {
      // Before the surface is on screen, with no status card: it starts
      // there, with the start's padding (S04-46 AC3: nothing to measure).
      final move = overviewCameraMove(start);
      _lastFit = _LastFit(start, move, banner: false);
      _controller.move(move);
    } else {
      // After layout, so the status cards are measured as laid out when the
      // camera moves (S04-46 AC3); and moving the camera notifies
      // listeners, which can't happen in build.
      _fitsWaiting++;
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          _fitsWaiting--;
          _moveNow(start, again: again);
        })
        // A button's tap (not a build) waits for a frame too.
        ..ensureVisualUpdate();
    }
  }

  /// Moves the camera to [start] now, with the fit's top padding for the
  /// status cards as laid out (S04-46 AC1, AC3). Only after layout.
  void _moveNow(OverviewStart start, {_LastFit? again}) {
    if (!mounted) return;
    final move = overviewCameraMove(start, topPadding: _fitTopPadding());
    if (again != null) {
      // Another fit since, or the user moved the camera: it stays.
      if (!identical(again, _lastFit) || again.moved) return;
      if (move == again.move) {
        // The banner leaves the fit as it was (its top padding was already
        // the cap): the camera is already there.
        again.banner = _bannerShown;
        return;
      }
    }
    final fit = _lastFit = _LastFit(start, move, banner: _bannerShown);
    _controller.move(move);
    // Where the move put the camera, if the surface didn't report it.
    if (identical(fit, _lastFit)) _noteCamera();
  }

  /// Notes whether the camera is still where the last fit put it (S04-50):
  /// the first camera the surface gives once the fit is applied is where
  /// the fit put it, and any other after it is the user's (a pan, a pinch,
  /// a double tap, "+" or "−").
  void _noteCamera() {
    final fit = _lastFit;
    final center = _controller.center;
    final zoom = _controller.zoom;
    if (fit == null || fit.moved || center == null || zoom == null) return;
    // A fit waiting for the surface isn't applied yet.
    if (_controller.pending != null) return;
    final at = fit.camera;
    if (at == null) {
      fit.camera = (center: center, zoom: zoom);
    } else if (at.center != center || (at.zoom - zoom).abs() > 1e-6) {
      fit.moved = true;
    }
  }

  /// The offline banner shows after the last fit, which didn't count it,
  /// and the camera is still where that fit put it: the same fit is made
  /// again, with the top padding for the status cards as laid out with
  /// the banner (S04-50 AC1). Not when a fit is already waiting for this
  /// frame's layout: that one counts the banner. A center (`OverviewCenter`)
  /// stays: `keepCenterClear` keeps it clear.
  void _fitAgainBelowBanner() {
    final fit = _lastFit;
    if (!_bannerShown ||
        fit == null ||
        fit.banner ||
        fit.moved ||
        _fitsWaiting > 0 ||
        fit.start is! OverviewFit) {
      return;
    }
    _move(fit.start, again: fit);
  }

  /// The fit's top padding for the status cards as last laid out (0 dp of
  /// cards with none), or null before the overlays are laid out.
  double? _fitTopPadding() {
    final measured = _statusCards.measure();
    if (measured == null) return null;
    return overviewFitTopPadding(
      cardsBottom: measured.cardsBottom,
      mapHeight: measured.mapHeight,
    );
  }

  /// The overview opened with a status card: once the cards are laid out
  /// (this frame), the first fit counts them and the surface is built,
  /// starting there (S04-46 AC3).
  void _awaitStatusCards() {
    if (_awaitingCards) return;
    _awaitingCards = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final data = ref.read(overviewDataProvider).value;
      if (data != null) _fitAll(data, now: true);
      setState(() => _surfaceReady = true);
    });
  }

  /// The scene for [data] at the grouping zoom, built again only when the
  /// markers, the selection, the reference lines or the counties' names
  /// change. No marker shows before the camera has a zoom, so none is
  /// grouped for a zoom it isn't at.
  ///
  /// The reference lines are [lines]' objects, made once when the file was
  /// read, so every scene has the same ones and the surface keeps their
  /// layer (S04-17 AC7): while the grouping zoom is at most the file's
  /// `maxZoom`, the outline of Texas, and with [countyLines] (the option,
  /// S04-45 AC3) the county lines under it; none deeper (S04-17 AC5).
  MapScene _sceneFor(
    OverviewData data,
    OverviewReferenceLines? lines, {
    required bool countyLines,
    required double textScale,
  }) {
    final zoom = _groupZoom;
    final grouped = _groupedFrom;
    if (grouped == null ||
        !identical(grouped.data, data) ||
        grouped.zoom != zoom) {
      _markers = zoom == null
          ? const []
          : groupOverviewMarkers(data.placed, zoom);
      _groupedFrom = (data: data, zoom: zoom);
    }
    final reference =
        lines?.at(zoom, countyLines: countyLines) ??
        const <SceneReferenceLine>[];
    final labels = countyLines
        ? _countyNames(lines, zoom, textScale)
        : _noNames();
    final from = _builtFrom;
    if (from != null &&
        identical(from.markers, _markers) &&
        from.selection == _selection &&
        identical(from.reference, reference) &&
        identical(from.labels, labels)) {
      return _scene;
    }
    _scene = buildOverviewScene(
      _markers,
      selection: _selection,
      reference: reference,
      referenceLabels: labels,
    );
    _builtFrom = (
      markers: _markers,
      selection: _selection,
      reference: reference,
      labels: labels,
    );
    return _scene;
  }

  /// No counties' names: the option is off, the file isn't read, or the
  /// grouping zoom is past its `maxZoom` or not known yet.
  List<SceneReferenceLabel> _noNames() {
    _named = null;
    return const [];
  }

  /// The counties' names at the grouping [zoom] (S04-45 AC4, AC9; D33),
  /// from the names' rule (`countyNamesRuleProvider`), clear of the
  /// markers as drawn. The rule is called again only when the markers
  /// regroup (the grouping zoom changes), the markers' boxes change, the
  /// text size changes or the option is turned on: panning, zooming within
  /// a half level, selecting a marker or renaming a property doesn't call
  /// it. The real zoom is never below [zoom], so a county's circle on the
  /// screen is never smaller than the rule assumed.
  List<SceneReferenceLabel> _countyNames(
    OverviewReferenceLines? lines,
    double? zoom,
    double textScale,
  ) {
    if (lines == null || zoom == null || !lines.shownAt(zoom)) {
      return _noNames();
    }
    final boxes = overviewMarkerBoxes(_markers, zoom);
    final named = _named;
    if (named != null &&
        identical(named.lines, lines) &&
        named.zoom == zoom &&
        named.textScale == textScale &&
        listEquals(named.markerBoxes, boxes)) {
      return named.labels;
    }
    final rule = ref.read(countyNamesRuleProvider);
    final names = rule(
      lines.data.counties,
      zoom: zoom,
      maxZoom: lines.data.maxZoom,
      textScale: textScale,
      markerBoxes: boxes,
    );
    final labels = List<SceneReferenceLabel>.unmodifiable([
      for (final name in names)
        SceneReferenceLabel(text: name.name, point: name.point),
    ]);
    _named = (
      lines: lines,
      zoom: zoom,
      textScale: textScale,
      markerBoxes: boxes,
      labels: labels,
    );
    return labels;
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
    final asked = ask();
    final result = await showOverviewMarkerSheet(
      context,
      propertyIds: marker.memberIds,
    );
    // The overview ended meanwhile: the sheet closed with no result.
    if (!asked.still) return;
    setState(() => _selection = null);
    switch (result) {
      case OverviewZoomIn(:final points):
        // No deeper than propertyZoom (S04-15 AC6), below the status cards
        // (S04-46 AC3).
        _move(overviewStart(points));
      case OverviewOpenMap(:final propertyId):
        await _openMap(propertyId);
      case null:
        break;
    }
  }

  /// The overview shows every property, not one of them (D44).
  @override
  String? get shownPropertyId => null;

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
    // Not waited for: null while it is read, or when it can't be (AC6).
    final referenceLines = ref.watch(overviewReferenceLinesProvider).value;
    // Off while it is read, with no row, or when it can't be (S04-45 AC2).
    final countyLines = ref.watch(countyLinesProvider).value ?? false;
    // The names follow the phone's text size, with no cap (S04-45 AC4).
    final textScale =
        MediaQuery.textScalerOf(context).scale(countyNameFontSize) /
        countyNameFontSize;
    final Widget body;
    if (layers.hasError) {
      body = const _Centered("The map's imagery settings couldn't be read.");
    } else if (data.hasError) {
      body = const _Centered("Your properties couldn't be loaded.");
    } else if (!layers.hasValue || !data.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final overview = data.requireValue;
      final layer = layers.requireValue.defaultLayer;
      final offline = mapOffline;
      final statusCards = [
        if (overview.placement.notOnMap case final missing
            when missing.isNotEmpty)
          NotOnMapCard(
            count: missing.length,
            onShow: () => showNotOnMapSheet(context),
          ),
        if (offline) const OfflineBanner(text: overviewOfflineBannerText),
      ];
      _hasStatusCards = statusCards.isNotEmpty;
      _bannerShown = offline;
      if (!_surfaceReady && !_hasStatusCards) _surfaceReady = true;
      if (_surfaceReady) {
        _fitWhenPlacedChange(overview);
        _fitAgainBelowBanner();
      } else {
        _awaitStatusCards();
      }
      body = LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            Positioned.fill(
              child: _surfaceReady
                  ? MapSurface(
                      layer: layer,
                      scene: _sceneFor(
                        overview,
                        referenceLines,
                        countyLines: countyLines,
                        textScale: textScale,
                      ),
                      controller: _controller,
                      onPropertyTap: _openMarker,
                      onTilesFailed: onTilesFailed,
                      onTilesRecovered: onTilesRecovered,
                    )
                  // One frame, while the status cards are measured.
                  : const ColoredBox(
                      key: ValueKey('overview-measuring'),
                      color: Color(mapBackgroundColor),
                    ),
            ),
            Positioned.fill(
              key: const ValueKey('map-overlays'),
              child: MapOverlays(
                attribution: layer.attribution,
                snackBarHeight: _snackBarHeight,
                bodyHeight: constraints.maxHeight,
                statusCards: statusCards,
                statusCardsMeasure: _statusCards,
                bottomCard: null,
                buttons: MapButtons(
                  controller: _controller,
                  zoomButtons: ref.watch(zoomButtonsProvider).value ?? false,
                  last: IconButton.filled(
                    style: mapButtonStyle(),
                    tooltip: OverviewTexts.showAll,
                    onPressed: () => _fitAll(overview),
                    icon: const Icon(Icons.zoom_out_map),
                  ),
                  more: [
                    // Only with the file read (S04-45 AC1, AC10).
                    if (referenceLines != null)
                      IconButton.filled(
                        key: const ValueKey('overview-map-layers'),
                        style: mapButtonStyle(),
                        tooltip: MapLayersTexts.title,
                        onPressed: () => showMapLayersSheet(context),
                        icon: const Icon(Icons.layers),
                      ),
                  ],
                ),
                action: null,
                // The status cards (S04-16's card and the offline banner)
                // end above the map's center and scroll there, as they do
                // above the crosshair (D03-140), so what sits at the center
                // can be tapped at any text size: the marker the fit
                // centers (a group of properties at one point, or close
                // enough that the fit stops at propertyZoom), and any
                // marker the user pans to the center. One placed property
                // gets Texas's fit (overview design 4.5), not the center.
                // The other markers are kept below the status cards by the
                // fit's top padding (S04-46).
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

/// The overview's last fit (S04-50): its start (the placed properties, or
/// a group's after its "Zoom in"), the move made, whether the offline
/// banner was laid out when the move measured the status cards, where the
/// move put the camera, and whether the camera has moved since.
class _LastFit {
  _LastFit(this.start, this.move, {required this.banner});

  final OverviewStart start;
  final CameraMove move;

  /// Whether the fit counted the offline banner.
  bool banner;

  /// The camera once the move was applied, or null until the surface
  /// gives it.
  ({GeoPoint center, double zoom})? camera;

  /// Whether the camera has moved since, not by the overview.
  var moved = false;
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
