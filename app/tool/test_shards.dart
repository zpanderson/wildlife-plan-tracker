// Splits the test files into shards by file list, runs one shard, and
// reports the slowest test files from `flutter test`'s JSON reports
// (S05-22; review-v0.4.0 R6; T4).
//
// `flutter test --total-shards` cuts each file's tests into shards, so every
// shard still loads every file, and loading is about half the time. This
// splits the list of files instead: the sorted `test/**/*_test.dart` files,
// file i (from 0) going to shard (i mod N) + 1, so every file is in exactly
// one shard. CI and the agents use this same script.
//
// Run it from app/:
//
//   dart run tool/test_shards.dart --shard 2 --of 3
//       Prints shard 2 of 3's files, one per line.
//   dart run tool/test_shards.dart --shard 2 --of 3 --run [-- <args>]
//       Runs `flutter test <args> <shard 2's files>`, with its exit code.
//   dart run tool/test_shards.dart --slowest 20 <report.json>...
//       Prints the 20 slowest files of the JSON reports (written with
//       `flutter test --file-reporter json:<path>`).
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// How to run the script, printed on a usage error.
const testShardsUsage = '''
Usage, from app/:
  dart run tool/test_shards.dart --shard <k> --of <n>
      Prints shard k of n's test files, one per line.
  dart run tool/test_shards.dart --shard <k> --of <n> --run [-- <args>]
      Runs `flutter test <args>` on shard k of n's files.
  dart run tool/test_shards.dart --slowest <count> <report.json>...
      Prints the slowest test files of flutter test's JSON reports.''';

/// Every `*_test.dart` file under `test/` of the package at [root], as
/// `/`-separated paths relative to [root], sorted.
List<String> listTestFiles(String root) {
  final folder = Directory(p.join(root, 'test'));
  if (!folder.existsSync()) return [];
  return [
    for (final entity in folder.listSync(recursive: true))
      if (entity is File && entity.path.endsWith('_test.dart'))
        p.posix.joinAll(p.split(p.relative(entity.path, from: root))),
  ]..sort();
}

/// [files] split into [count] shards: the sorted files, the file at index
/// i going to shard i mod [count]. Every file is in exactly one shard, each
/// shard keeps the sorted order, and the sizes differ by at most one.
List<List<String>> splitIntoShards(List<String> files, int count) {
  if (count < 1) {
    throw ArgumentError.value(count, 'count', 'must be at least 1');
  }
  final sorted = [...files]..sort();
  final shards = [for (var i = 0; i < count; i++) <String>[]];
  for (var i = 0; i < sorted.length; i++) {
    shards[i % count].add(sorted[i]);
  }
  return shards;
}

/// The files of shard [shard] (from 1) of [count].
List<String> shardFiles(List<String> files, int shard, int count) {
  if (shard < 1 || shard > count) {
    throw ArgumentError.value(shard, 'shard', 'must be from 1 to $count');
  }
  return splitIntoShards(files, count)[shard - 1];
}

/// One test file's time in a JSON report.
class FileTiming {
  const FileTiming(this.path, this.duration, this.tests);

  /// The file, as the report names it (relative to the package when it
  /// was under it).
  final String path;

  /// From the file's first test starting (its loading included) to its
  /// last test done.
  final Duration duration;

  /// The tests the file ran, its loading not counted.
  final int tests;
}

/// The time of each test file in a JSON report, given as its lines
/// ([reportLines], one event per line, as `--file-reporter json:` writes
/// them). Paths under [root] are made relative to it. Lines that aren't
/// events are skipped.
List<FileTiming> fileTimings(Iterable<String> reportLines, {String? root}) {
  final suitePaths = <int, String>{};
  final suiteOfTest = <int, int>{};
  final starts = <int, int>{};
  final ends = <int, int>{};
  final counts = <int, int>{};
  for (final line in reportLines) {
    final Object? event;
    try {
      event = jsonDecode(line);
    } on FormatException {
      continue;
    }
    if (event is! Map<String, Object?>) continue;
    final time = event['time'];
    switch (event['type']) {
      case 'suite':
        final suite = event['suite'];
        if (suite is Map<String, Object?> &&
            suite['id'] is int &&
            suite['path'] is String) {
          suitePaths[suite['id']! as int] = suite['path']! as String;
        }
      case 'testStart':
        final test = event['test'];
        if (test is Map<String, Object?> &&
            test['id'] is int &&
            test['suiteID'] is int &&
            time is int) {
          final suite = test['suiteID']! as int;
          suiteOfTest[test['id']! as int] = suite;
          final start = starts[suite];
          if (start == null || time < start) starts[suite] = time;
        }
      case 'testDone':
        final suite = suiteOfTest[event['testID']];
        if (suite == null || time is! int) continue;
        final end = ends[suite];
        if (end == null || time > end) ends[suite] = time;
        if (event['hidden'] != true) {
          counts[suite] = (counts[suite] ?? 0) + 1;
        }
    }
  }
  return [
    for (final MapEntry(key: suite, value: path) in suitePaths.entries)
      if (starts[suite] != null && ends[suite] != null)
        FileTiming(
          _relative(path, root),
          Duration(milliseconds: ends[suite]! - starts[suite]!),
          counts[suite] ?? 0,
        ),
  ];
}

String _relative(String path, String? root) {
  if (root == null || !p.isAbsolute(path) || !p.isWithin(root, path)) {
    return path;
  }
  return p.posix.joinAll(p.split(p.relative(path, from: root)));
}

/// The [count] slowest of [timings], slowest first (ties by path).
List<FileTiming> slowestFiles(Iterable<FileTiming> timings, int count) {
  final sorted = [...timings]
    ..sort((a, b) {
      final byTime = b.duration.compareTo(a.duration);
      return byTime != 0 ? byTime : a.path.compareTo(b.path);
    });
  return sorted.take(count).toList();
}

/// [slowest] as a Markdown table, for the log and the run's summary.
String slowestTable(List<FileTiming> slowest) {
  final out = StringBuffer()
    ..writeln('| # | Seconds | Tests | File |')
    ..writeln('| ---: | ---: | ---: | --- |');
  for (var i = 0; i < slowest.length; i++) {
    final timing = slowest[i];
    final seconds = (timing.duration.inMilliseconds / 1000).toStringAsFixed(1);
    out.writeln('| ${i + 1} | $seconds | ${timing.tests} | `${timing.path}` |');
  }
  return out.toString();
}

/// The command line's request.
sealed class ShardsRequest {
  const ShardsRequest();
}

/// `--shard <k> --of <n>`, with `--run` and the arguments after `--`.
class ShardRequest extends ShardsRequest {
  const ShardRequest(this.shard, this.count, {this.run = false, this.args});

  final int shard;
  final int count;
  final bool run;

  /// The arguments for `flutter test`, before the files.
  final List<String>? args;
}

/// `--slowest <count> <report.json>...`.
class SlowestRequest extends ShardsRequest {
  const SlowestRequest(this.count, this.reports);

  final int count;
  final List<String> reports;
}

/// [args] read as a request. Throws a [FormatException] naming what is
/// wrong.
ShardsRequest parseShardsArgs(List<String> args) {
  final dashes = args.indexOf('--');
  final own = dashes < 0 ? args : args.sublist(0, dashes);
  final passed = dashes < 0 ? <String>[] : args.sublist(dashes + 1);
  int? shard;
  int? count;
  int? slowest;
  var run = false;
  final reports = <String>[];
  int number(String flag, int at) {
    if (at + 1 >= own.length) throw FormatException('$flag needs a number');
    final value = int.tryParse(own[at + 1]);
    if (value == null || value < 1) {
      throw FormatException('$flag needs a number from 1, not ${own[at + 1]}');
    }
    return value;
  }

  for (var i = 0; i < own.length; i++) {
    switch (own[i]) {
      case '--shard':
        shard = number('--shard', i);
        i++;
      case '--of':
        count = number('--of', i);
        i++;
      case '--slowest':
        slowest = number('--slowest', i);
        i++;
      case '--run':
        run = true;
      default:
        if (own[i].startsWith('-') || slowest == null) {
          throw FormatException('Unknown argument ${own[i]}');
        }
        reports.add(own[i]);
    }
  }
  if (slowest != null) {
    if (shard != null || count != null || run || dashes >= 0) {
      throw const FormatException('--slowest takes only report files');
    }
    if (reports.isEmpty) {
      throw const FormatException('--slowest needs at least one report');
    }
    return SlowestRequest(slowest, reports);
  }
  if (shard == null || count == null) {
    throw const FormatException('--shard and --of are both needed');
  }
  if (shard > count) {
    throw FormatException('--shard $shard is more than --of $count');
  }
  if (!run && dashes >= 0) {
    throw const FormatException('Arguments after -- need --run');
  }
  return ShardRequest(shard, count, run: run, args: run ? passed : null);
}

Future<void> main(List<String> args) async {
  final ShardsRequest request;
  try {
    request = parseShardsArgs(args);
  } on FormatException catch (error) {
    stderr
      ..writeln(error.message)
      ..writeln(testShardsUsage);
    exitCode = 64;
    return;
  }
  final root = Directory.current.path;
  switch (request) {
    case SlowestRequest(:final count, :final reports):
      final timings = <FileTiming>[];
      for (final report in reports) {
        final file = File(report);
        if (!file.existsSync()) {
          stderr.writeln('No report at $report; skipped.');
          continue;
        }
        timings.addAll(fileTimings(file.readAsLinesSync(), root: root));
      }
      stdout.write(slowestTable(slowestFiles(timings, count)));
    case ShardRequest(:final shard, :final count, :final run, :final args):
      if (!File(p.join(root, 'pubspec.yaml')).existsSync()) {
        stderr.writeln('Run this from app/, where pubspec.yaml is.');
        exitCode = 64;
        return;
      }
      final all = listTestFiles(root);
      final files = shardFiles(all, shard, count);
      if (!run) {
        files.forEach(stdout.writeln);
        stderr.writeln(
          'Shard $shard of $count: ${files.length} of ${all.length} files.',
        );
        return;
      }
      stdout.writeln(
        'Shard $shard of $count: ${files.length} of ${all.length} files.',
      );
      // An empty list would make `flutter test` run every file.
      if (files.isEmpty) return;
      final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';
      final process = await Process.start(
        flutter,
        ['test', ...?args, ...files],
        mode: ProcessStartMode.inheritStdio,
        runInShell: Platform.isWindows,
      );
      exitCode = await process.exitCode;
  }
}
