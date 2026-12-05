// QA round 26 (v0.4.0): S04-17 on the real surface (flutter_map 8.3.2).
// What the developer's overview_reference_lines_test.dart and
// reference_layer_surface_test.dart leave open: pinching through half
// levels on the real overview keeps the reference layer's widget and its
// state (flutter_map clears its projection cache only in
// `didUpdateWidget`, so the 6,130 points aren't projected again), the
// line at a camera zoom of 10.4 and not 10.5 on the real surface, a file
// that can't be read on the real surface, and About's taller test screen
// (S04-17's change to about_catalog_source_test.dart) still building the
// whole list.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines_provider.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import '../settings/about_catalog_source_test.dart'
    show bundled, pumpAbout, texts, useTallScreen, version3;
import '../../support/test_app.dart' show FakeLinkOpener;
import 'map_overview_test.dart' show enterOverview;
import 'overview_map_test.dart' show twoPlaced;

Finder get referenceLayer => find.byKey(const ValueKey('reference-layer'));

Finder get referencePolylines => find.descendant(
  of: referenceLayer,
  matching: find.byType(PolylineLayer<String>),
);

MapController controllerOf(WidgetTester tester) =>
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;

/// Moves the real camera to [zoom] at its center, as a pinch ends there.
Future<void> zoomTo(WidgetTester tester, double zoom) async {
  final controller = controllerOf(tester);
  controller.move(controller.camera.center, zoom);
  await tester.pumpAndSettle();
}

/// The app on the real surface, the overview entered, with [extra]
/// overrides.
Future<FeatureTestApp> realOverview(
  WidgetTester tester, {
  List<Override> extra = const [],
}) async {
  final (f, _, _) = await twoPlaced();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(tiles: f.tiles, location: f.location),
        ...extra,
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  await enterOverview(tester);
  return f;
}

void main() {
  group('QA S04-17 AC5, AC7: the real overview', () {
    testWidgets('QA S04-17 AC7: pinching through half levels (6 to 10, by '
        '0.5) regroups the markers but keeps the reference layer\'s widget '
        'and its state: the lines aren\'t projected again', (tester) async {
      await realOverview(tester);
      await zoomTo(tester, 6);
      expect(referencePolylines, findsOneWidget);
      final widget = tester.widget(referencePolylines);
      final state = tester.state(referencePolylines);
      final layer = tester.widget(referenceLayer);
      for (var zoom = 6.5; zoom <= 10; zoom += 0.5) {
        await zoomTo(tester, zoom);
        expect(controllerOf(tester).camera.zoom, closeTo(zoom, 1e-9));
        expect(identical(tester.widget(referencePolylines), widget), isTrue);
        expect(identical(tester.widget(referenceLayer), layer), isTrue);
        expect(identical(tester.state(referencePolylines), state), isTrue);
      }
      // And back out past where the markers group.
      await zoomTo(tester, 5.2);
      expect(identical(tester.widget(referencePolylines), widget), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-17 AC5: on the real surface the outline is drawn at '
        'a camera zoom of 10.4 and not at 10.5, and comes back (one new '
        'layer) at 10.4', (tester) async {
      await realOverview(tester);
      await zoomTo(tester, 10.4);
      expect(referenceLayer, findsOneWidget);
      expect(
        tester.widget<PolylineLayer<String>>(referencePolylines).polylines,
        hasLength(123),
      );
      final before = tester.widget(referencePolylines);
      await zoomTo(tester, 10.5);
      expect(referenceLayer, findsNothing);
      await zoomTo(tester, 10.4);
      expect(referenceLayer, findsOneWidget);
      final after = tester.widget(referencePolylines);
      expect(identical(after, before), isFalse);
      await zoomTo(tester, 9.5);
      expect(identical(tester.widget(referencePolylines), after), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-17 AC6: on the real surface, a file that can\'t be '
        'read leaves the overview with its markers and no reference layer', (
      tester,
    ) async {
      final f = await realOverview(
        tester,
        extra: [
          referenceLinesProvider.overrideWith(
            (ref) => throw const FormatException('broken'),
          ),
        ],
      );
      expect(find.byType(OverviewMap), findsOneWidget);
      expect(referenceLayer, findsNothing);
      final ids = [for (final p in await f.app.properties.getAll()) p.id];
      expect(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              ids.any(
                (id) => (w.key! as ValueKey<String>).value == 'property-$id',
              ),
        ),
        findsWidgets,
      );
      expect(controllerOf(tester).camera.center, isA<LatLng>());
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-17 AC9: About\'s taller test screen', () {
    testWidgets('QA S04-17 AC9: at 5,600 px (2,800 dp) About\'s list is '
        'built to its end ("Licenses") with version 3\'s and the bundled '
        'catalog, so "no other row changes from version 3" compares every '
        'row, the Census row included', (tester) async {
      useTallScreen(tester);
      for (final catalog in [version3, bundled]) {
        await tester.pumpWidget(const SizedBox());
        await pumpAbout(tester, catalog: catalog, opener: FakeLinkOpener());
        expect(find.byKey(const ValueKey('about-licenses')), findsOneWidget);
        expect(
          texts(tester),
          contains(
            'State outline and county lines: U.S. Census Bureau, 2023 '
            'cartographic boundary files',
          ),
        );
        expect(texts(tester).last, 'Licenses');
      }
    });
  });
}
