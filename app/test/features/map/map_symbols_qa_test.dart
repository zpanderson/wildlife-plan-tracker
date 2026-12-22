// QA for S04-6 (round 4): the moving point's picture, an activity's and
// "No activity"'s choice reaching every renderer alike, the map screen end
// to end, the library's edge cases, and the bundled license text's hash.
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_licenses.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_legend.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_credits.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/feature_badge.dart';
import 'package:wildlife_plan_tracker/core/map/feature_icons.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/feature_helpers.dart' show openLegendFromLayers;
import '../../support/symbol_finders.dart';
import '../../support/test_app.dart';
import 'add_point_test.dart' show PointTestApp, openMap;

const _boar = 'game-icons:boar';
const _barrel = 'game-icons:barrel';
const _crosshair = 'game-icons:crosshair';
const _pin = 'material:place';

MapFeatureInfo _point(String id, MapFeatureType type, Activity? activity) =>
    MapFeatureInfo(
      id: id,
      type: type,
      name: id,
      activity: activity,
      geometry: PointGeometry(GeoPoint(30.76, -98.69)),
    );

ScenePoint _scenePoint(MapScene scene, String id) =>
    scene.points.singleWhere((p) => p.featureId == id);

Widget _onCard(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Future<void> _pumpSheet(WidgetTester tester, SymbolChoices choices) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final app = TestApp();
  final property = await app.addProperty('Home Ranch');
  await app.setLastProperty(property.id);
  await tester.pumpWidget(
    ProviderScope(
      overrides: app.overrides,
      child: MaterialApp(
        home: Scaffold(
          body: MapFiltersSheet(
            propertyId: property.id,
            initial: MapFilter.none(),
            choices: choices,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  group('QA S04-6 AC5: the point being moved', () {
    final features = [
      _point('trap', MapFeatureType.otherPoint, Activity.predatorControl),
      _point('feeder', MapFeatureType.feeder, Activity.supplementalFood),
      _point('pin', MapFeatureType.otherPoint, null),
      _point('gate', MapFeatureType.gate, null),
    ];

    for (final choices in [
      SymbolChoices.none,
      SymbolChoices({'feeder': _barrel, 'noActivity': _crosshair}),
    ]) {
      test('QA S04-6 AC5: a moving point carries the symbol and picture it '
          'has when still, with $choices', () {
        final scene = buildMapScene(
          features,
          null,
          MapFilter.none(),
          null,
          choices: choices,
        );
        for (final feature in features) {
          final still = _scenePoint(scene, feature.id);
          final moving = movingScenePoint(feature, null, choices);
          expect(moving.symbol, still.symbol, reason: feature.id);
          expect(moving.picture, still.picture, reason: feature.id);
          expect(
            moving.symbol,
            featureSymbol(feature.type, feature.activity),
            reason: feature.id,
          );
        }
      });
    }

    test('QA S04-6 AC5: the moving point follows the choices it is given', () {
      final feeder = features[1];
      expect(
        movingScenePoint(feeder, null, SymbolChoices.none).picture.id,
        'material:propane_tank',
      );
      expect(
        movingScenePoint(
          feeder,
          GeoPoint(30.7, -98.6),
          SymbolChoices({'feeder': _barrel}),
        ).picture.id,
        _barrel,
      );
      expect(
        movingScenePoint(features[0], null, SymbolChoices.none).picture.id,
        _boar,
      );
    });
  });

  group("QA S04-6 AC6, AC7: an activity's choice reaches every renderer", () {
    // Predator control set to the barrel: what an "Other point" of that
    // activity shows, so the scene, the badge, the legend, the chips all
    // follow it, and the specific types don't.
    final choices = SymbolChoices({'predatorControl': _barrel});

    test('QA S04-6 AC6: the scene: the "Other point" with Predator control '
        'shows the barrel; a feeder with Predator control keeps its own', () {
      final scene = buildMapScene(
        [
          _point('trap', MapFeatureType.otherPoint, Activity.predatorControl),
          _point('feeder', MapFeatureType.feeder, Activity.predatorControl),
        ],
        null,
        MapFilter.none(),
        null,
        choices: choices,
      );
      expect(_scenePoint(scene, 'trap').picture.id, _barrel);
      expect(_scenePoint(scene, 'trap').symbol, MapSymbol.predatorControl);
      expect(_scenePoint(scene, 'feeder').picture.id, 'material:propane_tank');
      expect(_scenePoint(scene, 'feeder').symbol, MapSymbol.feeder);
    });

    testWidgets('QA S04-6 AC6, AC7: the legend\'s Predator control row and '
        'the badge show the barrel; other rows keep their defaults', (
      tester,
    ) async {
      await tester.pumpWidget(
        _onCard(
          Column(
            children: [
              FeatureBadge(
                key: const ValueKey('badge'),
                picture: choices.pictureFor(
                  featureSymbol(
                    MapFeatureType.otherPoint,
                    Activity.predatorControl,
                  ),
                ),
                activity: Activity.predatorControl,
              ),
              MapLegendCard(
                legend: MapLegend(
                  activities: [Activity.predatorControl, Activity.census],
                  noActivity: true,
                  pointTypes: [MapFeatureType.feeder],
                ),
                choices: choices,
                onClose: () {},
              ),
            ],
          ),
        ),
      );
      expect(pictureIdsIn(tester, _key('badge')), [_barrel]);
      expect(pictureIdsIn(tester, _key('legend-activity-predatorControl')), [
        _barrel,
      ]);
      expect(pictureIdsIn(tester, _key('legend-activity-census')), [
        defaultPictureOf(MapSymbol.census).id,
      ]);
      expect(pictureIdsIn(tester, _key('legend-no-activity')), [_pin]);
      expect(pictureIdsIn(tester, _key('legend-type-feeder')), [
        'material:propane_tank',
      ]);
    });

    testWidgets("QA S04-6 AC7: the filter sheet's Predator control chip shows "
        'the barrel on the red disc; the type chips keep theirs', (
      tester,
    ) async {
      await _pumpSheet(tester, choices);
      final chip = _key('filter-activity-predatorControl');
      final swatch = tester.widget<ActivitySwatch>(
        find.descendant(of: chip, matching: find.byType(ActivitySwatch)),
      );
      expect(swatch.picture.id, _barrel);
      expect(swatch.color, Color(activityColor(Activity.predatorControl)));
      expect(pictureIdsIn(tester, _key('filter-type-otherPoint')), [_pin]);
      expect(pictureIdsIn(tester, _key('filter-type-feeder')), [
        'material:propane_tank',
      ]);
    });
  });

  group('QA S04-6 AC6: "No activity" changed (Q173)', () {
    final choices = SymbolChoices({'noActivity': _crosshair});

    testWidgets('QA S04-6 AC6: the three "Other" type chips and the '
        '"No activity" chip show the changed picture; a specific type '
        'keeps its own', (tester) async {
      await _pumpSheet(tester, choices);
      for (final type in [
        MapFeatureType.otherPoint,
        MapFeatureType.otherLine,
        MapFeatureType.otherArea,
      ]) {
        expect(pictureIdsIn(tester, _key('filter-type-${type.name}')), [
          _crosshair,
        ], reason: type.name);
      }
      expect(pictureIdsIn(tester, _key('filter-activity-none')), [_crosshair]);
      expect(pictureIdsIn(tester, _key('filter-type-gate')), [
        defaultPictureOf(MapSymbol.gate).id,
      ]);
    });

    test('QA S04-6 AC6: the scene: an "Other point" with no activity shows '
        'the changed picture; a gate with no activity keeps its own', () {
      final scene = buildMapScene(
        [
          _point('pin', MapFeatureType.otherPoint, null),
          _point('gate', MapFeatureType.gate, null),
        ],
        null,
        MapFilter.none(),
        null,
        choices: choices,
      );
      expect(_scenePoint(scene, 'pin').picture.id, _crosshair);
      expect(
        _scenePoint(scene, 'gate').picture,
        defaultPictureOf(MapSymbol.gate),
      );
    });
  });

  group('QA S04-6 AC6, AC7: the map screen end to end', () {
    testWidgets('QA S04-6 AC6, AC7: stored points reach the surface with '
        'their pictures, and the legend has the boar on Predator control\'s '
        'row and no "Other point" row', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(
        property.id,
        'Hog trap',
        GeoPoint(30.76, -98.69),
        type: MapFeatureType.otherPoint,
        activity: Activity.predatorControl,
      );
      await map.addPoint(property.id, 'Feeder 1', GeoPoint(30.77, -98.68));
      await map.addPoint(
        property.id,
        'Marker',
        GeoPoint(30.75, -98.70),
        type: MapFeatureType.otherPoint,
        activity: null,
      );
      await map.pump(tester);
      await openMap(tester);

      expect(map.surface.scene.points, hasLength(3));
      final byName = {
        for (final point in map.surface.scene.points)
          '${point.type.name}/${point.symbol.name}': point.picture.id,
      };
      expect(byName, {
        'otherPoint/predatorControl': _boar,
        'feeder/feeder': 'material:propane_tank',
        'otherPoint/noActivity': _pin,
      });
      final trap = map.surface.scene.points.singleWhere(
        (p) => p.symbol == MapSymbol.predatorControl,
      );
      expect(trap.color, activityColor(Activity.predatorControl));

      await openLegendFromLayers(tester);
      expect(pictureIdsIn(tester, _key('legend-activity-predatorControl')), [
        _boar,
      ]);
      expect(pictureIdsIn(tester, _key('legend-no-activity')), [_pin]);
      expect(pictureIdsIn(tester, _key('legend-type-feeder')), [
        'material:propane_tank',
      ]);
      expect(_key('legend-type-otherPoint'), findsNothing);
    });
  });

  group('QA S04-6 AC3, AC4: library edge cases', () {
    test('QA S04-6 AC4: the property marker\'s id, an empty id, a null id '
        'and an id of the wrong case all give the default', () {
      for (final stored in ['material:home', '', null, 'GAME-ICONS:BARREL']) {
        expect(
          SymbolChoices({'feeder': stored}).pictureFor(MapSymbol.feeder),
          defaultPictureOf(MapSymbol.feeder),
          reason: '$stored',
        );
      }
    });

    test('QA S04-6 AC4: a glyph can stand for a path default and a path for '
        'a glyph default', () {
      final choices = SymbolChoices({
        'waterSource': 'material:water_drop',
        'feeder': _barrel,
      });
      expect(
        choices.pictureFor(MapSymbol.waterSource),
        isA<GlyphPicture>().having((p) => p.glyph, 'glyph', 'water_drop'),
      );
      expect(choices.pictureFor(MapSymbol.feeder), isA<PathPicture>());
    });

    test('QA S04-6 AC3: the property marker is outside the library, its '
        'glyph is drawable, and no symbol defaults to it', () {
      expect(symbolPictures, isNot(contains(propertyMarkerPicture.id)));
      expect(materialGlyphs, contains(propertyMarkerPicture.glyph));
      for (final symbol in MapSymbol.values) {
        expect(
          defaultPictureOf(symbol).id,
          isNot(propertyMarkerPicture.id),
          reason: symbol.name,
        );
      }
    });

    test('QA S04-6 AC2: every MapSymbol name is a library symbol, and the '
        "library's symbols trap and erosionStructure are the ones S04-8 "
        'adds to MapSymbol', () {
      for (final symbol in MapSymbol.values) {
        expect(symbolSuggestions, contains(symbol.name));
      }
      expect(symbolSuggestions['trap']!.defaultPicture, 'game-icons:box-trap');
      expect(
        symbolSuggestions['erosionStructure']!.defaultPicture,
        'game-icons:dam',
      );
      // Round 4 ran before S04-8 and pinned that MapSymbol lacked them;
      // S04-8 adds them (round 5).
      expect(
        MapSymbol.values.map((s) => s.name),
        containsAll(['trap', 'erosionStructure']),
      );
      expect(
        symbolSuggestions.keys.toSet(),
        MapSymbol.values.map((s) => s.name).toSet(),
      );
    });
  });

  group('QA S04-6 AC9: credits follow the pictures', () {
    test('QA S04-6 AC9: a new game-icons.net author joins the line, and a '
        'set the links table lacks has no links', () {
      final extra = [
        ...symbolPictures.values,
        const PathPicture(
          id: 'game-icons:zz-test',
          label: 'Test',
          set: 'game-icons.net',
          viewBox: 512,
          paths: ['M0 0h1v1z'],
          author: 'Zeta',
          license: 'CC BY 3.0',
        ),
        const PathPicture(
          id: 'other:zz-test',
          label: 'Test',
          set: 'Other set',
          viewBox: 24,
          paths: ['M0 0h1v1z'],
          author: 'Someone',
          license: 'MIT',
        ),
      ];
      final credits = symbolCredits(extra);
      expect(
        credits.first.text,
        'Map icons by Delapouite, Lorc, Caro Asercion, Sbed, Skoll and '
        'Zeta, game-icons.net, CC BY 3.0',
      );
      final other = credits.singleWhere((c) => c.set == 'Other set');
      expect(other.home, isNull);
      expect(other.licenseLink, isNull);
    });

    test('QA S04-6 AC9: only glyphs give no lines', () {
      expect(symbolCredits([propertyMarkerPicture]), isEmpty);
      expect(symbolCredits(const []), isEmpty);
    });
  });

  group('QA S04-6 AC10: the bundled license text', () {
    test('QA S04-6 AC10: the file is the standard Apache License 2.0 text '
        '(sha256 pinned) and pubspec bundles its folder', () {
      final bytes = File(materialDesignIconsLicenseAsset).readAsBytesSync();
      expect(bytes, hasLength(11358));
      expect(
        sha256.convert(bytes).toString(),
        'cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30',
      );
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('    - assets/licenses/\n'));
      expect(materialDesignIconsLicenseAsset, startsWith('assets/licenses/'));
    });
  });
}
