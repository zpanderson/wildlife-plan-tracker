import 'package:drift/drift.dart';

import '../domain/activity.dart';
import '../domain/document_kind.dart';
import '../domain/plan_document.dart';
import '../domain/plan_rules.dart';
import 'database.dart';
import 'document_store.dart';
import 'plan_file_picker.dart';
import 'repositories/document_repository.dart';
import 'repositories/plan_document_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/property_repository.dart';
import 'repositories/stamped_repository.dart';

/// Thrown when a picked file is not a PDF or DOCX.
final class UnsupportedPlanDocument implements Exception {
  const UnsupportedPlanDocument(this.fileName);

  final String fileName;

  @override
  String toString() => 'UnsupportedPlanDocument($fileName)';
}

/// What the wizard's property step saves (S01-8 step 2).
final class PropertyStepValues {
  const PropertyStepValues({
    required this.startYear,
    this.county,
    this.countyFips,
    this.appraisalDistrict,
    this.appraisalDistrictWebsite,
    this.appraisalDistrictPhone,
    this.appraisalDistrictAddress,
    this.totalAcres,
    this.wildlifeAcres,
    this.ecoregion,
    this.ecoregionKey,
    this.endYear,
    this.targetSpecies = const [],
    this.preparer,
    this.preparedByOwner = false,
  });

  final String? county;
  final String? countyFips;
  final String? appraisalDistrict;
  final String? appraisalDistrictWebsite;
  final String? appraisalDistrictPhone;
  final String? appraisalDistrictAddress;
  final double? totalAcres;
  final double? wildlifeAcres;
  final String? ecoregion;
  final String? ecoregionKey;
  final int startYear;

  /// Null for an ongoing plan.
  final int? endYear;
  final List<String> targetSpecies;

  /// Ignored (stored as null) when [preparedByOwner].
  final String? preparer;

  /// "I prepared this plan myself" (S02-9).
  final bool preparedByOwner;
}

/// The writes of the guided import (IMP-2): each step's data and the next
/// import step are saved together in one transaction, so a step is either
/// fully saved or not at all.
class PlanImportService {
  PlanImportService({
    required this.db,
    required this.plans,
    required this.properties,
    required this.documents,
    required this.planDocuments,
    required this.store,
  });

  final AppDatabase db;
  final PlanRepository plans;
  final PropertyRepository properties;
  final DocumentRepository documents;
  final PlanDocumentRepository planDocuments;
  final DocumentStore store;

  /// Whether the property exists and has no saved plan yet, so the guided
  /// import can open for it (S01-9 AC17). Replacing a plan is Sprint 2.
  Future<bool> canImport(String propertyId) async {
    final property = await properties.getById(propertyId);
    if (property == null) return false;
    final versions = await plans.getVersions(propertyId);
    return !versions.any((v) => v.status == PlanVersionStatus.active);
  }

  /// The property's import draft, created on first use. Null when the
  /// import can't open for it (see [canImport]); no draft is created then.
  Future<PlanVersion?> openDraft(String propertyId) async {
    if (!await canImport(propertyId)) return null;
    return plans.getOrCreateDraft(propertyId);
  }

  /// Copies [file] into app storage and makes it the draft's plan document,
  /// at position 1 of its files (S01-8 AC7; S02-5). Earlier files are
  /// unlinked, and each one no other version links is soft-deleted and its
  /// copy deleted (AC10).
  ///
  /// Throws [UnsupportedPlanDocument] when [file] is not a PDF or DOCX;
  /// nothing is stored then (AC9).
  Future<Document> attachDocument(String draftId, PickedFile file) async {
    final extension = planDocumentExtension(file.name);
    if (extension == null) throw UnsupportedPlanDocument(file.name);
    final draft = await _draft(draftId);
    final documentId = newId();
    final stored = await store.save(
      file: file,
      propertyId: draft.propertyId,
      documentId: documentId,
      extension: extension,
    );
    final Document attached;
    final released = <String>[];
    try {
      attached = await db.transaction(() async {
        final current = await _draft(draftId);
        final document = await documents.add(
          id: documentId,
          propertyId: current.propertyId,
          kind: DocumentKind.planSource,
          fileName: file.name,
          localPath: stored.localPath,
          mimeType: planDocumentMimeType(extension),
          sizeBytes: stored.sizeBytes,
        );
        final previous = await planDocuments.unlinkAll(draftId);
        await planDocuments.link(draftId, [document.id]);
        for (final id in previous) {
          final path = await planDocuments.releaseIfUnlinked(id);
          if (path != null) released.add(path);
        }
        return document;
      });
    } catch (_) {
      await _deleteCopy(stored.localPath);
      rethrow;
    }
    for (final path in released) {
      await _deleteCopy(path);
    }
    return attached;
  }

  /// Finishes step 1 (with or without a document): the saved step becomes 2.
  Future<void> completeAttachStep(String draftId) => plans.updateDraft(
    draftId,
    const PlanVersionsCompanion(importStep: Value(2)),
  );

  /// Saves step 2 (S01-8 AC16): the property's location and acreage, the
  /// plan fields, and saved step 3.
  Future<void> savePropertyStep(String draftId, PropertyStepValues values) =>
      db.transaction(() async {
        final draft = await _draft(draftId);
        final property = await properties.getById(draft.propertyId);
        if (property == null) {
          throw StateError('No property ${draft.propertyId}');
        }
        await properties.update(
          property.id,
          PropertyFields.of(property).copyWith(
            county: values.county,
            countyFips: values.countyFips,
            appraisalDistrict: values.appraisalDistrict,
            appraisalDistrictWebsite: values.appraisalDistrictWebsite,
            appraisalDistrictPhone: values.appraisalDistrictPhone,
            appraisalDistrictAddress: values.appraisalDistrictAddress,
            totalAcres: values.totalAcres,
            wildlifeAcres: values.wildlifeAcres,
            ecoregion: values.ecoregion,
            ecoregionKey: values.ecoregionKey,
          ),
        );
        await plans.updateDraft(
          draftId,
          PlanVersionsCompanion(
            startYear: Value(values.startYear),
            endYear: Value(values.endYear),
            targetSpecies: Value(values.targetSpecies),
            preparer: Value(values.preparedByOwner ? null : values.preparer),
            preparedByOwner: Value(values.preparedByOwner),
            importStep: const Value(3),
          ),
        );
      });

  /// Saves step 3 (S01-8 AC20): the ticked [activities] in enum order and
  /// saved step 4. Practices under activities that are no longer ticked are
  /// deleted.
  Future<void> saveActivitiesStep(String draftId, Set<Activity> activities) =>
      db.transaction(() async {
        await _draft(draftId);
        for (final activity in Activity.values) {
          if (!activities.contains(activity)) {
            await plans.deletePracticesUnder(draftId, activity);
          }
        }
        await plans.updateDraft(
          draftId,
          PlanVersionsCompanion(
            activities: Value([
              for (final activity in Activity.values)
                if (activities.contains(activity)) activity,
            ]),
            importStep: const Value(4),
          ),
        );
      });

  /// Unticks [activity] at once, after the user confirmed (S01-9 AC12): its
  /// practices are deleted and it is removed from the saved activities.
  ///
  /// The saved step stays the same while other activities remain. When none
  /// remain, a saved step after 3 goes back to 3, so "Continue" resumes on
  /// the Activities step instead of an empty step 4 or the Review (D01-4).
  Future<void> removeActivity(String draftId, Activity activity) =>
      db.transaction(() async {
        final draft = await _draft(draftId);
        await plans.deletePracticesUnder(draftId, activity);
        final remaining = [
          for (final a in draft.activities)
            if (a != activity) a,
        ];
        final step = draft.importStep;
        await plans.updateDraft(
          draftId,
          PlanVersionsCompanion(
            activities: Value(remaining),
            importStep: remaining.isEmpty && step != null && step > 3
                ? const Value(3)
                : const Value.absent(),
          ),
        );
      });

  /// Finishes step 4: the saved step becomes 5.
  ///
  /// Throws a [PlanValidationException] listing ticked activities that
  /// have no practice (S01-9 AC11); nothing changes then.
  Future<void> completePracticesStep(String draftId) =>
      db.transaction(() async {
        final draft = await _draft(draftId);
        final practices = await plans.getPractices(draftId);
        final missing = activitiesWithoutPractices(draft.activities, [
          for (final practice in practices) practice.activity,
        ]);
        if (missing.isNotEmpty) {
          throw PlanValidationException(activitiesWithoutPractices: missing);
        }
        await plans.updateDraft(
          draftId,
          const PlanVersionsCompanion(importStep: Value(5)),
        );
      });

  /// Saves the draft as the property's plan (S01-9 AC16; S01-6 AC11).
  Future<PlanVersion> savePlan(String draftId) => plans.activateDraft(draftId);

  /// Discards the import (S01-8 AC6): soft-deletes the draft, its practices,
  /// its file links and each of its files no other version links, in one
  /// transaction, then deletes those files' copies.
  Future<void> discardDraft(String draftId) async {
    final released = await db.transaction(() async {
      await plans.discardDraft(draftId);
      final paths = <String>[];
      for (final id in await planDocuments.unlinkAll(draftId)) {
        final path = await planDocuments.releaseIfUnlinked(id);
        if (path != null) paths.add(path);
      }
      return paths;
    });
    for (final path in released) {
      await _deleteCopy(path);
    }
  }

  Future<PlanVersion> _draft(String draftId) async {
    final draft = await plans.getVersion(draftId);
    if (draft == null || draft.status != PlanVersionStatus.draft) {
      throw StateError('No draft $draftId');
    }
    return draft;
  }

  /// Deletes a file copy. A copy that can't be deleted only wastes space,
  /// so it never undoes a saved change.
  Future<void> _deleteCopy(String localPath) async {
    try {
      await store.delete(localPath);
    } on Object {
      // Left behind; the row that pointed to it is already gone or deleted.
    }
  }
}
