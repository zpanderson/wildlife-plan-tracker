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

  test(
    'QA S03-21 AC2 D03-10: the scan catches SQL written in lower case, '
    "drift's receiverless into/update/delete (a DAO or the database class), "
    'and a database reached through an expression',
    () {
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
    },
    skip: 'D03-10: the scan misses these writes to shared tables',
  );
}
