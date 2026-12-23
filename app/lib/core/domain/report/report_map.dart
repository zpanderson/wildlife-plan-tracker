/// The report's maps (S13-3, S13-4; RPT-6, D93; map-work.md 4.6): what the
/// year's map holds, and where each part of it goes on the page. Pure: the
/// renderer in `core/report/pdf/` draws what [layoutMapPage] placed, over
/// the scene `reportMapScene` builds from the same [ReportMap] (D21, D52).
library;

import 'dart:math' as math;

import '../map/activity_colors.dart';
import '../map/geo_point.dart';
import '../map/geometry.dart';
import '../map/inner_point.dart';
import '../map/map_feature.dart';
import '../map/map_fit.dart';
import '../map/map_symbol.dart';
import '../map/marker_groups.dart';
import '../map/symbol_library.dart';
import '../map/tile_math.dart';

/// The map's width on the page, in points: the sections' width on Letter.
const mapPageWidth = 504.0;

/// The least and most its height may be: the property's own shape decides
/// between them, and the most leaves room for the title and what is under
/// the map.
const mapPageMinHeight = 300.0;
const mapPageMaxHeight = 470.0;

/// The clear space around the property: room for a place at its edge, with
/// its number.
const mapPagePadding = 30.0;

/// The closest a map page looks: about 850 ft across. A property smaller
/// than that, or a lone place, isn't enlarged further.
const mapPageMaxZoom = 18.0;

/// A place's disc, the ring round one worked in the year, and its picture,
/// in points.
const mapDiscRadius = 8.0;
const mapRingRadius = 11.0;
const mapPictureSize = 12.0;

/// A place's number: bold, on a white box beside its disc, large enough to
/// read on a black and white print.
const mapNumberSize = 9.0;
const mapNumberHeight = 12.0;
const mapNumberMargin = 2.5;

/// The longest the scale bar is.
const mapScaleBarMaxLength = 120.0;

/// The most close-up pages a report has (map-work.md 4.6).
const maxCloseUps = 4;

/// A close-up's height, and the clear space around the places it is for.
const closeUpHeight = 420.0;
const closeUpPadding = 40.0;

/// The closest a close-up looks: about 430 ft across, as the app's own map.
const closeUpMaxZoom = 19.0;

/// How far apart a close-up puts the nearest places it is for, in points,
/// when that leaves room for them all: discs and numbers side by side.
const closeUpSpacing = 32.0;

/// A place's number, or "5 to 9" for several, as wide as the bold face
/// sets it (Liberation Sans Bold's advances; a test holds them to it).
double mapNumberWidth(String text) =>
    text
        .split('')
        .fold(
          0.0,
          (sum, character) =>
              sum +
              switch (character) {
                ' ' || ',' => 0.278,
                't' => 0.333,
                'o' => 0.611,
                _ => 0.5561,
              },
        ) *
    mapNumberSize;

/// [numbers], which are in order, in as few words as they take: "7",
/// "5, 6", "5 to 9", "2, 5 to 9".
String numbersText(Iterable<int> numbers) {
  final runs = <(int, int)>[];
  for (final number in numbers) {
    if (runs.isNotEmpty && runs.last.$2 == number - 1) {
      runs.last = (runs.last.$1, number);
    } else {
      runs.add((number, number));
    }
  }
  return [
    for (final (first, last) in runs)
      switch (last - first) {
        0 => '$first',
        1 => '$first, $last',
        _ => '$first to $last',
      },
  ].join(', ');
}

/// One place of the year's map.
final class ReportMapPlace {
  const ReportMapPlace({
    required this.feature,
    required this.worked,
    required this.point,
    required this.number,
  });

  /// The place, as it last was in the year (D37).
  final MapFeatureInfo feature;

  /// Whether an entry of the year is linked to it.
  final bool worked;

  /// Where its picture and number go; null when this version can't read
  /// its shape (D16): it is listed, not drawn.
  final GeoPoint? point;

  /// Its number on every map and in the key, from 1; null when not drawn.
  final int? number;

  @override
  String toString() => 'ReportMapPlace($number, ${feature.name})';
}

/// A marker of a map: a place's disc, or one shared by places that would
/// cover each other, centered at ([x], [y]), and the box its numbers are in.
final class MapMarker {
  MapMarker({
    required Iterable<ReportMapPlace> places,
    required this.x,
    required this.y,
    required this.numberBox,
  }) : places = List.unmodifiable(places);

  /// By number.
  final List<ReportMapPlace> places;
  final double x;
  final double y;
  final MapBox numberBox;

  bool get isShared => places.length > 1;

  /// Whether any of its places was worked: it has a ring.
  bool get worked => places.any((place) => place.worked);

  /// "7", or "5 to 9".
  String get number => numbersText([for (final p in places) p.number!]);
}

/// One map of the report: where it looks, and its markers by number.
final class MapView {
  MapView({required this.fit, required Iterable<MapMarker> markers})
    : markers = List.unmodifiable(markers);

  final MapFit fit;
  final List<MapMarker> markers;
}

/// A page that shows apart the places of one or more shared markers.
final class MapCloseUp {
  MapCloseUp({
    required this.number,
    required this.view,
    required Iterable<ReportMapPlace> places,
  }) : places = List.unmodifiable(places);

  /// 1 to [maxCloseUps].
  final int number;
  final MapView view;

  /// The places it is for, by number. Others near them are on it too.
  final List<ReportMapPlace> places;

  /// "4 to 7".
  String get numbers => numbersText([for (final p in places) p.number!]);
}

/// The year's map, as the report draws it.
final class ReportMap {
  ReportMap._({
    required this.year,
    required this.boundary,
    required this.view,
    required Iterable<MapCloseUp> closeUps,
    required this.bounds,
    required Iterable<ReportMapPlace> places,
    required this.choices,
  }) : places = List.unmodifiable(places),
       closeUps = List.unmodifiable(closeUps);

  final int year;

  /// The year's boundary, or null with none this version can read.
  final AreaGeometry? boundary;

  /// The whole property.
  final MapView view;

  /// The close-up pages, at most [maxCloseUps], in the order of their
  /// places' numbers.
  final List<MapCloseUp> closeUps;

  /// The whole map's place on the page.
  MapFit get fit => view.fit;

  /// Every map of the report, the whole property first.
  Iterable<MapView> get views => [view, for (final c in closeUps) c.view];

  /// Around everything drawn.
  final GeoBounds bounds;

  /// Every place that was there in the year: those drawn by number, then
  /// those whose shape can't be read, by name.
  final List<ReportMapPlace> places;

  /// The property's own pictures (D26).
  final SymbolChoices choices;

  /// The places drawn, by number.
  Iterable<ReportMapPlace> get drawn => places.where((p) => p.number != null);

  SymbolPicture pictureOf(ReportMapPlace place) => choices.pictureFor(
    featureSymbol(place.feature.type, place.feature.activity),
  );

  /// The color of [place]'s disc: its activity's when it was worked in the
  /// year, else gray.
  int colorOf(ReportMapPlace place) =>
      place.worked ? activityColor(place.feature.activity) : noActivityColor;

  /// Whether [marker]'s places have one picture and one color, so it is
  /// drawn as each of them would be.
  bool looksAlike(MapMarker marker) {
    final first = marker.places.first;
    return marker.places.every(
      (place) =>
          colorOf(place) == colorOf(first) &&
          pictureOf(place).id == pictureOf(first).id,
    );
  }

  /// The close-up that shows [marker]'s places, or null.
  MapCloseUp? closeUpOf(MapMarker marker) {
    for (final closeUp in closeUps) {
      if (closeUp.places.contains(marker.places.first)) return closeUp;
    }
    return null;
  }
}

/// A place before it has its number.
typedef _Spot = ({MapFeatureInfo feature, bool worked, GeoPoint point});

/// The year's map from its [boundary] and its [features], each as the year
/// draws it (`boundaryIn`, `featuresIn`; D37), with [workedIds] the places
/// the year's entries are linked to. Null when there is nothing to draw
/// (D52).
///
/// Places that would cover each other share a marker (`groupMarkers`), and
/// up to [maxCloseUps] pages show such places apart. Markers are numbered
/// as the page is read, in rows from the north, west to east; the places of
/// one marker follow each other, so it reads "5 to 9".
ReportMap? reportMapOf({
  required int year,
  required AreaGeometry? boundary,
  required Iterable<MapFeatureInfo> features,
  required Set<String> workedIds,
  required SymbolChoices choices,
}) {
  final drawn = [
    for (final feature in features)
      if (feature.geometry != null) feature,
  ];
  if (boundary == null && drawn.isEmpty) return null;
  final bounds = GeoBounds.around([
    ...?boundary?.allPoints,
    for (final feature in drawn) ...feature.geometry!.allPoints,
  ]);
  final inner = mapPageWidth - 2 * mapPagePadding;
  final fit = fitBounds(
    bounds,
    width: mapPageWidth,
    height: (heightForWidth(bounds) * inner + 2 * mapPagePadding).clamp(
      mapPageMinHeight,
      mapPageMaxHeight,
    ),
    padding: mapPagePadding,
    maxZoom: mapPageMaxZoom,
  );

  final spots = <_Spot>[
    for (final feature in drawn)
      (
        feature: feature,
        worked: workedIds.contains(feature.id),
        point: markerPoint(feature.geometry!),
      ),
  ];
  _sortAsRead(spots, (spot) => fit.project(spot.point));
  final digits = mapNumberWidth('${spots.length}');
  final groups = _groupsOn(
    fit,
    spots,
    (members) =>
        members.length == 1 ? digits : 2 * digits + mapNumberWidth(' to '),
  );
  _sortAsRead(groups, (group) => (group.x, group.y));

  // The close-ups, then the numbers: a marker's places follow each other,
  // and so do those that share a marker on its close-up too.
  final closeUps = _chooseCloseUps(fit, spots, groups);
  final numbers = <int, int>{};
  for (final group in groups) {
    final apart = closeUps
        .where((closeUp) => closeUp.members.containsAll(group.members))
        .firstOrNull
        ?.order;
    for (final i in apart?.where(group.members.contains) ?? group.members) {
      numbers[i] = numbers.length + 1;
    }
  }
  final numbered = {
    for (final MapEntry(key: i, value: number) in numbers.entries)
      i: ReportMapPlace(
        feature: spots[i].feature,
        worked: spots[i].worked,
        point: spots[i].point,
        number: number,
      ),
  };
  MapMarker markerOf(MarkerGroup group) {
    final places = _byNumber(group.members.map((i) => numbered[i]!));
    final text = numbersText([for (final place in places) place.number!]);
    return MapMarker(
      places: places,
      x: group.x,
      y: group.y,
      numberBox: _trimmed(
        group.label,
        group.x,
        mapNumberWidth(text) + 2 * mapNumberMargin,
      ),
    );
  }

  MapView viewOf(MapFit fit, List<MarkerGroup> groups) => MapView(
    fit: fit,
    markers: groups.map(markerOf).toList()
      ..sort((a, b) => a.places.first.number! - b.places.first.number!),
  );

  final ordered = [
    for (final closeUp in closeUps)
      (
        closeUp: closeUp,
        places: _byNumber(closeUp.members.map((i) => numbered[i]!)),
      ),
  ]..sort((a, b) => a.places.first.number! - b.places.first.number!);
  final unread = [
    for (final feature in features)
      if (feature.geometry == null) feature,
  ]..sort(_byName);
  return ReportMap._(
    year: year,
    boundary: boundary,
    bounds: bounds,
    choices: choices,
    view: viewOf(fit, groups),
    closeUps: [
      for (final (index, (:closeUp, :places)) in ordered.indexed)
        MapCloseUp(
          number: index + 1,
          places: places,
          view: viewOf(
            closeUp.fit,
            // With the numbers it now has.
            _groupsOn(
              closeUp.fit,
              spots,
              (members) => mapNumberWidth(
                numbersText([for (final i in members) numbers[i]!]..sort()),
              ),
            ),
          ),
        ),
    ],
    places: [
      ..._byNumber(numbered.values),
      for (final feature in unread)
        ReportMapPlace(
          feature: feature,
          worked: workedIds.contains(feature.id),
          point: null,
          number: null,
        ),
    ],
  );
}

/// [box], made for the widest number, cut to [width] on the side away from
/// its marker, at [x]: it still covers nothing.
MapBox _trimmed(MapBox box, double x, double width) {
  if (box.width <= width) return box;
  final left = box.left > x
      ? box.left
      : box.right < x
      ? box.right - width
      : (box.left + box.right - width) / 2;
  return MapBox(left, box.top, left + width, box.bottom);
}

List<ReportMapPlace> _byNumber(Iterable<ReportMapPlace> places) =>
    places.toList()..sort((a, b) => a.number! - b.number!);

/// Sorts [items] in rows from the top, left to right; those at one spot
/// keep the order of [items].
void _sortAsRead<T>(List<T> items, (double, double) Function(T item) at) {
  const rowHeight = 3 * mapDiscRadius;
  final keyed =
      [
        for (final (index, item) in items.indexed)
          (item: item, index: index, at: at(item)),
      ]..sort((a, b) {
        final byRow = (a.at.$2 ~/ rowHeight) - (b.at.$2 ~/ rowHeight);
        if (byRow != 0) return byRow;
        final byX = a.at.$1.compareTo(b.at.$1);
        return byX != 0 ? byX : a.index - b.index;
      });
  items.setAll(0, [for (final (:item, index: _, at: _) in keyed) item]);
}

/// The markers of [spots] on [fit]'s map: those whose disc is wholly on it.
/// The members are indexes in [spots]. [numberWidth] is their numbers'.
List<MarkerGroup> _groupsOn(
  MapFit fit,
  List<_Spot> spots,
  double Function(List<int> members) numberWidth,
) {
  final on = <int>[];
  final circles = <MarkerSpot>[];
  for (final (i, spot) in spots.indexed) {
    final (x, y) = fit.project(spot.point);
    if (x < mapRingRadius ||
        y < mapRingRadius ||
        x > fit.width - mapRingRadius ||
        y > fit.height - mapRingRadius) {
      continue;
    }
    on.add(i);
    circles.add((
      x: x,
      y: y,
      radius: spot.worked ? mapRingRadius : mapDiscRadius,
    ));
  }
  return [
    for (final group in groupMarkers(
      circles,
      width: fit.width,
      height: fit.height,
      pictureSize: mapPictureSize,
      labelHeight: mapNumberHeight,
      labelWidth: (members) =>
          numberWidth([for (final i in members) on[i]]) + 2 * mapNumberMargin,
    ))
      group.of(on),
  ];
}

/// A close-up being chosen: where it looks, the spots it is for, and all it
/// shows in the order to number them.
final class _CloseUp {
  _CloseUp(this.fit, this.members, this.order, this.worked);

  final MapFit fit;
  final Set<int> members;
  final List<int> order;

  /// How many of [members] were worked in the year.
  final int worked;

  /// Whether it goes before [other]: more worked places, then more places.
  bool isBefore(_CloseUp other) => worked == other.worked
      ? members.length > other.members.length
      : worked > other.worked;
}

/// The close-ups of [groups]' shared markers, at most [maxCloseUps]: only
/// of those with a place worked in the year, since the report shows what was
/// done, and first those with the most worked places, then the most places.
/// One that also shows another such marker's places apart is that marker's
/// too. A marker whose places no close-up could part has none.
List<_CloseUp> _chooseCloseUps(
  MapFit whole,
  List<_Spot> spots,
  List<MarkerGroup> groups,
) {
  final left = [
    for (final group in groups)
      if (group.isShared && group.members.any((i) => spots[i].worked)) group,
  ];
  final digits = mapNumberWidth('${spots.length}');
  // Each marker's view, and the markers on it.
  final views = [
    for (final group in left)
      if (_closeUpFit(whole, spots, group.members) case final fit?)
        (
          group: group,
          fit: fit,
          on: _groupsOn(
            fit,
            spots,
            (members) => members.length == 1
                ? digits
                : 2 * digits + mapNumberWidth(' to '),
          ),
        ),
  ];
  for (final view in views) {
    _sortAsRead(view.on, (marker) => (marker.x, marker.y));
  }
  final chosen = <_CloseUp>[];
  while (chosen.length < maxCloseUps) {
    _CloseUp? best;
    for (final (:group, :fit, :on) in views) {
      if (!left.contains(group)) continue;
      final alone = {
        for (final marker in on)
          if (!marker.isShared) marker.members.single,
      };
      // At least one of its own places by itself, or it shows nothing new.
      if (on.where((m) => m.members.any(group.members.contains)).length < 2) {
        continue;
      }
      final members = {
        ...group.members,
        for (final other in left)
          if (other.members.every(alone.contains)) ...other.members,
      };
      final closeUp = _CloseUp(fit, members, [
        for (final marker in on) ...marker.members,
      ], members.where((i) => spots[i].worked).length);
      if (best == null || closeUp.isBefore(best)) best = closeUp;
    }
    if (best == null) break;
    final found = best;
    chosen.add(found);
    left.removeWhere((group) => found.members.containsAll(group.members));
  }
  return chosen;
}

/// Where a close-up of [members] looks: near enough that the nearest two
/// are [closeUpSpacing] apart and at least twice as near as [whole], as far
/// as all of them fit and [closeUpMaxZoom] allows. Null when it would be no
/// nearer than [whole], or all of them are at one point.
MapFit? _closeUpFit(MapFit whole, List<_Spot> spots, List<int> members) {
  var nearest = double.infinity;
  for (final (k, i) in members.indexed) {
    final (x, y) = whole.project(spots[i].point);
    for (final j in members.skip(k + 1)) {
      final (otherX, otherY) = whole.project(spots[j].point);
      final dx = x - otherX;
      final dy = y - otherY;
      final distance = math.sqrt(dx * dx + dy * dy);
      if (distance > 0.001) nearest = math.min(nearest, distance);
    }
  }
  if (nearest.isInfinite) return null;
  final fit = fitBounds(
    GeoBounds.around([for (final i in members) spots[i].point]),
    width: mapPageWidth,
    height: closeUpHeight,
    padding: closeUpPadding,
    maxZoom: math.min(
      closeUpMaxZoom,
      whole.zoom + math.max(1, math.log(closeUpSpacing / nearest) / math.ln2),
    ),
  );
  return fit.zoom > whole.zoom + 0.5 ? fit : null;
}

int _byName(MapFeatureInfo a, MapFeatureInfo b) {
  final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

/// Where a place's picture and number go: a point itself, halfway along a
/// line, or inside an area (its box's center when it can't be measured).
GeoPoint markerPoint(Geometry geometry) => switch (geometry) {
  PointGeometry(:final point) => point,
  LineGeometry(:final points) => _halfway(points),
  final AreaGeometry area => areaInnerPoint(area) ?? _centerOf(boundsOf(area)),
};

GeoPoint _centerOf(GeoBounds bounds) => GeoPoint(
  (bounds.southWest.latitude + bounds.northEast.latitude) / 2,
  (bounds.southWest.longitude + bounds.northEast.longitude) / 2,
);

GeoPoint _halfway(List<GeoPoint> points) {
  final lengths = [
    for (var i = 1; i < points.length; i++)
      lengthMeters(LineGeometry([points[i - 1], points[i]])),
  ];
  var left = lengths.fold(0.0, (sum, length) => sum + length) / 2;
  for (final (i, length) in lengths.indexed) {
    if (left <= length && length > 0) {
      final a = points[i];
      final b = points[i + 1];
      final t = left / length;
      return GeoPoint(
        a.latitude + (b.latitude - a.latitude) * t,
        a.longitude + (b.longitude - a.longitude) * t,
      );
    }
    left -= length;
  }
  return points.first;
}

// ----------------------------------------------------------------- imagery

/// The imagery layer the page may be drawn on, as plain values, and which
/// of its tiles this phone has.
final class MapImagery {
  MapImagery({
    required this.attribution,
    required this.minZoom,
    required this.maxNativeZoom,
    required this.tileSize,
    Iterable<TileId> onPhone = const [],
  }) : onPhone = Set.unmodifiable(onPhone);

  /// The credit the layer's file gives (D39).
  final String attribution;
  final int minZoom;
  final int maxNativeZoom;
  final int tileSize;
  final Set<TileId> onPhone;

  int _zoomFor(MapView view) => pageTileZoom(
    view.fit,
    minZoom: minZoom,
    maxNativeZoom: maxNativeZoom,
    tileSize: tileSize,
  );

  /// The tiles that fill [view]'s map, row by row.
  List<TileId> tilesOf(MapView view) =>
      tilesTouching(view.fit, _wholePage(view), _zoomFor(view));

  /// Those of [tilesOf] under the property itself, [bounds], which the map
  /// can't do without.
  List<TileId> neededOf(MapView view, GeoBounds bounds) => tilesTouching(
    view.fit,
    view.fit.boxOf(bounds).intersect(_wholePage(view)),
    _zoomFor(view),
  );

  /// The tiles that fill every map of [map], each once, the whole
  /// property's first: what a build fetches.
  List<TileId> tilesFor(ReportMap map) =>
      {for (final view in map.views) ...tilesOf(view)}.toList();

  /// Those of [tilesFor] no map can do without.
  List<TileId> neededFor(ReportMap map) =>
      {for (final view in map.views) ...neededOf(view, map.bounds)}.toList();
}

MapBox _wholePage(MapView view) =>
    MapBox(0, 0, view.fit.width, view.fit.height);

// ---------------------------------------------------------------- the page

/// A tile of the page's imagery and where it goes.
typedef PlacedTile = ({TileId tile, MapBox box});

/// One of the report's maps, placed: in points from the map's top left.
final class MapPage {
  MapPage._({
    required this.map,
    required this.view,
    required this.frame,
    required Iterable<PlacedTile> tiles,
    required this.credit,
    required this.scaleBar,
  }) : tiles = List.unmodifiable(tiles);

  final ReportMap map;
  final MapView view;

  /// The part of the map that is drawn: all of it, or, when this phone has
  /// only the tiles under the property, as far as they reach.
  final MapBox frame;

  /// The imagery, or none for a plain ground.
  final List<PlacedTile> tiles;

  /// The imagery's credit, printed under it; null on a plain ground.
  final String? credit;

  List<MapMarker> get markers => view.markers;
  final MapScaleBar scaleBar;

  bool get hasImagery => tiles.isNotEmpty;
}

/// Places one of [map]'s maps on its page: [view], or the whole property.
///
/// It has imagery only when no part of it would be bare (D93): with every
/// tile of the page on the phone the whole map is on imagery; with every
/// tile under the property, which is what "Save imagery for offline use"
/// keeps, the map ends where they do. With any of those missing, or no
/// [imagery], it is on a plain ground. Each map is decided by itself.
MapPage layoutMapPage(ReportMap map, {MapView? view, MapImagery? imagery}) {
  final shown = view ?? map.view;
  final fit = shown.fit;
  var frame = _wholePage(shown);
  var tiles = const <PlacedTile>[];
  List<PlacedTile> placed(List<TileId> ids) => [
    for (final id in ids) (tile: id, box: tileBox(fit, id)),
  ];
  if (imagery != null) {
    final all = imagery.tilesOf(shown);
    final needed = imagery.neededOf(shown, map.bounds);
    if (all.every(imagery.onPhone.contains)) {
      tiles = placed(all);
    } else if (needed.every(imagery.onPhone.contains)) {
      tiles = placed(needed);
      // Row by row, so the first and last are the block's corners.
      final first = tiles.first.box;
      final last = tiles.last.box;
      frame = frame.intersect(
        MapBox(first.left, first.top, last.right, last.bottom),
      );
    }
  }
  return MapPage._(
    map: map,
    view: shown,
    frame: frame,
    tiles: tiles,
    credit: tiles.isEmpty ? null : imagery!.attribution,
    scaleBar: scaleBarFor(fit, mapScaleBarMaxLength),
  );
}
