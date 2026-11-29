// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/reminder_rule.dart';
import '../converters.dart';
import 'common.dart';
import 'properties.dart';

/// A chore reminder (SCH-6), for one user (SCH-8, Q33). Used from Sprint 3.
class Reminders extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The user who gets it.
  TextColumn get ownerId => text()();

  /// The planned practice it is for, and/or a title of its own.
  TextColumn get practiceKey => text().nullable()();
  TextColumn get title => text().nullable()();

  TextColumn get ruleKind => textEnum<ReminderRuleKind>().check(
    ruleKind.isIn(const ['weekly', 'monthly']),
  )();

  /// ISO weekdays (1 = Monday … 7 = Sunday) as JSON text; weekly only.
  TextColumn get weekdays =>
      text().map(const IntListConverter()).withDefault(const Constant('[]'))();

  /// 1–31; monthly only.
  IntColumn get dayOfMonth =>
      integer().nullable().check(dayOfMonth.isBetweenValues(1, 31))();

  /// Minutes after midnight, 0–1439.
  IntColumn get timeOfDay =>
      integer().check(timeOfDay.isBetweenValues(0, lastMinuteOfDay))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => [
    'CHECK (practice_key IS NOT NULL OR title IS NOT NULL)',
    "CHECK (rule_kind <> 'weekly' OR weekdays <> '[]')",
    "CHECK ((rule_kind = 'monthly') = (day_of_month IS NOT NULL))",
  ];
}
