// QA, Sprint 3 round 2a: S03-21 (one write path for shared tables, and the
// table registry). Probes the edges the criteria imply: bulk soft deletes
// with a clock that moves between reads (D3), a sink that fails part-way
// through a multi-row repository write, history rows as S02-5 wrote them
// through the repository, set-once columns on every table that has them,
// writes that change nothing, and advice-only cases that must still save
// through the repositories (NFR-15, D11).
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/completion_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/data/write/row_writer.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart'
    show PlanVersionStatus;
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';

import '../data_test_helpers.dart';

/// A sink that keeps what it is given and throws on the [failOn]th change.
class _CountingSink implements ChangeSink {
  final changes = <RowChange>[];
  int? failOn;

  @override
  Future<void> rowChanged(RowChange change) async {
    changes.add(change);
    if (failOn case final n? when changes.length >= n) {
      throw StateError('sink failed on change ${changes.length}');
    }
  }
}

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  /// A clock that moves 7 ms every time it is read, so a method that read
  /// it twice would stamp rows with different times.
  Clock tickingClock() {
    var t = DateTime.utc(2026, 3, 14, 9);
    return () => t = t.add(const Duration(milliseconds: 7));
  }

  Future<String> user() async => 'user-1';

  PracticeFields practice(
    String description, {
    Activity activity = Activity.habitatControl,
    List<int> years = const [],
    double? target,
  }) => PracticeFields(
    activity: activity,
    description: description,
    unit: PracticeUnit.acres,
    years: years,
    targetAmount: target,
  );

  group('QA S03-21 AC2 (D3): rows deleted together share one deleted_at', () {
    test('QA S03-21 AC2: discardDraft, deletePracticesUnder, unlinkAll and '
        'undoDone each give their rows one deleted_at, with a clock that '
        'moves between reads', () async {
      final clock = tickingClock();
      final plans = PlanRepository(data.db, clock: clock, currentUserId: user);
      final links = PlanDocumentRepository(
        data.db,
        clock: clock,
        currentUserId: user,
      );
      final property = await data.property();

      // discardDraft: the draft and its three practices.
      final draft = await plans.getOrCreateDraft(property.id);
      for (final d in ['One', 'Two', 'Three']) {
        await plans.addPractice(draft.id, practice(d));
      }
      await plans.discardDraft(draft.id);
      final discarded = await data.db
          .customSelect(
            'SELECT DISTINCT deleted_at AS d FROM planned_practices '
            'WHERE plan_version_id = ? UNION '
            'SELECT deleted_at FROM plan_versions WHERE id = ?',
            variables: [Variable(draft.id), Variable(draft.id)],
          )
          .get();
      expect(discarded, hasLength(1));
      expect(discarded.single.read<String?>('d'), isNotNull);

      // deletePracticesUnder: three practices under one activity.
      final second = await plans.getOrCreateDraft(property.id);
      for (final d in ['A', 'B', 'C']) {
        await plans.addPractice(second.id, practice(d));
      }
      expect(
        await plans.deletePracticesUnder(second.id, Activity.habitatControl),
        3,
      );
      final under = await data.db
          .customSelect(
            'SELECT DISTINCT deleted_at AS d FROM planned_practices '
            'WHERE plan_version_id = ?',
            variables: [Variable(second.id)],
          )
          .get();
      expect(under, hasLength(1));

      // unlinkAll: three file links.
      final ids = <String>[];
      for (final name in ['a.pdf', 'b.pdf', 'c.pdf']) {
        final document = await data.documents.add(
          propertyId: property.id,
          kind: DocumentKind.planSource,
          fileName: name,
          localPath: 'documents/$name',
        );
        ids.add(document.id);
      }
      await links.link(second.id, ids);
      expect(await links.unlinkAll(second.id), ids);
      final unlinked = await data.db
          .customSelect(
            'SELECT DISTINCT deleted_at AS d FROM plan_documents '
            'WHERE plan_version_id = ?',
            variables: [Variable(second.id)],
          )
          .get();
      expect(unlinked, hasLength(1));

      // undoDone: two marks for the same practice and year (as two phones
      // could make them), removed together.
      final completions = CompletionRepository(
        data.db,
        clock: clock,
        currentUserId: user,
      );
      for (var i = 0; i < 2; i++) {
        await data.writer.insert(
          data.db.practiceCompletions,
          PracticeCompletionsCompanion(
            propertyId: Value(property.id),
            practiceKey: const Value('key'),
            year: const Value(2026),
          ),
          data.stamps.stamp,
        );
      }
      await completions.undoDone(property.id, 'key', 2026);
      final marks = await data.db
          .customSelect(
            'SELECT DISTINCT deleted_at AS d FROM practice_completions',
          )
          .get();
      expect(marks, hasLength(1));
      expect(marks.single.read<String?>('d'), isNotNull);
    });
  });

  group('QA S03-21 AC2: the sink runs inside the repository transaction', () {
    test(
      'QA S03-21 AC2: a sink that fails on the third change of '
      'discardDraft leaves the draft and all its practices as they were',
      () async {
        final sink = _CountingSink();
        final plans = PlanRepository(
          data.db,
          clock: data.stamps.clock,
          currentUserId: data.stamps.currentUserId,
          changeSink: sink,
        );
        final property = await data.property();
        final draft = await plans.getOrCreateDraft(property.id);
        for (final d in ['One', 'Two', 'Three']) {
          await plans.addPractice(draft.id, practice(d));
        }
        sink
          ..changes.clear()
          ..failOn = 3;

        await expectLater(plans.discardDraft(draft.id), throwsStateError);

        expect(sink.changes, hasLength(3));
        expect(
          await data.rawCount('planned_practices', 'deleted_at IS NULL'),
          3,
        );
        expect(await data.rawCount('plan_versions', 'deleted_at IS NULL'), 1);
      },
    );

    test('QA S03-21 AC2: a sink that fails during an entry update leaves '
        'the entry and its history unwritten', () async {
      final sink = _CountingSink();
      final entries = LogEntryRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      );
      final property = await data.property();
      final added = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: 'key',
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 3, 1),
          amount: 5,
          unit: PracticeUnit.acres,
        ),
      );
      sink.failOn = 1;
      await expectLater(
        entries.update(
          added.id,
          EntryFields(
            propertyId: property.id,
            practiceKey: 'key',
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 3, 1),
            amount: 6,
            unit: PracticeUnit.acres,
          ),
        ),
        throwsStateError,
      );
      expect(await data.entries.getEntry(added.id), added);
      expect(await data.rawCount('changes'), 0);
    });
  });

  group('QA S03-21 AC3: history through the repository, as S02-5 wrote it', () {
    test('QA S03-21 AC3: LogEntryRepository.update with every editable field '
        'changed (valid values) records one changes row per field with its '
        'column name and JSON value, and none for plan_version_id', () async {
      final property = await data.property();
      final added = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: 'key-1',
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 2, 1),
          amount: 12.5,
          unit: PracticeUnit.acres,
          hours: 3.25,
          costCents: 125000,
          performedBy: 'Pat',
          notes: 'First',
        ),
      );
      // A plan from 2026 makes plan_version_id change too (derived).
      final version = await data.activePlan(property.id);
      data.stamps
        ..advance(const Duration(hours: 1))
        ..user = 'user-2';

      final updated = await data.entries.update(
        added.id,
        EntryFields(
          propertyId: property.id,
          activity: Activity.supplementalWater,
          startDate: DateTime.utc(2026, 2, 3),
          endDate: DateTime.utc(2026, 2, 9),
          amount: 300,
          unit: PracticeUnit.gallons,
          description: 'Filled the "big" trough',
          hours: 0.5,
          costCents: 0,
          notes: null,
        ),
      );
      expect(updated.planVersionId, version.id);
      expect(updated.updatedBy, 'user-2');

      final rows = await ChangeRecorder(data.db)
          .changesFor(logEntriesTable, added.id);
      expect(
        {for (final r in rows) r.field: (r.oldValue, r.newValue)},
        {
          'practice_key': ('"key-1"', null),
          'activity': ('"habitatControl"', '"supplementalWater"'),
          'start_date': ('"2026-02-01"', '"2026-02-03"'),
          'end_date': ('"2026-02-01"', '"2026-02-09"'),
          'amount': ('12.5', '300.0'),
          'unit': ('"acres"', '"gallons"'),
          'description': (null, r'"Filled the \"big\" trough"'),
          'hours': ('3.25', '0.5'),
          'cost_cents': ('125000', '0'),
          'performed_by': ('"Pat"', null),
          'notes': ('"First"', null),
        },
      );
      for (final r in rows) {
        expect(r.createdBy, 'user-2');
        expect(r.createdAt, stampTime(data.stamps.now));
      }
    });

    test('QA S03-21 AC3: a delete and its Undo record deleted_at as an '
        'ISO-8601 UTC string with milliseconds, then SQL NULL', () async {
      final property = await data.property();
      final added = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: 'key',
          activity: Activity.census,
          startDate: DateTime.utc(2026, 3, 1),
        ),
      );
      data.stamps.advance(const Duration(minutes: 5));
      final deletion = (await data.entries.softDelete(added.id))!;
      data.stamps.advance(const Duration(minutes: 5));
      expect(await data.entries.restore(deletion), isTrue);

      final rows = await ChangeRecorder(data.db)
          .changesFor(logEntriesTable, added.id);
      expect([for (final r in rows) r.field], ['deleted_at', 'deleted_at']);
      final iso = jsonEncode(stampTime(deletion.deletedAt).toIso8601String());
      expect(iso, '"2026-03-14T10:35:15.123Z"');
      expect((rows[0].oldValue, rows[0].newValue), (null, iso));
      expect((rows[1].oldValue, rows[1].newValue), (iso, null));
    });
  });

  group('QA S03-21 AC4: advice is never checked below the screens', () {
    test(
      'QA S03-21 AC4: a plan with no activities is saved by activateDraft',
      () async {
        final property = await data.property();
        final draft = await data.plans.getOrCreateDraft(property.id);
        await data.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            startYear: Value(2026),
            activities: Value([]),
          ),
        );
        final saved = await data.plans.activateDraft(draft.id);
        expect(saved.status, PlanVersionStatus.active);
        expect(saved.activities, isEmpty);
      },
    );

    test('QA S03-21 AC4: a plan with a ticked activity that has no practice, '
        'and fewer than 4 activities, is saved', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.habitatControl, Activity.census]),
        ),
      );
      await data.plans.addPractice(draft.id, practice('Brush'));
      final saved = await data.plans.activateDraft(draft.id);
      expect(saved.status, PlanVersionStatus.active);
    });

    test('QA S03-21 AC4: a planned entry dated in a year outside the plan\'s '
        'years, and before any plan, is saved', () async {
      final property = await data.property();
      final version = await data.activePlan(property.id, startYear: 2026);
      final key = (await data.plans.getPractices(version.id))
          .single
          .practiceKey;
      final draft = await data.plans.startEdit(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(endYear: Value(2026)),
      );
      await data.plans.saveEdit(draft.id);

      // 2025 is before the plan (2026 to 2026).
      final saved = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: key,
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2025, 6, 1),
          amount: 4,
          unit: PracticeUnit.acres,
        ),
      );
      expect(saved.planVersionId, isNull);
      expect(saved.practiceKey, key);
    });

    test('QA S03-21 AC4: a practice limited to years outside the plan\'s, and '
        'a target over the property\'s total acres, is saved', () async {
      final property = await data.properties.create(
        const PropertyFields(name: 'Small Ranch', totalAcres: 10),
      );
      final draft = await data.plans.getOrCreateDraft(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          endYear: Value(2027),
        ),
      );
      final added = await data.plans.addPractice(
        draft.id,
        practice('Brush', years: const [2031, 2032], target: 500),
      );
      expect(added.years, [2031, 2032]);
      expect(added.targetAmount, 500);
      final updated = await data.plans.updatePractice(
        added.id,
        practice('Brush', years: const [1999], target: 900),
      );
      expect(updated.years, [1999]);
      await data.plans.activateDraft(draft.id);
    });

    test('QA S03-21 AC4: boundary values the forms accept are accepted: an '
        'entry dated today, a cost of 0, unplanned work with no amount and '
        'no unit', () async {
      final property = await data.property();
      final saved = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 3, 14),
          endDate: DateTime.utc(2026, 3, 14),
          costCents: 0,
          description: 'Spotlight count',
        ),
      );
      expect(saved.costCents, 0);
      expect(saved.unit, isNull);
    });
  });

  group('QA S03-21 AC6: set-once and derived columns on every table', () {
    test('QA S03-21 AC6: changing property_id on documents, plan_versions, '
        'practice_completions and reminders, or created_at on a property, '
        'throws a StateError and writes nothing', () async {
      final sink = _CountingSink();
      final writer = RowWriter(data.db, sink: sink);
      final property = await data.property();
      final other = await data.property('Other Ranch');
      final document = await data.documents.add(
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: 'documents/plan.pdf',
      );
      final version = await data.activePlan(property.id);
      final mark = await data.completions.markDone(property.id, 'k', 2026);
      final reminder =
          await ReminderRepository(
            data.db,
            clock: data.stamps.clock,
            currentUserId: data.stamps.currentUserId,
          ).add(
            ReminderFields(
              propertyId: property.id,
              ruleKind: ReminderRuleKind.monthly,
              dayOfMonth: 1,
              timeOfDay: 420,
              title: 'Check water',
            ),
          );
      final before = await data.db
          .customSelect(
            'SELECT (SELECT group_concat(updated_at) FROM documents) || '
            '(SELECT group_concat(updated_at) FROM plan_versions) || '
            '(SELECT group_concat(updated_at) FROM practice_completions) || '
            '(SELECT group_concat(updated_at) FROM reminders) || '
            '(SELECT group_concat(created_at) FROM properties) AS s',
          )
          .getSingle();

      final later = (at: DateTime.utc(2026, 3, 20), by: 'user-2');
      await expectLater(
        writer.update(
          data.db.documents,
          document.id,
          DocumentsCompanion(
            fileName: const Value('Renamed.pdf'),
            propertyId: Value(other.id),
          ),
          later,
        ),
        throwsStateError,
      );
      await expectLater(
        writer.update(
          data.db.planVersions,
          version.id,
          PlanVersionsCompanion(
            preparer: const Value('Someone'),
            propertyId: Value(other.id),
          ),
          later,
        ),
        throwsStateError,
      );
      await expectLater(
        writer.update(
          data.db.practiceCompletions,
          mark.id,
          PracticeCompletionsCompanion(
            year: const Value(2027),
            propertyId: Value(other.id),
          ),
          later,
        ),
        throwsStateError,
      );
      await expectLater(
        writer.update(
          data.db.reminders,
          reminder.id,
          RemindersCompanion(
            title: const Value('Other'),
            propertyId: Value(other.id),
          ),
          later,
        ),
        throwsStateError,
      );
      await expectLater(
        writer.update(
          data.db.properties,
          property.id,
          PropertiesCompanion(
            name: const Value('X Ranch'),
            createdAt: Value(DateTime.utc(2020)),
          ),
          later,
        ),
        throwsStateError,
      );

      final after = await data.db
          .customSelect(
            'SELECT (SELECT group_concat(updated_at) FROM documents) || '
            '(SELECT group_concat(updated_at) FROM plan_versions) || '
            '(SELECT group_concat(updated_at) FROM practice_completions) || '
            '(SELECT group_concat(updated_at) FROM reminders) || '
            '(SELECT group_concat(created_at) FROM properties) AS s',
          )
          .getSingle();
      expect(after.read<String>('s'), before.read<String>('s'));
      expect((await data.documents.getById(document.id))!.fileName, 'Plan.pdf');
      expect(sink.changes, isEmpty);
    });

    test('QA S03-21 AC6: setDerived refuses set-once and shared columns, and '
        'returns null for a missing row', () async {
      final writer = RowWriter(data.db, sink: _CountingSink());
      final property = await data.property();
      final version = await data.activePlan(property.id);
      for (final values in [
        PlanVersionsCompanion(propertyId: Value(property.id)),
        const PlanVersionsCompanion(preparer: Value('X')),
        PlanVersionsCompanion(updatedAt: Value(DateTime.utc(2027))),
      ]) {
        await expectLater(
          writer.setDerived(data.db.planVersions, version.id, values),
          throwsArgumentError,
          reason: '$values',
        );
      }
      expect(
        await writer.setDerived(
          data.db.planVersions,
          newId(),
          const PlanVersionsCompanion(versionNumber: Value(9)),
        ),
        isNull,
      );
      // Rows with list columns don't compare with ==, so compare their text.
      expect('${await data.plans.getVersion(version.id)}', '$version');
    });

    test('QA S03-21 AC6: a property\'s district columns (derived) change '
        'without stamping it or reaching the sink', () async {
      final sink = _CountingSink();
      final writer = RowWriter(data.db, sink: sink);
      final property = await data.property();
      final moved = await writer.update(
        data.db.properties,
        property.id,
        const PropertiesCompanion(
          appraisalDistrict: Value('Llano CAD'),
          appraisalDistrictPhone: Value('(325) 247-3065'),
        ),
        (at: DateTime.utc(2026, 4), by: 'user-2'),
      );
      expect(moved!.appraisalDistrict, 'Llano CAD');
      expect(moved.updatedAt, property.updatedAt);
      expect(moved.updatedBy, property.updatedBy);
      expect(sink.changes, isEmpty);
    });
  });

  group('QA S03-21 AC5: writes that change nothing', () {
    test(
      'QA S03-21 AC5: marking done twice, moving a file to its own place, '
      'and a time that differs only below the millisecond write nothing',
      () async {
        final sink = _CountingSink();
        final completions = CompletionRepository(
          data.db,
          clock: data.stamps.clock,
          currentUserId: data.stamps.currentUserId,
          changeSink: sink,
        );
        final links = PlanDocumentRepository(
          data.db,
          clock: data.stamps.clock,
          currentUserId: data.stamps.currentUserId,
          changeSink: sink,
        );
        final property = await data.property();
        final mark = await completions.markDone(property.id, 'k', 2026);
        final draft = await data.plans.getOrCreateDraft(property.id);
        final ids = <String>[];
        for (final name in ['a.pdf', 'b.pdf']) {
          ids.add(
            (await data.documents.add(
              propertyId: property.id,
              kind: DocumentKind.planSource,
              fileName: name,
              localPath: 'documents/$name',
            )).id,
          );
        }
        await links.link(draft.id, ids);
        final linked = await links.linksFor(draft.id);
        sink.changes.clear();
        data.stamps
          ..advance(const Duration(days: 1))
          ..user = 'user-2';

        expect(await completions.markDone(property.id, 'k', 2026), mark);
        await links.move(draft.id, ids.first, 1);
        await links.move(draft.id, ids.last, 2);
        expect(await links.linksFor(draft.id), linked);

        final deleted = await data.writer.softDelete(
          data.db.reminders,
          newId(),
          data.stamps.stamp,
        );
        expect(deleted, isNull);

        // The stored deleted_at is to the millisecond; a value with extra
        // microseconds is the same instant as stored.
        final entry = await data.entries.add(
          EntryFields(
            propertyId: property.id,
            practiceKey: 'k',
            activity: Activity.census,
            startDate: DateTime.utc(2026, 3, 1),
          ),
        );
        final deletion = (await data.entries.softDelete(entry.id))!;
        final stored = (await (data.db.select(
          data.db.logEntries,
        )..where((e) => e.id.equals(entry.id))).getSingle());
        final same = await RowWriter(data.db, sink: sink).update(
          data.db.logEntries,
          entry.id,
          LogEntriesCompanion(
            deletedAt: Value(
              deletion.deletedAt.add(const Duration(microseconds: 999)),
            ),
          ),
          (at: DateTime.utc(2026, 5), by: 'user-3'),
        );
        expect(same!.updatedAt, stored.updatedAt);
        expect(same.updatedBy, stored.updatedBy);
        expect(sink.changes, isEmpty);
      },
    );
  });
}
