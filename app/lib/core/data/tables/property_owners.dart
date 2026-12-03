// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'common.dart';
import 'properties.dart';

/// An owner of a property, with a mailing address and a phone for TPWD's
/// forms (O16, PLN-1; S03-7 AC18). Rows of their own, so each owner merges
/// field by field (D5, D6, D14). `properties.owners` keeps the names in
/// order, derived from these rows (S03-29, D7).
///
/// No format CHECKs on the address or phone (D8): those are the form's and
/// the repository's validations (S03-29).
@TableIndex(name: 'property_owners_property', columns: {#propertyId})
class PropertyOwners extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The owner's place in the list, 1 to n. Not UNIQUE (D8); readers order
  /// by position, then `created_at`, then id.
  IntColumn get position => integer().check(position.isBiggerOrEqualValue(1))();

  TextColumn get name => text()();
  TextColumn get mailingStreet => text().nullable()();
  TextColumn get mailingCity => text().nullable()();
  TextColumn get mailingState => text().nullable()();
  TextColumn get mailingZip => text().nullable()();
  TextColumn get phone => text().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (length(trim(name)) > 0)'];
}
