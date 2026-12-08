// S06-1 AC7, AC8: ReportRepository lists a year's built reports
// tolerantly (D16, D17, D51): every live row, whatever its sections hold,
// with the sections read as unknown when they aren't a list of strings and
// the text kept; and each row's file is worked out from its ids (D12).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart'
    show newId;
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';

import '../../support/report_rows.dart';
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late ReportRepository reports;
  late Property property;

  setUp(() async {
    data = TestData();
    reports = ReportRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    property = await data.property('Home Ranch');
  });
  tearDown(() => data.close());

  /// Rows by id with their sections' text, built a minute apart in this
  /// order.
  const sections = {
    'r1-list': '["form","cover","summary","work","photos","documents"]',
    'r2-newer-keys': '["form","cover","atlas","harvest"]',
    'r3-object': '{"form":true}',
    'r4-numbers': '[1,2]',
    'r5-mixed': '["form",null]',
    'r6-string': '"form"',
    'r7-empty': '[]',
    'r8-spaced': ' [ "cover" , "work" ] ',
  };

  Future<void> rows() async {
    for (final (i, MapEntry(key: id, value: text))
        in sections.entries.indexed) {
      await insertReportRow(
        data.db,
        id: id,
        propertyId: property.id,
        createdAt: '2026-12-08T10:0$i:00.000Z',
        sections: text,
      );
    }
  }

  test('S06-1 AC8: every reports row is listed, the latest built first; '
      'sections that are valid JSON but not a list of strings are read as '
      'unknown with the text kept, and keys this build doesn\'t know are '
      'kept; nothing throws', () async {
    await rows();
    final listed = await reports.getYear(property.id, 2026);
    expect(listed.map((r) => r.id), [
      'r8-spaced',
      'r7-empty',
      'r6-string',
      'r5-mixed',
      'r4-numbers',
      'r3-object',
      'r2-newer-keys',
      'r1-list',
    ]);
    final byId = {for (final r in listed) r.id: r};
    for (final MapEntry(key: id, value: text) in sections.entries) {
      expect(byId[id]!.row.sections, text, reason: id);
    }
    expect(byId['r1-list']!.sections, [
      'form',
      'cover',
      'summary',
      'work',
      'photos',
      'documents',
    ]);
    expect(byId['r2-newer-keys']!.sections, [
      'form',
      'cover',
      'atlas',
      'harvest',
    ]);
    expect(byId['r7-empty']!.sections, isEmpty);
    expect(byId['r8-spaced']!.sections, ['cover', 'work']);
    for (final id in ['r3-object', 'r4-numbers', 'r5-mixed', 'r6-string']) {
      expect(byId[id]!.sections, isNull, reason: id);
    }
    expect(
      (await reports.watchYear(property.id, 2026).first).map((r) => r.id),
      listed.map((r) => r.id),
    );
  });

  test('S06-1 AC8: readReportSections never throws, whatever the text', () {
    for (final text in ['', 'not json', '[', '{"a":', 'null', '1', 'true']) {
      expect(readReportSections(text), isNull, reason: text);
    }
    expect(readReportSections('["a","b"]'), ['a', 'b']);
  });

  test('S06-1 AC8: a later write to an answer leaves the reports rows byte '
      'for byte as they were', () async {
    await rows();
    final before = await storedRows(data.db, 'reports', reportColumns);
    await reports.getYear(property.id, 2026);
    await reports.writer.insert(
      data.db.reportAnswers,
      ReportAnswersCompanion(
        id: Value(reportAnswerId(property.id, 2026, 'pwd888.part3.name')),
        propertyId: Value(property.id),
        year: const Value(2026),
        fieldKey: const Value('pwd888.part3.name'),
        value: const Value('Pat Example'),
      ),
      await reports.stamp(),
    );
    expect(await storedRows(data.db, 'reports', reportColumns), before);
  });

  test("S06-1 AC8: another property's or year's reports and deleted ones "
      'never appear', () async {
    final other = await data.property('Other Ranch');
    for (final (id, propertyId, year, deleted) in [
      ('kept', property.id, 2026, null),
      ('gone', property.id, 2026, reportRowTime),
      ('last-year', property.id, 2025, null),
      ('other', other.id, 2026, null),
    ]) {
      await insertReportRow(
        data.db,
        id: id,
        propertyId: propertyId,
        year: year,
        deletedAt: deleted,
      );
    }
    expect((await reports.getYear(property.id, 2026)).map((r) => r.id), [
      'kept',
    ]);
    expect((await reports.getYear(property.id, 2025)).map((r) => r.id), [
      'last-year',
    ]);
    expect((await reports.getYear(other.id, 2026)).map((r) => r.id), ['other']);
  });

  test("S06-1 AC7: a report's file is reports/<propertyId>/<id>.pdf, from "
      "its ids; a row whose ids aren't UUIDs names no file", () async {
    final id = newId();
    await insertReportRow(data.db, id: id, propertyId: property.id);
    await insertReportRow(data.db, id: 'not-a-uuid', propertyId: property.id);
    final all = await ReportFileStates(data.db).allIncludingDeleted();
    final row = all.firstWhere((r) => r.id == id);
    expect(row.fileKey, isNotNull);
    expect(row.fileKey!.kind, FileKind.report);
    expect(row.fileKey!.relativePath, 'reports/${property.id}/$id.pdf');
    expect(all.firstWhere((r) => r.id == 'not-a-uuid').fileKey, isNull);
  });
}
