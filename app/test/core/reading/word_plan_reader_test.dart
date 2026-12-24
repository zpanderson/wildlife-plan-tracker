// S14-4: the Word reader behind the seam (core/reading/word_plan_reader.dart),
// on real files in a real isolate, and the one list of readers
// (core/app/plan_reading_providers.dart; D95).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/plan_reading_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/reading/pdf_plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/scan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/word_fields_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/word_plan_reader.dart';

import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_word_files.dart';

void main() {
  var formLoads = 0;
  final reader = WordPlanReader(
    form: () async {
      formLoads++;
      return planForm;
    },
    lists: () async => planLists,
    today: () => DateTime.utc(2026, 12, 23),
    readFile: readWordFile,
  );

  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('plan_reader'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<PlanReading> read(String name, List<int> bytes) {
    final file = File('${folder.path}/$name')..writeAsBytesSync(bytes);
    return reader.read(PlanSourceFile(name: name, path: file.path));
  }

  test('S14-4: it takes .doc and .docx, whatever their case, and nothing '
      'else', () {
    bool reads(String name) =>
        reader.reads(PlanSourceFile(name: name, path: ''));
    expect(reads('Plan.DOC'), isTrue);
    expect(reads('My plan.docx'), isTrue);
    for (final name in ['a.pdf', 'a.jpg', 'a.rtf', 'a.odt', 'docx']) {
      expect(reads(name), isFalse, reason: name);
    }
  });

  test(
    'S14-4: a filled form in a file on the phone gives its answers',
    () async {
      final reading = await read('Plan.docx', filledPlanDocx(ranchPlan));
      expect(reading.outcome, PlanReadOutcome.read);
      expect(reading.partsNotRead, isEmpty);
      expect(reading.answered, ranchPlan.length);
      expect(reading.practices, hasLength(4));
    },
  );

  test('S14-4: each file that can\'t be read says which way, and none '
      'throws', () async {
    formLoads = 0;
    final word = File('test/support/word/form.docx').readAsBytesSync();
    final locked = File('test/support/word/form_password.docx')
        .readAsBytesSync();
    for (final (bytes, outcome) in [
      (word, PlanReadOutcome.otherForm),
      (locked, PlanReadOutcome.unreadable),
      (word.sublist(0, 900), PlanReadOutcome.unreadable),
      (utf8.encode(r'{\rtf1 A plan.}'), PlanReadOutcome.otherKind),
      (utf8.encode('Not Word at all'), PlanReadOutcome.otherKind),
    ]) {
      expect((await read('Plan.docx', bytes)).outcome, outcome);
    }
    final gone = await reader.read(
      PlanSourceFile(name: 'a.doc', path: '${folder.path}/gone.doc'),
    );
    expect(gone.outcome, PlanReadOutcome.unreadable);
    // TPWD's form is loaded only for a Word file with fields.
    expect(formLoads, 1);
  });

  test('S14-4: a form that can\'t be loaded gives no reading and no '
      'error', () async {
    final broken = WordPlanReader(
      form: () => Future.error(const FormatException('broken')),
      lists: () async => planLists,
      today: () => DateTime.utc(2026),
      readFile: (_) async => readWordBytes(filledPlanDocx(ranchPlan)),
    );
    final reading = await broken.read(
      const PlanSourceFile(name: 'a.docx', path: ''),
    );
    expect(reading.outcome, PlanReadOutcome.unreadable);
  });

  test('S14-4, S14-6, S14-8: Word files, PDFs and photos have readers', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(planReadersProvider), [
      isA<WordPlanReader>(),
      isA<PdfPlanReader>(),
      isA<PhotoPlanReader>(),
    ]);
  });
}
