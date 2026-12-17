// QA for the report's advice in "Before you build"
// (core/domain/report/report_advice.dart), filed by unit (T1); helpers
// only from test/support/ (T2).
//
// QA Sprint 7 round 7 (2026-12-17), S07-13 AC9 (analyst, 2026-12-16,
// reading 7): the census advice comes after the items before it (a past
// year's note stands for them here) and before the photos' and the
// documents' advice, and none of it is an error (D55).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';

import '../../../support/census_report_fixtures.dart';

void main() {
  group('QA S07-13 AC9 (round 7): the census advice\'s place in "Before you '
      'build"', () {
    test('QA S07-13 AC9 (round 7): a 2026 report reviewed in 2027 with a '
        "photo that isn't on this phone: the past year's note, then the "
        "census advice in the section's order with their sources, then the "
        "photo's note; no advice is an error", () {
      final report = censusReportOf(
        entries: [
          censusEntry('e1', DateTime.utc(2026, 8, 12)),
          censusEntry('h1', DateTime.utc(2026, 1, 10)),
        ],
        surveys: [
          surveyOf('e1', DateTime.utc(2026, 8, 12), counts: deer(4, 10, 6)),
        ],
        harvests: [
          harvestOf('h1', DateTime.utc(2026, 1, 10), sex: HarvestSexes.female),
        ],
        photos: [
          ReportPhoto(
            id: 'p1',
            entryId: 'e1',
            position: 1,
            origin: PhotoOrigin.camera,
            includeInReport: true,
            addedOn: DateTime.utc(2026, 8, 12),
            isOnPhone: false,
          ),
        ],
        today: DateTime.utc(2027, 1, 5),
      );
      final census = report.census!.advice;
      expect(census, hasLength(4));
      final advice = reportAdvice(report, today: DateTime.utc(2027, 1, 5));
      final texts = [for (final a in advice) a.text];
      final pastYear = texts.indexWhere(
        (t) => t.startsWith("Owner and property details are today's."),
      );
      final photo = texts.indexWhere(
        (t) => t.startsWith("1 photo isn't on this phone."),
      );
      final first = advice.indexOf(census.first);
      expect(pastYear, greaterThanOrEqualTo(0));
      expect(photo, greaterThanOrEqualTo(0));
      expect(first, greaterThan(pastYear));
      expect(advice.sublist(first, first + census.length), census);
      expect(photo, first + census.length);
      // Each census piece keeps its source (the screen's AdviceView shows
      // it); none is an error (D55).
      for (final a in census) {
        expect(a.kind, AdviceKind.sourced, reason: a.text);
        expect(a.referenceId, isNotNull, reason: a.text);
      }
      expect(advice.where((a) => a.level == AdviceLevel.error), isEmpty);
    });
  });
}
