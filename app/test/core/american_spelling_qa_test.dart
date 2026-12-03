// QA round 9 (Sprint 4): S04-10, American English spelling (O34). Pins
// what the guard (american_spelling_test.dart) can't: the American text
// that CI and the Gradle file now carry (AC3), and the stored or wire names
// around renamed identifiers, which keep their own spelling (AC4, D6).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';

String _read(String path) => File(path).readAsStringSync();

/// Every table and column name in a drift schema dump.
Set<String> _schemaNames(String path) {
  final names = <String>{};
  void walk(Object? node) {
    if (node is Map) {
      final name = node['name'];
      if (name is String) names.add(name);
      node.values.forEach(walk);
    } else if (node is List) {
      node.forEach(walk);
    }
  }

  walk(jsonDecode(_read(path)));
  return names;
}

void main() {
  test('QA S04-10 AC3: ci.yml\'s debug and release APK checks say "labeled", '
      "and the Gradle file's debug comment too", () {
    final ci = _read('../.github/workflows/ci.yml');
    expect(
      ci,
      contains(
        'The debug APK must be com.wildlifeplantracker.app.debug, '
        'labeled WPT debug.',
      ),
    );
    expect(
      ci,
      contains(
        'The release APK must be com.wildlifeplantracker.app, '
        'labeled Wildlife Plan Tracker.',
      ),
    );
    expect(
      _read('android/app/build.gradle.kts'),
      contains('// com.wildlifeplantracker.app.debug labeled "WPT debug"'),
    );
  });

  test('QA S04-10 AC4: a GPS point\'s accuracy still travels in the new '
      'feature route\'s "accuracy" query parameter (accuracyMeters is only '
      'the Dart name)', () {
    final location = Uri.parse(
      AppRoutes.newMapFeature('p1', geometry: '{}', accuracyMeters: 4.5),
    );
    expect(location.path, AppRoutes.newMapFeaturePath);
    expect(location.queryParameters, {
      'propertyId': 'p1',
      'geometry': '{}',
      'accuracy': '4.5',
    });
    expect(
      Uri.parse(AppRoutes.newMapFeature('p1', geometry: '{}'))
          .queryParameters
          .keys,
      unorderedEquals(['propertyId', 'geometry']),
    );
  });

  test('QA S04-10 AC4: the schema dumps keep the accuracy columns '
      '(logged_accuracy_m, location_accuracy_m), and no stored '
      'table or column name took a renamed word', () {
    final v4 = _schemaNames('drift_schemas/app_database/drift_schema_v4.json');
    expect(v4, containsAll(['logged_accuracy_m', 'location_accuracy_m']));
    for (final version in [1, 2, 3, 4]) {
      final names = _schemaNames(
        'drift_schemas/app_database/drift_schema_v$version.json',
      );
      for (final name in names) {
        expect(
          name,
          isNot(
            matches(
              RegExp(
                'center|meter|color|canceled|gray|labeled|neighbor|behavior',
              ),
            ),
          ),
          reason: 'v$version: $name',
        );
      }
    }
  });
}
