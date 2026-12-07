// S05-23 AC1, AC2 (T2): no test file imports another test file, except the
// imports on the allow-list, test/test_imports_allowed.txt, which only
// shrinks. The scan is test/support/test_import_scan.dart.
//
// Check, from app/: flutter test test/test_imports_test.dart
// Regenerate the list: dart run test/support/test_import_scan.dart --write
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/test_import_scan.dart';

List<TestImport> _allowList() =>
    parseAllowList(File(testImportsAllowListPath).readAsStringSync());

void main() {
  group('S05-23 AC1: a test file that imports a test file fails the scan', () {
    test('S05-23 AC1: an import of a _test.dart file not on the allow-list '
        'fails, naming both files', () {
      const importer = 'test/features/log/new_qa_test.dart';
      final found = testImportsIn(importer, '''
import 'package:flutter_test/flutter_test.dart';

import '../map/add_point_test.dart' show addFab;
''');
      expect(found, [
        const TestImport(importer, 'test/features/map/add_point_test.dart'),
      ]);
      final problems = testImportProblems(found, const []);
      expect(problems, hasLength(1));
      expect(problems.single, contains(importer));
      expect(
        problems.single,
        contains('test/features/map/add_point_test.dart'),
      );
    });

    test('S05-23 AC1: the same import on the allow-list passes', () {
      const allowed = TestImport(
        'test/features/log/new_qa_test.dart',
        'test/features/map/add_point_test.dart',
      );
      expect(testImportProblems([allowed], [allowed]), isEmpty);
    });

    test('S05-23 AC1: a relative import climbing folders, an export, a part, '
        'a configured import, a package:../test/ path and a second prefixed '
        'import of the same file are each found, the last once', () {
      const importer = 'test/features/map/a_test.dart';
      final found = testImportsIn(importer, '''
import 'b_test.dart' show one;
import 'b_test.dart' as b;
import '../../core/c_test.dart';
import './sub/d_test.dart';
import 'package:wildlife_plan_tracker/../test/e_test.dart';
import 'stub.dart' if (dart.library.io) 'f_test.dart';
export '../log/g_test.dart';
part 'h_test.dart';
''');
      expect(found.map((i) => i.target), [
        'test/features/map/b_test.dart',
        'test/core/c_test.dart',
        'test/features/map/sub/d_test.dart',
        'test/e_test.dart',
        'test/features/map/f_test.dart',
        'test/features/log/g_test.dart',
        'test/features/map/h_test.dart',
      ]);
      expect(found.map((i) => i.importer).toSet(), {importer});
    });

    test('S05-23 AC1: support files, app code, dart: and other packages are '
        'not test files', () {
      final found = testImportsIn('test/features/map/a_test.dart', '''
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/test_app.dart';
import '../../support/latest_test_helpers.dart';
''');
      expect(found, isEmpty);
    });

    test('S05-23 AC1: a _test.dart file in test/support/ is a test file, so '
        'importing it fails (flutter test runs it, and its tests compile '
        'into the importer)', () {
      const importer = 'test/features/map/a_test.dart';
      final found = testImportsIn(
        importer,
        "import '../../support/helpers_test.dart';\n",
      );
      expect(found, [
        const TestImport(importer, 'test/support/helpers_test.dart'),
      ]);
      expect(testImportProblems(found, const []).single, contains(importer));
    });

    test('S05-23 AC1: a support file that imports a test file is held to '
        'the list too', () {
      const importer = 'test/support/some_helpers.dart';
      final found = testImportsIn(
        importer,
        "import '../features/plan/plan_edit_qa_test.dart';\n",
      );
      expect(found, [
        const TestImport(importer, 'test/features/plan/plan_edit_qa_test.dart'),
      ]);
    });

    test('S05-23 AC1: every import between files under test/ is on the '
        'allow-list', () {
      final found = scanTestImports();
      final allowed = _allowList().toSet();
      final problems = testImportProblems(
        found,
        allowed.toList()..sort(),
      ).where((m) => !m.startsWith('The allow-list')).toList();
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  });

  group('S05-23 AC2: the allow-list holds today\'s imports and only '
      'shrinks', () {
    test('S05-23 AC2: an entry no longer needed fails the scan, naming it', () {
      const gone = TestImport(
        'test/features/log/old_qa_test.dart',
        'test/features/log/log_work_test.dart',
      );
      final problems = testImportProblems(const [], const [gone]);
      expect(problems, hasLength(1));
      expect(problems.single, contains('$gone'));
      expect(problems.single, contains('no longer needed'));
    });

    test('S05-23 AC2: a list out of order or with an entry twice fails', () {
      const a = TestImport('test/a_test.dart', 'test/b_test.dart');
      const c = TestImport('test/c_test.dart', 'test/b_test.dart');
      expect(
        testImportProblems([a, c], [c, a]).single,
        contains('out of order'),
      );
      expect(testImportProblems([a], [a, a]).single, contains('twice'));
    });

    test('S05-23 AC2: the list file is read and written as one sorted entry '
        'per line, with its header', () {
      const a = TestImport('test/a_test.dart', 'test/b_test.dart');
      const c = TestImport('test/c_test.dart', 'test/b_test.dart');
      final text = formatAllowList([c, a, c]);
      expect(text, startsWith(testImportsAllowListHeader));
      expect(text.substring(testImportsAllowListHeader.length), '$a\n$c\n');
      expect(parseAllowList(text), [a, c]);
      expect(
        () => parseAllowList('test/a_test.dart test/b_test.dart'),
        throwsFormatException,
      );
    });

    test('S05-23 AC2: the allow-list file is exactly today\'s imports: '
        'nothing missing, nothing stale, sorted, each once', () {
      final found = scanTestImports();
      final allowed = _allowList();
      final problems = testImportProblems(found, allowed);
      expect(
        problems,
        isEmpty,
        reason:
            '${problems.join('\n')}\n'
            'Regenerate from app/: dart run '
            'test/support/test_import_scan.dart --write',
      );
      expect(allowed, hasLength(found.length));
      expect(
        File(testImportsAllowListPath).readAsStringSync(),
        formatAllowList(found),
      );
    });
  });
}
