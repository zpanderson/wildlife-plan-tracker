// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/practice_unit.dart';
import '../converters.dart';
import 'common.dart';
import 'plan_versions.dart';
import 'properties.dart';

/// One piece of work logged for a property (LOG-2).
@TableIndex(
  name: 'log_entries_property_start',
  columns: {#propertyId, #startDate},
)
class LogEntries extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The planned practice's stable key; null for unplanned work.
  TextColumn get practiceKey => text().nullable()();
  TextColumn get activity => textEnum<Activity>().check(
    activity.isIn(const [
      'habitatControl',
      'erosionControl',
      'predatorControl',
      'supplementalWater',
      'supplementalFood',
      'supplementalShelter',
      'census',
    ]),
  )();

  /// The plan version in effect on the start date (PLN-9), if any.
  TextColumn get planVersionId =>
      text().nullable().references(PlanVersions, #id)();

  /// First and last day of the work, as `YYYY-MM-DD`; equal for one day.
  TextColumn get startDate => text().map(const DateOnlyConverter())();
  TextColumn get endDate => text().map(const DateOnlyConverter())();
  RealColumn get amount => real().nullable()();

  /// Copied from the practice when saved, or chosen for unplanned work (Q11).
  TextColumn get unit => textEnum<PracticeUnit>().nullable().check(
    unit.isIn(const ['acres', 'miles', 'each', 'gallons', 'hours', 'head']),
  )();

  /// "What was done", for unplanned work only (Q11).
  TextColumn get description => text().nullable()();
  RealColumn get hours => real().nullable()();
  IntColumn get costCents => integer().nullable()();
  TextColumn get performedBy => text().nullable()();
  TextColumn get notes => text().nullable()();

  /// A range ends on or after its start and stays within one year (Q4).
  @override
  List<String> get customConstraints => [
    'CHECK (end_date >= start_date)',
    'CHECK (substr(end_date, 1, 4) = substr(start_date, 1, 4))',
  ];
}
