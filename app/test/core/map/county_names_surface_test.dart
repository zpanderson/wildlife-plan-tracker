// S04-45 AC7, AC8 and AC11 (D21, D33): the scene's counties' names, how the
// real surface (flutter_map 8.3.2, blank tiles, no network) draws them,
// what the fake surface records, the names' measured widths against the
// rule's estimate, and a property's own map without reference lines or
// names.
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/county_names.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/county_name_label.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';

import '../../features/plan/plan_edit_qa_test.dart'
    show loadRoboto, materialFonts;
import '../../support/fake_map_surface.dart';
import 'overview_marker_surface_test.dart'
    show Harness, p, screenOf, single, tapAndWait;

final llano = SceneReferenceLabel(text: 'Llano', point: p(31.2, -98.6));
final collingsworth = SceneReferenceLabel(
  text: 'Collingsworth',
  point: p(30.8, -99.4),
);

final edge = SceneReferenceLine(
  id: 'texas',
  rings: [
    [p(30.9, -99.1), p(30.9, -98.9), p(31.1, -98.9)],
  ],
);

Finder get labelsLayer => find.byKey(const ValueKey('reference-labels-layer'));

Finder labelOf(String text) => find.descendant(
  of: labelsLayer,
  matching: find.byWidgetPredicate(
    (w) => w is CountyNameLabel && w.text == text,
  ),
);

/// The two texts of a drawn name: the outline, then the fill.
List<Text> textsOf(WidgetTester tester, String text) => tester
    .widgetList<Text>(
      find.descendant(of: labelOf(text), matching: find.byType(Text)),
    )
    .toList();

ScenePoint feederAt(GeoPoint point) => ScenePoint(
  featureId: 'f1',
  point: point,
  type: MapFeatureType.feeder,
  symbol: MapSymbol.feeder,
  picture: defaultPictureOf(MapSymbol.feeder),
  color: 0xFF2E7D32,
  outlineColor: pointOutlineColor,
  outlineWidth: pointOutlineWidth,
);

void main() {
  group('S04-45 AC8: the scene carries the names', () {
    test('S04-45 AC8: a name is a text and a point, equal by value', () {
      final a = SceneReferenceLabel(text: 'Llano', point: p(31.2, -98.6));
      expect(a, llano);
      expect(a.hashCode, llano.hashCode);
      expect(
        SceneReferenceLabel(text: 'Llano', point: p(31.2, -98.7)),
        isNot(llano),
      );
      expect(
        SceneReferenceLabel(text: 'Mason', point: p(31.2, -98.6)),
        isNot(llano),
      );
    });

    test('S04-45 AC8: empty by default, kept unmodifiable, and given by '
        'buildOverviewScene', () {
      expect(MapScene().referenceLabels, isEmpty);
      expect(MapScene.empty.referenceLabels, isEmpty);
      final scene = MapScene(referenceLabels: [llano]);
      expect(scene.referenceLabels, [llano]);
      expect(() => scene.referenceLabels.add(llano), throwsUnsupportedError);
      expect(buildOverviewScene(const []).referenceLabels, isEmpty);
      final overview = buildOverviewScene(
        const [],
        reference: [edge],
        referenceLabels: [llano, collingsworth],
      );
      expect(overview.referenceLabels, [llano, collingsworth]);
      expect(overview.reference, [edge]);
    });

    test('S04-45 AC8: every method that copies a scene carries the names, '
        'as it carries the reference lines', () {
      final scene = MapScene(
        reference: [edge],
        referenceLabels: [llano, collingsworth],
        points: [feederAt(p(31, -99))],
      );
      final copies = {
        'withMyLocation': scene.withMyLocation(p(31, -99)),
        'withMovingPoint': scene.withMovingPoint(feederAt(p(31.001, -99.001))),
        'hiding': scene.hiding(featureId: 'f1', withoutBoundary: true),
        'withSketch': scene.withSketch(null, const []),
      };
      for (final MapEntry(:key, :value) in copies.entries) {
        expect(value.referenceLabels, [llano, collingsworth], reason: key);
        expect(value.reference, [edge], reason: key);
      }
      // The copies that share lists share this one too.
      expect(
        identical(
          scene.withMyLocation(null).referenceLabels,
          scene.referenceLabels,
        ),
        isTrue,
      );
      expect(
        identical(
          scene.withSketch(null, const []).referenceLabels,
          scene.referenceLabels,
        ),
        isTrue,
      );
    });
  });

  group("S04-45 AC11: a property's own map", () {
    test("S04-45 AC11: buildMapScene, the property's own map, has no "
        'reference lines and no names', () {
      final feature = MapFeatureInfo(
        id: 'f1',
        type: MapFeatureType.feeder,
        name: 'Feeder',
        activity: null,
        geometry: PointGeometry(p(31, -99)),
      );
      final scene = buildMapScene(
        [feature],
        null,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      );
      expect(scene.points, hasLength(1));
      expect(scene.reference, isEmpty);
      expect(scene.referenceLabels, isEmpty);
    });
  });

  group('S04-45 AC8: the real surface draws the names', () {
    testWidgets('S04-45 AC8: one layer straight above the reference lines '
        'and under every other layer, taking no taps and outside the '
        "screen reader's tree", (tester) async {
      final harness = Harness(
        scene: MapScene(
          reference: [edge],
          referenceLabels: [llano, collingsworth],
          properties: [single('a', 'Alpha Ranch', p(31.0, -99.0))],
          points: [feederAt(p(31.05, -99.05))],
        ),
        featureTap: true,
      );
      await harness.pump(tester, zoom: 8);
      final children = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .children;
      expect(children[0], isA<TileLayer>());
      expect(children[1].key, const ValueKey('reference-layer'));
      expect(children[2].key, const ValueKey('reference-labels-layer'));
      expect(children[2], isA<IgnorePointer>());
      expect((children[2] as IgnorePointer).ignoring, isTrue);
      // Every other layer comes after it.
      expect(
        children.indexWhere(
          (c) =>
              c is MarkerLayer &&
              c.markers.any((m) => m.key == const ValueKey('property-a')),
        ),
        greaterThan(2),
      );
      expect(
        children.indexWhere(
          (c) =>
              c is MarkerLayer &&
              c.markers.any((m) => m.key == const ValueKey('point-f1')),
        ),
        greaterThan(2),
      );
      expect(labelsLayer, findsOneWidget);
      expect(
        find.descendant(
          of: labelsLayer,
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
      expect(labelOf('Llano'), findsOneWidget);
      expect(labelOf('Collingsworth'), findsOneWidget);

      // Not in the screen reader's tree.
      final semantics = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(RegExp('Llano|Collingsworth')),
        findsNothing,
      );
      expect(find.bySemanticsLabel(RegExp('Alpha Ranch')), findsWidgets);
      semantics.dispose();

      // A tap on a name is the map's.
      await tapAndWait(tester, screenOf(tester, llano.point));
      expect(harness.calls.taps, hasLength(1));
      expect(harness.calls.featureTaps, isEmpty);
      expect(harness.calls.propertyTaps, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets("S04-45 AC8: at zoom 8 each name's center is on its point "
        '(within 1 dp), in the names\' style: 11 sp, white over a dark '
        'outline, no pill', (tester) async {
      final harness = Harness(
        scene: MapScene(referenceLabels: [llano, collingsworth]),
      );
      await harness.pump(tester, zoom: 8);
      for (final label in [llano, collingsworth]) {
        final at = screenOf(tester, label.point);
        final drawn = tester.getCenter(labelOf(label.text));
        expect((drawn - at).distance, lessThanOrEqualTo(1), reason: label.text);
        // Off the map's center, so the point was projected.
        expect(
          (at - tester.getCenter(find.byType(FlutterMap))).distance,
          greaterThan(40),
        );
        final [outline, fill] = textsOf(tester, label.text);
        expect(fill.data, label.text);
        expect(fill.style!.fontSize, 11);
        expect(fill.style!.color, const Color(0xFFFFFFFF));
        expect(outline.style!.fontSize, 11);
        final stroke = outline.style!.foreground!;
        expect(stroke.style, PaintingStyle.stroke);
        expect(stroke.color.toARGB32(), countyNameOutlineColor);
        expect(stroke.color.computeLuminance(), lessThan(0.05));
        expect(stroke.strokeWidth, countyNameOutlineWidth);
        // No pill: nothing is painted behind the text.
        expect(
          find.descendant(
            of: labelOf(label.text),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox ||
                  w is ColoredBox ||
                  w is Material ||
                  w is Card ||
                  w is PhysicalModel,
            ),
          ),
          findsNothing,
        );
      }
      expect(countyNameColor, 0xFFFFFFFF);
      expect(countyNameStyle.fontSize, countyNameFontSize);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('S04-45 AC8: at ${scale}x text, a name is never cut short '
          'or wrapped', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final harness = Harness(
          scene: MapScene(referenceLabels: [llano, collingsworth]),
        );
        await harness.pump(tester, zoom: 8);
        for (final label in [llano, collingsworth]) {
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            find.descendant(
              of: labelOf(label.text),
              matching: find.byType(RichText),
            ),
          )) {
            expect(paragraph.didExceedMaxLines, isFalse);
            expect(
              paragraph.size.width,
              greaterThanOrEqualTo(
                paragraph.getMaxIntrinsicWidth(double.infinity) - 0.01,
              ),
              reason: label.text,
            );
            expect(paragraph.size.height, lessThan(30 * scale));
          }
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('S04-45 AC8: no names, no layer; the names change with the '
        'scene, and the reference layer is kept', (tester) async {
      final harness = Harness(scene: MapScene(reference: [edge]));
      await harness.pump(tester, zoom: 8);
      expect(labelsLayer, findsNothing);
      final lines = tester.widget(
        find.byKey(const ValueKey('reference-layer')),
      );

      harness.scene = MapScene(reference: [edge], referenceLabels: [llano]);
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      expect(labelOf('Llano'), findsOneWidget);
      expect(labelOf('Collingsworth'), findsNothing);
      expect(
        identical(
          tester.widget(find.byKey(const ValueKey('reference-layer'))),
          lines,
        ),
        isTrue,
      );

      // A new scene with the same name objects (a marker selected, say)
      // keeps the names' layer; another name builds it again.
      final layer = tester.widget(labelsLayer);
      harness.scene = MapScene(
        reference: [edge],
        referenceLabels: [llano],
        properties: [single('a', 'Alpha Ranch', p(31.0, -99.0))],
      );
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      expect(identical(tester.widget(labelsLayer), layer), isTrue);
      harness.scene = MapScene(
        reference: [edge],
        referenceLabels: [llano, collingsworth],
      );
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      expect(identical(tester.widget(labelsLayer), layer), isFalse);
      expect(labelOf('Collingsworth'), findsOneWidget);

      harness.scene = MapScene(reference: [edge]);
      await tester.pumpWidget(harness.build());
      await tester.pumpAndSettle();
      expect(labelsLayer, findsNothing);
    });
  });

  group('S04-45 AC8: the fake surface records the names', () {
    testWidgets('S04-45 AC8: FakeMapSurface keeps the names each surface was '
        'given', (tester) async {
      final fake = FakeMapSurface();
      Widget app(MapScene scene) => ProviderScope(
        overrides: [fake.override],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => MapSurface(
              layer: diskBaseLayers().defaultLayer,
              scene: scene,
              controller: MapSurfaceController(),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(MapScene(referenceLabels: [llano])));
      expect(fake.referenceLabels, [llano]);
      await tester.pumpWidget(app(MapScene()));
      expect(fake.referenceLabels, isEmpty);
      expect(fake.labelsAtBuild.first, [llano]);
      expect(fake.labelsAtBuild.last, isEmpty);
    });
  });

  group("S04-45 AC7: the names' widths against the rule's", () {
    for (final scale in [1.0, 1.3]) {
      testWidgets("S04-45 AC7: at ${scale}x text, Flutter's measured width of "
          "each of the 254 names, drawn in the names' style, is no more than "
          "the rule's width", (tester) async {
        final fonts = materialFonts();
        if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
        await tester.runAsync(() => loadRoboto(fonts));
        final counties = parseReferenceLines(
          File('assets/map/reference_lines.json').readAsStringSync(),
        ).counties;
        expect(counties, hasLength(254));
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        // In the app's theme, as on the map: the names inherit its font.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final c in counties)
                      UnconstrainedBox(
                        alignment: Alignment.centerLeft,
                        child: CountyNameLabel(c.name, key: ValueKey(c.fips)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final first = tester.firstWidget<Text>(
          find.descendant(
            of: find.byKey(ValueKey(counties.first.fips)),
            matching: find.byType(Text),
          ),
        );
        final style = DefaultTextStyle.of(
          tester.element(find.byKey(ValueKey(counties.first.fips))),
        ).style.merge(first.style);
        expect(style.fontFamily, 'Roboto');
        expect(style.fontSize, 11);
        for (final c in counties) {
          final measured = tester.getSize(find.byKey(ValueKey(c.fips))).width;
          final paragraph = tester.renderObject<RenderParagraph>(
            find
                .descendant(
                  of: find.byKey(ValueKey(c.fips)),
                  matching: find.byType(RichText),
                )
                .last,
          );
          // The real text, not the test font's squares.
          expect(paragraph.text.style?.fontSize, 11);
          expect(
            measured,
            lessThanOrEqualTo(countyNameBoxSize(c.name, scale).width),
            reason: c.name,
          );
          expect(measured, greaterThan(0));
        }
      });
    }
  });
}
