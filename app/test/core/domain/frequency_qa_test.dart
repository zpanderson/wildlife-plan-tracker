// QA probes for S01-2: frequency counts and JSON, and the enum name lookups.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

void main() {
  test('QA S01-2 AC11 AC12: every count from 2 to 99 has its label and round-trips', () {
    for (var n = 2; n <= 99; n++) {
      final f = Frequency.times(n);
      expect(f.label, '$n times a year');
      expect(f.toJson(), {'kind': 'times', 'count': n});
      final decoded =
          jsonDecode(jsonEncode(f.toJson())) as Map<String, Object?>;
      expect(Frequency.fromJson(decoded), f);
      expect(Frequency.of(FrequencyKind.times, n), f);
    }
  });

  test('QA S01-2 AC11: zero and negative counts are rejected everywhere', () {
    for (final bad in [-1, 0, 1, 100]) {
      expect(() => Frequency.times(bad), throwsArgumentError, reason: '$bad');
      expect(
        () => Frequency.of(FrequencyKind.times, bad),
        throwsArgumentError,
        reason: '$bad',
      );
      expect(
        () => Frequency.fromJson({'kind': 'times', 'count': bad}),
        throwsFormatException,
        reason: '$bad',
      );
    }
  });

  test('QA S01-2 AC12: fromJson rejects a double, null or string count and a wrong-case kind', () {
    final bad = <Map<String, Object?>>[
      // jsonDecode('3.0') gives a double, which is not a whole count.
      jsonDecode('{"kind": "times", "count": 3.0}') as Map<String, Object?>,
      {'kind': 'times', 'count': 3.5},
      {'kind': 'times', 'count': null},
      {'kind': 'times', 'count': '3'},
      {'kind': 'weekly', 'count': 0},
      {'kind': 'Once'},
      {'kind': 'ONGOING'},
      {'kind': ''},
      {'kind': null},
    ];
    for (final json in bad) {
      expect(
        () => Frequency.fromJson(json),
        throwsFormatException,
        reason: '$json',
      );
    }
  });

  test('QA S01-2 AC12: toJson leaves count out of the non-times kinds', () {
    for (final f in [
      Frequency.once,
      Frequency.weekly,
      Frequency.monthly,
      Frequency.ongoing,
    ]) {
      expect(f.toJson().keys, ['kind'], reason: '$f');
      expect(f.count, isNull);
    }
  });

  test('QA S01-2 AC2 AC3: fromName is exact (no trimming, case or index)', () {
    for (final bad in [' census', 'census ', 'CENSUS', '6', 'Census counts']) {
      expect(() => Activity.fromName(bad), throwsFormatException, reason: bad);
    }
    for (final bad in ['Acres', 'acres ', '0', 'pound', 'gallon']) {
      expect(
        () => PracticeUnit.fromName(bad),
        throwsFormatException,
        reason: bad,
      );
    }
    for (final bad in ['Once', 'time', 'daily', '']) {
      expect(
        () => FrequencyKind.fromName(bad),
        throwsFormatException,
        reason: bad,
      );
    }
  });
}
