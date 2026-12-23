// S11-2 AC1: which earlier entry is "last time", and what of it is said
// again (core/domain/details/last_time.dart; docs/design/log-details.md
// 6.7).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/details/last_time.dart';
import 'package:wildlife_plan_tracker/core/domain/details/work_details.dart';

import '../../../support/test_app.dart' show diskWorkDetails;

const _crops = 'food_plot.crops';

AnsweredWork _work(
  String id,
  DateTime date, {
  Map<String, String> answers = const {_crops: 'Milo'},
  int logged = 1,
}) => AnsweredWork(
  entryId: id,
  date: date,
  createdAt: DateTime.utc(2026, 11, logged),
  answers: answers,
);

void main() {
  final details = diskWorkDetails();
  final plots = details.setFor('food_plots_warm_season')!;
  final brush = details.setFor('brush_management')!;
  final april = DateTime.utc(2025, 4, 20);
  final today = DateTime.utc(2026, 11, 28);

  String? crops(LastTime? last) => last?.values[_crops];

  test('S11-2 AC1: the latest earlier entry by its date, whatever order they '
      'were logged in', () {
    final work = [
      _work('a', DateTime.utc(2024, 4, 2), answers: {_crops: 'Oats'}),
      _work('b', april, answers: {_crops: 'Milo'}),
      _work(
        'c',
        DateTime.utc(2023, 4, 2),
        answers: {_crops: 'Wheat'},
        logged: 9,
      ),
    ];
    expect(crops(lastTime(plots, work, date: today)), 'Milo');
    expect(crops(lastTime(plots, work.reversed, date: today)), 'Milo');
    // An entry of an earlier date doesn't look ahead.
    expect(
      crops(lastTime(plots, work, date: DateTime.utc(2025, 1, 1))),
      'Oats',
    );
    expect(lastTime(plots, work, date: DateTime.utc(2023, 4, 1)), isNull);
  });

  test('S11-2 AC1: an entry with no answer this build can read is passed '
      'over', () {
    final work = [
      _work('a', april),
      _work(
        'b',
        DateTime.utc(2026, 4, 1),
        answers: {'food_plot.from_a_newer_build': 'x'},
      ),
      _work('c', DateTime.utc(2026, 5, 1), answers: {_crops: '  '}),
    ];
    expect(lastTime(plots, work, date: today)!.date, april);
    // Another set's answers are none of this one's.
    expect(lastTime(brush, work, date: today), isNull);
  });

  test('S11-2 AC1: of one day, the one logged last; an edited entry looks at '
      'those logged before it, never at itself', () {
    final work = [
      _work('a', april, answers: {_crops: 'Milo'}, logged: 1),
      _work('b', april, answers: {_crops: 'Oats'}, logged: 2),
      _work('c', april, answers: {_crops: 'Wheat'}, logged: 3),
    ];
    expect(crops(lastTime(plots, work, date: april)), 'Wheat');
    expect(
      crops(
        lastTime(
          plots,
          work,
          date: april,
          entryId: 'b',
          createdAt: DateTime.utc(2026, 11, 2),
        ),
      ),
      'Milo',
    );
    expect(
      lastTime(
        plots,
        [work.first],
        date: today,
        entryId: 'a',
        createdAt: DateTime.utc(2026, 11, 1),
      ),
      isNull,
    );
  });

  test('S11-2: the line names the date and the answers, and a number or a yes '
      'or no says what it answers', () {
    expect(
      lastTime(plots, [_work('a', april)], date: today)!.text,
      'Same as Apr 20, 2025? Milo',
    );
    final questions = [
      for (final (key, kind, label) in [
        ('gap', DetailKind.number, 'Gap width'),
        ('fenced', DetailKind.yesNo, 'Was it fenced?'),
      ])
        DetailQuestion(
          setKey: 'test',
          key: key,
          kind: kind,
          label: label,
          ask: DetailAsk.first,
        ),
    ];
    final set = DetailSet(
      key: 'test',
      catalogKeys: const ['x'],
      questions: questions,
    );
    expect(
      lastTime(set, [
        _work('a', april, answers: {'test.gap': '12.5', 'test.fenced': 'yes'}),
      ], date: today)!.text,
      'Same as Apr 20, 2025? Gap width: 12.5 · Was it fenced? Yes',
    );
  });

  test('S11-2: what is said again is what was shown: an option this build '
      "doesn't know isn't copied", () {
    final last = lastTime(brush, [
      _work(
        'a',
        april,
        answers: {'brush.method': '["chemical","dozer","from_a_newer_build"]'},
      ),
    ], date: today)!;
    expect(last.values, {'brush.method': '["chemical","dozer"]'});
  });
}
