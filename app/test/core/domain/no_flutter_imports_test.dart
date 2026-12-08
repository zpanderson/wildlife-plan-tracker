import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../support/import_rules.dart';

void main() {
  test('S01-2 AC13: lib/core/domain has no Flutter imports', () {
    final files = Directory('lib/core/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    final banned = RegExp(
      r'''package:(flutter|material_ui|cupertino_ui)|['"]dart:ui['"]''',
    );
    final offenders = [
      for (final file in files)
        if (banned.hasMatch(file.readAsStringSync())) file.path,
    ];
    expect(offenders, isEmpty);
  });

  group('S03-24 AC3: the domain is pure (D2, D10)', () {
    test('S03-24 AC3: lib/core/domain imports no Drift and nothing outside core/domain, and never reads the clock or the time zone', () {
      final sources = libSources('core/domain');
      expect(sources, isNotEmpty);
      final violations = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...domainViolations(path, source),
      ];
      expect(violations, isEmpty);
    });

    const path = 'core/domain/sample.dart';

    test('S03-24 AC3: the check fails on package:drift', () {
      expect(
        domainViolations(path, "import 'package:drift/drift.dart';\n"),
        hasLength(1),
      );
      expect(
        domainViolations(path, "import 'package:flutter/foundation.dart';\n"),
        hasLength(1),
      );
    });

    test(
      'S03-24 AC3: the check fails on an import from outside core/domain',
      () {
        for (final uri in [
          '../catalog/ecoregion_data.dart',
          '../data/database.dart',
          '../../features/home/home_screen.dart',
          'package:wildlife_plan_tracker/core/app/year_providers.dart',
        ]) {
          expect(domainViolations(path, "import '$uri';\n"), [
            '$path imports $uri, outside core/domain/',
          ], reason: uri);
        }
      },
    );

    test(
      'S03-24 AC3: the check allows the domain, dart: and plain packages',
      () {
        const source = '''
import 'dart:math';

import 'package:characters/characters.dart';
import 'package:intl/intl.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import 'formatting.dart';
import './timing_window.dart';
''';
        expect(domainViolations(path, source), isEmpty);
      },
    );

    test('S03-24 AC3: the check fails on toLocal() and DateTime.now(), but not in comments', () {
      expect(
        domainViolations(path, 'bool f(DateTime t) => t.toLocal().day == 1;\n'),
        ['$path calls toLocal()'],
      );
      expect(domainViolations(path, 'int year() => DateTime.now().year;\n'), [
        '$path calls DateTime.now()',
      ]);
      expect(
        domainViolations(
          path,
          '/// Pass a local time (`toLocal()`), never `DateTime.now()`.\n'
          '// t.toLocal()\n'
          '/* DateTime.now() */\n'
          'int f(DateTime t) => t.year;\n',
        ),
        isEmpty,
      );
    });
  });

  group('S06-10 AC11: the form\'s layout is pure', () {
    test('S06-10 AC11: layoutForm, FontMetrics and the printable-text '
        'function, and the layout\'s types, import nothing outside the '
        'domain, nor dart:io (their fonts and files come in as values)', () {
      final sources = libSources('core/domain/report');
      for (final file in const [
        'core/domain/report/form_layout.dart',
        'core/domain/report/font_metrics.dart',
        'core/domain/report/printable_text.dart',
        'core/domain/report/form_page_spec.dart',
      ]) {
        final source = sources[file];
        expect(source, isNotNull, reason: file);
        expect(domainViolations(file, source!), isEmpty, reason: file);
        expect(
          directiveUris(source).where((u) => u == 'dart:io'),
          isEmpty,
          reason: file,
        );
      }
      expect(
        sources['core/domain/report/form_layout.dart'],
        contains('FormPages layoutForm('),
      );
      expect(
        sources['core/domain/report/printable_text.dart'],
        contains('PrintableText printableText('),
      );
    });
  });
}
