// S05-1 AC5 (D7, D36): `map_features.geometry` and `properties.boundary`
// are derived copies of the latest placement with a shape and of the latest
// boundary row. Each is written by one function, through
// `RowWriter.setDerived`: `MapFeatureRepository.deriveGeometry` and
// `PropertyRepository.deriveBoundary`.
//
// The scan reads lib/ through the analyzer's resolved code, as the scan of
// the owners' derived columns does (derived_owners_scan_qa_round9b_test):
// a `geometry:` or `boundary:` argument of the two tables' companions or
// data classes (constructor, `.insert`, `copyWith`, a held `Value`), a
// `RawValuesInsertable` map naming the column, `toCompanion`, the data
// class handed to a write, and SQL that inserts into or updates the two
// tables naming the column, split over adjacent strings or not.
//
// One write is not through setDerived: `map_features.geometry` is NOT
// NULL, so `MapFeatureRepository.addPlaced` gives the new feature row its
// first value, the shape of the placement it writes in the same
// transaction, before it runs deriveGeometry. The scan pins that insert as
// the only other place.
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

/// The derived columns: the Dart field, its companion and data class.
const _columns = {
  'MapFeaturesCompanion': 'geometry',
  'MapFeature': 'geometry',
  'PropertiesCompanion': 'boundary',
  'Property': 'boundary',
};

/// SQL that writes `map_features` or `properties`: the table, and the
/// statement's text after it.
final _sqlWrite = RegExp(
  r'\b(?:update(?:\s+or\s+\w+)?|insert\s+(?:or\s+\w+\s+)?into|replace\s+into)'
  r'''\s+["'\[`]?(?:main\s*\.\s*)?(map_features|properties)\b["'\]`]?'''
  r'([^;]*)',
  caseSensitive: false,
);

/// The derived column of each table, in SQL.
const _sqlColumns = {'map_features': 'geometry', 'properties': 'boundary'};

/// The places the columns are written, by `file#function`, with how.
const _allowed = {
  'lib/core/data/repositories/map_feature_repository.dart#deriveGeometry':
      'geometry through setDerived',
  'lib/core/data/repositories/property_repository.dart#deriveBoundary':
      'boundary through setDerived',
  // The new row's first value, NOT NULL; deriveGeometry follows it.
  'lib/core/data/repositories/map_feature_repository.dart#addPlaced':
      'geometry through insert',
};

/// The registry names the columns in a map; that is metadata, not a write.
const _registryFile = 'lib/core/data/write/table_registry.dart';

typedef _Found = ({int offset, String where, String what});

class _Finder extends RecursiveAstVisitor<void> {
  _Finder(this.path);

  final String path;
  final found = <_Found>[];

  static String _function(AstNode node) {
    for (AstNode? n = node; n != null; n = n.parent) {
      if (n is MethodDeclaration) return n.name.lexeme;
      if (n is FunctionDeclaration) return n.name.lexeme;
    }
    return '';
  }

  /// The RowWriter method whose arguments hold [node]: setDerived, insert,
  /// update, …; or "write" when it is in none.
  static String _through(AstNode node) {
    for (AstNode? n = node.parent; n != null; n = n.parent) {
      if (n is MethodInvocation &&
          n.realTarget?.staticType?.element?.name == 'RowWriter') {
        return n.methodName.name;
      }
      if (n is FunctionBody) break;
    }
    return 'write';
  }

  void _flag(AstNode node, String column) => found.add((
    offset: node.offset,
    where: '$path#${_function(node)}',
    what: '$column through ${_through(node)}',
  ));

  static String? _typeName(Expression? e) => e?.staticType?.element?.name;

  @override
  void visitNamedArgument(NamedArgument node) {
    super.visitNamedArgument(node);
    final name = node.name.lexeme;
    final owner =
        node.correspondingParameter?.enclosingElement?.enclosingElement?.name;
    if (owner != null && _columns[owner] == name) _flag(node, name);
  }

  @override
  void visitMapLiteralEntry(MapLiteralEntry node) {
    super.visitMapLiteralEntry(node);
    final key = node.key;
    if (key is! StringLiteral || path == _registryFile) return;
    final column = key.stringValue;
    if (column != 'geometry' && column != 'boundary') return;
    for (AstNode? n = node.parent; n != null; n = n.parent) {
      if (n is InstanceCreationExpression &&
          n.constructorName.type.name.lexeme == 'RawValuesInsertable') {
        _flag(node, 'map key $column');
        return;
      }
      if (n is FunctionBody) return;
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
    for (final match in _sqlWrite.allMatches(text)) {
      final table = match[1]!.toLowerCase();
      final column = _sqlColumns[table]!;
      if (RegExp('\\b$column\\b', caseSensitive: false).hasMatch(match[2]!)) {
        _flag(node, 'SQL $table.$column');
      }
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    final type = _typeName(node.realTarget);
    if (node.methodName.name == 'toCompanion' &&
        (type == 'MapFeature' || type == 'Property')) {
      _flag(node, '$type.toCompanion');
    }
  }

  @override
  void visitArgumentList(ArgumentList node) {
    super.visitArgumentList(node);
    for (final argument in node.arguments) {
      final expression = argument.argumentExpression;
      final parameterType = argument.correspondingParameter?.type.element?.name;
      final type = _typeName(expression);
      if ((type == 'MapFeature' || type == 'Property') &&
          parameterType == 'Insertable') {
        _flag(argument, '$type as Insertable');
      }
    }
  }
}

const _probePath = 'lib/core/data/repositories/zz_derived_shapes_probe.dart';

const _probe = r'''
import 'package:drift/drift.dart';

import '../database.dart';
import '../write/row_writer.dart';
import '../write/stamp.dart';

Future<void> wCompanion(RowWriter w, AppDatabase db, Stamp s) => w.update(
  db.mapFeatures,
  'f',
  const MapFeaturesCompanion(geometry: Value('{}')),
  s,
);
Future<void> wHeldValue(
  RowWriter w,
  AppDatabase db,
  Stamp s,
  Value<String?> text,
) => w.update(db.properties, 'p', PropertiesCompanion(boundary: text), s);
Future<void> wInsertCompanion(RowWriter w, AppDatabase db, Stamp s) => w.insert(
  db.mapFeatures,
  MapFeaturesCompanion.insert(
    id: 'f',
    createdAt: DateTime(2026),
    createdBy: 'u',
    updatedAt: DateTime(2026),
    updatedBy: 'u',
    propertyId: 'p',
    type: 'feeder',
    geometry: '{}',
    name: 'Feeder 1',
  ),
  s,
);
Future<void> wCopyWith(
  RowWriter w,
  AppDatabase db,
  Stamp s,
  PropertiesCompanion c,
) => w.update(db.properties, 'p', c.copyWith(boundary: const Value(null)), s);
Future<void> wRawMap(RowWriter w, AppDatabase db, Stamp s) => w.update(
  db.mapFeatures,
  'f',
  RawValuesInsertable<Never>({'geometry': const Variable<String>('{}')}),
  s,
);
Future<void> wToCompanion(RowWriter w, AppDatabase db, Stamp s, MapFeature f) =>
    w.update(db.mapFeatures, 'f', f.toCompanion(true), s);
Future<void> wDataClassCopy(RowWriter w, AppDatabase db, Stamp s, Property p) =>
    w.update(db.properties, 'p', p.copyWith(boundary: const Value(null)), s);
Future<void> wDataClass(RowWriter w, AppDatabase db, Stamp s, MapFeature f) =>
    w.insert(db.mapFeatures, f, s);
Future<void> wDerivedElsewhere(RowWriter w, AppDatabase db) => w.setDerived(
  db.properties,
  'p',
  const PropertiesCompanion(boundary: Value(null)),
);
Future<void> wAdjacentSql(AppDatabase db) => db.customStatement(
  'UPDATE map_features '
  'SET geometry = ?',
  ['{}'],
);
Future<void> wSqlBoundary(AppDatabase db) => db.customStatement(
  'update "properties" set name = name, boundary = NULL',
);

Future<Object?> okRead(MapFeature f, Property p) async => [
  f.geometry,
  p.boundary,
];
Future<void> okName(RowWriter w, AppDatabase db, Stamp s) => w.update(
  db.mapFeatures,
  'f',
  const MapFeaturesCompanion(name: Value('Feeder 2')),
  s,
);
Future<void> okPlacement(RowWriter w, AppDatabase db, Stamp s) => w.update(
  db.mapFeaturePlacements,
  'p1',
  const MapFeaturePlacementsCompanion(geometry: Value('{}')),
  s,
);
Future<void> okBoundaryRow(RowWriter w, AppDatabase db, Stamp s) => w.update(
  db.propertyBoundaries,
  'b1',
  const PropertyBoundariesCompanion(boundary: Value(null)),
  s,
);
Future<void> okPlacementMap(RowWriter w, AppDatabase db, Stamp s) =>
    w.update(
      db.mapFeaturePlacements,
      'p1',
      RawValuesInsertable<Never>({'effective_from': const Variable('x')}),
      s,
    );
void okArgumentName() => throw ArgumentError.value('x', 'geometry', 'Shape');
Map<String, Object?> okGeoJson() => {'type': 'Feature', 'geometry': null};
Future<void> okSelect(AppDatabase db) => db
    .customSelect('SELECT geometry FROM map_features; SELECT boundary '
        'FROM properties')
    .get();
Future<void> okSqlPlacements(AppDatabase db) => db.customStatement(
  'INSERT INTO map_feature_placements (geometry) VALUES (NULL)',
);
''';

void main() {
  late Map<String, List<_Found>> found;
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

  test('S05-1 AC5: on the resolved code of lib/, map_features.geometry and '
      'properties.boundary are written only through setDerived in '
      'deriveGeometry and deriveBoundary, and geometry once more by the '
      "new feature's insert", () {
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

  test('S05-1 AC5: the scan sees each way to write the columns (a const or '
      'held Value, insert and copyWith companions, a raw map, toCompanion, '
      'the data class, setDerived in another function, SQL plain, quoted or '
      'split) and passes reads, other columns, the new tables\' rows, an '
      'argument named "geometry", GeoJSON maps and SELECTs', () {
    final writes = found[_probePath]!;
    final functions = probeUnit.declarations
        .whereType<FunctionDeclaration>()
        .toList();
    expect(functions.length, 20);
    for (final function in functions) {
      final name = function.name.lexeme;
      final inside = writes.where(
        (w) => w.offset >= function.offset && w.offset < function.end,
      );
      expect(inside, name.startsWith('w') ? isNotEmpty : isEmpty, reason: name);
    }
    // A write through setDerived outside the function that keeps it fails
    // too: it isn't in the allowed list.
    expect(
      writes.map((w) => '${w.where}: ${w.what}'),
      contains('$_probePath#wDerivedElsewhere: boundary through setDerived'),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}
