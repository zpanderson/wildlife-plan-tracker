// Writes the app's PDF of the PWD-888, blank and filled, for QA's read-back
// and overlay checks (S06-11 AC7, AC8; design 6.7, "how a test proves
// it"). Run it from app/, with a new, empty folder outside the repository:
//
//   dart run tool/write_form_pdf.dart /tmp/pwd888-pdf
//
// It writes, in that folder:
//
// - `pwd888-blank.pdf`: the form with no answers, by the app's renderer;
// - `pwd888-filled.pdf`: the form with an owner's name with a curly
//   apostrophe, checked boxes and a three-line answer;
// - `pwd888-filled.expected.json`: each answer line and X of the filled
//   form, where the layout placed it (page, text, x, baseline, type), for
//   `tool/forms/read_back.py --filled`.
//
// Then, from the repository root (tool/forms/README.md):
//
//   python3 -I tool/forms/read_back.py /tmp/pwd888-pdf/pwd888-blank.pdf
//   python3 -I tool/forms/overlay.py /tmp/pwd888-pdf/pwd888-blank.pdf \
//       /tmp/pwd888-overlay
import 'dart:convert';
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_properties.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

/// The filled form's answers: an owner's name with a curly apostrophe, two
/// checked boxes and a "yes" choice, and a three-line answer.
const filledValues = {
  'pwd888.part1.year': '2026',
  'pwd888.part1.owner_name': 'Mary O’Brien',
  'pwd888.part1.mailing_address': '1407 County Road 312',
  'pwd888.part1.city_state_zip': 'Lampasas, TX 76550',
  'pwd888.part1.tract_name': 'Home Ranch',
  'pwd888.part2.habitat_control': 'yes',
  'pwd888.part2.census': 'yes',
  'pwd888.part3.member': 'yes',
  'pwd888.part5.attachments':
      'Photos of the brush piles, March 2026\n'
      'Receipts for the feeder and the minerals\n'
      'Spotlight census sheets, three nights in September',
};

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/write_form_pdf.dart <empty folder>');
    exit(64);
  }
  final out = Directory(args.single);
  if (out.existsSync() && out.listSync().isNotEmpty) {
    stderr.writeln('${out.path} is not empty');
    exit(64);
  }
  out.createSync(recursive: true);
  File app(String path) => File.fromUri(Platform.script.resolve('../$path'));
  final form = parseFormDefinition(
    app('assets/forms/pwd_888.json').readAsStringSync(),
  );
  final bytes = {
    for (final file in FormFontFile.values)
      file: app(file.asset).readAsBytesSync(),
  };
  final fonts = FormFonts({
    for (final MapEntry(:key, :value) in bytes.entries)
      key: FontMetrics.parse(value),
  });
  final properties = reportProperties(
    year: 2026,
    propertyName: 'Home Ranch',
    form: form,
    appVersion: '0.6.0',
  );
  final logo = app(form.logo!.asset).readAsBytesSync();
  for (final (name, values) in [
    ('blank', const <String, String>{}),
    ('filled', filledValues),
  ]) {
    final pages = layoutForm(form, values, fonts);
    final path = '${out.path}/pwd888-$name.pdf';
    final clock = Stopwatch()..start();
    final report = await const PdfReportRenderer().render(
      RenderJob(form: pages, fonts: bytes, logo: logo, properties: properties),
      path,
    );
    stdout.writeln(
      '$path: ${report.pageCount} pages, ${report.bytes} bytes, '
      '${clock.elapsedMilliseconds} ms',
    );
    if (name == 'filled') {
      final expected = [
        for (final page in pages.pages)
          for (final item in page.items)
            if (item case PlacedText(
              role: PlacedTextRole.answer || PlacedTextRole.check,
            ))
              {
                'page': page.number,
                'field': item.field,
                'role': item.role.name,
                'text': item.text,
                'x': item.x,
                'y': item.y,
                'font': item.type.family.wordName,
                'face': item.type.face.name,
                'size': item.type.size,
                'file': item.file.fileName,
              },
      ];
      final json = '${out.path}/pwd888-filled.expected.json';
      File(json).writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert({'lines': expected}),
      );
      stdout.writeln('$json: ${expected.length} answer lines and marks');
    }
  }
}
