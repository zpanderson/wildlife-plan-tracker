// S17-3: the words of nest box checks (nest_box_texts.dart; nest box design
// 5.4, 5.6, 5.7): findings, a round's line, a box's year and the advice.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

const _bluebird = 'eastern_bluebird';
const _sparrow = 'house_sparrow';

final _species = PropertySpeciesList.of(
  parseSpeciesCatalog(File('assets/catalog/species.json').readAsStringSync()),
  const [],
);

final _box = NestBox(
  id: 'b7',
  name: 'Box 7',
  type: MapFeatureType.nestBox,
  storedTarget: _bluebird,
);

DateTime _d(int month, int day) => DateTime.utc(2027, month, day);

BoxCheck _check(
  DateTime date,
  BoxFinding finding, {
  String box = 'b7',
  String? round,
}) => BoxCheck(
  id: '$box-$date-$round',
  entryId: round ?? '$date',
  featureId: box,
  date: date,
  createdAt: date,
  finding: finding,
);

BoxFinding _found(
  String status, {
  String? species,
  int? adults,
  int? eggs,
  int? young,
  List<String> actions = const [],
}) => BoxFinding(
  status: status,
  speciesKey: species,
  adults: adults,
  eggs: eggs,
  young: young,
  actions: actions,
);

String? _year(List<(DateTime, BoxFinding)> checks) => boxYearLine(
  nestBoxSeason(
    year: 2027,
    boxes: [_box],
    checks: [for (final (date, finding) in checks) _check(date, finding)],
    species: _species,
  ).boxes.single,
  _species,
);

void main() {
  test("S17-3: a word this version doesn't know is shown as it is stored", () {
    expect(
      [for (final status in BoxStatuses.all) boxStatusLabel(status)],
      ['Empty', 'Nest', 'Eggs', 'Young', 'Fledged', 'Failed', 'Roosting'],
    );
    expect(
      [for (final action in BoxActions.all) boxActionLabel(action)],
      ['Cleaned out', 'Removed nest', 'Repaired', 'Removed wasps or ants'],
    );
    expect(boxStatusLabel('incubating'), 'incubating');
    expect(boxActionLabel('paintedRoof'), 'paintedRoof');
  });

  test('S17-3: what was found, in a line', () {
    String line(BoxFinding finding) => boxFindingText(finding, _species);
    expect(
      line(_found('eggs', species: _bluebird, eggs: 4)),
      'Eastern bluebird · 4 eggs',
    );
    expect(line(_found('eggs')), 'Eggs');
    expect(
      line(_found('young', species: _bluebird, eggs: 1, young: 3)),
      'Eastern bluebird · 1 egg · 3 young',
    );
    expect(
      line(_found('roost', species: 'bats', adults: 1200)),
      'Bats · Roosting · 1,200 adults',
    );
    expect(
      line(_found('incubating', species: 'elf_owl_2')),
      'Unknown species · incubating',
    );
    // An empty box's species and numbers aren't read.
    expect(line(_found('empty', species: _sparrow, eggs: 4)), 'Empty');
  });

  test('S17-3: who is in it; bats and squirrels are no birds', () {
    expect(
      boxOccupantText(BoxOccupant.target, hasTarget: true),
      'The species this box is for',
    );
    expect(
      boxOccupantText(BoxOccupant.native, hasTarget: true),
      'A native species, not the one this box is for',
    );
    expect(
      boxOccupantText(BoxOccupant.native, hasTarget: false),
      'A native species',
    );
    expect(boxOccupantText(BoxOccupant.unknown, hasTarget: true), isNull);
  });

  test("S17-3: a round's line", () {
    BoxCheck of(int box, BoxFinding finding) =>
        _check(_d(4, 2), finding, box: 'b$box');
    expect(
      nestBoxRoundLine([
        for (var i = 1; i <= 7; i++) of(i, _found('empty')),
        for (var i = 8; i <= 11; i++) of(i, _found('eggs', species: _bluebird)),
        of(12, _found('nest', species: _sparrow)),
      ], _species),
      'Nest box check · 12 boxes · 5 in use · 1 house sparrow',
    );
    expect(
      nestBoxRoundLine([
        of(1, _found('nest', species: _sparrow)),
        of(2, _found('eggs', species: _sparrow)),
        of(3, _found('incubating', species: 'european_starling')),
      ], _species),
      'Nest box check · 3 boxes · 3 in use · 2 house sparrows · '
      '1 European starling',
    );
    expect(
      nestBoxRoundLine([of(1, _found('empty', species: _sparrow))], _species),
      'Nest box check · 1 box · none in use',
    );
    expect(
      nestBoxRoundLine(const [], _species),
      'Nest box check · no boxes checked',
    );
  });

  test("S17-3: a box's year, as the design has it", () {
    expect(
      _year([
        (_d(3, 14), _found('eggs', species: _bluebird, eggs: 5)),
        (_d(4, 2), _found('young', species: _bluebird, young: 4)),
        (_d(4, 20), _found('fledged', species: _bluebird)),
        (_d(5, 10), _found('eggs', species: _bluebird, eggs: 4)),
        (_d(5, 28), _found('young', species: _bluebird, young: 4)),
        (_d(6, 4), _found('young', species: _bluebird, young: 3)),
        (_d(6, 15), _found('fledged', species: _bluebird)),
      ]),
      '7 checks · Eastern bluebird · 2 nests · 9 eggs · 8 young · '
      'about 7 fledged',
    );
  });

  test("S17-3: a box's year leaves out what nobody counted", () {
    expect(_year([]), isNull);
    expect(_year([(_d(3, 3), _found('empty'))]), '1 check · empty');
    expect(
      _year([(_d(5, 1), _found('fledged', species: _bluebird))]),
      '1 check · Eastern bluebird · 1 nest · fledged',
    );
    expect(
      _year([
        (_d(3, 3), _found('eggs', species: _bluebird, eggs: 1)),
        (_d(3, 20), _found('failed', species: _sparrow)),
      ]),
      '2 checks · Eastern bluebird · House sparrow · 2 nests · 1 egg · '
      '1 failed',
    );
  });

  test('S17-3: removing a nest is advised on unless it is a house '
      "sparrow's or a starling's, which have their own advice", () {
    List<Advice> on(BoxFinding finding) => boxFindingAdvice(finding, _species);
    const removed = [BoxActions.removedNest];
    expect(on(_found('nest', species: _bluebird, actions: removed)), [
      removedNestAdvice,
    ]);
    expect(on(_found('empty', actions: removed)), [removedNestAdvice]);
    expect(on(_found('nest', species: _sparrow, actions: removed)), [
      unprotectedBirdAdvice,
    ]);
    expect(on(_found('nest', species: _bluebird)), isEmpty);
    for (final advice in [removedNestAdvice, unprotectedBirdAdvice]) {
      expect(advice.kind, AdviceKind.sourced);
      expect(advice.link!.url, startsWith('https://tpwd.texas.gov/'));
    }
  });

  test('S17-3: numbers left on an empty box are pointed out', () {
    expect(boxFindingAdvice(_found('empty', eggs: 4), _species), [
      emptyBoxNumbersAdvice,
    ]);
    expect(boxFindingAdvice(_found('empty'), _species), isEmpty);
  });

  test('S17-3: two rounds that checked one box on one date', () {
    final checks = [
      _check(_d(3, 3), _found('nest'), round: 'a'),
      _check(_d(3, 3), _found('nest'), round: 'b'),
      _check(_d(3, 3), _found('nest'), round: 'c', box: 'b8'),
      _check(_d(3, 4), _found('nest'), round: 'd'),
    ];
    String? on(DateTime date, String? round) => sameBoxSameDateAdvice(
      box: _box,
      date: date,
      entryId: round,
      checks: checks,
    )?.text;
    expect(
      on(_d(3, 3), 'a'),
      'Box 7 was checked twice on Mar 3. If that was one check, delete one.',
    );
    expect(
      on(_d(3, 3), null),
      'Box 7 was checked 3 times on Mar 3. If that was one check, delete the '
      'others.',
    );
    expect(on(_d(3, 4), 'd'), isNull);
  });

  test(
    "S17-6: a box's last check, with its year when it isn't the round's",
    () {
      final last = _check(
        _d(3, 14),
        _found('eggs', species: _bluebird, eggs: 4),
      );
      expect(
        boxLastCheckLine(last, _species, date: _d(4, 2)),
        'Last check Mar 14: Eastern bluebird · 4 eggs',
      );
      expect(
        boxLastCheckLine(last, _species, date: DateTime.utc(2028, 2, 1)),
        'Last check Mar 14, 2027: Eastern bluebird · 4 eggs',
      );
    },
  );

  test('S17-5: the words that name how many', () {
    expect(BoxCheckTexts.position(2, 12), '3 of 12');
    expect(
      BoxCheckTexts.othersNotChecked(1),
      '1 other box on the map is not checked.',
    );
    expect(
      BoxCheckTexts.othersNotChecked(9),
      '9 other boxes on the map are not checked.',
    );
    expect(
      BoxCheckTexts.takenOut(['Box 1', 'Box 2']),
      'Saving also deletes what was found in Box 1 and Box 2, which are no '
      'longer chosen.',
    );
  });
}
