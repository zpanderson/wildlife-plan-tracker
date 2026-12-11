// S06-11 AC7's read-back as a test, now that PDFium loads under `flutter
// test` (S06-15 AC5): the built blank form's words, read with PDFium, are
// held to the reference table with design 6.7's tolerances, and a filled
// form's answers read back right. It is `tool/forms/read_back.py` (QA's
// script with `pdftotext -bbox`) in Dart: the same tolerances, the same
// matching, the same "nothing else". PDFium gives each word's start and
// baseline directly, where pdftotext gives a box.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_page_spec.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/forms/form_render_job.dart';
import '../../../support/pdfium_words.dart';

/// Design 6.7's tolerances, as `read_back.py` holds them: a label starts
/// within half a point across; a baseline within a quarter point; each
/// word within three quarters of a point.
const labelStart = 0.5;
const baselineLimit = 0.25;
const wordLimit = 0.75;

/// How far a word may be from where it is expected and still be taken as
/// that word (and then judged); further, it is missing.
const near = 6.0;

/// The filled form's answers: an owner's name with a curly apostrophe,
/// checked boxes and a three-line answer (as `tool/write_form_pdf.dart`).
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

/// A line of text expected on a page: where it starts ([x]), its baseline
/// ([y], from the top), its type, and TPWD's start of each word when the
/// table gives them.
final class ExpectedLine {
  ExpectedLine(this.text, this.x, this.y, this.type, this.where, this.starts);

  final String text;
  final double x;
  final double y;
  final FormType type;
  final String where;
  final List<double>? starts;

  /// Where the line's text ends, by its font's widths.
  double get end => x + width(text);

  double width(String part) =>
      bundledFormFonts().forType(type).width(part, type.size);
}

/// A word expected on a page: its text, where it starts, its line, and
/// whether it starts the line. A line running on into the next one with no
/// space between ("management" then ".") reads back as one word: such a
/// word carries the next line ([joined]) and how far into it that line
/// starts ([joinedAt]).
final class ExpectedWord {
  ExpectedWord(this.text, this.x, this.line, this.basis, {required this.first});

  String text;
  final double x;
  final ExpectedLine line;
  final String basis;
  final bool first;
  ExpectedLine? joined;
  double joinedAt = 0;
}

/// What was read back, and what failed.
final class ReadBack {
  final failures = <String>[];
  final worst = {'start': 0.0, 'baseline': 0.0, 'word': 0.0};
  var words = 0;
  var lines = 0;

  void note(String kind, double value) {
    if (value.abs() > worst[kind]!) worst[kind] = value.abs();
  }

  String get summary =>
      '$lines lines, $words words; worst label start '
      '${worst['start']!.toStringAsFixed(3)} pt, baseline '
      '${worst['baseline']!.toStringAsFixed(3)} pt, word '
      '${worst['word']!.toStringAsFixed(3)} pt';
}

/// The words of a line, each with where it should start: TPWD's, when the
/// table gives one for every word, else where the font's widths put it.
List<ExpectedWord> expectedWords(ExpectedLine line) {
  final words = [
    for (final m in RegExp(r'\S+').allMatches(line.text))
      (m[0]!, line.x + line.width(line.text.substring(0, m.start))),
  ];
  final starts = line.starts;
  final byTpwd = starts != null && starts.length == words.length;
  return [
    for (final (k, (text, x)) in words.indexed)
      ExpectedWord(
        text,
        byTpwd ? starts[k] : x,
        line,
        byTpwd ? 'TPWD' : 'widths',
        first: k == 0,
      ),
  ];
}

/// The words of a page's [lines] as they should read back, a line running
/// on into the next joined to it.
List<ExpectedWord> pageWords(List<ExpectedLine> lines) {
  final words = <ExpectedWord>[];
  for (final line in lines) {
    var ws = expectedWords(line);
    if (ws.isEmpty) continue;
    final prev = words.lastOrNull;
    if (prev != null &&
        prev.joined == null &&
        !prev.line.text.contains(RegExp(r'\s$')) &&
        !line.text.startsWith(RegExp(r'\s')) &&
        (prev.line.y - line.y).abs() < 0.01 &&
        (prev.line.end - line.x).abs() < 0.5) {
      prev
        ..joined = line
        ..joinedAt = prev.line.width(prev.text)
        ..text += ws.first.text;
      ws = ws.sublist(1);
    }
    words.addAll(ws);
  }
  return words;
}

/// Finds each of the [expected] words among the page's [read] words and
/// judges it; [used] collects the read words found.
void judge(
  ReadBack check,
  int page,
  List<PdfiumWord> read,
  Set<int> used,
  List<ExpectedWord> expected,
) {
  check.lines += {for (final w in expected) w.line}.length;
  for (final want in expected) {
    final line = want.line;
    (double, int, double)? best;
    for (final (i, w) in read.indexed) {
      if (used.contains(i) || w.text != want.text) continue;
      final dy = w.y - line.y;
      final d = (w.x - want.x).abs() + dy.abs();
      if (d < near && (best == null || d < best.$1)) best = (d, i, dy);
    }
    if (best == null) {
      check.failures.add(
        'page $page ${line.where}: "${want.text}" (of "${line.text}") not '
        'read back near ${want.x.toStringAsFixed(2)}, '
        '${line.y.toStringAsFixed(2)}',
      );
      continue;
    }
    final (_, i, dy) = best;
    used.add(i);
    check.words++;
    final dx = read[i].x - want.x;
    check
      ..note('baseline', dy)
      ..note('word', dx);
    if (dy.abs() > baselineLimit + 1e-9) {
      check.failures.add(
        'page $page ${line.where}: "${want.text}" baseline '
        '${dy.toStringAsFixed(3)} pt off (${line.text})',
      );
    }
    if (dx.abs() > wordLimit + 1e-9) {
      check.failures.add(
        'page $page ${line.where}: "${want.text}" of "${line.text}" '
        '${dx.toStringAsFixed(3)} pt off (${want.basis})',
      );
    }
    final starts = [
      if (want.first) (line, read[i].x),
      if (want.joined case final joined?) (joined, read[i].x + want.joinedAt),
    ];
    for (final (which, x) in starts) {
      final start = x - which.x;
      check.note('start', start);
      if (start.abs() > labelStart + 1e-9) {
        check.failures.add(
          'page $page ${which.where}: "${which.text}" starts '
          '${start.toStringAsFixed(3)} pt off',
        );
      }
    }
  }
}

/// The table's lines of text on [page]: labels and TPWD's footer.
List<ExpectedLine> referenceLines(Map<String, Object?> page) => [
  for (final item in (page['items']! as List).cast<Map<String, Object?>>())
    if (item['text'] case final String text) _referenceLine(item, text),
];

ExpectedLine _referenceLine(Map<String, Object?> item, String text) {
  final type = FormType(
    FormFontFamily.fromName(item['font'] as String?),
    FormFontFace.fromName(item['face'] as String?),
    (item['size']! as num).toDouble(),
  );
  final width = bundledFormFonts().forType(type).width(text, type.size);
  return ExpectedLine(
    text,
    item['pageNumber'] == true
        ? (item['center']! as num).toDouble() - width / 2
        : (item['x']! as num).toDouble(),
    (item['y']! as num).toDouble(),
    type,
    'block ${item['block']}',
    (item['words'] as List?)?.map((w) => (w as num).toDouble()).toList(),
  );
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('read_back_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<List<PdfiumPage>> built([
    Map<String, String> values = const {},
  ]) async {
    final path = '${dir.path}/pwd888.pdf';
    await const PdfReportRenderer().render(formRenderJob(values), path);
    return pdfiumWords(path);
  }

  test('S06-11 AC7 (S06-15 AC5): the built blank form\'s words, read with '
      'PDFium, are within design 6.7\'s tolerances of the reference table, '
      'and nothing else is on its Letter pages', () async {
    final pages = await built();
    final reference = (formReference()['pages']! as List)
        .cast<Map<String, Object?>>();
    final check = ReadBack();
    expect(pages, hasLength(reference.length));
    final perPage = <String>[];
    for (final (k, page) in pages.indexed) {
      final n = k + 1;
      expect((page.width, page.height), (612.0, 792.0), reason: 'page $n');
      final before = (check.lines, check.words, check.failures.length);
      final used = <int>{};
      if (k < reference.length) {
        judge(
          check,
          n,
          page.words,
          used,
          pageWords(referenceLines(reference[k])),
        );
      }
      for (final (i, w) in page.words.indexed) {
        if (!used.contains(i)) {
          check.failures.add('page $n: $w is no label of the table');
        }
      }
      perPage.add(
        'page $n: ${check.lines - before.$1} lines, '
        '${check.words - before.$2} words, '
        '${check.failures.length - before.$3} problems',
      );
    }
    printOnFailure([...perPage, 'blank form: ${check.summary}'].join('\n'));
    expect(check.failures, isEmpty, reason: check.summary);
    // QA's run of read_back.py on the same form (QA report, round 4).
    expect((check.lines, check.words), (491, 1366));
  });

  test('S06-11 AC7 (S06-15 AC5): a filled form\'s answers and checked boxes '
      'read back with their text at their places', () async {
    final pages = await built(filledValues);
    final layout = formRenderJob(filledValues).form;
    final check = ReadBack();
    final used = {for (final page in layout.pages) page.number: <int>{}};
    final read = <String>[];
    for (final page in layout.pages) {
      for (final item in page.items) {
        if (item case PlacedText(
          role: PlacedTextRole.answer || PlacedTextRole.check,
        )) {
          final line = ExpectedLine(
            item.text,
            item.x,
            item.y,
            item.type,
            item.field ?? item.role.name,
            null,
          );
          final words = pages[page.number - 1].words;
          final found = {...used[page.number]!};
          judge(check, page.number, words, used[page.number]!, [
            ...pageWords([line]),
          ]);
          read.add(
            [
              for (final i in used[page.number]!.difference(found))
                words[i].text,
            ].join(' '),
          );
        }
      }
    }
    printOnFailure('filled form: ${check.summary}');
    expect(check.failures, isEmpty, reason: check.summary);
    expect(read, contains('Mary O’Brien'));
    expect(read.where((r) => r == 'X'), hasLength(3));
    expect(
      read,
      containsAllInOrder([
        'Photos of the brush piles, March 2026',
        'Receipts for the feeder and the minerals',
        'Spotlight census sheets, three nights in September',
      ]),
    );
    expect(check.lines, 11);
  });
}
