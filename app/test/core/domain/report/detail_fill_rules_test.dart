// S10-3: the form's lines filled from what entries say about their work
// (docs/design/log-details.md 6.3, 6.4; D86).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/details/entry_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/detail_fill_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

import '../../../support/report_fixtures.dart';

var _n = 0;

/// An entry on [day] of May 2026 whose stored answers are [stored].
DetailedEntry _entry(
  int day, {
  Map<String, String> stored = const {},
  double? amount,
  PracticeUnit unit = PracticeUnit.acres,
  int? endDay,
}) => DetailedEntry(
  EntryInfo(
    id: 'e${_n++}',
    activity: Activity.habitatControl,
    startDate: DateTime.utc(2026, 5, day),
    endDate: endDay == null ? null : DateTime.utc(2026, 5, endDay),
    amount: amount,
    unit: amount == null ? null : unit,
  ),
  {
    for (final answer in readAnswers(bundledWorkDetails, stored))
      answer.question.detailKey: answer,
  },
);

void main() {
  final dozer = _entry(1, stored: {'brush.method': '["dozer"]'});
  final sprayed = _entry(
    2,
    stored: {'brush.method': '["chemical"]', 'brush.herbicide': 'Remedy'},
  );
  final silent = _entry(3);

  test('S10-3: detailChecked is on when any entry chose one of the options, '
      'or, with none given, when one has an answer', () {
    bool checked(List<DetailedEntry> entries, List<String> options) =>
        detailIsChecked(entries, ['hog.method', 'brush.method'], options);
    final all = [dozer, sprayed, silent];
    expect(checked(all, ['dozer']), isTrue);
    expect(checked(all, ['chemical']), isTrue);
    expect(checked(all, ['chain']), isFalse);
    expect(checked(all, ['chain', 'dozer']), isTrue);
    expect(checked(all, []), isTrue);
    expect(checked([silent], []), isFalse);
    expect(checked([], ['dozer']), isFalse);
  });

  test('S10-3: detailText lists each different answer once, in order, of any '
      'kind', () {
    final entries = [
      for (final text in ['Milo', 'Wheat, oats', 'Milo'])
        _entry(4, stored: {'woody.species': text}),
      silent,
      _entry(5, stored: {'pond.surface_acres': '1250.125'}),
    ];
    expect(
      detailListText(entries, ['woody.species', 'pond.surface_acres']),
      'Milo; Wheat, oats; 1,250.125',
    );
    expect(detailListText([silent], ['woody.species']), '');
  });

  test('S10-3: detailChoice is yes when any entry says yes, else no when one '
      'says no, else neither', () {
    DetailedEntry says(String value) =>
        _entry(6, stored: {'fence_line.initial': value});
    String pair(List<DetailedEntry> entries) =>
        detailYesNo(entries, 'fence_line.initial');
    expect(pair([says('no'), says('yes'), silent]), 'yes');
    expect(pair([says('no'), silent]), 'no');
    expect(pair([silent]), '');
  });

  test('S10-3: detailSum adds the numbers; no number is blank, and 0 is '
      '"0"', () {
    DetailedEntry cuts(String n) => _entry(7, stored: {'half_cutting.cuts': n});
    String sum(List<DetailedEntry> entries) =>
        detailSumText(entries, 'half_cutting.cuts');
    expect(sum([cuts('12'), silent, cuts('1000.5')]), '1,012.5');
    expect(sum([cuts('0')]), '0');
    expect(sum([silent]), '');
  });

  test('S10-3: detailEach gives each entry that says its own phrase, with '
      'its amount and dates as asked', () {
    DetailedEntry planted(int day, {double? amount, int? endDay}) => _entry(
      day,
      amount: amount,
      endDay: endDay,
      stored: {'food_plot.crops': 'Milo'},
    );
    String each(
      List<DetailedEntry> entries, {
      bool amount = true,
      bool date = true,
    }) => detailEachText(
      entries,
      'food_plot.crops',
      withAmount: amount,
      withDate: date,
    );
    final entries = [
      planted(12, amount: 2),
      silent,
      planted(14, amount: 2.5, endDay: 16),
      planted(20),
    ];
    expect(
      each(entries),
      'Milo (2 acres, May 12); Milo (2.5 acres, May 14 to May 16); '
      'Milo (May 20)',
    );
    expect(each(entries.take(1).toList(), amount: false), 'Milo (May 12)');
    expect(each(entries.take(1).toList(), date: false), 'Milo (2 acres)');
    expect(each([silent]), '');
  });

  test('S10-3: a condition keeps the entries that chose one of its options, '
      'and amountWhere adds their amounts in its unit', () {
    DetailedEntry fence(String option, double amount, [PracticeUnit? unit]) =>
        _entry(
          8,
          amount: amount,
          unit: unit ?? PracticeUnit.miles,
          stored: {'fence_mod.technique': '["$option"]'},
        );
    final entries = [
      fence('replace_sections', 0.1),
      fence('replace_sections', 0.2),
      fence('replace_entire', 3),
      fence('replace_sections', 5, PracticeUnit.acres),
      _entry(9, amount: 7, unit: PracticeUnit.miles),
    ];
    String miles(String option) => amountWhereText(
      entriesWhere(
        entries,
        FillCondition(detail: 'fence_mod.technique', options: [option]),
      ),
      PracticeUnit.miles,
    );
    expect(miles('replace_sections'), '0.3');
    expect(miles('replace_entire'), '3');
    expect(miles('fold_up_bottom'), '');
    expect(entriesWhere(entries, null), entries);
  });
}
