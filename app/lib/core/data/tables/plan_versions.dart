// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/plan_rules.dart';
import '../converters.dart';
import 'common.dart';
import 'documents.dart';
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
  TextColumn get changeNote => text().nullable()();

  /// The activities chosen in the wizard, as JSON text of enum names.
  TextColumn get activities => text()
      .map(const ActivityListConverter())
      .withDefault(const Constant('[]'))();
  TextColumn get sourceDocumentId =>
      text().nullable().references(Documents, #id)();

  /// The wizard step (1–5) while a draft; null once saved.
  IntColumn get importStep =>
      integer().nullable().check(importStep.isBetweenValues(1, 5))();
}
