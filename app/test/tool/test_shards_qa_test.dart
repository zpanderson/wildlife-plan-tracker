// QA's tests of the shard script (`tool/test_shards.dart`, S05-22), filed
// by unit (T1). It runs the script and imports no test file (T2).
//
// QA Sprint 5 round 2 (2026-12-05): `--run` run as a process, from a
// small package of its own, with a stand-in `flutter` first on the PATH
// that records its arguments: an empty shard runs nothing (an empty list
// would make `flutter test` run every file), and a shard's run passes the
// arguments after `--` before its files and exits with flutter's code.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The `dart` to run the script with: `$FLUTTER_ROOT/bin/dart` when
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
  late String package;
  late String log;
  late Map<String, String> environment;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('shards_run_qa_');
    package = p.join(temp.path, 'app');
    log = p.join(temp.path, 'flutter-args.txt');
    File(p.join(package, 'pubspec.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync('name: probe\n');
    for (final name in ['test/a_test.dart', 'test/b/c_test.dart']) {
      File(p.joinAll([package, ...name.split('/')]))
        ..createSync(recursive: true)
        ..writeAsStringSync('void main() {}\n');
    }
    // A stand-in for `flutter`: writes its arguments, one per line, and
    // exits 3.
    final bin = Directory(p.join(temp.path, 'bin'))..createSync();
    final flutter = File(p.join(bin.path, 'flutter'))
      ..writeAsStringSync(
        '#!/bin/sh\nprintf \'%s\\n\' "\$@" > "$log"\nexit 3\n',
      );
    Process.runSync('chmod', ['+x', flutter.path]);
    environment = {'PATH': '${bin.path}:${Platform.environment['PATH'] ?? ''}'};
  });
  tearDown(() => temp.deleteSync(recursive: true));

  ProcessResult runScript(List<String> args) => Process.runSync(
    _dart(),
    [
      '--packages=${p.join(Directory.current.absolute.path, '.dart_tool', 'package_config.json')}',
      p.join(Directory.current.absolute.path, 'tool', 'test_shards.dart'),
      ...args,
    ],
    workingDirectory: package,
    environment: environment,
  );

  group('QA S05-22 AC1 (round 2): --run as a process', () {
    test('QA S05-22 AC1: --run on an empty shard (more shards than files) '
        'says so, runs nothing and exits 0', () {
      final result = runScript(['--shard', '3', '--of', '3', '--run']);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect('${result.stdout}', contains('Shard 3 of 3: 0 of 2 files.'));
      expect(File(log).existsSync(), isFalse, reason: 'flutter never ran');
    }, skip: Platform.isWindows ? 'a POSIX shell stand-in' : null);

    test('QA S05-22 AC1: --run passes the arguments after -- before the '
        "shard's files, and exits with flutter's code", () {
      final result = runScript([
        '--shard',
        '1',
        '--of',
        '2',
        '--run',
        '--',
        '-r',
        'expanded',
      ]);
      expect(result.exitCode, 3, reason: '${result.stderr}');
      expect('${result.stdout}', contains('Shard 1 of 2: 1 of 2 files.'));
      expect(File(log).readAsLinesSync(), [
        'test',
        '-r',
        'expanded',
        'test/a_test.dart',
      ]);
    }, skip: Platform.isWindows ? 'a POSIX shell stand-in' : null);

    test('QA S05-22 AC1: --run from a folder without pubspec.yaml is refused '
        'with exit 64, and runs nothing', () {
      File(p.join(package, 'pubspec.yaml')).deleteSync();
      final result = runScript(['--shard', '1', '--of', '2', '--run']);
      expect(result.exitCode, 64);
      expect('${result.stderr}', contains('Run this from app/'));
      expect(File(log).existsSync(), isFalse);
    }, skip: Platform.isWindows ? 'a POSIX shell stand-in' : null);
  });
}
