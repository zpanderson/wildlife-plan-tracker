// QA round 10: S02-23's domain rules (AC8, AC10, AC12), probed at their
// edges: effective dates on each side of a window's end, a window moved by a
// version, windows that wrap the year end, a practice limited to other
// years, moves into another year, a practice dropped and brought back, and
// ties on an effective date in every order.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/agenda.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/retired_practices.dart';
import 'package:wildlife_plan_tracker/core/domain/schedule.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

PlanVersionInfo version(
  String id,
  int number, {
  required DateTime from,
  DateTime? to,
  int startYear = 2026,
  PlanVersionStatus? status,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status:
      status ??
      (to == null ? PlanVersionStatus.active : PlanVersionStatus.superseded),
  effectiveFrom: from,
  effectiveTo: to,
  startYear: startYear,
);

PlannedPracticeInfo practice(
  String key, {
  int start = 1,
  int end = 12,
  List<int> years = const [],
  Activity activity = Activity.supplementalFood,
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: key,
  unit: PracticeUnit.acres,
  targetAmount: 5,
  years: years,
  window: TimingWindow(start, end),
);

/// The overdue practices of [plans] on [today], each with its label, from
/// the version that counts for today (as Home and the Agenda work it out).
Map<String, String> overdueLabels(PropertyPlans plans, DateTime today) {
  final current = versionForYear(plans.versions, today.year, today)!;
  return {
    for (final item in overduePractices(
      today: today,
      version: current,
      practices: plans.practicesOf(current.id),
      progress: const <String, PracticeProgress>{},
    ))
      item.practice.practiceKey: windowEndedLabel(
        isAddedAfterWindow(item, plans) ? item.addedAfterItsWindow() : item,
      ),
  };
}

const added = ', before it was added to your plan';

List<List<T>> permutations<T>(List<T> items) {
  if (items.length <= 1) return [items];
  return [
    for (var i = 0; i < items.length; i++)
      for (final rest in permutations([
        ...items.sublist(0, i),
        ...items.sublist(i + 1),
      ]))
        [items[i], ...rest],
  ];
}

void main() {
  group('QA S02-23 AC10: added after its window, at the edges', () {
    test('QA S02-23 AC10: v2 taking effect on the window\'s last day (May 31) '
        'had it then, so not worded; from the day after (Jun 1) it is', () {
      for (final (from, expected) in [
        (d(2026, 5, 31), 'Window ended May 31'),
        (d(2026, 6, 1), 'Window ended May 31$added'),
      ]) {
        final plans = PropertyPlans(
          versions: [
            version(
              'v1',
              1,
              from: d(2026, 1, 1),
              to: from.subtract(const Duration(days: 1)),
            ),
            version('v2', 2, from: from),
          ],
          practicesByVersion: {
            'v1': [practice('brush')],
            'v2': [practice('brush'), practice('plots', start: 4, end: 5)],
          },
        );
        expect(
          overdueLabels(plans, d(2026, 7, 2))['plots'],
          expected,
          reason: 'v2 from $from',
        );
      }
    });

    test('QA S02-23 AC10: a Jul 1 version adding a Mar–May practice is '
        'worded on Jul 1 itself and on Dec 31, in the order and dates of '
        'overduePractices', () {
      final plans = PropertyPlans(
        versions: [
          version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
          version('v2', 2, from: d(2026, 7, 1)),
        ],
        practicesByVersion: {
          'v1': [practice('early', start: 1, end: 2)],
          'v2': [
            practice('early', start: 1, end: 2),
            practice('spring', start: 3, end: 5),
          ],
        },
      );
      for (final today in [d(2026, 7, 1), d(2026, 12, 31)]) {
        expect(overdueLabels(plans, today), {
          'early': 'Window ended Feb 28',
          'spring': 'Window ended May 31$added',
        });
      }
    });

    test('QA S02-23 AC10: a key v1 had with another window (Aug–Sep), which '
        'v2 moves to Apr–May, is not worded: the key was in the plan on '
        'May 31 (as AC10 reads, by key)', () {
      final plans = PropertyPlans(
        versions: [
          version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
          version('v2', 2, from: d(2026, 7, 1)),
        ],
        practicesByVersion: {
          'v1': [practice('plots', start: 8, end: 9)],
          'v2': [practice('plots', start: 4, end: 5)],
        },
      );
      expect(overdueLabels(plans, d(2026, 7, 2)), {
        'plots': 'Window ended May 31',
      });
    });

    test('QA S02-23 AC10: a key v1 had only for 2027 (S02-15), which v2 '
        'makes every year with Apr–May, is worded in 2026', () {
      final plans = PropertyPlans(
        versions: [
          version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
          version('v2', 2, from: d(2026, 7, 1)),
        ],
        practicesByVersion: {
          'v1': [
            practice('plots', start: 4, end: 5, years: [2027]),
          ],
          'v2': [practice('plots', start: 4, end: 5)],
        },
      );
      expect(overdueLabels(plans, d(2026, 7, 2)), {
        'plots': 'Window ended May 31$added',
      });
    });

    test('QA S02-23 AC10: windows that wrap the year end (Dec–Feb, Nov–Jan) '
        'added by a Jul 1 version end on Dec 31, so they are never overdue '
        'in the year and never worded', () {
      final plans = PropertyPlans(
        versions: [
          version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
          version('v2', 2, from: d(2026, 7, 1)),
        ],
        practicesByVersion: {
          'v1': [practice('brush')],
          'v2': [
            practice('brush'),
            practice('burning', start: 12, end: 2),
            practice('harvest', start: 11, end: 1),
          ],
        },
      );
      for (final today in [d(2026, 7, 2), d(2026, 11, 30), d(2026, 12, 31)]) {
        expect(overdueLabels(plans, today), isEmpty, reason: '$today');
      }
    });

    test('QA S02-23 AC10: a first plan (v1 from Jan 1 of its start year) is '
        'never worded, whatever its windows', () {
      final plans = PropertyPlans(
        versions: [version('v1', 1, from: d(2026, 1, 1))],
        practicesByVersion: {
          'v1': [
            practice('jan', start: 1, end: 1),
            practice('spring', start: 3, end: 5),
          ],
        },
      );
      expect(overdueLabels(plans, d(2026, 11, 30)), {
        'jan': 'Window ended Jan 31',
        'spring': 'Window ended May 31',
      });
    });

    test('QA S02-23 AC10 AC12: a version that ends before it begins (a tie) '
        'never had the key, so a key only it had is still worded', () {
      // v1 Jan 1–Apr 30 without plots; v2 from May 1 ending Apr 30 (never
      // in effect) with plots; v3 from May 1 without; v4 from Jul 1 adds
      // plots (Apr–May).
      final versions = [
        version('v1', 1, from: d(2026, 1, 1), to: d(2026, 4, 30)),
        version('v2', 2, from: d(2026, 5, 1), to: d(2026, 4, 30)),
        version('v3', 3, from: d(2026, 5, 1), to: d(2026, 6, 30)),
        version('v4', 4, from: d(2026, 7, 1)),
      ];
      final practices = {
        'v1': [practice('brush')],
        'v2': [practice('brush'), practice('plots', start: 4, end: 5)],
        'v3': [practice('brush')],
        'v4': [practice('brush'), practice('plots', start: 4, end: 5)],
      };
      for (final order in permutations(versions)) {
        final plans = PropertyPlans(
          versions: order,
          practicesByVersion: practices,
        );
        expect(overdueLabels(plans, d(2026, 7, 2)), {
          'plots': 'Window ended May 31$added',
        }, reason: [for (final v in order) v.id].join(','));
      }
    });
  });

  group('QA S02-23 AC12: ties on an effective date, in any order', () {
    test('QA S02-23 AC12: the never-in-effect version is the higher number '
        '(v3 ends before it begins); nothing is retired and K5 is not', () {
      final versions = [
        version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
        version('v2', 2, from: d(2026, 7, 1)),
        version(
          'v3',
          3,
          from: d(2026, 7, 1),
          to: d(2026, 6, 30),
          status: PlanVersionStatus.superseded,
        ),
      ];
      final practices = {
        'v1': [practice('K1')],
        'v2': [practice('K1')],
        'v3': [practice('K1'), practice('K5')],
      };
      for (final order in permutations(versions)) {
        final ids = [for (final v in order) v.id].join(',');
        expect(
          retiredPractices(
            year: 2026,
            today: d(2026, 11, 30),
            versions: order,
            practicesByVersion: practices,
          ),
          isEmpty,
          reason: ids,
        );
        expect(versionInEffectOn(order, d(2026, 8, 1))?.id, 'v2', reason: ids);
        expect(versionForYear(order, 2026, d(2026, 11, 30))?.id, 'v2');
      }
    });

    test('QA S02-23 AC12: a key dropped only by the never-in-effect version '
        'is not retired; one dropped by the version in effect is, dropped '
        'Jul 1', () {
      final versions = [
        version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30)),
        version('v2', 2, from: d(2026, 7, 1), to: d(2026, 6, 30)),
        version('v3', 3, from: d(2026, 7, 1)),
      ];
      final practices = {
        'v1': [practice('K1'), practice('K5'), practice('K6')],
        'v2': [practice('K1')],
        'v3': [practice('K1'), practice('K5')],
      };
      for (final order in permutations(versions)) {
        final retired = retiredPractices(
          year: 2026,
          today: d(2026, 11, 30),
          versions: order,
          practicesByVersion: practices,
        );
        expect(
          [for (final r in retired) (r.practiceKey, r.droppedOn)],
          [('K6', d(2026, 7, 1))],
          reason: [for (final v in order) v.id].join(','),
        );
      }
    });

    test('QA S02-23 AC12: isEverInEffect and isInEffectOn for a draft, a '
        'version with no date, a one-day version and a reversed one', () {
      expect(
        version('a', 1, from: d(2026, 7, 1), to: d(2026, 7, 1)).isEverInEffect,
        isTrue,
      );
      expect(
        version(
          'a',
          1,
          from: d(2026, 7, 1),
          to: d(2026, 7, 1),
        ).isInEffectOn(d(2026, 7, 1)),
        isTrue,
      );
      final reversed = version('b', 1, from: d(2026, 7, 1), to: d(2026, 6, 30));
      expect(reversed.isEverInEffect, isFalse);
      expect(reversed.isInEffectOn(d(2026, 6, 30)), isFalse);
      expect(reversed.isInEffectOn(d(2026, 7, 1)), isFalse);
      final draft = version(
        'c',
        1,
        from: d(2026, 1, 1),
        status: PlanVersionStatus.draft,
      );
      expect(draft.isEverInEffect, isFalse);
      final undated = PlanVersionInfo(
        id: 'u',
        versionNumber: 1,
        status: PlanVersionStatus.active,
        startYear: 2026,
      );
      expect(undated.isEverInEffect, isFalse);
      // Times of day don't matter: a version from Jul 1 at 23:00 to Jul 1
      // at 01:00 is in effect on Jul 1.
      expect(
        version(
          'e',
          1,
          from: DateTime.utc(2026, 7, 1, 23),
          to: DateTime.utc(2026, 7, 1, 1),
        ).isEverInEffect,
        isTrue,
      );
    });
  });

  group('QA S02-23 AC8: a retired practice\'s entry moved', () {
    final v1 = version('v1', 1, from: d(2026, 1, 1), to: d(2026, 6, 30));
    final v2 = version('v2', 2, from: d(2026, 7, 1));
    final brush = practice('brush', activity: Activity.habitatControl);
    final census = practice('census', activity: Activity.census);
    final plans = PropertyPlans(
      versions: [v2, v1],
      practicesByVersion: {
        'v1': [brush, census],
        'v2': [census],
      },
    );

    Advice? moved(
      DateTime to, {
      DateTime? from,
      DateTime? today,
      PropertyPlans? using,
    }) => editedEntryPlanYearAdvice(
      plans: using ?? plans,
      practiceKey: 'brush',
      description: 'Brush management',
      savedStartDate: from ?? d(2026, 3, 1),
      startDate: to,
      today: today ?? d(2026, 11, 30),
    );

    const retiredText =
        'Brush management was dropped from your plan on Jul 1, 2026, so this '
        "entry won't count toward 2026's targets or 3-of-7. It's kept with "
        'the practice and marked "Retired". If the work is part of your '
        'plan, update the plan.';

    void expectCautionRecommendation(Advice? advice) {
      expect(advice, isNotNull);
      expect(advice!.kind, AdviceKind.recommendation);
      expect(advice.level, AdviceLevel.caution);
      expect(advice.referenceId, ReferenceIds.comptroller96354);
      // Advice never blocks: only validations do (NFR-15). The type has no
      // blocking level.
      expect(advice.level, isNot(AdviceLevel.error));
    }

    test('QA S02-23 AC8: within its year: to the drop date (Jul 1) and Dec '
        '31 gives the retired text; to Jun 30, the day before, gives none', () {
      for (final to in [d(2026, 7, 1), d(2026, 12, 31), d(2026, 11, 30)]) {
        final advice = moved(to);
        expectCautionRecommendation(advice);
        expect(advice!.text, retiredText, reason: '$to');
      }
      expect(moved(d(2026, 6, 30)), isNull);
      expect(moved(d(2026, 1, 1)), isNull);
    });

    test('QA S02-23 AC8: an entry already after the drop, moved to another '
        'day after it, gets the retired text; unchanged, none', () {
      expect(moved(d(2026, 9, 1), from: d(2026, 8, 1))?.text, retiredText);
      expect(moved(d(2026, 8, 1), from: d(2026, 8, 1)), isNull);
      // A time of day on the same calendar day isn't a change.
      expect(moved(DateTime.utc(2026, 8, 1, 18), from: d(2026, 8, 1)), isNull);
    });

    test('QA S02-23 AC8: into 2025, before any plan, brush isn\'t retired in '
        '2025, so S02-19 AC17\'s text for 2025', () {
      final advice = moved(d(2025, 12, 15));
      expectCautionRecommendation(advice);
      expect(
        advice!.text,
        "Brush management isn't in your plan for 2025, so this entry won't "
        "count toward 2025's progress or 3-of-7. It's kept with the practice "
        'and marked "Outside plan years". If the work is part of your plan, '
        'update the plan.',
      );
    });

    test('QA S02-23 AC8: into 2027 (today Feb 1, 2027), brush was retired in '
        '2026, not 2027, so S02-19 AC17\'s text for 2027', () {
      final advice = moved(
        d(2027, 1, 15),
        from: d(2026, 3, 1),
        today: d(2027, 2, 1),
      );
      expectCautionRecommendation(advice);
      expect(
        advice!.text,
        startsWith("Brush management isn't in your plan for 2027"),
      );
      // The same entry moved within 2026 on that day still gets the
      // retired text (2026 is over; v2 was in effect on Dec 31).
      expect(moved(d(2026, 8, 1), today: d(2027, 2, 1))?.text, retiredText);
    });

    test('QA S02-23 AC8: before v2 takes effect (today Jun 20), the move to '
        'Jul 15 gets AC17\'s text; on Jul 1 the retired text', () {
      expect(
        moved(
          d(2026, 7, 15),
          from: d(2026, 6, 15),
          today: d(2026, 6, 20),
        )?.text,
        startsWith("Brush management isn't in your plan for 2026"),
      );
      expect(
        moved(d(2026, 7, 1), from: d(2026, 6, 15), today: d(2026, 7, 1))?.text,
        retiredText,
      );
    });

    test('QA S02-23 AC8: dropped by v2 (Jul 1), brought back by v3 (Oct 1): '
        'not retired in 2026, so a move to Aug 1 gets AC17\'s text and a '
        'move to Oct 15 none', () {
      final backAgain = PropertyPlans(
        versions: [
          v1,
          version('v2', 2, from: d(2026, 7, 1), to: d(2026, 9, 30)),
          version('v3', 3, from: d(2026, 10, 1)),
        ],
        practicesByVersion: {
          'v1': [brush, census],
          'v2': [census],
          'v3': [brush, census],
        },
      );
      expect(backAgain.retiredIn(2026, d(2026, 11, 30)), isEmpty);
      expect(
        moved(d(2026, 8, 1), using: backAgain)?.text,
        startsWith("Brush management isn't in your plan for 2026"),
      );
      expect(moved(d(2026, 10, 15), using: backAgain), isNull);
      // Observation 110: yet v3 sets 2026's targets and has brush, so an
      // Aug 1 brush entry is grouped under the practice and counts.
      final year = backAgain.forYear(2026, d(2026, 11, 30))!;
      expect(year.version.id, 'v3');
      final grouped = classifyEntries(
        year: 2026,
        practices: year.practices,
        entries: [
          EntryInfo(
            id: 'e1',
            practiceKey: 'brush',
            activity: Activity.habitatControl,
            startDate: d(2026, 8, 1),
            amount: 5,
            unit: PracticeUnit.acres,
            createdAt: d(2026, 8, 1),
          ),
        ],
        retired: backAgain.retiredIn(2026, d(2026, 11, 30)),
      );
      expect([for (final e in grouped.forPractice('brush')) e.id], ['e1']);
      expect(grouped.outsidePlanYears, isEmpty);
    });

    test('QA S02-23 AC8: the retired text uses the retired practice\'s own '
        'drop date (v2 from Dec 31: "Dec 31, 2026")', () {
      final lateDrop = PropertyPlans(
        versions: [
          version('v1', 1, from: d(2026, 1, 1), to: d(2026, 12, 30)),
          version('v2', 2, from: d(2026, 12, 31)),
        ],
        practicesByVersion: {
          'v1': [brush, census],
          'v2': [census],
        },
      );
      expect(
        moved(d(2026, 12, 31), today: d(2026, 12, 31), using: lateDrop)?.text,
        startsWith(
          'Brush management was dropped from your plan on Dec 31, 2026, so',
        ),
      );
    });
  });
}
