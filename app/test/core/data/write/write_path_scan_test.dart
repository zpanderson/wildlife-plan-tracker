// S03-21 AC2: a scan of lib/ fails on any insert, update or write to a
// shared table that doesn't go through RowWriter.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';

/// The one file that writes shared tables directly.
const rowWriterFile = 'lib/core/data/write/row_writer.dart';

/// The default change sink, the only writer of the append-only `changes`.
const changeRecorderFile = 'lib/core/data/repositories/change_recorder.dart';

/// Migration steps use versioned schema objects and raw SQL (D9).
const databaseFile = 'lib/core/data/database.dart';

/// The names the database goes by in lib/.
final databaseReceiver = RegExp(r'^(?:_?db|_?database|attachedDatabase)$');

/// `logEntries` for `log_entries`: the database getter of a table.
String getterOf(String table) =>
    table.replaceAllMapped(RegExp('_([a-z])'), (m) => m[1]!.toUpperCase());

/// What a table name or a database getter names, or null.
TableSpec? tableNamed(String name) {
  for (final spec in tableRegistry.tables) {
    if (spec.name == name || getterOf(spec.name) == name) return spec;
  }
  return null;
}

/// A table argument: a name, a chain of names (`db.logEntries`) or a chain
/// with calls in it (`ref.read(databaseProvider).logEntries`).
const _target = r'((?:[\w$]+(?:\([^()]*\))?\s*\.\s*)*[\w$]+)';

/// The last name in a [_target] chain.
String _lastName(String chain) => chain.split('.').last.trim();

/// The writes in [source] (the text of [path]) that bypass RowWriter, as
/// `path: match`.
List<String> bypassingWrites(String path, String source) {
  final offenders = <String>[];
  void check(String target, String match) {
    final spec = tableNamed(target);
    final allowed = switch (spec) {
      // A variable or another expression: only RowWriter writes a table it
      // is given.
      null => path == rowWriterFile,
      TableSpec(isShared: false) => true,
      TableSpec(appendOnly: true) => path == changeRecorderFile,
      _ => path == rowWriterFile,
    };
    if (!allowed) offenders.add('$path: ${match.trim()}');
  }

  // db.into(db.logEntries), db.update(db.logEntries), db.delete(...), spread
  // over lines as the formatter leaves them. A table passed in a variable
  // counts when the receiver is the database; other receivers' methods of
  // the same name (a file store's delete(path)) are not database writes. A
  // receiver that ends in `)` (`ref.read(databaseProvider).into(...)`) is
  // taken to be the database (D03-10).
  for (final m in RegExp(
    r'([\w$]+|\))\s*\.\s*(?:into|update|delete)\(\s*' + _target + r'\s*,?\s*\)',
  ).allMatches(source)) {
    final table = _lastName(m[2]!);
    if (tableNamed(table) != null ||
        m[1] == ')' ||
        databaseReceiver.hasMatch(m[1]!)) {
      check(table, m[0]!);
    }
  }
  // drift's own style inside a DatabaseAccessor or the database class:
  // into(logEntries), update(properties), with no receiver (D03-10).
  for (final m in RegExp(
    r'(?<![\w$])(?<!\.\s*)(?:into|update|delete)\(\s*' +
        _target +
        r'\s*,?\s*\)',
  ).allMatches(source)) {
    final table = _lastName(m[1]!);
    if (tableNamed(table) != null) check(table, m[0]!);
  }
  // drift's table extensions: db.logEntries.insertOne(...), .deleteWhere(...).
  for (final m in RegExp(
    r'\.([a-z]\w*)\s*\.\s*(?:insert\w*|update|delete\w*|replace\w*)\s*\(',
  ).allMatches(source)) {
    if (tableNamed(m[1]!) != null) check(m[1]!, m[0]!);
  }
  // The same writes on a table held in a variable or passed in
  // (`t.deleteAll()`, D03-50). These names are drift's alone; insertAll is
  // also a List method, so it is left to the analyzer scan.
  for (final m in RegExp(
    r'([\w$]+|\))\s*\.\s*(?:insertOne|insertReturning|insertReturningOrNull|'
    r'insertOnConflictUpdate|deleteAll|deleteWhere|deleteOne|replaceOne)'
    r'\s*\(',
  ).allMatches(source)) {
    if (tableNamed(m[1]!) == null) check(m[1]!, m[0]!);
  }
  // Batches and raw SQL write statements, outside the migration steps.
  if (path != databaseFile) {
    for (final m in RegExp(
      r'\b(?:batch|customStatement|customUpdate|customInsert)\s*\(',
    ).allMatches(source)) {
      offenders.add('$path: ${m[0]}');
    }
    // SQL keywords and names are case-insensitive, and a name may be quoted
    // with "", [] or `` (D03-10), and have its schema in front
    // (`main.log_entries`, D03-50).
    for (final m in RegExp(
      r'\b(?:insert\s+(?:or\s+\w+\s+)?into|update|delete\s+from|'
      r'replace\s+into)\s+(?:["\[`]?\w+["\]`]?\s*\.\s*)?["\[`]?(\w+)["\]`]?',
      caseSensitive: false,
    ).allMatches(source)) {
      final table = m[1]!.toLowerCase();
      if (tableNamed(table) != null) check(table, m[0]!);
    }
    // A table named by interpolation (`${db.logEntries.actualTableName}`,
    // D03-50) could be any table: only RowWriter may.
    for (final m in RegExp(
      r'\b(?:insert\s+(?:or\s+\w+\s+)?into|update|delete\s+from|'
      r'replace\s+into)\s+["\[`]?(?:\w+["\]`]?\s*\.\s*["\[`]?)?\$',
      caseSensitive: false,
    ).allMatches(source)) {
      check(r'$', m[0]!);
    }
  }
  return offenders;
}

void main() {
  test('S03-21 AC2: nothing in lib/ writes a shared table except through '
      'RowWriter', () {
    final offenders = <String>[];
    var scanned = 0;
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      if (file.path.endsWith('.g.dart') || file.path.endsWith('.steps.dart')) {
        continue;
      }
      scanned++;
      offenders.addAll(bypassingWrites(file.path, file.readAsStringSync()));
    }
    expect(scanned, greaterThan(50));
    expect(offenders, isEmpty);
  });

  test('S03-21 AC2: the scan catches the ways a repository could bypass it', () {
    const repo = 'lib/core/data/repositories/some_repository.dart';
    for (final source in [
      'await db.into(db.logEntries).insert(row);',
      'await (db.update(\n  db.properties,\n)..where((p) => p.id.equals(id)))'
          '.write(values);',
      'await (db.delete(db.reminders)..where(...)).go();',
      'await db.planVersions.insertOne(row);',
      'await db.plannedPractices.deleteWhere((p) => p.id.equals(id));',
      'final t = db.documents; await db.into(t).insert(row);',
      "await db.customStatement('UPDATE log_entries SET notes = NULL');",
      'await db.batch((b) => b.insert(db.properties, row));',
      "await db.customSelect('SELECT 1').get(); // DELETE FROM plan_documents",
      'await db.into(db.changes).insert(row);',
      // D03-10: lower-case and quoted SQL, receiverless drift calls and a
      // database reached through an expression.
      "await db.customSelect('update log_entries set notes = null').get();",
      "await db.customSelect('UPDATE [log_entries] SET notes = NULL').get();",
      "await db.customSelect('delete from `reminders`').get();",
      "await db.customSelect('Insert Or Replace Into Properties (id) "
          "VALUES (?)').get();",
      'await into(logEntries).insert(row);',
      'await (delete(reminders)..where(...)).go();',
      'await ref.read(databaseProvider).update(table).write(v);',
      'await ref\n    .read(databaseProvider)\n    .into(\n'
          '      ref.read(databaseProvider).documents,\n    )\n'
          '    .insert(row);',
    ]) {
      expect(bypassingWrites(repo, source), isNotEmpty, reason: source);
    }
    // Reads, local tables and the repositories' own methods are fine.
    for (final source in [
      'await (db.select(db.logEntries)..where(...)).get();',
      'await _db.into(_db.localSettings).insert(row);',
      'await (_db.update(_db.localSettings)..where(...)).write(row);',
      'await entries.update(id, fields);',
      'await writer.update(db.logEntries, id, values, s);',
      'await repository.update(initial.id, fields);',
      'await store.delete(localPath);',
      // D03-10: receiverless calls of a repository's own methods, and local
      // tables, stay allowed.
      'await update(id, fields);',
      'await delete(entryId);',
      'await into(localSettings).insert(row);',
      "await db.customSelect('update local_settings set value = ?').get();",
    ]) {
      expect(bypassingWrites(repo, source), isEmpty, reason: source);
    }
    expect(
      bypassingWrites(
        changeRecorderFile,
        'await db.into(db.changes).insert(row);',
      ),
      isEmpty,
    );
    expect(
      bypassingWrites(
        rowWriterFile,
        'await db.into(table).insertReturning(r);',
      ),
      isEmpty,
    );
  });

  test("S03-21 AC2 D03-50: the scan catches drift's table writes on a "
      'table held in a variable or a parameter, and SQL that names its '
      'table by interpolation or with a schema in front', () {
    const repo = 'lib/core/data/repositories/some_repository.dart';
    for (final source in [
      'final t = db.properties;\nawait t.insertOne(row);',
      'Future<void> wipe(TableInfo table) => table.deleteWhere((_) => x);',
      'await ref.read(tableProvider).insertOnConflictUpdate(row);',
      'await table\n    .replaceOne(row);',
      "await db.customSelect('UPDATE [main].[reminders] SET x = 1').get();",
      "await db.customSelect('delete from main.plan_documents').get();",
      "await db.customSelect('INSERT OR REPLACE INTO `main`.`changes` "
          "(id) VALUES (?)').get();",
      r"await db.customSelect('UPDATE $name SET notes = NULL').get();",
      r"await db.customSelect('DELETE FROM main.${table.actualTableName}')"
          '.get();',
    ]) {
      expect(bypassingWrites(repo, source), isNotEmpty, reason: source);
    }
    // Local tables, by name or with a schema, stay allowed.
    for (final source in [
      'await db.localSettings.insertOne(row);',
      "await db.customSelect('update main.local_settings set value = ?')"
          '.get();',
    ]) {
      expect(bypassingWrites(repo, source), isEmpty, reason: source);
    }
    // RowWriter writes any table it is given.
    expect(
      bypassingWrites(rowWriterFile, 'await table.insertReturning(row);'),
      isEmpty,
    );
  });
}
