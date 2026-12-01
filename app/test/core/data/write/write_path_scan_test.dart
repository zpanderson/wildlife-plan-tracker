// S03-21 AC2: a scan of lib/ fails on any insert, update or write to a
// shared table that doesn't go through RowWriter. customSelect's SQL must
// read (SELECT or WITH … SELECT); lib/ may hold no .drift file, no DAO
// outside database.dart and no declared queries (D03-70).
//
// This scan and the analyzer scan (write_path_analyzer_test.dart) guard
// against honest mistakes, not deliberate evasion: calls through `dynamic`
// read as a property and then called, `Function.apply`, and
// `package:sqlite3`'s own `execute` (in a NativeDatabase `setup` callback,
// say) get past them, and are out of scope (QA's observation 73).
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
    // with "", [] or `` (D03-10), or '' (D03-70), and have its schema in
    // front (`main.log_entries`, D03-50). UPDATE takes a conflict clause
    // too (`UPDATE OR REPLACE`, D03-70).
    for (final m in RegExp(
      r'\b(?:insert\s+(?:or\s+\w+\s+)?into|update(?:\s+or\s+\w+)?|'
      r'delete\s+from|replace\s+into)\s+'
      r'''(?:["'\[`]?\w+["'\]`]?\s*\.\s*)?["'\[`]?(\w+)["'\]`]?''',
      caseSensitive: false,
    ).allMatches(source)) {
      final table = m[1]!.toLowerCase();
      if (tableNamed(table) != null) check(table, m[0]!);
    }
    // A table named by interpolation (`${db.logEntries.actualTableName}`,
    // D03-50) could be any table: only RowWriter may.
    for (final m in RegExp(
      r'\b(?:insert\s+(?:or\s+\w+\s+)?into|update(?:\s+or\s+\w+)?|'
      r'delete\s+from|replace\s+into)\s+'
      r'''["'\[`]?(?:\w+["'\]`]?\s*\.\s*["'\[`]?)?\$''',
      caseSensitive: false,
    ).allMatches(source)) {
      check(r'$', m[0]!);
    }
    // customSelect's SQL is judged by what it is allowed to be, a read,
    // rather than by a list of the ways it could write (D03-70).
    for (final sql in customSelectLiterals(source)) {
      offenders.addAll(customSelectWrites(path, sql));
    }
  }
  return offenders;
}

/// The SQL of each `customSelect` or `customSelectQuery` call in [source]
/// whose first argument is one string literal, or adjacent ones (D03-70).
/// SQL built any other way is the analyzer scan's to judge.
List<String> customSelectLiterals(String source) => [
  for (final m in RegExp(
    r'\bcustomSelect(?:Query)?\s*(?:<[^>()]*>)?\s*\(',
  ).allMatches(source))
    ?_dartStrings(source, m.end),
];

/// The text of the adjacent Dart string literals that start at or after
/// [start] in [source] (spaces and comments aside), or null if none does.
/// Escapes are read roughly (`\n` is a new line, `\x` is `x`); that is
/// enough to judge SQL.
String? _dartStrings(String source, int start) {
  final text = StringBuffer();
  var found = false;
  var i = start;
  while (true) {
    i = _skipDartSpace(source, i);
    var j = i;
    final raw = j < source.length && source[j] == 'r';
    if (raw) j++;
    if (j >= source.length || (source[j] != "'" && source[j] != '"')) break;
    final quote = source[j];
    final close = source.startsWith(quote * 3, j) ? quote * 3 : quote;
    j += close.length;
    while (j < source.length && !source.startsWith(close, j)) {
      if (!raw && source[j] == r'\' && j + 1 < source.length) {
        text.write(switch (source[j + 1]) {
          'n' => '\n',
          't' => '\t',
          final c => c,
        });
        j += 2;
      } else {
        text.write(source[j++]);
      }
    }
    if (j >= source.length) return null;
    i = j + close.length;
    found = true;
  }
  return found ? text.toString() : null;
}

int _skipDartSpace(String source, int i) {
  while (i < source.length) {
    if (source[i].trim().isEmpty) {
      i++;
    } else if (source.startsWith('//', i)) {
      final end = source.indexOf('\n', i);
      i = end < 0 ? source.length : end + 1;
    } else if (source.startsWith('/*', i)) {
      final end = source.indexOf('*/', i + 2);
      i = end < 0 ? source.length : end + 2;
    } else {
      break;
    }
  }
  return i;
}

/// SQL split into words (lower case), names (quoted with "", [], `` or
/// ''; a string value counts as a name, which SQLite also allows in some
/// places) and single characters, with comments left out.
List<({String text, bool quoted})> _sqlTokens(String sql) {
  final tokens = <({String text, bool quoted})>[];
  var i = 0;
  while (i < sql.length) {
    final c = sql[i];
    if (c.trim().isEmpty) {
      i++;
    } else if (sql.startsWith('--', i)) {
      final end = sql.indexOf('\n', i);
      i = end < 0 ? sql.length : end + 1;
    } else if (sql.startsWith('/*', i)) {
      final end = sql.indexOf('*/', i + 2);
      i = end < 0 ? sql.length : end + 2;
    } else if (const {'"', "'", '`', '['}.contains(c)) {
      final close = c == '[' ? ']' : c;
      final name = StringBuffer();
      var j = i + 1;
      while (j < sql.length) {
        if (sql[j] == close) {
          // A doubled quote stands for itself.
          if (close != ']' && sql.startsWith(close * 2, j)) {
            name.write(close);
            j += 2;
            continue;
          }
          break;
        }
        name.write(sql[j++]);
      }
      tokens.add((text: name.toString(), quoted: true));
      i = j + 1;
    } else if (RegExp(r'[\w$]').hasMatch(c)) {
      final word = RegExp(r'[\w${}.]*').matchAsPrefix(sql, i)![0]!;
      // A schema prefix (`main.log_entries`) splits at the dot below.
      final parts = word.split('.');
      for (var k = 0; k < parts.length; k++) {
        if (k > 0) tokens.add((text: '.', quoted: false));
        if (parts[k].isNotEmpty) {
          tokens.add((text: parts[k].toLowerCase(), quoted: false));
        }
      }
      i += word.length;
    } else {
      tokens.add((text: c, quoted: false));
      i++;
    }
  }
  return tokens;
}

/// Whether [sql] only reads: one `SELECT`, or `WITH … SELECT`, with no
/// INSERT, UPDATE, DELETE, REPLACE (other than the `replace(…)` function)
/// or RETURNING anywhere outside a name or a string, and nothing after a
/// `;` (D03-70).
bool sqlOnlyReads(String sql) {
  final tokens = _sqlTokens(sql);
  final words = [
    for (final t in tokens)
      if (!t.quoted) t.text,
  ];
  if (words.isEmpty || !const {'select', 'with'}.contains(words.first)) {
    return false;
  }
  for (var k = 0; k < words.length; k++) {
    final word = words[k];
    if (const {'insert', 'update', 'delete', 'returning'}.contains(word)) {
      return false;
    }
    if (word == 'replace' && (k + 1 == words.length || words[k + 1] != '(')) {
      return false;
    }
    if (word == ';' && k + 1 < words.length) return false;
  }
  return true;
}

/// The SQL [sql] of a `customSelect` in [path], judged as the write path
/// allows (D03-70): a read is fine anywhere; a single INSERT, REPLACE,
/// UPDATE or DELETE is fine where its table may be written (a local table
/// anywhere, any table in RowWriter); anything else that isn't a read
/// could write any table, which only RowWriter may. The migration steps in
/// database.dart are exempt, as for every raw SQL write.
List<String> customSelectWrites(String path, String sql) {
  if (path == databaseFile || sqlOnlyReads(sql)) return const [];
  final tokens = _sqlTokens(sql);
  var k = 0;
  bool take(Set<String> words) {
    if (k < tokens.length &&
        !tokens[k].quoted &&
        words.contains(tokens[k].text)) {
      k++;
      return true;
    }
    return false;
  }

  String? table;
  if (take(const {'insert', 'replace', 'update', 'delete'})) {
    if (take(const {'or'})) k++;
    take(const {'into', 'from'});
    if (k < tokens.length) {
      table = tokens[k].text;
      // A schema in front: the name is after the dot.
      if (k + 2 < tokens.length && tokens[k + 1].text == '.') {
        table = tokens[k + 2].text;
        k += 2;
      }
      k++;
    }
    // A second statement after this one: its table is unknown.
    final rest = tokens.skip(k).map((t) => t.text).toList();
    final semicolon = rest.indexOf(';');
    if (semicolon >= 0 && semicolon + 1 < rest.length) table = null;
  }
  final spec = table == null ? null : tableNamed(table.toLowerCase());
  final allowed = switch (spec) {
    null => path == rowWriterFile,
    TableSpec(isShared: false) => true,
    TableSpec(appendOnly: true) => path == changeRecorderFile,
    _ => path == rowWriterFile,
  };
  return allowed ? const [] : ['$path: customSelect that writes: $sql'];
}

/// drift's other ways to declare queries, whose generated code (in a
/// `.g.dart` part, which the scans don't read) could write any table
/// (D03-70): a DAO (`@DriftAccessor`, `DatabaseAccessor`) outside
/// database.dart, and `queries:` or `include:` (a `.drift` file) in a
/// `@DriftDatabase` or `@DriftAccessor` anywhere. Each is a finding in
/// [source], the text of [path].
List<String> declaredQueries(String path, String source) {
  final found = <String>[];
  if (path != databaseFile) {
    for (final m in RegExp(
      r'@DriftAccessor\b|\bDatabaseAccessor\b|@DriftDatabase\b',
    ).allMatches(source)) {
      found.add('$path: ${m[0]} outside $databaseFile');
    }
  }
  for (final m in RegExp(
    r'@Drift(?:Database|Accessor)\s*\(',
  ).allMatches(source)) {
    // The annotation's arguments, to its closing parenthesis.
    var depth = 1;
    var i = m.end;
    while (i < source.length && depth > 0) {
      if (source[i] == '(') depth++;
      if (source[i] == ')') depth--;
      i++;
    }
    final arguments = source.substring(m.end, i);
    for (final key in RegExp(
      r'\b(queries|include)\s*:',
    ).allMatches(arguments)) {
      found.add('$path: ${key[1]}: in ${m[0]}');
    }
  }
  return found;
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

  test('S03-21 AC2 D03-70: lib/ has no .drift file, no DAO outside '
      'database.dart, and no declared queries, whose generated code the '
      'scans don\'t read', () {
    final found = <String>[];
    var scanned = 0;
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File) continue;
      if (file.path.endsWith('.drift')) found.add('${file.path}: .drift file');
      if (!file.path.endsWith('.dart') ||
          file.path.endsWith('.g.dart') ||
          file.path.endsWith('.steps.dart')) {
        continue;
      }
      scanned++;
      found.addAll(declaredQueries(file.path, file.readAsStringSync()));
    }
    expect(scanned, greaterThan(50));
    expect(found, isEmpty);
  });

  test('S03-21 AC2 D03-70: the check finds a DAO or @DriftAccessor outside '
      'database.dart, and queries: or include: in drift\'s annotations '
      'anywhere; database.dart\'s own @DriftDatabase(tables: …) passes', () {
    const repo = 'lib/core/data/repositories/some_repository.dart';
    for (final source in [
      "@DriftAccessor(include: {'wipe.drift'})\n"
          'class WipeDao extends DatabaseAccessor<AppDatabase> '
          'with _\$WipeDaoMixin {\n  WipeDao(super.db);\n}',
      '@DriftAccessor(tables: [LogEntries])\nclass EntriesDao {}',
      'class EntriesDao extends DatabaseAccessor<AppDatabase> {\n'
          '  EntriesDao(super.attachedDatabase);\n}',
      '@DriftDatabase(tables: [LogEntries])\nclass OtherDatabase {}',
    ]) {
      expect(declaredQueries(repo, source), isNotEmpty, reason: source);
    }
    for (final source in [
      "@DriftDatabase(\n  tables: [LogEntries],\n  queries: {'wipe': "
          "'DELETE FROM log_entries'},\n)\nclass AppDatabase {}",
      "@DriftDatabase(tables: [Properties], include: {'extra.drift'})\n"
          'class AppDatabase {}',
    ]) {
      expect(declaredQueries(databaseFile, source), isNotEmpty, reason: source);
    }
    expect(
      declaredQueries(
        databaseFile,
        '@DriftDatabase(\n  tables: [\n    Properties,\n    LogEntries,\n'
        '  ],\n)\nclass AppDatabase extends _\$AppDatabase {}',
      ),
      isEmpty,
    );
  });

  test("S03-21 AC2 D03-70: customSelect's SQL passes only when it reads "
      '(SELECT or WITH … SELECT), whatever its spelling; a write of a local '
      'table stays allowed', () {
    const repo = 'lib/core/data/repositories/some_repository.dart';
    for (final source in [
      "await db.customSelect('REPLACE INTO log_entries (id) VALUES (?) "
          "RETURNING id').get();",
      "await db.customSelect('WITH x AS (SELECT 1) DELETE FROM log_entries "
          "RETURNING id').get();",
      "await db.customSelect('SELECT 1; DELETE FROM log_entries').get();",
      "await db.customSelect('update local_settings set value = 1; "
          "delete from log_entries').get();",
      "await db.customSelect('UPDATE OR ROLLBACK [main].[log_entries] SET "
          "notes = NULL RETURNING id').get();",
      "await db.customSelect(\n  'DELETE '\n  /* split */ 'FROM -- x\\n"
          "log_entries RETURNING id',\n).get();",
      "await db.customSelectQuery('INSERT /* c */ INTO \"reminders\" (id) "
          "VALUES (?) RETURNING id').get();",
      "await db.customSelect(r'UPDATE OR FAIL changes SET field = 1 "
          "RETURNING id').get();",
      "await db.customSelect('VALUES (1)').get();",
    ]) {
      expect(bypassingWrites(repo, source), isNotEmpty, reason: source);
    }
    for (final source in [
      "await db.customSelect('SELECT updated_at, deleted_at FROM "
          "log_entries').get();",
      "await db.customSelect(\"SELECT replace(notes, 'a', 'b') FROM "
          "log_entries WHERE notes = 'delete from log' \").get();",
      "await db.customSelect('WITH x AS (SELECT id FROM log_entries) "
          "SELECT * FROM x -- no delete here').get();",
      "await db.customSelect('select \"update\" from properties').get();",
      "await db.customSelect('UPDATE OR REPLACE local_settings SET value = "
          "? RETURNING id').get();",
    ]) {
      expect(bypassingWrites(repo, source), isEmpty, reason: source);
    }
    // RowWriter may write any table; the migration steps may write SQL.
    expect(
      customSelectWrites(
        rowWriterFile,
        'UPDATE OR REPLACE log_entries SET notes = NULL RETURNING id',
      ),
      isEmpty,
    );
    expect(customSelectWrites(databaseFile, 'PRAGMA user_version'), isEmpty);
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
