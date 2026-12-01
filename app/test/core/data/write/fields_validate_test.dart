// S03-21 AC4: each …Fields class's validate() runs the blocking rules of
// S02-7's table, and the repositories call it before writing (D11, NFR-15).
// Advice is never checked there.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/number_input.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';

import '../data_test_helpers.dart';

/// Throws an [ArgumentError] naming [name] with [message].
Matcher refuses(String name, String message) => throwsA(
  isA<ArgumentError>()
      .having((e) => e.name, 'name', name)
      .having((e) => e.message, 'message', message),
);

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  // The clock is 2026-03-14 10:30 UTC, the same local date in UTC and in
  // Central time.
  final today = DateTime.utc(2026, 3, 14);

  group('S03-21 AC4: EntryFields.validate', () {
    EntryFields entry({
      String? practiceKey = 'key-1',
      DateTime? start,
      DateTime? end,
      double? amount = 12.5,
      PracticeUnit? unit = PracticeUnit.acres,
      String? description,
      double? hours,
      int? costCents,
      String? performedBy,
      String? notes,
    }) => EntryFields(
      propertyId: 'p',
      practiceKey: practiceKey,
      activity: Activity.habitatControl,
      startDate: start ?? DateTime.utc(2026, 3, 1),
      endDate: end,
      amount: amount,
      unit: unit,
      description: description,
      hours: hours,
      costCents: costCents,
      performedBy: performedBy,
      notes: notes,
    );

    test('S03-21 AC4: valid entries pass, at the limits', () {
      entry().validate(today: today);
      entry(start: today).validate(today: today);
      entry(
        start: DateTime.utc(2026, 1, 1),
        end: today,
        amount: maxQuantity,
        hours: maxHours,
        costCents: 0,
        performedBy: 'P' * maxPerformedByLength,
        notes: 'N' * maxNotesLength,
      ).validate(today: today);
      entry(
        practiceKey: null,
        description: 'W' * maxWhatWasDoneLength,
        amount: null,
        unit: null,
      ).validate(today: today);
    });

    test('S03-21 AC4: each blocking rule of the entry form throws an '
        'ArgumentError naming the field, with the form\'s message', () {
      final cases = <(EntryFields, String, String)>[
        (
          entry(start: DateTime.utc(2026, 3, 15)),
          'startDate',
          futureDateMessage,
        ),
        (entry(end: DateTime.utc(2026, 3, 15)), 'endDate', futureDateMessage),
        (
          entry(start: DateTime.utc(2026, 3, 2), end: DateTime.utc(2026, 3, 1)),
          'endDate',
          endBeforeStartMessage,
        ),
        (
          entry(
            start: DateTime.utc(2025, 12, 30),
            end: DateTime.utc(2026, 1, 2),
          ),
          'endDate',
          rangeAcrossYearsMessage,
        ),
        (entry(amount: -1), 'amount', 'Enter an amount greater than 0'),
        (entry(amount: 0), 'amount', 'Enter an amount greater than 0'),
        (entry(amount: 1.005), 'amount', tooManyDecimalsMessage),
        (
          entry(amount: maxQuantity + 0.01),
          'amount',
          tooLargeMessage(maxQuantity),
        ),
        (entry(hours: 0), 'hours', 'Enter hours greater than 0'),
        (entry(hours: maxHours + 1), 'hours', tooLargeMessage(maxHours)),
        (entry(costCents: -1), 'cost', 'Enter a cost of 0 or more'),
        (entry(costCents: 1000000001), 'cost', tooLargeMessage(maxCostDollars)),
        (
          entry(performedBy: 'P' * (maxPerformedByLength + 1)),
          'performedBy',
          'Use 100 characters or fewer',
        ),
        (
          entry(notes: 'N' * (maxNotesLength + 1)),
          'notes',
          'Use 2,000 characters or fewer',
        ),
        (
          entry(practiceKey: null, amount: null, unit: null),
          'whatWasDone',
          'Describe the work',
        ),
        (
          entry(
            practiceKey: null,
            description: 'W' * (maxWhatWasDoneLength + 1),
            amount: null,
          ),
          'whatWasDone',
          'Use 200 characters or fewer',
        ),
        (
          entry(practiceKey: null, description: 'Fence', unit: null),
          'unit',
          'Choose a unit',
        ),
      ];
      for (final (fields, name, message) in cases) {
        expect(
          () => fields.validate(today: today),
          refuses(name, message),
          reason: '$name: $message',
        );
      }
    });

    test('S03-21 AC4: the first failure is the one named', () {
      expect(
        () => entry(
          start: DateTime.utc(2026, 4, 1),
          amount: -1,
          notes: 'N' * 3000,
        ).validate(today: today),
        refuses('startDate', futureDateMessage),
      );
    });

    test('S03-21 AC4: "today" is the local calendar date passed in', () {
      final next = entry(start: DateTime.utc(2026, 3, 15));
      expect(() => next.validate(today: today), throwsArgumentError);
      next.validate(today: DateTime.utc(2026, 3, 15));
      // A local date-time on that day counts by its calendar date.
      next.validate(today: DateTime(2026, 3, 15, 23, 59));
    });
  });

  group('S03-21 AC4: LogEntryRepository calls validate before writing', () {
    late Property property;

    setUp(() async => property = await data.property());

    EntryFields entry({DateTime? start, double? amount = 12.5}) => EntryFields(
      propertyId: property.id,
      practiceKey: 'key-1',
      activity: Activity.habitatControl,
      startDate: start ?? DateTime.utc(2026, 3, 1),
      amount: amount,
      unit: PracticeUnit.acres,
    );

    test('S03-21 AC4: a future date or a negative amount passed straight to '
        'add is refused, and nothing is written', () async {
      await expectLater(
        data.entries.add(entry(start: DateTime.utc(2026, 3, 15))),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'startDate'),
        ),
      );
      await expectLater(
        data.entries.add(entry(amount: -5)),
        throwsA(isA<ArgumentError>().having((e) => e.name, 'name', 'amount')),
      );
      expect(await data.rawCount('log_entries'), 0);
    });

    test(
      'S03-21 AC4: today is the clock\'s local date, in any time zone',
      () async {
        // Late evening in Central time is already the next day in UTC.
        data.stamps.now = DateTime.utc(2026, 3, 15, 3);
        final localToday = dateOnly(data.stamps.now.toLocal());
        await data.entries.add(entry(start: localToday));
        await expectLater(
          data.entries.add(
            entry(start: localToday.add(const Duration(days: 1))),
          ),
          throwsArgumentError,
        );
        expect(await data.rawCount('log_entries'), 1);
      },
    );

    test('S03-21 AC4: an update with invalid fields is refused and the entry '
        'is unchanged', () async {
      final added = await data.entries.add(entry());
      data.stamps.advance(const Duration(hours: 1));
      await expectLater(
        data.entries.update(added.id, entry(amount: 0)),
        throwsArgumentError,
      );
      await expectLater(
        data.entries.update(added.id, entry(start: DateTime.utc(2027))),
        throwsArgumentError,
      );
      expect(await data.entries.getEntry(added.id), added);
      expect(await data.rawCount('changes'), 0);
    });

    test('S03-21 AC4: advice is never checked: an acreage over the total and '
        'a practice outside the plan\'s years are saved', () async {
      final small = await data.properties.update(
        property.id,
        PropertyFields.of(property).copyWith(totalAcres: 10.0),
      );
      expect(small.totalAcres, 10);
      // 500 acres on a 10-acre property, under a practice key no plan has.
      final saved = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          practiceKey: 'not-in-any-plan',
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 3, 1),
          amount: 500,
          unit: PracticeUnit.acres,
        ),
      );
      expect(saved.amount, 500);
    });
  });

  group('S03-21 AC4: PropertyFields.validate', () {
    test('S03-21 AC4: valid properties pass, at the limits', () {
      PropertyFields(
        name: 'N' * 100,
        totalAcres: maxQuantity,
        wildlifeAcres: maxQuantity,
      ).validate();
      const PropertyFields(name: 'Home Ranch', totalAcres: 0.01).validate();
      // Since S03-29 (AC3, AC4, AC24) account numbers and owners are rows,
      // checked by AccountFields and OwnerFields against the others.
      final accounts = [
        for (final number in ['A' * 30, '0012-0004-0010-00', '12.345/A'])
          AccountFields(number: number),
      ];
      for (final (i, account) in accounts.indexed) {
        account.validate(
          others: [
            for (final (j, other) in accounts.indexed)
              if (j != i) other.row,
          ],
        );
      }
      OwnerFields(name: 'O' * 100).validate(others: ['Jane Doe']);
      const OwnerFields(name: 'Jane Doe').validate(others: ['O']);
    });

    test('S03-21 AC4: each blocking rule of the property form throws an '
        'ArgumentError naming the field', () {
      final cases = <(PropertyFields, String, String)>[
        (const PropertyFields(name: '  '), 'name', 'Enter a name'),
        (
          PropertyFields(name: 'N' * 101),
          'name',
          'Use 100 characters or fewer',
        ),
        (
          const PropertyFields(name: 'H', totalAcres: 0),
          'totalAcres',
          'Enter a number greater than 0',
        ),
        (
          const PropertyFields(name: 'H', totalAcres: 12.345),
          'totalAcres',
          tooManyDecimalsMessage,
        ),
        (
          const PropertyFields(name: 'H', totalAcres: maxQuantity + 1),
          'totalAcres',
          tooLargeMessage(maxQuantity),
        ),
        (
          const PropertyFields(name: 'H', wildlifeAcres: 50),
          'totalAcres',
          'Enter the total acres',
        ),
        (
          const PropertyFields(name: 'H', totalAcres: 800, wildlifeAcres: 900),
          'wildlifeAcres',
          "Wildlife acres can't be more than total acres",
        ),
        (
          const PropertyFields(name: 'H', totalAcres: 800, wildlifeAcres: -1),
          'wildlifeAcres',
          'Enter a number greater than 0',
        ),
      ];
      for (final (fields, name, message) in cases) {
        expect(fields.validate, refuses(name, message), reason: message);
      }
    });

    test('S03-21 AC4 (moved by S03-29 AC3, AC4, AC24): the account number '
        'and owner rules throw from AccountFields and OwnerFields', () {
      final cases = <(void Function(), String, String)>[
        (
          () => AccountFields(number: 'A' * 31).validate(),
          'number',
          'Use 30 characters or fewer',
        ),
        (
          () => const AccountFields(number: 'R12345#').validate(),
          'number',
          'Use only letters, numbers, spaces, hyphens, periods and slashes',
        ),
        (
          () =>
              const AccountFields(number: 'r 12345')
                  .validate(others: [(number: 'R12345', countyFips: null)]),
          'number',
          'This account number is already listed',
        ),
        (
          () => OwnerFields(name: 'O' * 101).validate(),
          'name',
          'Use 100 characters or fewer',
        ),
        (
          () =>
              const OwnerFields(name: 'jane doe')
                  .validate(others: ['Jane Doe']),
          'name',
          'This owner is already listed',
        ),
      ];
      for (final (validate, name, message) in cases) {
        expect(validate, refuses(name, message), reason: message);
      }
    });

    test('S03-21 AC4: create and update call it, and write nothing when it '
        'throws', () async {
      await expectLater(
        data.properties.create(PropertyFields(name: 'N' * 101)),
        throwsArgumentError,
      );
      expect(await data.rawCount('properties'), 0);
      final property = await data.property();
      await expectLater(
        data.properties.update(
          property.id,
          const PropertyFields(name: 'Home Ranch', wildlifeAcres: 5),
        ),
        throwsArgumentError,
      );
      expect(
        (await data.properties.getById(property.id))!.updatedAt,
        property.updatedAt,
      );
    });

    test(
      'S03-21 AC4: the minimum acreage note is advice and never checked',
      () async {
        // 5 wildlife acres is below every ecoregion's minimum range.
        final saved = await data.properties.create(
          const PropertyFields(
            name: 'Small Ranch',
            totalAcres: 5,
            wildlifeAcres: 5,
            ecoregionKey: 'edwardsPlateau',
          ),
        );
        expect(saved.wildlifeAcres, 5);
      },
    );
  });

  group('S03-21 AC4: PracticeFields.validate', () {
    PracticeFields practice({
      String description = 'Brush management',
      double? target,
      String? location,
    }) => PracticeFields(
      activity: Activity.habitatControl,
      description: description,
      unit: PracticeUnit.acres,
      targetAmount: target,
      location: location,
    );

    test('S03-21 AC4: valid practices pass, at the limits', () {
      practice(
        description: 'D' * 200,
        target: maxQuantity,
        location: 'L' * 200,
      ).validate();
      practice().validate();
    });

    test('S03-21 AC4: each blocking rule of the practice editor throws an '
        'ArgumentError naming the field', () {
      final cases = <(PracticeFields, String, String)>[
        (practice(description: ' '), 'description', 'Enter a description'),
        (
          practice(description: 'D' * 201),
          'description',
          'Use 200 characters or fewer',
        ),
        (practice(target: 0), 'targetAmount', 'Enter an amount greater than 0'),
        (practice(target: 1.005), 'targetAmount', tooManyDecimalsMessage),
        (
          practice(target: maxQuantity + 0.01),
          'targetAmount',
          tooLargeMessage(maxQuantity),
        ),
        (
          practice(location: 'L' * 201),
          'location',
          'Use 200 characters or fewer',
        ),
      ];
      for (final (fields, name, message) in cases) {
        expect(fields.validate, refuses(name, message), reason: message);
      }
    });

    test('S03-21 AC4: addPractice and updatePractice call it, and write '
        'nothing when it throws', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);
      await expectLater(
        data.plans.addPractice(draft.id, practice(target: -1)),
        throwsArgumentError,
      );
      expect(await data.rawCount('planned_practices'), 0);
      final added = await data.plans.addPractice(draft.id, practice());
      data.stamps.advance(const Duration(hours: 1));
      await expectLater(
        data.plans.updatePractice(added.id, practice(description: '')),
        throwsArgumentError,
      );
      final read = (await data.plans.getPractices(draft.id)).single;
      expect(read.description, 'Brush management');
      expect(read.updatedAt, added.updatedAt);
    });
  });

  group('S03-21 AC4: ReminderFields.validate', () {
    test('S03-21 AC4: validate is the check add and update call', () async {
      final property = await data.property();
      final bad = ReminderFields(
        propertyId: property.id,
        ruleKind: ReminderRuleKind.weekly,
        timeOfDay: 420,
        title: 'Fill feeders',
      );
      expect(bad.validate, throwsArgumentError);
      final reminders = ReminderRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      );
      await expectLater(reminders.add(bad), throwsArgumentError);
      expect(await data.rawCount('reminders'), 0);
    });
  });

  group('S03-21 AC4, observation 6a-2: one plan-years check for both '
      'writers', () {
    test('S03-21 AC4: activateDraft and saveEdit both refuse a plan with no '
        'start year, or an end year before it, with checkPlanYears\'s '
        'PlanValidationException', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          endYear: Value(2025),
        ),
      );
      await expectLater(
        data.plans.activateDraft(draft.id),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.endYearBeforeStartYear,
            'endBefore',
            isTrue,
          ),
        ),
      );

      await data.activePlan((await data.property('Other')).id);
      final other = (await data.properties.getAll()).firstWhere(
        (p) => p.name == 'Other',
      );
      final edit = await data.plans.startEdit(other.id);
      await data.plans.updateDraft(
        edit.id,
        const PlanVersionsCompanion(startYear: Value(null)),
      );
      await expectLater(
        data.plans.saveEdit(edit.id),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.missingStartYear,
            'missing',
            isTrue,
          ),
        ),
      );
    });
  });

  group('S03-21 AC4: stored numbers are checked as the text a field holds', () {
    test('S03-21 AC4: numberText and costText', () {
      expect(numberText(null), '');
      expect(numberText(12.5), '12.5');
      expect(numberText(15.0), '15.0');
      expect(numberText(7), '7');
      expect(numberText(-3.0), '-3.0');
      expect(readDecimal(numberText(0.1 + 0.2))!.decimalPlaces, greaterThan(2));
      expect(numberText(0.0000001), '1e-7');
      expect(readDecimal(numberText(double.infinity)), isNull);
      expect(costText(null), '');
      expect(costText(125050), '1250.50');
      expect(costText(0), '0.00');
      expect(costText(-1), '-0.01');
      expect(entryCostError(costText(-1)), 'Enter a cost of 0 or more');
    });
  });
}
