// D07-7: a failed PDF build's details (core/domain/report/
// build_failure_details.dart), which the owner can copy and send: every
// file path cut to the app's own folder or `<path>`, code addresses kept,
// the error and the stack trace cut to their limits.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/build_failure_details.dart';

void main() {
  group('D07-7: withSafePaths', () {
    test('D07-7: a path in the app\'s own folder keeps only its part from '
        'that folder on, for the release and the debug build, in the cache '
        'and the files folder', () {
      expect(
        withSafePaths(
          "FileSystemException: Cannot open file, path = '/data/user/0/"
          "com.wildlifeplantracker.app/cache/report-builds/1a2b.pdf' (OS "
          'Error: No space left on device, errno = 28)',
        ),
        "FileSystemException: Cannot open file, path = '<app>/cache/"
        "report-builds/1a2b.pdf' (OS Error: No space left on device, "
        'errno = 28)',
      );
      expect(
        withSafePaths(
          'at /data/data/com.wildlifeplantracker.app.debug/app_flutter/'
          'reports/p/r.pdf now',
        ),
        'at <app>/app_flutter/reports/p/r.pdf now',
      );
    });

    test('D07-7: any other path is <path>, a quoted one with its spaces, '
        'and a file:// address too', () {
      expect(
        withSafePaths(
          "Cannot open '/storage/emulated/0/Download/Pat Smith plan.pdf' or "
          '/sdcard/DCIM/IMG_1.jpg, file:///home/pat/notes.txt',
        ),
        "Cannot open '<path>' or <path>, <path>",
      );
    });

    test('D07-7: package: and dart: addresses, fractions and plain text '
        'stay as they are', () {
      const frame =
          '#3      PdfReportSections._generate (package:wildlife_plan_tracker/'
          'core/report/pdf/pdf_report_sections.dart:150:7)';
      expect(withSafePaths(frame), frame);
      const io = '#0      _File.open (dart:io/file_impl.dart:381:9)';
      expect(withSafePaths(io), io);
      const text = 'RangeError (index): Invalid value: 3/4 is not 1/2';
      expect(withSafePaths(text), text);
    });
  });

  group('D07-7: buildFailureDetails', () {
    test('D07-7: the version, the step, the error and the stack trace, '
        'one per line, paths cut', () {
      final details = buildFailureDetails(
        appVersion: '0.7.1+9',
        step: 'render',
        error:
            "StateError: Bad state: No bytes for '/data/user/0/"
            "com.wildlifeplantracker.app/cache/x.ttf'",
        stackTrace:
            '#0      PdfFormPages.font (package:wildlife_plan_tracker/core/'
            'report/pdf/pdf_form_pages.dart:40:7)\n'
            '#1      main (file:///home/runner/work/app/main.dart:5:3)\n\n',
      );
      expect(details.split('\n'), [
        'Wildlife Plan Tracker 0.7.1+9',
        'Step: render',
        "Error: StateError: Bad state: No bytes for '<app>/cache/x.ttf'",
        'Stack:',
        '#0      PdfFormPages.font (package:wildlife_plan_tracker/core/'
            'report/pdf/pdf_form_pages.dart:40:7)',
        '#1      main (<path>)',
      ]);
    });

    test('D07-7: with nothing known: "unknown" step, "none given", no '
        'stack; a timed-out build says so', () {
      expect(
        buildFailureDetails(appVersion: '0.7.1+9', timedOut: true),
        'Wildlife Plan Tracker 0.7.1+9\n'
        'Step: unknown\n'
        'Ended by the time limit\n'
        'Error: none given',
      );
    });

    test('D07-7: the error is cut to 1,000 characters and the stack trace '
        'to 40 lines, saying how many more there were', () {
      final details = buildFailureDetails(
        appVersion: '0.7.1+9',
        error: 'x' * 1500,
        stackTrace: [for (var i = 0; i < 45; i++) '#$i frame'].join('\n'),
      );
      final lines = details.split('\n');
      expect(lines[2], 'Error: ${'x' * failureErrorMaxLength}…');
      expect(lines.where((l) => l.startsWith('#')), hasLength(40));
      expect(lines.last, '(5 more lines)');
    });
  });
}
