// S03-21 AC2, D03-50: the write-path scan of lib/ on the analyzer's
// resolved code, beside the text scan in write_path_scan_test.dart. It
// finds drift's write APIs by what each name resolves to, not by how the
// call is spelled, so a table in a variable or a parameter, type arguments,
// a tear-off, a comment inside the call, a cascade, SQL split over
// adjacent strings, SQL built by interpolation and a call on `dynamic` are
// all seen (QA's D03-50 and observation 50).
//
// Rules, as in the text scan:
// - a shared table is written only by RowWriter (row_writer.dart), which
//   may write any table it is given; `changes` only by the change sink;
// - local tables (local_settings) may be written anywhere;
// - raw SQL writes, batches, the executor and the migrator only in
//   database.dart (the migration steps);
// - customSelect is a read only when its SQL is one string literal (no
//   interpolation) that reads: SELECT or WITH … SELECT (D03-70); a write
//   of a local table stays allowed;
// - drift's statement classes built directly (`DeleteStatement(db, t)`,
//   `InsertStatement`, `UpdateStatement`) count as writes of their table
//   (D03-70).
// .drift files, DAOs and declared queries are refused by the text scan's
// test (write_path_scan_test.dart), since their writes are generated code.
//
// These scans guard against honest mistakes, not deliberate evasion. Calls
// through `dynamic` read as a property and then called, `Function.apply`,
// and `package:sqlite3`'s own `execute` (in a NativeDatabase `setup`
// callback, say) get past them, and are out of scope (QA's observation 73).
//
// The analyzer is a dev dependency (publisher tools.dart.dev).
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';

import 'write_path_scan_test.dart'
    show
        changeRecorderFile,
        customSelectWrites,
        databaseFile,
        getterOf,
        rowWriterFile;

/// drift's statement classes whose constructor takes the database, then
/// the table they write (D03-70).
const _statementClasses = {
  'InsertStatement',
  'UpdateStatement',
  'DeleteStatement',
};

/// drift's write methods on `DatabaseConnectionUser` whose first argument
/// is the table.
const _tableArgumentWrites = {'into', 'update', 'delete'};

/// drift's raw writes: SQL, batches and the executor.
const _rawWrites = {
  'batch',
  'customStatement',
  'customUpdate',
  'customInsert',
  'customWriteReturning',
  'runInsert',
  'runUpdate',
  'runDelete',
  'runCustom',
  'runBatched',
};

/// drift's queries whose SQL could write (`... RETURNING`).
const _customSelects = {'customSelect', 'customSelectQuery'};

/// Every name above, and drift's table extensions' writes: what a call on
/// `dynamic` is checked against.
const _anyWrite = {
  ..._tableArgumentWrites,
  ..._rawWrites,
  ..._customSelects,
  'insertOne',
  'insertAll',
  'insertOnConflictUpdate',
  'insertReturning',
  'insertReturningOrNull',
  'replaceOne',
  'deleteOne',
  'deleteWhere',
  'deleteAll',
};

/// The registry's table whose generated class is [type] (`$LogEntriesTable`
/// for `log_entries`), or null for anything else, such as `TableInfo`.
TableSpec? _tableOf(DartType? type) {
  final name = type?.element?.name;
  if (name == null) return null;
  for (final spec in tableRegistry.tables) {
    final getter = getterOf(spec.name);
    final pascal = getter[0].toUpperCase() + getter.substring(1);
    if (name == '\$${pascal}Table') return spec;
  }
  return null;
}

/// Finds the writes in one resolved file, [path] relative to app/.
class _WriteFinder extends RecursiveAstVisitor<void> {
  _WriteFinder(this.path, this.lines);

  final String path;
  final LineInfo lines;
  final found = <({int offset, String what})>[];

  void _flag(AstNode node, String what) => found.add((
    offset: node.offset,
    what:
        '$path:${lines.getLocation(node.offset).lineNumber}: $what: '
        '${node.parent ?? node}',
  ));

  /// A write to the table of [type] at [node].
  void _table(AstNode node, DartType? type, String what) {
    final spec = _tableOf(type);
    final allowed = switch (spec) {
      null => path == rowWriterFile,
      TableSpec(isShared: false) => true,
      TableSpec(appendOnly: true) => path == changeRecorderFile,
      _ => path == rowWriterFile,
    };
    if (!allowed) _flag(node, '$what on ${spec?.name ?? type}');
  }

  void _raw(AstNode node, String what) {
    if (path != databaseFile) _flag(node, what);
  }

  /// The receiver of the member [node] names, for a call, a property or a
  /// tear-off.
  static Expression? _receiver(SimpleIdentifier node) => switch (node.parent) {
    MethodInvocation(:final methodName, :final realTarget)
        when methodName == node =>
      realTarget,
    PropertyAccess(:final propertyName, :final realTarget)
        when propertyName == node =>
      realTarget,
    PrefixedIdentifier(:final identifier, :final prefix)
        when identifier == node =>
      prefix,
    _ => null,
  };

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    super.visitSimpleIdentifier(node);
    final element = node.element;
    if (element is! ExecutableElement) return;
    final library = element.library.uri.toString();
    if (!library.startsWith('package:drift/')) return;
    final owner = element.enclosingElement?.name ?? '';
    final name = element.name ?? '';
    final parent = node.parent;
    final call = parent is MethodInvocation && parent.methodName == node
        ? parent
        : null;
    final arguments = [
      ...?call?.argumentList.arguments.map((a) => a.argumentExpression),
    ];

    if (owner == 'TableStatements') {
      // db.logEntries.deleteAll(), t.insertOne(row), table.deleteWhere(...)
      _table(node, _receiver(node)?.staticType, name);
    } else if (owner.endsWith('TableManager') &&
        const {
          'create',
          'createReturning',
          'createReturningOrNull',
          'bulkCreate',
          'update',
          'replace',
          'bulkReplace',
          'delete',
        }.contains(name)) {
      _table(node, null, 'manager $name');
    } else if (owner == 'Migrator' || owner == 'Batch') {
      _raw(node, '$owner.$name');
    } else if (_tableArgumentWrites.contains(name)) {
      // db.into(t), update<T, R>(t), a tear-off (table unknown).
      _table(node, arguments.isEmpty ? null : arguments.first.staticType, name);
    } else if (_rawWrites.contains(name)) {
      _raw(node, name);
    } else if (_customSelects.contains(name)) {
      final sql = arguments.isEmpty ? null : arguments.first;
      final text = sql is StringLiteral ? sql.stringValue : null;
      if (text == null) {
        // Built at run time, interpolated, or a tear-off: it could write
        // any table, which only RowWriter may (and the migration steps).
        if (path != rowWriterFile) {
          _raw(node, '$name with SQL that isn\'t one literal');
        }
      } else if (customSelectWrites(path, text).isNotEmpty) {
        _flag(node, '$name that writes');
      }
    }
  }

  /// `DeleteStatement(db, db.logEntries)`, `InsertStatement<T, D>(…)`, or a
  /// tear-off (`DeleteStatement.new`, table unknown) (D03-70).
  @override
  void visitConstructorName(ConstructorName node) {
    super.visitConstructorName(node);
    final element = node.element;
    if (element == null ||
        !element.library.uri.toString().startsWith('package:drift/')) {
      return;
    }
    final owner = element.enclosingElement.name ?? '';
    if (!_statementClasses.contains(owner)) return;
    final parent = node.parent;
    final arguments = parent is InstanceCreationExpression
        ? parent.argumentList.arguments.map((a) => a.argumentExpression)
        : const <Expression>[];
    _table(
      node,
      arguments.length < 2 ? null : arguments.elementAt(1).staticType,
      owner,
    );
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    // (db as dynamic).delete(...): nothing to resolve, so judged by name.
    final target = node.realTarget;
    if (node.methodName.element == null &&
        target != null &&
        target.staticType is DynamicType &&
        _anyWrite.contains(node.methodName.name) &&
        path != rowWriterFile &&
        path != databaseFile) {
      _flag(node, 'dynamic ${node.methodName.name}');
    }
  }
}

/// A file in lib/ that writes `log_entries` (a shared table) in every way
/// QA tried in round 4 (D03-50 and observation 50), one function each, and
/// three that don't. It is given to the analyzer as an overlay; nothing is
/// written to lib/.
const _probe = r'''
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database.dart';
import '../providers.dart';

Future<void> wIntoInsert(AppDatabase db, LogEntriesCompanion row) =>
    db.into(db.logEntries).insert(row);
Future<void> wTypeArguments(AppDatabase db) => db
    .update<$LogEntriesTable, LogEntry>(db.logEntries)
    .write(const LogEntriesCompanion());
Future<void> wTearOff(AppDatabase db) {
  final remove = db.delete;
  return remove(db.logEntries).go();
}
Future<void> wComment(AppDatabase db) => db.delete(// the entries
    db.logEntries).go();
Future<void> wCascade(AppDatabase db, LogEntriesCompanion row) async {
  db..into(db.logEntries).insert(row);
}
Future<void> wVariable(AppDatabase db) {
  final t = db.logEntries;
  return t.deleteAll();
}
Future<int> wParameter(TableInfo<Table, Object?> table) => table.deleteAll();
Future<void> wInsertAll(AppDatabase db, List<LogEntriesCompanion> rows) =>
    db.logEntries.insertAll(rows);
Future<void> wReplaceOne(AppDatabase db, LogEntry row) =>
    db.logEntries.replaceOne(row);
Future<void> wAdjacentStrings(AppDatabase db) => db
    .customSelect('UPDATE ' 'log_entries SET notes = NULL RETURNING id')
    .get();
Future<void> wInterpolated(AppDatabase db) => db
    .customSelect(
      'DELETE FROM ${db.logEntries.actualTableName} RETURNING id',
    )
    .get();
Future<void> wSchemaPrefix(AppDatabase db) => db
    .customSelect('UPDATE main.log_entries SET notes = NULL RETURNING id')
    .get();
Future<void> wQuotedSchema(AppDatabase db) => db
    .customSelect('DELETE FROM "main"."log_entries" RETURNING id')
    .get();
Future<void> wSqlVariable(AppDatabase db, String sql) =>
    db.customSelect(sql).get();
Future<void> wStatement(AppDatabase db) =>
    db.customStatement('DELETE FROM log_entries');
Future<void> wBatch(AppDatabase db) =>
    db.batch((b) => b.deleteAll(db.logEntries));
Future<void> wExecutor(AppDatabase db) =>
    db.executor.runDelete('DELETE FROM log_entries', []);
Future<void> wProvider(Ref ref) => ref
    .read(databaseProvider)
    .delete(ref.read(databaseProvider).logEntries)
    .go();
Future<void> wDynamic(AppDatabase db) =>
    (db as dynamic).delete(db.logEntries).go() as Future<void>;
Future<void> wNewDelete(AppDatabase db) =>
    DeleteStatement(db, db.logEntries).go();
Future<void> wNewInsert(AppDatabase db, LogEntriesCompanion row) =>
    InsertStatement(db, db.logEntries).insert(row);
Future<void> wNewUpdate(AppDatabase db) =>
    UpdateStatement(db, db.logEntries).write(const LogEntriesCompanion());
Future<void> wNewTearOff(AppDatabase db) {
  final make = DeleteStatement<$LogEntriesTable, LogEntry>.new;
  return make(db, db.logEntries).go();
}
Future<void> wUpdateOrReplace(AppDatabase db) => db
    .customSelect("UPDATE OR REPLACE log_entries SET notes = 'x' RETURNING id")
    .get();
Future<void> wBlockComment(AppDatabase db) => db
    .customSelect('DELETE /* every entry */ FROM log_entries RETURNING id')
    .get();
Future<void> wLineComment(AppDatabase db) => db
    .customSelect("""
UPDATE -- the entries
  log_entries SET notes = NULL RETURNING id""")
    .get();
Future<void> wSingleQuoted(AppDatabase db) =>
    db.customSelect("DELETE FROM 'log_entries' RETURNING id").get();
Future<void> wWithDelete(AppDatabase db) => db
    .customSelect('WITH x AS (SELECT 1) DELETE FROM log_entries RETURNING id')
    .get();

Future<void> okLocal(AppDatabase db, LocalSettingsCompanion row) =>
    db.into(db.localSettings).insert(row);
Future<void> okRead(AppDatabase db) => db.select(db.logEntries).get();
Future<void> okRawRead(AppDatabase db) => db.customSelect('SELECT 1').get();
Future<void> okNewLocal(AppDatabase db) =>
    DeleteStatement(db, db.localSettings).go();
Future<void> okWithSelect(AppDatabase db) => db
    .customSelect('WITH x AS (SELECT id FROM log_entries) SELECT * FROM x')
    .get();
Future<void> okLocalSql(AppDatabase db) => db
    .customSelect(
      'UPDATE OR REPLACE local_settings SET value = ? RETURNING id',
    )
    .get();
''';

const _probePath = 'lib/core/data/repositories/zz_write_scan_probe.dart';

void main() {
  /// Every write found in lib/ and in the probe, by file.
  late Map<String, List<({int offset, String what})>> found;
  late CompilationUnit probeUnit;

  setUpAll(() async {
    final lib = p.normalize(p.absolute('lib'));
    final probe = p.normalize(p.absolute(_probePath));
    final provider = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE)
      ..setOverlay(probe, content: _probe, modificationStamp: 0);
    // flutter test runs on flutter_tester, not dart, so the Dart SDK is
    // found from FLUTTER_ROOT, which the flutter tool sets.
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ??
        p.dirname(p.dirname(p.dirname(Platform.resolvedExecutable)));
    final collection = AnalysisContextCollection(
      includedPaths: [lib],
      resourceProvider: provider,
      sdkPath: p.join(flutterRoot, 'bin', 'cache', 'dart-sdk'),
    );
    found = {};
    for (final context in collection.contexts) {
      final files = {...context.contextRoot.analyzedFiles(), probe};
      for (final file in files) {
        if (!file.endsWith('.dart') ||
            file.endsWith('.g.dart') ||
            file.endsWith('.steps.dart')) {
          continue;
        }
        final result = await context.currentSession.getResolvedUnit(file);
        if (result is! ResolvedUnitResult) continue;
        final path = p.posix.joinAll(
          p.split(p.relative(file, from: p.dirname(lib))),
        );
        if (path == _probePath) {
          probeUnit = result.unit;
          final errors = [
            for (final d in result.diagnostics)
              if (d.severity.name == 'ERROR') d.message,
          ];
          expect(errors, isEmpty, reason: 'the probe compiles');
        }
        final finder = _WriteFinder(path, result.lineInfo);
        result.unit.accept(finder);
        found[path] = finder.found;
      }
    }
  });

  test('S03-21 AC2 D03-50: on the resolved code, nothing in lib/ writes a '
      'shared table except through RowWriter', () {
    final files = found.keys.where((f) => f != _probePath).toList();
    expect(files.length, greaterThan(50));
    expect(files, contains(rowWriterFile));
    expect([for (final f in files) ...found[f]!.map((w) => w.what)], isEmpty);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('S03-21 AC2 D03-50: the resolved scan catches every way QA found to '
      'write a shared table (a table in a variable or a parameter, type '
      'arguments, a tear-off, a comment in the call, a cascade, adjacent or '
      'interpolated SQL, a schema prefix, a call on dynamic), and passes '
      'local writes and reads', () {
    final writes = found[_probePath]!;
    final functions = probeUnit.declarations
        .whereType<FunctionDeclaration>()
        .toList();
    // QA's 22 (round 4), and D03-70's 9 writes and 3 that don't.
    expect(functions.length, 34);
    for (final function in functions) {
      final name = function.name.lexeme;
      final inside = writes.where(
        (w) => w.offset >= function.offset && w.offset < function.end,
      );
      expect(inside, name.startsWith('w') ? isNotEmpty : isEmpty, reason: name);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test("S03-21 AC2 D03-70: the resolved scan catches drift's statement "
      'classes built directly (and a tear-off of one), and customSelect SQL '
      'that isn\'t a read (UPDATE OR …, comments, a single-quoted name, '
      'WITH … DELETE), naming each; a local table and WITH … SELECT pass', () {
    final writes = found[_probePath]!;
    List<String> inFunction(String name) {
      final function = probeUnit.declarations
          .whereType<FunctionDeclaration>()
          .singleWhere((f) => f.name.lexeme == name);
      return [
        for (final w in writes)
          if (w.offset >= function.offset && w.offset < function.end) w.what,
      ];
    }

    for (final (name, what) in [
      ('wNewDelete', 'DeleteStatement on log_entries'),
      ('wNewInsert', 'InsertStatement on log_entries'),
      ('wNewUpdate', 'UpdateStatement on log_entries'),
      ('wNewTearOff', 'DeleteStatement on null'),
      ('wUpdateOrReplace', 'customSelect that writes'),
      ('wBlockComment', 'customSelect that writes'),
      ('wLineComment', 'customSelect that writes'),
      ('wSingleQuoted', 'customSelect that writes'),
      ('wWithDelete', 'customSelect that writes'),
    ]) {
      expect(inFunction(name), contains(contains(what)), reason: name);
    }
    for (final name in ['okNewLocal', 'okWithSelect', 'okLocalSql']) {
      expect(inFunction(name), isEmpty, reason: name);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
