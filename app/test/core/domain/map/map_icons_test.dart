// S04-9: the rules of the "Map icons" screen and its picker (AC6 to AC8,
// Q175), and `SymbolChoices.isChanged` and `changedCount`. Pure Dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_icons.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

void main() {
  group('S04-9 AC6: the rows of "Map icons"', () {
    final rows = mapIconRows();

    test('S04-9 AC6: every MapSymbol of this build once, grouped Points, '
        'Lines, Areas, then Activities with "No activity" last', () {
      expect(rows.map((row) => row.symbol), unorderedEquals(MapSymbol.values));
      expect(rows.map((row) => row.symbol).toSet(), hasLength(rows.length));
      final groups = [for (final row in rows) row.group];
      expect(groups, [...groups]..sort((a, b) => a.index.compareTo(b.index)));
      expect(
        [for (final row in rows) row.label],
        [
          'Feeder',
          'Water source',
          'Nest box or bird house',
          // S13-2's two.
          'Bat house',
          'Raptor pole',
          'Blind or stand',
          'Game camera',
          'Photo point',
          'Gate',
          // S04-8's two point types, after Gate.
          'Trap',
          'Erosion structure',
          'Spotlight route',
          'Fence',
          'Road',
          'Food plot',
          'Brush treatment',
          'Burn unit',
          'Pasture',
          'Habitat control',
          'Erosion control',
          'Predator control',
          'Supplemental water',
          'Supplemental food',
          'Supplemental shelter',
          'Census counts',
          'No activity',
        ],
      );
      expect(rows.last.symbol, MapSymbol.noActivity);
      expect(
        [for (final group in MapIconGroup.values) group.label],
        ['Points', 'Lines', 'Areas', 'Activities'],
      );
    });

    test("S04-9 AC6: a type's disc is its preset activity's (gray with "
        "none); an activity's is its own; \"No activity\" is gray", () {
      MapIconRow row(MapSymbol symbol) => mapIconRowOf(symbol);
      expect(row(MapSymbol.feeder).discActivity, Activity.supplementalFood);
      expect(row(MapSymbol.feeder).group, MapIconGroup.points);
      expect(row(MapSymbol.gate).discActivity, isNull);
      expect(row(MapSymbol.fence).group, MapIconGroup.lines);
      expect(row(MapSymbol.pasture).group, MapIconGroup.areas);
      for (final activity in Activity.values) {
        final r = row(activitySymbol(activity));
        expect(r.discActivity, activity);
        expect(r.group, MapIconGroup.activities);
        expect(r.label, activity.label);
      }
      expect(row(MapSymbol.noActivity).discActivity, isNull);
    });
  });

  group('S04-9 AC7: the picker\'s pictures', () {
    test('S04-9 AC7: "Suggested" is the symbol\'s suggestions, the default '
        'first; "All icons" is the rest of the library, none shown twice', () {
      for (final symbol in MapSymbol.values) {
        final offered = mapIconChoices(symbol);
        expect(offered.suggested.first, defaultPictureOf(symbol));
        expect([
          for (final p in offered.suggested) p.id,
        ], symbolSuggestions[symbol.name]!.suggested);
        final all = [
          for (final p in [...offered.suggested, ...offered.others]) p.id,
        ];
        expect(all.toSet(), hasLength(all.length), reason: symbol.name);
        expect(all.toSet(), symbolPictures.keys.toSet(), reason: symbol.name);
      }
    });

    test('S04-9 AC7, Q175: "All icons" is by label, then set (Material '
        'icons, game-icons.net, Material Design Icons), then id', () {
      final others = mapIconChoices(MapSymbol.gate).others;
      for (var i = 1; i < others.length; i++) {
        expect(
          comparePictures(others[i - 1], others[i]),
          lessThan(0),
          reason: '${others[i - 1].id} before ${others[i].id}',
        );
      }
      final labels = [for (final p in others) p.label.toLowerCase()];
      expect(labels, [...labels]..sort());
      final tractors = [
        for (final p in others)
          if (p.label == 'Tractor') p.id,
      ];
      expect(tractors, [
        'material:agriculture',
        'game-icons:farm-tractor',
        'mdi:tractor-variant',
      ]);
      final roads = [
        for (final p in mapIconChoices(MapSymbol.feeder).others)
          if (p.label == 'Road') p.id,
      ];
      expect(roads, ['game-icons:road', 'mdi:road', 'mdi:road-variant']);
    });
  });

  group('S04-9 AC10, Q175: spoken labels', () {
    test('S04-9 AC10: a label no other picture has is read as it is', () {
      expect(
        spokenPictureLabel(symbolPictures['game-icons:barrel']!),
        'Barrel',
      );
      expect(spokenPictureLabel(symbolPictures['game-icons:boar']!), 'Boar');
    });

    test('S04-9 AC10: pictures that share a label read their place among '
        'them, in the "All icons" order', () {
      String spoken(String id) => spokenPictureLabel(symbolPictures[id]!);
      expect(spoken('game-icons:road'), 'Road, 1 of 3');
      expect(spoken('mdi:road'), 'Road, 2 of 3');
      expect(spoken('mdi:road-variant'), 'Road, 3 of 3');
      expect(spoken('game-icons:corn'), 'Corn, 1 of 3');
      expect(spoken('game-icons:triple-corn'), 'Corn, 2 of 3');
      expect(spoken('mdi:corn'), 'Corn, 3 of 3');
      expect(spoken('material:agriculture'), 'Tractor, 1 of 3');
      expect(spoken('material:fence'), 'Fence, 1 of 2');
      expect(spoken('mdi:fence'), 'Fence, 2 of 2');
    });

    test('S04-9 AC10: no two pictures of the library read the same', () {
      final spoken = [
        for (final picture in symbolPictures.values)
          spokenPictureLabel(picture),
      ];
      expect(spoken.toSet(), hasLength(spoken.length));
    });
  });

  group('S04-9 AC6, AC8: changed symbols', () {
    test('S04-9 AC6: a chosen picture other than the default is changed and '
        'counted', () {
      final choices = SymbolChoices({
        'feeder': 'game-icons:barrel',
        'predatorControl': 'game-icons:wolf-head',
        'gate': 'game-icons:open-gate',
      });
      expect(choices.isChanged(MapSymbol.feeder), isTrue);
      expect(choices.isChanged(MapSymbol.predatorControl), isTrue);
      expect(choices.isChanged(MapSymbol.road), isFalse);
      expect(choices.changedCount, 3);
      expect(SymbolChoices.none.changedCount, 0);
    });

    test("S04-9 AC8: an id this build doesn't have, a null picture, the "
        "default's own id and a symbol name this build doesn't have are "
        'not changed and not counted', () {
      final choices = SymbolChoices({
        'feeder': 'game-icons:a-newer-picture',
        'gate': null,
        'road': defaultPictureOf(MapSymbol.road).id,
        'windmill': 'game-icons:barrel',
      });
      expect(choices.isChanged(MapSymbol.feeder), isFalse);
      expect(choices.isChanged(MapSymbol.gate), isFalse);
      expect(choices.isChanged(MapSymbol.road), isFalse);
      expect(choices.changedCount, 0);
    });
  });

  test('S04-9: map_icons.dart is pure Dart (no Flutter, no Drift)', () {
    final source = File('lib/core/domain/map/map_icons.dart')
        .readAsStringSync();
    expect(source, isNot(contains('package:flutter')));
    expect(source, isNot(contains('package:material_ui')));
    expect(source, isNot(contains('package:drift')));
  });
}
