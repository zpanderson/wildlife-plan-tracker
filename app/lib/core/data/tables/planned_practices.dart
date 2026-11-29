// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/frequency.dart';
import '../../domain/practice_unit.dart';
import '../converters.dart';
import 'common.dart';
import 'plan_versions.dart';

/// A practice in a plan version (PLN-2, SCH-1).
class PlannedPractices extends Table with CommonColumns {
  TextColumn get planVersionId => text().references(PlanVersions, #id)();

  /// Stable across plan versions (PLN-8); a UUID v4 that differs from `id`.
  TextColumn get practiceKey => text()();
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

  /// The catalog entry it came from; null for a custom practice.
  TextColumn get catalogKey => text().nullable()();
  TextColumn get description => text()();
  RealColumn get targetAmount => real().nullable()();
  TextColumn get unit => textEnum<PracticeUnit>().check(
    unit.isIn(const ['acres', 'miles', 'each', 'gallons', 'hours', 'head']),
  )();

  /// The plan's "area or location" text.
  TextColumn get location => text().nullable()();

  /// Plan years the practice is limited to; empty means every plan year.
  TextColumn get years =>
      text().map(const IntListConverter()).withDefault(const Constant('[]'))();
  IntColumn get windowStartMonth =>
      integer().check(windowStartMonth.isBetweenValues(1, 12))();
  IntColumn get windowEndMonth =>
      integer().check(windowEndMonth.isBetweenValues(1, 12))();
  TextColumn get frequencyKind => textEnum<FrequencyKind>().check(
    frequencyKind.isIn(const ['once', 'times', 'weekly', 'monthly', 'ongoing']),
  )();

  /// 2–99 for a "times" frequency, else null.
  IntColumn get frequencyCount => integer().nullable()();
  IntColumn get sortOrder => integer()();

  /// A null count makes `BETWEEN` null, which a CHECK lets through, so the
  /// "times" branch also requires a count.
  @override
  List<String> get customConstraints => [
    "CHECK ((frequency_kind = 'times' AND frequency_count IS NOT NULL "
        'AND frequency_count BETWEEN 2 AND 99) '
        "OR (frequency_kind <> 'times' AND frequency_count IS NULL))",
  ];
}
