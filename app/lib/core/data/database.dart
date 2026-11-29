import 'package:drift/drift.dart';

import '../domain/activity.dart';
import '../domain/document_kind.dart';
import '../domain/frequency.dart';
import '../domain/plan_rules.dart';
import '../domain/practice_unit.dart';
import 'converters.dart';
import 'tables/documents.dart';
import 'tables/local_settings.dart';
import 'tables/log_entries.dart';
import 'tables/plan_versions.dart';
import 'tables/planned_practices.dart';
import 'tables/practice_completions.dart';
import 'tables/properties.dart';

part 'database.g.dart';

/// The app's local SQLite database (SYN-1): every screen reads and writes
/// here first.
@DriftDatabase(
  tables: [
    Properties,
    Documents,
    PlanVersions,
    PlannedPractices,
    LogEntries,
    PracticeCompletions,
    LocalSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor], e.g. `driftDatabase(name: ...)` in
  /// the app or `NativeDatabase.memory()` in tests.
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
