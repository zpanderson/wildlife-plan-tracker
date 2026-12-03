// QA round 14a: S03-32 AC1, day by day. Over three versions with mid-year
// changes, practices limited to some years and plan years that end, a chore
// for a year-round practice is flagged "Not in the current plan" on exactly
// the days S03-3 AC4 gives it no reminder, across every year end.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';

import 'chore_followups_test.dart' show flagged, remindedOn;
import 'reminder_fixtures.dart';

PlannedPracticeInfo yearRound(String key, {List<int> years = const []}) =>
    practice(key, Activity.habitatControl, 1, 12, key: key, years: years);

/// v1 from 2026-01-01 to 2027-05-31; v2 from 2027-06-01 to 2028-02-14;
/// v3 from 2028-02-15, whose plan years end in 2028.
final plans = PropertyPlans(
  versions: [
    version(
      status: PlanVersionStatus.superseded,
      from: at(2026, 1, 1),
      to: at(2027, 5, 31),
    ),
    version(
      id: 'v2',
      number: 2,
      status: PlanVersionStatus.superseded,
      startYear: 2027,
      from: at(2027, 6, 1),
      to: at(2028, 2, 14),
    ),
    version(
      id: 'v3',
      number: 3,
      startYear: 2028,
      endYear: 2028,
      from: at(2028, 2, 15),
    ),
  ],
  practicesByVersion: {
    'v1': [
      yearRound('brush'),
      yearRound('feeders', years: const [2026]),
    ],
    'v2': [
      yearRound('water'),
      yearRound('feeders', years: const [2028]),
    ],
    'v3': [yearRound('brush'), yearRound('feeders')],
  },
);

void main() {
  test('QA S03-32 AC1: every day from 2025-12-25 to 2029-01-10, each '
      "chore's flag is exactly S03-3 AC4's 'no reminder on today'", () {
    var day = at(2025, 12, 25);
    final end = at(2029, 1, 10);
    var checked = 0;
    final flaggedDays = <String, int>{};
    while (!day.isAfter(end)) {
      for (final key in ['brush', 'water', 'feeders', 'gone']) {
        final isFlagged = flagged(key, day, on: plans);
        expect(
          isFlagged,
          !remindedOn(key, day, on: plans),
          reason: '$key on $day',
        );
        if (isFlagged) flaggedDays[key] = (flaggedDays[key] ?? 0) + 1;
        checked++;
      }
      day = DateTime.utc(day.year, day.month, day.day + 1);
    }
    expect(checked, greaterThan(4000));
    // A practice no version has is flagged every day.
    expect(flaggedDays['gone'], checked ~/ 4);
    // The custom chore is never flagged.
    expect(flagged(null, at(2027, 6, 1), on: plans), isFalse);
  });

  test('QA S03-32 AC1: the edges of each version and year', () {
    // v1 ends on 2027-05-31; v2 starts 2027-06-01.
    expect(flagged('brush', at(2027, 5, 31), on: plans), isFalse);
    expect(flagged('brush', at(2027, 6, 1), on: plans), isTrue);
    expect(flagged('water', at(2027, 5, 31), on: plans), isTrue);
    expect(flagged('water', at(2027, 6, 1), on: plans), isFalse);
    // Feeders: in v1 for 2026 only, in v2 for 2028 only.
    expect(flagged('feeders', at(2026, 12, 31), on: plans), isFalse);
    expect(flagged('feeders', at(2027, 1, 1), on: plans), isTrue);
    expect(flagged('feeders', at(2027, 12, 31), on: plans), isTrue);
    expect(flagged('feeders', at(2028, 1, 1), on: plans), isFalse);
    // v3 from 2028-02-15.
    expect(flagged('water', at(2028, 2, 14), on: plans), isFalse);
    expect(flagged('water', at(2028, 2, 15), on: plans), isTrue);
    expect(flagged('brush', at(2028, 2, 15), on: plans), isFalse);
  });
}
