// QA, Sprint 3 round 2a: S03-21 AC2's scan of lib/, tried with more ways a
// repository could write a shared table without RowWriter. The ones it
// catches pass; the ones it misses are D03-10's failing test, skipped with
// the ID.
import 'package:flutter_test/flutter_test.dart';

import 'write_path_scan_test.dart' show bypassingWrites;

const _repo = 'lib/core/data/repositories/some_repository.dart';

void main() {
  test('QA S03-21 AC2: the scan catches direct drift writes, table '
      'extensions, raw SQL in upper case and batches', () {
    for (final source in [
      'await db\n    .into(db.logEntries)\n    .insertReturning(row);',
      'await db.update(db.properties).replace(row);',
      'await db.planVersions.insertReturning(row);',
      'await db.documents.insertOnConflictUpdate(row);',
      'await db.reminders.update().write(v);',
      "await db.customUpdate('UPDATE log_entries SET notes = NULL');",
      "await db.customInsert('INSERT INTO properties (id) VALUES (?)');",
      "await db.customSelect('UPDATE log_entries SET notes = NULL "
          "RETURNING id').get();",
      "await db.executor.runUpdate('UPDATE properties SET name = ?', "
          "['x']);",
      "await db.executor.runCustom('DELETE FROM plan_documents');",
      "await db.customSelect('UPDATE \"log_entries\" SET notes = NULL "
          "RETURNING id').get();",
      'await appDb.into(appDb.logEntries).insert(row);',
      'await db.transaction(() => db.into(db.reminders).insert(row));',
    ]) {
      expect(bypassingWrites(_repo, source), isNotEmpty, reason: source);
    }
  });

  test('QA S03-21 AC2 D03-10: the scan catches SQL written in lower case, '
      "drift's receiverless into/update/delete (a DAO or the database class), "
      'and a database reached through an expression', () {
    for (final source in [
      // SQL is case-insensitive; this writes and isn't stamped.
      "await db.customSelect('update log_entries set notes = null "
          "returning id').get();",
      "await db.executor.runUpdate('update properties set name = ?', "
          "['x']);",
      "await db.executor.runDelete('delete from reminders', []);",
      // Inside a DatabaseAccessor or AppDatabase, drift's own style.
      'await into(logEntries).insert(row);',
      'await (update(properties)..where((p) => p.id.equals(id)))'
          '.write(v);',
      // A database read from a provider.
      'await ref.read(databaseProvider).into('
          'ref.read(databaseProvider).logEntries).insert(row);',
    ]) {
      expect(bypassingWrites(_repo, source), isNotEmpty, reason: source);
    }
  });

  // QA, Sprint 3 round 4: D03-10 re-checked with fresh forms. In a scratch
  // copy of app/, each form below was written into a repository under
  // lib/, compiled, and run against a database: each one wrote log_entries
  // with no stamp and no change row. The scan of lib/ caught the first
  // group and missed the second (D03-50).
  test('QA S03-21 AC2 D03-10 re-check: customStatement, a batch, '
      'db.delete(...) and a call spread over lines are caught', () {
    for (final source in [
      "await db.customStatement('update log_entries set notes = null');",
      'await db.batch((b) => b.deleteWhere(db.logEntries, (t) => '
          'const Constant(true)));',
      'await db.delete(db.logEntries).go();',
      'await db\n    .delete(\n      db.logEntries,\n    )\n    .go();',
      "await db.customWriteReturning('update log_entries set notes = null "
          "returning id');",
    ]) {
      expect(bypassingWrites(_repo, source), isNotEmpty, reason: source);
    }
  });

  test('QA S03-21 AC2 D03-50: the scan catches a table reached through a '
      'variable or a parameter, and SQL that names the table through '
      'interpolation or a schema prefix', () {
    for (final source in [
      // drift's table extensions on a table held in a variable or passed
      // in, as a generic helper would write them.
      'final t = db.logEntries;\nreturn t.deleteAll();',
      'Future<int> clear(TableInfo<Table, Object?> table) => '
          'table.deleteAll();',
      // The table's name interpolated, as a helper over several tables
      // would build it.
      "await db.customSelect('DELETE FROM "
          r'${db.logEntries.actualTableName}'
          " RETURNING id').get();",
      // SQL with the schema name in front.
      "await db.customSelect('UPDATE main.log_entries SET notes = NULL "
          "RETURNING id').get();",
      "await db.customSelect('DELETE FROM \"main\".\"log_entries\" "
          "RETURNING id').get();",
    ]) {
      expect(bypassingWrites(_repo, source), isNotEmpty, reason: source);
    }
  });

  // Round 6a (D03-70). The analyzer-based scan judges customSelect's SQL
  // literal with this same function, so each form below gets past both
  // scans. QA's scratch copy ran each one from lib/ against a database: it
  // wrote log_entries with no stamp and no change row.
  test('QA S03-21 AC2 D03-70: SQL with a conflict clause after UPDATE, a '
      'comment between the keywords and the table, or the table name in '
      'single quotes is caught', () {
    for (final source in [
      'await db.customSelect("UPDATE OR REPLACE log_entries SET notes = '
          "'x' RETURNING id\").get();",
      "await db.customSelect('UPDATE OR IGNORE log_entries SET notes = NULL "
          "RETURNING id').get();",
      "await db.customSelect('DELETE /* every entry */ FROM log_entries "
          "RETURNING id').get();",
      "await db.customSelect('''\nUPDATE -- the entries\n  log_entries "
          "SET notes = NULL RETURNING id''').get();",
      "await db.customSelect(\"DELETE FROM 'log_entries' RETURNING id\")"
          '.get();',
    ]) {
      expect(bypassingWrites(_repo, source), isNotEmpty, reason: source);
    }
  }, skip: 'D03-70: SQL forms that get past both write-path scans');
}
