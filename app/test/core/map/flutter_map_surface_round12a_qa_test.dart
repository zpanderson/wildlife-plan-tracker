// QA round 12a, the real surface (flutter_map 8.3.2) with a fake tile
// source: double-tap zoom after S03-11's remount workaround, and a double
// tap over a feature or the boundary's outline (D03-160).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/surface/flutter_map_surface.dart';

import 'flutter_map_surface_drawing_test.dart'
    show Harness, boundary, mapCentre, plot, westEdge;

Future<void> doubleTap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('QA S03-11 AC1 (workaround): after double-tap zoom is switched '
      'off for drawing and on again (twice), a double tap zooms one level '
      'about the tapped spot, and the surface state is kept', (tester) async {
    final harness = Harness(scene: MapScene.empty)..doubleTap = true;
    await harness.pump(tester);
    final state = tester.state(find.byType(FlutterMapSurface));
    for (var round = 0; round < 2; round++) {
      harness.doubleTap = false;
      await harness.rebuild(tester, MapScene.empty);
      await tester.pumpAndSettle();
      final zoom = harness.controller.zoom!;
      // While off, a double tap is two taps and no zoom.
      final taps = harness.calls.taps.length;
      await doubleTap(tester, mapCentre(tester));
      expect(harness.controller.zoom, zoom);
      expect(harness.calls.taps.length, taps + 2);
      harness.doubleTap = true;
      await harness.rebuild(tester, MapScene.empty);
      await tester.pumpAndSettle();
      expect(harness.controller.zoom, zoom);
      await doubleTap(tester, mapCentre(tester));
      expect(harness.controller.zoom, zoom + 1, reason: 'round $round');
    }
    expect(tester.state(find.byType(FlutterMapSurface)), same(state));
  });

  testWidgets('QA S03-8 (D03-160): a double tap on blank imagery inside the '
      'boundary, away from its outline and from features, zooms', (
    tester,
  ) async {
    final harness = Harness(
      scene: buildMapScene(
        [plot],
        boundary,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      ),
    )..doubleTap = true;
    await harness.pump(tester);
    await doubleTap(tester, mapCentre(tester) + const Offset(60, 60));
    expect(harness.controller.zoom, 16);
    expect(harness.calls.featureTaps, isEmpty);
    expect(harness.calls.boundaryTaps, 0);
  });

  testWidgets(
    'QA S03-8 S03-10 AC1 S03-12 AC6 (D03-160): a double tap on an area '
    "(or the boundary's outline) zooms, as it does on blank imagery, and "
    "doesn't open its sheet twice",
    (tester) async {
      final harness = Harness(
        scene: buildMapScene(
          [plot],
          boundary,
          MapFilter.none(),
          null,
          choices: SymbolChoices.none,
        ),
      )..doubleTap = true;
      await harness.pump(tester);
      await doubleTap(tester, mapCentre(tester));
      expect(harness.controller.zoom, 16, reason: 'on the food plot');
      expect(harness.calls.featureTaps.length, lessThan(2));
      await harness.pump(tester);
      await doubleTap(tester, mapCentre(tester) + westEdge);
      expect(harness.controller.zoom, 16, reason: "on the boundary's outline");
      expect(harness.calls.boundaryTaps, lessThan(2));
    },
  );
}
