// S04-43 AC5: a scan of lib/ (the analyzer's parser, as the write-path
// scan uses the analyzer) finds every GoRoute builder, every page pushed
// with Navigator, and every showModalBottomSheet and showDialog call. It
// fails when one isn't on AC1's list (test/support/system_bar_surfaces.dart)
// or when a sheet or dialog passes useSafeArea: false, so a new page, sheet
// or dialog can't arrive without the guard's check.
import 'package:flutter_test/flutter_test.dart';

import '../support/surface_scan.dart';
import '../support/system_bar_surfaces.dart';

/// A source with one of each thing the scan finds.
const _sample = '''
GoRouter router() => GoRouter(routes: [
  GoRoute(path: '/', redirect: (_, _) => '/home'),
  GoRoute(
    path: '/a',
    builder: (_, _) => const A(),
    routes: [
      const GoRoute(path: 'b', builder: _b),
    ],
  ),
]);

class Opener {
  Future<void> page(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const P()));
  Future<void> route(BuildContext context, Route<void> r) =>
      Navigator.push(context, r);
  void licenses(BuildContext context) => showLicensePage(context: context);
  Widget app() => MaterialApp(home: const P());
  Future<void> sheets(BuildContext context) async {
    await showModalBottomSheet<void>(context: context, builder: _s);
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: false,
      builder: _s,
    );
  }
}

Future<void> ask(BuildContext context, bool safe) =>
    showDialog<void>(context: context, useSafeArea: safe, builder: _d);
Future<void> tell(BuildContext context) =>
    showDialog<void>(context: context, useSafeArea: true, builder: _d);
''';

void main() {
  final found = scanSurfaces();
  final listed = [for (final surface in barSurfaces) surface.scanKey];

  group('S04-43 AC5: the scan of lib/', () {
    test('S04-43 AC5: every route, page, sheet and dialog in lib/ is on the '
        "guard's list, none passes useSafeArea: false, and every row's key "
        'is still found', () {
      expect(surfaceProblems(found, listed), isEmpty);
    });

    test('S04-43 AC5: it finds each kind of surface in lib/', () {
      final kinds = {for (final surface in found) surface.kind};
      expect(kinds, SurfaceKind.values.toSet());
      // The app's routes with a builder, including the shell's four tabs.
      expect(
        found.where((s) => s.kind == SurfaceKind.route).length,
        greaterThanOrEqualTo(34),
      );
      expect(
        found.map((s) => s.key),
        containsAll([
          "route '/properties/:propertyId/edit'",
          'route AppRoutes.home',
          'page core/widgets/county_picker_screen.dart CountyPickerScreen.open',
          'sheet features/map/feature_sheet.dart showFeatureSheet',
          'dialog core/widgets/documents_section.dart '
              'DocumentsSection._confirmRemove',
        ]),
      );
    });

    test('S04-43 AC5: taking any surface off the list makes it fail', () {
      for (final key in listed.toSet()) {
        final without = [
          for (final k in listed)
            if (k != key) k,
        ];
        expect(surfaceProblems(found, without), [
          contains("is not on the guard's list"),
        ], reason: key);
      }
    });

    test('S04-43 AC5: a row whose surface is gone makes it fail', () {
      expect(surfaceProblems(found, [...listed, 'sheet gone.dart showGone']), [
        '"sheet gone.dart showGone" is on the guard\'s list, but the scan '
            'finds no such surface',
      ]);
    });
  });

  group('S04-43 AC5: what the scan finds in a source', () {
    final sample = scanSource('features/x/sample.dart', _sample);

    test('S04-43 AC5: GoRoutes with a builder, by their nested paths; one '
        'with only a redirect is no page', () {
      expect(
        [
          for (final s in sample)
            if (s.kind == SurfaceKind.route) s.key,
        ],
        ["route '/a'", "route '/a' > 'b'"],
      );
    });

    test('S04-43 AC5: pages pushed with Navigator, the licenses page and an '
        "app's home", () {
      expect(
        [
          for (final s in sample)
            if (s.kind == SurfaceKind.page) s.key,
        ],
        [
          'page features/x/sample.dart Opener.page',
          'page features/x/sample.dart Opener.route',
          'page features/x/sample.dart Opener.licenses',
          'page features/x/sample.dart Opener.app',
        ],
      );
    });

    test('S04-43 AC5: sheets and dialogs, numbered within one declaration; '
        'useSafeArea false or not a literal true is refused', () {
      expect(
        [
          for (final s in sample)
            if (s.kind == SurfaceKind.sheet || s.kind == SurfaceKind.dialog)
              (s.key, s.unsafeArea),
        ],
        [
          ('sheet features/x/sample.dart Opener.sheets', null),
          ('sheet features/x/sample.dart Opener.sheets #2', 'false'),
          ('dialog features/x/sample.dart ask', 'safe'),
          ('dialog features/x/sample.dart tell', null),
        ],
      );
      final keys = [for (final s in sample) s.key];
      final problems = surfaceProblems(sample, keys);
      expect(problems, [
        contains('Opener.sheets #2 (features/x/sample.dart:'),
        contains('dialog features/x/sample.dart ask'),
      ]);
      expect(problems, everyElement(contains('passes useSafeArea: ')));
    });
  });

  group('S04-35 AC12: the scan finds more kinds, prefixed calls and the '
      'not-found page', () {
    /// The problems with lib/ plus [source] (a temporary file), against
    /// the guard's list as it is.
    List<String> withProbe(String source) => surfaceProblems([
      ...found,
      ...scanSource('features/x/probe.dart', source),
    ], listed);

    test("S04-35 AC12: lib/'s not-found page is found, as "
        '"route errorBuilder", and is on the list', () {
      const key = 'route errorBuilder app.dart buildRouter';
      expect(found.where((s) => s.key.startsWith('route errorBuilder')), [
        isA<FoundSurface>()
            .having((s) => s.key, 'key', key)
            .having((s) => s.kind, 'kind', SurfaceKind.route)
            .having((s) => s.where, 'where', startsWith('app.dart:')),
      ]);
      expect(listed, contains(key));
    });

    // One probe per kind: a temporary source with one call that isn't on
    // the list makes the scan fail and name it.
    final probes = <String, (String, String)>{
      'showGeneralDialog': (
        'Future<void> f(BuildContext c) =>\n'
            '    showGeneralDialog<void>(context: c, pageBuilder: _p);\n',
        'dialog features/x/probe.dart f',
      ),
      'showAdaptiveDialog': (
        'Future<void> f(BuildContext c) =>\n'
            '    showAdaptiveDialog<void>(context: c, builder: _d);\n',
        'dialog features/x/probe.dart f',
      ),
      'showCupertinoModalPopup': (
        'Future<void> f(BuildContext c) =>\n'
            '    showCupertinoModalPopup<void>(context: c, builder: _s);\n',
        'sheet features/x/probe.dart f',
      ),
      'showBottomSheet': (
        'void f(BuildContext c) => showBottomSheet(context: c, builder: _s);\n',
        'sheet features/x/probe.dart f',
      ),
      'Scaffold.of(c).showBottomSheet': (
        'void f(BuildContext c) => Scaffold.of(c).showBottomSheet(_s);\n',
        'sheet features/x/probe.dart f',
      ),
      'm.showDialog': (
        "import 'package:material_ui/material_ui.dart' as m;\n"
            'Future<void> f(m.BuildContext c) =>\n'
            '    m.showDialog<void>(context: c, builder: _d);\n',
        'dialog features/x/probe.dart f',
      ),
      'm.showModalBottomSheet': (
        "import 'package:material_ui/material_ui.dart' as m;\n"
            'Future<void> f(m.BuildContext c) =>\n'
            '    m.showModalBottomSheet<void>(context: c, builder: _s);\n',
        'sheet features/x/probe.dart f',
      ),
      'm.GoRoute': (
        "import 'package:go_router/go_router.dart' as g;\n"
            "final r = g.GoRoute(path: '/probe', builder: (_, _) => _p);\n",
        "route '/probe'",
      ),
      'const m.GoRoute': (
        "import 'package:go_router/go_router.dart' as g;\n"
            "const r = g.GoRoute(path: '/probe', builder: _b);\n",
        "route '/probe'",
      ),
      'm.Navigator push of m.MaterialPageRoute': (
        "import 'package:material_ui/material_ui.dart' as m;\n"
            'void f(m.BuildContext c) => m.Navigator.of(c)\n'
            '    .push(m.MaterialPageRoute<void>(builder: (_) => _p));\n',
        'page features/x/probe.dart f',
      ),
      'm.Navigator.push of a route': (
        "import 'package:material_ui/material_ui.dart' as m;\n"
            'void f(m.BuildContext c, m.Route<void> r) =>\n'
            '    m.Navigator.push(c, r);\n',
        'page features/x/probe.dart f',
      ),
      'm.showLicensePage': (
        "import 'package:material_ui/material_ui.dart' as m;\n"
            'void f(m.BuildContext c) => m.showLicensePage(context: c);\n',
        'page features/x/probe.dart f',
      ),
      'm.MaterialApp home': (
        "import 'package:material_ui/material_ui.dart' as m;\n"
            'm.Widget f() => m.MaterialApp(home: _p);\n',
        'page features/x/probe.dart f',
      ),
      'GoRouter errorBuilder': (
        'GoRouter f() => GoRouter(routes: [], errorBuilder: (_, _) => _p);\n',
        'route errorBuilder features/x/probe.dart f',
      ),
      'g.GoRouter errorPageBuilder': (
        "import 'package:go_router/go_router.dart' as g;\n"
            'g.GoRouter f() =>\n'
            '    g.GoRouter(routes: [], errorPageBuilder: (_, _) => _page);\n',
        'route errorBuilder features/x/probe.dart f',
      ),
    };
    for (final MapEntry(key: kind, value: (source, key)) in probes.entries) {
      test('S04-35 AC12: a probe with $kind not on the list makes the scan '
          'fail and name it', () {
        final probe = scanSource('features/x/probe.dart', source);
        expect([for (final s in probe) s.key], [key]);
        final problems = withProbe(source);
        expect(problems, [
          allOf(
            startsWith('$key (features/x/probe.dart:'),
            contains("is not on the guard's list"),
          ),
        ]);
      });
    }

    test('S04-35 AC12: the new sheets and dialogs pass useSafeArea as '
        'showDialog does: anything but a literal true is refused', () {
      const source = '''
Future<void> f(BuildContext c) async {
  await showAdaptiveDialog<void>(context: c, useSafeArea: false, builder: _d);
  await m.showDialog<void>(context: c, useSafeArea: true, builder: _d);
  await m.showModalBottomSheet<void>(context: c, useSafeArea: s, builder: _s);
}
''';
      expect(
        [
          for (final s in scanSource('features/x/probe.dart', source))
            (s.key, s.unsafeArea),
        ],
        [
          ('dialog features/x/probe.dart f', 'false'),
          ('dialog features/x/probe.dart f #2', null),
          ('sheet features/x/probe.dart f', 's'),
        ],
      );
    });

    test('S04-35 AC12: a route pushed through a variable not named for the '
        'navigator stays outside the scan (it needs type resolution), as '
        "the scan's comment says", () {
      const source = '''
void f(BuildContext c, Route<void> r) {
  final state = Navigator.of(c);
  state.push(r);
  state.pushReplacement(r);
}
''';
      expect(scanSource('features/x/probe.dart', source), isEmpty);
    });
  });

  group("S04-43 AC1: the guard's list", () {
    test('S04-43 AC1: only a dialog may go unopened, and one dialog is '
        'opened', () {
      for (final surface in barSurfaces) {
        if (surface.open == null) {
          expect(surface.scanKey, startsWith('dialog '), reason: surface.name);
        }
      }
      expect(
        barSurfaces.where(
          (s) => s.open != null && s.scanKey.startsWith('dialog '),
        ),
        isNotEmpty,
      );
    });

    test('S04-43 AC1: every page and sheet the scan finds is opened', () {
      final opened = {
        for (final surface in barSurfaces)
          if (surface.open != null) surface.scanKey,
      };
      for (final surface in found) {
        if (surface.kind != SurfaceKind.dialog) {
          expect(opened, contains(surface.key), reason: '$surface');
        }
      }
    });
  });
}
