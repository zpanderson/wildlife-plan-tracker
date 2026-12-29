// S07-3 AC9, AC13 and AC14: a run's length in time, which form an entry
// has, and a count in progress (design 6.1, 6.3, 6.10; D62, O78).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';

int _at(int hour, int minute) => hour * 60 + minute;

void main() {
  group('S07-3 AC9: a run\'s length in time', () {
    test('S07-3 AC9: (end - start) modulo 24 hours', () {
      expect(runLengthMinutes(_at(21, 42), _at(23, 52)), 130);
      // 10:40 PM to 12:50 AM is 2 h 10 min (O78).
      expect(runLengthMinutes(_at(22, 40), _at(0, 50)), 130);
      expect(runLengthMinutes(_at(21, 0), _at(21, 0)), 0);
      expect(runLengthMinutes(_at(23, 59), _at(0, 0)), 1);
      expect(runLengthMinutes(_at(0, 0), _at(23, 59)), 1439);
      // 9 h 40 min, which S07-8's advice names.
      expect(runLengthMinutes(_at(20, 0), _at(5, 40)), 580);
    });

    test('S07-3 AC9: with no end, or no start, none', () {
      expect(runLengthMinutes(_at(21, 42), null), isNull);
      expect(runLengthMinutes(null, _at(23, 52)), isNull);
      expect(runLengthMinutes(null, null), isNull);
    });
  });

  group('S07-3 AC13: censusFormFor and censusKindOf', () {
    test('S07-3 AC13: a new entry\'s form follows its practice\'s catalog '
        'key', () {
      expect(censusFormFor('spotlight_counts'), CensusKind.count);
      expect(censusFormFor('incidental_observations'), CensusKind.observation);
      expect(censusFormFor('harvest_records'), CensusKind.harvest);
      expect(censusFormFor('nest_box_checks'), CensusKind.nestBoxCheck);
      for (final key in [
        null,
        '',
        'camera_survey',
        'aerial_counts',
        'grazing_management',
        'Spotlight_counts',
      ]) {
        expect(censusFormFor(key), isNull, reason: key);
      }
    });

    test('S07-3 AC13: a saved entry\'s kind follows its detail row', () {
      expect(
        censusKindOf(survey: const SurveyDetail(method: 'spotlight')),
        CensusKind.count,
      );
      expect(
        censusKindOf(survey: const SurveyDetail(method: 'incidental')),
        CensusKind.observation,
      );
      expect(
        censusKindOf(survey: const SurveyDetail(method: 'custom')),
        CensusKind.otherSurvey,
      );
      // A method this build doesn't know (CEN-2's, later) is another survey.
      expect(
        censusKindOf(survey: const SurveyDetail(method: 'cameraSurvey')),
        CensusKind.otherSurvey,
      );
      expect(censusKindOf(harvest: const HarvestDetail()), CensusKind.harvest);
    });

    test('S07-3 AC13: plain with neither row, or only a deleted one', () {
      expect(censusKindOf(), isNull);
      expect(
        censusKindOf(
          survey: const SurveyDetail(method: 'spotlight', deleted: true),
        ),
        isNull,
      );
      expect(censusKindOf(harvest: const HarvestDetail(deleted: true)), isNull);
      expect(
        censusKindOf(
          survey: const SurveyDetail(method: 'custom', deleted: true),
          harvest: const HarvestDetail(),
        ),
        CensusKind.harvest,
      );
    });
  });

  group('S17-5: a nest box check', () {
    test('S17-5: an entry with live checks is one, whatever its practice', () {
      expect(censusKindOf(hasBoxChecks: true), CensusKind.nestBoxCheck);
      expect(
        censusKindOf(hasBoxChecks: true, catalogKey: 'spotlight_counts'),
        CensusKind.nestBoxCheck,
      );
    });

    test('S17-5: with no check yet, the practice says so, unless the entry '
        'has a live survey or harvest record', () {
      const key = 'nest_box_checks';
      expect(censusKindOf(catalogKey: key), CensusKind.nestBoxCheck);
      expect(
        censusKindOf(
          survey: const SurveyDetail(method: 'custom', deleted: true),
          catalogKey: key,
        ),
        CensusKind.nestBoxCheck,
      );
      expect(
        censusKindOf(
          survey: const SurveyDetail(method: 'custom'),
          catalogKey: key,
        ),
        CensusKind.otherSurvey,
      );
      expect(
        censusKindOf(harvest: const HarvestDetail(), catalogKey: key),
        CensusKind.harvest,
      );
      expect(censusKindOf(catalogKey: 'spotlight_counts'), isNull);
    });
  });

  group('S07-3 AC14: a count in progress', () {
    const running = ActiveRunEntry(survey: SurveyDetail(method: 'spotlight'));

    test('S07-3 AC14: a value naming a live entry with a live spotlight '
        'survey and no end minute is in progress', () {
      expect(activeRunState('entry-1', running), ActiveRunState.inProgress);
    });

    test('S07-3 AC14: no value, no count', () {
      expect(activeRunState(null, null), ActiveRunState.none);
      expect(activeRunState('', running), ActiveRunState.none);
    });

    test('S07-3 AC14: a value naming anything else says clear it', () {
      for (final (why, entry) in <(String, ActiveRunEntry?)>[
        ('no such entry', null),
        (
          'a deleted entry',
          const ActiveRunEntry(
            deleted: true,
            survey: SurveyDetail(method: 'spotlight'),
          ),
        ),
        ('a plain entry', const ActiveRunEntry()),
        (
          'a deleted survey',
          const ActiveRunEntry(
            survey: SurveyDetail(method: 'spotlight', deleted: true),
          ),
        ),
        (
          'an observation',
          const ActiveRunEntry(survey: SurveyDetail(method: 'incidental')),
        ),
        (
          'another survey',
          const ActiveRunEntry(survey: SurveyDetail(method: 'custom')),
        ),
        (
          'a count with an end time',
          const ActiveRunEntry(
            survey: SurveyDetail(method: 'spotlight', endMinute: 0),
          ),
        ),
      ]) {
        expect(
          activeRunState('entry-1', entry),
          ActiveRunState.clear,
          reason: why,
        );
      }
    });
  });
}
