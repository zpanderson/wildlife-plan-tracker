import 'package:drift/drift.dart';

import '../domain/activity.dart';
import '../domain/document_kind.dart';
import '../domain/frequency.dart';
import '../domain/plan_rules.dart';
import '../domain/practice_unit.dart';
import '../domain/reminder_rule.dart';
import '../domain/report_requirement.dart';
import 'converters.dart';
import 'database.steps.dart';
import 'repositories/stamped_repository.dart' show newId;
import 'tables/changes.dart';
import 'tables/documents.dart';
import 'tables/local_settings.dart';
import 'tables/log_entries.dart';
import 'tables/plan_documents.dart';
import 'tables/plan_versions.dart';
import 'tables/planned_practices.dart';
import 'tables/practice_completions.dart';
import 'tables/properties.dart';
import 'tables/reminders.dart';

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
    PlanDocuments,
    Changes,
    Reminders,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor], e.g. `driftDatabase(name: ...)` in
  /// the app or `NativeDatabase.memory()` in tests.
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Foreign keys are still off here (they are turned on in beforeOpen),
    // so tables can be rebuilt; beforeOpen checks them afterwards.
    onUpgrade: stepByStep(from1To2: _from1To2),
    beforeOpen: (details) async {
      if (details.hadUpgrade) {
        final problems = await customSelect('PRAGMA foreign_key_check').get();
        if (problems.isNotEmpty) {
          throw StateError(
            'Migration to version ${details.versionNow} broke '
            '${problems.length} foreign keys: '
            '${problems.map((row) => row.data).join(', ')}',
          );
        }
      }
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Version 2 (S02-5): the `changes`, `reminders` and `plan_documents`
  /// tables, the new property and plan version columns, and each version's
  /// `source_document_id` moved to a `plan_documents` row at position 1.
  Future<void> _from1To2(Migrator m, Schema2 schema) async {
    await m.createTable(schema.planDocuments);
    await m.createIndex(schema.planDocumentsVersionPosition);
    await m.createTable(schema.changes);
    await m.createIndex(schema.changesTableRow);
    await m.createTable(schema.reminders);

    // The link copies the version's stamps and deletion, as raw text.
    final linked = await customSelect(
      'SELECT id, source_document_id, created_at, created_by, updated_at, '
      'updated_by, deleted_at FROM plan_versions '
      'WHERE source_document_id IS NOT NULL ORDER BY created_at, id',
    ).get();
    for (final row in linked) {
      await customStatement(
        'INSERT INTO plan_documents (id, created_at, created_by, updated_at, '
        'updated_by, deleted_at, plan_version_id, document_id, position) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1)',
        [
          newId(),
          row.data['created_at'],
          row.data['created_by'],
          row.data['updated_at'],
          row.data['updated_by'],
          row.data['deleted_at'],
          row.data['id'],
          row.data['source_document_id'],
        ],
      );
    }

    // Rebuilt, so the new table-level CHECKs apply (ADD COLUMN can't add a
    // CHECK over two columns); `source_document_id` is dropped.
    final properties = schema.properties;
    await m.alterTable(
      TableMigration(
        properties,
        newColumns: [
          properties.countyFips,
          properties.appraisalDistrictWebsite,
          properties.appraisalDistrictPhone,
          properties.appraisalDistrictAddress,
          properties.ecoregionKey,
          properties.reportRequired,
          properties.reportDueMonth,
          properties.reportDueDay,
        ],
      ),
    );
    final versions = schema.planVersions;
    await m.alterTable(
      TableMigration(
        versions,
        newColumns: [versions.preparedByOwner, versions.basedOnVersionId],
      ),
    );
  }
}
