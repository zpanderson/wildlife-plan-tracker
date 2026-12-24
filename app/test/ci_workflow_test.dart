// S05-22 (unit): the CI workflow, read as text, since a run needs GitHub.
// D07-7: the Android emulator's report check. S14-7: its text recognizer's.
// AC2: both zones in full, each as three shards from tool/test_shards.dart,
// as parallel jobs beside the build job, and release-build waiting for all
// of them. AC3: which runs a newer push cancels. AC4: the planning
// documents a push may change without starting a run, and the files
// outside app/ that the tests and CI read, none of them filtered.
// test/release_signing_qa_test.dart keeps the release jobs' checks.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _workflowPath = '../.github/workflows/ci.yml';

/// The text of [job] in [workflow]: from its `  <job>:` line to the next
/// job at the same indent, or the end.
String _job(String workflow, String job) {
  final start = workflow.indexOf('\n  $job:\n');
  expect(start, isNonNegative, reason: 'job $job');
  final rest = workflow.substring(start + 1);
  final next = RegExp(r'\n  [a-z][a-z-]*:\n').firstMatch(rest.substring(1));
  return next == null ? rest : rest.substring(0, next.start + 1);
}

/// The ids of the workflow's jobs, in order.
List<String> _jobIds(String workflow) {
  final jobs = workflow.substring(workflow.indexOf('\njobs:\n'));
  return [
    for (final m in RegExp(
      r'^  ([a-z][a-z-]*):$',
      multiLine: true,
    ).allMatches(jobs))
      m[1]!,
  ];
}

/// The steps of [jobText], each from its `- name:` line to the next.
List<String> _steps(String jobText) => [
  for (final part in jobText.split(RegExp(r'\n      - name: ')).skip(1)) part,
];

/// The text before `jobs:`: the triggers, permissions, env and concurrency.
String _top(String workflow) =>
    workflow.substring(0, workflow.indexOf('\njobs:'));

/// The push trigger's `paths-ignore` patterns.
List<String> _pathsIgnore(String workflow) {
  final top = _top(workflow);
  final start = top.indexOf('\n    paths-ignore:\n');
  expect(start, isNonNegative, reason: 'push has paths-ignore');
  final lines = top
      .substring(start + '\n    paths-ignore:\n'.length)
      .split('\n');
  return [
    for (final line in lines.takeWhile((l) => l.startsWith('      - ')))
      line.substring('      - '.length).replaceAll("'", ''),
  ];
}

/// GitHub's filter pattern [pattern] as a regular expression: `*` is any
/// characters but `/`, `**` any characters. Patterns using the rest of
/// GitHub's syntax (`?`, `+`, `[]`, `!`) fail, so this stays faithful.
RegExp _filter(String pattern) {
  expect(pattern, isNot(matches(RegExp(r'[?+\[\]!]'))), reason: pattern);
  final out = StringBuffer('^');
  for (var i = 0; i < pattern.length; i++) {
    if (pattern.startsWith('**', i)) {
      out.write('.*');
      i++;
    } else if (pattern[i] == '*') {
      out.write('[^/]*');
    } else {
      out.write(RegExp.escape(pattern[i]));
    }
  }
  out.write(r'$');
  return RegExp(out.toString());
}

bool _ignored(List<String> patterns, String path) =>
    patterns.any((pattern) => _filter(pattern).hasMatch(path));

/// Every file outside app/ named by a `'../…'` path in the Dart files
/// under [folders] (relative to app/) and in the workflow, as paths
/// relative to the repository; a folder counts as every file in it, and a
/// path that doesn't exist counts as itself. [roots] gets the paths as
/// named.
Set<String> _outsideReads(List<String> folders, {Set<String>? roots}) {
  final app = Directory.current.absolute.path;
  final repo = p.normalize(p.join(app, '..'));
  final sources = <File>[
    for (final folder in folders)
      for (final entity in Directory(folder).listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart')) entity,
    File(_workflowPath),
  ];
  final named = RegExp(r'''['"]\.\./([^'"$\s]*)''');
  final files = <String>{};
  for (final source in sources) {
    for (final m in named.allMatches(source.readAsStringSync())) {
      final path = p.normalize(p.join(repo, m[1]!));
      if (!p.isWithin(repo, path) || p.equals(path, app)) continue;
      if (p.isWithin(app, path)) continue;
      final relative = p.posix.joinAll(p.split(p.relative(path, from: repo)));
      if (FileSystemEntity.isDirectorySync(path)) {
        roots?.add('$relative/');
        for (final entity in Directory(path).listSync(recursive: true)) {
          if (entity is File) {
            files.add(
              p.posix.joinAll(p.split(p.relative(entity.path, from: repo))),
            );
          }
        }
      } else {
        // A file, or one a test checks is absent: adding it must start a
        // run too.
        roots?.add(relative);
        files.add(relative);
      }
    }
  }
  return files;
}

void main() {
  final workflow = File(_workflowPath).readAsStringSync();

  group('S05-22 AC2: the test jobs', () {
    test('S05-22 AC2: the jobs are build, the test shards, the slowest '
        "files, D07-7's Android emulator check, release-build and release", () {
      expect(_jobIds(workflow), [
        'build',
        'test',
        'test-timings',
        'android-report',
        'release-build',
        'release',
      ]);
    });

    test('S05-22 AC2: both zones in full, UTC and America/Chicago, each as '
        'three shards, every shard run to the end', () {
      final test = _job(workflow, 'test');
      expect(
        test,
        contains(
          '    name: Test in \${{ matrix.zone.name }}, shard '
          '\${{ matrix.shard }} of 3\n',
        ),
      );
      expect(
        test,
        contains(
          '        zone:\n'
          '          - id: utc\n'
          '            name: UTC\n'
          '            tz: UTC\n'
          '          - id: central\n'
          '            name: Central time\n'
          '            tz: America/Chicago\n',
        ),
      );
      expect(test, contains('        shard: [1, 2, 3]\n'));
      expect(test, contains('      fail-fast: false\n'));
      expect(test, isNot(contains('continue-on-error')));
      expect(
        test.substring(0, test.indexOf('\n    steps:\n')),
        isNot(contains('if:')),
        reason: 'every run tests',
      );

      final steps = _steps(test);
      final run = steps.singleWhere((s) => s.startsWith('Test\n'));
      expect(run, contains(r'TZ: ${{ matrix.zone.tz }}'));
      expect(run, contains(r'SHARD: ${{ matrix.shard }}'));
      // The same script the agents run, with as many shards as the matrix.
      expect(
        run,
        contains(
          'run: dart run tool/test_shards.dart --shard "\$SHARD" --of 3 '
          '--run -- --file-reporter "json:\$REPORT"',
        ),
      );
      // Nothing else in the workflow runs the tests. D07-7's emulator job
      // runs integration_test/ alone, which the shards never hold.
      expect(
        RegExp(r'flutter test\b(?! integration_test/)').allMatches(workflow),
        isEmpty,
        reason: 'flutter test runs only through tool/test_shards.dart',
      );
      expect(
        [
          for (final match in RegExp(
            r'flutter test (integration_test/\S+)',
          ).allMatches(workflow))
            match[1],
        ],
        [
          'integration_test/report_build_test.dart',
          'integration_test/text_recognition_test.dart',
        ],
      );
      expect(
        'tool/test_shards.dart --shard'.allMatches(workflow),
        hasLength(1),
      );
    });

    test('S05-22 AC2: analyze, the generated-code check and the debug APK '
        'run in the build job, beside the shards; neither waits', () {
      final build = _job(workflow, 'build');
      expect(build, contains('    name: Analyze and build debug APK\n'));
      final names = [for (final step in _steps(build)) step.split('\n').first];
      for (final name in [
        'Check the release version',
        'Generate code',
        'Check committed generated code is up to date',
        'Analyze',
        'Build debug APK',
        "Check the debug APK's application id and label",
        "Check the debug APK's signature",
        'Upload debug APK',
      ]) {
        expect(names, contains(name));
      }
      expect(names, isNot(contains('Test')));
      expect(names, isNot(contains('Test in Central time')));
      expect(build, isNot(contains('needs:')));
      expect(_job(workflow, 'test'), isNot(contains('needs:')));
    });

    test('S05-22 AC2: release-build waits for the build job and every '
        'shard; release for both; nothing waits for the slowest files', () {
      expect(
        _job(workflow, 'release-build'),
        contains('    needs: [build, test]\n'),
      );
      expect(
        _job(workflow, 'release'),
        contains('    needs: [build, release-build]\n'),
      );
      expect('test-timings'.allMatches(workflow), hasLength(1));
    });

    test('S05-22 AC2: the test jobs read no secret, may only read, and '
        'paste no input into a script', () {
      for (final job in ['test', 'test-timings']) {
        final text = _job(workflow, job);
        expect(text, isNot(contains('secrets.')), reason: job);
        expect(text, contains('permissions:\n      contents: read'));
        expect(text, isNot(contains('contents: write')), reason: job);
        for (final step in _steps(text)) {
          final run = step.indexOf('run: ');
          if (run < 0) continue;
          expect(step.substring(run), isNot(contains(r'${{')), reason: job);
        }
      }
    });

    test('S05-22 AC5: each shard keeps its JSON report as an artifact, even '
        'when a test fails, and the slowest files are printed for each '
        'zone, even when a shard failed', () {
      final upload = _steps(_job(workflow, 'test'))
          .singleWhere((s) => s.startsWith('Upload the test report'));
      expect(upload, contains('if: always()'));
      expect(upload, contains('uses: actions/upload-artifact@v4'));
      expect(
        upload,
        contains(
          r'name: test-report-${{ matrix.zone.id }}-${{ matrix.shard }}',
        ),
      );
      expect(upload, contains('path: app/build/test-reports/'));
      expect(
        _job(workflow, 'test'),
        contains(
          r'REPORT: build/test-reports/${{ matrix.zone.id }}-'
          r'${{ matrix.shard }}.json',
        ),
      );

      final timings = _job(workflow, 'test-timings');
      expect(timings, contains('    if: success() || failure()\n'));
      expect(timings, contains('needs: test'));
      final steps = _steps(timings);
      final download = steps.singleWhere(
        (s) => s.startsWith('Download the test reports'),
      );
      expect(download, contains('uses: actions/download-artifact@v4'));
      expect(download, contains('pattern: test-report-*'));
      expect(download, contains('merge-multiple: true'));
      final print = steps.singleWhere(
        (s) => s.startsWith('Print the 20 slowest test files'),
      );
      expect(print, contains('for zone in utc central; do'));
      expect(
        print,
        contains(
          'dart run tool/test_shards.dart --slowest 20 '
          'build/test-reports/"\$zone"-*.json',
        ),
      );
      expect(print, contains(r'tee -a "$GITHUB_STEP_SUMMARY"'));
    });

    test('S05-22 AC2: every action is one the workflow already used, or an '
        'official actions/* one at a pinned major version', () {
      final uses = {
        for (final m in RegExp(r'uses: (\S+)').allMatches(workflow)) m[1]!,
      };
      for (final use in uses) {
        final name = use.split('@').first;
        expect(
          [
            'actions/checkout',
            'actions/setup-java',
            'actions/upload-artifact',
            'actions/download-artifact',
            'subosito/flutter-action',
            'softprops/action-gh-release',
            // D07-7's emulator, pinned to its v2.38.0 commit.
            'reactivecircus/android-emulator-runner',
          ],
          contains(name),
          reason: use,
        );
        expect(
          use,
          matches(RegExp(r'@(v\d+|[0-9a-f]{40})$')),
          reason: '$use is pinned',
        );
      }
      // The shards set up the same Flutter as the build job.
      for (final job in ['build', 'test', 'test-timings', 'android-report']) {
        expect(
          _job(workflow, job),
          contains(
            '        uses: subosito/flutter-action@v2\n'
            '        with:\n'
            '          channel: stable\n'
            '          flutter-version: 3.50.1\n',
          ),
          reason: job,
        );
      }
    });
  });

  group("D07-7: the Android emulator's report check", () {
    test('D07-7: android-report runs the report build test on an x86_64 '
        'emulator, on branch pushes and pull requests only, within 40 '
        'minutes; it reads no secret, may only read, pastes no input into a '
        'script, waits for nothing, and no release job waits for it', () {
      final job = _job(workflow, 'android-report');
      expect(
        job,
        contains(
          "    if: github.event_name == 'pull_request' || "
          "(github.event_name == 'push' && "
          "startsWith(github.ref, 'refs/heads/'))\n",
        ),
      );
      expect(job, contains('    timeout-minutes: 40\n'));
      expect(job, contains('permissions:\n      contents: read'));
      expect(job, isNot(contains('secrets.')));
      expect(job, isNot(contains('needs:')));
      for (final step in _steps(job)) {
        final run = step.indexOf('run: ');
        if (run < 0) continue;
        expect(step.substring(run), isNot(contains(r'${{')));
      }
      expect(
        job,
        contains(
          'uses: reactivecircus/android-emulator-runner@'
          'a421e43855164a8197daf9d8d40fe71c6996bb0d # v2.38.0\n',
        ),
      );
      expect(job, contains('          arch: x86_64\n'));
      expect(job, contains('          working-directory: app\n'));
      expect(
        job,
        contains(
          '          script: bash ../tool/ci/retry_start.sh flutter test '
          'integration_test/report_build_test.dart -d emulator-5554',
        ),
      );
      expect(
        File('integration_test/report_build_test.dart').existsSync(),
        isTrue,
      );
      for (final release in ['release-build', 'release']) {
        expect(
          _job(workflow, release),
          isNot(contains('android-report')),
          reason: release,
        );
      }
    });
  });

  group('S14-8: an emulator test that never started runs again', () {
    /// The exit code and how often a command ran that prints [says] and
    /// fails [failing] times before it works.
    Future<(int, int)> tried(String says, {int failing = 1}) async {
      final dir = Directory.systemTemp.createTempSync('retry_start');
      addTearDown(() => dir.deleteSync(recursive: true));
      final runs = File('${dir.path}/runs');
      final result = await Process.run(
        'bash',
        [
          '../tool/ci/retry_start.sh',
          'bash',
          '-c',
          'echo run >> "\$0"; [ \$(wc -l < "\$0") -gt \$2 ] && exit 0; '
              'echo "\$1"; exit 1',
          runs.path,
          says,
          '$failing',
        ],
        environment: {'RETRY_WAIT': '0'},
      );
      return (result.exitCode, runs.readAsLinesSync().length);
    }

    test(
      'S14-8: only when Flutter lost the app before the first test',
      () async {
        for (final lost in [
          'Failed to start Dart Development Service',
          "Instance of 'VmServiceDisappearedException'",
          'getVersion: (-32000) Service connection disposed',
        ]) {
          expect(await tried('  Failed to load "/a_test.dart": $lost'), (0, 2));
        }
        const lost =
            '  Failed to load "/a_test.dart": Failed to start Dart '
            'Development Service';
        expect(await tried(lost, failing: 2), (0, 3));
        expect(await tried(lost, failing: 9), (1, 3));
        expect(await tried('00:04 +0 -1: Some tests failed.'), (1, 1));
        expect(await tried('  Failed to load "/a_test.dart": no such'), (1, 1));
      },
    );
  });

  group("S14-7: the emulator job's text recognizer check", () {
    late final steps = _steps(_job(workflow, 'android-report'));
    String step(String name) => steps.singleWhere((s) => s.startsWith(name));

    test('S14-7: the recognizer has steps of its own after the report, which '
        "run whatever the report's gave, and neither can use up the other's "
        'time', () {
      const names = [
        'Build a report on the emulator\n',
        "Build the text recognizer's test APK\n",
        'Recognize a drawn page on the emulator\n',
        "Build the release app's code with R8\n",
      ];
      final places = [for (final name in names) steps.indexOf(step(name))];
      expect(places, [...places]..sort());
      for (final name in names.skip(1)) {
        expect(step(name), contains('        if: success() || failure()\n'));
      }
      // The report's steps don't know of the recognizer's.
      expect(step(names.first), isNot(contains('if:')));
      expect(step(names.first), isNot(contains('text_recognition')));
      for (final name in [names[0], names[2]]) {
        expect(step(name), matches(RegExp(r'timeout-minutes: \d+\n')));
      }
      expect(_job(workflow, 'android-report'), isNot(contains('continue-on')));
      expect(
        File('integration_test/text_recognition_test.dart').existsSync(),
        isTrue,
      );
    });

    test('S14-7: the release code is built with R8 and no signing key', () {
      final build = step("Build the release app's code with R8");
      expect(build, contains('run: flutter build apk --release '));
      expect(build, isNot(contains('WPT_RELEASE')));
    });
  });

  group('S05-22 AC3: canceled runs', () {
    test('S05-22 AC3: a push to a branch other than main shares its '
        "branch's group and cancels its run in progress; main, tags, the "
        'Release button and pull requests each get a group of their own', () {
      final top = _top(workflow);
      final start = top.indexOf('\nconcurrency:\n');
      expect(start, isNonNegative);
      final block = top.substring(start + 1);
      final group = RegExp(r'  group: >-\n((?:    .*\n)+)')
          .firstMatch(block)![1]!
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      expect(
        group,
        "\${{ github.event_name == 'push' && "
        "startsWith(github.ref, 'refs/heads/') && "
        "github.ref != 'refs/heads/main' && format('ci-{0}', github.ref) || "
        "format('ci-run-{0}', github.run_id) }}",
      );
      expect(block, contains('\n  cancel-in-progress: true\n'));
      // One workflow-wide group; no job sets its own.
      expect('concurrency:'.allMatches(workflow), hasLength(1));
    });
  });

  group('S05-22 AC4: the path filter', () {
    test('S05-22 AC4: a push changing only docs/backlog/, docs/qa/ or '
        'docs/design/*.md starts no run; the filter is on push only', () {
      final patterns = _pathsIgnore(workflow);
      expect(patterns, ['docs/backlog/**', 'docs/qa/**', 'docs/design/*.md']);
      expect('paths-ignore:'.allMatches(workflow), hasLength(1));
      expect(RegExp(r'\n\s+paths:').allMatches(workflow), isEmpty);
      final top = _top(workflow);
      // Under push, before pull_request and the Release button.
      expect(
        top.indexOf('paths-ignore:'),
        allOf(
          greaterThan(top.indexOf('  push:\n')),
          lessThan(top.indexOf('  pull_request:')),
        ),
      );
      for (final path in [
        'docs/backlog/sprint-05.md',
        'docs/qa/sprint-05-report.md',
        'docs/qa/evidence/round-1/shot.png',
        'docs/design/review-v0.4.0.md',
        'docs/design/decisions.md',
      ]) {
        expect(_ignored(patterns, path), isTrue, reason: path);
      }
      for (final path in [
        'docs/design/data/texas-counties-census-500k.json',
        'docs/design/data/notes.md',
        'docs/design/map-symbol-library.json',
        'docs/releases/v0.5.0.md',
        'docs/release-signing.md',
        'docs/releasing.md',
        'docs/requirements.md',
        'docs/catalog/practices-review.md',
        'app/lib/main.dart',
        'app/test/ci_workflow_test.dart',
        '.github/workflows/ci.yml',
        'tool/ecoregions/ecoregions.csv',
        'CLAUDE.md',
      ]) {
        expect(_ignored(patterns, path), isFalse, reason: path);
      }
    });

    test('S05-22 AC4: no file outside app/ that a test, a tool script or '
        'the workflow reads is filtered, and the list is the one the story '
        'gives', () {
      final roots = <String>{};
      final reads = _outsideReads(['test', 'tool'], roots: roots);
      expect(
        roots,
        containsAll([
          '.github/',
          '.github/workflows/ci.yml',
          'docs/catalog/practices-review.md',
          'docs/design/data/texas-counties-census-500k.json',
          'docs/design/data/texas-counties-natural-earth-10m.json',
          'docs/design/data/texas-outline-natural-earth-50m.json',
          'docs/design/map-symbol-library.json',
          'docs/release-signing.md',
          'docs/releases/',
          'tool/ecoregions/',
        ]),
        reason: 'read outside app/: ${roots.toList()..sort()}',
      );
      final patterns = _pathsIgnore(workflow);
      final filtered = [
        for (final path in reads)
          if (_ignored(patterns, path)) path,
      ];
      expect(
        filtered,
        isEmpty,
        reason:
            'read, yet a push changing it is '
            'filtered out',
      );
      expect(reads, contains('.github/workflows/ci.yml'));
      expect(reads, contains('docs/release-signing.md'));
      expect(reads.where((r) => r.startsWith('tool/ecoregions/')), isNotEmpty);
    });
  });
}
