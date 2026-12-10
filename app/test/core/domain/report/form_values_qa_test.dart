// QA's tests of the form worked out (core/domain/report/form_values.dart,
// fillForm; S06-6, design 6.6) (T1: this unit's one QA file).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/report_fixtures.dart';

/// Everything the form worked out says, and the advice, as text: two
/// reports that give the same text show the same form.
List<String> said(YearReport report) {
  final form = report.filledForm;
  return [
    for (final f in form.fields)
      'field ${f.key} ${f.value} ${f.source.name} ${f.appValue} '
          '${f.copiedFromYear}',
    for (final item in form.items)
      'item ${item.item.key} ${[for (final p in item.practices) p.practiceKey]} '
          '${[for (final c in item.candidates) '${c.practice.practiceKey}:${c.placed}']} '
          '${item.hasWork}',
    for (final line in form.ownLines)
      'line ${line.practice.practiceKey} ${line.reason.name} ${line.checked} '
          '${[for (final i in line.candidates) i.key]}',
    for (final box in form.partTwo)
      'part2 ${box.activity.name} ${box.state.name} ${box.reading} '
          '${box.isChecked} ${box.unplannedOnly}',
    for (final MapEntry(:key, :value) in form.printedValues.entries)
      'printed $key $value',
    for (final advice in reportAdvice(report, today: reportToday))
      'advice ${advice.kind.name} ${advice.text}',
  ];
}

void main() {
  group('QA S06-6 AC6 (round 3): an item_for answer for a practice in one '
      "item's catalogKeys only", () {
    // Each catalog key the bundled form lists in exactly one item, with
    // the activity of that item's part.
    final single = <String, (FormItem, Activity)>{};
    final count = <String, int>{};
    for (final part in pwd888.parts) {
      for (final item in part.items) {
        for (final key in item.catalogKeys) {
          count[key] = (count[key] ?? 0) + 1;
          if (part.activity != null) single[key] = (item, part.activity!);
        }
      }
    }
    single.removeWhere((key, _) => count[key] != 1);

    test('QA S06-6 AC6 (round 3): the bundled form has practices in one item '
        'only, beside the shared ones', () {
      expect(single, isNotEmpty);
      expect(single.keys, contains('brush_management'));
      expect(count['riparian_wetland_management'], greaterThan(1));
      expect(single.keys, isNot(contains('riparian_wetland_management')));
    });

    test('QA S06-6 AC6 (round 3): for every such practice, with work logged, '
        'an item_for answer of yes or of no changes nothing: the practice '
        'fills its one item, no item is marked "may belong here", no line of '
        'its own, and the form, Part II and the advice are as with no '
        'answer', () {
      for (final MapEntry(key: catalogKey, value: (item, activity))
          in single.entries) {
        final practice = planPractice(
          'p',
          activity,
          catalogKey: catalogKey,
          description: 'Practice for $catalogKey',
        );
        final work = [
          workEntry(
            'e',
            DateTime.utc(2026, 4, 4),
            practice: practice,
            amount: 3,
          ),
        ];
        final key = itemForKey(pwd888, catalogKey, item.key);
        expect(answerSpec(pwd888, key), isNotNull, reason: key);
        YearReport report([String? value]) => reportOf(
          practices: [practice],
          entries: work,
          answers: {key: ?value},
        );
        final none = report();
        final form = none.filledForm;
        final filled = form.items.singleWhere((i) => i.item.key == item.key);
        expect(filled.practices, [practice], reason: catalogKey);
        expect(filled.hasWork, isTrue, reason: catalogKey);
        expect(filled.box?.isChecked ?? true, isTrue, reason: catalogKey);
        expect(
          [
            for (final i in form.items)
              if (i.candidates.isNotEmpty) i.item.key,
          ],
          isEmpty,
          reason: catalogKey,
        );
        expect(form.ownLines, isEmpty, reason: catalogKey);
        for (final value in [answerYes, answerNo]) {
          final answered = report(value);
          expect(answered.answers.keys, contains(key));
          expect(said(answered), said(none), reason: '$key = $value');
        }
      }
    });
  });
}
