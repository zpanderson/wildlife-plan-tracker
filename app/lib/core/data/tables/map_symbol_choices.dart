import 'package:drift/drift.dart';

import 'common.dart';
import 'properties.dart';

/// A property's choice of picture for one map symbol (O31, D27; map and
/// address design 4.6): one row per property and symbol, shared by
/// everyone on the property. Its id is the UUID v5 of the property id and
/// the symbol (`mapSymbolChoiceId`, D1), so two phones that change the same
/// symbol make the same row; there is no UNIQUE constraint (D8).
///
/// `property_id` and `symbol` are set once; `picture` is the one field that
/// changes, and null means the app's default ("Reset to default" writes
/// null and never deletes the row). Neither text has a CHECK listing its
/// values (D17): a newer build's symbols and pictures are kept and read
/// with a fallback. The names are permanent (D6).
@TableIndex(name: 'map_symbol_choices_property', columns: {#propertyId})
class MapSymbolChoices extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The symbol's name (`MapSymbol.name`).
  TextColumn get symbol => text()();

  /// The chosen picture's id (`<set>:<name>`), or null for the default.
  TextColumn get picture => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(symbol)) > 0)',
    'CHECK (picture IS NULL OR length(trim(picture)) > 0)',
  ];
}
