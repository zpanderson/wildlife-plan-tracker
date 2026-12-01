// S03-30 AC1 and AC5: the pure rules behind leaving an unchanged edit and
// the advice on a new version's date.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_edit_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

PlannedPracticeInfo burning({
  String practiceKey = 'key-burning',
  Activity activity = Activity.habitatControl,
  String? catalogKey = 'prescribed_burning',
  String description = 'Prescribed burning',
  double? targetAmount = 10,
  PracticeUnit unit = PracticeUnit.acres,
  String? location = 'North pasture',
  List<int> years = const [2026, 2027],
  TimingWindow? window,
  Frequency frequency = Frequency.once,
  int sortOrder = 0,
}) => PlannedPracticeInfo(
  practiceKey: practiceKey,
  activity: activity,
  catalogKey: catalogKey,
  description: description,
  targetAmount: targetAmount,
  unit: unit,
  location: location,
  years: years,
  window: window ?? TimingWindow(12, 3),
  frequency: frequency,
  sortOrder: sortOrder,
);

PlannedPracticeInfo spotlight({int sortOrder = 1}) => PlannedPracticeInfo(
  practiceKey: 'key-spotlight',
  activity: Activity.census,
  catalogKey: 'spotlight_counts',
  description: 'Spotlight counts',
  unit: PracticeUnit.each,
  window: TimingWindow(8, 10),
  frequency: Frequency.times(3),
  sortOrder: sortOrder,
);

PlanEditContent content({
  int? startYear = 2026,
  int? endYear = 2030,
  List<String> targetSpecies = const ['White-tailed deer', 'Bobwhite quail'],
  String? preparer = 'Hill Country Wildlife Services',
  bool preparedByOwner = false,
  Iterable<Activity> activities = const [
    Activity.habitatControl,
    Activity.census,
  ],
  List<PlannedPracticeInfo>? practices,
  List<String> documentIds = const ['doc-a', 'doc-b'],
}) => PlanEditContent(
  startYear: startYear,
  endYear: endYear,
  targetSpecies: targetSpecies,
  preparer: preparer,
  preparedByOwner: preparedByOwner,
  activities: activities,
  practices: practices ?? [burning(), spotlight()],
  documentIds: documentIds,
);

bool unchanged(PlanEditContent draft) =>
    editDraftUnchanged(base: content(), draft: draft);

void main() {
  group('S03-30 AC1: editDraftUnchanged', () {
    test('S03-30 AC1: true for a draft just made from the base', () {
      expect(unchanged(content()), isTrue);
    });

    group('the plan fields', () {
      test('S03-30 AC1: a changed start year is a change', () {
        expect(unchanged(content(startYear: 2027)), isFalse);
      });
      test('S03-30 AC1: a changed end year is a change', () {
        expect(unchanged(content(endYear: 2031)), isFalse);
      });
      test('S03-30 AC1: "Ongoing" is a change', () {
        expect(unchanged(content(endYear: null)), isFalse);
      });
      test('S03-30 AC1: a changed target species name is a change', () {
        expect(
          unchanged(
            content(targetSpecies: ['White-tailed deer', 'Scaled quail']),
          ),
          isFalse,
        );
      });
      test('S03-30 AC1: target species in another order is a change', () {
        expect(
          unchanged(
            content(targetSpecies: ['Bobwhite quail', 'White-tailed deer']),
          ),
          isFalse,
        );
      });
      test('S03-30 AC1: a changed preparer is a change', () {
        expect(unchanged(content(preparer: 'Someone else')), isFalse);
      });
      test('S03-30 AC1: "I prepared this plan myself" is a change', () {
        expect(
          unchanged(content(preparer: null, preparedByOwner: true)),
          isFalse,
        );
      });
    });

    group('the activities', () {
      test('S03-30 AC1: an activity ticked is a change', () {
        expect(
          unchanged(
            content(
              activities: [
                Activity.habitatControl,
                Activity.census,
                Activity.supplementalWater,
              ],
            ),
          ),
          isFalse,
        );
      });
      test('S03-30 AC1: an activity unticked is a change', () {
        expect(
          unchanged(content(activities: [Activity.habitatControl])),
          isFalse,
        );
      });
      test('S03-30 AC1: activities compare as a set', () {
        expect(
          unchanged(
            content(activities: [Activity.census, Activity.habitatControl]),
          ),
          isTrue,
        );
      });
    });

    group('the practices', () {
      test('S03-30 AC1: a practice added is a change', () {
        expect(
          unchanged(
            content(
              practices: [
                burning(),
                spotlight(),
                burning(practiceKey: 'key-new', sortOrder: 2),
              ],
            ),
          ),
          isFalse,
        );
      });
      test('S03-30 AC1: a practice deleted is a change', () {
        expect(unchanged(content(practices: [burning()])), isFalse);
      });

      final changes = <String, PlannedPracticeInfo>{
        'activity': burning(activity: Activity.erosionControl),
        'catalog entry': burning(catalogKey: 'brush_management'),
        'description': burning(description: 'Burning'),
        'target amount': burning(targetAmount: 12),
        'unit': burning(unit: PracticeUnit.miles),
        'area or location': burning(location: 'South pasture'),
        'years': burning(years: const [2026]),
        'window start': burning(window: TimingWindow(11, 3)),
        'window end': burning(window: TimingWindow(12, 4)),
        'frequency kind': burning(frequency: Frequency.monthly),
        'frequency count': burning(frequency: Frequency.times(2)),
        'place in the order': burning(sortOrder: 5),
      };
      for (final MapEntry(key: field, value: practice) in changes.entries) {
        test('S03-30 AC1: a practice\'s $field changed is a change', () {
          expect(
            unchanged(content(practices: [practice, spotlight()])),
            isFalse,
          );
        });
      }

      test('S03-30 AC1: a practice\'s years compare as a set', () {
        expect(
          unchanged(
            content(
              practices: [
                burning(years: const [2027, 2026]),
                spotlight(),
              ],
            ),
          ),
          isTrue,
        );
      });

      test('S03-30 AC1: deleting a practice and adding the same catalog practice again is a change', () {
        expect(
          unchanged(
            content(
              practices: [
                spotlight(),
                burning(practiceKey: 'key-burning-again'),
              ],
            ),
          ),
          isFalse,
        );
      });
    });

    group('the files', () {
      test('S03-30 AC1: a file added is a change', () {
        expect(
          unchanged(content(documentIds: ['doc-a', 'doc-b', 'doc-c'])),
          isFalse,
        );
      });
      test('S03-30 AC1: a file removed is a change', () {
        expect(unchanged(content(documentIds: ['doc-a'])), isFalse);
      });
      test('S03-30 AC1: a file replaced is a change', () {
        expect(unchanged(content(documentIds: ['doc-a', 'doc-c'])), isFalse);
      });
      test('S03-30 AC1: a file moved is a change', () {
        expect(unchanged(content(documentIds: ['doc-b', 'doc-a'])), isFalse);
      });
    });

    group('undone by hand', () {
      test('S03-30 AC1: a target changed from 10 to 12 and back to 10 is no change', () {
        final changed = content(
          practices: [burning(targetAmount: 12), spotlight()],
        );
        expect(unchanged(changed), isFalse);
        final back = content(
          practices: [burning(targetAmount: 10), spotlight()],
        );
        expect(unchanged(back), isTrue);
      });

      test(
        'S03-30 AC1: an activity ticked and unticked again is no change',
        () {
          expect(
            unchanged(
              content(
                activities: [
                  Activity.habitatControl,
                  Activity.census,
                  Activity.predatorControl,
                ],
              ),
            ),
            isFalse,
          );
          expect(
            unchanged(
              content(activities: [Activity.habitatControl, Activity.census]),
            ),
            isTrue,
          );
        },
      );
    });

    test('S03-30 AC1: practices are matched by practiceKey, not by their place in the list', () {
      expect(unchanged(content(practices: [spotlight(), burning()])), isTrue);
    });
  });

  group('S03-30 AC5: effectiveDateAdvice', () {
    Advice? advice(DateTime? from, int? startYear) => effectiveDateAdvice(
      effectiveFrom: from,
      startYear: startYear,
      newVersionNumber: 2,
      previousVersionNumber: 1,
    );

    test('S03-30 AC5: Jul 1, 2026 with plan years from 2027 is a caution Recommendation with no link', () {
      expect(
        advice(DateTime.utc(2026, 7, 1), 2027),
        const Advice.recommendation(
          "Version 2's plan years start in 2027, so 2026 will have no plan "
          'from Jul 1. To keep version 1 for the rest of 2026, choose Jan '
          '1, 2027.',
        ),
      );
      final result = advice(DateTime.utc(2026, 7, 1), 2027)!;
      expect(result.kind, AdviceKind.recommendation);
      expect(result.level, AdviceLevel.caution);
      expect(result.referenceId, isNull);
      expect(result.link, isNull);
    });

    test('S03-30 AC5: Jan 1, 2026 with plan years from 2027', () {
      expect(
        advice(DateTime.utc(2026), 2027)?.text,
        "Version 2's plan years start in 2027, so 2026 will have no plan "
        'from Jan 1. To keep version 1 for the rest of 2026, choose Jan 1, '
        '2027.',
      );
    });

    test('S03-30 AC5: Jul 1, 2026 with plan years from 2028', () {
      expect(
        advice(DateTime.utc(2026, 7, 1), 2028)?.text,
        "Version 2's plan years start in 2028, so 2026 and 2027 will have no "
        'plan from Jul 1, 2026. To keep version 1 until then, choose Jan 1, '
        '2028.',
      );
    });

    test('S03-30 AC5: Jul 1, 2025 with plan years from 2028', () {
      expect(
        advice(DateTime.utc(2025, 7, 1), 2028)?.text,
        "Version 2's plan years start in 2028, so 2025 to 2027 will have no "
        'plan from Jul 1, 2025. To keep version 1 until then, choose Jan 1, '
        '2028.',
      );
    });

    test('S03-30 AC5: the version numbers come from the arguments', () {
      expect(
        effectiveDateAdvice(
          effectiveFrom: DateTime.utc(2026, 7, 1),
          startYear: 2027,
          newVersionNumber: 4,
          previousVersionNumber: 3,
        )?.text,
        "Version 4's plan years start in 2027, so 2026 will have no plan "
        'from Jul 1. To keep version 3 for the rest of 2026, choose Jan 1, '
        '2027.',
      );
    });

    test('S03-30 AC5: null when the date is in the start year or later, or either is missing', () {
      expect(advice(DateTime.utc(2027), 2027), isNull);
      expect(advice(DateTime.utc(2026, 7, 1), 2025), isNull);
      expect(advice(DateTime.utc(2026, 7, 1), 2026), isNull);
      expect(advice(null, 2027), isNull);
      expect(advice(DateTime.utc(2026, 7, 1), null), isNull);
    });

    test('S03-30 AC5: validateNewVersion accepts Jul 1, 2026 for plan years from 2027 (advice, not a block)', () {
      expect(
        validateNewVersion(
          effectiveFrom: DateTime.utc(2026, 7, 1),
          previousEffectiveFrom: DateTime.utc(2026),
          changeNote: 'Plan years from 2027',
          today: DateTime.utc(2026, 11, 28),
        ).isValid,
        isTrue,
      );
    });

    test('S03-30 AC6: the suggested date is Jan 1 of the start year', () {
      expect(suggestedEffectiveDate(2027), DateTime.utc(2027));
    });
  });
}
