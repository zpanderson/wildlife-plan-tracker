// S06-1 AC8: ReportAnswerRepository reads a year's answers tolerantly
// (D16, D17, D50): every live row as stored, whatever its key or value, and
// a later write to another answer leaves them byte for byte as they were.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart' show newId;
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/report_rows.dart';
import '../../support/test_dates.dart';
import '../../support/write_refusal_matchers.dart';
import 'data_test_helpers.dart';

/// The bundled form (S06-2), whose keys S06-4's writes validate against.
final form = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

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

  group('QA S06-1 (round 1): the registry on the write path', () {
    /// The `changes` rows of [rowId], as (field, old, new), in order.
    Future<List<(String, String?, String?)>> history(String rowId) async => [
      for (final row in await (data.db.select(
        data.db.changes,
      )..where((c) => c.changedRowId.equals(rowId))).get())
        (row.field, row.oldValue, row.newValue),
    ];

    test(
      'QA S06-1 AC2 (round 1): through RowWriter, an answer\'s value '
      'keeps its history (one change row per edit, before and after), '
      'copied_from_year alone keeps none, and making the row keeps none',
      () async {
        final id = reportAnswerId(property.id, 2026, 'pwd888.part3.member');
        await answers.writer.insert(
          data.db.reportAnswers,
          ReportAnswersCompanion(
            id: Value(id),
            propertyId: Value(property.id),
            year: const Value(2026),
            fieldKey: const Value('pwd888.part3.member'),
            value: const Value('yes'),
            copiedFromYear: const Value(2025),
          ),
          await answers.stamp(),
        );
        expect(await history(id), isEmpty);
        // "Keep": the copy mark goes, the answer stays.
        await answers.writer.update(
          data.db.reportAnswers,
          id,
          const ReportAnswersCompanion(copiedFromYear: Value(null)),
          await answers.stamp(),
        );
        expect(await history(id), isEmpty);
        await answers.writer.update(
          data.db.reportAnswers,
          id,
          const ReportAnswersCompanion(value: Value('no')),
          await answers.stamp(),
        );
        // "Use the app's value" writes null (D27).
        await answers.writer.update(
          data.db.reportAnswers,
          id,
          const ReportAnswersCompanion(value: Value(null)),
          await answers.stamp(),
        );
        expect(await history(id), [
          ('value', '"yes"', '"no"'),
          ('value', '"no"', null),
        ]);
      },
    );

    test('QA S06-1 AC2 (round 1): an answer\'s property, year and field key '
        'are set once: the write path refuses a change to each and leaves '
        'the row as it was', () async {
      final id = reportAnswerId(property.id, 2026, 'pwd888.part3.member');
      await answers.writer.insert(
        data.db.reportAnswers,
        ReportAnswersCompanion(
          id: Value(id),
          propertyId: Value(property.id),
          year: const Value(2026),
          fieldKey: const Value('pwd888.part3.member'),
          value: const Value('yes'),
        ),
        await answers.stamp(),
      );
      final before = await storedRows(
        data.db,
        'report_answers',
        reportAnswerColumns,
      );
      for (final change in [
        ReportAnswersCompanion(propertyId: Value(other.id)),
        const ReportAnswersCompanion(year: Value(2025)),
        const ReportAnswersCompanion(fieldKey: Value('pwd888.part3.other')),
        const ReportAnswersCompanion(
          fieldKey: Value('pwd888.part3.other'),
          value: Value('no'),
        ),
      ]) {
        await expectLater(
          answers.writer.update(
            data.db.reportAnswers,
            id,
            change,
            await answers.stamp(),
          ),
          throwsStateError,
          reason: '$change',
        );
      }
      expect(
        await storedRows(data.db, 'report_answers', reportAnswerColumns),
        before,
      );
      expect(await history(id), isEmpty);
    });
  });

  group('S06-4: writing answers', () {
    const member = 'pwd888.part3.member';
    const association = 'pwd888.part3.association_name';
    const additional = 'pwd888.habitat.brush_management.additional';
    const grubber = 'pwd888.habitat.brush_management.mechanical.grubber';

    Future<List<ReportAnswer>> rows([int year = 2026]) async => [
      for (final row in await data.db.select(data.db.reportAnswers).get())
        if (row.year == year) row,
    ];

    Future<ReportAnswer?> rowOf(String key, [int year = 2026]) =>
        (data.db.select(data.db.reportAnswers)..where(
              (a) => a.id.equals(reportAnswerId(property.id, year, key)),
            ))
            .getSingleOrNull();

    /// The `changes` rows of answer [key], as (field, old, new), in order.
    Future<List<(String, String?, String?)>> changesOf(
      String key, [
      int year = 2026,
    ]) async => [
      for (final row
          in await (data.db.select(data.db.changes)..where(
                (c) => c.changedRowId.equals(
                  reportAnswerId(property.id, year, key),
                ),
              ))
              .get())
        (row.field, row.oldValue, row.newValue),
    ];

    Future<void> write(String key, String? value, {int year = 2026}) =>
        answers.writeAnswer(
          form,
          propertyId: property.id,
          year: year,
          fieldKey: key,
          value: value,
        );

    test('S06-4 AC1: the first answer to a field makes a row with '
        "reportAnswerId's id through the write path", () async {
      await write(member, 'yes');
      final row = (await rowOf(member))!;
      expect(row.id, reportAnswerId(property.id, 2026, member));
      expect(
        (row.propertyId, row.year, row.fieldKey, row.value, row.copiedFromYear),
        (property.id, 2026, member, 'yes', null),
      );
      expect(row.createdAt, data.stamps.stamp.at);
      expect(row.createdBy, 'user-1');
      expect(row.updatedAt, row.createdAt);
      expect(row.deletedAt, isNull);
      // Through RowWriter: the insert is stamped and reported, and making
      // the row keeps no history of its own (as every table's insert).
      expect(await changesOf(member), isEmpty);
    });

    test('S11-1 AC4: a saved answer that is still the one filled in from an '
        'earlier year is marked as copied; one changed since, and one of no '
        'copy, are not', () async {
      await answers.saveAnswers(
        form,
        propertyId: property.id,
        year: 2026,
        opened: const {},
        values: {member: 'yes', association: 'Changed', additional: 'Typed'},
        copied: (
          fromYear: 2025,
          answers: {member: 'yes', association: 'Hill Country WMA'},
        ),
      );
      expect(
        {
          for (final row in await rows())
            row.fieldKey: (row.value, row.copiedFromYear),
        },
        {
          member: ('yes', 2025),
          association: ('Changed', null),
          additional: ('Typed', null),
        },
      );
    });

    test('S06-4 AC1: writing the same value again changes nothing: no new '
        'updated_at, no changes row', () async {
      await write(member, 'yes');
      await write(member, 'no');
      final before = (await rowOf(member))!;
      final changes = await changesOf(member);
      expect(changes, hasLength(1));
      data.stamps.advance(const Duration(hours: 1));
      await write(member, 'no');
      expect(await rowOf(member), before);
      expect(await changesOf(member), changes);
      // A text compares as stored, trimmed.
      await write(association, 'Hill Country WMA');
      final text = (await rowOf(association))!;
      data.stamps.advance(const Duration(hours: 1));
      await write(association, '  Hill Country WMA \n');
      expect(await rowOf(association), text);
      expect(await changesOf(association), isEmpty);
    });

    test('S06-4 AC1: "Use the app\'s value" writes null and keeps the row; '
        'with no row it writes nothing', () async {
      await write(member, 'yes');
      data.stamps.advance(const Duration(minutes: 5));
      await write(member, null);
      final row = (await rowOf(member))!;
      expect(row.value, isNull);
      expect(row.deletedAt, isNull);
      expect(row.updatedAt, data.stamps.stamp.at);
      expect(await answers.getYear(property.id, 2026), [row]);
      await write(association, null);
      expect(await rowOf(association), isNull);
      expect(await data.rawCount('report_answers'), 1);
    });

    test('S06-4 AC1: a blank\'s answer is stored trimmed, and the empty text '
        'is kept as blank on purpose', () async {
      await write(association, '  Hill Country WMA  ');
      expect((await rowOf(association))!.value, 'Hill Country WMA');
      await write(additional, '   ');
      expect((await rowOf(additional))!.value, '');
    });

    test('S06-4 AC1: a value brings back a deleted answer row; null leaves '
        'it deleted', () async {
      await insertAnswerRow(
        data.db,
        id: reportAnswerId(property.id, 2026, member),
        propertyId: property.id,
        fieldKey: member,
        value: 'no',
        deletedAt: reportRowTime,
      );
      await write(member, null);
      expect((await rowOf(member))!.deletedAt, isNotNull);
      await write(member, 'yes');
      final row = (await rowOf(member))!;
      expect((row.value, row.deletedAt), ('yes', null));
      expect(await data.rawCount('report_answers'), 1);
    });

    group('S06-4 AC2: refused as WriteRefused(invalid), writing nothing', () {
      Future<void> expectRefused(
        String key,
        String? value, {
        int year = 2026,
      }) async {
        await expectLater(
          write(key, value, year: year),
          throwsRefused(WriteRefusalReason.invalid),
          reason: '$key = $value',
        );
        expect(await data.rawCount('report_answers'), 0);
        expect(await data.rawCount('changes'), 0);
      }

      test('S06-4 AC2: a text over 200 and a longText over 2,000 '
          'user-perceived characters (an emoji counts one)', () async {
        await expectRefused(association, 'a' * 201);
        await expectRefused(association, '🦌' * 201);
        await expectRefused(additional, 'a' * 2001);
        await expectRefused(additional, '👩‍🌾' * 2001);
        await write(association, '🦌' * 200);
        await write(additional, '👩‍🌾' * 2000);
        expect(await data.rawCount('report_answers'), 2);
      });

      test('S06-4 AC2: a check value other than yes or no, and a choice '
          'value that isn\'t one of its options', () async {
        for (final value in ['Yes', 'true', ' no']) {
          await expectRefused(grubber, value);
          await expectRefused(member, value);
        }
        await expectRefused(member, 'maybe');
        await expectRefused(member, ' ');
        // A check box is never empty (Q228 (a)).
        await expectRefused(grubber, '');
      });

      test('S06-4 AC2, Q228 (a): an empty choice ("neither box, on purpose") '
          'is stored, and stays apart from "Use the app\'s value"', () async {
        await write(member, '');
        expect((await rowOf(member))!.value, '');
        await write(member, null);
        expect((await rowOf(member))!.value, isNull);
      });

      test('S06-4 AC2, Q228 (b): an item_for answer takes yes or no for a '
          'pair the form has, and is refused otherwise', () async {
        const key =
            'pwd888.item_for.riparian_wetland_management.'
            'habitat.riparian_management';
        await write(key, 'yes');
        await write(key, 'no');
        expect((await rowOf(key))!.value, 'no');
        await expectLater(
          write(key, 'habitat.riparian_management'),
          throwsRefused(WriteRefusalReason.invalid),
        );
        for (final other in [
          'pwd888.item_for.riparian_wetland_management.habitat.no_such_item',
          'pwd888.item_for.riparian_wetland_management.'
              'habitat.brush_management',
          'pwd888.item_for.riparian_wetland_management',
        ]) {
          await expectLater(
            write(other, 'yes'),
            throwsRefused(WriteRefusalReason.invalid),
            reason: other,
          );
          expect(await rowOf(other), isNull);
        }
      });

      test('S06-4 AC2: a key that isn\'t well formed, or one this build '
          'doesn\'t know', () async {
        for (final key in ['', '   ', 'pwd888..part3', 'PWD888.part3.member']) {
          await expectRefused(key, 'yes');
          await expectRefused(key, null);
        }
        await expectRefused('pwd888.part3.nothing', 'yes');
        await expectRefused('package.include_form', 'no');
      });

      test('S06-4 AC2: a year after today\'s', () async {
        await expectRefused(member, 'yes', year: 2027);
        await expectRefused(member, null, year: 2027);
      });

      test('S06-4 AC2: the year is judged on the local date: just after '
          'midnight on Jan 1, 2027 (still 2026 in UTC east of Greenwich), '
          '2027 is this year and 2028 is refused', () async {
        data.stamps.now = localMoment(2027, 1, 1, 0, 30);
        await write(member, 'yes', year: 2027);
        expect((await rowOf(member, 2027))!.value, 'yes');
        await expectLater(
          write(member, 'yes', year: 2028),
          throwsRefused(WriteRefusalReason.invalid),
        );
        expect(await data.rawCount('report_answers'), 1);
      });

      test('S06-4 AC2: an empty text or longText is accepted; '
          'package.document.<id> takes yes or no', () async {
        await write(association, '');
        await write(additional, '');
        final key = packageDocumentKey('3f2b9c1e-7a4d-4e8f-9b0a-1c2d3e4f5a6b');
        await write(key, 'yes');
        await write(key, 'no');
        expect((await rowOf(key))!.value, 'no');
        await expectLater(
          write(key, 'perhaps'),
          throwsRefused(WriteRefusalReason.invalid),
        );
        expect((await rowOf(key))!.value, 'no');
      });

      test('S06-4 AC2: one refused field refuses the whole save', () async {
        await expectLater(
          answers.saveAnswers(
            form,
            propertyId: property.id,
            year: 2026,
            opened: const {},
            values: {member: 'yes', association: 'a' * 201},
          ),
          throwsRefused(WriteRefusalReason.invalid),
        );
        expect(await data.rawCount('report_answers'), 0);
      });

      test('S06-4 AC2: a deleted property is refused as gone', () async {
        await data.writer.softDelete(
          data.db.properties,
          property.id,
          data.stamps.stamp,
        );
        await expectLater(
          write(member, 'yes'),
          throwsRefused(WriteRefusalReason.gone),
        );
        expect(await data.rawCount('report_answers'), 0);
      });
    });

    test('S06-4 AC3: an editor\'s save writes only the fields whose values '
        'differ from what it opened with', () async {
      await write(member, 'yes');
      await write(association, 'Hill Country WMA');
      final memberRow = (await rowOf(member))!;
      data.stamps.advance(const Duration(minutes: 5));
      await answers.saveAnswers(
        form,
        propertyId: property.id,
        year: 2026,
        opened: {member: 'yes', association: 'Hill Country WMA', grubber: null},
        values: {
          member: 'yes',
          association: 'Hill Country Wildlife Management Association',
          grubber: 'yes',
          additional: null,
        },
      );
      expect(await rowOf(member), memberRow);
      expect(
        (await rowOf(association))!.value,
        'Hill Country Wildlife Management Association',
      );
      expect((await rowOf(grubber))!.value, 'yes');
      expect(await rowOf(additional), isNull);
      expect(await changesOf(member), isEmpty);
    });

    test('S06-4 AC3: a field another write changed meanwhile, which the '
        'editor didn\'t touch, keeps that write\'s value', () async {
      await write(member, 'yes');
      await write(association, 'Hill Country WMA');
      // The editor opens with these; another write lands meanwhile.
      final opened = {member: 'yes', association: 'Hill Country WMA'};
      await write(member, 'no');
      await answers.saveAnswers(
        form,
        propertyId: property.id,
        year: 2026,
        opened: opened,
        values: {member: 'yes', association: 'Llano Basin WMA'},
      );
      expect((await rowOf(member))!.value, 'no');
      expect((await rowOf(association))!.value, 'Llano Basin WMA');
    });

    test('S06-4 AC3: a field changed back to what the editor opened with, or '
        'changed only by spaces around it, isn\'t written', () async {
      await write(association, 'Hill Country WMA');
      await write(association, 'Llano Basin WMA');
      final row = (await rowOf(association))!;
      await answers.saveAnswers(
        form,
        propertyId: property.id,
        year: 2026,
        opened: {association: ' Llano Basin WMA'},
        values: {association: 'Llano Basin WMA  '},
      );
      expect(await rowOf(association), row);
    });

    group('S06-4 AC4: a copied answer, edited or kept', () {
      Future<void> copied(String key, String value) => insertAnswerRow(
        data.db,
        id: reportAnswerId(property.id, 2026, key),
        propertyId: property.id,
        fieldKey: key,
        value: value,
        copiedFromYear: 2025,
      );

      test(
        'S06-4 AC4: editing it clears copied_from_year in the same write',
        () async {
          await copied(association, 'Hill Country WMA');
          await write(association, 'Llano Basin WMA');
          final row = (await rowOf(association))!;
          expect((row.value, row.copiedFromYear), ('Llano Basin WMA', null));
          expect(await changesOf(association), [
            ('value', '"Hill Country WMA"', '"Llano Basin WMA"'),
          ]);
          // One write: one stamp for both columns.
          expect(row.updatedAt, data.stamps.stamp.at);
        },
      );

      test(
        'S06-4 AC4: editing it in an editor\'s save clears the mark too',
        () async {
          await copied(member, 'yes');
          await answers.saveAnswers(
            form,
            propertyId: property.id,
            year: 2026,
            opened: {member: 'yes'},
            values: {member: 'no'},
          );
          final row = (await rowOf(member))!;
          expect((row.value, row.copiedFromYear), ('no', null));
        },
      );

      test('S06-4 AC4: "Use the app\'s value" on it clears the mark with the '
          'value', () async {
        await copied(member, 'yes');
        await write(member, null);
        final row = (await rowOf(member))!;
        expect((row.value, row.copiedFromYear), (null, null));
      });

      test('S06-4 AC4: "Keep" clears copied_from_year and keeps the value, '
          'with no history of the value', () async {
        await copied(association, 'Hill Country WMA');
        data.stamps.advance(const Duration(minutes: 5));
        await answers.keepAnswer(
          form,
          propertyId: property.id,
          year: 2026,
          fieldKey: association,
        );
        final row = (await rowOf(association))!;
        expect((row.value, row.copiedFromYear), ('Hill Country WMA', null));
        expect(row.updatedAt, data.stamps.stamp.at);
        expect(await changesOf(association), isEmpty);
        // Kept again: nothing to change.
        data.stamps.advance(const Duration(minutes: 5));
        await answers.keepAnswer(
          form,
          propertyId: property.id,
          year: 2026,
          fieldKey: association,
        );
        expect(await rowOf(association), row);
      });

      test('S06-4 AC4: writing the copied value itself is a "Keep"', () async {
        await copied(member, 'yes');
        await write(member, 'yes');
        final row = (await rowOf(member))!;
        expect((row.value, row.copiedFromYear), ('yes', null));
        expect(await changesOf(member), isEmpty);
      });

      test('S06-4 AC4: "Keep" with no row writes nothing, and is refused '
          'for an unknown key or a future year', () async {
        await answers.keepAnswer(
          form,
          propertyId: property.id,
          year: 2026,
          fieldKey: member,
        );
        expect(await rows(), isEmpty);
        await expectLater(
          answers.keepAnswer(
            form,
            propertyId: property.id,
            year: 2026,
            fieldKey: 'pwd888.nothing',
          ),
          throwsRefused(WriteRefusalReason.invalid),
        );
        await expectLater(
          answers.keepAnswer(
            form,
            propertyId: property.id,
            year: 2027,
            fieldKey: member,
          ),
          throwsRefused(WriteRefusalReason.invalid),
        );
      });
    });

    test('S06-4 AC6: each change of an answer\'s value is kept in changes '
        'with the earlier value', () async {
      await write(association, 'Hill Country WMA');
      await write(association, 'Llano Basin WMA');
      await write(association, '');
      await write(association, null);
      await write(association, 'Llano Basin WMA');
      expect(await changesOf(association), [
        ('value', '"Hill Country WMA"', '"Llano Basin WMA"'),
        ('value', '"Llano Basin WMA"', '""'),
        ('value', '""', null),
        ('value', null, '"Llano Basin WMA"'),
      ]);
      final changes = await (data.db.select(
        data.db.changes,
      )..where((c) => c.field.equals('value'))).get();
      expect(changes.map((c) => c.changedTable).toSet(), {'report_answers'});
      expect(changes.map((c) => c.propertyId).toSet(), {property.id});
    });
  });

  group('QA S06-4 (round 2)', () {
    test('QA S06-4 AC2 (round 2, D11): the validation is the repository\'s; '
        'the write path below it, where a change from another phone lands, '
        'stores a choice value and a text this build would refuse, and '
        'writeAnswer still refuses them', () async {
      const choice = 'pwd888.part3.member';
      const text = 'pwd888.part3.association_name';
      for (final (key, value) in [(choice, 'maybe'), (text, 'a' * 201)]) {
        await answers.writer.insert(
          data.db.reportAnswers,
          ReportAnswersCompanion(
            id: Value(reportAnswerId(property.id, 2026, key)),
            propertyId: Value(property.id),
            year: const Value(2026),
            fieldKey: Value(key),
            value: Value(value),
          ),
          data.stamps.stamp,
        );
      }
      expect(
        {
          for (final row in await answers.getYear(property.id, 2026))
            row.fieldKey: row.value,
        },
        {choice: 'maybe', text: 'a' * 201},
      );
      expect(readsAsAnswer(form, choice, 'maybe'), isFalse);
      expect(readsAsAnswer(form, text, 'a' * 201), isFalse);
      for (final (key, value) in [(choice, 'maybe'), (text, 'a' * 202)]) {
        await expectLater(
          answers.writeAnswer(
            form,
            propertyId: property.id,
            year: 2026,
            fieldKey: key,
            value: value,
          ),
          throwsRefused(WriteRefusalReason.invalid),
        );
      }
      expect(await data.rawCount('changes'), 0);
    });

    test('QA S06-4 AC2 (round 2): the ids this build makes are lowercase, so '
        'package.document.<id> is well formed for every document', () {
      for (var i = 0; i < 500; i++) {
        final key = packageDocumentKey(newId());
        expect(
          answerProblem(
            form,
            key: key,
            value: 'yes',
            year: 2026,
            today: DateTime.utc(2026, 6, 1),
          ),
          isNull,
          reason: key,
        );
      }
    });
  });
}
