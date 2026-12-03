// S03-31 AC8 to AC10: a repository's `update` runs only the blocking rules
// that read a field whose value differs from the stored row (O18, D11), as
// RowWriter compares them; `create` and `add` run every rule.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';

import '../data_test_helpers.dart';

/// Throws an [ArgumentError] naming [name] with [message].
Matcher refuses(String name, String message) => throwsA(
  isA<ArgumentError>()
      .having((e) => e.name, 'name', name)
      .having((e) => e.message, 'message', message),
);

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

const _tooLong = 'Use 100 characters or fewer';
const _accountShape =
    'Use only letters, numbers, spaces, hyphens, periods and slashes';
const _overTotal = "Wildlife acres can't be more than total acres";

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  /// Every row of [table] as raw SQL sees it.
  Future<List<Map<String, Object?>>> rawRows(String table) async => [
    for (final row
        in await data.db.customSelect('SELECT * FROM $table ORDER BY id').get())
      Map.of(row.data),
  ];

  /// A property stored below the repository's checks, as a restore or an
  /// earlier version could leave it. Since S03-29 its [accountNumbers] and
  /// [owners] are rows, also written below the checks, and the lists on
  /// the property are derived from them.
  Future<Property> storedProperty({
    String name = 'Home Ranch',
    double? totalAcres,
    double? wildlifeAcres,
    List<String> accountNumbers = const [],
    List<String> owners = const [],
  }) async {
    final property = await data.writer.insert(
      data.db.properties,
      PropertiesCompanion(
        name: Value(name),
        totalAcres: Value(totalAcres),
        wildlifeAcres: Value(wildlifeAcres),
      ),
      data.stamps.stamp,
    );
    for (final (i, number) in accountNumbers.indexed) {
      await data.writer.insert(
        data.db.appraisalAccounts,
        AppraisalAccountsCompanion(
          propertyId: Value(property.id),
          position: Value(i + 1),
          accountNumber: Value(number),
        ),
        data.stamps.stamp,
      );
    }
    for (final (i, owner) in owners.indexed) {
      await data.writer.insert(
        data.db.propertyOwners,
        PropertyOwnersCompanion(
          propertyId: Value(property.id),
          position: Value(i + 1),
          name: Value(owner),
        ),
        data.stamps.stamp,
      );
    }
    await data.accounts.deriveAccountNumbers(property.id);
    await data.owners.deriveOwners(property.id);
    return (await data.properties.getById(property.id))!;
  }

  /// The accounts [propertyId] has, as AccountFields with their ids.
  Future<List<AccountFields>> accountsOf(String propertyId) async => [
    for (final row in await data.accounts.getForProperty(propertyId))
      AccountFields.of(row),
  ];

  /// The owners [propertyId] has, as OwnerFields with their ids.
  Future<List<OwnerFields>> ownersOf(String propertyId) async => [
    for (final row in await data.owners.getForProperty(propertyId))
      OwnerFields.of(row),
  ];

  group('S03-31 AC8: RowWriter.changedColumns', () {
    test('S03-31 AC8: changedColumns names the columns whose value differs, '
        'as update compares them, and writes nothing', () async {
      final property = await data.property();
      // Since S03-29 `owners` is derived, so the shared column that changes
      // with total acres is Location.
      const values = PropertiesCompanion(
        name: Value('Home Ranch'),
        totalAcres: Value(120),
        accountNumbers: Value([]),
        locationDescription: Value('Near Llano'),
      );
      final before = await rawRows('properties');
      expect(
        await data.writer.changedColumns(
          data.db.properties,
          property.id,
          values,
        ),
        {'total_acres', 'location_description'},
      );
      expect(await rawRows('properties'), before);
      expect(await rawRows('changes'), isEmpty);

      // The same columns are the ones update writes and reports.
      final sink = _RecordingSink();
      await PropertyRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      ).update(
        property.id,
        PropertyFields.of(property)
            .copyWith(totalAcres: 120.0, locationDescription: 'Near Llano'),
      );
      expect(sink.changes.single.fields, [
        'total_acres',
        'location_description',
      ]);
    });

    test('S03-31 AC8: changedColumns is empty when nothing differs, and '
        'null for a row that doesn\'t exist', () async {
      final property = await data.property();
      expect(
        await data.writer.changedColumns(
          data.db.properties,
          property.id,
          PropertiesCompanion(
            name: Value(property.name),
            accountNumbers: Value([...property.accountNumbers]),
          ),
        ),
        isEmpty,
      );
      expect(
        await data.writer.changedColumns(
          data.db.properties,
          'no-such-property',
          const PropertiesCompanion(name: Value('X')),
        ),
        isNull,
      );
    });

    test('S03-31 AC8: the column names the rules read are the tables\' '
        'columns', () {
      final properties = data.db.properties.columnsByName.keys;
      expect(properties, containsAll(PropertyColumns.acreage));
      expect(
        properties,
        containsAll([
          PropertyColumns.name,
          // S03-29 AC3: owners and account numbers are rows; the new
          // fields' columns.
          PropertyColumns.countyFips,
          PropertyColumns.additionalCounties,
          PropertyColumns.addressStreet,
          PropertyColumns.addressCity,
          PropertyColumns.addressState,
          PropertyColumns.addressZip,
          PropertyColumns.locationDescription,
          PropertyColumns.legalDescription,
          PropertyColumns.highFenceNote,
        ]),
      );
      expect(
        data.db.logEntries.columnsByName.keys,
        containsAll(EntryFields.ruleColumns.values.expand((c) => c).toSet()),
      );
      expect(EntryFields.ruleColumns.keys, containsAll(EntryField.values));
      expect(
        data.db.plannedPractices.columnsByName.keys,
        containsAll(PracticeFields.ruleColumns.values),
      );
      final r = ReminderFields.ruleColumns;
      expect(
        data.db.reminders.columnsByName.keys,
        containsAll([...r.subject, ...r.time, ...r.rule]),
      );
    });
  });

  group('S03-31 AC8: PropertyRepository.update', () {
    late Property stored;

    setUp(() async {
      stored = await storedProperty(
        name: 'N' * 101,
        totalAcres: 100,
        accountNumbers: ['R#1'],
      );
      data.stamps.advance(const Duration(hours: 1));
    });

    test('S03-31 AC8: changing only total acres saves, keeping the stored '
        '101-character name and "R#1"', () async {
      final saved = await data.properties.update(
        stored.id,
        PropertyFields.of(stored).copyWith(totalAcres: 120.0),
      );
      expect(saved.totalAcres, 120);
      expect(saved.name, 'N' * 101);
      expect(saved.accountNumbers, ['R#1']);
    });

    test('S03-31 AC8: changing the name to another 101-character name is '
        'refused, and nothing is written', () async {
      final before = await rawRows('properties');
      await expectLater(
        data.properties.update(
          stored.id,
          PropertyFields.of(stored)
              .copyWith(name: 'M' * 101, totalAcres: 120.0),
        ),
        refuses('name', _tooLong),
      );
      expect(await rawRows('properties'), before);
      expect(await rawRows('changes'), isEmpty);
    });

    // Since S03-29 (AC4, AC24) account numbers and owners are rows, set by
    // setAccounts and setOwners, which follow the same rule.
    test('S03-31 AC8: adding "R2" saves; adding "R#2" is refused', () async {
      await data.accounts.setAccounts(stored.id, [
        ...await accountsOf(stored.id),
        const AccountFields(number: 'R2'),
      ]);
      final saved = (await data.properties.getById(stored.id))!;
      expect(saved.accountNumbers, ['R#1', 'R2']);
      final before = await rawRows('appraisal_accounts');
      await expectLater(
        data.accounts.setAccounts(stored.id, [
          ...await accountsOf(stored.id),
          const AccountFields(number: 'R#2'),
        ]),
        refuses('number', _accountShape),
      );
      expect(await rawRows('appraisal_accounts'), before);
    });

    test('S03-31 AC8: a new account number is checked for repeats against '
        'every other item, before or after it; two stored items aren\'t '
        'compared', () async {
      final repeated = await storedProperty(
        name: 'Repeats',
        accountNumbers: ['R1', 'r 1'],
      );
      // The stored repeat stays; a new item that isn't a repeat saves.
      final stored = await accountsOf(repeated.id);
      await data.accounts.setAccounts(repeated.id, [
        ...stored,
        const AccountFields(number: 'R3'),
      ]);
      expect((await data.properties.getById(repeated.id))!.accountNumbers, [
        'R1',
        'r 1',
        'R3',
      ]);
      final saved = await accountsOf(repeated.id);
      // A new item before the item it repeats.
      await expectLater(
        data.accounts.setAccounts(repeated.id, [
          const AccountFields(number: 'R 3'),
          ...saved,
        ]),
        refuses('number', 'This account number is already listed'),
      );
      // The same number again, as a new item.
      await expectLater(
        data.accounts.setAccounts(repeated.id, [
          ...saved,
          const AccountFields(number: 'R3'),
        ]),
        refuses('number', 'This account number is already listed'),
      );
    });

    test('S03-31 AC8: owners follow the same rule', () async {
      final withOwner = await storedProperty(
        name: 'Owners',
        owners: ['O' * 101],
      );
      await data.owners.setOwners(withOwner.id, [
        ...await ownersOf(withOwner.id),
        const OwnerFields(name: 'Jane'),
      ]);
      expect((await data.properties.getById(withOwner.id))!.owners, [
        'O' * 101,
        'Jane',
      ]);
      final saved = await ownersOf(withOwner.id);
      await expectLater(
        data.owners.setOwners(withOwner.id, [
          ...saved,
          OwnerFields(name: 'P' * 101),
        ]),
        refuses('name', _tooLong),
      );
      await expectLater(
        data.owners.setOwners(withOwner.id, [
          const OwnerFields(name: 'jane '),
          ...saved,
        ]),
        refuses('name', 'This owner is already listed'),
      );
    });

    test('S03-31 AC8: the acreage rules run as one group when total or '
        'wildlife acres differ', () async {
      final over = await storedProperty(
        name: 'Over',
        totalAcres: 100,
        wildlifeAcres: 150,
      );
      // Another field: the stored acreage isn't checked.
      final renamed = await data.properties.update(
        over.id,
        PropertyFields.of(over).copyWith(name: 'Over Ranch'),
      );
      expect(renamed.name, 'Over Ranch');
      // Total acres changed but still under wildlife acres: refused, under
      // wildlife acres, though wildlife acres didn't change.
      await expectLater(
        data.properties.update(
          over.id,
          PropertyFields.of(renamed).copyWith(totalAcres: 120.0),
        ),
        refuses('wildlifeAcres', _overTotal),
      );
      final raised = await data.properties.update(
        over.id,
        PropertyFields.of(renamed).copyWith(totalAcres: 200.0),
      );
      expect(raised.totalAcres, 200);

      // Wildlife acres stored with no total: changing only wildlife acres
      // asks for the total.
      final noTotal = await storedProperty(name: 'No total', wildlifeAcres: 5);
      await expectLater(
        data.properties.update(
          noTotal.id,
          PropertyFields.of(noTotal).copyWith(wildlifeAcres: 6.0),
        ),
        refuses('totalAcres', totalAcresRequiredMessage),
      );
    });

    test('S03-31 AC8: create runs every rule, as before', () async {
      await expectLater(
        data.properties.create(PropertyFields(name: 'N' * 101)),
        refuses('name', _tooLong),
      );
      // Since S03-29 a new property's accounts and owners are new rows,
      // each checked (AC5, AC24).
      await expectLater(
        data.propertyService.save(
          fields: const PropertyFields(name: 'Ranch'),
          accounts: const [AccountFields(number: 'R#1')],
        ),
        refuses('number', _accountShape),
      );
      await expectLater(
        data.propertyService.save(
          fields: const PropertyFields(name: 'Ranch'),
          owners: const [
            OwnerFields(name: 'Jane'),
            OwnerFields(name: 'jane'),
          ],
        ),
        refuses('name', 'This owner is already listed'),
      );
    });

    test('S03-31 AC8: validate with no stored row runs every rule; with '
        'one, only the rules of changed columns', () {
      final fields = PropertyFields.of(stored);
      expect(fields.validate, refuses('name', _tooLong));
      fields.validate(stored: fields, changed: const {});
      expect(
        () => fields.validate(stored: fields, changed: const {'name'}),
        refuses('name', _tooLong),
      );
      fields
          .copyWith(name: 'Ranch')
          .validate(stored: fields, changed: const {'name'});
    });

    test('S03-31 AC8 (S03-29 AC24): "R#1" is stored, so it isn\'t checked '
        'even when the list changes', () async {
      await data.accounts.setAccounts(stored.id, [
        ...await accountsOf(stored.id),
        const AccountFields(number: 'R2'),
      ]);
      expect((await data.properties.getById(stored.id))!.accountNumbers, [
        'R#1',
        'R2',
      ]);
    });
  });

  group('S03-31 AC9: entries, practices and reminders', () {
    late Property property;

    setUp(() async {
      property = await data.property();
    });

    // The clock is 2026-03-14 10:30 UTC, the same local date in UTC and in
    // Central time.
    EntryFields entryFields({
      DateTime? start,
      DateTime? end,
      String? notes,
      double? amount = 5,
    }) => EntryFields(
      propertyId: property.id,
      practiceKey: 'key-1',
      activity: Activity.habitatControl,
      startDate: start ?? DateTime.utc(2026, 4, 1),
      endDate: end,
      amount: amount,
      unit: PracticeUnit.acres,
      notes: notes,
    );

    /// An entry stored with a start date after today, as when the phone's
    /// date was changed back.
    Future<LogEntry> futureEntry() => data.writer.insert(
      data.db.logEntries,
      LogEntriesCompanion(
        propertyId: Value(property.id),
        practiceKey: const Value('key-1'),
        activity: const Value(Activity.habitatControl),
        startDate: Value(DateTime.utc(2026, 4, 1)),
        endDate: Value(DateTime.utc(2026, 4, 1)),
        amount: const Value(5),
        unit: const Value(PracticeUnit.acres),
      ),
      data.stamps.stamp,
    );

    test('S03-31 AC9: an entry stored with a future start date saves a '
        'change to its notes; another future start date is refused', () async {
      final stored = await futureEntry();
      final saved = await data.entries.update(
        stored.id,
        entryFields(notes: 'Clock was wrong'),
      );
      expect(saved.notes, 'Clock was wrong');
      expect(saved.startDate, DateTime.utc(2026, 4, 1));

      final before = await rawRows('log_entries');
      await expectLater(
        data.entries.update(
          stored.id,
          entryFields(
            start: DateTime.utc(2026, 5, 1),
            notes: 'Clock was wrong',
          ),
        ),
        refuses('startDate', futureDateMessage),
      );
      expect(await rawRows('log_entries'), before);

      final fixed = await data.entries.update(
        stored.id,
        entryFields(start: DateTime.utc(2026, 3, 1), notes: 'Clock was wrong'),
      );
      expect(fixed.startDate, DateTime.utc(2026, 3, 1));
    });

    test('S03-31 AC9: the start and end date are one group', () async {
      final stored = await futureEntry();
      // Only the end date changes: the stored future start is checked too.
      await expectLater(
        data.entries.update(
          stored.id,
          entryFields(end: DateTime.utc(2026, 4, 2)),
        ),
        refuses('startDate', futureDateMessage),
      );
    });

    test(
      'S03-31 AC9: a changed field that breaks a rule is still refused',
      () async {
        final stored = await futureEntry();
        await expectLater(
          data.entries.update(stored.id, entryFields(amount: 0)),
          refuses('amount', 'Enter an amount greater than 0'),
        );
      },
    );

    test('S03-31 AC9: add runs every rule, as before', () async {
      await expectLater(
        data.entries.add(entryFields()),
        refuses('startDate', futureDateMessage),
      );
      expect(await data.rawCount('log_entries'), 0);
    });

    test('S03-31 AC9: a practice stored with a 201-character description '
        'saves a change to its target amount; another 201-character '
        'description is refused', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      final stored = await data.writer.insert(
        data.db.plannedPractices,
        PlannedPracticesCompanion(
          planVersionId: Value(draft.id),
          practiceKey: const Value('key-1'),
          activity: const Value(Activity.habitatControl),
          description: Value('D' * 201),
          unit: const Value(PracticeUnit.acres),
          windowStartMonth: const Value(1),
          windowEndMonth: const Value(12),
          frequencyKind: const Value(FrequencyKind.once),
          sortOrder: const Value(0),
        ),
        data.stamps.stamp,
      );
      PracticeFields fields({required String description, double? target}) =>
          PracticeFields(
            activity: Activity.habitatControl,
            description: description,
            unit: PracticeUnit.acres,
            targetAmount: target,
          );

      final saved = await data.plans.updatePractice(
        stored.id,
        fields(description: 'D' * 201, target: 40),
      );
      expect(saved.targetAmount, 40);
      expect(saved.description, 'D' * 201);

      final before = await rawRows('planned_practices');
      await expectLater(
        data.plans.updatePractice(
          stored.id,
          fields(description: 'E' * 201, target: 40),
        ),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'description'),
        ),
      );
      expect(await rawRows('planned_practices'), before);

      await expectLater(
        data.plans.addPractice(draft.id, fields(description: 'D' * 201)),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'description'),
        ),
      );
    });

    test(
      'S03-31 AC9: a reminder stored with a blank title and a repeated '
      'weekday saves a change to its time; changing either is checked',
      () async {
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
            title: const Value('  '),
            ruleKind: const Value(ReminderRuleKind.weekly),
            weekdays: const Value([1, 1]),
            timeOfDay: const Value(420),
          ),
          data.stamps.stamp,
        );
        ReminderFields fields({
          String title = '  ',
          List<int> weekdays = const [1, 1],
          int time = 420,
        }) => ReminderFields(
          propertyId: property.id,
          ruleKind: ReminderRuleKind.weekly,
          title: title,
          weekdays: weekdays,
          timeOfDay: time,
        );

        final saved = await reminders.update(stored.id, fields(time: 480));
        expect(saved.timeOfDay, 480);
        expect(saved.weekdays, [1, 1]);

        final before = await rawRows('reminders');
        await expectLater(
          reminders.update(stored.id, fields(time: 480, title: ' ')),
          throwsArgumentError,
        );
        await expectLater(
          reminders.update(stored.id, fields(time: 480, weekdays: [2, 2])),
          throwsArgumentError,
        );
        await expectLater(
          reminders.update(stored.id, fields(time: 1440)),
          throwsA(isA<RangeError>()),
        );
        expect(await rawRows('reminders'), before);

        // add runs every rule.
        await expectLater(reminders.add(fields()), throwsArgumentError);
      },
    );
  });

  group('S03-31 AC10: problems() and storedValueAdvice', () {
    test('S03-31 AC10: problems() lists each field that breaks a rule '
        'once, with its first failure, in the form\'s order', () {
      // S03-29 AC3: no account numbers or owners any more; the new fields,
      // with the form's labels in the form's order.
      final fields = PropertyFields(
        name: 'N' * 101,
        countyFips: '48299',
        additionalCounties: const ['48299'],
        totalAcres: -1,
        wildlifeAcres: 0,
        addressStreet: 'S' * 201,
        addressCity: 'C' * 101,
        addressState: 'Tex',
        addressZip: '7864',
        locationDescription: 'L' * 501,
        legalDescription: 'D' * 10001,
        highFenceNote: 'H' * 501,
      );
      expect(
        [for (final p in fields.problems()) (p.label, p.message)],
        [
          ('Name', _tooLong),
          (
            'Additional counties',
            'County 48299 is the County, not an additional county',
          ),
          ('Total acres', 'Enter a number greater than 0'),
          ('Wildlife acres', 'Enter a number greater than 0'),
          ('Street address', 'Use 200 characters or fewer'),
          ('City', _tooLong),
          ('State', 'Use a 2-letter state code, such as TX'),
          ('ZIP', 'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234'),
          ('Location', 'Use 500 characters or fewer'),
          ('Legal description', 'Use 10,000 characters or fewer'),
          ('High fence note', 'Use 500 characters or fewer'),
        ],
      );
      expect(
        [for (final p in fields.problems()) p.field],
        [
          'name',
          'additionalCounties',
          'totalAcres',
          'wildlifeAcres',
          'addressStreet',
          'addressCity',
          'addressState',
          'addressZip',
          'locationDescription',
          'legalDescription',
          'highFenceNote',
        ],
      );
      expect(fields.validate, refuses('name', _tooLong));
    });

    test('S03-31 AC10: problems() is empty for a valid property, and '
        'validate() throws for the first problem', () {
      expect(
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 100,
          wildlifeAcres: 80,
          additionalCounties: ['48053'],
          addressState: 'tx',
          addressZip: '786431234',
        ).problems(),
        isEmpty,
      );
      const zip = PropertyFields(name: 'Home Ranch', addressZip: 'ABCDE');
      expect(zip.problems().single.label, 'ZIP');
      expect(
        zip.validate,
        refuses(
          'addressZip',
          'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234',
        ),
      );
    });

    test('S03-31 AC10: storedValueAdvice is a caution Recommendation with '
        'no link', () {
      final advice = storedValueAdvice('Name', _tooLong);
      expect(
        advice,
        const Advice.recommendation(
          'Name: Use 100 characters or fewer. This step keeps it as it is. '
          'Fix it in Edit property.',
        ),
      );
      expect(advice.kind, AdviceKind.recommendation);
      expect(advice.level, AdviceLevel.caution);
      expect(advice.referenceId, isNull);
      expect(advice.link, isNull);
      expect(
        storedValueAdvice('Appraisal account numbers', _accountShape).text,
        'Appraisal account numbers: Use only letters, numbers, spaces, '
        'hyphens, periods and slashes. This step keeps it as it is. Fix it '
        'in Edit property.',
      );
    });
  });
}
