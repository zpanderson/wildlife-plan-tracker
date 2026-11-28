import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';

/// Encodes [frequency] to a JSON string and decodes it again.
Frequency roundTrip(Frequency frequency) => Frequency.fromJson(
  jsonDecode(jsonEncode(frequency.toJson())) as Map<String, Object?>,
);

void main() {
  test('S01-2 AC11: frequency labels', () {
    expect(Frequency.once.label, 'Once');
    expect(Frequency.times(3).label, '3 times a year');
    expect(Frequency.weekly.label, 'Weekly');
    expect(Frequency.monthly.label, 'Monthly');
    expect(Frequency.ongoing.label, 'Ongoing');
  });

  test('S01-2 AC11: times(1) and times(100) throw ArgumentError', () {
    expect(() => Frequency.times(1), throwsArgumentError);
    expect(() => Frequency.times(100), throwsArgumentError);
    expect(() => Frequency.times(0), throwsArgumentError);
    expect(() => Frequency.times(-3), throwsArgumentError);
  });

  test('S01-2 AC11: times accepts counts 2 to 99', () {
    expect(Frequency.times(2).count, 2);
    expect(Frequency.times(99).count, 99);
    expect(Frequency.times(2).label, '2 times a year');
    expect(Frequency.times(99).label, '99 times a year');
  });

  test('S01-2 AC12: each frequency converts to the JSON shape and back', () {
    final cases = <Frequency, Map<String, Object?>>{
      Frequency.once: {'kind': 'once'},
      Frequency.times(3): {'kind': 'times', 'count': 3},
      Frequency.weekly: {'kind': 'weekly'},
      Frequency.monthly: {'kind': 'monthly'},
      Frequency.ongoing: {'kind': 'ongoing'},
    };
    cases.forEach((frequency, json) {
      expect(frequency.toJson(), json, reason: '$frequency');
      expect(Frequency.fromJson(json), frequency, reason: '$json');
      expect(roundTrip(frequency), frequency, reason: '$frequency');
    });
  });

  test('S01-2 AC12: an unknown kind throws a FormatException', () {
    expect(() => Frequency.fromJson({'kind': 'daily'}), throwsFormatException);
    expect(() => Frequency.fromJson({}), throwsFormatException);
    expect(() => Frequency.fromJson({'kind': 3}), throwsFormatException);
  });

  test('S01-2 AC12: a bad or missing count throws a FormatException', () {
    expect(() => Frequency.fromJson({'kind': 'times'}), throwsFormatException);
    expect(
      () => Frequency.fromJson({'kind': 'times', 'count': 1}),
      throwsFormatException,
    );
    expect(
      () => Frequency.fromJson({'kind': 'times', 'count': 100}),
      throwsFormatException,
    );
    expect(
      () => Frequency.fromJson({'kind': 'times', 'count': '3'}),
      throwsFormatException,
    );
    expect(
      () => Frequency.fromJson({'kind': 'once', 'count': 3}),
      throwsFormatException,
    );
  });

  test('Frequency has value equality', () {
    expect(Frequency.times(3), Frequency.times(3));
    expect(Frequency.times(3).hashCode, Frequency.times(3).hashCode);
    expect(Frequency.times(3), isNot(Frequency.times(4)));
    expect(Frequency.once, isNot(Frequency.ongoing));
    expect(Frequency.of(FrequencyKind.weekly), Frequency.weekly);
    expect(Frequency.of(FrequencyKind.times, 5), Frequency.times(5));
  });

  test('Frequency.of rejects a missing or unexpected count', () {
    expect(() => Frequency.of(FrequencyKind.times), throwsArgumentError);
    expect(() => Frequency.of(FrequencyKind.once, 2), throwsArgumentError);
  });
}
