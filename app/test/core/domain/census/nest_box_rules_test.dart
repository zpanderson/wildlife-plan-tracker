// S17-3: the nest box rules (nest_box_rules.dart; nest box design 5.4, 5.5):
// boxes and who they are for, the species to offer, nesting attempts and the
// season's figures. Every box and check is invented.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';

const _bluebird = 'eastern_bluebird';
const _chickadee = 'carolina_chickadee';
const _wren = 'carolina_wren';
const _sparrow = 'house_sparrow';
const _starling = 'european_starling';
const _own = 'custom.11111111-1111-4111-8111-111111111111';

final _species = PropertySpeciesList.of(
  parseSpeciesCatalog(File('assets/catalog/species.json').readAsStringSync()),
  const [PropertySpeciesChoice(key: _own, name: 'Violet-green swallow')],
);

DateTime _d(int month, int day, [int year = 2027]) =>
    DateTime.utc(year, month, day);

var _made = 0;

/// A check of [box] on [date]; its round is the date's unless [round] says.
BoxCheck _check(
  DateTime date,
  String status, {
  String box = 'b1',
  String? species,
  int? eggs,
  int? young,
  List<String> actions = const [],
  String? round,
  DateTime? at,
}) => BoxCheck(
  id: 'check-${_made++}',
  entryId: round ?? 'round-${date.toIso8601String()}',
  featureId: box,
  date: date,
  createdAt: at ?? date.add(const Duration(hours: 15)),
  finding: BoxFinding(
    status: status,
    speciesKey: species,
    eggs: eggs,
    young: young,
    actions: actions,
  ),
);

/// Each attempt of [checks]: species, outcome, eggs, young, fledged.
List<(String?, AttemptOutcome, int?, int?, int?)> _attempts(
  List<BoxCheck> checks,
) => [
  for (final a in nestingAttempts(checks))
    (a.speciesKey, a.outcome, a.eggs, a.young, a.fledgedYoung),
];

NestBox _box(
  String id, {
  String? target,
  MapFeatureType type = MapFeatureType.nestBox,
}) => NestBox(id: id, name: 'Box $id', type: type, storedTarget: target);

NestBoxSeason _season(List<NestBox> boxes, List<BoxCheck> checks) =>
    nestBoxSeason(year: 2027, boxes: boxes, checks: checks, species: _species);

final _point = PointGeometry(GeoPoint(30, -98));

MapFeatureInfo _place(
  String name, {
  MapFeatureType type = MapFeatureType.nestBox,
  DateTime? removedOn,
}) => MapFeatureInfo(
  id: 'id-$name',
  type: type,
  name: name,
  geometry: _point,
  placements: [
    Placement(id: '$name-0', geometry: _point),
    if (removedOn != null)
      Placement(id: '$name-1', effectiveFrom: removedOn, geometry: null),
  ],
);

void main() {
  group('S17-3: boxes', () {
    test('S17-3: boxes are nest boxes and bat houses, by name with numbers in '
        'order; a bat house with nothing set is for bats', () {
      final boxes = boxesOn(
        [
          _place('Box 10'),
          _place('Bat house 1', type: MapFeatureType.batHouse),
          _place('Bat house 2', type: MapFeatureType.batHouse),
          _place('Box 2'),
          _place('Feeder 1', type: MapFeatureType.feeder),
        ],
        _d(3, 3),
        targets: {'id-Box 2': _bluebird, 'id-Bat house 2': _own},
      );
      expect(
        [for (final box in boxes) (box.name, box.targetKey)],
        [
          ('Bat house 1', 'bats'),
          ('Bat house 2', _own),
          ('Box 2', _bluebird),
          ('Box 10', null),
        ],
      );
      expect(_species.info('bats').known, isTrue);
    });

    test("S17-3: a box taken down in June is on the year's map and not on "
        "July's; the next year has it no more", () {
      final live = [_place('Box 1', removedOn: _d(6, 10)), _place('Box 2')];
      List<String> names(List<NestBox> boxes) => [
        for (final box in boxes) box.name,
      ];
      expect(names(boxesInYear(live, 2027)), ['Box 1', 'Box 2']);
      expect(names(boxesOn(live, _d(5, 1))), ['Box 1', 'Box 2']);
      expect(names(boxesOn(live, _d(7, 1))), ['Box 2']);
      expect(names(boxesInYear(live, 2028)), ['Box 2']);
    });
  });

  group('S17-5, S17-6: the boxes of a round', () {
    final map = [_box('10'), _box('2'), _box('1')];

    /// The boxes listed, then those to check.
    List<List<String>> round(
      List<NestBox> linked, [
      Set<String> checked = const {},
    ]) {
      final boxes = RoundBoxes(linked: linked, onMap: map, checked: checked);
      return [
        [for (final box in boxes.listed) box.id],
        [for (final box in boxes.toCheck) box.id],
      ];
    }

    test('S17-5: with none picked, every box on the map, in order', () {
      expect(round(const []), [
        ['1', '2', '10'],
        ['1', '2', '10'],
      ]);
    });

    test('S17-6: the picked ones alone, until each is checked', () {
      final picked = [_box('10'), _box('2')];
      expect(round(picked), [
        ['2', '10'],
        ['2', '10'],
      ]);
      expect(round(picked, {'2'}), [
        ['2', '10'],
        ['2', '10'],
      ]);
      // Then the others can be checked too.
      expect(round(picked, {'2', '10'}), [
        ['2', '10'],
        ['1', '2', '10'],
      ]);
    });

    test('S17-6: a box the round names that is not on the map that day is '
        'one of them', () {
      expect(round([_box('5')], {'5'}), [
        ['5'],
        ['1', '2', '5', '10'],
      ]);
    });
  });

  group('S17-3: who is in the box', () {
    test('S17-3: the species it is for, another native one, one no law '
        'protects, or not known', () {
      BoxOccupant of(String? key, [String? target = _bluebird]) =>
          boxOccupant(key, targetKey: target, species: _species);
      expect(of(_bluebird), BoxOccupant.target);
      expect(of(_chickadee), BoxOccupant.native);
      expect(of(_own), BoxOccupant.native);
      expect(of(_bluebird, null), BoxOccupant.native);
      expect(of(_sparrow), BoxOccupant.unprotected);
      expect(of(_starling, null), BoxOccupant.unprotected);
      expect(of(null), BoxOccupant.unknown);
    });

    test("S17-3: a species a newer version added isn't called native, and "
        'no box matches it', () {
      expect(
        boxOccupant('elf_owl_2', targetKey: 'elf_owl_2', species: _species),
        BoxOccupant.unknown,
      );
    });

    test('S17-3: changing one action keeps a word this version has no name '
        'for', () {
      final stored = [BoxActions.cleaned, 'paintedRoof'];
      expect(withAction(stored, BoxActions.repaired, done: true), [
        'cleaned',
        'paintedRoof',
        'repaired',
      ]);
      expect(withAction(stored, BoxActions.cleaned, done: false), [
        'paintedRoof',
      ]);
    });
  });

  group('S17-3: nesting attempts', () {
    test('S17-3: eggs seen on three visits are counted once; the young last '
        'seen are about how many fledged', () {
      expect(
        _attempts([
          _check(_d(3, 3), 'nest', species: _bluebird),
          _check(_d(3, 14), 'eggs', species: _bluebird, eggs: 3),
          _check(_d(3, 17), 'eggs', species: _bluebird, eggs: 5),
          _check(_d(3, 24), 'eggs', species: _bluebird, eggs: 5),
          _check(_d(4, 2), 'young', species: _bluebird, young: 4),
          _check(_d(4, 9), 'young', species: _bluebird, young: 3),
          _check(_d(4, 20), 'fledged', species: _bluebird),
        ]),
        [(_bluebird, AttemptOutcome.fledged, 5, 4, 3)],
      );
    });

    test('S17-3: a second brood is a second attempt, after the first fledged '
        'or when eggs follow young', () {
      final first = [
        _check(_d(4, 2), 'young', species: _bluebird, young: 4),
        _check(_d(4, 20), 'fledged', species: _bluebird),
      ];
      final second = _check(_d(5, 10), 'eggs', species: _bluebird, eggs: 4);
      expect(_attempts([...first, second]), [
        (_bluebird, AttemptOutcome.fledged, null, 4, 4),
        (_bluebird, AttemptOutcome.open, 4, null, null),
      ]);
      expect(_attempts([first.first, second]), [
        (_bluebird, AttemptOutcome.notKnown, null, 4, null),
        (_bluebird, AttemptOutcome.open, 4, null, null),
      ]);
    });

    test('S17-3: house sparrows taking a box over end the first nest and '
        'start their own', () {
      expect(
        _attempts([
          _check(_d(3, 14), 'eggs', species: _bluebird, eggs: 4),
          _check(_d(3, 28), 'eggs', species: _sparrow, eggs: 5),
          _check(_d(4, 11), 'failed', species: _sparrow),
        ]),
        [
          (_bluebird, AttemptOutcome.notKnown, 4, null, null),
          (_sparrow, AttemptOutcome.failed, 5, null, null),
        ],
      );
      // Their young leaving isn't the bluebirds' success.
      expect(
        _attempts([
          _check(_d(3, 14), 'young', species: _bluebird, young: 4),
          _check(_d(5, 1), 'fledged', species: _sparrow),
        ]),
        [
          (_bluebird, AttemptOutcome.notKnown, null, 4, null),
          (_sparrow, AttemptOutcome.fledged, null, null, null),
        ],
      );
    });

    test('S17-3: a box found fledged is one attempt with nothing counted', () {
      expect(_attempts([_check(_d(5, 1), 'fledged', species: _bluebird)]), [
        (_bluebird, AttemptOutcome.fledged, null, null, null),
      ]);
    });

    test('S17-3: a species nobody was sure of joins the nest, and a later '
        'check names it', () {
      expect(
        _attempts([
          _check(_d(3, 3), 'nest'),
          _check(_d(3, 14), 'eggs', species: _wren, eggs: 6),
          _check(_d(3, 28), 'young', young: 5),
        ]),
        [(_wren, AttemptOutcome.open, 6, 5, null)],
      );
    });

    test('S17-3: an empty box ends a nest with nobody knowing how; roosting '
        "and a status this version doesn't know change nothing", () {
      expect(
        _attempts([
          _check(_d(3, 3), 'nest', species: _bluebird),
          _check(_d(3, 10), 'incubating', species: _wren, eggs: 9),
          _check(_d(3, 12), 'roost', species: _wren),
          _check(_d(3, 14), 'eggs', species: _bluebird, eggs: 4),
          _check(_d(4, 1), 'empty'),
          _check(_d(4, 9), 'nest', species: _bluebird),
        ]),
        [
          (_bluebird, AttemptOutcome.notKnown, 4, null, null),
          (_bluebird, AttemptOutcome.open, null, null, null),
        ],
      );
      expect(_attempts([_check(_d(1, 5), 'incubating')]), isEmpty);
    });

    test('S17-3: two checks on one date are read in the order they were '
        'made, whatever order they come in', () {
      final morning = _check(
        _d(4, 2),
        'young',
        species: _bluebird,
        young: 4,
        at: DateTime.utc(2027, 4, 2, 13),
      );
      final evening = _check(
        _d(4, 2),
        'fledged',
        species: _bluebird,
        at: DateTime.utc(2027, 4, 2, 23),
      );
      expect(_attempts([evening, morning]), [
        (_bluebird, AttemptOutcome.fledged, null, 4, 4),
      ]);
    });
  });

  group("S17-3: the season's figures", () {
    final boxes = [
      _box('1', target: _bluebird),
      _box('2', target: _bluebird),
      _box('3'),
      _box('4', target: _chickadee),
    ];
    final checks = [
      // March 3: three boxes.
      _check(_d(3, 3), 'eggs', box: '1', species: _bluebird, eggs: 5),
      _check(_d(3, 3), 'nest', box: '2', species: _sparrow),
      _check(_d(3, 3), 'empty', box: '3'),
      // April 2.
      _check(_d(4, 2), 'young', box: '1', species: _bluebird, young: 4),
      _check(
        _d(4, 2),
        'failed',
        box: '2',
        species: _sparrow,
        actions: [BoxActions.removedNest],
      ),
      _check(_d(4, 2), 'eggs', box: '3', species: _bluebird, eggs: 4),
      // April 20.
      _check(_d(4, 20), 'fledged', box: '1', species: _bluebird),
      _check(_d(4, 20), 'incubating', box: '3'),
      // Another year, and a place that isn't one of the year's boxes.
      _check(_d(4, 20, 2026), 'eggs', box: '1', species: _wren, eggs: 9),
      _check(_d(4, 20), 'eggs', box: 'gone', species: _wren, eggs: 9),
    ];

    test("S17-3: the property's year", () {
      final season = _season(boxes, checks);
      expect(
        (season.boxes.length, season.boxesChecked, season.boxesUsed),
        (4, 3, 3),
      );
      expect((season.rounds, season.checks), (3, 8));
      expect((season.boxesWithTarget, season.boxesUsedByTarget), (3, 1));
      expect((season.boxesWithUnprotectedBird, season.nestsRemoved), (1, 1));
      final nesting = season.nesting;
      expect(nesting.attempts, hasLength(3));
      expect((nesting.eggs, nesting.young, nesting.fledgedYoung), (9, 4, 4));
      expect((nesting.fledged, nesting.failed), (1, 1));
    });

    test('S17-3: each species, in most boxes first; no species recorded comes '
        'last', () {
      expect(
        [
          for (final s in _season(boxes, checks).bySpecies)
            (
              s.speciesKey,
              s.boxes,
              s.nesting.attempts.length,
              s.nesting.eggs,
              s.nesting.failed,
            ),
        ],
        [
          (_bluebird, 2, 2, 9, 0),
          (_sparrow, 1, 1, null, 1),
          (null, 1, 0, null, 0),
        ],
      );
    });

    test("S17-3: one box's year; a box nobody checked has none, and one off "
        "the year's map isn't there", () {
      final season = _season(boxes, checks);
      final one = season.box('1')!;
      expect(one.checks, hasLength(3));
      expect(one.speciesKeys, [_bluebird]);
      expect((one.usedByTarget, one.hasUnprotectedBird), (true, false));
      expect(one.lastCheck!.finding.status, BoxStatuses.fledged);
      final two = season.box('2')!;
      expect((two.usedByTarget, two.hasUnprotectedBird), (false, true));
      final four = season.box('4')!;
      expect(
        (four.isChecked, four.isUsed, four.lastCheck),
        (false, false, null),
      );
      expect(season.box('gone'), isNull);
    });

    test("S17-3: an empty box's species and numbers are in no figure, and a "
        'year with no check has none', () {
      final left = _season(
        [_box('1', target: _sparrow)],
        [_check(_d(3, 3), 'empty', box: '1', species: _sparrow, eggs: 4)],
      );
      expect((left.boxesChecked, left.boxesUsed), (1, 0));
      expect((left.boxesWithUnprotectedBird, left.boxesUsedByTarget), (0, 0));
      expect(left.bySpecies, isEmpty);
      expect(left.nesting.eggs, isNull);
      final none = _season(boxes, const []);
      expect((none.boxes.length, none.checks, none.rounds), (4, 0, 0));
    });
  });

  group('S17-3: checking a box', () {
    test('S17-3: the species to offer: the one it is for, its last check\'s, '
        'those found this year, then the birds no law protects', () {
      final checks = [
        _check(_d(12, 1, 2026), 'roost', species: 'barn_owl'),
        _check(_d(3, 3), 'nest', species: _wren),
        _check(_d(3, 3), 'eggs', box: 'b2', species: _own),
        _check(_d(3, 3), 'eggs', box: 'b3', species: _own),
        _check(_d(3, 3), 'eggs', box: 'b4', species: _chickadee),
        _check(_d(3, 3), 'eggs', box: 'b5', species: 'from_a_newer_file'),
      ];
      List<String> chips(NestBox box) =>
          speciesChips(box, checks, date: _d(4, 2), species: _species);
      expect(chips(_box('b1', target: _bluebird)), [
        _bluebird,
        _wren,
        _own,
        _chickadee,
        _sparrow,
        _starling,
      ]);
      // Six at most: the last ones give way.
      expect(
        speciesChips(
          _box('b1', target: _bluebird),
          [...checks, _check(_d(3, 3), 'nest', box: 'b6', species: 'barn_owl')],
          date: _d(4, 2),
          species: _species,
        ),
        [_bluebird, _wren, _own, 'barn_owl', _chickadee, _sparrow],
      );
      // Nothing known yet.
      expect(
        speciesChips(_box('b9'), const [], date: _d(4, 2), species: _species),
        [_sparrow, _starling],
      );
    });

    test('S17-3: a species proposed from December is offered in January', () {
      final checks = [_check(_d(12, 10, 2026), 'roost', species: _wren)];
      expect(
        speciesChips(_box('b1'), checks, date: _d(1, 8), species: _species),
        [_wren, _sparrow, _starling],
      );
    });

    test("S17-3: the last check's species is proposed for 60 days, unless "
        'the nest ended', () {
      String? on(DateTime date, String status) => proposedSpecies('b1', [
        _check(_d(3, 1), status, species: _bluebird),
      ], date: date);
      expect(on(_d(4, 30), 'eggs'), _bluebird); // 60 days
      expect(on(_d(5, 1), 'eggs'), isNull); // 61
      for (final status in ['nest', 'young', 'roost', 'incubating']) {
        expect(on(_d(3, 15), status), _bluebird, reason: status);
      }
      for (final status in ['empty', 'fledged', 'failed']) {
        expect(on(_d(3, 15), status), isNull, reason: status);
      }
    });

    test("S17-3: a box's last check is up to the round's date and not the "
        "round's own", () {
      final march = _check(_d(3, 3), 'nest', round: 'march');
      final april = _check(_d(4, 2), 'eggs', round: 'april');
      final other = _check(_d(4, 1), 'eggs', box: 'b2', round: 'march');
      final all = [april, other, march];
      expect(lastBoxCheck('b1', all, date: _d(4, 2)), april);
      expect(
        lastBoxCheck('b1', all, date: _d(4, 2), exceptEntryId: 'april'),
        march,
      );
      expect(lastBoxCheck('b1', all, date: _d(3, 20)), march);
      expect(lastBoxCheck('b1', all, date: _d(3, 2)), isNull);
    });

    test("S17-3: today's round is the one checked last today", () {
      final checks = [
        _check(_d(4, 2), 'nest', round: 'b', at: DateTime.utc(2027, 4, 2, 20)),
        _check(_d(4, 2), 'nest', round: 'a', at: DateTime.utc(2027, 4, 2, 14)),
        _check(_d(4, 1), 'nest', round: 'c', at: DateTime.utc(2027, 4, 3)),
      ];
      expect(roundOn(checks, _d(4, 2)), 'b');
      expect(roundOn(checks, _d(4, 3)), isNull);
    });
  });
}
