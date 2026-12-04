/// The rules of the "Map icons" screen and its picker (S04-9; O31, D26,
/// Q175; design 4.6): which rows it lists and how, and the order and spoken
/// labels of the pictures it offers. Pure Dart.
library;

import '../activity.dart';
import 'feature_details.dart' show noActivityLabel;
import 'geometry.dart' show GeometryKind;
import 'map_feature.dart';
import 'map_symbol.dart';
import 'symbol_library.dart';

/// The groups of the "Map icons" list, in order (S04-9 AC6).
enum MapIconGroup {
  points('Points'),
  lines('Lines'),
  areas('Areas'),
  activities('Activities');

  const MapIconGroup(this.label);

  /// The group's heading.
  final String label;
}

/// One row of the "Map icons" list: a [symbol] with its [label], drawn on
/// the disc of [discActivity] (gray for none), as a new feature of that
/// type, or an "Other" feature of that activity, looks on the map.
final class MapIconRow {
  const MapIconRow({
    required this.symbol,
    required this.group,
    required this.label,
    required this.discActivity,
  });

  final MapSymbol symbol;
  final MapIconGroup group;

  /// "Feeder", "Predator control", "No activity".
  final String label;

  /// The disc's activity: a type's preset activity, or the activity's own;
  /// null for gray.
  final Activity? discActivity;
}

bool _isOther(MapFeatureType type) =>
    type == MapFeatureType.otherPoint ||
    type == MapFeatureType.otherLine ||
    type == MapFeatureType.otherArea;

MapIconGroup _groupOf(GeometryKind kind) => switch (kind) {
  GeometryKind.point => MapIconGroup.points,
  GeometryKind.line => MapIconGroup.lines,
  GeometryKind.area => MapIconGroup.areas,
};

/// Every [MapSymbol] of this build as a row (S04-9 AC6): the specific
/// types by group, Points, Lines, then Areas, in the types' order; then the
/// seven activities and "No activity" last.
List<MapIconRow> mapIconRows() {
  return [
    for (final group in [
      MapIconGroup.points,
      MapIconGroup.lines,
      MapIconGroup.areas,
    ])
      for (final type in MapFeatureType.values)
        if (!_isOther(type) && _groupOf(type.kind) == group)
          MapIconRow(
            symbol: featureSymbol(type, null),
            group: group,
            label: type.label,
            discActivity: type.suggestedActivity,
          ),
    for (final activity in Activity.values)
      MapIconRow(
        symbol: activitySymbol(activity),
        group: MapIconGroup.activities,
        label: activity.label,
        discActivity: activity,
      ),
    const MapIconRow(
      symbol: MapSymbol.noActivity,
      group: MapIconGroup.activities,
      label: noActivityLabel,
      discActivity: null,
    ),
  ];
}

/// [symbol]'s row of [mapIconRows].
MapIconRow mapIconRowOf(MapSymbol symbol) =>
    mapIconRows().firstWhere((row) => row.symbol == symbol);

/// The order of the sets when labels tie (Q175): Material icons,
/// game-icons.net, Material Design Icons; any other set after them.
const pictureSetOrder = [
  materialGlyphSet,
  'game-icons.net',
  'Material Design Icons',
];

int _setRank(String set) {
  final rank = pictureSetOrder.indexOf(set);
  return rank < 0 ? pictureSetOrder.length : rank;
}

/// Q175's order: by label (ignoring case), then by set
/// ([pictureSetOrder]), then by id.
int comparePictures(SymbolPicture a, SymbolPicture b) {
  final byLabel = a.label.toLowerCase().compareTo(b.label.toLowerCase());
  if (byLabel != 0) return byLabel;
  final bySet = _setRank(a.set).compareTo(_setRank(b.set));
  if (bySet != 0) return bySet;
  return a.id.compareTo(b.id);
}

/// What the picker for one symbol offers (S04-9 AC7).
final class MapIconChoices {
  const MapIconChoices({required this.suggested, required this.others});

  /// The symbol's suggestions, its default first.
  final List<SymbolPicture> suggested;

  /// The rest of [library], in [comparePictures]' order, none of
  /// [suggested].
  final List<SymbolPicture> others;
}

/// The picker's pictures for [symbol]: "Suggested", then "All icons" (the
/// rest of [library], each once). A suggested id the library lacks is left
/// out; the default is always first, even if the library's suggestions
/// don't list it.
MapIconChoices mapIconChoices(
  MapSymbol symbol, {
  Map<String, SymbolPicture> library = symbolPictures,
}) {
  final fallback = defaultPictureOf(symbol);
  final ids = <String>[
    fallback.id,
    ...?symbolSuggestions[symbol.name]?.suggested,
  ];
  final suggested = <SymbolPicture>[];
  final seen = <String>{};
  for (final id in ids) {
    if (!seen.add(id)) continue;
    final picture = library[id] ?? (id == fallback.id ? fallback : null);
    if (picture != null) suggested.add(picture);
  }
  final others = [
    for (final picture in library.values)
      if (!seen.contains(picture.id)) picture,
  ]..sort(comparePictures);
  return MapIconChoices(suggested: suggested, others: others);
}

/// What a screen reader says for [picture] (Q175): its label; when other
/// pictures of [library] share the label, its place among them after it,
/// in [comparePictures]' order ("Road, 1 of 3").
String spokenPictureLabel(
  SymbolPicture picture, {
  Map<String, SymbolPicture> library = symbolPictures,
}) {
  final key = picture.label.toLowerCase();
  final same = [
    for (final other in library.values)
      if (other.label.toLowerCase() == key) other,
  ];
  if (!same.any((other) => other.id == picture.id)) same.add(picture);
  if (same.length < 2) return picture.label;
  same.sort(comparePictures);
  final place = same.indexWhere((other) => other.id == picture.id) + 1;
  return '${picture.label}, $place of ${same.length}';
}
