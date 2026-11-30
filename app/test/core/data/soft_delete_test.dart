import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  /// Soft-deletes row [id] of [table] the way any client (or sync) would.
  Future<void> softDelete(String table, String id) => data.db.customStatement(
    "UPDATE $table SET deleted_at = '2026-03-15T00:00:00.000Z' WHERE id = ?",
    [id],
  );

  Future<int> rowsWithId(String table, String id) =>
      data.rawCount(table, "id = '$id' AND deleted_at IS NOT NULL");

  test(
    'S01-6 AC4: a deleted property is not listed but stays in the table',
    () async {
      final kept = await data.property('Kept Ranch');
      final gone = await data.property('Gone Ranch');
      await softDelete('properties', gone.id);

      expect((await data.properties.watchAll().first).map((p) => p.id), [
        kept.id,
      ]);
      expect((await data.properties.getAll()).map((p) => p.id), [kept.id]);
      expect(await data.properties.getById(gone.id), isNull);
      expect(await data.properties.watchById(gone.id).first, isNull);
      expect(await rowsWithId('properties', gone.id), 1);
      await expectLater(
        data.properties.update(gone.id, const PropertyFields(name: 'X')),
        throwsStateError,
      );
    },
  );

  test('S01-6 AC4: a deleted document is not returned but stays', () async {
    final property = await data.property();
    Future<Document> add(String name) => data.documents.add(
      propertyId: property.id,
      kind: DocumentKind.planSource,
      fileName: name,
      localPath: 'documents/${property.id}/$name',
      mimeType: 'application/pdf',
      sizeBytes: 2400000,
    );
    final kept = await add('kept.pdf');
    final gone = await add('gone.pdf');
    await data.documents.softDelete(gone.id);

    expect(await data.documents.getById(gone.id), isNull);
    expect((await data.documents.getById(kept.id))!.sizeBytes, 2400000);
    expect(
      (await data.documents.watchForProperty(property.id).first).map(
        (d) => d.id,
      ),
      [kept.id],
    );
    expect(await rowsWithId('documents', gone.id), 1);
  });

  test('S01-6 AC4: a deleted plan version is not returned but stays', () async {
    final property = await data.property();
    final draft = await data.plans.getOrCreateDraft(property.id);
    await softDelete('plan_versions', draft.id);

    expect(await data.plans.watchDraft(property.id).first, isNull);
    expect(await data.plans.getVersion(draft.id), isNull);
    final fresh = await data.plans.getOrCreateDraft(property.id);
    expect(fresh.id, isNot(draft.id));
    expect(fresh.versionNumber, 1, reason: 'deleted versions are not counted');
    expect(await rowsWithId('plan_versions', draft.id), 1);

    final other = await data.property('Other');
    final active = await data.activePlan(other.id);
    expect(await data.plans.getVersions(other.id), hasLength(1));
    await softDelete('plan_versions', active.id);
    expect(await data.plans.getVersions(other.id), isEmpty);
    expect(await data.plans.watchVersions(other.id).first, isEmpty);
    expect(await rowsWithId('plan_versions', active.id), 1);
  });

  test('S01-6 AC4: a deleted practice is not listed but stays', () async {
    final property = await data.property();
    final draft = await data.plans.getOrCreateDraft(property.id);
    PracticeFields fields(String description) => PracticeFields(
      activity: Activity.census,
      description: description,
      unit: PracticeUnit.each,
    );
    final kept = await data.plans.addPractice(draft.id, fields('kept'));
    final gone = await data.plans.addPractice(draft.id, fields('gone'));
    await softDelete('planned_practices', gone.id);

    expect((await data.plans.getPractices(draft.id)).map((p) => p.id), [
      kept.id,
    ]);
    expect((await data.plans.watchPractices(draft.id).first).map((p) => p.id), [
      kept.id,
    ]);
    await expectLater(
      data.plans.updatePractice(gone.id, fields('again')),
      throwsStateError,
    );
    expect(await rowsWithId('planned_practices', gone.id), 1);
  });

  test('S01-6 AC4: a deleted entry is not listed but stays', () async {
    final property = await data.property();
    // S03-21 AC4: dated before the clock's today (2026-03-14), and unplanned
    // work says what was done.
    Future<LogEntry> add() => data.entries.add(
      EntryFields(
        propertyId: property.id,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 3, 1),
        description: 'Spotlight count',
      ),
    );
    final kept = await add();
    final gone = await add();
    await softDelete('log_entries', gone.id);

    expect(
      (await data.entries.getForYear(property.id, 2026)).map((e) => e.id),
      [kept.id],
    );
    expect(
      (await data.entries.watchForYear(property.id, 2026).first).map(
        (e) => e.id,
      ),
      [kept.id],
    );
    expect(await rowsWithId('log_entries', gone.id), 1);
  });

  test('S01-6 AC4: a deleted completion is not listed but stays', () async {
    final property = await data.property();
    final kept = await data.completions.markDone(property.id, 'kept', 2026);
    final gone = await data.completions.markDone(property.id, 'gone', 2026);
    await softDelete('practice_completions', gone.id);

    expect(
      (await data.completions.watchCompletions(property.id, 2026).first).map(
        (c) => c.id,
      ),
      [kept.id],
    );
    expect(await rowsWithId('practice_completions', gone.id), 1);
  });

  test('S01-6 AC4: a deleted setting is not returned but stays', () async {
    final settings = LocalSettingsRepository(data.db, clock: data.stamps.clock);
    await settings.setValue(SettingKeys.lastPropertyId, 'p1');
    final row = await data.db
        .customSelect(
          'SELECT id FROM local_settings WHERE key = ?',
          variables: [Variable.withString(SettingKeys.lastPropertyId)],
        )
        .getSingle();
    final id = row.read<String>('id');
    await softDelete('local_settings', id);

    expect(await settings.getValue(SettingKeys.lastPropertyId), isNull);
    expect(await settings.watchValue(SettingKeys.lastPropertyId).first, isNull);
    expect(await rowsWithId('local_settings', id), 1);
  });

  test('updateDraft ignores a deleted draft', () async {
    final property = await data.property();
    final draft = await data.plans.getOrCreateDraft(property.id);
    await softDelete('plan_versions', draft.id);
    await expectLater(
      data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(startYear: Value(2026)),
      ),
      throwsStateError,
    );
  });
}
