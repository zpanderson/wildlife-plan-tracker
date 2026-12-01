// QA, Sprint 3 round 9b: S03-29 AC6 and AC24 (D7). `properties.owners`
// and `properties.account_numbers` are derived: written only by
// deriveOwners and deriveAccountNumbers through RowWriter.setDerived.
//
// The developer's scan (derivedColumnWrites) reads lib/ as text and finds
// `owners: Value(` and SQL "SET … owners =". This scan reads the analyzer's
// resolved code instead, so it also finds what the text scan can't: a
// `Value` held in a variable, `PropertiesCompanion.insert` and `copyWith`,
// a `RawValuesInsertable` map, `Property.toCompanion`, a `Property` (the
// data class, which is itself an Insertable) handed to a write, and SQL
// split over adjacent strings. S03-21's scans already keep every write of
// `properties` inside RowWriter; this one checks which columns reach it.
//
// A probe file, given to the analyzer as an overlay (nothing is written to
// lib/), holds one function per way to write the columns and some that
// don't, to show the scan sees each.
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The derived columns, by Dart field and by SQL name.
const _fields = {'owners', 'accountNumbers'};
final _sqlColumn = RegExp(r'\b(owners|account_numbers)\b');
final _sqlWrite = RegExp(
  r'\b(update|insert|replace|upsert)\b',
  caseSensitive: false,
);

/// Where a write is allowed: the one function deriving each column.
const _allowed = {
  'lib/core/data/repositories/property_owner_repository.dart#deriveOwners':
      'owners',
  'lib/core/data/repositories/appraisal_account_repository.dart'
          '#deriveAccountNumbers':
      'accountNumbers',
};

/// The registry names the columns in a map; that is metadata, not a write.
const _registryFile = 'lib/core/data/write/table_registry.dart';

class _Finder extends RecursiveAstVisitor<void> {
  _Finder(this.path);

  final String path;
  final found = <({int offset, String where, String what})>[];

  String _function(AstNode node) {
    for (AstNode? n = node; n != null; n = n.parent) {
      if (n is MethodDeclaration) return n.name.lexeme;
      if (n is FunctionDeclaration) return n.name.lexeme;
    }
    return '';
  }

  void _flag(AstNode node, String what) => found.add((
    offset: node.offset,
    where: '$path#${_function(node)}',
    what: what,
  ));

  static String? _typeName(Expression? e) => e?.staticType?.element?.name;

  @override
  void visitNamedArgument(NamedArgument node) {
    super.visitNamedArgument(node);
    final name = node.name.lexeme;
    if (!_fields.contains(name)) return;
    final owner =
        node.correspondingParameter?.enclosingElement?.enclosingElement?.name;
    if (owner == 'PropertiesCompanion' || owner == 'Property') {
      _flag(node, name);
    }
  }

  @override
  void visitMapLiteralEntry(MapLiteralEntry node) {
    super.visitMapLiteralEntry(node);
    final key = node.key;
    if (key is StringLiteral &&
        const {'owners', 'account_numbers'}.contains(key.stringValue) &&
        path != _registryFile) {
      _flag(node, 'map key ${key.stringValue}');
    }
  }

  @override
  void visitAdjacentStrings(AdjacentStrings node) {
    // Checked as one text; its parts aren't visited again.
    _sql(node, [for (final s in node.strings) _text(s)].join());
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) =>
      _sql(node, node.value);

  @override
  void visitStringInterpolation(StringInterpolation node) {
    super.visitStringInterpolation(node);
    _sql(node, _text(node));
  }

  static String _text(StringLiteral s) => switch (s) {
    SimpleStringLiteral(:final value) => value,
    StringInterpolation(:final elements) => [
      for (final e in elements)
        if (e is InterpolationString) e.value else ' ',
    ].join(),
    AdjacentStrings(:final strings) => strings.map(_text).join(),
  };

  void _sql(StringLiteral node, String text) {
    if (node.parent is MapLiteralEntry) return;
    final column = _sqlColumn.firstMatch(text);
    if (column != null && _sqlWrite.hasMatch(text)) {
      _flag(node, 'SQL ${column[0]}');
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    if (node.methodName.name == 'toCompanion' &&
        _typeName(node.realTarget) == 'Property') {
      _flag(node, 'Property.toCompanion');
    }
  }

  @override
  void visitArgumentList(ArgumentList node) {
    super.visitArgumentList(node);
    for (final argument in node.arguments) {
      final expression = argument.argumentExpression;
      final parameterType = argument.correspondingParameter?.type.element?.name;
      if (_typeName(expression) == 'Property' &&
          parameterType == 'Insertable') {
        _flag(argument, 'Property as Insertable');
      }
    }
  }
}

const _probePath = 'lib/core/data/repositories/zz_derived_scan_probe.dart';

const _probe = r'''
import 'package:drift/drift.dart';

import '../database.dart';
import '../write/row_writer.dart';
import '../write/stamp.dart';

Future<void> wCompanion(RowWriter w, AppDatabase db, Stamp s) =>
    w.update(db.properties, 'p', const PropertiesCompanion(owners: Value([])), s);
Future<void> wHeldValue(
  RowWriter w,
  AppDatabase db,
  Stamp s,
  Value<List<String>> numbers,
) => w.update(db.properties, 'p', PropertiesCompanion(accountNumbers: numbers), s);
Future<void> wInsertCompanion(RowWriter w, AppDatabase db, Stamp s) => w.insert(
  db.properties,
  PropertiesCompanion.insert(
    id: 'p',
    createdAt: DateTime(2026),
    createdBy: 'u',
    updatedAt: DateTime(2026),
    updatedBy: 'u',
    name: 'Home Ranch',
    owners: const Value(['A']),
  ),
  s,
);
Future<void> wCopyWith(
  RowWriter w,
  AppDatabase db,
  Stamp s,
  PropertiesCompanion c,
) => w.update(db.properties, 'p', c.copyWith(accountNumbers: const Value([])), s);
Future<void> wRawMap(RowWriter w, AppDatabase db, Stamp s) => w.update(
  db.properties,
  'p',
  RawValuesInsertable<Never>({'owners': const Variable<String>('[]')}),
  s,
);
Future<void> wToCompanion(RowWriter w, AppDatabase db, Stamp s, Property p) =>
    w.update(db.properties, 'p', p.toCompanion(true), s);
Future<void> wDataClassCopy(RowWriter w, AppDatabase db, Stamp s, Property p) =>
    w.update(db.properties, 'p', p.copyWith(owners: const []), s);
Future<void> wDataClass(RowWriter w, AppDatabase db, Stamp s, Property p) =>
    w.insert(db.properties, p, s);
Future<void> wAdjacentSql(AppDatabase db) => db.customStatement(
  'UPDATE properties '
  'SET account_numbers = ?',
  ['[]'],
);

Future<Object?> okRead(Property p) async => p.owners;
Future<void> okName(RowWriter w, AppDatabase db, Stamp s) => w.update(
  db.properties,
  'p',
  const PropertiesCompanion(name: Value('Hill Ranch')),
  s,
);
void okArgumentName() => throw ArgumentError.value('x', 'owners', 'Owner');
Future<void> okSelect(AppDatabase db) =>
    db.customSelect('SELECT owners, account_numbers FROM properties').get();
Future<void> okOwnerRows(RowWriter w, AppDatabase db, Stamp s) => w.insert(
  db.propertyOwners,
  const PropertyOwnersCompanion(
    propertyId: Value('p'),
    position: Value(1),
    name: Value('Jane Doe'),
  ),
  s,
);
''';

void main() {
  late Map<String, List<({int offset, String where, String what})>> found;
  late CompilationUnit probeUnit;

  setUpAll(() async {
    final lib = p.normalize(p.absolute('lib'));
    final probe = p.normalize(p.absolute(_probePath));
    final provider = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE)
      ..setOverlay(probe, content: _probe, modificationStamp: 0);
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
        final finder = _Finder(path);
        result.unit.accept(finder);
        found[path] = finder.found;
      }
    }
  });

  test('QA S03-29 AC6, AC24 (D7): on the resolved code, owners and '
      'account_numbers are written only by deriveOwners and '
      'deriveAccountNumbers, once each', () {
    final files = found.keys.where((f) => f != _probePath).toList();
    expect(files.length, greaterThan(50));
    final writes = [
      for (final f in files)
        for (final w in found[f]!) '${w.where}: ${w.what}',
    ];
    expect(
      writes,
      unorderedEquals([
        for (final MapEntry(:key, :value) in _allowed.entries) '$key: $value',
      ]),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('QA S03-29 AC6, AC24: the scan sees each way to write the columns '
      '(a const or held Value, insert and copyWith companions, a raw map, '
      'toCompanion, the data class, adjacent SQL) and passes reads, other '
      'columns, owner rows and an argument named "owners"', () {
    final writes = found[_probePath]!;
    final functions = probeUnit.declarations
        .whereType<FunctionDeclaration>()
        .toList();
    expect(functions.length, 14);
    for (final function in functions) {
      final name = function.name.lexeme;
      final inside = writes.where(
        (w) => w.offset >= function.offset && w.offset < function.end,
      );
      expect(inside, name.startsWith('w') ? isNotEmpty : isEmpty, reason: name);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
