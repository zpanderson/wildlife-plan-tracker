import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/coverage.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

void main() {
  test('S02-19 AC3: each kind of advice keeps its level, text and link', () {
    const sourced = Advice.sourced('A', referenceId: 'x');
    expect(sourced.kind, AdviceKind.sourced);
    expect(sourced.level, AdviceLevel.info);
    const recommendation = Advice.recommendation('B');
    expect(recommendation.kind, AdviceKind.recommendation);
    expect(recommendation.level, AdviceLevel.caution);
    expect(recommendation.referenceId, isNull);
    const note = Advice.note('C');
    expect(note.kind, AdviceKind.note);
    expect(note.level, AdviceLevel.info);
    expect(note.referenceId, isNull);
    expect(note.link, isNull);
    expect(
      const Advice.sourced('A', referenceId: 'x'),
      const Advice.sourced('A', referenceId: 'x'),
    );
    expect(sourced, isNot(const Advice.sourced('A', referenceId: 'y')));
  });

  test('S02-19 AC7: the coverage warning is a Recommendation based on the 3-of-7 rule, error for 0 to 2 and caution for 3', () {
    for (var count = 0; count <= 4; count++) {
      final activities = Activity.values.take(count).toSet();
      final warning = coverageWarning(activities);
      if (count == 4) {
        expect(warning, isNull);
        continue;
      }
      final advice = warning!.advice;
      expect(advice.kind, AdviceKind.recommendation, reason: '$count');
      expect(advice.referenceId, ReferenceIds.threeOfSevenRule);
      expect(advice.text, warning.message, reason: 'texts unchanged');
      expect(
        advice.level,
        count == 3 ? AdviceLevel.caution : AdviceLevel.error,
        reason: '$count',
      );
    }
  });

  test('S02-19 AC7: the on-track warning is a caution Recommendation based on the 3-of-7 rule', () {
    final result = evaluateThreeOfSeven(
      year: 2026,
      today: DateTime(2026, 10, 1),
      statuses: [
        (activity: Activity.habitatControl, status: PracticeStatus.done),
        (activity: Activity.census, status: PracticeStatus.inProgress),
      ],
    );
    final advice = result.onTrackAdvice!;
    expect(advice.kind, AdviceKind.recommendation);
    expect(advice.level, AdviceLevel.caution);
    expect(advice.referenceId, ReferenceIds.threeOfSevenRule);
    expect(advice.text, result.onTrackWarning);

    final september = evaluateThreeOfSeven(
      year: 2026,
      today: DateTime(2026, 9, 30),
      statuses: const [],
    );
    expect(september.onTrackAdvice, isNull);
  });

  test('S02-19 AC8: the minimum acreage note is sourced advice citing 96-354; the helper isn\'t advice', () {
    const note = AcreageNotice(AcreageNoticeKind.note, 'The note.');
    expect(
      note.advice,
      const Advice.sourced(
        'The note.',
        referenceId: ReferenceIds.comptroller96354,
      ),
    );
    expect(note.advice!.level, AdviceLevel.info);
    expect(const AcreageNotice(AcreageNoticeKind.helper, 'x').advice, isNull);
  });

  group('S02-19 AC9: catalogWindowAdvice', () {
    const dec = TimingWindow(12, 3);

    test('S02-19 AC9: the catalog\'s default window gets an info Recommendation with no link', () {
      final advice = catalogWindowAdvice(defaultWindow: dec, window: dec)!;
      expect(advice.kind, AdviceKind.recommendation);
      expect(advice.level, AdviceLevel.info);
      expect(
        advice.text,
        "Default timing from the app's starter catalog. Use the window your "
        'plan gives, if it gives one.',
      );
      expect(advice.referenceId, isNull);
      expect(advice.link, isNull);
    });

    test('S02-19 AC9: a changed window or a custom practice gets none', () {
      expect(
        catalogWindowAdvice(defaultWindow: dec, window: const TimingWindow(1, 3)),
        isNull,
      );
      expect(
        catalogWindowAdvice(defaultWindow: dec, window: const TimingWindow(12, 2)),
        isNull,
      );
      expect(catalogWindowAdvice(defaultWindow: null, window: dec), isNull);
    });

    test('S02-19 AC9: with a tpwdRef and references, it is sourced advice citing the first reference', () {
      const first = AdviceLink(
        title: 'Brush management',
        url: 'https://tpwd.texas.gov/a.pdf#page=3',
      );
      final advice = catalogWindowAdvice(
        defaultWindow: dec,
        window: dec,
        tpwdRef: 'Edwards Plateau guidelines, p. 14',
        firstReference: first,
      )!;
      expect(advice.kind, AdviceKind.sourced);
      expect(advice.link, first);
      expect(advice.text, catalogWindowAdviceText);
      // A tpwdRef with no link, or a link with no tpwdRef, isn't a source.
      expect(
        catalogWindowAdvice(
          defaultWindow: dec,
          window: dec,
          tpwdRef: 'Edwards Plateau guidelines, p. 14',
        )!.kind,
        AdviceKind.recommendation,
      );
      expect(
        catalogWindowAdvice(
          defaultWindow: dec,
          window: dec,
          firstReference: first,
        )!.kind,
        AdviceKind.recommendation,
      );
    });
  });
}
