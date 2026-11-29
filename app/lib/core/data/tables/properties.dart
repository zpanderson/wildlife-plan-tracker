// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/report_requirement.dart';
import '../converters.dart';
import 'common.dart';

/// A tract the user manages (PLN-1). No boundary yet.
class Properties extends Table with CommonColumns {
  TextColumn get name => text()();

  /// "Llano County" when picked from the directory (S02-6), or Sprint 1's
  /// free text.
  TextColumn get county => text().nullable()();

  /// The county's FIPS code ("48299") when picked from the directory.
  TextColumn get countyFips => text().nullable()();

  /// The appraisal district's name, from the directory (or Sprint 1's text).
  TextColumn get appraisalDistrict => text().nullable()();
  TextColumn get appraisalDistrictWebsite => text().nullable()();
  TextColumn get appraisalDistrictPhone => text().nullable()();

  /// The district's mailing address (Q22).
  TextColumn get appraisalDistrictAddress => text().nullable()();
  RealColumn get totalAcres => real().nullable()();
  RealColumn get wildlifeAcres => real().nullable()();

  /// The ecoregion's name, or Sprint 1's free text (S02-6).
  TextColumn get ecoregion => text().nullable()();

  /// The S02-2 ecoregion key, when one was chosen from the list.
  TextColumn get ecoregionKey => text().nullable()();

  /// Appraisal account numbers, as JSON text.
  TextColumn get accountNumbers => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();

  /// Owner names, as JSON text.
  TextColumn get owners => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();

  /// Whether the district requires an annual report (CAD-2), by name.
  TextColumn get reportRequired => textEnum<ReportRequirement>()
      .withDefault(const Constant('unknown'))
      .check(
        reportRequired.isIn(const ['unknown', 'required', 'notRequired']),
      )();

  /// The report's due date, a month and day that repeats every year (Q20).
  IntColumn get reportDueMonth => integer().nullable()();
  IntColumn get reportDueDay => integer().nullable()();

  @override
  List<String> get customConstraints => [
    "CHECK (county_fips GLOB '48[0-9][0-9][0-9]')",
    // Both or neither, and a day that exists in some year (Feb 29 allowed).
    'CHECK ((report_due_month IS NULL) = (report_due_day IS NULL))',
    'CHECK (report_due_month IS NULL OR ('
        'report_due_month BETWEEN 1 AND 12 AND report_due_day >= 1 AND '
        'report_due_day <= CASE report_due_month WHEN 2 THEN 29 '
        'WHEN 4 THEN 30 WHEN 6 THEN 30 WHEN 9 THEN 30 WHEN 11 THEN 30 '
        'ELSE 31 END))',
  ];
}
