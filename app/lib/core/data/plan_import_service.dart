import 'package:drift/drift.dart';

import '../domain/activity.dart';
import '../domain/document_kind.dart';
import '../domain/plan_document.dart';
import '../domain/plan_edit_rules.dart';
import '../domain/plan_rules.dart';
import '../domain/property_details_input.dart' show withoutCounty;
import '../platform/file_store.dart';
import '../platform/plan_file_picker.dart';
import 'database.dart';
import 'mappers.dart';
import 'repositories/document_repository.dart';
import 'repositories/plan_document_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/property_repository.dart';
import 'repositories/stamped_repository.dart';

/// Thrown when a pick can't be attached. Nothing from that pick is stored.
sealed class PlanFileRefused implements Exception {
  const PlanFileRefused();

  /// What the user is told, e.g. in a snackbar.
  String get message;
}

/// A picked file whose type S02-10 AC1 doesn't know (S02-10 AC4, S02-11
/// AC7).
final class UnsupportedPlanDocument extends PlanFileRefused {
  const UnsupportedPlanDocument(this.fileName);

  final String fileName;

  @override
  String get message => unsupportedFileMessage(fileName);

  @override
  String toString() => 'UnsupportedPlanDocument($fileName)';
}

/// A pick that would pass one of the limits (S02-10 AC5, S02-11 AC6).
final class AttachmentLimitExceeded extends PlanFileRefused {
  const AttachmentLimitExceeded(this.message);

  @override
  final String message;

  @override
  String toString() => 'AttachmentLimitExceeded($message)';
}

/// A picked file that passed the type check, and the name it is kept under.
final class _Pick {
  _Pick(this.file) : name = planFileName(file.name), documentId = newId();

  final PickedFile file;
  final String name;
  final String documentId;
  late final type = planDocumentType(name);
  late final extension = planDocumentExtension(name)!;

  /// The file's bytes, stopping with [_TooLarge] past the per-file limit,
  /// so a file whose size the picker didn't give (or gave wrong) never
  /// fills the phone.
  PickedFile get limited => PickedFile(
    name: file.name,
    sizeBytes: file.sizeBytes,
    openRead: () => _limit(file.openRead()),
  );

  Stream<List<int>> _limit(Stream<List<int>> source) async* {
    var total = 0;
    await for (final chunk in source) {
      total += chunk.length;
      if (total > maxPlanFileBytes) throw _TooLarge(name);
      yield chunk;
    }
  }
}

final class _TooLarge implements Exception {
  const _TooLarge(this.name);

  final String name;
}

/// A picked file copied into app storage, not yet saved as a row.
typedef _Copy = ({_Pick pick, FileKey key, int sizeBytes, String? contentHash});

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

  /// The step itself always gives one. Null only from a read plan that
  /// doesn't say, for a draft that has none yet (S14-4): the step then asks
  /// for it.
  final int? startYear;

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
  final FileStore store;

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

  /// Attaches the files of one pick to the draft, after its last file, in
  /// the picker's order (S02-10 AC3, S02-11 AC2 and AC5). Each is copied to
  /// `<documentId>.<extension in lowercase>` and gets its own `planSource`
  /// row with the MIME type of its kind (S02-10 AC1), whichever picker it
  /// came from (S02-11 AC7).
  ///
  /// Nothing from the pick is stored when:
  /// - a file's type isn't known: throws [UnsupportedPlanDocument] naming
  ///   the first such file;
  /// - a limit would be passed (S02-10 AC5), counting every file already
  ///   attached: throws [AttachmentLimitExceeded]. The limits are checked
  ///   before anything is copied, and again with the copies' real sizes;
  /// - a copy or the save fails: the error is rethrown.
  /// The pick's copies are deleted in each case. The rows and links are
  /// written in one transaction (S02-11 AC11).
  Future<List<Document>> attachFiles(
    String draftId,
    List<PickedFile> files,
  ) async {
    if (files.isEmpty) return const [];
    final draft = await _draft(draftId);
    final picks = _checkTypes(files);
    _checkLimits(await _sizes(draftId), [
      for (final pick in picks) (name: pick.name, bytes: pick.file.sizeBytes),
    ]);
    final copies = await _copy(draft.propertyId, picks);
    try {
      return await db.transaction(() async {
        final current = await _draft(draftId);
        _checkLimits(await _sizes(draftId), _copiedSizes(copies));
        final added = [
          for (final copy in copies) await _addRow(current.propertyId, copy),
        ];
        await planDocuments.link(draftId, [for (final d in added) d.id]);
        return added;
      });
    } catch (_) {
      await _deleteCopies(copies);
      rethrow;
    }
  }

  /// Replaces the draft's file [documentId] with [file], which takes its
  /// place in the list (S02-10 AC6). The old file is unlinked and, when no
  /// other version links it, soft-deleted and its copy deleted after the
  /// commit. The checks and failures are those of [attachFiles], with the
  /// old file left out of the limits.
  ///
  /// Throws an [ArgumentError] when [documentId] isn't one of the draft's
  /// files; nothing changes then.
  Future<Document> replaceFile(
    String draftId,
    String documentId,
    PickedFile file,
  ) async {
    final draft = await _draft(draftId);
    if (!(await planDocuments.linksFor(draftId))
        .any((l) => l.documentId == documentId)) {
      throw ArgumentError.value(documentId, 'documentId', 'not attached');
    }
    final pick = _checkTypes([file]).single;
    _checkLimits(await _sizes(draftId, except: documentId), [
      (name: pick.name, bytes: file.sizeBytes),
    ]);
    final copies = await _copy(draft.propertyId, [pick]);
    final Document replacement;
    final Document? released;
    try {
      (replacement, released) = await db.transaction(() async {
        final current = await _draft(draftId);
        final links = await planDocuments.linksFor(draftId);
        final index = links.indexWhere((l) => l.documentId == documentId);
        if (index < 0) {
          throw ArgumentError.value(documentId, 'documentId', 'not attached');
        }
        _checkLimits(
          await _sizes(draftId, except: documentId),
          _copiedSizes(copies),
        );
        final document = await _addRow(current.propertyId, copies.single);
        await planDocuments.unlink(draftId, documentId);
        await planDocuments.link(draftId, [document.id]);
        await planDocuments.move(draftId, document.id, index + 1);
        return (document, await planDocuments.release(documentId));
      });
    } catch (_) {
      await _deleteCopies(copies);
      rethrow;
    }
    if (released != null) await _deleteDocumentCopy(released);
    return replacement;
  }

  /// Removes the draft's file [documentId] from its list (S02-10 AC6). The
  /// others keep their order, at positions 1 to n. The file is soft-deleted
  /// and its copy deleted after the commit only when no other version links
  /// it (S02-12). Does nothing when it isn't one of the draft's files.
  Future<void> removeFile(String draftId, String documentId) async {
    final released = await db.transaction(() async {
      await _draft(draftId);
      final links = await planDocuments.linksFor(draftId);
      if (!links.any((l) => l.documentId == documentId)) return null;
      await planDocuments.unlink(draftId, documentId);
      return planDocuments.release(documentId);
    });
    if (released != null) await _deleteDocumentCopy(released);
  }

  /// Removes every file from the draft's list (S02-11 AC4), each as
  /// [removeFile] removes one, in one transaction.
  Future<void> removeAllFiles(String draftId) async {
    final released = await db.transaction(() async {
      await _draft(draftId);
      return _releaseAll(draftId);
    });
    await _deleteDocumentCopies(released);
  }

  /// Moves the draft's file [documentId] to [position] (1 to n) in its list,
  /// whatever each file's kind (S02-11 AC3). Positions stay 1 to n.
  ///
  /// Throws an [ArgumentError] when it isn't one of the draft's files, or a
  /// [RangeError] for a position outside 1 to n.
  Future<void> moveFile(String draftId, String documentId, int position) =>
      db.transaction(() async {
        await _draft(draftId);
        await planDocuments.move(draftId, documentId, position);
      });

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
        final stored = PropertyFields.of(property);
        await properties.update(
          property.id,
          stored.copyWith(
            // A new County among the additional counties leaves them, by the
            // form's rule (S03-29 AC25); an unchanged County leaves the
            // stored list as it is (D16). The accounts aren't touched (O18).
            additionalCounties: values.countyFips == stored.countyFips
                ? stored.additionalCounties
                : withoutCounty(stored.additionalCounties, values.countyFips),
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

  /// Finishes step 4: the saved step becomes 5. A ticked activity with no
  /// practice doesn't stop it: step 4 and Review advise instead (S02-19
  /// AC11, NFR-15).
  Future<void> completePracticesStep(String draftId) =>
      db.transaction(() async {
        await _draft(draftId);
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
      return _releaseAll(draftId);
    });
    await _deleteDocumentCopies(released);
  }

  /// The property's "Edit plan" draft (S02-13), started from its active
  /// version on first use ([PlanRepository.startEdit]). Null when the
  /// property has no saved plan to edit; no draft is created then.
  Future<PlanVersion?> openEditDraft(String propertyId) async {
    final versions = await plans.getVersions(propertyId);
    if (!versions.any((v) => v.status == PlanVersionStatus.active)) {
      return null;
    }
    return plans.startEdit(propertyId);
  }

  /// Saves the "Edit plan" draft [draftId] in place or as a new version
  /// (S02-12), as [PlanRepository.saveEdit] does, then deletes the copies of
  /// the files it released. Throws as that does, changing nothing.
  Future<PlanEditResult> saveEdit(
    String draftId, {
    DateTime? effectiveFrom,
    String? changeNote,
  }) async {
    final result = await plans.saveEdit(
      draftId,
      effectiveFrom: effectiveFrom,
      changeNote: changeNote,
    );
    await _deleteDocumentCopies(result.releasedFiles);
    return result;
  }

  /// Whether the "Edit plan" draft [draftId] says the same about the plan
  /// as the version it is based on (`editDraftUnchanged`, S03-30 AC1). False
  /// when the draft, or the version it is based on, is gone.
  Future<bool> isEditUnchanged(String draftId) async {
    final draft = await plans.getVersion(draftId);
    final baseId = draft?.basedOnVersionId;
    if (draft == null || baseId == null) return false;
    final base = await plans.getVersion(baseId);
    if (base == null) return false;
    return editDraftUnchanged(
      base: await _editContent(base),
      draft: await _editContent(draft),
    );
  }

  Future<PlanEditContent> _editContent(PlanVersion version) async =>
      PlanEditContent(
        startYear: version.startYear,
        endYear: version.endYear,
        targetSpecies: version.targetSpecies,
        preparer: version.preparer,
        preparedByOwner: version.preparedByOwner,
        activities: version.activities,
        practices: [
          for (final p in await plans.getPractices(version.id)) p.toInfo(),
        ],
        documentIds: [
          for (final l in await planDocuments.linksFor(version.id))
            l.documentId,
        ],
      );

  /// Discards the "Edit plan" draft [draftId] (S02-12 AC14), as
  /// [PlanRepository.discardEdit] does, then deletes the copies of the
  /// files attached during the edit that no other version links. The saved
  /// plan and its files don't change.
  Future<void> discardEdit(String draftId) async {
    await _deleteDocumentCopies(await plans.discardEdit(draftId));
  }

  /// Unlinks every file of [versionId] and soft-deletes each one no other
  /// version links. Returns those files, whose copies are deleted after the
  /// commit.
  Future<List<Document>> _releaseAll(String versionId) async {
    final released = <Document>[];
    for (final id in await planDocuments.unlinkAll(versionId)) {
      final document = await planDocuments.release(id);
      if (document != null) released.add(document);
    }
    return released;
  }

  /// The checked [files], or [UnsupportedPlanDocument] for the first one
  /// whose type isn't known.
  List<_Pick> _checkTypes(List<PickedFile> files) {
    final picks = [for (final file in files) _Pick(file)];
    for (final pick in picks) {
      if (pick.type == null) throw UnsupportedPlanDocument(pick.name);
    }
    return picks;
  }

  /// The sizes of the files linked to [versionId], leaving out [except].
  Future<List<int>> _sizes(String versionId, {String? except}) async => [
    for (final document in await planDocuments.documentsFor(versionId))
      if (document.id != except) document.sizeBytes ?? 0,
  ];

  static void _checkLimits(List<int> attached, List<PickedSize> picked) {
    final message = checkAttachmentLimits(
      attachedSizes: attached,
      pickedSizes: picked,
    );
    if (message != null) throw AttachmentLimitExceeded(message);
  }

  static List<PickedSize> _copiedSizes(List<_Copy> copies) => [
    for (final copy in copies) (name: copy.pick.name, bytes: copy.sizeBytes),
  ];

  /// Copies [picks] into app storage, in order. If one fails, the copies
  /// made so far are deleted and the error is rethrown; a file past the
  /// per-file limit gives [AttachmentLimitExceeded].
  Future<List<_Copy>> _copy(String propertyId, List<_Pick> picks) async {
    final copies = <_Copy>[];
    try {
      for (final pick in picks) {
        final key = FileKey(
          kind: FileKind.planFile,
          propertyId: propertyId,
          rowId: pick.documentId,
          extension: pick.extension,
        );
        final size = await store.save(key, pick.limited);
        // The copy's SHA-256, read back from the store: with the row id,
        // the file's identity (D12, S03-7 AC13).
        copies.add((
          pick: pick,
          key: key,
          sizeBytes: size,
          contentHash: await store.sha256Of(key),
        ));
      }
    } on _TooLarge catch (e) {
      await _deleteCopies(copies);
      throw AttachmentLimitExceeded(fileTooLargeMessage(e.name));
    } catch (_) {
      await _deleteCopies(copies);
      rethrow;
    }
    return copies;
  }

  Future<Document> _addRow(String propertyId, _Copy copy) => documents.add(
    id: copy.pick.documentId,
    propertyId: propertyId,
    kind: DocumentKind.planSource,
    fileName: copy.pick.name,
    // Still written, never read (S03-23 AC2): the path the store builds.
    localPath: copy.key.relativePath,
    mimeType: copy.pick.type!.mimeType,
    sizeBytes: copy.sizeBytes,
    contentHash: copy.contentHash,
  );

  Future<void> _deleteCopies(List<_Copy> copies) async {
    for (final copy in copies) {
      await _deleteCopy(copy.key);
    }
  }

  /// Deletes the copies of released [documents], at the paths the store
  /// builds from their ids: a stored path is never used (S03-23 AC4).
  Future<void> _deleteDocumentCopies(List<Document> documents) async {
    for (final document in documents) {
      await _deleteDocumentCopy(document);
    }
  }

  /// A document whose ids or extension can't name a file has no copy the
  /// store can reach; the start-up sweep takes care of strays.
  Future<void> _deleteDocumentCopy(Document document) async {
    final key = document.fileKey;
    if (key != null) await _deleteCopy(key);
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
  Future<void> _deleteCopy(FileKey key) async {
    try {
      await store.delete(key);
    } on Object {
      // Left behind; the row that pointed to it is already gone or deleted.
    }
  }
}
