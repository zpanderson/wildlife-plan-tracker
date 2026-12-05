// S04-17 on the overview: the outline of Texas under the markers, with and
// without signal, up to the file's maxZoom (AC5); the file read once, when
// first needed, and never waited for (AC6); the same line objects in every
// scene (AC7). The fake surface, and the real one (flutter_map) for the
// layer's place.
import 'dart:async';
import 'dart:io';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines_provider.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import 'map_overview_test.dart' show enterOverview, overview, systemBack;
import 'overview_fit_cards_test.dart' show markerBoxOf, panhandle;
import 'overview_map_test.dart'
    show markerLabels, openOverview, placedOf, setZoom, tapMarker, twoPlaced;

/// The bundled file, read from disk.
ReferenceLinesData diskReferenceLines() => parseReferenceLines(
  File('assets/map/reference_lines.json').readAsStringSync(),
);

/// Pumps the app with the fake surface and [extra] overrides.
Future<void> pumpWith(
  WidgetTester tester,
  FeatureTestApp f,
  List<Override> extra,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(
          tiles: f.tiles,
          surface: f.surface,
          location: f.location,
        ),
        ...extra,
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The scene's reference lines.
List<SceneReferenceLine> linesOf(FeatureTestApp f) => f.surface.scene.reference;

void expectOutline(List<SceneReferenceLine> lines) {
  expect(lines, hasLength(1));
  final texas = lines.single;
  expect(texas.id, 'texas');
  expect(texas.rings, hasLength(123));
  expect(texas.color, 0xFFFFFFFF);
  expect(texas.width, 1.5);
}

void main() {
  group('S04-17 AC5: the outline of Texas on the overview', () {
    for (final online in [true, false]) {
      testWidgets('S04-17 AC5: ${online ? 'with' : 'without'} signal, the '
          'lines with one county are drawn as one reference line "texas", '
          '1.5 dp, opaque white, at a camera zoom of 10.4 and not at 10.5; '
          'the lines with two counties aren\'t drawn', (tester) async {
        final (f, _, _) = await twoPlaced();
        f.app.network.online = online;
        await openOverview(tester, f);
        if (!online) {
          expect(find.text(overviewOfflineBannerText), findsOneWidget);
        }
        await setZoom(tester, f, 10.4);
        expectOutline(linesOf(f));
        expect(f.surface.scene.properties, isNotEmpty);
        // Only the state's edge: 6,130 of the file's 19,231 points.
        expect(
          linesOf(f).single.rings.fold<int>(0, (n, r) => n + r.length),
          6130,
        );

        await setZoom(tester, f, 10.5);
        expect(linesOf(f), isEmpty);
        expect(f.surface.scene.properties, isNotEmpty);
        await setZoom(tester, f, 5.2);
        expectOutline(linesOf(f));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('S04-17 AC5: on the real surface, offline, the outline is '
        'straight above the tiles and under the markers, and takes no '
        'taps (under an IgnorePointer)', (tester) async {
      final (f, dalhart, _) = await panhandle();
      f.app.network.online = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...f.app.overrides,
            ...mapOverrides(tiles: f.tiles, location: f.location),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      await enterOverview(tester);
      final layer = find.byKey(const ValueKey('reference-layer'));
      expect(layer, findsOneWidget);
      final children = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .children;
      expect(children.first, isA<TileLayer>());
      expect(children[1].key, const ValueKey('reference-layer'));
      expect(children[1], isA<IgnorePointer>());
      final markers = children.indexWhere(
        (c) =>
            c is MarkerLayer &&
            c.markers.any((m) => m.key == ValueKey('property-$dalhart')),
      );
      expect(markers, greaterThan(1));
      final lines = tester
          .widget<PolylineLayer<String>>(
            find.descendant(
              of: layer,
              matching: find.byType(PolylineLayer<String>),
            ),
          )
          .polylines;
      expect(lines, hasLength(123));
      expect(markerBoxOf(tester, dalhart), isNotNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('S04-17 AC6: read once, when first needed, and never waited for', () {
    testWidgets('S04-17 AC6: the app starting and the property\'s map don\'t '
        'read the file; the overview reads it once and keeps it', (
      tester,
    ) async {
      final (f, _, _) = await twoPlaced();
      var reads = 0;
      await pumpWith(tester, f, [
        referenceLinesProvider.overrideWith((ref) {
          reads++;
          return diskReferenceLines();
        }),
      ]);
      expect(reads, 0, reason: 'start-up');
      await openMapTab(tester);
      expect(reads, 0, reason: "the property's map");
      await enterOverview(tester);
      expect(reads, 1);
      await setZoom(tester, f, 9);
      expectOutline(linesOf(f));
      final first = linesOf(f).single;

      // Leave and come back: kept, the same objects.
      await systemBack(tester);
      expect(overview, findsNothing);
      await enterOverview(tester);
      await setZoom(tester, f, 9);
      expect(reads, 1);
      expect(identical(linesOf(f).single, first), isTrue);
    });

    testWidgets('S04-17 AC6: when the file can\'t be read, the overview shows '
        'without reference lines and fits as before', (tester) async {
      final (f, _, _) = await twoPlaced();
      await pumpWith(tester, f, [
        referenceLinesProvider.overrideWith(
          (ref) => throw const FormatException('broken'),
        ),
      ]);
      await openMapTab(tester);
      await enterOverview(tester);
      expect(f.surface.camera!.moves, [
        overviewCameraMove(
          overviewStart([for (final p in await placedOf(f)) p.point]),
        ),
      ]);
      await setZoom(tester, f, 9);
      expect(linesOf(f), isEmpty);
      expect(markerLabels(f), ['Bar B', 'Home Ranch']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-17 AC6: nothing waits for the file: the overview fits '
        'and shows its markers while it is read, and the lines join the '
        'scene when it is, with no camera move', (tester) async {
      final (f, _, _) = await twoPlaced();
      final reading = Completer<ReferenceLinesData>();
      await pumpWith(tester, f, [
        referenceLinesProvider.overrideWith((ref) => reading.future),
      ]);
      await openMapTab(tester);
      await enterOverview(tester);
      expect(f.surface.camera!.moves, hasLength(1));
      await setZoom(tester, f, 9);
      expect(linesOf(f), isEmpty);
      expect(markerLabels(f), ['Bar B', 'Home Ranch']);

      reading.complete(diskReferenceLines());
      await tester.pumpAndSettle();
      expectOutline(linesOf(f));
      expect(markerLabels(f), ['Bar B', 'Home Ranch']);
      expect(f.surface.camera!.moves, hasLength(1));
    });
  });

  group('S04-17 AC7: the same line objects in every scene', () {
    testWidgets('S04-17 AC7: after the markers regroup and after a marker is '
        'selected the scene has the same line object; past maxZoom none, '
        'and the same object again on the way back', (tester) async {
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      await setZoom(tester, f, 6);
      expectOutline(linesOf(f));
      final texas = linesOf(f).single;
      final scene = f.surface.scene;

      // A regroup: another scene, the same line.
      await setZoom(tester, f, 9.5);
      expect(identical(f.surface.scene, scene), isFalse);
      expect(identical(linesOf(f).single, texas), isTrue);

      // A marker selected while its sheet is open.
      final anchor = f.surface.scene.properties.first.propertyId;
      await tapMarker(tester, f, anchor);
      expect(f.surface.scene.properties.last.selected, isTrue);
      expect(identical(linesOf(f).single, texas), isTrue);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await setZoom(tester, f, 10.5);
      expect(linesOf(f), isEmpty);
      await setZoom(tester, f, 10);
      expect(identical(linesOf(f).single, texas), isTrue);
    });
  });
}
