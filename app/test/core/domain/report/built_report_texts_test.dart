// S06-13 AC4, AC6, AC10: the texts of the list of built reports, "Delete
// this PDF?" and a finished build (core/domain/report/built_report_texts
// .dart; "Texts and labels" in docs/backlog/sprint-06.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/built_report_texts.dart';

void main() {
  group('S06-13 AC4: a built report\'s row', () {
    test('S06-13 AC4: "Built Dec 8, 2026", then "Plan version 2 · App 0.6.0 '
        '· 38 pages · 4.2 MB": the app\'s version without its build '
        'number, the size in megabytes with one decimal', () {
      expect(builtOnText(DateTime(2026, 12, 8)), 'Built Dec 8, 2026');
      expect(
        builtReportDetails(
          planVersion: 2,
          appVersion: '0.6.0+7',
          pages: 38,
          bytes: 4200000,
        ),
        'Plan version 2 · App 0.6.0 · 38 pages · 4.2 MB',
      );
    });

    test('S06-13 AC4: with no plan, "No plan in effect · …"', () {
      expect(
        builtReportDetails(
          planVersion: null,
          appVersion: '0.6.0',
          pages: 9,
          bytes: 1240000,
        ),
        'No plan in effect · App 0.6.0 · 9 pages · 1.2 MB',
      );
    });

    test('S06-13 AC4: "No PDF built for 2026 yet."', () {
      expect(noPdfBuiltText(2026), 'No PDF built for 2026 yet.');
    });
  });

  test('S06-13 AC6: "Delete this PDF?" names the date built', () {
    expect(DeletePdfTexts.title, 'Delete this PDF?');
    expect(
      DeletePdfTexts.text(DateTime(2026, 12, 8)),
      'The PDF built on Dec 8, 2026 will be removed from this phone.',
    );
  });

  test('S06-13 AC10: "PDF built: 38 pages, 4.2 MB."', () {
    expect(
      pdfBuiltMessage(pages: 38, bytes: 4200000),
      'PDF built: 38 pages, 4.2 MB.',
    );
  });

  test('S06-14 AC1: "Mark as filed", "Filed on", "Filed Jan 15, 2027" for '
      'the work date, and "Not filed"', () {
    expect(markAsFiledLabel, 'Mark as filed');
    expect(filedOnTitle, 'Filed on');
    expect(filedOnText(DateTime.utc(2027, 1, 15)), 'Filed Jan 15, 2027');
    expect(notFiledLabel, 'Not filed');
  });

  // QA Sprint 6 round 7 (2026-12-11): S06-14 AC1 as reworded on
  // 2026-12-11.
  group('QA S06-14 AC1 (round 7)', () {
    test('QA S06-14 AC1 (round 7): the failed write\'s message, and '
        '"Filed …" for a one-digit day and for the year\'s last day', () {
      expect(filedOnFailedMessage, "The filing date couldn't be saved.");
      expect(filedOnText(DateTime.utc(2027, 1, 5)), 'Filed Jan 5, 2027');
      expect(filedOnText(DateTime.utc(2026, 12, 31)), 'Filed Dec 31, 2026');
    });
  });
}
