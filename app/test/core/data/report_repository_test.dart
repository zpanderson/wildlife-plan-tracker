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
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';

import '../../support/report_rows.dart';
import '../../support/test_dates.dart';
import 'data_test_helpers.dart';

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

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

  group('QA S06-1 (round 1)', () {
    test(
      'QA S06-1 AC8 (round 1): sections as deep as the CHECK takes (999 '
      'lists inside one another) and a list of 10,000 keys are listed '
      'without a throw: the first read as unknown, the second in order',
      () async {
        final deep = '${'[' * 999}${']' * 999}';
        final many = [for (var i = 0; i < 10000; i++) 'key$i'];
        await insertReportRow(
          data.db,
          id: 'deep',
          propertyId: property.id,
          sections: deep,
        );
        await insertReportRow(
          data.db,
          id: 'many',
          propertyId: property.id,
          createdAt: '2026-12-08T10:00:00.000Z',
          sections: '[${many.map((k) => '"$k"').join(',')}]',
        );
        // One level more is refused by json_valid, so 999 is the deepest a
        // row can hold.
        await expectLater(
          insertReportRow(
            data.db,
            id: 'deeper',
            propertyId: property.id,
            sections: '${'[' * 1001}${']' * 1001}',
          ),
          throwsA(anything),
        );
        final listed = await reports.getYear(property.id, 2026);
        expect(listed.map((r) => r.id), ['many', 'deep']);
        expect(listed.first.sections, many);
        expect(listed.last.sections, isNull);
        expect(listed.last.row.sections, deep);
      },
    );

    test(
      'QA S06-1 AC2 (round 1): through RowWriter a report\'s build '
      'columns are set once (each change refused, the row unchanged), '
      'while filed_on and drive_file_id change and keep no history',
      () async {
        final id = newId();
        final stamp = await reports.stamp();
        await reports.writer.insert(
          data.db.reports,
          ReportsCompanion(
            id: Value(id),
            propertyId: Value(property.id),
            year: const Value(2026),
            appVersion: const Value('0.6.0+7'),
            formRevision: const Value('07/08'),
            sections: const Value('["form","cover"]'),
            pageCount: const Value(38),
            sizeBytes: const Value(4200000),
            contentHash: Value('ab' * 32),
          ),
          stamp,
        );
        final before = await storedRows(data.db, 'reports', reportColumns);
        for (final change in [
          const ReportsCompanion(year: Value(2025)),
          const ReportsCompanion(appVersion: Value('0.6.1')),
          const ReportsCompanion(formRevision: Value('01/27')),
          const ReportsCompanion(sections: Value('["form"]')),
          const ReportsCompanion(pageCount: Value(39)),
          const ReportsCompanion(sizeBytes: Value(1)),
          ReportsCompanion(contentHash: Value('cd' * 32)),
        ]) {
          await expectLater(
            reports.writer.update(
              data.db.reports,
              id,
              change,
              await reports.stamp(),
            ),
            throwsStateError,
            reason: '$change',
          );
        }
        expect(await storedRows(data.db, 'reports', reportColumns), before);
        await reports.writer.update(
          data.db.reports,
          id,
          const ReportsCompanion(
            filedOn: Value('2027-01-15'),
            driveFileId: Value('drive-1'),
          ),
          await reports.stamp(),
        );
        final row = (await ReportFileStates(
          data.db,
        ).allIncludingDeleted()).single;
        expect((row.filedOn, row.driveFileId), ('2027-01-15', 'drive-1'));
        expect(
          await (data.db.select(
            data.db.changes,
          )..where((c) => c.changedRowId.equals(id))).get(),
          isEmpty,
        );
      },
    );
  });

  group('S06-13 AC4, AC6: listing and deleting built reports', () {
    test("S06-13 AC4: watchListed gives the year's live reports, the latest "
        "built first, each with its plan version's number (null with no "
        'plan); another year and a deleted row are left out', () async {
      final plan = await data.activePlan(property.id, startYear: 2025);
      await insertReportRow(
        data.db,
        id: 'r-older',
        propertyId: property.id,
        createdAt: '2026-12-08T10:00:00.000Z',
        planVersionId: plan.id,
      );
      await insertReportRow(
        data.db,
        id: 'r-newer',
        propertyId: property.id,
        createdAt: '2026-12-08T11:00:00.000Z',
      );
      await insertReportRow(
        data.db,
        id: 'r-2025',
        propertyId: property.id,
        year: 2025,
      );
      await insertReportRow(
        data.db,
        id: 'r-deleted',
        propertyId: property.id,
        deletedAt: '2026-12-08T12:00:00.000Z',
      );
      final listed = await reports.watchListed(property.id, 2026).first;
      expect(
        [for (final r in listed) (r.report.id, r.planVersionNumber)],
        [('r-newer', null), ('r-older', 1)],
      );
    });

    test('S06-13 AC6: softDelete marks the row deleted with its stamp and '
        'keeps it; the list leaves it out; deleting again changes '
        'nothing', () async {
      final id = newId();
      await insertReportRow(data.db, id: id, propertyId: property.id);
      final watched = reports.watchListed(property.id, 2026);
      expect(await watched.first, hasLength(1));
      data.stamps.advance(const Duration(hours: 1));
      await reports.softDelete(id);
      final row = (await ReportFileStates(
        data.db,
      ).allIncludingDeleted()).single;
      expect(row.deletedAt, data.stamps.stamp.at);
      expect(row.updatedAt, data.stamps.stamp.at);
      expect(row.updatedBy, data.stamps.user);
      expect(await reports.getYear(property.id, 2026), isEmpty);
      expect(await reports.watchListed(property.id, 2026).first, isEmpty);
      data.stamps.advance(const Duration(hours: 1));
      await reports.softDelete(id);
      expect(
        (await ReportFileStates(data.db).allIncludingDeleted()).single,
        row,
      );
    });
  });

  group('S06-14 AC1: "Mark as filed" writes filed_on alone', () {
    /// The `reports` columns a "Mark as filed" may change: filed_on and
    /// the stamp.
    const written = {'filed_on', 'updated_at', 'updated_by'};

    Future<List<Map<String, Object?>>> unwritten() async => [
      for (final row in await storedRows(data.db, 'reports', reportColumns))
        {
          for (final MapEntry(:key, :value) in row.entries)
            if (!written.any((c) => key.endsWith('_$c'))) key: value,
        },
    ];

    test('S06-14 AC1: setFiledOn writes the work date to filed_on, stamps '
        'the row and reports filed_on alone to the change sink; every other '
        'column of the row, and every other row, is as it was', () async {
      final sink = _RecordingSink();
      final filing = ReportRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      );
      final id = newId();
      await insertReportRow(data.db, id: id, propertyId: property.id);
      await insertReportRow(data.db, id: newId(), propertyId: property.id);
      final before = await unwritten();
      data.stamps.now = DateTime.utc(2027, 1, 20, 12);
      final stored = await filing.setFiledOn(id, DateTime.utc(2027, 1, 15));
      expect(stored.row.filedOn, '2027-01-15');
      expect(stored.filedOn, DateTime.utc(2027, 1, 15));
      expect(stored.row.updatedAt, data.stamps.stamp.at);
      expect(stored.row.updatedBy, data.stamps.user);
      expect(await unwritten(), before);
      final change = sink.changes.single;
      expect(change.kind, RowChangeKind.update);
      expect(change.rowId, id);
      expect(change.before, {'filed_on': null});
      expect(change.after, {'filed_on': '2027-01-15'});
      // A local date with no time is the same work date.
      sink.changes.clear();
      await filing.setFiledOn(id, DateTime(2027, 1, 15));
      expect(sink.changes, isEmpty);
    });

    test('S06-14 AC1: setFiledOn(null), "Not filed", clears filed_on alone; '
        'the same value again writes nothing and keeps the stamp', () async {
      final id = newId();
      await insertReportRow(
        data.db,
        id: id,
        propertyId: property.id,
        filedOn: '2027-01-15',
      );
      final before = await unwritten();
      data.stamps.now = DateTime.utc(2027, 2, 1, 12);
      final cleared = await reports.setFiledOn(id, null);
      expect(cleared.row.filedOn, isNull);
      expect(cleared.filedOn, isNull);
      expect(cleared.row.updatedAt, data.stamps.stamp.at);
      expect(await unwritten(), before);
      final stamped = await storedRows(data.db, 'reports', reportColumns);
      data.stamps.advance(const Duration(hours: 1));
      await reports.setFiledOn(id, null);
      expect(await storedRows(data.db, 'reports', reportColumns), stamped);
    });

    test("S06-14 AC1: today's local date is accepted and the next day is "
        'refused, at a moment near midnight whose UTC date differs '
        '(observation 85); a time of day is refused; nothing is written '
        'then', () async {
      final id = newId();
      await insertReportRow(data.db, id: id, propertyId: property.id);
      final offset = DateTime(2027, 1, 20).timeZoneOffset;
      data.stamps.now = localMoment(
        2027,
        1,
        20,
        offset.isNegative ? 23 : 0,
        30,
      );
      final today = localDate(data.stamps.now);
      expect(today, DateTime.utc(2027, 1, 20));
      final before = await storedRows(data.db, 'reports', reportColumns);
      await expectLater(
        reports.setFiledOn(id, DateTime.utc(2027, 1, 21)),
        throwsArgumentError,
      );
      await expectLater(
        reports.setFiledOn(id, DateTime.utc(2027, 1, 15, 9)),
        throwsArgumentError,
      );
      expect(await storedRows(data.db, 'reports', reportColumns), before);
      await reports.setFiledOn(id, today);
      expect(
        (await ReportFileStates(data.db).allIncludingDeleted()).single.filedOn,
        '2027-01-20',
      );
    });

    test('S06-14 AC1: a deleted or missing report is refused with a '
        'StateError and nothing is written', () async {
      await insertReportRow(
        data.db,
        id: 'gone',
        propertyId: property.id,
        deletedAt: reportRowTime,
      );
      final before = await storedRows(data.db, 'reports', reportColumns);
      data.stamps.now = DateTime.utc(2027, 1, 20, 12);
      await expectLater(
        reports.setFiledOn('gone', DateTime.utc(2027, 1, 15)),
        throwsStateError,
      );
      await expectLater(
        reports.setFiledOn('none', DateTime.utc(2027, 1, 15)),
        throwsStateError,
      );
      expect(await storedRows(data.db, 'reports', reportColumns), before);
    });

    test("S06-14 AC1: a stored filed_on that isn't a real date is read as "
        'not filed, with the text kept; readFiledOn never throws', () async {
      await insertReportRow(
        data.db,
        id: 'odd',
        propertyId: property.id,
        filedOn: '2027-13-45',
      );
      final listed = (await reports.getYear(property.id, 2026)).single;
      expect(listed.filedOn, isNull);
      expect(listed.row.filedOn, '2027-13-45');
      for (final text in [null, '', '2027-1-15', '2027-02-30', 'x']) {
        expect(readFiledOn(text), isNull, reason: text);
      }
      expect(readFiledOn('2027-01-15'), DateTime.utc(2027, 1, 15));
    });
  });

  // QA Sprint 6 round 7 (2026-12-11): S06-14 AC1 as reworded on
  // 2026-12-11: the repository refuses only a future day (the picker's
  // range alone holds the first day), across the year's end, and writes
  // over a stored date or an unreadable text.
  group('QA S06-14 AC1 (round 7): setFiledOn', () {
    Future<String?> stored(String id) async => (await ReportFileStates(
      data.db,
    ).allIncludingDeleted()).singleWhere((r) => r.id == id).filedOn;

    test('QA S06-14 AC1 (round 7): a day before the build, and years '
        'before it, are accepted: the repository refuses only a future '
        'day', () async {
      final id = newId();
      await insertReportRow(
        data.db,
        id: id,
        propertyId: property.id,
        createdAt: '2027-01-10T15:00:00.000Z',
      );
      data.stamps.now = DateTime.utc(2027, 1, 20, 12);
      await reports.setFiledOn(id, DateTime.utc(2027, 1, 9));
      expect(await stored(id), '2027-01-09');
      await reports.setFiledOn(id, DateTime.utc(2001, 3, 4));
      expect(await stored(id), '2001-03-04');
    });

    test("QA S06-14 AC1 (round 7): across the year's end, half an hour "
        'into Jan 1, 2027 local time, Dec 31, 2026 and Jan 1 are accepted '
        'and Jan 2 is refused with nothing written', () async {
      final id = newId();
      await insertReportRow(data.db, id: id, propertyId: property.id);
      data.stamps.now = localMoment(2027, 1, 1, 0, 30);
      await reports.setFiledOn(id, DateTime.utc(2026, 12, 31));
      expect(await stored(id), '2026-12-31');
      await reports.setFiledOn(id, DateTime.utc(2027, 1, 1));
      expect(await stored(id), '2027-01-01');
      final before = await storedRows(data.db, 'reports', reportColumns);
      await expectLater(
        reports.setFiledOn(id, DateTime.utc(2027, 1, 2)),
        throwsArgumentError,
      );
      // A local midnight is a date with no time of day; still a future day.
      await expectLater(
        reports.setFiledOn(id, DateTime(2027, 1, 2)),
        throwsArgumentError,
      );
      // A millisecond past midnight is a time of day.
      await expectLater(
        reports.setFiledOn(id, DateTime.utc(2026, 12, 31, 0, 0, 0, 1)),
        throwsArgumentError,
      );
      expect(await storedRows(data.db, 'reports', reportColumns), before);
    });

    test('QA S06-14 AC1 (round 7): another day over a filed date reports '
        'both to the change sink; over a text that isn\'t a real date it '
        'writes, and "Not filed" clears such a text', () async {
      final sink = _RecordingSink();
      final filing = ReportRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      );
      await insertReportRow(
        data.db,
        id: 'filed',
        propertyId: property.id,
        filedOn: '2027-01-15',
      );
      await insertReportRow(
        data.db,
        id: 'odd',
        propertyId: property.id,
        filedOn: '2027-13-45',
      );
      await insertReportRow(
        data.db,
        id: 'odd-cleared',
        propertyId: property.id,
        filedOn: '2027-02-30',
      );
      data.stamps.now = DateTime.utc(2027, 1, 20, 12);

      await filing.setFiledOn('filed', DateTime.utc(2027, 1, 18));
      expect(sink.changes.single.before, {'filed_on': '2027-01-15'});
      expect(sink.changes.single.after, {'filed_on': '2027-01-18'});

      sink.changes.clear();
      final replaced = await filing.setFiledOn(
        'odd',
        DateTime.utc(2027, 1, 19),
      );
      expect(replaced.filedOn, DateTime.utc(2027, 1, 19));
      expect(sink.changes.single.before, {'filed_on': '2027-13-45'});
      expect(sink.changes.single.after, {'filed_on': '2027-01-19'});

      sink.changes.clear();
      await filing.setFiledOn('odd-cleared', null);
      expect(await stored('odd-cleared'), isNull);
      expect(sink.changes.single.before, {'filed_on': '2027-02-30'});
      expect(sink.changes.single.after, {'filed_on': null});
    });
  });
}
