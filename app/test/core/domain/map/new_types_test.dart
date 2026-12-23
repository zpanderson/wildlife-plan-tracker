// Types added since v0.3.0: Trap and Erosion structure (S04-8; design 4.4,
// O28), Bat house and Raptor pole (S13-2; map-work.md 4.4).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

/// The names v0.3.0 knows: every type but those added since.
final _v030Names = {
  for (final type in MapFeatureType.values)
    if (!const {
      MapFeatureType.trap,
      MapFeatureType.erosionStructure,
      MapFeatureType.batHouse,
      MapFeatureType.raptorPole,
    }.contains(type))
      type.name: type,
};

void main() {
  group('S04-8 AC1: the two types', () {
    test('S04-8 AC1: 21 types; Trap and Erosion structure are points, after '
        'Gate and before "Other point", with their labels, default names and '
        'activities', () {
      // 19, and S13-2's two after Nest box.
      expect(MapFeatureType.values, hasLength(21));
      final points = [
        for (final type in MapFeatureType.values)
          if (type.kind == GeometryKind.point) type,
      ];
      expect(points, hasLength(12));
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

  group('S13-2: Bat house and Raptor pole', () {
    const added = {
      'batHouse': MapFeatureType.batHouse,
      'raptorPole': MapFeatureType.raptorPole,
    };

    test('S13-2: their stored names are permanent, and they follow Nest box '
        'as supplemental shelter points', () {
      for (final MapEntry(key: name, value: type) in added.entries) {
        expect(type.name, name);
        expect(MapFeatureType.fromName(name, GeometryKind.point), type);
        expect(type.suggestedActivity, Activity.supplementalShelter);
      }
      final first = MapFeatureType.nestBox.index;
      expect(MapFeatureType.values.sublist(first, first + 3), [
        MapFeatureType.nestBox,
        MapFeatureType.batHouse,
        MapFeatureType.raptorPole,
      ]);
      expect(
        defaultFeatureName(MapFeatureType.batHouse, const []),
        'Bat house 1',
      );
      expect(
        defaultFeatureName(MapFeatureType.raptorPole, const ['Raptor pole 4']),
        'Raptor pole 5',
      );
    });

    test('S13-2: a version without them reads each as "Other point", and '
        'keeps its name when another field is saved', () {
      for (final name in added.keys) {
        final readAs = MapFeatureType.fromName(
          name,
          GeometryKind.point,
          known: _v030Names,
        );
        expect(readAs, MapFeatureType.otherPoint);
        expect(
          typeNameToStore(storedName: name, readAs: readAs, saved: readAs),
          name,
        );
      }
    });

    test('S13-2: each has a picture of its own', () {
      expect(SymbolChoices.none.pictureFor(MapSymbol.batHouse).id, 'mdi:bat');
      expect(SymbolChoices.none.pictureFor(MapSymbol.raptorPole).id, 'mdi:owl');
    });
  });
}
