// S02-14 AC1, AC2 and AC7 (the validator): what the Entry screen shows for
// an entry, who logged and changed it and when, and the plan-year advice
// when an entry's start date is edited.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_detail.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

const me = 'local:me';
const other = 'local:other';

PlannedPracticeInfo practice(
  String key,
  String description, {
  Activity activity = Activity.habitatControl,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
  targetAmount: 60,
  years: years,
);

PlanVersionInfo version(
  String id,
  int number,
  DateTime from, {
  DateTime? to,
  int startYear = 2026,
  int? endYear,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status: to == null ? PlanVersionStatus.active : PlanVersionStatus.superseded,
  effectiveFrom: from,
  effectiveTo: to,
  startYear: startYear,
  endYear: endYear,
);

/// The wall clock as the test passes it: the stored UTC instant, read as
/// if it were local, so the expected texts don't depend on the zone.
DateTime asLocal(DateTime utc) => DateTime(
  utc.year,
  utc.month,
  utc.day,
  utc.hour,
  utc.minute,
  utc.second,
  utc.millisecond,
);

EntryRecord record({
  String? practiceKey = 'brush',
  Activity activity = Activity.habitatControl,
  DateTime? start,
  DateTime? end,
  double? amount = 12.5,
  PracticeUnit? unit = PracticeUnit.acres,
  String? description,
  DateTime? createdAt,
  DateTime? updatedAt,
  String createdBy = me,
  String? updatedBy,
  String? planVersionId = 'v1',
  double? hours,
  int? costCents,
  String? performedBy,
  String? notes,
}) {
  final created = createdAt ?? DateTime.utc(2026, 3, 14, 15, 42);
  return EntryRecord(
    entry: EntryInfo(
      id: 'e1',
      practiceKey: practiceKey,
      activity: activity,
      startDate: start ?? DateTime.utc(2026, 3, 14),
      endDate: end,
      amount: amount,
      unit: unit,
      description: description,
      createdAt: created,
    ),
    createdBy: createdBy,
    updatedAt: updatedAt ?? created,
    updatedBy: updatedBy ?? createdBy,
    planVersionId: planVersionId,
    hours: hours,
    costCents: costCents,
    performedBy: performedBy,
    notes: notes,
  );
}

void main() {
  final brush = practice('brush', 'Brush management');
  final v1 = version('v1', 1, DateTime.utc(2026));
  final plans = PropertyPlans(
    versions: [v1],
    practicesByVersion: {
      'v1': [brush],
    },
  );
  final today = DateTime.utc(2026, 11, 28);

  EntryDetail detailOf(EntryRecord record, {PropertyPlans? using}) =>
      entryDetail(
        record,
        plans: using ?? plans,
        today: today,
        currentUserId: me,
        localTime: asLocal,
      );

  group('S02-14 AC1: the Entry screen texts', () {
    test('S02-14 AC1: a planned entry shows its date, practice, activity, '
        'every field, its version and who logged it when', () {
      final detail = detailOf(
        record(
          hours: 3.5,
          costCents: 125000,
          performedBy: 'Jane Doe',
          notes: 'North pasture',
        ),
      );
      expect(detail.dateText, 'Mar 14, 2026');
      expect(detail.title, 'Brush management');
      expect(detail.activity, Activity.habitatControl);
      expect(detail.amountText, '12.5 acres');
      expect(detail.hoursText, '3.5 hours');
      expect(detail.costText, r'$1,250.00');
      expect(detail.performedBy, 'Jane Doe');
      expect(detail.notes, 'North pasture');
      expect(detail.versionText, 'Version 1');
      expect(detail.loggedText, 'Logged by You on Mar 14, 2026 at 3:42 PM');
      expect(detail.changedText, isNull);
      expect(detail.isUnplanned, isFalse);
      expect(detail.isOutsidePlanYears, isFalse);
      expect(detail.isLate, isFalse);
    });

    test('S02-14 AC1: empty optional fields are left out, and an entry with '
        'no version in effect shows "None"', () {
      final detail = detailOf(
        record(amount: null, performedBy: '  ', notes: '', planVersionId: null),
      );
      expect(detail.amountText, isNull);
      expect(detail.hoursText, isNull);
      expect(detail.costText, isNull);
      expect(detail.performedBy, isNull);
      expect(detail.notes, isNull);
      expect(detail.versionText, 'None');
    });

    test('S02-14 AC1: unplanned work shows "What was done", a date range, and '
        'the "Unplanned" and "Late" chips', () {
      final detail = detailOf(
        record(
          practiceKey: null,
          activity: Activity.census,
          description: 'Counted turkeys',
          start: DateTime.utc(2025, 12, 1),
          end: DateTime.utc(2025, 12, 3),
          amount: 4,
          unit: PracticeUnit.each,
          createdAt: DateTime.utc(2026, 1, 15, 12),
          costCents: 0,
        ),
      );
      expect(detail.title, 'Counted turkeys');
      expect(detail.dateText, 'Dec 1, 2025 – Dec 3, 2025');
      expect(detail.activity, Activity.census);
      // S08-9 (2026-12-21, Q283): unplanned work counted `each` has no word.
      expect(detail.amountText, '4 done');
      expect(detail.costText, r'$0.00');
      expect(detail.isUnplanned, isTrue);
      expect(detail.isLate, isTrue);
    });

    test('S02-14 AC1: a practice of the plan dated in a year the plan '
        "doesn't include it is \"Outside plan years\"", () {
      final limited = PropertyPlans(
        versions: [v1],
        practicesByVersion: {
          'v1': [
            practice('brush', 'Brush management', years: [2027]),
          ],
        },
      );
      final detail = detailOf(record(), using: limited);
      expect(detail.title, 'Brush management');
      expect(detail.isOutsidePlanYears, isTrue);
      expect(detail.isUnplanned, isFalse);
    });

    test(
      'S02-14 AC1: the version shown is the entry\'s own, by its number',
      () {
        final v2 = version('v2', 2, DateTime.utc(2026, 7));
        final both = PropertyPlans(
          versions: [
            version('v1', 1, DateTime.utc(2026), to: DateTime.utc(2026, 6, 30)),
            v2,
          ],
          practicesByVersion: {
            'v1': [brush],
            'v2': [brush],
          },
        );
        expect(detailOf(record(), using: both).versionText, 'Version 1');
        expect(
          detailOf(
            record(start: DateTime.utc(2026, 7, 15), planVersionId: 'v2'),
            using: both,
          ).versionText,
          'Version 2',
        );
      },
    );
  });

  group('S02-14 AC2: who changed the entry, and when', () {
    test('S02-14 AC2: an entry whose updatedAt differs from its createdAt '
        'shows "Last changed by You on …"', () {
      final detail = detailOf(
        record(updatedAt: DateTime.utc(2026, 3, 15, 9, 5)),
      );
      expect(detail.loggedText, 'Logged by You on Mar 14, 2026 at 3:42 PM');
      expect(
        detail.changedText,
        'Last changed by You on Mar 15, 2026 at 9:05 AM',
      );
    });

    test('S02-14 AC2: another user\'s id reads "Another user"', () {
      final detail = detailOf(
        record(
          createdBy: other,
          updatedBy: me,
          updatedAt: DateTime.utc(2026, 3, 15, 9, 5),
        ),
      );
      expect(
        detail.loggedText,
        'Logged by Another user on Mar 14, 2026 at 3:42 PM',
      );
      expect(
        detail.changedText,
        'Last changed by You on Mar 15, 2026 at 9:05 AM',
      );
      expect(
        detailOf(record(updatedBy: other, updatedAt: DateTime.utc(2026, 4, 1)))
            .changedText,
        'Last changed by Another user on Apr 1, 2026 at 12:00 AM',
      );
    });

    test('S02-14 AC2: an entry moved to a new plan version (not stamped, '
        'S02-12 AC8) shows no "Last changed" line', () {
      // reassignEntryVersions changes only plan_version_id: updatedAt stays
      // equal to createdAt.
      final detail = detailOf(record(planVersionId: 'v2'));
      expect(detail.changedText, isNull);
    });

    test('S02-14 AC2: the times are shown in the local time given', () {
      // A UTC instant seen in Central time (UTC-6 in March before DST).
      final detail = entryDetail(
        record(
          createdAt: DateTime.utc(2026, 3, 1, 3, 30),
          updatedAt: DateTime.utc(2026, 3, 1, 18),
        ),
        plans: plans,
        today: today,
        currentUserId: me,
        localTime: (utc) => asLocal(utc.subtract(const Duration(hours: 6))),
      );
      expect(detail.loggedText, 'Logged by You on Feb 28, 2026 at 9:30 PM');
      expect(
        detail.changedText,
        'Last changed by You on Mar 1, 2026 at 12:00 PM',
      );
    });

    test('S02-14 AC2: userLabel and formatDateTime', () {
      expect(userLabel(me, me), 'You');
      expect(userLabel(other, me), 'Another user');
      expect(
        formatDateTime(DateTime(2026, 3, 14, 15, 42)),
        'Mar 14, 2026 at 3:42 PM',
      );
      expect(
        formatDateTime(DateTime(2026, 12, 31, 0, 5)),
        'Dec 31, 2026 at 12:05 AM',
      );
      expect(
        formatDateTime(DateTime(2026, 7, 4, 12)),
        'Jul 4, 2026 at 12:00 PM',
      );
    });

    test('S02-14 AC1 AC3: costs, cents for editing, and hours', () {
      expect(formatCost(125000), r'$1,250.00');
      expect(formatCost(5), r'$0.05');
      expect(formatCost(1000000000), r'$10,000,000.00');
      expect(formatCents(125050), '1,250.50');
      expect(formatCents(0), '0.00');
      expect(formatCents(99), '0.99');
      expect(formatHours(3.5), '3.5 hours');
      expect(formatHours(1), '1 hour');
      expect(formatHours(0.25), '0.25 hours');
      expect(formatHours(10000), '10,000 hours');
    });
  });

  group('S02-14 AC7: the version in effect on an edited start date', () {
    // v1 to 2026-06-30 with brush and a census limited to 2026; v2 from
    // 2026-07-01 drops brush.
    final census = practice(
      'census',
      'Spotlight counts',
      activity: Activity.census,
      years: [2026],
    );
    final twoVersions = PropertyPlans(
      versions: [
        version(
          'v1',
          1,
          DateTime.utc(2025),
          to: DateTime.utc(2026, 6, 30),
          startYear: 2025,
        ),
        version('v2', 2, DateTime.utc(2026, 7), startYear: 2025),
      ],
      practicesByVersion: {
        'v1': [brush, census],
        'v2': [census],
      },
    );

    Advice? adviceFor(
      String key,
      String description, {
      required DateTime saved,
      required DateTime start,
      PropertyPlans? using,
      DateTime? on,
    }) => editedEntryPlanYearAdvice(
      plans: using ?? twoVersions,
      practiceKey: key,
      description: description,
      savedStartDate: saved,
      startDate: start,
      today: on ?? today,
    );

    test('S02-14 AC7: startDateChanged compares calendar days', () {
      expect(
        startDateChanged(DateTime.utc(2026, 6, 15), DateTime.utc(2026, 6, 15)),
        isFalse,
      );
      expect(
        startDateChanged(DateTime.utc(2026, 6, 15), DateTime(2026, 6, 15, 23)),
        isFalse,
      );
      expect(
        startDateChanged(DateTime.utc(2026, 6, 15), DateTime.utc(2026, 6, 16)),
        isTrue,
      );
    });

    // S02-23 AC8 changes this case: brush, dropped by v2 from Jul 1, is
    // retired in 2026, so the advice names "Retired", not S02-19 AC17's
    // "Outside plan years".
    test('S02-14 AC7, S02-23 AC8: a start date moved to a version without '
        'the practice, which is retired in that year, gives AC7\'s caution '
        'Recommendation with the day it was dropped', () {
      final advice = adviceFor(
        'brush',
        'Brush management',
        saved: DateTime.utc(2026, 6, 15),
        start: DateTime.utc(2026, 7, 15),
      );
      expect(advice, isNotNull);
      expect(advice!.kind, AdviceKind.recommendation);
      expect(advice.level, AdviceLevel.caution);
      expect(advice.referenceId, ReferenceIds.comptroller96354);
      expect(
        advice.text,
        'Brush management was dropped from your plan on Jul 1, 2026, so this '
        "entry won't count toward 2026's targets or 3-of-7. It's kept with "
        'the practice and marked "Retired". If the work is part of your '
        'plan, update the plan.',
      );
    });

    test('S02-23 AC8: before the version that drops it takes effect, brush '
        'isn\'t retired yet, so the advice is S02-19 AC17\'s', () {
      // Today Jun 20: v2 (from Jul 1) isn't in effect, so nothing is
      // retired in 2026 yet.
      expect(
        adviceFor(
          'brush',
          'Brush management',
          saved: DateTime.utc(2026, 6, 15),
          start: DateTime.utc(2026, 7, 15),
          on: DateTime.utc(2026, 6, 20),
        )?.text,
        "Brush management isn't in your plan for 2026, so this entry won't "
        "count toward 2026's progress or 3-of-7. It's kept with the practice "
        'and marked "Outside plan years". If the work is part of your plan, '
        'update the plan.',
      );
    });

    test('S02-23 AC8: v2 from 2027-01-01 dropping brush retires nothing, so '
        'an entry moved from 2026-12-15 to 2027-01-15 gets S02-19 AC17\'s '
        'advice', () {
      final yearBoundary = PropertyPlans(
        versions: [
          version('v1', 1, DateTime.utc(2026), to: DateTime.utc(2026, 12, 31)),
          version('v2', 2, DateTime.utc(2027)),
        ],
        practicesByVersion: {
          'v1': [brush],
          'v2': [practice('census', 'Spotlight counts')],
        },
      );
      final advice = adviceFor(
        'brush',
        'Brush management',
        saved: DateTime.utc(2026, 12, 15),
        start: DateTime.utc(2027, 1, 15),
        using: yearBoundary,
        on: DateTime.utc(2027, 2, 1),
      );
      expect(advice?.kind, AdviceKind.recommendation);
      expect(advice?.level, AdviceLevel.caution);
      expect(advice?.referenceId, ReferenceIds.comptroller96354);
      expect(
        advice?.text,
        "Brush management isn't in your plan for 2027, so this entry won't "
        "count toward 2027's progress or 3-of-7. It's kept with the practice "
        'and marked "Outside plan years". If the work is part of your plan, '
        'update the plan.',
      );
      // With the date unchanged, still nothing.
      expect(
        adviceFor(
          'brush',
          'Brush management',
          saved: DateTime.utc(2027, 1, 15),
          start: DateTime.utc(2027, 1, 15),
          using: yearBoundary,
          on: DateTime.utc(2027, 2, 1),
        ),
        isNull,
      );
    });

    test('S02-23 AC8: retiredEntryAdvice gives the date in the shared '
        'format', () {
      expect(
        retiredEntryAdvice(
          description: 'Prescribed burning',
          year: 2027,
          droppedOn: DateTime.utc(2027, 10, 5),
        ).text,
        startsWith(
          'Prescribed burning was dropped from your plan on Oct 5, 2027, so '
          "this entry won't count toward 2027's targets",
        ),
      );
    });

    test('S02-14 AC7: the version in effect on the new date decides, not the '
        "version that sets the year's targets", () {
      // v2 sets 2026's targets (today is after Jul 1), but v1 is in effect
      // on Mar 1, and v1 has brush.
      expect(
        adviceFor(
          'brush',
          'Brush management',
          saved: DateTime.utc(2026, 6, 15),
          start: DateTime.utc(2026, 3, 1),
        ),
        isNull,
      );
      expect(
        practiceInEffectOn(
          twoVersions,
          'brush',
          DateTime.utc(2026, 3, 1),
        )?.description,
        'Brush management',
      );
      expect(
        practiceInEffectOn(twoVersions, 'brush', DateTime.utc(2026, 7, 1)),
        isNull,
      );
    });

    test("S02-14 AC7: a practice that doesn't apply in the new year gives "
        'the advice', () {
      // The census is limited to 2026; moving to 2025 leaves it out.
      final advice = adviceFor(
        'census',
        'Spotlight counts',
        saved: DateTime.utc(2026, 6, 15),
        start: DateTime.utc(2025, 12, 30),
      );
      expect(
        advice?.text,
        startsWith("Spotlight counts isn't in your plan for 2025"),
      );
      expect(
        adviceFor(
          'census',
          'Spotlight counts',
          saved: DateTime.utc(2026, 6, 15),
          start: DateTime.utc(2026, 8, 1),
        ),
        isNull,
      );
    });

    test('S02-14 AC7: a date with no version in effect gives the advice', () {
      final advice = adviceFor(
        'brush',
        'Brush management',
        saved: DateTime.utc(2026, 6, 15),
        start: DateTime.utc(2024, 5, 1),
      );
      expect(
        advice?.text,
        startsWith("Brush management isn't in your plan for 2024"),
      );
    });

    test('S02-14 AC7: with the start date unchanged there is no advice, even '
        'for a practice no version has any more', () {
      // An old entry for a dropped practice: its notes can be fixed.
      expect(
        adviceFor(
          'brush',
          'Brush management',
          saved: DateTime.utc(2026, 8, 15),
          start: DateTime.utc(2026, 8, 15),
        ),
        isNull,
      );
      expect(
        adviceFor(
          'gone',
          'Old practice',
          saved: DateTime.utc(2026, 8, 15),
          start: DateTime.utc(2026, 8, 15),
        ),
        isNull,
      );
    });

    test('S02-14 AC7: the advice never makes the entry invalid', () {
      final validation = validateEntry(
        EntryInput(
          startDate: DateTime.utc(2026, 7, 15),
          unit: PracticeUnit.acres,
          amount: '15',
        ),
        today: today,
      );
      expect(validation.isValid, isTrue);
      expect(validation.values?.amount, 15);
    });
  });
}
