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
