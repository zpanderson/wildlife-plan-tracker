// S04-8: Trap and Erosion structure, two point types (design 4.4, O28).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

/// The names v0.3.0 knows: every type but the two new ones.
final _v030Names = {
  for (final type in MapFeatureType.values)
    if (type != MapFeatureType.trap && type != MapFeatureType.erosionStructure)
      type.name: type,
};

void main() {
  group('S04-8 AC1: the two types', () {
    test('S04-8 AC1: 19 types; Trap and Erosion structure are points, after '
        'Gate and before "Other point", with their labels, default names and '
        'activities', () {
      expect(MapFeatureType.values, hasLength(19));
      final points = [
        for (final type in MapFeatureType.values)
          if (type.kind == GeometryKind.point) type,
      ];
      expect(points, hasLength(10));
      expect(points.sublist(points.length - 4), [
        MapFeatureType.gate,
        MapFeatureType.trap,
        MapFeatureType.erosionStructure,
        MapFeatureType.otherPoint,
      ]);
      const trap = MapFeatureType.trap;
      expect(
        (trap.name, trap.label, trap.defaultName, trap.suggestedActivity),
        ('trap', 'Trap', 'Trap', Activity.predatorControl),
      );
      const dam = MapFeatureType.erosionStructure;
      expect(
        (dam.name, dam.label, dam.defaultName, dam.suggestedActivity),
        (
          'erosionStructure',
          'Erosion structure',
          'Erosion structure',
          Activity.erosionControl,
        ),
      );
    });
  });

  group('S04-8 AC2: a build without the types (D16, D17)', () {
    test('S04-8 AC2: this build reads "trap" and "erosionStructure" as '
        'themselves on a point, and as the kind\'s "other" type on a line or '
        'an area', () {
      for (final type in [
        MapFeatureType.trap,
        MapFeatureType.erosionStructure,
      ]) {
        expect(MapFeatureType.fromName(type.name, GeometryKind.point), type);
        expect(
          MapFeatureType.fromName(type.name, GeometryKind.line),
          MapFeatureType.otherLine,
        );
        expect(
          MapFeatureType.fromName(type.name, GeometryKind.area),
          MapFeatureType.otherArea,
        );
      }
    });

    test('S04-8 AC2: with the names removed from the lookup, a feature '
        'stored as "trap" reads as "Other point"', () {
      for (final name in ['trap', 'erosionStructure']) {
        expect(
          MapFeatureType.fromName(name, GeometryKind.point, known: _v030Names),
          MapFeatureType.otherPoint,
          reason: name,
        );
      }
      // The other names still read as before.
      expect(
        MapFeatureType.fromName('gate', GeometryKind.point, known: _v030Names),
        MapFeatureType.gate,
      );
    });

    test('S04-8 AC2: saving another of its fields keeps the stored name; '
        'choosing another type stores that type\'s', () {
      for (final name in ['trap', 'erosionStructure']) {
        final readAs = MapFeatureType.fromName(
          name,
          GeometryKind.point,
          known: _v030Names,
        );
        // The form keeps the type it read: "Other point".
        expect(
          typeNameToStore(storedName: name, readAs: readAs, saved: readAs),
          name,
        );
        expect(
          typeNameToStore(
            storedName: name,
            readAs: readAs,
            saved: MapFeatureType.feeder,
          ),
          'feeder',
        );
      }
      // The same rule for any name this build doesn't know (S03-10 AC4).
      expect(
        typeNameToStore(
          storedName: 'windmill',
          readAs: MapFeatureType.otherPoint,
          saved: MapFeatureType.otherPoint,
        ),
        'windmill',
      );
    });
  });

  group('S04-8 AC3: their symbols', () {
    test('S04-8 AC3: MapSymbol has trap and erosionStructure, which '
        'featureSymbol gives for the two types whatever the activity', () {
      expect(MapSymbol.trap.name, 'trap');
      expect(MapSymbol.erosionStructure.name, 'erosionStructure');
      for (final activity in [null, ...Activity.values]) {
        expect(featureSymbol(MapFeatureType.trap, activity), MapSymbol.trap);
        expect(
          featureSymbol(MapFeatureType.erosionStructure, activity),
          MapSymbol.erosionStructure,
        );
      }
    });

    test('S04-8 AC3: their defaults are the box trap and the dam', () {
      expect(
        SymbolChoices.none.pictureFor(MapSymbol.trap).id,
        'game-icons:box-trap',
      );
      expect(
        SymbolChoices.none.pictureFor(MapSymbol.erosionStructure).id,
        'game-icons:dam',
      );
    });

    test('S04-8 AC3: a choice stored for "trap" before this story, kept and '
        'ignored then, now shows', () {
      final choices = SymbolChoices({
        'trap': 'game-icons:wolf-trap',
        'erosionStructure': 'mdi:slope-downhill',
      });
      expect(choices.pictureFor(MapSymbol.trap).id, 'game-icons:wolf-trap');
      expect(
        choices.pictureFor(MapSymbol.erosionStructure).id,
        'mdi:slope-downhill',
      );
    });
  });
}
