// S04-35 AC11: every `.dart` file under lib/ and test/ is as `dart format`
// writes it (AC10's set: the files build_runner writes stay as it writes
// them). A file the formatter would change fails the suite and is named.
// S05-22 AC7 (2026-12-05): tool/ too, so the shard script and the two
// generators stay formatted (v0.4.0 observation 133).
//
// It runs the SDK's own formatter, so a Flutter upgrade that changes the
// formatter's output fails it; the fix is a format-only commit with the
// upgrade. It is a test rather than a CI step, so it runs wherever
// `flutter test` runs, before a commit as well as in CI (S04-35's notes).
@Timeout(Duration(minutes: 5))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Whether build_runner writes the file at [path] (`/`-separated, relative
/// to the package): such files stay as it writes them (S04-35 AC10).
bool isGenerated(String path) =>
    path.endsWith('.g.dart') ||
    path.endsWith('.steps.dart') ||
    path.startsWith('test/drift/app_database/generated/');

/// AC10's set: every `.dart` file under [folders] of the package at [root],
/// other than the generated ones, as sorted `/`-separated paths relative
/// to [root]. The folders are lib/, test/ and, from S05-22 AC7, tool/.
List<String> formattedSet(
  String root, {
  List<String> folders = const ['lib', 'test', 'tool'],
}) {
  final paths = <String>[
    for (final folder in folders)
      if (Directory(p.join(root, folder)).existsSync())
        for (final entity in Directory(
          p.join(root, folder),
        ).listSync(recursive: true))
          if (entity is File && entity.path.endsWith('.dart'))
            p.posix.joinAll(p.split(p.relative(entity.path, from: root))),
  ]..removeWhere(isGenerated);
  return paths..sort();
}

/// The `dart` the formatter runs with: `$FLUTTER_ROOT/bin/dart` when
/// `FLUTTER_ROOT` is set, else `dart` on the `PATH`.
String dartExecutable() {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    final dart = p.join(
      flutterRoot,
      'bin',
      Platform.isWindows ? 'dart.bat' : 'dart',
    );
    if (File(dart).existsSync()) return dart;
  }
  return Platform.isWindows ? 'dart.bat' : 'dart';
}

/// The files of [paths] (relative to [root]) that `dart format` would
/// change, as it names them. Fails, rather than passing quietly, when the
/// formatter can't be run.
Future<List<String>> unformatted(String root, List<String> paths) async {
  final dart = dartExecutable();
  final ProcessResult result;
  try {
    result = await Process.run(dart, [
      'format',
      '--output=none',
      '--set-exit-if-changed',
      ...paths,
    ], workingDirectory: root);
  } on ProcessException catch (error) {
    fail(
      'S04-35 AC11: `$dart format` could not be run ($error). Set '
      'FLUTTER_ROOT or put `dart` on the PATH; the formatting check never '
      'skips.',
    );
  }
  final out = '${result.stdout}';
  final changed = [
    for (final line in out.split('\n'))
      if (line.startsWith('Changed ')) line.substring('Changed '.length).trim(),
  ];
  if (result.exitCode != 0 && changed.isEmpty) {
    fail(
      'S04-35 AC11: `$dart format` failed (exit ${result.exitCode}):\n'
      '$out${result.stderr}',
    );
  }
  if (result.exitCode == 0 && changed.isNotEmpty) {
    fail('S04-35 AC11: `$dart format` named files but exited 0:\n$out');
  }
  return changed;
}

/// The message that names [changed], for the failure.
String formatAdvice(List<String> changed) =>
    'These files are not as `dart format` writes them; run '
    '`dart format ${changed.join(' ')}` from app/:\n  ${changed.join('\n  ')}';

void main() {
  // Changed on 2026-12-05 for S05-22 AC7: tool/ is checked too.
  test('S04-35 AC11 S05-22 AC7: every .dart file under lib/, test/ and '
      'tool/ but those build_runner writes is as dart format writes '
      'it', () async {
    final root = Directory.current.path;
    final files = formattedSet(root);
    expect(files, contains('lib/main.dart'));
    expect(files, contains('test/formatting_test.dart'));
    expect(files, contains('tool/test_shards.dart'));
    expect(files, contains('tool/generate_reference_lines.dart'));
    expect(files, contains('tool/generate_symbol_library.dart'));
    expect(files, isNot(contains('lib/core/data/database.g.dart')));
    expect(files, isNot(contains('lib/core/data/database.steps.dart')));
    expect(
      files.where((f) => f.startsWith('test/drift/app_database/generated/')),
      isEmpty,
    );
    // It keeps its `// dart format off`, which the formatter respects.
    expect(files, contains('lib/core/domain/map/symbol_library_data.dart'));
    final changed = await unformatted(root, files);
    expect(changed, isEmpty, reason: formatAdvice(changed));
  });

  group('S04-35 AC11: the check on a temporary folder', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('format_probe_'));
    tearDown(() => temp.deleteSync(recursive: true));

    test(
      'S04-35 AC11: one badly formatted file fails and is named; once it '
      'is formatted the check passes; generated files are left out',
      () async {
        final root = temp.path;
        Directory(p.join(root, 'lib', 'src')).createSync(recursive: true);
        File(p.join(root, 'lib', 'good.dart'))
            .writeAsStringSync('int one() => 1;\n');
        final bad = File(p.join(root, 'lib', 'src', 'bad.dart'))
          ..writeAsStringSync('int   two( )=>2 ;\n');
        // build_runner's own output is never checked.
        File(p.join(root, 'lib', 'good.g.dart'))
            .writeAsStringSync('int   three( )=>3 ;\n');

        final files = formattedSet(root);
        expect(files, ['lib/good.dart', 'lib/src/bad.dart']);
        final changed = await unformatted(root, files);
        expect(changed, ['lib/src/bad.dart']);
        expect(formatAdvice(changed), contains('lib/src/bad.dart'));

        bad.writeAsStringSync('int two() => 2;\n');
        expect(await unformatted(root, formattedSet(root)), isEmpty);
      },
    );

    test('S05-22 AC7: a badly formatted script under tool/ fails and is '
        'named; once it is formatted the check passes', () async {
      final root = temp.path;
      Directory(p.join(root, 'tool')).createSync(recursive: true);
      File(p.join(root, 'lib', 'good.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('int one() => 1;\n');
      final script = File(p.join(root, 'tool', 'script.dart'))
        ..writeAsStringSync('void main( ){print( 1 ) ;}\n');

      final files = formattedSet(root);
      expect(files, ['lib/good.dart', 'tool/script.dart']);
      final changed = await unformatted(root, files);
      expect(changed, ['tool/script.dart']);
      expect(formatAdvice(changed), contains('tool/script.dart'));

      script.writeAsStringSync('void main() {\n  print(1);\n}\n');
      expect(await unformatted(root, formattedSet(root)), isEmpty);
    });

    test('S04-35 AC11: the generated paths are those build_runner '
        'writes', () {
      for (final path in [
        'lib/core/data/database.g.dart',
        'lib/core/data/database.steps.dart',
        'test/drift/app_database/generated/schema_v1.dart',
      ]) {
        expect(isGenerated(path), isTrue, reason: path);
      }
      for (final path in [
        'lib/core/domain/map/symbol_library_data.dart',
        'test/drift/app_database/migration_test.dart',
        'lib/core/data/database.dart',
      ]) {
        expect(isGenerated(path), isFalse, reason: path);
      }
    });
  });
}
