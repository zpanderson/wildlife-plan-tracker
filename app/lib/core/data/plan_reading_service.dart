import '../domain/activity.dart';
import 'database.dart';
import 'plan_import_service.dart';
import 'property_service.dart';
import 'repositories/appraisal_account_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/property_owner_repository.dart';
import 'repositories/property_repository.dart';

/// The property and the draft as saved.
typedef PlanUsed = ({Property property, PlanVersion draft});

/// Saves what the person chose of a read plan (S14-4; plan-reading design
/// 6.1; D94) through the saves the property form, the wizard's steps and
/// the practice editor use, so the same validations block. A reader never
/// reaches this: only "Use these" does.
class PlanReadingService {
  PlanReadingService({
    required this.db,
    required this.imports,
    required this.properties,
    required this.plans,
  });

  final AppDatabase db;
  final PlanImportService imports;
  final PropertyService properties;
  final PlanRepository plans;

  /// Writes the property [property] with its [owners] and [accounts], then
  /// the draft [draftId]'s [step] and [activities], then its practices: the
  /// [added] ones, and the [changed] ones by their ids. The draft goes back
  /// to the Property step, which asks for what the form doesn't.
  ///
  /// One transaction: when any part is refused, it throws that part's error
  /// and nothing is written. It also refuses an added practice under an
  /// activity that isn't in [activities], which the Activities step would
  /// delete.
  Future<PlanUsed> use(
    String draftId, {
    required PropertyFields property,
    required List<OwnerFields> owners,
    required List<AccountFields> accounts,
    required PropertyStepValues step,
    required Set<Activity> activities,
    required List<PracticeFields> added,
    required Map<String, PracticeFields> changed,
  }) => db.transaction(() async {
    for (final practice in added) {
      if (!activities.contains(practice.activity)) {
        throw ArgumentError.value(
          practice.activity,
          'added',
          "The practice's activity isn't in the plan",
        );
      }
    }
    final draft = await plans.getVersion(draftId);
    if (draft == null) throw StateError('No draft $draftId');
    await properties.save(
      propertyId: draft.propertyId,
      fields: property,
      owners: owners,
      accounts: accounts,
    );
    await imports.savePropertyStep(draftId, step);
    await imports.saveActivitiesStep(draftId, activities);
    for (final practice in added) {
      await plans.addPractice(draftId, practice);
    }
    for (final MapEntry(key: id, value: fields) in changed.entries) {
      await plans.updatePractice(id, fields);
    }
    await imports.completeAttachStep(draftId);
    return (
      property: (await properties.properties.getById(draft.propertyId))!,
      draft: (await plans.getVersion(draftId))!,
    );
  });
}
