import 'package:drift/drift.dart';

import 'common.dart';
import 'properties.dart';

/// A property's species list (CEN-7; S07-1, D59, D27's shape; census
/// design 6.2): a catalog species listed or unlisted on this property, or
/// the property's own species.
///
/// The id is `propertySpeciesId(propertyId, speciesKey)` (D1), so two
/// phones that list one species make one row; there is no UNIQUE
/// constraint (D8). `species_key` is a catalog key, or `custom.` and a UUID
/// v4 for the property's own. A row is never deleted by the app: "remove"
/// writes `listed = 0`, so a count never points at a species with no name.
/// The names are permanent (D6).
@DataClassName('PropertySpeciesRow')
@TableIndex(name: 'property_species_property', columns: {#propertyId})
class PropertySpecies extends Table with CommonColumns {
  @override
  String get tableName => 'property_species';

  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get speciesKey => text()();

  /// A custom species' name; null for a catalog species, whose name is the
  /// file's and never stored.
  TextColumn get name => text().nullable()();

  /// A custom species' kind, a group key of the species file; null for a
  /// catalog species.
  TextColumn get speciesGroup => text().nullable()();

  /// 1 shown in pickers, 0 not; null means the file's default.
  IntColumn get listed => integer().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(species_key, char(9, 10, 13, 32))) > 0)',
    'CHECK (listed IS NULL OR (typeof(listed) = \'integer\' '
        'AND listed IN (0, 1)))',
  ];
}
