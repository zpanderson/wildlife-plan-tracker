// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'common.dart';
import 'properties.dart';

/// An appraisal account number of a property, in one county's district
/// (O17, Q108; S03-7 AC21). Rows of their own, so each account merges on
/// its own, its number and county as one group. `properties.account_numbers`
/// keeps the numbers in order, derived from these rows (S03-29, D7).
///
/// The number's format, length and repeats, and whether the county is one
/// of the property's, are the form's and the repository's rules or advice,
/// not CHECKs (D8, O18).
@TableIndex(name: 'appraisal_accounts_property', columns: {#propertyId})
class AppraisalAccounts extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The account's place in the property's list, 1 to n. Not UNIQUE (D8);
  /// readers order by position, then `created_at`, then id.
  IntColumn get position => integer().check(position.isBiggerOrEqualValue(1))();

  TextColumn get accountNumber => text()();

  /// The county's FIPS code, e.g. "48299"; null when the property's County
  /// has none (Sprint 1's free text, or not set).
  TextColumn get countyFips => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(account_number)) > 0)',
    "CHECK (county_fips IS NULL OR county_fips GLOB '48[0-9][0-9][0-9]')",
  ];
}
