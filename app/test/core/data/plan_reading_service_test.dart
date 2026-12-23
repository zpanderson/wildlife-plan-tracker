// S14-4: "Use these" saves through the existing saves, in one transaction
// (core/data/plan_reading_service.dart; D94).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/plan_reading_service.dart';
import 'package:wildlife_plan_tracker/core/data/property_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/test_app.dart' show FakeFileStore;
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late PlanReadingService service;
  late Property property;
  late PlanVersion draft;

  setUp(() async {
    data = TestData();
    service = PlanReadingService(
      db: data.db,
      imports: PlanImportService(
        db: data.db,
        plans: data.plans,
        properties: data.properties,
        documents: data.documents,
        planDocuments: data.planDocuments,
        store: FakeFileStore(),
      ),
      properties: PropertyService(
        db: data.db,
        properties: data.properties,
        ownerRepository: data.owners,
        accountRepository: data.accounts,
      ),
      plans: data.plans,
    );
    property = await data.properties.create(const PropertyFields(name: 'A'));
    draft = await data.plans.getOrCreateDraft(property.id);
  });
  tearDown(() => data.close());

  PracticeFields burning({double? amount}) => PracticeFields(
    activity: Activity.habitatControl,
    description: 'Prescribed burning',
    unit: PracticeUnit.acres,
    targetAmount: amount,
  );

  Future<PlanUsed> use({
    double? totalAcres = 500,
    double? amount = 40,
    Set<Activity> activities = const {Activity.habitatControl},
    int? startYear,
  }) => service.use(
    draft.id,
    property: PropertyFields.of(property).copyWith(
      county: 'Llano County',
      countyFips: '48299',
      totalAcres: totalAcres,
      legalDescription: 'Abstract 1',
    ),
    owners: const [OwnerFields(name: 'Pat Sample')],
    accounts: const [AccountFields(number: 'R1', countyFips: '48299')],
    step: PropertyStepValues(
      county: 'Llano County',
      countyFips: '48299',
      totalAcres: totalAcres,
      startYear: startYear,
      targetSpecies: const ['Deer'],
    ),
    activities: activities,
    added: [burning(amount: amount)],
    changed: const {},
  );

  Future<void> expectNothingWritten() async {
    final stored = (await data.properties.getById(property.id))!;
    expect(stored.totalAcres, isNull);
    expect(stored.legalDescription, isNull);
    expect(await data.owners.getForProperty(property.id), isEmpty);
    final version = (await data.plans.getVersion(draft.id))!;
    expect(version.activities, isEmpty);
    expect(version.targetSpecies, isEmpty);
    expect(await data.plans.getPractices(draft.id), isEmpty);
  }

  test('S14-4: the property, its owner and account, the draft and its '
      'practices are saved, and the draft is at the Property step', () async {
    final used = await use(startYear: 2027);
    expect(used.property.totalAcres, 500);
    expect(used.property.legalDescription, 'Abstract 1');
    expect(used.property.owners, ['Pat Sample']);
    expect(used.property.accountNumbers, ['R1']);
    expect(used.draft.startYear, 2027);
    expect(used.draft.activities, [Activity.habitatControl]);
    expect(used.draft.importStep, 2);
    final practice = (await data.plans.getPractices(draft.id)).single;
    expect(practice.targetAmount, 40);
  });

  test('S14-4: a plan that gives no year leaves it for the Property '
      'step', () async {
    expect((await use()).draft.startYear, isNull);
  });

  test('S14-4: a value a save refuses stops them all', () async {
    await expectLater(use(totalAcres: -1), throwsArgumentError);
    await expectNothingWritten();
    // The last write of all.
    await expectLater(use(amount: -1), throwsArgumentError);
    await expectNothingWritten();
  });

  test('S14-4: a practice is never saved under an activity the plan doesn\'t '
      'have', () async {
    await expectLater(
      use(activities: const {Activity.census}),
      throwsArgumentError,
    );
    await expectNothingWritten();
  });
}
