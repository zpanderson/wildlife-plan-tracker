import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/feature_icons.dart';

void main() {
  // S04-6 replaced S03-8's `featureIcon(type)` with a symbol per type and
  // per activity, and a picture per symbol (D26). An "Other" type now shows
  // its activity's picture (MAP-13), so the types no longer have an icon
  // each; each of the 18 specific types (14, S04-8's Trap and Erosion
  // structure, and S13-2's Bat house and Raptor pole) still has its own.
  test('S03-8 AC5, S04-6 AC1, S04-8 AC3: each of the 18 specific types has '
      'its own '
      'symbol, and by default its own picture', () {
    const others = {
      MapFeatureType.otherPoint,
      MapFeatureType.otherLine,
      MapFeatureType.otherArea,
    };
    final specific = [
      for (final type in MapFeatureType.values)
        if (!others.contains(type)) type,
    ];
    expect(specific, hasLength(18));
    final symbols = {for (final type in specific) featureSymbol(type, null)};
    expect(symbols, hasLength(18));
    final pictures = {
      for (final symbol in symbols) SymbolChoices.none.pictureFor(symbol).id,
    };
    expect(pictures, hasLength(18));
  });

  test("S04-6 AC3: every glyph picture's name, and propertyMarkerPicture's "
      '(home), is a key of materialGlyphs', () {
    final glyphs = [
      for (final picture in symbolPictures.values)
        if (picture is GlyphPicture) picture.glyph,
    ];
    expect(glyphs, hasLength(22));
    for (final glyph in glyphs) {
      expect(materialGlyphs, contains(glyph), reason: glyph);
    }
    expect(propertyMarkerPicture.glyph, 'home');
    expect(materialGlyphs, contains(propertyMarkerPicture.glyph));
    // No glyph that no picture names: the map holds exactly what is drawn.
    expect(materialGlyphs.keys.toSet(), {...glyphs, 'home'});
  });
}
