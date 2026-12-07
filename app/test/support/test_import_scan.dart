// S05-23 (T2): finds, with the analyzer's parser, every place a file under
// `test/` imports another test file, so a scan can hold those imports to an
// allow-list that only shrinks.
//
// - A directive is an `import`, an `export` or a `part`, with the URIs of
//   its configurations (`if (dart.library.io) '…'`) as well.
// - Its URI is resolved to a path under `app/`: a relative URI against the
//   importing file's folder, `package:wildlife_plan_tracker/…` against
//   `lib/` (so `package:wildlife_plan_tracker/../test/…` reaches `test/`).
//   `dart:` and other packages' URIs are never test files.
// - A test file is any file whose name ends `_test.dart`, wherever it is,
//   `test/support/` included: `flutter test` runs such a file, and
//   importing it compiles its tests into the importer. A support file
//   (`test/support/*.dart` not named `_test.dart`) is where shared helpers
//   belong, and importing it is fine.
// - Every Dart file under `test/` is read as an importer, support files
//   too: a helper that imports a test file brings its tests along.
//
// An import is the pair `importer -> target`, both `/`-separated paths
// under `app/`; importing the same file twice counts once.
//
// From `app/`, `dart run test/support/test_import_scan.dart` prints today's
// imports, one per line; `--write` writes them to the allow-list.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

/// The allow-list's path under `app/`.
const testImportsAllowListPath = 'test/test_imports_allowed.txt';

const _ownPackage = 'package:wildlife_plan_tracker/';

/// The first lines of the allow-list file, before its entries.
const testImportsAllowListHeader = '''
# S05-23 (T2): the imports between test files that existed when the scan
# was added, one `importer -> target` per line, sorted. The list only
# shrinks: test/test_imports_test.dart fails on an import that isn't here
# and on an entry that is no longer needed. Move a shared helper to
# test/support/ instead of adding a line (merge on touch, R6).
# Regenerate, from app/: dart run test/support/test_import_scan.dart --write
''';

/// One import of a test file: [importer] imports [target].
class TestImport implements Comparable<TestImport> {
  const TestImport(this.importer, this.target);

  /// Reads an allow-list line, `importer -> target`.
  factory TestImport.parse(String line) {
    final parts = line.split(' -> ');
    if (parts.length != 2 || parts.any((s) => s.trim() != s || s.isEmpty)) {
      throw FormatException('Not "importer -> target"', line);
    }
    return TestImport(parts[0], parts[1]);
  }

  final String importer;
  final String target;

  @override
  bool operator ==(Object other) =>
      other is TestImport &&
      other.importer == importer &&
      other.target == target;

  @override
  int get hashCode => Object.hash(importer, target);

  @override
  int compareTo(TestImport other) => toString().compareTo(other.toString());

  @override
  String toString() => '$importer -> $target';
}

/// Whether [path] names a test file: its name ends `_test.dart`.
bool isTestFile(String path) => path.endsWith('_test.dart');

/// The path under `app/` that [uri], written in the file at [from] (a path
/// under `app/`), points to; null for `dart:`, other packages and URIs
/// with a scheme this scan doesn't follow.
String? resolveTestUri(String from, String uri) {
  final String joined;
  if (uri.startsWith(_ownPackage)) {
    joined = 'lib/${uri.substring(_ownPackage.length)}';
  } else if (uri.contains(':')) {
    return null;
  } else {
    joined = p.posix.join(p.posix.dirname(from), uri);
  }
  return p.posix.normalize(joined);
}

/// The test files that [source], the file at [path] under `app/`, imports,
/// exports or includes as a part, as [TestImport]s in source order, each
/// once.
List<TestImport> testImportsIn(String path, String source) {
  final unit = parseString(
    content: source,
    path: path,
    throwIfDiagnostics: false,
  ).unit;
  final found = <TestImport>{};
  for (final directive in unit.directives) {
    final uris = <StringLiteral>[
      if (directive is UriBasedDirective) directive.uri,
      if (directive is NamespaceDirective)
        for (final configuration in directive.configurations) configuration.uri,
    ];
    for (final literal in uris) {
      final uri = literal.stringValue;
      if (uri == null) continue;
      final target = resolveTestUri(path, uri);
      if (target != null && isTestFile(target)) {
        found.add(TestImport(path, target));
      }
    }
  }
  return found.toList();
}

/// Every import of a test file by a Dart file under [root] (a folder under
/// [appDir], `test` by default), sorted. Generated `.g.dart` files aside.
List<TestImport> scanTestImports({String appDir = '.', String root = 'test'}) {
  final files = Directory(p.join(appDir, root))
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.endsWith('.g.dart'))
      .toList();
  final found = <TestImport>[];
  for (final file in files) {
    final path = p.posix.joinAll(p.split(p.relative(file.path, from: appDir)));
    found.addAll(testImportsIn(path, file.readAsStringSync()));
  }
  return found..sort();
}

/// The allow-list's entries in [text]: one per line, blank lines and lines
/// starting `#` aside, in the file's order.
List<TestImport> parseAllowList(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty && !line.startsWith('#')) TestImport.parse(line),
];

/// The allow-list file's text for [imports]: the header, then one entry per
/// line, sorted.
String formatAllowList(Iterable<TestImport> imports) {
  final sorted = imports.toSet().toList()..sort();
  return [testImportsAllowListHeader, for (final i in sorted) '$i\n'].join();
}

/// What breaks T2's scan, one message each: an import in [found] that
/// isn't in [allowed], naming both files; an entry of [allowed] that
/// [found] no longer has; and an [allowed] out of order or listed twice.
List<String> testImportProblems(
  Iterable<TestImport> found,
  List<TestImport> allowed,
) {
  final foundSet = found.toSet();
  final allowedSet = allowed.toSet();
  return [
    for (final i in foundSet.toList()..sort())
      if (!allowedSet.contains(i))
        '${i.importer} imports the test file ${i.target}, which is not on '
            'the allow-list ($testImportsAllowListPath). T2: move what it '
            'shares to test/support/.',
    for (final i in allowedSet.toList()..sort())
      if (!foundSet.contains(i))
        'The allow-list entry "$i" is no longer needed: ${i.importer} no '
            'longer imports ${i.target}. Remove the line; the list only '
            'shrinks.',
    for (var k = 1; k < allowed.length; k++)
      if (allowed[k - 1].compareTo(allowed[k]) == 0)
        'The allow-list has "${allowed[k]}" twice.'
      else if (allowed[k - 1].compareTo(allowed[k]) > 0)
        'The allow-list is out of order at "${allowed[k]}", after '
            '"${allowed[k - 1]}".',
  ];
}

/// From `app/`: prints today's imports between test files, one per line,
/// and their count (stderr); with `--write`, writes them to the allow-list.
void main(List<String> args) {
  final found = scanTestImports();
  if (args.contains('--write')) {
    File(testImportsAllowListPath).writeAsStringSync(formatAllowList(found));
    stderr.writeln(
      'Wrote ${found.length} entries to $testImportsAllowListPath.',
    );
  } else {
    found.forEach(stdout.writeln);
    stderr.writeln('${found.length} imports between test files.');
  }
}
