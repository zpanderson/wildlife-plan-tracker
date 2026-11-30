// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/plan_rules.dart';
import '../converters.dart';
import 'common.dart';
import 'properties.dart';

/// One version of a property's plan (PLN-2, PLN-7, PLN-9).
class PlanVersions extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  IntColumn get versionNumber =>
      integer().check(versionNumber.isBiggerOrEqualValue(1))();
  TextColumn get status => textEnum<PlanVersionStatus>().check(
    status.isIn(const ['draft', 'active', 'superseded']),
  )();

  /// First and last day in effect (inclusive), as `YYYY-MM-DD`.
  TextColumn get effectiveFrom =>
      text().map(const DateOnlyConverter()).nullable()();
  TextColumn get effectiveTo =>
      text().map(const DateOnlyConverter()).nullable()();

  IntColumn get startYear => integer().nullable()();

  /// Null for an ongoing plan.
  IntColumn get endYear => integer().nullable()();
  TextColumn get targetSpecies => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();
  TextColumn get preparer => text().nullable()();

  /// "I prepared this plan myself" (S02-9): the property's owners are the
  /// preparer, so [preparer] stays null.
  BoolColumn get preparedByOwner =>
      boolean().withDefault(const Constant(false))();
  TextColumn get changeNote => text().nullable()();

  /// The activities chosen in the wizard, as JSON text of enum names.
  TextColumn get activities => text()
      .map(const ActivityListConverter())
      .withDefault(const Constant('[]'))();

  /// The saved version a draft made by "Edit plan" started from (S02-12);
  /// null otherwise. The plan's files are in `plan_documents`.
  TextColumn get basedOnVersionId =>
      text().nullable().references(PlanVersions, #id)();

  /// The wizard step (1–5) while a draft; null once saved.
  IntColumn get importStep =>
      integer().nullable().check(importStep.isBetweenValues(1, 5))();

  @override
  List<String> get customConstraints => [
    'CHECK (NOT prepared_by_owner OR preparer IS NULL)',
  ];
}
