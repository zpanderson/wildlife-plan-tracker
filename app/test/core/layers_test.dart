import 'package:flutter_test/flutter_test.dart';

import '../support/import_rules.dart';

/// S06-11 AC1 (D52; design 6.5): only `core/report/pdf/` imports
/// `package:pdf`, as only `core/map/surface/` imports flutter_map (D21).
/// One message per directive of the file at the `lib/`-relative [path]
/// that breaks it.
List<String> pdfImportViolations(String path, String source) => [
  if (!path.startsWith('core/report/pdf/'))
    for (final uri in directiveUris(source))
      if (uri.startsWith('package:pdf/')) '$path imports $uri',
];

void main() {
  group('S06-11 AC1: only core/report/pdf/ imports package:pdf (D52)', () {
    test('S06-11 AC1: no file under lib/ outside core/report/pdf/ imports '
        'package:pdf', () {
      final sources = libSources('');
      expect(sources, contains('core/report/report_renderer.dart'));
      final violations = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...pdfImportViolations(path, source),
      ];
      expect(violations, isEmpty);
    });

    test('S06-11 AC1: the check fails on package:pdf imported or exported '
        'outside core/report/pdf/, and allows it inside and pdfrx '
        'anywhere', () {
      for (final path in [
        'core/report/report_renderer.dart',
        'core/report/render_isolate.dart',
        'core/domain/report/form_layout.dart',
        'features/reports/report_screen.dart',
        'core/report/pdfs/fake.dart',
        'app.dart',
      ]) {
        expect(pdfImportViolations(path, "import 'package:pdf/pdf.dart';\n"), [
          '$path imports package:pdf/pdf.dart',
        ], reason: path);
        expect(
          pdfImportViolations(
            path,
            "export 'package:pdf/widgets.dart' show Document;\n",
          ),
          hasLength(1),
          reason: path,
        );
      }
      const inside = '''
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
''';
      expect(
        pdfImportViolations('core/report/pdf/pdf_form_pages.dart', inside),
        isEmpty,
      );
      expect(
        pdfImportViolations(
          'core/platform/pdf_pages.dart',
          "import 'package:pdfrx/pdfrx.dart';\n",
        ),
        isEmpty,
      );
    });
  });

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
