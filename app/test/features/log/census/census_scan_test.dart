// S07-7 AC13 (D10, D48, S04-43): census lives in "Log work" (O75), so there
// is no `features/census/`; `features/log/census/` imports `core/` and
// `features/log/` only; the kind's choice is on the system bar guard's list;
// and every wait in the census files, and each wait S07-7 added to the Log
// work form and the Entry screen, is followed by D48's check.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../../support/late_answer_scan.dart';
import '../../../support/surface_scan.dart';
import '../../../support/system_bar_surfaces.dart';

/// The census files' relative imports, by file.
Map<String, List<String>> relativeImports(String dir) => {
  for (final file in Directory(dir).listSync().whereType<File>())
    if (file.path.endsWith('.dart'))
      p.basename(file.path): [
        for (final match in RegExp(
          r"^import '([^']+)'",
          multiLine: true,
        ).allMatches(file.readAsStringSync()))
          if (!match.group(1)!.startsWith('package:')) match.group(1)!,
      ],
};

const kindChoiceKey =
    'sheet features/log/census/kind_choice_sheet.dart showKindChoice';

void main() {
  test('S07-7 AC13: there is no features/census/ (O75)', () {
    expect(Directory('lib/features/census').existsSync(), isFalse);
    expect(Directory('lib/features/log/census').existsSync(), isTrue);
  });

  test('S07-7 AC13: the census parts import core/ and features/log/ only, so '
      'no feature imports another (D10; layers_test.dart holds it for every '
      'feature)', () {
    final imports = relativeImports('lib/features/log/census');
    expect(
      imports.keys,
      containsAll(['census_parts.dart', 'other_survey_part.dart']),
    );
    for (final MapEntry(key: file, value: paths) in imports.entries) {
      for (final path in paths) {
        final resolved = p.normalize(p.join('lib/features/log/census', path));
        expect(
          resolved.startsWith('lib/core/') ||
              resolved.startsWith('lib/features/log/'),
          isTrue,
          reason: '$file imports $path',
        );
      }
    }
  });

  test("S07-7 AC13: the kind's choice is on the system bar guard's list, "
      'and the surface scan finds it', () {
    expect([for (final s in barSurfaces) s.scanKey], contains(kindChoiceKey));
    expect([for (final s in scanSurfaces()) s.key], contains(kindChoiceKey));
  });

  test("S07-7 AC13: every wait in features/log/census/ is followed by D48's "
      'check, with no exemption', () {
    final scan = scanLateAnswers(dir: 'lib/features/log/census');
    expect(scan.waits, greaterThanOrEqualTo(1));
    expect(scan.problems, isEmpty);
    expect(scan.exemptions, isEmpty);
  });

  test("S07-7 AC13: the waits S07-7 added to the Log work form (the row's "
      'choice) and to "Delete entry" are followed by D48\'s check, and the '
      'form waits for no frame itself', () {
    final form = scanLateAnswerSource(
      'lib/features/log/entry_form_screen.dart',
      File('lib/features/log/entry_form_screen.dart').readAsStringSync(),
    );
    final screen = scanLateAnswerSource(
      'lib/features/log/entry_screen.dart',
      File('lib/features/log/entry_screen.dart').readAsStringSync(),
    );
    for (final problem in [...form.problems, ...screen.problems]) {
      expect(problem, isNot(contains('_addCensus')));
      expect(problem, isNot(contains('_EntryScreenState._delete')));
    }
    expect(form.exemptions, isEmpty);
    expect(
      File('lib/features/log/entry_form_screen.dart').readAsStringSync(),
      isNot(contains('endOfFrame')),
    );
    expect(screen.exemptions, isEmpty);
  });
}
