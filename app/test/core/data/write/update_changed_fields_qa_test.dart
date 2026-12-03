// QA, Sprint 3 round 6b: S03-31 AC8 and AC9 probes. A stored bad value
// never blocks a change to another field; a changed bad value still
// blocks; the rule groups run as one; list items are checked only when
// new; `create`, `add` and `addPractice` still check everything; and
// RowWriter's stamping is unchanged by the shared comparison.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/data/write/row_writer.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';

import '../data_test_helpers.dart';

Matcher refuses(String name) =>
    throwsA(isA<ArgumentError>().having((e) => e.name, 'name', name));

const _overTotal = "Wildlife acres can't be more than total acres";

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  Future<List<Map<String, Object?>>> rawRows(String table) async => [
    for (final row
        in await data.db.customSelect('SELECT * FROM $table ORDER BY id').get())
      Map.of(row.data),
  ];

  Future<Property> storedProperty({
    String name = 'Home Ranch',
    double? totalAcres,
    double? wildlifeAcres,
    List<String> accountNumbers = const [],
    List<String> owners = const [],
  }) async => data.writer.insert(
    data.db.properties,
    PropertiesCompanion(
      name: Value(name),
      totalAcres: Value(totalAcres),
      wildlifeAcres: Value(wildlifeAcres),
      accountNumbers: Value(accountNumbers),
      owners: Value(owners),
    ),
    data.stamps.stamp,
  );

  group('QA S03-31 AC8: properties', () {
    test('QA S03-31 AC8: stored wildlife acres over total and a 101-character '
        'name: changing only wildlife acres runs the acreage group (still over '
        'is refused; under total saves, keeping the name)', () async {
      final over = await storedProperty(
        name: 'N' * 101,
        totalAcres: 100,
        wildlifeAcres: 150,
      );
      final before = await rawRows('properties');
      await expectLater(
        data.properties.update(
          over.id,
          PropertyFields.of(over).copyWith(wildlifeAcres: 140.0),
        ),
        throwsA(
          isA<ArgumentError>()
              .having((e) => e.name, 'name', 'wildlifeAcres')
              .having((e) => e.message, 'message', _overTotal),
        ),
      );
      expect(await rawRows('properties'), before);
      final saved = await data.properties.update(
        over.id,
        PropertyFields.of(over).copyWith(wildlifeAcres: 90.0),
      );
      expect(saved.wildlifeAcres, 90);
      expect(saved.name, 'N' * 101);
    });

    test('QA S03-31 AC8: a stored acreage with 3 decimals (breaks "at most 2 '
        'decimals") is kept when the name changes, and refused when total '
        'acres changes to another 3-decimal value', () async {
      final odd = await storedProperty(totalAcres: 100.125);
      final renamed = await data.properties.update(
        odd.id,
        PropertyFields.of(odd).copyWith(name: 'Renamed'),
      );
      expect(renamed.totalAcres, 100.125);
      await expectLater(
        data.properties.update(
          odd.id,
          PropertyFields.of(renamed).copyWith(totalAcres: 100.375),
        ),
        refuses('totalAcres'),
      );
    });

    test('QA S03-31 AC8: account numbers: reordering or removing stored '
        'items checks nothing; a stored bad item with its case changed is new '
        'and refused; a new item repeating a stored one is refused', () async {
      // Since S03-29 (AC24) accounts are rows written by setAccounts, which
      // follows the same rule.
      final stored = await storedProperty();
      final [r1, r2] = [
        for (final row in await data.seedAccounts(stored.id, ['R#1', 'R2']))
          AccountFields.of(row),
      ];
      await data.accounts.setAccounts(stored.id, [r2, r1]);
      final reordered = (await data.properties.getById(stored.id))!;
      expect(reordered.accountNumbers, ['R2', 'R#1']);
      await expectLater(
        data.accounts.setAccounts(stored.id, [
          r2,
          AccountFields(id: r1.id, number: 'r#1'),
        ]),
        refuses('number'),
      );
      await expectLater(
        data.accounts.setAccounts(stored.id, [
          r2,
          r1,
          const AccountFields(number: 'r 2'),
        ]),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            'This account number is already listed',
          ),
        ),
      );
      await data.accounts.setAccounts(stored.id, [r2]);
      final removed = (await data.properties.getById(stored.id))!;
      expect(removed.accountNumbers, ['R2']);
    });

    test('QA S03-31 AC8: an update that brings back every stored value, bad '
        'ones too, writes nothing and doesn\'t stamp', () async {
      final stored = await storedProperty(
        name: 'N' * 101,
        totalAcres: 100,
        wildlifeAcres: 150,
        accountNumbers: ['R#1', 'r#1'],
        owners: ['O' * 101],
      );
      data.stamps.advance(const Duration(hours: 1));
      final before = await rawRows('properties');
      final changesBefore = await data.rawCount('changes');
      final same = await data.properties.update(
        stored.id,
        PropertyFields.of(stored),
      );
      expect(same.updatedAt, stored.updatedAt);
      expect(await rawRows('properties'), before);
      expect(await data.rawCount('changes'), changesBefore);
    });
  });

  group('QA S03-31 AC9: entries', () {
    late Property property;

    setUp(() async => property = await data.property());

    Future<LogEntry> storedEntry({
      String? practiceKey,
      String? description,
      double? amount,
      PracticeUnit? unit,
      String? notes,
    }) => data.writer.insert(
      data.db.logEntries,
      LogEntriesCompanion(
        propertyId: Value(property.id),
        practiceKey: Value(practiceKey),
        activity: const Value(Activity.erosionControl),
        startDate: Value(DateTime.utc(2026, 3, 1)),
        endDate: Value(DateTime.utc(2026, 3, 1)),
        description: Value(description),
        amount: Value(amount),
        unit: Value(unit),
        notes: Value(notes),
      ),
      data.stamps.stamp,
    );

    EntryFields fieldsOf(
      LogEntry e, {
      String? practiceKey,
      bool unplanned = false,
      double? amount,
      String? notes,
      double? hours,
    }) => EntryFields(
      propertyId: e.propertyId,
      activity: e.activity,
      startDate: e.startDate,
      endDate: e.endDate,
      practiceKey: unplanned ? null : (practiceKey ?? e.practiceKey),
      amount: amount ?? e.amount,
      unit: e.unit,
      description: e.description,
      hours: hours ?? e.hours,
      costCents: e.costCents,
      performedBy: e.performedBy,
      notes: notes ?? e.notes,
    );

    test('QA S03-31 AC9: unplanned work stored with no "What was done" saves '
        'a change to its hours; a planned entry made unplanned with no '
        '"What was done" is refused (the rule reads practice_key)', () async {
      final unplanned = await storedEntry();
      final saved = await data.entries.update(
        unplanned.id,
        fieldsOf(unplanned, hours: 3),
      );
      expect(saved.hours, 3);

      final planned = await storedEntry(practiceKey: 'key-1');
      await expectLater(
        data.entries.update(planned.id, fieldsOf(planned, unplanned: true)),
        refuses('whatWasDone'),
      );
    });

    test('QA S03-31 AC9: unplanned work stored with an amount and no unit '
        'saves a notes change; changing the amount runs the unit rule, which '
        'reads it', () async {
      final stored = await storedEntry(description: 'Water bars', amount: 3);
      final saved = await data.entries.update(
        stored.id,
        fieldsOf(stored, notes: 'Done'),
      );
      expect(saved.notes, 'Done');
      await expectLater(
        data.entries.update(stored.id, fieldsOf(saved, amount: 4)),
        refuses('unit'),
      );
    });

    test('QA S03-31 AC9: notes stored over 2,000 characters are kept when the '
        'hours change, and refused when the notes change to another long '
        'text', () async {
      final stored = await storedEntry(practiceKey: 'key-1', notes: 'n' * 2001);
      final saved = await data.entries.update(
        stored.id,
        fieldsOf(stored, hours: 2),
      );
      expect(saved.notes, 'n' * 2001);
      final before = await rawRows('log_entries');
      await expectLater(
        data.entries.update(stored.id, fieldsOf(saved, notes: 'm' * 2001)),
        refuses('notes'),
      );
      expect(await rawRows('log_entries'), before);
    });

    test('QA S03-31 AC9: add checks every rule (notes over 2,000 '
        'characters)', () async {
      await expectLater(
        data.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.erosionControl,
            practiceKey: 'key-1',
            startDate: DateTime.utc(2026, 3, 1),
            notes: 'n' * 2001,
          ),
        ),
        refuses('notes'),
      );
      expect(await data.rawCount('log_entries'), 0);
    });
  });

  group('QA S03-31 AC9: practices and reminders', () {
    late Property property;

    setUp(() async => property = await data.property());

    test('QA S03-31 AC9: a practice stored with a long location and a target '
        'of 0 saves a description change; a changed location or target is '
        'checked; addPractice checks everything', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      final stored = await data.writer.insert(
        data.db.plannedPractices,
        PlannedPracticesCompanion(
          planVersionId: Value(draft.id),
          practiceKey: const Value('key-1'),
          activity: const Value(Activity.habitatControl),
          description: const Value('Brush'),
          unit: const Value(PracticeUnit.acres),
          targetAmount: const Value(0),
          location: Value('L' * 201),
          windowStartMonth: const Value(1),
          windowEndMonth: const Value(12),
          frequencyKind: const Value(FrequencyKind.once),
          sortOrder: const Value(0),
        ),
        data.stamps.stamp,
      );
      PracticeFields fields({
        String description = 'Brush',
        double? target = 0,
        String? location,
      }) => PracticeFields(
        activity: Activity.habitatControl,
        description: description,
        unit: PracticeUnit.acres,
        targetAmount: target,
        location: location ?? 'L' * 201,
      );
      final saved = await data.plans.updatePractice(
        stored.id,
        fields(description: 'Brush management'),
      );
      expect(saved.description, 'Brush management');
      expect(saved.location, 'L' * 201);
      await expectLater(
        data.plans.updatePractice(
          stored.id,
          fields(description: 'Brush management', location: 'M' * 201),
        ),
        refuses('location'),
      );
      await expectLater(
        data.plans.updatePractice(
          stored.id,
          fields(description: 'Brush management', target: -1),
        ),
        refuses('targetAmount'),
      );
      await expectLater(
        data.plans.addPractice(draft.id, fields(location: 'L' * 201)),
        refuses('targetAmount'),
      );
    });

    test('QA S03-31 AC9: a monthly reminder stored with weekdays ("weekly only") saves a title '
        'change; the rule group (kind, weekdays, day) runs when the kind '
        'changes, and a fixed rule saves', () async {
      final reminders = ReminderRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      );
      final stored = await data.writer.insert(
        data.db.reminders,
        RemindersCompanion(
          propertyId: Value(property.id),
          ownerId: const Value('user-1'),
          title: const Value('Check feeders'),
          ruleKind: const Value(ReminderRuleKind.monthly),
          dayOfMonth: const Value(15),
          weekdays: const Value([3]),
          timeOfDay: const Value(420),
        ),
        data.stamps.stamp,
      );
      final saved = await reminders.update(
        stored.id,
        ReminderFields(
          propertyId: property.id,
          ruleKind: ReminderRuleKind.monthly,
          dayOfMonth: 15,
          weekdays: const [3],
          title: 'Check the feeders',
          timeOfDay: 420,
        ),
      );
      expect(saved.title, 'Check the feeders');
      await expectLater(
        reminders.update(
          stored.id,
          ReminderFields(
            propertyId: property.id,
            ruleKind: ReminderRuleKind.monthly,
            dayOfMonth: 16,
            weekdays: const [3],
            title: 'Check the feeders',
            timeOfDay: 420,
          ),
        ),
        refuses('weekdays'),
      );
      final weekly = await reminders.update(
        stored.id,
        ReminderFields(
          propertyId: property.id,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1],
          title: 'Check the feeders',
          timeOfDay: 420,
        ),
      );
      expect(weekly.ruleKind, ReminderRuleKind.weekly);
      expect(weekly.dayOfMonth, isNull);
    });
  });

  group('QA S03-31: S03-21\'s write path is unchanged', () {
    test('QA S03-31: for each update, changedColumns names exactly the '
        'columns the writer then reports (before and after) and stamps for; '
        'when it is empty, nothing is written or stamped', () async {
      final sink = _RecordingSink();
      final writer = RowWriter(data.db, sink: sink);
      final stored = await storedProperty(
        name: 'N' * 101,
        totalAcres: 100,
        accountNumbers: ['R#1'],
      );
      final cases = <PropertiesCompanion>[
        const PropertiesCompanion(totalAcres: Value(100.0)),
        const PropertiesCompanion(totalAcres: Value(120.0)),
        // Since S03-29 (AC6, AC24) `owners` and `account_numbers` are
        // derived, written without a stamp or a report; two shared columns
        // take their place here.
        const PropertiesCompanion(
          locationDescription: Value('Near Llano'),
          legalDescription: Value('Abstract 123'),
        ),
        PropertiesCompanion(
          name: Value('N' * 101),
          county: const Value('Llano County'),
          wildlifeAcres: const Value(null),
        ),
        const PropertiesCompanion(reportDueMonth: Value(null)),
      ];
      var at = 1;
      for (final values in cases) {
        data.stamps.advance(const Duration(minutes: 1));
        final changed = await writer.changedColumns(
          data.db.properties,
          stored.id,
          values,
        );
        final rowBefore = await rawRows('properties');
        sink.changes.clear();
        final updated = await writer.update(
          data.db.properties,
          stored.id,
          values,
          data.stamps.stamp,
        );
        if (changed!.isEmpty) {
          expect(sink.changes, isEmpty, reason: 'case $at');
          expect(await rawRows('properties'), rowBefore, reason: 'case $at');
        } else {
          final change = sink.changes.single;
          expect(change.after.keys.toSet(), changed, reason: 'case $at');
          expect(change.before.keys.toSet(), changed, reason: 'case $at');
          expect(
            updated!.updatedAt.millisecondsSinceEpoch,
            stampTime(data.stamps.now).millisecondsSinceEpoch,
            reason: 'case $at',
          );
        }
        at++;
      }
      expect(
        await writer.changedColumns(data.db.properties, 'missing', cases.first),
        isNull,
      );
    });
  });
}
