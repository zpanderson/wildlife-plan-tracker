// D03-160 on the real surface (flutter_map 8.3.2) with a fake tile source:
// a double tap on a point, a line, an area or the boundary's outline zooms,
// and a single tap still names what it landed on, once the map has waited
// to see whether a second tap follows.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

import 'flutter_map_surface_drawing_test.dart'
    show Harness, boundary, mapCenter, p, plot, westEdge;

final fence = MapFeatureInfo(
  id: 'fence',
  type: MapFeatureType.fence,
  name: 'Fence',
  geometry: LineGeometry([p(30.002, -98.01), p(30.002, -97.99)]),
);

final feeder = MapFeatureInfo(
  id: 'feeder',
  type: MapFeatureType.feeder,
  name: 'Feeder 1',
  activity: Activity.supplementalFood,
  geometry: PointGeometry(p(30.0, -97.9975)),
);

Harness harnessWith(List<MapFeatureInfo> features) => Harness(
  scene: buildMapScene(
    features,
    boundary,
    MapFilter.none(),
    null,
    choices: SymbolChoices.none,
  ),
)..doubleTap = true;

Future<void> doubleTapAt(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

Offset feederAt(WidgetTester tester) =>
    tester.getCenter(find.bySemanticsLabel('Feeder'));

/// The fence is about 54 px north of the center at zoom 15.
const fenceOffset = Offset(-60, -54);

void main() {
  testWidgets('D03-160: a double tap on a point zooms one level and names '
      'nothing', (tester) async {
    final harness = harnessWith([plot, fence, feeder]);
    await harness.pump(tester);
    await doubleTapAt(tester, feederAt(tester));
    expect(harness.controller.zoom, 16);
    expect(harness.calls.featureTaps, isEmpty);
    expect(harness.calls.taps, isEmpty);
  });

  testWidgets('D03-160: a double tap on a line zooms one level and names '
      'nothing', (tester) async {
    final harness = harnessWith([plot, fence, feeder]);
    await harness.pump(tester);
    await doubleTapAt(tester, mapCenter(tester) + fenceOffset);
    expect(harness.controller.zoom, 16);
    expect(harness.calls.featureTaps, isEmpty);
    expect(harness.calls.boundaryTaps, 0);
  });

  testWidgets("D03-160: a double tap on an area or the boundary's outline "
      'names nothing', (tester) async {
    final harness = harnessWith([plot, fence, feeder]);
    await harness.pump(tester);
    await doubleTapAt(tester, mapCenter(tester));
    expect(harness.controller.zoom, 16);
    await harness.pump(tester);
    await doubleTapAt(tester, mapCenter(tester) + westEdge);
    expect(harness.controller.zoom, 16);
    expect(harness.calls.featureTaps, isEmpty);
    expect(harness.calls.boundaryTaps, 0);
    expect(harness.calls.taps, isEmpty);
  });

  testWidgets('D03-160: a single tap on a point, a line, an area and the '
      'outline names each after the double-tap wait (250 ms), and the zoom '
      'stays', (tester) async {
    final harness = harnessWith([plot, fence, feeder]);
    await harness.pump(tester);

    Future<void> tapAndWait(Offset at) async {
      final before = harness.calls.featureTaps.length;
      final boundaryBefore = harness.calls.boundaryTaps;
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 100));
      // Still waiting for a possible second tap.
      expect(harness.calls.featureTaps, hasLength(before));
      expect(harness.calls.boundaryTaps, boundaryBefore);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
    }

    await tapAndWait(feederAt(tester));
    expect(harness.calls.featureTaps, ['feeder']);
    await tapAndWait(mapCenter(tester) + fenceOffset);
    expect(harness.calls.featureTaps, ['feeder', 'fence']);
    await tapAndWait(mapCenter(tester) + const Offset(-10, 10));
    expect(harness.calls.featureTaps, ['feeder', 'fence', 'plot']);
    await tapAndWait(mapCenter(tester) + westEdge);
    expect(harness.calls.boundaryTaps, 1);
    await tapAndWait(mapCenter(tester) + const Offset(60, 60));
    expect(harness.calls.taps, hasLength(1));
    expect(harness.calls.featureTaps, hasLength(3));
    expect(harness.calls.boundaryTaps, 1);
    expect(harness.controller.zoom, 15);
  });

  testWidgets('D03-160: two quick taps far apart are two taps, each on what '
      'it landed on', (tester) async {
    final harness = harnessWith([plot, fence, feeder]);
    await harness.pump(tester);
    await tester.tapAt(feederAt(tester));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(mapCenter(tester) + westEdge);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(harness.calls.featureTaps, ['feeder']);
    expect(harness.calls.boundaryTaps, 1);
    expect(harness.controller.zoom, 15);
  });

  testWidgets("D03-160: a screen reader's tap on a point still names it", (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final harness = harnessWith([feeder]);
    await harness.pump(tester);
    tester.semantics.tap(find.semantics.byLabel('Feeder'));
    await tester.pumpAndSettle();
    expect(harness.calls.featureTaps, ['feeder']);
    handle.dispose();
  });
}
