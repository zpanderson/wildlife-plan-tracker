// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/high_fence.dart';
import '../../domain/report_requirement.dart';
import '../converters.dart';
import 'common.dart';

/// A tract the user manages (PLN-1).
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

  /// The property's boundary (PLN-1, MAP-6; M5): a GeoJSON `Polygon`, or a
  /// `MultiPolygon` with several parts, in D15's written form. Plain text
  /// with no converter, read tolerantly (D16). One merge field; deleting
  /// the boundary sets it to null.
  TextColumn get boundary => text().nullable()();

  /// Distance and direction from the nearest town, road numbers; a 911 or
  /// gate address can go here too (O16, PWD-885 Part II).
  TextColumn get locationDescription => text().nullable()();

  /// As on the appraisal district's records or the deed (O16).
  TextColumn get legalDescription => text().nullable()();

  /// The other counties the property is in, as a JSON list of county FIPS
  /// codes, e.g. `["48053"]` (O16, D13). Plain text with no converter and
  /// no CHECK on the list, so a value that can't be read is read as none
  /// (S03-29) rather than breaking the row.
  TextColumn get additionalCounties =>
      text().withDefault(const Constant('[]'))();

  /// `yes`, `no` or `partial` (O16), by name.
  TextColumn get highFence => textEnum<HighFence>().nullable().check(
    highFence.isIn(const ['yes', 'no', 'partial']),
  )();
  TextColumn get highFenceNote => text().nullable()();

  /// The physical address, for the user. Since O24 it may be looked up
  /// online while it is typed (S04-3); what is stored is what the user
  /// saved.
  TextColumn get addressStreet => text().nullable()();
  TextColumn get addressCity => text().nullable()();
  TextColumn get addressState => text().nullable()();
  TextColumn get addressZip => text().nullable()();

  /// The point the user placed for the overview map (O16, O17), a GeoJSON
  /// `Point` in D15's written form. Only the placed point: a point from the
  /// boundary is worked out when shown (S03-29, D18).
  TextColumn get mapPoint => text().nullable()();

  /// The point of the physical address, from a picked address suggestion
  /// (O25, D22; schema 4), a GeoJSON `Point` in D15's written form. Stored
  /// with the address, in its merge group, and changed only with it or by
  /// "Remove". Shown only when there is no boundary and no placed point
  /// (`propertyMapPoint`).
  TextColumn get addressPoint => text().nullable()();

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
    'CHECK (boundary IS NULL OR json_valid(boundary))',
    'CHECK (map_point IS NULL OR json_valid(map_point))',
    'CHECK (address_point IS NULL OR json_valid(address_point))',
  ];
}
