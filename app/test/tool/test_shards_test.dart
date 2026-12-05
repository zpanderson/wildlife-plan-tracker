// S05-22 AC1 (unit): tool/test_shards.dart, the split of the test files
// into shards by file list that CI and the agents both run; and AC5's
// slowest files, read from flutter test's JSON reports.
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../tool/test_shards.dart';

/// Checks that [shards] split [files] as AC1 says: every file in exactly
/// one shard, each shard sorted, sizes within one of each other, and the
/// file at index i of the sorted list in shard i mod N.
void expectSplit(List<String> files, List<List<String>> shards, int count) {
  final sorted = [...files]..sort();
  expect(shards, hasLength(count));
  final seen = <String, int>{};
  for (var s = 0; s < count; s++) {
    expect(shards[s], [...shards[s]]..sort(), reason: 'shard ${s + 1} sorted');
    for (final file in shards[s]) {
      expect(seen[file], isNull, reason: '$file in two shards');
      seen[file] = s;
    }
  }
  expect(seen.keys.toSet(), sorted.toSet(), reason: 'every file in a shard');
  expect(seen.length, sorted.length);
  for (var i = 0; i < sorted.length; i++) {
    expect(seen[sorted[i]], i % count, reason: sorted[i]);
  }
  final sizes = [for (final shard in shards) shard.length];
  expect(
    sizes.reduce((a, b) => a > b ? a : b) -
        sizes.reduce((a, b) => a < b ? a : b),
    lessThanOrEqualTo(1),
    reason: 'sizes $sizes',
  );
}

/// The `dart` to run the script with: `$FLUTTER_ROOT/bin/dart` when
/// `FLUTTER_ROOT` is set, else `dart` on the `PATH`.
String _dart() {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final name = Platform.isWindows ? 'dart.bat' : 'dart';
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    final dart = p.join(flutterRoot, 'bin', name);
    if (File(dart).existsSync()) return dart;
  }
  return name;
}

/// One JSON reporter event per line, as `--file-reporter json:` writes.
String _event(Map<String, Object?> event) => jsonEncode(event);

void main() {
  group('S05-22 AC1: the split', () {
    test('S05-22 AC1: the real test files split into N shards for N from '
        '1 to 8, every file in exactly one', () {
      final files = listTestFiles(Directory.current.path);
      expect(files.length, greaterThan(600));
      for (var count = 1; count <= 8; count++) {
        final shards = splitIntoShards(files, count);
        expectSplit(files, shards, count);
        for (var shard = 1; shard <= count; shard++) {
          expect(
            shardFiles(files, shard, count),
            shards[shard - 1],
            reason: 'shard $shard of $count',
          );
        }
      }
      // One shard is the whole suite.
      expect(shardFiles(files, 1, 1), files);
    });

    test('S05-22 AC1: any list from 0 to 20 files splits into N shards for '
        'N from 1 to 8, unsorted input included', () {
      for (var size = 0; size <= 20; size++) {
        final files = [
          for (var i = size; i > 0; i--)
            'test/f${i.toString().padLeft(2, '0')}_test.dart',
        ];
        for (var count = 1; count <= 8; count++) {
          expectSplit(files, splitIntoShards(files, count), count);
        }
      }
      // More shards than files: the extra shards are empty.
      expect(splitIntoShards(['test/a_test.dart'], 3), [
        ['test/a_test.dart'],
        <String>[],
        <String>[],
      ]);
    });

    test('S05-22 AC1: N below 1 and a shard outside 1 to N are refused', () {
      expect(
        () => splitIntoShards(['test/a_test.dart'], 0),
        throwsArgumentError,
      );
      expect(() => shardFiles(['test/a_test.dart'], 0, 3), throwsArgumentError);
      expect(() => shardFiles(['test/a_test.dart'], 4, 3), throwsArgumentError);
    });

    group('S05-22 AC1: the file list', () {
      late Directory temp;
      setUp(() => temp = Directory.systemTemp.createTempSync('shards_probe_'));
      tearDown(() => temp.deleteSync(recursive: true));

      test('S05-22 AC1: every *_test.dart file under test/, nested ones '
          'included, sorted, as /-separated paths; helpers and files '
          'outside test/ are left out', () {
        final root = temp.path;
        for (final path in [
          'test/b_test.dart',
          'test/a/z_test.dart',
          'test/a/deep/y_test.dart',
          'test/support/helpers.dart',
          'test/a/notes_test.txt',
          'tool/x_test.dart',
          'lib/c_test.dart',
        ]) {
          File(p.joinAll([root, ...path.split('/')]))
            ..createSync(recursive: true)
            ..writeAsStringSync('void main() {}\n');
        }
        expect(listTestFiles(root), [
          'test/a/deep/y_test.dart',
          'test/a/z_test.dart',
          'test/b_test.dart',
        ]);
      });

      test('S05-22 AC1: a package with no test/ folder has no files', () {
        expect(listTestFiles(temp.path), isEmpty);
      });
    });

    test('S05-22 AC1: the real list is every *_test.dart file under test/, '
        'and no helper', () {
      final files = listTestFiles(Directory.current.path);
      final count = Directory('test')
          .listSync(recursive: true)
          .where((e) => e is File && e.path.endsWith('_test.dart'))
          .length;
      expect(files, hasLength(count));
      expect(files, contains('test/tool/test_shards_test.dart'));
      expect(files, contains('test/release_signing_qa_test.dart'));
      expect(files, isNot(contains('test/support/test_app.dart')));
      expect(files.every((f) => f.startsWith('test/')), isTrue);
    });
  });

  group('S05-22 AC1: the command line', () {
    test('S05-22 AC1: --shard and --of, with --run and the arguments '
        'after --', () {
      final list = parseShardsArgs(['--shard', '2', '--of', '3']);
      expect(list, isA<ShardRequest>());
      list as ShardRequest;
      expect(
        [list.shard, list.count, list.run, list.args],
        [2, 3, false, null],
      );

      final run = parseShardsArgs([
        '--of',
        '3',
        '--shard',
        '1',
        '--run',
        '--',
        '-j',
        '4',
        '--file-reporter',
        'json:r.json',
      ]) as ShardRequest;
      expect([run.shard, run.count, run.run], [1, 3, true]);
      expect(run.args, ['-j', '4', '--file-reporter', 'json:r.json']);

      final bare = parseShardsArgs(['--shard', '3', '--of', '3', '--run']);
      expect((bare as ShardRequest).args, isEmpty);
    });

    test('S05-22 AC5: --slowest with report files', () {
      final request = parseShardsArgs(['--slowest', '20', 'a.json', 'b.json']);
      expect(request, isA<SlowestRequest>());
      request as SlowestRequest;
      expect(request.count, 20);
      expect(request.reports, ['a.json', 'b.json']);
    });

    test('S05-22 AC1: wrong arguments are refused, each with its reason', () {
      for (final args in [
        <String>[],
        ['--shard', '1'],
        ['--of', '3'],
        ['--shard', '4', '--of', '3'],
        ['--shard', '0', '--of', '3'],
        ['--shard', 'two', '--of', '3'],
        ['--shard', '1', '--of'],
        ['--shard', '1', '--of', '3', '--', '-j', '4'],
        ['--shard', '1', '--of', '3', 'test/a_test.dart'],
        ['--shard', '1', '--of', '3', '--total-shards'],
        ['--slowest', '20'],
        ['--slowest', '20', '--shard', '1', '--of', '3', 'a.json'],
        ['--slowest', '20', 'a.json', '--run'],
      ]) {
        expect(
          () => parseShardsArgs(args),
          throwsA(isA<FormatException>()),
          reason: '$args',
        );
      }
    });

    test('S05-22 AC1: `dart run tool/test_shards.dart --shard 2 --of 3` '
        "prints shard 2's files, one per line, and a usage error exits 64", () {
      final result = Process.runSync(_dart(), [
        'run',
        'tool/test_shards.dart',
        '--shard',
        '2',
        '--of',
        '3',
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final printed = [
        for (final line in const LineSplitter().convert('${result.stdout}'))
          if (line.startsWith('test/')) line,
      ];
      final files = listTestFiles(Directory.current.path);
      expect(printed, shardFiles(files, 2, 3));
      expect(
        '${result.stderr}',
        contains('Shard 2 of 3: ${printed.length} of ${files.length} files.'),
      );

      final wrong = Process.runSync(_dart(), [
        'run',
        'tool/test_shards.dart',
        '--shard',
        '4',
        '--of',
        '3',
      ]);
      expect(wrong.exitCode, 64);
      expect('${wrong.stderr}', contains('--shard 4 is more than --of 3'));
      expect('${wrong.stderr}', contains('Usage, from app/:'));
    });
  });

  group('S05-22 AC5: the slowest files', () {
    const root = '/work/app';
    final report = [
      _event({'protocolVersion': '0.1.1', 'type': 'start', 'time': 0}),
      _event({
        'suite': {'id': 0, 'platform': 'vm', 'path': '$root/test/a_test.dart'},
        'type': 'suite',
        'time': 0,
      }),
      _event({
        'test': {'id': 1, 'name': 'loading a', 'suiteID': 0},
        'type': 'testStart',
        'time': 10,
      }),
      _event({
        'suite': {'id': 2, 'platform': 'vm', 'path': 'test/b_test.dart'},
        'type': 'suite',
        'time': 12,
      }),
      _event({
        'test': {'id': 3, 'name': 'loading b', 'suiteID': 2},
        'type': 'testStart',
        'time': 12,
      }),
      _event({
        'testID': 1,
        'result': 'success',
        'hidden': true,
        'type': 'testDone',
        'time': 2010,
      }),
      _event({
        'test': {'id': 4, 'name': 'a one', 'suiteID': 0},
        'type': 'testStart',
        'time': 2011,
      }),
      _event({
        'testID': 4,
        'result': 'success',
        'hidden': false,
        'type': 'testDone',
        'time': 2500,
      }),
      'not an event',
      '[1, 2]',
      _event({
        'test': {'id': 5, 'name': 'a two', 'suiteID': 0},
        'type': 'testStart',
        'time': 2501,
      }),
      _event({
        'testID': 5,
        'result': 'failure',
        'hidden': false,
        'type': 'testDone',
        'time': 4010,
      }),
      _event({
        'testID': 3,
        'result': 'success',
        'hidden': true,
        'type': 'testDone',
        'time': 1012,
      }),
      _event({
        'test': {'id': 6, 'name': 'b one', 'suiteID': 2},
        'type': 'testStart',
        'time': 1013,
      }),
      _event({
        'testID': 6,
        'result': 'success',
        'hidden': false,
        'type': 'testDone',
        'time': 1512,
      }),
      // A file that never started a test isn't timed.
      _event({
        'suite': {'id': 7, 'platform': 'vm', 'path': 'test/c_test.dart'},
        'type': 'suite',
        'time': 13,
      }),
      _event({'success': false, 'type': 'done', 'time': 4100}),
    ];

    test('S05-22 AC5: each file is timed from its loading to its last test, '
        'counting its tests but not its loading', () {
      final timings = {
        for (final t in fileTimings(report, root: root)) t.path: t,
      };
      expect(timings.keys, ['test/a_test.dart', 'test/b_test.dart']);
      expect(
        timings['test/a_test.dart']!.duration,
        const Duration(milliseconds: 4000),
      );
      expect(timings['test/a_test.dart']!.tests, 2);
      expect(
        timings['test/b_test.dart']!.duration,
        const Duration(milliseconds: 1500),
      );
      expect(timings['test/b_test.dart']!.tests, 1);
      // Without the root, a path stays as the report gives it.
      expect(
        fileTimings(report).map((t) => t.path),
        contains('$root/test/a_test.dart'),
      );
    });

    test('S05-22 AC5: the slowest come first, as many as asked, as a '
        'table', () {
      final timings = [
        const FileTiming('test/b_test.dart', Duration(seconds: 2), 3),
        const FileTiming(
          'test/c_test.dart',
          Duration(milliseconds: 59300),
          240,
        ),
        const FileTiming('test/a_test.dart', Duration(seconds: 2), 1),
        const FileTiming('test/d_test.dart', Duration(seconds: 1), 9),
      ];
      final slowest = slowestFiles(timings, 3);
      expect(slowest.map((t) => t.path), [
        'test/c_test.dart',
        'test/a_test.dart',
        'test/b_test.dart',
      ]);
      expect(slowestFiles(timings, 20), hasLength(4));
      expect(
        slowestTable(slowest),
        '| # | Seconds | Tests | File |\n'
        '| ---: | ---: | ---: | --- |\n'
        '| 1 | 59.3 | 240 | `test/c_test.dart` |\n'
        '| 2 | 2.0 | 1 | `test/a_test.dart` |\n'
        '| 3 | 2.0 | 3 | `test/b_test.dart` |\n',
      );
    });
  });
}
