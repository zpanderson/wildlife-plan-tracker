/// The map's picture library and the one rule from a symbol to a picture
/// (S04-6; D26, design 4.6). Pure Dart: the pictures are constants
/// generated from `docs/design/map-symbol-library.json` into
/// `symbol_library_data.dart`.
library;

import 'map_symbol.dart';
import 'symbol_library_data.dart';

export 'symbol_library_data.dart' show symbolPictures, symbolSuggestions;

/// The set of Flutter's own Material glyphs. It has no authors in the
/// library and gets no credit line: Flutter's licenses cover it.
const materialGlyphSet = 'Material icons (in Flutter)';

/// A picture a symbol can show (O31). Its [id] (`<set>:<name>`) is
/// permanent (D6): it is stored in `map_symbol_choices.picture` and is
/// never given to another picture.
sealed class SymbolPicture {
  const SymbolPicture({
    required this.id,
    required this.label,
    required this.set,
  });

  /// `material:propane_tank`, `game-icons:boar`, `mdi:silo`.
  final String id;

  /// What it shows, for screen readers and the picker ("Boar").
  final String label;

  /// The set it comes from, as the library names it ("game-icons.net").
  final String set;

  @override
  String toString() => 'SymbolPicture($id)';
}

/// A Material glyph of Flutter's `Icons`, by [glyph] name
/// (`propane_tank`). `materialGlyphs` in `core/map/feature_icons.dart`
/// maps each name to its `IconData`.
final class GlyphPicture extends SymbolPicture {
  const GlyphPicture({
    required super.id,
    required super.label,
    required super.set,
    required this.glyph,
  });

  final String glyph;
}

/// A picture drawn from SVG path text (design 4.4): each string of
/// [paths] is parsed on its own into one path, filled nonzero, in a square
/// box [viewBox] units across (512 for game-icons.net, 24 for Material
/// Design Icons). Credited to [author] under [license].
final class PathPicture extends SymbolPicture {
  const PathPicture({
    required super.id,
    required super.label,
    required super.set,
    required this.viewBox,
    required this.paths,
    required this.author,
    required this.license,
  });

  final int viewBox;
  final List<String> paths;
  final String author;
  final String license;
}

/// How much of the icon's box a game-icons.net picture fills (S04-6 AC8;
/// design 4.4): its pictures fill most of their 512 box, so they are drawn
/// smaller to sit like Material's glyphs. QA judges it on a phone (AC12).
const gameIconsScale = 0.85;

/// The same for Material Design Icons, whose pictures fill their 24 box
/// about as Material's own glyphs do.
const materialDesignIconsScale = 1.0;

/// The scale of a path picture of [set], 1 for a set with none.
double symbolSetScale(String set) => switch (set) {
  'game-icons.net' => gameIconsScale,
  'Material Design Icons' => materialDesignIconsScale,
  _ => 1.0,
};

/// A symbol's pictures in the library: its default (O28) and the pictures
/// suggested for it, the default first.
final class SymbolSuggestions {
  const SymbolSuggestions({
    required this.defaultPicture,
    required this.suggested,
  });

  /// The default picture's id.
  final String defaultPicture;

  /// The suggested pictures' ids, [defaultPicture] first.
  final List<String> suggested;
}

/// The property marker's fixed picture (Q172): Material `home`. It is not
/// in the library, since the marker is no symbol and users can't change it
/// (D26).
const propertyMarkerPicture = GlyphPicture(
  id: 'material:home',
  label: 'Home',
  set: materialGlyphSet,
  glyph: 'home',
);

/// Drawn if the library ever lacks a symbol's default, so [SymbolChoices.pictureFor]
/// never throws: the "No activity" pin.
const _lastResort = GlyphPicture(
  id: 'material:place',
  label: 'Pin',
  set: materialGlyphSet,
  glyph: 'place',
);

/// One property's icon choices (O31, D27): each symbol's stored picture id
/// by symbol name, kept as read. A name that is no [MapSymbol] of this
/// build, or an id the library doesn't have, is kept and never read (D16,
/// D17).
final class SymbolChoices {
  SymbolChoices(Map<String, String?> pictures)
    : pictures = Map.unmodifiable(pictures);

  const SymbolChoices._none() : pictures = const {};

  /// No choices: every symbol shows its default. What a property with no
  /// rows reads as, and what screens draw while its choices load (S04-9).
  static const none = SymbolChoices._none();

  /// The stored picture id by symbol name; null means the default.
  final Map<String, String?> pictures;

  /// The picture [symbol] shows on this property (D26): the chosen picture
  /// when the library has it, else the symbol's default. Never throws.
  SymbolPicture pictureFor(MapSymbol symbol) {
    final chosen = symbolPictures[pictures[symbol.name]];
    if (chosen != null) return chosen;
    return defaultPictureOf(symbol);
  }

  /// Whether [symbol] shows another picture than its default on this
  /// property (S04-9): [pictureFor] is not the default. A stored id the
  /// library doesn't have shows the default, so it isn't changed (AC8).
  bool isChanged(MapSymbol symbol) =>
      pictureFor(symbol).id != defaultPictureOf(symbol).id;

  /// How many of this build's symbols are changed ([isChanged]): Property
  /// details' "Map icons" summary (S04-9 AC6, AC8).
  int get changedCount => MapSymbol.values.where(isChanged).length;

  @override
  bool operator ==(Object other) {
    if (other is! SymbolChoices) return false;
    if (other.pictures.length != pictures.length) return false;
    for (final MapEntry(:key, :value) in pictures.entries) {
      if (!other.pictures.containsKey(key) || other.pictures[key] != value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAllUnordered([
    for (final MapEntry(:key, :value) in pictures.entries)
      Object.hash(key, value),
  ]);

  @override
  String toString() => 'SymbolChoices($pictures)';
}

/// [symbol]'s default picture (O28).
SymbolPicture defaultPictureOf(MapSymbol symbol) =>
    symbolPictures[symbolSuggestions[symbol.name]?.defaultPicture] ??
    _lastResort;
