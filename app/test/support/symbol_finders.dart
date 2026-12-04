// Finders for the map's pictures (S04-6): what `MapSymbolIcon` draws.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_symbol_icon.dart';

/// Each [MapSymbolIcon] drawing the picture with [id].
Finder findPicture(String id) => find.byWidgetPredicate(
  (w) => w is MapSymbolIcon && w.picture.id == id,
  description: 'MapSymbolIcon($id)',
);

/// Each [MapSymbolIcon] drawing [symbol]'s default picture.
Finder findDefaultPicture(MapSymbol symbol) =>
    findPicture(defaultPictureOf(symbol).id);

/// The ids of the pictures drawn under [of], in order.
List<String> pictureIdsIn(WidgetTester tester, Finder of) => [
  for (final icon in tester.widgetList<MapSymbolIcon>(
    find.descendant(of: of, matching: find.byType(MapSymbolIcon)),
  ))
    icon.picture.id,
];
