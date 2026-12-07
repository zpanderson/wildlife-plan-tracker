// QA's tests of the scan of the test tree's imports
// (`test/support/test_import_scan.dart`, S05-23, T2), filed by unit (T1).
// Helpers come only from `test/support/` (T2).
//
// QA Sprint 5 round 2 (2026-12-05): the scan walking a small tree of its
// own on disk (support files as importers, a `_test.dart` file in
// `test/support/`, generated files left out); `--write` run as a process;
// and the allow-list kept from growing past its first count, 383 at
// `17dabb8` and still at `2146642`, so "the list only shrinks" holds even
// against a regenerated list.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'support/test_import_scan.dart';

/// The allow-list's count when the scan landed (S05-23's handoff).
const _firstCount = 383;

/// The `dart` to run the scan with: `$FLUTTER_ROOT/bin/dart` when
/// `FLUTTER_ROOT` is set, else `dart` on the `PATH`.
String _dart() {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    final dart = p.join(flutterRoot, 'bin', 'dart');
    if (File(dart).existsSync()) return dart;
  }
  return 'dart';
}

void main() {
  late Directory temp;

  /// Writes [files] (paths under the temporary `app/`, `/`-separated).
  void write(Map<String, String> files) {
    for (final MapEntry(key: path, value: source) in files.entries) {
      File(p.joinAll([temp.path, ...path.split('/')]))
        ..createSync(recursive: true)
        ..writeAsStringSync(source);
    }
  }

  setUp(() => temp = Directory.systemTemp.createTempSync('test_imports_qa_'));
  tearDown(() => temp.deleteSync(recursive: true));

  const tree = {
    'test/a_test.dart': '''
import "support/helpers.dart";
import 'b/c_test.dart' show one;
import 'b/c_test.dart' as c;
import 'support/x_test.dart';
''',
    'test/b/c_test.dart': 'void one() {}\n',
    // A helper that re-exports a test file brings its tests along.
    'test/support/helpers.dart': "export '../b/c_test.dart';\n",
    'test/support/x_test.dart': 'void main() {}\n',
    // Generated files aren't read.
    'test/b/d_test.g.dart': "import '../a_test.dart';\n",
    // Nor is anything outside test/.
    'lib/e.dart': "import '../test/a_test.dart';\n",
    'test/fixtures/notes.txt': "import 'a_test.dart';\n",
  };

  group('QA S05-23 (round 2): the scan on disk', () {
    test('QA S05-23 AC1: a tree on disk: support files are read as '
        'importers, a _test.dart file in test/support/ is a test file, a '
        'file imported twice counts once, and generated files and files '
        'outside test/ are left out', () {
      write(tree);
      expect(scanTestImports(appDir: temp.path).map((i) => '$i'), [
        'test/a_test.dart -> test/b/c_test.dart',
        'test/a_test.dart -> test/support/x_test.dart',
        'test/support/helpers.dart -> test/b/c_test.dart',
      ]);
    });

    test('QA S05-23 AC2: the scan script (test_import_scan.dart) run alone '
        'prints the imports; with --write it writes the allow-list, which '
        'then passes the scan; a line removed from the tree fails it as no '
        'longer needed', () {
      write(tree);
      final app = Directory.current.absolute.path;
      ProcessResult scan(List<String> args) => Process.runSync(_dart(), [
        '--packages=${p.join(app, '.dart_tool', 'package_config.json')}',
        p.join(app, 'test', 'support', 'test_import_scan.dart'),
        ...args,
      ], workingDirectory: temp.path);

      final printed = scan([]);
      expect(printed.exitCode, 0, reason: '${printed.stderr}');
      expect('${printed.stdout}'.trim().split('\n'), hasLength(3));
      expect('${printed.stderr}', contains('3 imports between test files.'));

      final written = scan(['--write']);
      expect(written.exitCode, 0, reason: '${written.stderr}');
      expect('${written.stderr}', contains('Wrote 3 entries'));
      final listed = File(p.join(temp.path, testImportsAllowListPath))
          .readAsStringSync();
      final found = scanTestImports(appDir: temp.path);
      expect(listed, formatAllowList(found));
      expect(testImportProblems(found, parseAllowList(listed)), isEmpty);

      // The helper no longer re-exports the test file.
      write({'test/support/helpers.dart': '// Nothing shared.\n'});
      final problems = testImportProblems(
        scanTestImports(appDir: temp.path),
        parseAllowList(listed),
      );
      expect(problems, hasLength(1));
      expect(problems.single, contains('no longer needed'));
      expect(problems.single, contains('test/support/helpers.dart'));
    });
  });

  test('QA S05-23 AC2 (round 2): the allow-list never holds more than its '
      'first $_firstCount entries; a regenerated list that grew fails here '
      '(lower the count when you like, never raise it)', () {
    final allowed = parseAllowList(
      File(testImportsAllowListPath).readAsStringSync(),
    );
    expect(allowed.length, lessThanOrEqualTo(_firstCount));
  });
}
