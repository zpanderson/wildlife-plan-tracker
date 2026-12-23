import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

import '../../../../tool/generate_symbol_library.dart'
    show generateSymbolLibrary, librarySource, libraryTarget;

/// The ids of the 115 pictures shipped in v0.3.1 (O31). A stored choice
/// names one of these, so none may ever go (D26); adding pictures passes.
const _shippedIds = [
  'game-icons:acorn',
  'game-icons:barrel',
  'game-icons:berry-bush',
  'game-icons:binoculars',
  'game-icons:birch-trees',
  'game-icons:bird-house',
  'game-icons:boar',
  'game-icons:box-trap',
  'game-icons:burning-forest',
  'game-icons:cactus',
  'game-icons:cctv-camera',
  'game-icons:corn',
  'game-icons:cow',
  'game-icons:crosshair',
  'game-icons:dam',
  'game-icons:deer-head',
  'game-icons:deer-track',
  'game-icons:falling-rocks',
  'game-icons:farm-tractor',
  'game-icons:fire',
  'game-icons:flashlight',
  'game-icons:forest',
  'game-icons:fox-head',
  'game-icons:grain-bundle',
  'game-icons:grass',
  'game-icons:high-grass',
  'game-icons:hills',
  'game-icons:hut',
  'game-icons:huts-village',
  'game-icons:ladders-platform',
  'game-icons:log',
  'game-icons:manual-water-pump',
  'game-icons:mountain-road',
  'game-icons:nest-birds',
  'game-icons:nest-eggs',
  'game-icons:oak',
  'game-icons:on-target',
  'game-icons:open-gate',
  'game-icons:paw-print',
  'game-icons:photo-camera',
  'game-icons:plow',
  'game-icons:ranch-gate',
  'game-icons:road',
  'game-icons:round-silo',
  'game-icons:sprout',
  'game-icons:stakes-fence',
  'game-icons:stone-wall',
  'game-icons:tally-mark-5',
  'game-icons:tire-tracks',
  'game-icons:tree-growth',
  'game-icons:treehouse',
  'game-icons:triple-corn',
  'game-icons:video-camera',
  'game-icons:watchtower',
  'game-icons:water-drop',
  'game-icons:water-tank',
  'game-icons:well',
  'game-icons:wheat',
  'game-icons:wildfires',
  'game-icons:wolf-head',
  'game-icons:wolf-trap',
  'game-icons:wood-cabin',
  'game-icons:wooden-fence',
  'material:agriculture',
  'material:cabin',
  'material:camera_outdoor',
  'material:cottage',
  'material:door_sliding',
  'material:fence',
  'material:flashlight_on',
  'material:forest',
  'material:grass',
  'material:holiday_village',
  'material:landslide',
  'material:local_fire_department',
  'material:park',
  'material:pets',
  'material:photo_camera',
  'material:place',
  'material:propane_tank',
  'material:rice_bowl',
  'material:route',
  'material:terrain',
  'material:track_changes',
  'material:water_drop',
  'mdi:bird',
  'mdi:camera',
  'mdi:camera-gopro',
  'mdi:cctv',
  'mdi:corn',
  'mdi:cow',
  'mdi:fence',
  'mdi:fence-electric',
  'mdi:flashlight',
  'mdi:forest',
  'mdi:gate',
  'mdi:gate-open',
  'mdi:grass',
  'mdi:land-fields',
  'mdi:landslide',
  'mdi:pine-tree-fire',
  'mdi:road',
  'mdi:road-variant',
  'mdi:seed',
  'mdi:silo',
  'mdi:slope-downhill',
  'mdi:spotlight-beam',
  'mdi:storage-tank',
  'mdi:tent',
  'mdi:terrain',
  'mdi:tower-fire',
  'mdi:tractor-variant',
  'mdi:tree',
  'mdi:water',
  'mdi:water-pump',
];

/// O28's defaults (S04-6's notes), by symbol name.
const _defaults = {
  'feeder': 'material:propane_tank',
  'waterSource': 'game-icons:water-tank',
  'nestBox': 'game-icons:bird-house',
  'blindOrStand': 'game-icons:watchtower',
  'gameCamera': 'game-icons:cctv-camera',
  'photoPoint': 'material:photo_camera',
  'gate': 'game-icons:ranch-gate',
  'spotlightRoute': 'material:flashlight_on',
  'fence': 'material:fence',
  'road': 'game-icons:road',
  'foodPlot': 'material:agriculture',
  'brushTreatment': 'game-icons:berry-bush',
  'burnUnit': 'game-icons:burning-forest',
  'pasture': 'material:grass',
  'habitatControl': 'game-icons:tree-growth',
  'erosionControl': 'material:landslide',
  'predatorControl': 'game-icons:boar',
  'supplementalWater': 'material:water_drop',
  'supplementalFood': 'game-icons:corn',
  'supplementalShelter': 'material:holiday_village',
  'census': 'game-icons:binoculars',
  'noActivity': 'material:place',
  // S04-8's symbols, in the library already.
  'trap': 'game-icons:box-trap',
  'erosionStructure': 'game-icons:dam',
  // S13-2's.
  'batHouse': 'mdi:bat',
  'raptorPole': 'mdi:owl',
};

String _json() => File(librarySource).readAsStringSync();

Map<String, Object?> _library() => jsonDecode(_json()) as Map<String, Object?>;

final _idPattern = RegExp(r'^(material|game-icons|mdi):[a-z0-9_-]+$');

/// SVG path commands and numbers, and nothing else.
final _pathText = RegExp(r'^[MmZzLlHhVvCcSsQqTtAa0-9eE.,+\-\s]+$');

void main() {
  group('S04-6 AC2: the generated library', () {
    test('S04-6 AC2: the constants hold exactly the JSON\'s 117 pictures, '
        'every field', () {
      final pictures = _library()['pictures']! as Map<String, Object?>;
      // S13-2 (2026-12-23) added a bat and an owl to v0.3.1's 115.
      expect(pictures, hasLength(117));
      expect(symbolPictures.keys.toList(), pictures.keys.toList());
      for (final MapEntry(:key, :value) in pictures.entries) {
        final json = value! as Map<String, Object?>;
        final picture = symbolPictures[key]!;
        expect(picture.id, key);
        expect(picture.id, json['id']);
        expect(picture.label, json['label'], reason: key);
        expect(picture.set, json['set'], reason: key);
        switch (picture) {
          case GlyphPicture(:final glyph):
            expect(glyph, json['material'], reason: key);
            expect(json.containsKey('paths'), isFalse, reason: key);
          case PathPicture(
            :final viewBox,
            :final paths,
            :final author,
            :final license,
          ):
            expect(json.containsKey('material'), isFalse, reason: key);
            expect(viewBox, json['viewBox'], reason: key);
            expect(paths, json['paths'], reason: key);
            expect(author, json['author'], reason: key);
            expect(license, json['license'], reason: key);
        }
      }
    });

    test("S04-6 AC2: the constants hold each of the JSON's symbols' default "
        'and suggestions, default first', () {
      final symbols = _library()['symbols']! as Map<String, Object?>;
      expect(symbolSuggestions.keys.toList(), symbols.keys.toList());
      for (final MapEntry(:key, :value) in symbols.entries) {
        final json = value! as Map<String, Object?>;
        final suggestions = symbolSuggestions[key]!;
        expect(suggestions.defaultPicture, json['default'], reason: key);
        expect(suggestions.suggested, json['suggested'], reason: key);
        expect(suggestions.suggested.first, suggestions.defaultPicture);
      }
    });

    test('S04-6 AC2: every MapSymbol has a default and at least that one '
        'suggestion, and every id a symbol names is in the library', () {
      for (final symbol in MapSymbol.values) {
        final suggestions = symbolSuggestions[symbol.name];
        expect(suggestions, isNotNull, reason: symbol.name);
        expect(suggestions!.suggested, isNotEmpty, reason: symbol.name);
        expect(suggestions.suggested.first, suggestions.defaultPicture);
      }
      for (final MapEntry(:key, :value) in symbolSuggestions.entries) {
        for (final id in [value.defaultPicture, ...value.suggested]) {
          expect(symbolPictures, contains(id), reason: '$key: $id');
        }
      }
    });

    test('S04-6 AC2: every picture shipped in v0.3.1 is still in the '
        'library, and every id is "<set>:<name>"', () {
      expect(_shippedIds, hasLength(115));
      expect(_shippedIds.toSet(), hasLength(115));
      for (final id in _shippedIds) {
        expect(symbolPictures, contains(id), reason: id);
      }
      for (final id in symbolPictures.keys) {
        expect(id, matches(_idPattern));
      }
    });

    test('S04-6 AC2: the committed constants are what '
        'tool/generate_symbol_library.dart writes from the JSON', () {
      expect(
        File(libraryTarget).readAsStringSync(),
        generateSymbolLibrary(_json()),
      );
    });

    test('S04-6 AC2: the generator refuses a picture whose id differs from '
        'its key', () {
      final json = jsonEncode({
        'symbols': <String, Object?>{},
        'pictures': {
          'material:place': {
            'id': 'material:other',
            'label': 'Pin',
            'set': 'Material icons (in Flutter)',
            'material': 'place',
          },
        },
      });
      expect(() => generateSymbolLibrary(json), throwsFormatException);
    });
  });

  group('S04-6 AC3: the path pictures', () {
    final paths = [
      for (final picture in symbolPictures.values)
        if (picture is PathPicture) picture,
    ];

    test('S04-6 AC3: 95 path pictures, each string only path commands and '
        'numbers', () {
      expect(paths, hasLength(95));
      for (final picture in paths) {
        expect(picture.paths, isNotEmpty, reason: picture.id);
        for (final text in picture.paths) {
          expect(text, matches(_pathText), reason: picture.id);
        }
      }
    });

    test('S04-6 AC3: the box is 512 for game-icons.net and 24 for Material '
        'Design Icons; author and license are set', () {
      for (final picture in paths) {
        switch (picture.set) {
          case 'game-icons.net':
            expect(picture.id, startsWith('game-icons:'));
            expect(picture.viewBox, 512, reason: picture.id);
          case 'Material Design Icons':
            expect(picture.id, startsWith('mdi:'));
            expect(picture.viewBox, 24, reason: picture.id);
          default:
            fail('${picture.id}: unknown set "${picture.set}"');
        }
        expect(picture.author.trim(), isNotEmpty, reason: picture.id);
        expect(picture.license.trim(), isNotEmpty, reason: picture.id);
      }
      expect(
        [
          for (final p in symbolPictures.values)
            if (p is GlyphPicture) p,
        ].every(
          (p) => p.id.startsWith('material:') && p.set == materialGlyphSet,
        ),
        isTrue,
      );
    });
  });

  group('S04-6 AC4: SymbolChoices.pictureFor', () {
    test("S04-6 AC4: with SymbolChoices.none each symbol gives O28's "
        'default', () {
      for (final symbol in MapSymbol.values) {
        expect(
          SymbolChoices.none.pictureFor(symbol).id,
          _defaults[symbol.name],
          reason: symbol.name,
        );
        expect(defaultPictureOf(symbol).id, _defaults[symbol.name]);
      }
      for (final MapEntry(:key, :value) in _defaults.entries) {
        expect(symbolSuggestions[key]!.defaultPicture, value, reason: key);
      }
    });

    test('S04-6 AC4: a stored id the library has gives that picture, for '
        'any symbol, suggested or not', () {
      final barrel = SymbolChoices({'feeder': 'game-icons:barrel'});
      expect(barrel.pictureFor(MapSymbol.feeder).id, 'game-icons:barrel');
      // The boar is no gate's suggestion, and a gate may still show it.
      expect(
        symbolSuggestions['gate']!.suggested,
        isNot(contains('game-icons:boar')),
      );
      final boarGate = SymbolChoices({'gate': 'game-icons:boar'});
      expect(boarGate.pictureFor(MapSymbol.gate).id, 'game-icons:boar');
      for (final symbol in MapSymbol.values) {
        for (final id in symbolPictures.keys) {
          expect(
            SymbolChoices({symbol.name: id}).pictureFor(symbol).id,
            id,
            reason: '${symbol.name}: $id',
          );
        }
      }
    });

    test("S04-6 AC4: a stored id the library doesn't have, or none, gives "
        'the default', () {
      final choices = SymbolChoices({
        'feeder': 'game-icons:not-yet',
        'gate': null,
        'road': '',
      });
      expect(choices.pictureFor(MapSymbol.feeder).id, 'material:propane_tank');
      expect(choices.pictureFor(MapSymbol.gate).id, 'game-icons:ranch-gate');
      expect(choices.pictureFor(MapSymbol.road).id, 'game-icons:road');
    });

    test("S04-6 AC4: a choice for another symbol doesn't change this one", () {
      final choices = SymbolChoices({'feeder': 'game-icons:barrel'});
      for (final symbol in MapSymbol.values) {
        if (symbol == MapSymbol.feeder) continue;
        expect(
          choices.pictureFor(symbol),
          SymbolChoices.none.pictureFor(symbol),
          reason: symbol.name,
        );
      }
    });

    test('S04-6 AC4: a stored name that is no MapSymbol ("someNewType") is '
        'kept and ignored', () {
      final choices = SymbolChoices({
        'someNewType': 'game-icons:barrel',
        'feeder': 'mdi:silo',
      });
      expect(choices.pictures, {
        'someNewType': 'game-icons:barrel',
        'feeder': 'mdi:silo',
      });
      expect(choices.pictureFor(MapSymbol.feeder).id, 'mdi:silo');
      for (final symbol in MapSymbol.values) {
        if (symbol == MapSymbol.feeder) continue;
        expect(choices.pictureFor(symbol), defaultPictureOf(symbol));
      }
    });

    test('S04-6 AC4: it never throws, whatever is stored', () {
      final choices = SymbolChoices({
        for (final symbol in MapSymbol.values)
          symbol.name: 'nonsense ${symbol.index}',
        '': '',
        'feeder ': 'game-icons:barrel ',
      });
      for (final symbol in MapSymbol.values) {
        expect(
          () => choices.pictureFor(symbol),
          returnsNormally,
          reason: symbol.name,
        );
        expect(choices.pictureFor(symbol), defaultPictureOf(symbol));
      }
    });

    test('S04-6 AC4: choices are compared by what they hold', () {
      expect(
        SymbolChoices({'feeder': 'game-icons:barrel'}),
        SymbolChoices({'feeder': 'game-icons:barrel'}),
      );
      expect(SymbolChoices(const {}), SymbolChoices.none);
      expect(
        SymbolChoices({'feeder': 'game-icons:barrel'}),
        isNot(SymbolChoices({'feeder': null})),
      );
    });

    test('S04-6 AC4: the property marker is no symbol: a fixed Material '
        '"home" picture, outside the library (Q172)', () {
      expect(propertyMarkerPicture.glyph, 'home');
      expect(symbolPictures.values, isNot(contains(propertyMarkerPicture)));
      expect(symbolPictures, isNot(contains(propertyMarkerPicture.id)));
    });
  });
}
