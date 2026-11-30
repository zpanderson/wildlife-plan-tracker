import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_edit_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';

void main() {
  final previous = DateTime.utc(2026);
  final today = DateTime(2026, 11, 29);

  NewVersionErrors check(DateTime? effectiveFrom, [String? note = 'Note']) =>
      validateNewVersion(
        effectiveFrom: effectiveFrom,
        previousEffectiveFrom: previous,
        changeNote: note,
        today: today,
      );

  group('validateNewVersion (S02-12 AC9)', () {
    test('S02-12 AC9: no date gives "Choose the date the new version takes '
        'effect"', () {
      final errors = check(null);
      expect(
        errors.effectiveFrom,
        'Choose the date the new version takes effect',
      );
      expect(errors.changeNote, isNull);
      expect(errors.isValid, isFalse);
    });

    test('S02-12 AC9: 2026-01-01 or earlier gives "The new version must '
        'take effect after Jan 1, 2026."', () {
      for (final date in [
        DateTime.utc(2026),
        DateTime.utc(2025, 12, 31),
        DateTime.utc(2020, 6, 1),
      ]) {
        expect(
          check(date).effectiveFrom,
          'The new version must take effect after Jan 1, 2026.',
          reason: '$date',
        );
      }
    });

    test('S02-12 AC9: 2028-01-01 gives "Choose a date no later than Dec 31, '
        '2027."', () {
      expect(
        check(DateTime.utc(2028)).effectiveFrom,
        'Choose a date no later than Dec 31, 2027.',
      );
      expect(
        check(DateTime.utc(2030, 5, 1)).effectiveFrom,
        'Choose a date no later than Dec 31, 2027.',
      );
    });

    test('S02-12 AC9: 2026-01-02 and 2027-12-31 are valid', () {
      for (final date in [
        DateTime.utc(2026, 1, 2),
        DateTime.utc(2027, 12, 31),
        DateTime.utc(2026, 11, 29),
        DateTime.utc(2027, 1, 1),
      ]) {
        final errors = check(date);
        expect(errors.isValid, isTrue, reason: '$date');
        expect(errors.messages, isEmpty);
      }
    });

    test('S02-12 AC9: a blank or spaces-only note gives "Describe what '
        'changed"', () {
      for (final note in [null, '', '   ', '\n\t ']) {
        final errors = check(DateTime.utc(2026, 7, 1), note);
        expect(errors.changeNote, 'Describe what changed', reason: '"$note"');
        expect(errors.effectiveFrom, isNull);
      }
    });

    test('S02-12 AC9: 501 characters gives "Use 500 characters or fewer"; '
        '500 is valid', () {
      final date = DateTime.utc(2026, 7, 1);
      expect(check(date, 'a' * 501).changeNote, 'Use 500 characters or fewer');
      expect(check(date, 'a' * 500).changeNote, isNull);
      // Characters as the user sees them, after trimming (S02-7).
      expect(check(date, '  ${'é' * 500}  ').changeNote, isNull);
      expect(check(date, '👍🏽' * 500).changeNote, isNull);
      expect(
        check(date, '👍🏽' * 501).changeNote,
        'Use 500 characters or fewer',
      );
      expect(maxChangeNoteLength, 500);
    });

    test('S02-12 AC9: both fields can be wrong at once; the messages list '
        'the date first', () {
      final errors = check(null, ' ');
      expect(errors.messages, [
        'Choose the date the new version takes effect',
        'Describe what changed',
      ]);
      expect(PlanEditException(errors).messages, errors.messages);
    });

    test('S02-12 AC9: dates are compared by calendar day, and the limit '
        'follows today\'s year', () {
      expect(check(DateTime(2026, 1, 1, 23, 59)).effectiveFrom, isNotNull);
      expect(check(DateTime(2026, 1, 2, 0, 1)).isValid, isTrue);
      final nextYear = validateNewVersion(
        effectiveFrom: DateTime.utc(2028, 12, 31),
        previousEffectiveFrom: previous,
        changeNote: 'Note',
        today: DateTime(2027, 1, 1),
      );
      expect(nextYear.isValid, isTrue);
      expect(
        latestEffectiveDate(DateTime(2026, 11, 29)),
        DateTime.utc(2027, 12, 31),
      );
    });
  });

  group('defaultEffectiveDate (S02-12 notes)', () {
    test('S02-12 AC9: today, or the day after the previous version\'s date '
        'when today isn\'t after it', () {
      expect(
        defaultEffectiveDate(
          DateTime(2026, 11, 29, 15, 30),
          DateTime.utc(2026),
        ),
        DateTime.utc(2026, 11, 29),
      );
      expect(
        defaultEffectiveDate(
          DateTime(2026, 11, 29),
          DateTime.utc(2026, 11, 29),
        ),
        DateTime.utc(2026, 11, 30),
      );
      expect(
        defaultEffectiveDate(DateTime(2026, 11, 29), DateTime.utc(2027)),
        DateTime.utc(2027, 1, 2),
      );
      expect(
        defaultEffectiveDate(DateTime(2027, 2, 1), DateTime.utc(2028, 2, 28)),
        DateTime.utc(2028, 2, 29),
      );
      // The default is always valid for a note that is.
      for (final today in [DateTime(2026, 1, 1), DateTime(2026, 11, 29)]) {
        expect(
          validateNewVersion(
            effectiveFrom: defaultEffectiveDate(today, previous),
            previousEffectiveFrom: previous,
            changeNote: 'Note',
            today: today,
          ).isValid,
          isTrue,
          reason: '$today',
        );
      }
    });
  });

  group('checkPlanYears (S02-12 AC10)', () {
    test('S02-12 AC10: a missing start year, or an end year before it, '
        'throws PlanValidationException', () {
      expect(
        () => checkPlanYears(startYear: null, endYear: null),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.missingStartYear,
            'missingStartYear',
            isTrue,
          ),
        ),
      );
      expect(
        () => checkPlanYears(startYear: 2026, endYear: 2025),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.endYearBeforeStartYear,
            'endYearBeforeStartYear',
            isTrue,
          ),
        ),
      );
      checkPlanYears(startYear: 2026, endYear: null);
      checkPlanYears(startYear: 2026, endYear: 2026);
      checkPlanYears(startYear: 2026, endYear: 2030);
    });
  });

  group('planTimeline (S02-12 AC7, D7)', () {
    TimelineVersion v(String id, DateTime from, {DateTime? created}) =>
        TimelineVersion(
          id: id,
          effectiveFrom: from,
          createdAt: created ?? DateTime.utc(2026, 1, 1, 9),
        );

    test('S02-12 AC7: ordered by effective date, numbered from 1, the last '
        'active and each other ending the day before the next begins', () {
      final timeline = planTimeline([
        v('c', DateTime.utc(2027)),
        v('a', DateTime.utc(2026)),
        v('b', DateTime.utc(2026, 7, 1)),
      ]);
      expect(timeline, [
        VersionPlace(
          id: 'a',
          versionNumber: 1,
          status: PlanVersionStatus.superseded,
          effectiveTo: DateTime.utc(2026, 6, 30),
        ),
        VersionPlace(
          id: 'b',
          versionNumber: 2,
          status: PlanVersionStatus.superseded,
          effectiveTo: DateTime.utc(2026, 12, 31),
        ),
        const VersionPlace(
          id: 'c',
          versionNumber: 3,
          status: PlanVersionStatus.active,
          effectiveTo: null,
        ),
      ]);
    });

    test('S02-12 AC7: one version is version 1, active, with no end; none '
        'gives an empty timeline', () {
      expect(planTimeline([v('a', DateTime.utc(2026))]), [
        const VersionPlace(
          id: 'a',
          versionNumber: 1,
          status: PlanVersionStatus.active,
          effectiveTo: null,
        ),
      ]);
      expect(planTimeline(const []), isEmpty);
    });

    test('S02-12 AC7: versions in any order give the same result', () {
      final versions = [
        v('a', DateTime.utc(2026)),
        v('b', DateTime.utc(2026, 7, 1)),
        v('c', DateTime.utc(2028, 2, 29)),
        v('d', DateTime.utc(2028, 3, 1)),
      ];
      final expected = planTimeline(versions);
      expect(expected.map((p) => p.id), ['a', 'b', 'c', 'd']);
      expect(expected[1].effectiveTo, DateTime.utc(2028, 2, 28));
      expect(expected[2].effectiveTo, DateTime.utc(2028, 2, 29));
      for (final order in [
        [3, 2, 1, 0],
        [1, 3, 0, 2],
        [2, 0, 3, 1],
      ]) {
        expect(planTimeline([for (final i in order) versions[i]]), expected);
      }
    });

    test(
      'S02-12 AC7: ties on the effective date go by created_at, then id',
      () {
        final day = DateTime.utc(2026, 7, 1);
        final timeline = planTimeline([
          v('z', day, created: DateTime.utc(2026, 6, 1, 8)),
          v('y', day, created: DateTime.utc(2026, 6, 1, 9)),
          v('x', day, created: DateTime.utc(2026, 6, 1, 9)),
        ]);
        expect(timeline.map((p) => p.id), ['z', 'x', 'y']);
        expect(timeline.map((p) => p.status), [
          PlanVersionStatus.superseded,
          PlanVersionStatus.superseded,
          PlanVersionStatus.active,
        ]);
      },
    );

    test(
      'S02-12 AC7: what the versions say about themselves (two marked '
      'active, odd numbers) doesn\'t matter; only dates and ids are read',
      () {
        // TimelineVersion holds no status or number, so two "active" rows, or
        // a number from another phone, can't change the result.
        final timeline = planTimeline([
          v('b', DateTime.utc(2026, 7, 1, 23, 30)),
          v('a', DateTime(2026, 1, 1, 0, 1)),
        ]);
        expect(timeline.map((p) => (p.id, p.versionNumber, p.status)), [
          ('a', 1, PlanVersionStatus.superseded),
          ('b', 2, PlanVersionStatus.active),
        ]);
        // Calendar days, read from the values' own fields.
        expect(timeline.first.effectiveTo, DateTime.utc(2026, 6, 30));
      },
    );
  });
}
