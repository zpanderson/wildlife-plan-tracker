import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';

const _others = {
  MapFeatureType.otherPoint,
  MapFeatureType.otherLine,
  MapFeatureType.otherArea,
};

void main() {
  group('S04-6 AC1: featureSymbol', () {
    test('S04-6 AC1: each specific type gives its own symbol, named as the '
        'type, whatever the activity', () {
      for (final type in MapFeatureType.values) {
        if (_others.contains(type)) continue;
        for (final activity in [null, ...Activity.values]) {
          final symbol = featureSymbol(type, activity);
          expect(symbol.name, type.name, reason: '$type, $activity');
        }
      }
    });

    test('S04-6 AC1: "Other point", "Other line" and "Other area" give the '
        "activity's symbol, or noActivity with no activity", () {
      for (final type in _others) {
        for (final activity in Activity.values) {
          expect(
            featureSymbol(type, activity).name,
            activity.name,
            reason: '$type, $activity',
          );
          expect(activitySymbol(activity).name, activity.name);
        }
        expect(featureSymbol(type, null), MapSymbol.noActivity);
      }
      expect(activitySymbol(null), MapSymbol.noActivity);
      expect(
        featureSymbol(MapFeatureType.otherPoint, Activity.predatorControl),
        MapSymbol.predatorControl,
      );
    });

    test('S04-6 AC1: MapSymbol has one value per specific type, one per '
        'activity and noActivity, no "property", and no two names alike', () {
      final expected = [
        for (final type in MapFeatureType.values)
          if (!_others.contains(type)) type.name,
        for (final activity in Activity.values) activity.name,
        'noActivity',
      ];
      // 16 specific types since S04-8 added Trap and Erosion structure.
      expect(expected, hasLength(16 + 7 + 1));
      final names = [for (final symbol in MapSymbol.values) symbol.name];
      expect(names, unorderedEquals(expected));
      expect(names.toSet(), hasLength(names.length));
      expect(names, isNot(contains('property')));
      // No type and activity share a stored name, so the names can't clash.
      expect(
        {for (final t in MapFeatureType.values) t.name}
            .intersection({for (final a in Activity.values) a.name}),
        isEmpty,
      );
    });
  });
}
