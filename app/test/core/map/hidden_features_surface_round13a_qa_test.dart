// QA round 13a (second pass), S03-13 AC5 on the real surface (flutter_map,
// with a fake tile source; no network): a feature the filters hide can't be
// tapped where it would be drawn, whichever dimension hides it (activity,
// type, year or "No activity"); the tap is a plain tap on the map.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

import 'flutter_map_surface_drawing_test.dart' show Harness, mapCentre, p, plot;

/// A feeder about 70 px north of the centre at zoom 15.
final feeder = MapFeatureInfo(
  id: 'feeder',
  type: MapFeatureType.feeder,
  name: 'Feeder 1',
  activity: Activity.supplementalFood,
  geometry: PointGeometry(p(30.003, -98.0)),
);

/// A gate with no activity (O10), about 70 px south of the centre.
final gate = MapFeatureInfo(
  id: 'gate',
  type: MapFeatureType.gate,
  name: 'North gate',
  geometry: PointGeometry(p(29.997, -98.0)),
);

final features = [plot, feeder, gate];

/// Where each feature is tapped, found with nothing hidden.
Future<Map<String, Offset>> spots(WidgetTester tester) async {
  final harness = Harness(
    scene: buildMapScene(
      features,
      null,
      MapFilter.none(),
      null,
      choices: SymbolChoices.none,
    ),
  );
  await harness.pump(tester);
  final centre = mapCentre(tester);
  final result = {
    'plot': centre,
    'feeder': tester.getCenter(find.bySemanticsLabel('Feeder')),
    'gate': tester.getCenter(find.bySemanticsLabel('Gate')),
  };
  // With nothing hidden, each spot names its feature.
  for (final MapEntry(:key, :value) in result.entries) {
    await tester.tapAt(value);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(harness.calls.featureTaps.last, key);
  }
  expect(harness.calls.featureTaps, ['plot', 'feeder', 'gate']);
  expect(harness.calls.taps, isEmpty);
  return result;
}

void main() {
  final cases = <String, (MapFilter, Set<String>)>{
    'Supplemental food hidden': (
      MapFilter(hiddenActivities: [Activity.supplementalFood]),
      {'plot', 'feeder'},
    ),
    'the feeder type hidden': (
      MapFilter(hiddenTypes: [MapFeatureType.feeder]),
      {'feeder'},
    ),
    '"No activity" hidden': (MapFilter(hideNoActivity: true), {'gate'}),
    // Only the gate has work logged in 2026.
    'year 2026': (MapFilter(year: 2026), {'plot', 'feeder'}),
  };
  for (final MapEntry(key: label, value: (filter, hidden)) in cases.entries) {
    testWidgets('QA S03-13 AC5: with $label, a tap where a hidden feature '
        'would be is a tap on the map; the features on show still open', (
      tester,
    ) async {
      final at = await spots(tester);
      final harness = Harness(
        scene: buildMapScene(
          features,
          null,
          filter,
          null,
          entryYearsByFeature: const {
            'gate': {2026},
            'feeder': {2025},
          },
          choices: SymbolChoices.none,
        ),
      );
      await harness.pump(tester);
      expect(harness.scene.featureIds.toSet(), {
        for (final f in features)
          if (!hidden.contains(f.id)) f.id,
      });
      for (final f in features) {
        await tester.tapAt(at[f.id]!);
        await tester.pumpAndSettle(const Duration(milliseconds: 300));
      }
      expect(harness.calls.featureTaps, [
        for (final f in features)
          if (!hidden.contains(f.id)) f.id,
      ]);
      expect(harness.calls.taps, hasLength(hidden.length));
    });
  }
}
