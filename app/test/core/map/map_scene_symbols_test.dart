import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

MapFeatureInfo _point(String id, MapFeatureType type, [Activity? activity]) =>
    MapFeatureInfo(
      id: id,
      type: type,
      name: id,
      activity: activity,
      geometry: PointGeometry(GeoPoint(30.005, -97.995)),
    );

final _features = [
  _point('feeder 1', MapFeatureType.feeder, Activity.supplementalFood),
  _point('feeder 2', MapFeatureType.feeder),
  _point('gate', MapFeatureType.gate),
  _point('trap', MapFeatureType.otherPoint, Activity.predatorControl),
  _point('pin', MapFeatureType.otherPoint),
  _point('tank', MapFeatureType.waterSource, Activity.supplementalWater),
];

MapScene _scene([SymbolChoices choices = SymbolChoices.none]) =>
    buildMapScene(_features, null, MapFilter.none(), null, choices: choices);

void main() {
  group('S04-6 AC5: the scene carries each point\'s symbol and picture', () {
    test('S04-6 AC5: each ScenePoint has its symbol beside its type, and '
        'that symbol\'s default picture with no choices', () {
      final points = {for (final p in _scene().points) p.featureId: p};
      expect(points, hasLength(_features.length));
      final expected = {
        'feeder 1': MapSymbol.feeder,
        'feeder 2': MapSymbol.feeder,
        'gate': MapSymbol.gate,
        'trap': MapSymbol.predatorControl,
        'pin': MapSymbol.noActivity,
        'tank': MapSymbol.waterSource,
      };
      for (final MapEntry(:key, :value) in expected.entries) {
        final point = points[key]!;
        expect(point.symbol, value, reason: key);
        expect(point.picture, defaultPictureOf(value), reason: key);
      }
      expect(points['trap']!.type, MapFeatureType.otherPoint);
      expect(points['trap']!.picture.id, 'game-icons:boar');
      expect(points['pin']!.picture.id, 'material:place');
    });

    test('S04-6 AC5: with Feeder set to the barrel, the feeder points show '
        "the barrel and no other point's picture changes", () {
      final before = {for (final p in _scene().points) p.featureId: p};
      final after = {
        for (final p in _scene(
          SymbolChoices({'feeder': 'game-icons:barrel'}),
        ).points)
          p.featureId: p,
      };
      for (final id in before.keys) {
        if (id.startsWith('feeder')) {
          expect(after[id]!.picture.id, 'game-icons:barrel', reason: id);
          expect(before[id]!.picture.id, 'material:propane_tank');
        } else {
          expect(after[id]!.picture, before[id]!.picture, reason: id);
        }
        expect(after[id]!.symbol, before[id]!.symbol, reason: id);
        expect(after[id]!.color, before[id]!.color, reason: id);
      }
    });

    test('S04-6 AC5: map_scene.dart and the library it reads import no '
        'Flutter type (D21)', () {
      final flutter = RegExp(
        r'''^\s*(import|export)\s+['"](package:flutter|package:material_ui|dart:ui)''',
        multiLine: true,
      );
      for (final path in [
        'lib/core/map/map_scene.dart',
        'lib/core/domain/map/map_symbol.dart',
        'lib/core/domain/map/symbol_library.dart',
        'lib/core/domain/map/symbol_library_data.dart',
        'lib/core/domain/map/symbol_credits.dart',
      ]) {
        final source = File(path).readAsStringSync();
        expect(flutter.hasMatch(source), isFalse, reason: path);
      }
    });
  });
}
