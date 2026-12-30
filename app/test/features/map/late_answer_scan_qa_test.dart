// QA's tests of the late-answer scan (`test/support/late_answer_scan.dart`,
// S05-18 AC2 and AC3, D44), filed by unit (T1); helpers only from
// `test/support/` (T2).
//
// QA Sprint 5 round 1 (2026-12-05): more of the real source's checks taken
// away (each must fail the scan), and what the rule, which reads names and
// not types, lets through as built (observation 1). The widget tests are
// the net for those; these pin where the net is needed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../support/late_answer_scan.dart';

String _read(String file) => File('lib/features/map/$file').readAsStringSync();

/// The problems in [file]'s source after [mutate].
List<String> _problemsAfter(String file, String Function(String) mutate) =>
    scanLateAnswerSource(file, mutate(_read(file))).problems;

/// The problems in a method made of [body].
List<String> _problems(String body) => scanLateAnswerSource(
  'x.dart',
  'class _S {\n  Future<void> f() async {\n$body\n  }\n}\n',
).problems;

void main() {
  group('QA S05-18 AC3 (round 1): more checks taken away fail the scan', () {
    // Changed on 2026-12-06 by S05-20 (AC9): the save moved from `_set` to
    // `_apply`, which `_set` calls at once or after the Map tab's question.
    // Was member `_MapFiltersSheetState._set`.
    test("QA S05-18 AC3: the check removed after the filter sheet's save, "
        'in a closure', () {
      expect(
        _problemsAfter(
          'filters_sheet.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_MapFiltersSheetState._apply',
            index: 0,
            waitsFor: 'saveMapFilter',
          ),
        ),
        [contains('_MapFiltersSheetState._apply')],
      );
    });

    // Added on 2026-12-06 by S05-20 (AC9), with the test above.
    test("S05-20 AC9: the check removed after the filter sheet's question, "
        'in a closure', () {
      expect(
        _problemsAfter(
          'filters_sheet.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_MapFiltersSheetState._set',
            index: 0,
            waitsFor: 'asking',
          ),
        ),
        [contains('_MapFiltersSheetState._set')],
      );
    });

    test("QA S05-18 AC3: the check removed after the overview's marker "
        'sheet', () {
      expect(
        _problemsAfter(
          'overview_map.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_OverviewMapState._openMarker',
            index: 0,
            waitsFor: 'showOverviewMarkerSheet',
          ),
        ),
        [contains('_OverviewMapState._openMarker')],
      );
    });

    test("QA S05-18 AC3: the check removed after the boundary sheet's "
        'delete dialog, and after its write', () {
      // Changed on 2026-12-06 by S05-8 AC2: the dialog is the delete box
      // (`BoundaryDeleteDialog`), and the write is its answer's
      // (`_writeDelete`: "No boundary from", "No boundary yet" or
      // `clearBoundary` for "Remove it from every year").
      for (final (index, waitsFor) in [
        (0, 'BoundaryDeleteDialog'),
        (1, '_writeDelete'),
      ]) {
        expect(
          _problemsAfter(
            'boundary_sheet.dart',
            (source) => withoutCheckAfter(
              source,
              member: '_BoundarySheetState._delete',
              index: index,
              waitsFor: waitsFor,
            ),
          ),
          [contains('_BoundarySheetState._delete')],
          reason: waitsFor,
        );
      }
    });

    test('QA S05-18 AC3: the check removed after "Use" in the acreage '
        'offer', () {
      expect(
        _problemsAfter(
          'boundary_sheet.dart',
          (source) => withoutCheckAfter(
            source,
            member: 'useBoundaryAcres',
            index: 1,
            waitsFor: 'BoundaryTexts.offerTitle',
          ),
        ),
        [contains('useBoundaryAcres')],
      );
    });

    test("QA S05-18 AC2: R4's seventh spelling put back (`mounted` for the "
        "token after the move's write) fails the scan", () {
      const checked =
          '    if (!asked.still) {\n'
          '      // This move ended meanwhile';
      final source = _read('map_screen.dart');
      expect(source, contains(checked), reason: 'the line this mutates');
      final problems = scanLateAnswerSource(
        'map_screen.dart',
        source.replaceFirst(
          checked,
          '    if (!mounted) {\n      // This move ended meanwhile',
        ),
      ).problems;
      expect(problems, [contains('_PropertyMapState._confirmMove')]);
    });
  });

  group('QA S05-18 (round 1): what the rule lets through', () {
    test('QA S05-18 (as built, observation 1): a check that ends nothing '
        'passes: a negated check whose branch goes on, an empty one, and a '
        'positive one with more after it', () {
      expect(
        _problems('    await g();\n    if (!asked.still) log();\n    use();'),
        isEmpty,
      );
      expect(
        _problems(
          '    final a = await g();\n    if (!asked.still) {}\n    use(a);',
        ),
        isEmpty,
      );
      expect(
        _problems('    await g();\n    if (asked.still) a();\n    b();'),
        isEmpty,
      );
    });

    test('QA S05-18 (as built, observation 1): a wrong token passes: one '
        'taken after the wait, or another object\'s `still`', () {
      expect(
        _problems('    await g();\n    if (!ask().still) return;\n    use();'),
        isEmpty,
      );
      expect(
        _problems('    await g();\n    if (!other.still) return;\n    use();'),
        isEmpty,
      );
    });

    test('QA S05-18 (as built, observation 1): an answer used in a return, '
        "or in the wait's own statement, passes", () {
      expect(_problems('    await g();\n    return use(context);'), isEmpty);
      expect(_problems('    show(await g());'), isEmpty);
    });

    test('QA S05-18 (as built, observation 1): waits that are not `await` '
        'expressions are not read: `await for` and `.then`', () {
      final loop = scanLateAnswerSource(
        'x.dart',
        'class _S {\n  Future<void> f() async {\n'
            '    await for (final x in s) {\n      use(x);\n    }\n'
            '  }\n}\n',
      );
      expect(loop.waits, 0);
      expect(loop.problems, isEmpty);
      expect(
        _problems('    unawaited(g().then((_) => use(context)));'),
        isEmpty,
      );
    });

    test('QA S05-18 (as built, observation 2): of the two files left out, '
        "the feature form's two waits already pass the scan; \"Change "
        "icons\"' one is followed by `mounted`", () {
      final form = scanLateAnswerSource(
        'feature_form_screen.dart',
        _read('feature_form_screen.dart'),
      );
      // Changed on 2026-12-06 by S05-5 AC4: "On the property since"'s
      // picker is a third wait, followed by the check (`asked.still`, the
      // form's route). Was `expect(form.waits, 2)`.
      // Changed on 2026-12-07 by S05-11 (AC1, AC3): "Taken down on"'s picker
      // and "Add to the 2023 map?" are a fourth and a fifth wait, each
      // followed by the check. Was `expect(form.waits, 3)`.
      // Changed on 2026-12-25 by S15-5: "Used for"'s list is a sixth, followed
      // by the check. Was `expect(form.waits, 5)`.
      // Changed on 2026-12-29 by S17-2: "For (species)"'s picker is a seventh,
      // followed by the check. Was `expect(form.waits, 6)`.
      expect(form.waits, 7);
      expect(form.problems, isEmpty);
      final icons = scanLateAnswerSource(
        'map_icons_screen.dart',
        _read('map_icons_screen.dart'),
      );
      expect(icons.waits, 1);
      expect(icons.problems, hasLength(2), reason: 'its catch and its end');
    });
  });
}
