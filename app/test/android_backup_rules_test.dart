// S03-22 AC3: Android's backup keeps only the database (O4). The rules
// can't be run without an Android SDK, so this reads the XML and checks
// what it includes. A device check is on S03-22's checklist (AC4).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart'
    show databaseName;

const _res = 'android/app/src/main/res/xml';
const _manifest = 'android/app/src/main/AndroidManifest.xml';

/// The app's folder (getApplicationDocumentsDirectory on Android) under the
/// app's data folder, which is the "root" domain.
const _appFolder = 'app_flutter';

/// One `<include>` or `<exclude>` rule.
typedef _Rule = ({String tag, String domain, String path, String section});

/// The text of [xml] without its comments.
String _withoutComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

String? _attribute(String element, String name) =>
    RegExp('\\b$name\\s*=\\s*"([^"]*)"').firstMatch(element)?.group(1);

/// Every include and exclude in [xml], with the section it is in
/// (`cloud-backup`, `device-transfer`, or the root element's name).
List<_Rule> _rules(String xml, String rootElement) {
  final text = _withoutComments(xml);
  final rules = <_Rule>[];
  final element = RegExp(r'<(/?)([\w-]+)([^>]*?)(/?)>', dotAll: true);
  final sections = <String>[];
  for (final m in element.allMatches(text)) {
    final closing = m.group(1) == '/';
    final name = m.group(2)!;
    final selfClosing = m.group(4) == '/';
    if (name == 'include' || name == 'exclude') {
      expect(selfClosing, isTrue, reason: m.group(0));
      rules.add((
        tag: name,
        domain: _attribute(m.group(0)!, 'domain') ?? '',
        path: _attribute(m.group(0)!, 'path') ?? '',
        section: sections.isEmpty ? '' : sections.last,
      ));
    } else if (closing) {
      expect(sections.removeLast(), name);
    } else if (!selfClosing) {
      sections.add(name);
    }
  }
  expect(sections, isEmpty);
  expect(
    RegExp('<$rootElement[\\s>]').hasMatch(text),
    isTrue,
    reason: 'root <$rootElement>',
  );
  return rules;
}

void main() {
  final database = '$_appFolder/$databaseName.sqlite';
  final journal = '$database-journal';
  final backupRules = File('$_res/backup_rules.xml').readAsStringSync();
  final extractionRules = File('$_res/data_extraction_rules.xml')
      .readAsStringSync();

  /// Whether a rule for [rule] covers the file at [path] under root: the
  /// same file, or a folder that holds it.
  bool covers(_Rule rule, String path) =>
      rule.domain == 'root' &&
      (path == rule.path || path.startsWith('${rule.path}/'));

  /// Paths under root that must never be backed up.
  final leftOut = [
    '$_appFolder/${FileDeviceIdStore.fileName}',
    '$_appFolder/documents/0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d/plan.pdf',
    '$_appFolder/photos/0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d/photo.jpg',
    '$_appFolder/photos/0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d/display/a.jpg',
    '$_appFolder/$databaseName.v2.bak',
    'shared_prefs/FlutterSharedPreferences.xml',
    'files/x',
    'databases/x.db',
    'cache/x',
  ];

  void expectOnlyTheDatabase(List<_Rule> rules, String section) {
    final includes = [
      for (final r in rules)
        if (r.section == section && r.tag == 'include') r,
    ];
    expect(
      [for (final r in includes) (r.domain, r.path)],
      unorderedEquals([('root', database), ('root', journal)]),
      reason: section,
    );
    for (final path in leftOut) {
      expect(
        includes.any((r) => covers(r, path)),
        isFalse,
        reason: '$section backs up $path',
      );
    }
    // Lint fails a release build on an exclude outside every include.
    for (final r in rules.where(
      (r) => r.section == section && r.tag == 'exclude',
    )) {
      expect(
        includes.any((i) => i.domain == r.domain && covers(i, r.path)),
        isTrue,
        reason: 'exclude ${r.path} is outside the includes',
      );
    }
  }

  test('S03-22 AC3: backup_rules.xml (fullBackupContent, Android 11 and earlier) includes only the database file and its journal', () {
    final rules = _rules(backupRules, 'full-backup-content');
    expect(rules, isNotEmpty);
    for (final r in rules) {
      expect(r.section, 'full-backup-content');
    }
    expectOnlyTheDatabase(rules, 'full-backup-content');
  });

  test('S03-22 AC3: data_extraction_rules.xml (Android 12 and later) includes only the database file and its journal, for cloud backup and phone-to-phone transfer alike', () {
    final rules = _rules(extractionRules, 'data-extraction-rules');
    expect(
      {for (final r in rules) r.section},
      {'cloud-backup', 'device-transfer'},
    );
    expectOnlyTheDatabase(rules, 'cloud-backup');
    expectOnlyTheDatabase(rules, 'device-transfer');
  });

  test(
    'S03-22 AC3: the database file the rules name is the one the app opens',
    () {
      // drift_flutter's driftDatabase(name:) opens '<name>.sqlite' in
      // getApplicationDocumentsDirectory(), app_flutter/ on Android.
      expect(databaseName, 'wildlife_plan_tracker');
      expect(database, 'app_flutter/wildlife_plan_tracker.sqlite');
      final providers = File('lib/core/data/providers.dart').readAsStringSync();
      expect(providers, contains('driftDatabase(name: databaseName)'));
    },
  );

  test(
    'S03-22 AC3: the manifest points to both rule files and keeps backup on',
    () {
      final manifest = _withoutComments(File(_manifest).readAsStringSync());
      final application = RegExp(
        r'<application\b[^>]*>',
        dotAll: true,
      ).firstMatch(manifest)!.group(0)!;
      expect(
        _attribute(application, 'android:fullBackupContent'),
        '@xml/backup_rules',
      );
      expect(
        _attribute(application, 'android:dataExtractionRules'),
        '@xml/data_extraction_rules',
      );
      expect(_attribute(application, 'android:allowBackup'), 'true');
    },
  );
}
