import 'package:flutter_test/flutter_test.dart';

import '../support/import_rules.dart';

/// S06-11 AC1 (D52 as amended, O70; design 6.5, 6.7): only
/// `core/report/pdf/` imports `package:pdf`, as only `core/map/surface/`
/// imports flutter_map (D21), and only [pdfInternals] imports
/// `package:pdf/src/`, `pdf`'s unexported insides. One message per
/// directive of the file at the `lib/`-relative [path] that breaks it.
List<String> pdfImportViolations(String path, String source) => [
  for (final uri in directiveUris(source))
    if (uri.startsWith('package:pdf/src/') && path != pdfInternals)
      '$path imports $uri'
    else if (uri.startsWith('package:pdf/') &&
        !path.startsWith('core/report/pdf/'))
      '$path imports $uri',
];

/// The one file that reaches inside `pdf` (D52 as amended).
const pdfInternals = 'core/report/pdf/pdf_internals.dart';

/// S06-15 AC4 (D10, O64): the attached PDFs' adapter, the only file under
/// `lib/` that may import `pdfrx` or `pdfrx_engine`, or the PDFium
/// packages they bring (`pdfium_dart`, `pdfium_flutter`).
const pdfPagesAdapter = 'core/platform/pdf_pages.dart';

final _pdfiumPackage = RegExp(
  r'^package:(pdfrx|pdfrx_engine|pdfium_dart|pdfium_flutter)/',
);

/// S06-15 AC4's rule: one message per directive of the file at the
/// `lib/`-relative [path] that imports or exports a PDFium package
/// anywhere but [pdfPagesAdapter].
List<String> pdfiumImportViolations(String path, String source) => [
  for (final uri in directiveUris(source))
    if (_pdfiumPackage.hasMatch(uri) && path != pdfPagesAdapter)
      '$path imports $uri',
];

/// S14-7 (O96): the one file under `lib/` that imports ML Kit's plugin or
/// the package it brings.
const textRecognizerAdapter = 'core/platform/page_text_recognizer.dart';

/// S14-7's rule: one message per directive of the file at the
/// `lib/`-relative [path] that imports or exports an ML Kit package
/// anywhere but [textRecognizerAdapter].
List<String> mlKitImportViolations(String path, String source) => [
  for (final uri in directiveUris(source))
    if (uri.startsWith('package:google_mlkit_') &&
        path != textRecognizerAdapter)
      '$path imports $uri',
];

void main() {
  test('S07-3 AC18: core/domain/census/ imports nothing outside core/domain/, '
      'no Flutter and no Drift, and reads no clock or time zone', () {
    final sources = libSources('core/domain/census');
    expect(
      sources.keys,
      containsAll([
        'core/domain/census/species.dart',
        'core/domain/census/route_rules.dart',
        'core/domain/census/herd_figures.dart',
        'core/domain/census/count_lines.dart',
        'core/domain/census/census_kinds.dart',
        'core/domain/census/census_validation.dart',
        'core/domain/census/census_amount.dart',
        'core/domain/census/census_line.dart',
      ]),
    );
    final violations = [
      for (final MapEntry(key: path, value: source) in sources.entries)
        ...domainViolations(path, source),
    ];
    expect(violations, isEmpty);
    // The check would catch each kind of break in this folder.
    const path = 'core/domain/census/sample.dart';
    for (final source in [
      "import 'package:flutter/foundation.dart';\n",
      "import 'package:drift/drift.dart';\n",
      "import '../../catalog/species.dart';\n",
      'final now = DateTime.now();\n',
    ]) {
      expect(domainViolations(path, source), hasLength(1), reason: source);
    }
  });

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

    test('S06-11 AC1: only core/report/pdf/pdf_internals.dart imports '
        'package:pdf/src/, and it is the only file under lib/ that ignores '
        'implementation_imports', () {
      final sources = libSources('');
      expect(sources, contains(pdfInternals));
      expect(
        directiveUris(sources[pdfInternals]!),
        contains(startsWith('package:pdf/src/')),
      );
      expect(
        [
          for (final MapEntry(key: path, value: source) in sources.entries)
            if (source.contains('ignore: implementation_imports')) path,
        ],
        [pdfInternals],
      );
    });

    test('S06-11 AC1: the check fails on package:pdf/src/ imported or '
        'exported anywhere but pdf_internals.dart, inside core/report/pdf/ '
        'too', () {
      const internal = "import 'package:pdf/src/pdf/format/num.dart';\n";
      for (final path in [
        'core/report/pdf/pdf_form_pages.dart',
        'core/report/pdf/exact_width_font.dart',
        'core/report/pdf/pdf_report_renderer.dart',
        'core/report/pdf/internals/pdf_internals.dart',
        'core/report/report_renderer.dart',
      ]) {
        expect(pdfImportViolations(path, internal), [
          '$path imports package:pdf/src/pdf/format/num.dart',
        ], reason: path);
        expect(
          pdfImportViolations(
            path,
            "export 'package:pdf/src/pdf/format/string.dart';\n",
          ),
          hasLength(1),
          reason: path,
        );
      }
      expect(pdfImportViolations(pdfInternals, internal), isEmpty);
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

  group('S06-15 AC4: only the adapter in core/platform/ imports pdfrx or '
      'pdfrx_engine (D10, O64)', () {
    test('S06-15 AC4: no file under lib/ but core/platform/pdf_pages.dart '
        'imports package:pdfrx, package:pdfrx_engine or the PDFium '
        'packages', () {
      final sources = libSources('');
      expect(sources, contains(pdfPagesAdapter));
      final violations = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...pdfiumImportViolations(path, source),
      ];
      expect(violations, isEmpty);
    });

    test('S06-15 AC4: the check fails on either package imported or '
        'exported anywhere else, core/platform/ and core/report/pdf/ '
        'included, and in a conditional import; it allows the adapter', () {
      for (final path in [
        'core/platform/document_opener.dart',
        'core/platform/pdf_pages_adapter.dart',
        'core/report/pdf/pdf_report_renderer.dart',
        'core/data/report_attached_pdfs.dart',
        'features/reports/report_screen.dart',
        'app.dart',
      ]) {
        expect(
          pdfiumImportViolations(
            path,
            "import 'package:pdfrx/pdfrx.dart';\n"
            "import 'package:pdfrx_engine/pdfrx_engine.dart' as engine;\n",
          ),
          [
            '$path imports package:pdfrx/pdfrx.dart',
            '$path imports package:pdfrx_engine/pdfrx_engine.dart',
          ],
          reason: path,
        );
        expect(
          pdfiumImportViolations(
            path,
            "export 'package:pdfrx_engine/pdfrx_engine.dart' show PdfDocument;\n",
          ),
          hasLength(1),
          reason: path,
        );
        expect(
          pdfiumImportViolations(
            path,
            "import 'pdf_pages_stub.dart'\n"
            "    if (dart.library.io) 'package:pdfrx_engine/pdfrx_engine.dart';\n",
          ),
          ['$path imports package:pdfrx_engine/pdfrx_engine.dart'],
          reason: path,
        );
      }
      expect(
        pdfiumImportViolations(
          pdfPagesAdapter,
          "import 'package:pdfrx/pdfrx.dart';\n"
          "import 'package:pdfrx_engine/pdfrx_engine.dart';\n",
        ),
        isEmpty,
      );
      // `pdf` is not `pdfrx`.
      expect(
        pdfiumImportViolations(
          'core/report/pdf/pdf_form_pages.dart',
          "import 'package:pdf/pdf.dart';\n",
        ),
        isEmpty,
      );
    });

    test('S06-15 AC4: directiveUris returns each if (…) configuration\'s '
        'address of a conditional import or export, after the directive\'s '
        'own, however the directive is spread over lines', () {
      expect(
        directiveUris(
          "import 'a.dart' if (dart.library.io) 'b.dart';\n"
          'export "c.dart"\n'
          '    if (dart.library.js_interop) "d.dart"\n'
          "    if (dart.library.io == 'true') 'e.dart'\n"
          '    show C;\n'
          "import 'package:x/y.dart' as y;\n"
          "part 'f.g.dart';\n",
        ),
        [
          'a.dart',
          'b.dart',
          'c.dart',
          'd.dart',
          'e.dart',
          'package:x/y.dart',
          'f.g.dart',
        ],
      );
    });

    test('S06-15 AC4: a conditional import of package:pdf/src/ outside '
        "pdf_internals.dart fails S06-11 AC1's rule, and one of package:pdf "
        'outside core/report/pdf/ too', () {
      const planted =
          "import 'a.dart' if (dart.library.io) "
          "'package:pdf/src/pdf/format/num.dart';\n";
      for (final path in [
        'core/report/pdf/pdf_form_pages.dart',
        'core/report/report_renderer.dart',
        'core/platform/pdf_pages.dart',
      ]) {
        expect(pdfImportViolations(path, planted), [
          '$path imports package:pdf/src/pdf/format/num.dart',
        ], reason: path);
      }
      expect(pdfImportViolations(pdfInternals, planted), isEmpty);
      expect(
        pdfImportViolations(
          'core/platform/pdf_pages.dart',
          "export 'a.dart'\n"
              "    if (dart.library.io) 'package:pdf/pdf.dart';\n",
        ),
        ['core/platform/pdf_pages.dart imports package:pdf/pdf.dart'],
      );
    });
  });

  // QA Sprint 6 round 8 (2026-12-11): CLAUDE.md's stack table (S06-15 AC7)
  // says that in lib/ only the adapter imports pdfrx, pdfrx_engine and the
  // four packages they bring. AC4's rule holds four of the six; this holds
  // the other two, rxdart and synchronized (today `flutter analyze`'s
  // depend_on_referenced_packages also refuses them, while they are only
  // transitive).
  group('QA S06-15 AC7 (round 8): rxdart and synchronized, as CLAUDE.md '
      'says', () {
    final others = RegExp(r'^package:(rxdart|synchronized)/');
    List<String> violations(String path, String source) => [
      for (final uri in directiveUris(source))
        if (others.hasMatch(uri) && path != pdfPagesAdapter)
          '$path imports $uri',
    ];

    test('QA S06-15 AC7 (round 8): no file under lib/ but '
        'core/platform/pdf_pages.dart imports package:rxdart or '
        'package:synchronized', () {
      final sources = libSources('');
      expect(sources, contains(pdfPagesAdapter));
      expect([
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...violations(path, source),
      ], isEmpty);
    });

    test('QA S06-15 AC7 (round 8): the check fails on either imported, '
        'exported or in a conditional import elsewhere, and allows the '
        'adapter', () {
      const planted =
          "import 'package:rxdart/rxdart.dart';\n"
          "export 'package:synchronized/synchronized.dart' show Lock;\n"
          "import 'a.dart' if (dart.library.io) 'package:rxdart/subjects.dart';\n";
      expect(violations('core/data/report_attached_pdfs.dart', planted), [
        'core/data/report_attached_pdfs.dart imports package:rxdart/rxdart.dart',
        'core/data/report_attached_pdfs.dart imports '
            'package:synchronized/synchronized.dart',
        'core/data/report_attached_pdfs.dart imports '
            'package:rxdart/subjects.dart',
      ]);
      expect(violations(pdfPagesAdapter, planted), isEmpty);
    });
  });

  test('S14-7: only core/platform/page_text_recognizer.dart imports ML '
      'Kit, so it comes out with one file', () {
    final sources = libSources('');
    expect(
      directiveUris(sources[textRecognizerAdapter]!),
      contains(startsWith('package:google_mlkit_')),
    );
    expect([
      for (final MapEntry(key: path, value: source) in sources.entries)
        ...mlKitImportViolations(path, source),
    ], isEmpty);
    // The check would catch either package, imported or exported.
    for (final directive in [
      "import 'package:google_mlkit_text_recognition/a.dart';\n",
      "export 'package:google_mlkit_commons/a.dart';\n",
    ]) {
      expect(
        mlKitImportViolations('core/reading/a.dart', directive),
        hasLength(1),
      );
    }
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
