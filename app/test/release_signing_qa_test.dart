// QA, Sprint 2 round 7: S02-20 (signed release APK) and S02-21 (tests in
// Central time), checked by reading the Gradle file, the CI workflow and
// docs/release-signing.md, since the Android SDK isn't in the cloud
// environment. These guard the reviewed structure; the CI runs show it
// works.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

/// The text of [job] in the workflow: from its `  <job>:` line to the next
/// job at the same indent, or the end.
String _job(String workflow, String job) {
  final start = workflow.indexOf('\n  $job:\n');
  expect(start, isNonNegative, reason: 'job $job');
  final rest = workflow.substring(start + 1);
  final next = RegExp(r'\n  [a-z][a-z-]*:\n').firstMatch(rest.substring(1));
  return next == null ? rest : rest.substring(0, next.start + 1);
}

/// The steps of [jobText], each from its `- name:` line to the next.
List<String> _steps(String jobText) => [
  for (final part in jobText.split(RegExp(r'\n      - name: ')).skip(1)) part,
];

void main() {
  final workflow = _read('../.github/workflows/ci.yml');
  final gradle = _read('android/app/build.gradle.kts');

  group('QA S02-20: the workflow', () {
    test('QA S02-20 AC4: the build job reads no secret; release-build is '
        'the only job that does', () {
      expect(_job(workflow, 'build'), isNot(contains('secrets.')));
      expect(_job(workflow, 'release'), isNot(contains('secrets.')));
      expect(_job(workflow, 'release-build'), contains('secrets.'));
    });

    test('QA S02-20 AC2: least privilege: read-only by default, and only '
        'release may write', () {
      final top = workflow.substring(0, workflow.indexOf('\njobs:'));
      expect(top, contains('permissions:\n  contents: read'));
      for (final job in ['build', 'release-build']) {
        final text = _job(workflow, job);
        expect(text, contains('permissions:\n      contents: read'));
        expect(text, isNot(contains('contents: write')), reason: job);
      }
      expect(
        _job(workflow, 'release'),
        contains('permissions:\n      contents: write'),
      );
      expect('contents: write'.allMatches(workflow), hasLength(1));
    });

    // Changed on 2026-11-30 for the owner's "Release" button: the release
    // jobs also run for a workflow_dispatch, which the build job limits to
    // `main` with a checked version (see the button's test below).
    // Changed on 2026-12-05 for S05-22 AC2: the tests left the build job
    // for the `test` job's shards, so release-build waits for both.
    test('QA S02-20 AC2 AC3: release-build and release run only for v* tag '
        'pushes or the Release button, after build and every test shard; '
        'release also after release-build', () {
      const tagOnly =
          "if: github.event_name == 'workflow_dispatch' || "
          "(github.event_name == 'push' && "
          "startsWith(github.ref, 'refs/tags/v'))";
      expect(_job(workflow, 'release-build'), contains(tagOnly));
      expect(_job(workflow, 'release-build'), contains('needs: [build, test]'));
      expect(_job(workflow, 'release'), contains(tagOnly));
      expect(
        _job(workflow, 'release'),
        contains('needs: [build, release-build]'),
      );
    });

    // Changed on 2026-12-05 for S05-22 AC2: the build job no longer runs
    // the tests (the `test` job's shards do, beside it), so "before the
    // long steps" is now before Java, code generation, analyze and the
    // debug APK; release-build still needs the build job, so nothing is
    // built for release without the check.
    test('Release button: workflow_dispatch takes the version and the move '
        'box; the build job checks the version, branch, notes, app version '
        'and tag before the long steps; the release job tags the built '
        'commit; the typed version reaches scripts only through env', () {
      final top = workflow.substring(0, workflow.indexOf('\njobs:'));
      expect(top, contains('workflow_dispatch:'));
      expect(top, contains('version:'));
      expect(top, contains('move_unreleased_tag:'));
      expect(
        top,
        contains(
          "RELEASE_TAG: \${{ github.event_name == 'workflow_dispatch' && "
          'inputs.version || github.ref_name }}',
        ),
      );
      final buildSteps = _steps(_job(workflow, 'build'));
      final check = buildSteps.indexWhere(
        (s) => s.startsWith('Check the release version'),
      );
      expect(check, isNonNegative);
      for (final long in [
        'Set up Java',
        'Set up Flutter',
        'Generate code',
        'Analyze',
        'Build debug APK',
      ]) {
        final at = buildSteps.indexWhere((s) => s.startsWith('$long\n'));
        expect(at, isNonNegative, reason: long);
        expect(check, lessThan(at), reason: long);
      }
      final checkStep = buildSteps[check];
      expect(checkStep, contains(r'^v[0-9]+\.[0-9]+\.[0-9]+$'));
      expect(checkStep, contains('refs/heads/main'));
      expect(checkStep, contains(r'../docs/releases/$RELEASE_TAG.md'));
      expect(checkStep, contains('pubspec.yaml'));
      expect(checkStep, contains('releases/tags/'));
      final releaseSteps = _steps(_job(workflow, 'release'));
      final tag = releaseSteps.indexWhere(
        (s) => s.startsWith('Tag the release commit'),
      );
      final publish = releaseSteps.indexWhere(
        (s) => s.startsWith('Create GitHub Release'),
      );
      expect(tag, isNonNegative);
      expect(tag, lessThan(publish));
      expect(releaseSteps[tag], contains(r'$GITHUB_SHA'));
      expect(releaseSteps[publish], contains('target_commitish'));
      // v0.3.0's first button run: for a tag that doesn't exist, gh prints
      // the 404's body instead of an empty sha, which read as "a tag at
      // another commit". Both lookups treat only a 404 as "no tag" and stop
      // on any other error; neither swallows the error with `|| true`.
      for (final step in [checkStep, releaseSteps[tag]]) {
        expect(step, contains("--jq '.object.sha'"));
        expect(step, contains("grep -q 'HTTP 404'"));
        expect(step, isNot(contains("--jq '.object.sha' 2>/dev/null")));
        expect(step, isNot(contains('|| true')));
      }
      // v0.3.0's release build: lint for release builds needs Java 21 (it
      // crashed on 17 in image_picker's sources). Both builds use 21.
      for (final job in ['build', 'release-build']) {
        final java = _steps(_job(workflow, job))
            .firstWhere((s) => s.startsWith('Set up Java'));
        expect(java, contains("java-version: '21'"), reason: job);
      }
      // The typed version is never pasted into a script.
      for (final job in ['build', 'release-build', 'release']) {
        for (final step in _steps(_job(workflow, job))) {
          final run = step.indexOf('run: ');
          if (run < 0) continue;
          expect(step.substring(run), isNot(contains('inputs.')), reason: job);
        }
      }
    });

    test('QA S02-20 AC2: every action in release-build and release is pinned '
        'to a full commit SHA, and checkouts keep no credentials', () {
      for (final job in ['release-build', 'release']) {
        final text = _job(workflow, job);
        final uses = RegExp(r'uses: (\S+)').allMatches(text).toList();
        expect(uses, isNotEmpty, reason: job);
        for (final use in uses) {
          expect(
            use[1],
            matches(RegExp(r'^[\w.-]+/[\w.-]+@[0-9a-f]{40}$')),
            reason: '$job: ${use[1]}',
          );
        }
        for (final step in _steps(text)) {
          if (step.contains('actions/checkout@')) {
            expect(step, contains('persist-credentials: false'), reason: job);
          }
        }
      }
    });

    test('QA S02-20 AC2 AC3: the secrets check comes first; the keystore is '
        'decoded under RUNNER_TEMP and deleted in a step that always runs', () {
      final steps = _steps(_job(workflow, 'release-build'));
      expect(steps.first, startsWith('Check the release signing secrets'));
      for (final name in [
        'RELEASE_KEYSTORE_BASE64',
        'RELEASE_KEYSTORE_PASSWORD',
        'RELEASE_KEY_ALIAS',
        'RELEASE_KEY_PASSWORD',
      ]) {
        expect(steps.first, contains(name));
      }
      expect(steps.first, contains('exit 1'));
      // Nothing echoes a secret's value: the check prints names only.
      expect(steps.first, isNot(contains(r'echo "$RELEASE')));

      final decode = steps.singleWhere(
        (s) => s.startsWith('Decode the release keystore'),
      );
      expect(decode, contains(r'"$RUNNER_TEMP/wpt-release.jks"'));
      expect(decode, contains('umask 077'));

      final build = steps.indexWhere((s) => s.startsWith('Build release APK'));
      final verify = steps.indexWhere(
        (s) => s.startsWith("Verify the APK's signature"),
      );
      final delete = steps.indexWhere(
        (s) => s.startsWith('Delete the release keystore'),
      );
      expect(build, greaterThan(0));
      expect(verify, greaterThan(build));
      expect(delete, greaterThan(verify));
      expect(steps[delete], contains('if: always()'));
      expect(steps[delete], contains(r'rm -f "$RUNNER_TEMP/wpt-release.jks"'));
      expect(steps[verify], contains('apksigner'));
      expect(steps[verify], contains('verify --print-certs'));
      expect(steps[verify], contains('android/keystores/debug.keystore'));

      // Secrets go through env:, never on a command line.
      for (final step in steps) {
        final run = step.indexOf('run: ');
        if (run < 0) continue;
        expect(
          step.substring(run),
          isNot(contains('secrets.')),
          reason: step.split('\n').first,
        );
      }
    });

    // Changed on 2026-12-05 for S05-22 AC2: the two runs of the suite, one
    // after the other in the build job, became the `test` job's matrix:
    // UTC and Central time, each as three shards, as parallel jobs. What
    // this protects stays: the whole suite runs again with
    // TZ=America/Chicago, and no failure there is ignored. The debug APK
    // now builds beside the tests; release-build waits for every shard
    // (the test above).
    test('QA S02-21 AC1: the test job runs the whole suite with '
        'TZ=America/Chicago as well as in UTC, and a failure in either '
        'fails the run', () {
      final job = _job(workflow, 'test');
      expect(job, contains('            name: Central time\n'));
      expect(job, contains('            tz: America/Chicago\n'));
      expect(job, contains('            tz: UTC\n'));
      expect(job, contains('        shard: [1, 2, 3]\n'));
      expect(job, isNot(contains('continue-on-error')));
      final steps = _steps(job);
      final test = steps.singleWhere((s) => s.startsWith('Test\n'));
      expect(test, contains(r'TZ: ${{ matrix.zone.tz }}'));
      expect(test, contains('dart run tool/test_shards.dart'));
      expect(test, contains('--of 3 --run'));
      expect(
        _steps(_job(workflow, 'build')).where((s) => s.startsWith('Test')),
        isEmpty,
      );
    });
  });

  group('QA S02-20: the Gradle file and the repository', () {
    test('QA S02-20 AC1: the only password, alias and keystore path are the '
        'debug key\'s; release signing comes from the four variables', () {
      expect(
        RegExp(r'storePassword = "([^"]*)"')
            .allMatches(gradle)
            .map((m) => m[1]),
        ['android'],
      );
      expect(
        RegExp(r'keyPassword = "([^"]*)"').allMatches(gradle).map((m) => m[1]),
        ['android'],
      );
      expect(
        RegExp(r'keyAlias = "([^"]*)"').allMatches(gradle).map((m) => m[1]),
        ['androiddebugkey'],
      );
      expect(RegExp(r'storeFile = (.*)').allMatches(gradle).map((m) => m[1]), [
        'rootProject.file("keystores/debug.keystore")',
        'file(releaseSigning.getValue("WPT_RELEASE_KEYSTORE"))',
      ]);
      for (final name in [
        'WPT_RELEASE_KEYSTORE',
        'WPT_RELEASE_KEYSTORE_PASSWORD',
        'WPT_RELEASE_KEY_ALIAS',
        'WPT_RELEASE_KEY_PASSWORD',
      ]) {
        expect(gradle, contains('"$name"'));
      }
      expect(gradle, contains('System.getenv(name)'));
      // The application id's comment says it is final (O1).
      expect(gradle, isNot(contains('Placeholder until')));
      expect(gradle, contains('Final application ID (O1'));
      expect(gradle, contains('applicationId = "com.wildlifeplantracker.app"'));
    });

    test('QA S02-20 AC9: debug builds are .debug, "WPT debug"; the default '
        '(release) label is "Wildlife Plan Tracker"', () {
      final debug = gradle.substring(
        gradle.indexOf('        debug {'),
        gradle.indexOf('        release {'),
      );
      expect(debug, contains('applicationIdSuffix = ".debug"'));
      expect(debug, contains('manifestPlaceholders["appLabel"] = "WPT debug"'));
      final release = gradle.substring(gradle.indexOf('        release {'));
      expect(release, isNot(contains('applicationIdSuffix')));
      expect(release, isNot(contains('appLabel')));
      expect(release, isNot(contains('getByName("debug")')));
      expect(
        gradle,
        contains('manifestPlaceholders["appLabel"] = "Wildlife Plan Tracker"'),
      );
      expect(
        _read('android/app/src/main/AndroidManifest.xml'),
        contains(r'android:label="${appLabel}"'),
      );
    });

    test('QA S02-20 AC1: the only keystore under app/android/keystores is '
        'the debug one', () {
      final names = [
        for (final f in Directory('android/keystores').listSync())
          f.uri.pathSegments.last,
      ];
      expect(names, ['debug.keystore']);
    });

    test('QA S02-20 AC5: docs/release-signing.md gives the commands and '
        'secret names, and no fingerprint', () {
      final doc = _read('../docs/release-signing.md');
      expect(
        doc,
        contains(
          'keytool -genkeypair -v -keystore wildlife-plan-tracker-release.jks '
          '-keyalg RSA -keysize 4096 -validity 10000 -alias '
          'wildlife-plan-tracker',
        ),
      );
      expect(
        doc,
        contains(
          'keytool -list -v -keystore wildlife-plan-tracker-release.jks '
          '-alias wildlife-plan-tracker',
        ),
      );
      expect(doc, contains('base64 -w 0'));
      expect(doc, contains("tr -d '\\n'"));
      expect(doc, contains('[Convert]::ToBase64String'));
      for (final name in [
        'RELEASE_KEYSTORE_BASE64',
        'RELEASE_KEYSTORE_PASSWORD',
        'RELEASE_KEY_ALIAS',
        'RELEASE_KEY_PASSWORD',
      ]) {
        expect(doc, contains('`$name`'));
      }
      expect(
        doc,
        contains(
          'Settings → Secrets and variables → Actions → New repository secret',
        ),
      );
      // No fingerprint: colon-separated hex pairs, or a 40- or 64-digit hex.
      expect(doc, isNot(matches(RegExp(r'([0-9A-Fa-f]{2}:){8}'))));
      expect(doc, isNot(matches(RegExp(r'\b[0-9a-fA-F]{40,64}\b'))));
      expect(doc, contains('v0.2.0 can\'t be installed over v0.1.0'));
    });

    test('QA D02-40: the guide gives Android Studio\'s keytool path on '
        'Windows, macOS and Linux, before every keytool command', () {
      final doc = _read('../docs/release-signing.md');
      const paths = [
        r'& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"',
        '"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/'
            'keytool"',
        '<Android Studio folder>/jbr/bin/keytool',
      ];
      for (final path in paths) {
        expect(doc, contains('`$path`'), reason: path);
      }
      expect(doc, contains('use the full path instead of `keytool` in the '));
      // Step 1's Windows form, with PowerShell's call operator.
      expect(
        doc,
        contains(
          r'`& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" '
          '-genkeypair -v …`',
        ),
      );
      // The paths come before both commands, so "below" covers them.
      final pathsAt = doc.indexOf(paths.first);
      expect(pathsAt, lessThan(doc.indexOf('keytool -genkeypair')));
      expect(pathsAt, lessThan(doc.indexOf('keytool -list')));
    });
  });
}
