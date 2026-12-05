import 'package:flutter_test/flutter_test.dart';

import '../support/import_rules.dart';

void main() {
  group('S03-24 AC1: a feature imports core/ and itself (D10)', () {
    test(
      'S03-24 AC1: no file under lib/features/<a>/ imports lib/features/<b>/',
      () {
        final sources = libSources('features');
        expect(sources, isNotEmpty);
        final violations = [
          for (final MapEntry(key: path, value: source) in sources.entries)
            ...featureImportViolations(path, source),
        ];
        expect(violations, isEmpty);
      },
    );

    test(
      'S03-24 AC1: nothing under lib/core/ imports a feature or the app files',
      () {
        final sources = libSources('core');
        expect(sources, isNotEmpty);
        final violations = [
          for (final MapEntry(key: path, value: source) in sources.entries)
            ...coreImportViolations(path, source),
        ];
        expect(violations, isEmpty);
      },
    );

    test(
      'S03-24 AC1: the check fails on a feature importing another feature',
      () {
        const path = 'features/home/home_screen.dart';
        for (final uri in [
          '../plan/plan_screen.dart',
          './../log/entries_screen.dart',
          'package:wildlife_plan_tracker/features/plan/plan_screen.dart',
          '../../features/log/entry_screen.dart',
        ]) {
          expect(featureImportViolations(path, "import '$uri';\n"), [
            '$path imports $uri',
          ], reason: uri);
        }
        expect(
          featureImportViolations(path, "export '../plan/plan_screen.dart';\n"),
          hasLength(1),
        );
        // A file deeper in a feature's folder is still that feature.
        expect(
          featureImportViolations(
            'features/map/layers/pin.dart',
            "import '../../schedule/agenda_screen.dart';\n",
          ),
          hasLength(1),
        );
      },
    );

    test(
      'S03-24 AC1: the check allows core/, the feature itself and packages',
      () {
        const path = 'features/home/home_screen.dart';
        const source = '''
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart';

import '../../core/app/year_providers.dart';
import '../../core/widgets/status_pill.dart';
import 'plan_dashboard.dart';
import './practice_row.dart';
import 'parts/row.dart';
''';
        expect(featureImportViolations(path, source), isEmpty);
      },
    );

    test(
      'S03-24 AC1: the check fails on a feature importing the app files',
      () {
        const path = 'features/home/home_screen.dart';
        expect(
          featureImportViolations(path, "import '../../app.dart';\n"),
          hasLength(1),
        );
        expect(
          coreImportViolations(
            'core/widgets/status_pill.dart',
            "import '../../features/plan/plan_screen.dart';\n",
          ),
          hasLength(1),
        );
      },
    );
  });

  group('S04-35 AC5: core/platform/ imports nothing from core/data/ (D10)', () {
    test('S04-35 AC5: no file under lib/core/platform/ imports '
        'lib/core/data/', () {
      final sources = libSources('core/platform');
      expect(sources, contains('core/platform/location_service.dart'));
      final violations = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...platformImportViolations(path, source),
      ];
      expect(violations, isEmpty);
    });

    test("S04-35 AC5: the location service's provider lives in core/data/", () {
      final declares = RegExp(
        r'^final locationServiceProvider\b',
        multiLine: true,
      );
      final where = [
        for (final MapEntry(key: path, value: source) in libSources(
          'core',
        ).entries)
          if (declares.hasMatch(source)) path,
      ];
      expect(where, ['core/data/location_service_provider.dart']);
    });

    test('S04-35 AC5: the check fails on core/platform/ importing '
        'core/data/, however the import is written', () {
      const path = 'core/platform/location_service.dart';
      for (final uri in [
        '../data/providers.dart',
        './../data/repositories/local_settings_repository.dart',
        'package:wildlife_plan_tracker/core/data/providers.dart',
      ]) {
        expect(platformImportViolations(path, "import '$uri';\n"), [
          '$path imports $uri',
        ], reason: uri);
      }
      expect(
        platformImportViolations(path, "export '../data/database.dart';\n"),
        hasLength(1),
      );
    });

    test(
      'S04-35 AC5: the check allows core/platform/ importing itself, '
      'core/domain/ and packages, and core/data/ importing core/platform/',
      () {
        const source = '''
import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../domain/map/geo_point.dart';
import 'file_store.dart';
''';
        expect(
          platformImportViolations(
            'core/platform/location_service.dart',
            source,
          ),
          isEmpty,
        );
        expect(
          platformImportViolations(
            'core/data/location_service_provider.dart',
            "import '../platform/location_service.dart';\n",
          ),
          isEmpty,
        );
      },
    );
  });
}
