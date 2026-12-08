// S06-1 AC8: ReportAnswerRepository reads a year's answers tolerantly
// (D16, D17, D50): every live row as stored, whatever its key or value, and
// a later write to another answer leaves them byte for byte as they were.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

import '../../support/report_rows.dart';
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late ReportAnswerRepository answers;
  late Property property;
  late Property other;

  setUp(() async {
    data = TestData();
    answers = ReportAnswerRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    property = await data.property('Home Ranch');
    other = await data.property('Other Ranch');
  });
  tearDown(() => data.close());

  /// The odd rows S06-1 AC8 names: a key this build's form doesn't know, a
  /// value no field can hold, and text with every kind of character.
  Future<void> oddRows() async {
    await insertAnswerRow(
      data.db,
      id: 'answer-unknown-key',
      propertyId: property.id,
      fieldKey: 'pwd999.part9.from_a_newer_form',
      value: 'kept as it is',
      copiedFromYear: 2025,
    );
    await insertAnswerRow(
      data.db,
      id: 'answer-impossible-value',
      propertyId: property.id,
      fieldKey: 'pwd888.part2.habitat',
      value: 'perhaps',
    );
    await insertAnswerRow(
      data.db,
      id: 'answer-text',
      propertyId: property.id,
      fieldKey: 'pwd888.part3.member',
      value: '  “Quoted”, ✓ 🦌\r\nline two\t ',
    );
    await insertAnswerRow(
      data.db,
      id: 'answer-blank-on-purpose',
      propertyId: property.id,
      fieldKey: 'pwd888.additional',
      value: '',
    );
    await insertAnswerRow(
      data.db,
      id: 'answer-none',
      propertyId: property.id,
      fieldKey: 'pwd888.part1.account',
    );
  }

  test("S06-1 AC8: answers with a key this build's form doesn't know or a "
      'value no field can hold are handed out as stored, and nothing '
      'throws', () async {
    await oddRows();
    final rows = await answers.getYear(property.id, 2026);
    expect(
      [for (final r in rows) (r.id, r.fieldKey, r.value, r.copiedFromYear)],
      [
        ('answer-blank-on-purpose', 'pwd888.additional', '', null),
        ('answer-none', 'pwd888.part1.account', null, null),
        ('answer-impossible-value', 'pwd888.part2.habitat', 'perhaps', null),
        (
          'answer-text',
          'pwd888.part3.member',
          '  “Quoted”, ✓ 🦌\r\nline two\t ',
          null,
        ),
        (
          'answer-unknown-key',
          'pwd999.part9.from_a_newer_form',
          'kept as it is',
          2025,
        ),
      ],
    );
    expect(rows.every((r) => r.propertyId == property.id), isTrue);
    expect(rows.every((r) => r.year == 2026), isTrue);
    expect(await answers.watchYear(property.id, 2026).first, rows);
  });

  test('S06-1 AC8: a later write to another answer, through the write path, '
      'leaves those rows byte for byte as they were', () async {
    await oddRows();
    final before = await storedRows(
      data.db,
      'report_answers',
      reportAnswerColumns,
    );
    await answers.getYear(property.id, 2026);
    final id = reportAnswerId(property.id, 2026, 'pwd888.part3.name');
    await answers.writer.insert(
      data.db.reportAnswers,
      ReportAnswersCompanion(
        id: Value(id),
        propertyId: Value(property.id),
        year: const Value(2026),
        fieldKey: const Value('pwd888.part3.name'),
        value: const Value('Pat Example'),
      ),
      await answers.stamp(),
    );
    await answers.writer.update(
      data.db.reportAnswers,
      id,
      const ReportAnswersCompanion(value: Value('Pat Q. Example')),
      await answers.stamp(),
    );
    final after = await storedRows(
      data.db,
      'report_answers',
      reportAnswerColumns,
    );
    expect(after, hasLength(before.length + 1));
    final hexId = id.codeUnits
        .map((c) => c.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    expect([
      for (final row in after)
        if (row['h_id'] != hexId) row,
    ], before);
    final rows = await answers.getYear(property.id, 2026);
    expect(rows.map((r) => r.id), contains(id));
    expect(rows.firstWhere((r) => r.id == id).value, 'Pat Q. Example');
  });

  test("S06-1 AC8: another property's or year's answers and deleted rows "
      'never appear; the rows come by field key, then id', () async {
    for (final (id, propertyId, year, key, deleted) in [
      ('b', property.id, 2026, 'pwd888.x', null),
      ('a', property.id, 2026, 'pwd888.x', null),
      ('c', property.id, 2026, 'pwd888.a', null),
      ('gone', property.id, 2026, 'pwd888.b', reportRowTime),
      ('last-year', property.id, 2025, 'pwd888.x', null),
      ('other', other.id, 2026, 'pwd888.x', null),
    ]) {
      await insertAnswerRow(
        data.db,
        id: id,
        propertyId: propertyId,
        year: year,
        fieldKey: key,
        value: id,
        deletedAt: deleted,
      );
    }
    expect((await answers.getYear(property.id, 2026)).map((r) => r.id), [
      'c',
      'a',
      'b',
    ]);
    expect((await answers.getYear(property.id, 2025)).map((r) => r.id), [
      'last-year',
    ]);
    expect((await answers.getYear(other.id, 2026)).map((r) => r.id), ['other']);
    expect(await answers.getYear(other.id, 2025), isEmpty);
  });
}
