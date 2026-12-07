// S05-18 AC2, AC3 (D44): every wait in the Map tab's screens and sheets is
// followed by the one check, `asked.still`, or is listed here with its
// reason; and the scan fails when the check is taken away.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../support/late_answer_scan.dart';

/// The routed screens under features/map/, outside the scan: their life is
/// their route, not the Map tab's property or view.
const _notScanned = {
  // The feature form: a routed form, whose life is S05-19's session.
  'feature_form_screen.dart',
  // "Change icons": a routed screen for the property in its route, opened
  // over the shell; no current property or view to follow.
  'map_icons_screen.dart',
};

/// Every wait the scan exempts, with the reason its `// No check:` comment
/// gives. A new one is added here, where a reviewer sees it.
const _exemptions = {
  'map_screen.dart _PropertyMapState._checkAddressLookup':
      "the phone's lookup is the same whatever property or view shows, so "
      'its answer is kept while this map is mounted.',
  'map_screen.dart _PropertyMapState._showHidden':
      'only a failure is said, in the Map tab, whatever shows by then; the '
      "filter is the property's own (S04-34 AC6).",
  'map_screen.dart _PropertyMapState._saveFilter':
      'only a failure is said, in the Map tab, whatever shows by then; the '
      "filter is the property's own (S04-34 AC6).",
  'network_watch.dart MapNetworkWatch.checkNetwork':
      'the base layer and the network are the same whatever property or '
      'view shows, so the answer is kept while the map is mounted.',
  'network_watch.dart MapNetworkWatch.checkNetwork #2': 'as above.',
  'feature_sheet.dart _FeatureSheetState._showHidden':
      'only a failure is said, over the sheet or, once it has closed, in '
      'the Map tab, whatever shows by then (S04-34 AC6).',
  'feature_sheet.dart _FeatureSheetState._logWorkHere':
      '"Entry saved" is said in the Map tab, in a messenger read before the '
      'wait, whatever shows by then (S04-32 AC1).',
  'feature_sheet.dart _FeatureSheetState._addPhotos':
      "the photos are the feature's whatever shows, and the flow that asked "
      'outlives the sheet (S04-26 AC4).',
  'feature_sheet.dart _FeatureSheetState._openPhoto':
      '"Photo deleted" is said in the Map tab, in a messenger read before '
      'the wait, whatever shows by then (S04-32 AC1).',
  // S05-3 (2026-12-06): "Show" reads the saved filter before it saves it,
  // as `MapFilterStore.showFeature` did inside one call before.
  'map_data.dart showHiddenFeature':
      "the filter is the property's own, read and saved whatever shows, as "
      'MapFilterStore.showFeature did; only a failure is said.',
  // S05-20 AC9 (2026-12-06): the filter to be saved is given to the Map
  // tab's question first, when it changes the view shown.
  'map_data.dart showHiddenFeature #2':
      "the Map tab's own question says whether to go on, and the filter is "
      "the property's own, saved whatever shows (S05-20 AC9).",
  'boundary_sheet.dart useBoundaryAcres':
      'only a failure is said, in a messenger read before the write (S04-32 '
      'AC1), whatever shows by then.',
};

String _read(String file) => File('lib/features/map/$file').readAsStringSync();

/// The problems in [file]'s source after [mutate].
List<String> _problemsAfter(String file, String Function(String) mutate) =>
    scanLateAnswerSource(file, mutate(_read(file))).problems;

void main() {
  group('S05-18 AC2: every wait in the Map tab is followed by the check', () {
    test('S05-18 AC2: the scan finds the waits of features/map/ and no wait '
        'without the check', () {
      final scan = scanLateAnswers(skip: _notScanned);
      expect(scan.problems, isEmpty);
      // About 50 waits in the three files (review R4), and the other
      // sheets' and the overview's.
      expect(scan.waits, greaterThan(50));
      for (final file in _notScanned) {
        expect(
          File('lib/features/map/$file').existsSync(),
          isTrue,
          reason: '$file is listed as not scanned',
        );
      }
    });

    test('S05-18 AC2: the scan covers map_screen.dart, feature_sheet.dart, '
        'boundary_sheet.dart and the other sheets that wait', () {
      for (final (file, atLeast) in [
        ('map_screen.dart', 30),
        ('feature_sheet.dart', 8),
        ('boundary_sheet.dart', 6),
        ('filters_sheet.dart', 1),
        ('map_layers_sheet.dart', 1),
        ('overview_map.dart', 2),
        ('network_watch.dart', 2),
      ]) {
        final scan = scanLateAnswerSource(file, _read(file));
        expect(scan.waits, greaterThanOrEqualTo(atLeast), reason: file);
        expect(scan.problems, isEmpty, reason: file);
      }
    });

    test('S05-18 AC3: each exemption is listed with its reason', () {
      final scan = scanLateAnswers(skip: _notScanned);
      expect({
        for (final exemption in scan.exemptions)
          exemption.key: exemption.reason,
      }, _exemptions);
    });

    test("S05-18 AC2: _isCurrent and the other six spellings of review R4's "
        'table are gone from the scanned files', () {
      final sources = {
        for (final file
            in Directory('lib/features/map')
                .listSync(recursive: true)
                .whereType<File>()
                .where((f) => f.path.endsWith('.dart')))
          file.path: file.readAsStringSync(),
      }..removeWhere((path, _) => _notScanned.any(path.endsWith));
      expect(sources.length, greaterThan(10));
      for (final MapEntry(key: path, value: source) in sources.entries) {
        for (final gone in [
          '_isCurrent(',
          'identical(_drawing, drawing)',
          'identical(_edit?.original, edit.original)',
          '_moving?.id != feature.id',
          '!_showing',
          // The sheets' (S04-30's "is the map what the user sees",
          // `isOnScreen`, keeps its own reading of the route).
          'ModalRoute.of(context)?.isCurrent == true',
          'ModalRoute.of(context)?.isCurrent != true',
          // The last loose end (review R4): the move's end after its
          // write, whatever was being moved by then.
          'if (mounted) _cancelMove()',
        ]) {
          expect(source, isNot(contains(gone)), reason: '$path: $gone');
        }
      }
      // `!mounted` alone after a wait, R4's seventh spelling, is what the
      // scan refuses: a wait followed by it fails AC2's first test.
      expect(
        scanLateAnswerSource('x.dart', '''
class _S {
  Future<void> f() async {
    await g();
    if (!mounted) return;
    use();
  }
}
''').problems,
        hasLength(1),
      );
    });
  });

  group('S05-18 AC3: the scan fails when the check is taken away', () {
    test('S05-18 AC3: the check removed after the write in _saveEdit', () {
      expect(
        _problemsAfter(
          'map_screen.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_PropertyMapState._saveEdit',
            // 1 since S05-4 (2026-12-06): Save's question comes first. 2
            // since S05-8 (2026-12-06): the boundary's Save, its own
            // function, is awaited first and returned from; the feature's
            // write is `_written(_writePlace(…))`.
            index: 2,
            waitsFor: '_written(_writePlace',
          ),
        ),
        [contains('_PropertyMapState._saveEdit')],
      );
    });

    test(
      'S05-4 AC6: the check removed after Save\'s question in _saveEdit',
      () {
        expect(
          _problemsAfter(
            'map_screen.dart',
            // The question's wait ends its `try`; its check follows the
            // `try`, so the check is taken out of that statement.
            (source) {
              const check = '      if (!asked.still || picked == null) return;';
              expect(source, contains(check));
              return source.replaceFirst(
                check,
                '      if (picked == null) return;',
              );
            },
          ),
          [contains('_PropertyMapState._saveEdit')],
        );
      },
    );

    test('S05-4 AC6: the check removed after "Change date"\'s picker in the '
        "box's answers", () {
      expect(
        _problemsAfter(
          'place_change_box.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_ChangeAnswersState._changeDate',
            index: 0,
            waitsFor: 'pickChangeDate',
          ),
        ),
        [contains('_ChangeAnswersState._changeDate')],
      );
    });

    test('S05-18 AC3: the check removed after the dialog in _confirmMove', () {
      expect(
        _problemsAfter(
          'map_screen.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_PropertyMapState._confirmMove',
            index: 0,
            waitsFor: 'MovePointDialog',
          ),
        ),
        [contains('_PropertyMapState._confirmMove')],
      );
    });

    // Changed on 2026-12-06 by S05-8: "Edit shape" starts from the outline
    // the view draws (a past year's included), read with no wait, so
    // `_openBoundary` has one wait, its sheet; the read after it is gone.
    test('S05-18 AC3: the check removed after the sheet in _openBoundary', () {
      expect(
        _problemsAfter(
          'map_screen.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_PropertyMapState._openBoundary',
            index: 0,
            waitsFor: 'showBoundarySheet',
          ),
        ),
        [contains('_PropertyMapState._openBoundary')],
      );
    });

    test("S05-8 AC7: the checks removed after the boundary's Save reads its "
        'added date, after its box, and after its write', () {
      for (final (index, waitsFor) in [
        (0, 'boundaryAddedOn'),
        (1, 'BoundarySaveDialog'),
        (2, '_writeBoundary'),
      ]) {
        expect(
          _problemsAfter(
            'map_screen.dart',
            (source) => withoutCheckAfter(
              source,
              member: '_PropertyMapState._saveBoundaryEdit',
              index: index,
              waitsFor: waitsFor,
            ),
          ),
          [contains('_PropertyMapState._saveBoundaryEdit')],
          reason: waitsFor,
        );
      }
    });

    test('S05-8 AC7: the check removed after "Add to the 2023 map?"', () {
      expect(
        _problemsAfter(
          'map_screen.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_PropertyMapState._saveBoundary',
            index: 1,
            waitsFor: 'BoundaryYearAddDialog',
          ),
        ),
        [contains('_PropertyMapState._saveBoundary')],
      );
    });

    test('S05-8 AC7: the check removed after "Add to the 2023 map?"\'s '
        'write', () {
      expect(
        _problemsAfter(
          'map_screen.dart',
          // The write's wait ends its `try`; its check follows the `try`,
          // so the check is taken out of that statement.
          (source) {
            const check = '      if (!asked.still || !added) {';
            expect(source, contains(check));
            return source.replaceFirst(check, '      if (!added) {');
          },
        ),
        [contains('_PropertyMapState._saveBoundary')],
      );
    });

    test('S05-8 AC7: the check removed after "Change date"\'s picker in the '
        "boundary's boxes", () {
      expect(
        _problemsAfter(
          'boundary_change_box.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_BoundaryAnswersState._changeDate',
            index: 0,
            waitsFor: 'pickChangeDate',
          ),
        ),
        [contains('_BoundaryAnswersState._changeDate')],
      );
    });

    test("S05-27 AC4: the check removed after S05-20's question in "
        '_openLink', () {
      expect(
        _problemsAfter(
          'map_screen.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_PropertyMapState._openLink',
            index: 0,
            waitsFor: '_askToDiscardTool',
          ),
        ),
        [contains('_PropertyMapState._openLink')],
      );
    });

    test('S05-18 AC3: the check removed after the write in the feature '
        "sheet's _delete", () {
      expect(
        _problemsAfter(
          'feature_sheet.dart',
          (source) => withoutCheckAfter(
            source,
            member: '_FeatureSheetState._delete',
            index: 1,
            waitsFor: 'softDelete',
          ),
        ),
        [contains('_FeatureSheetState._delete')],
      );
    });

    test('S05-18 AC3: an exemption whose comment is taken away fails', () {
      final problems = _problemsAfter(
        'map_screen.dart',
        (source) => source.replaceFirst(
          "      // No check: the phone's lookup is the same whatever property "
              'or view\n',
          '      // The phone\'s lookup is the same whatever property or view\n',
        ),
      );
      expect(problems, [contains('_PropertyMapState._checkAddressLookup')]);
    });
  });

  group('S05-18 AC3: the rule', () {
    List<String> problems(String body) => scanLateAnswerSource(
      'x.dart',
      'class _S {\n  Future<void> f() async {\n$body\n  }\n}\n',
    ).problems;

    test('S05-18 AC3: the check after a wait passes, in any of its forms', () {
      expect(
        problems('''
    final asked = ask();
    final a = await g();
    if (!asked.still) return;
    final b = await g();
    if (!asked.still || b == null) return;
    await g();
    if (asked.still) setState(() {});
'''),
        isEmpty,
      );
    });

    test('S05-18 AC3: a wait that ends its method is exempt: the last '
        'statement, a return, an expression body', () {
      expect(problems('    await g();'), isEmpty);
      expect(problems('    return await g();'), isEmpty);
      expect(problems('    final a = await g();\n    return a;'), isEmpty);
      expect(problems('    if (x) {\n      await g();\n    }'), isEmpty);
      expect(
        scanLateAnswerSource(
          'x.dart',
          'class _S {\n  Future<int> f() async => await g();\n}\n',
        ).problems,
        isEmpty,
      );
    });

    test('S05-18 AC3: a wait whose line or statement carries "// No check:" '
        'is exempt, and listed with its reason', () {
      final scan = scanLateAnswerSource('x.dart', '''
class _S {
  Future<void> f() async {
    final a = await g(); // No check: the phone's, not the map's.
    use(a);
    // No check: a reason
    // on two lines.
    final b = await g();
    use(b);
    // Not a reason.
    final c = await g();
    use(c);
  }
}
''');
      expect(scan.problems, hasLength(1));
      expect(scan.problems.single, contains('x.dart:10'));
      expect(
        [for (final e in scan.exemptions) (e.key, e.reason)],
        [
          ('x.dart _S.f', "the phone's, not the map's."),
          ('x.dart _S.f #2', 'a reason on two lines.'),
        ],
      );
    });

    test("S05-18 AC3: a wait in an if's condition is followed by its "
        'branches', () {
      expect(problems('    if (await g()) {\n      use();\n    }'), [
        contains('use()'),
      ]);
      expect(problems('    if (!await g()) return;\n    use();'), [
        contains('use()'),
      ]);
      expect(
        problems('    if (!await g()) return;\n    if (!asked.still) return;'),
        isEmpty,
      );
    });

    test("S05-18 AC3: a try's finally is cleanup; its catch runs next", () {
      expect(
        problems('''
    try {
      await g();
    } finally {
      if (mounted) setState(() {});
    }
    if (!asked.still) return;
'''),
        isEmpty,
      );
      expect(
        problems('''
    try {
      await g();
    } finally {
      cleanUp();
    }
    use();
'''),
        [contains('use()')],
      );
      expect(
        problems('''
    try {
      await g();
      if (!asked.still) return;
    } on Exception {
      use();
    }
'''),
        [contains('use()')],
      );
      expect(
        problems('''
    try {
      await g();
      if (!asked.still) return;
    } on Exception {
      // Nothing.
    }
'''),
        isEmpty,
      );
    });

    test('S05-18 AC3: a closure is a function of its own; the end of a '
        'case, a branch or a block goes on after it', () {
      expect(
        problems('''
    unawaited(() async {
      await g();
      use();
    }());
'''),
        [contains('use()')],
      );
      expect(
        problems('''
    switch (x) {
      case 1:
        await g();
      case 2:
        break;
    }
    use();
'''),
        [contains('use()')],
      );
      expect(
        problems('''
    if (x) {
      await g();
    } else {
      other();
    }
    if (!asked.still) return;
'''),
        isEmpty,
      );
    });

    test('S05-18 AC3: a wait in a loop is read as unchecked', () {
      expect(
        problems('    for (final x in xs) {\n      await g(x);\n    }'),
        hasLength(1),
      );
    });
  });
}
