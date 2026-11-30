import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/frequency.dart';
import '../../domain/plan_edit_rules.dart';
import '../../domain/plan_rules.dart';
import '../../domain/practice_unit.dart';
import '../../domain/text_input.dart';
import '../../domain/timing_window.dart';
import '../database.dart';
import '../mappers.dart';
import 'log_entry_repository.dart';
import 'plan_document_repository.dart';
import 'stamped_repository.dart';

/// The fields a user edits on a planned practice (PLN-2, SCH-1).
final class PracticeFields {
  PracticeFields({
    required this.activity,
    required this.description,
    required this.unit,
    this.targetAmount,
    this.location,
    this.catalogKey,
    List<int> years = const [],
    TimingWindow? window,
    this.frequency = Frequency.once,
  }) : years = List.unmodifiable(years),
       window = window ?? TimingWindow.yearRound;

  final Activity activity;
  final String description;
  final PracticeUnit unit;

  /// Null for no target.
  final double? targetAmount;
  final String? location;

  /// The catalog entry it came from; null for a custom practice.
  final String? catalogKey;

  /// Empty means every plan year.
  final List<int> years;
  final TimingWindow window;
  final Frequency frequency;
}

/// What [PlanRepository.saveEdit] did (S02-12).
final class PlanEditResult {
  const PlanEditResult({
    required this.version,
    required this.inPlace,
    this.releasedFiles = const [],
  });

  /// The saved version: the edited one when [inPlace], else the new one.
  final PlanVersion version;

  /// Whether the edit was saved in place (no work was logged under the
  /// version) rather than as a new version.
  final bool inPlace;

  /// The files that no version or draft links any more, which were
  /// soft-deleted, as they were before. The caller deletes their copies
  /// after the commit (`PlanImportService.saveEdit` does).
  final List<Document> releasedFiles;

  /// Where [releasedFiles]' copies are, as the file store builds the paths
  /// from their ids (S03-23); a file it can't name is left out.
  List<String> get releasedPaths => [
    for (final document in releasedFiles)
      if (document.fileKey case final key?) key.relativePath,
  ];

  @override
  String toString() =>
      'PlanEditResult(v${version.versionNumber}, inPlace: $inPlace)';
}

/// Plan versions and their practices: the import draft, saving it as a
/// plan, editing a saved plan, and reading versions for the year rules.
class PlanRepository extends StampedRepository {
  PlanRepository(super.db, {required super.clock, required super.currentUserId})
    : _files = PlanDocumentRepository(
        db,
        clock: clock,
        currentUserId: currentUserId,
      ),
      _entries = LogEntryRepository(
        db,
        clock: clock,
        currentUserId: currentUserId,
      );

  /// The versions' file links, which edits copy and replace (S02-12).
  final PlanDocumentRepository _files;

  /// The entries, which move to the version in effect on their date when
  /// an edit changes the effective dates (PLN-9).
  final LogEntryRepository _entries;

  SimpleSelectStatement<$PlanVersionsTable, PlanVersion> _draftOf(
    String propertyId,
  ) => db.select(db.planVersions)
    ..where(
      (v) =>
          v.propertyId.equals(propertyId) &
          v.status.equalsValue(PlanVersionStatus.draft) &
          v.basedOnVersionId.isNull() &
          v.deletedAt.isNull(),
    )
    ..orderBy([
      (v) => OrderingTerm.asc(v.createdAt),
      (v) => OrderingTerm.asc(v.id),
    ])
    ..limit(1);

  /// The property's import draft, creating it on first use (IMP-2): status
  /// draft, the next version number (1 for a new plan) and import step 1.
  /// Later calls return the same draft.
  Future<PlanVersion> getOrCreateDraft(String propertyId) async {
    final s = await stamp();
    return db.transaction(() async {
      final existing = await _draftOf(propertyId).getSingleOrNull();
      if (existing != null) return existing;
      final highest = db.planVersions.versionNumber.max();
      final query = db.selectOnly(db.planVersions)
        ..addColumns([highest])
        ..where(
          db.planVersions.propertyId.equals(propertyId) &
              db.planVersions.deletedAt.isNull(),
        );
      final last = await query.map((row) => row.read(highest)).getSingle();
      return db
          .into(db.planVersions)
          .insertReturning(
            PlanVersionsCompanion.insert(
              id: newId(),
              createdAt: s.at,
              createdBy: s.by,
              updatedAt: s.at,
              updatedBy: s.by,
              propertyId: propertyId,
              versionNumber: (last ?? 0) + 1,
              status: PlanVersionStatus.draft,
              importStep: const Value(1),
            ),
          );
    });
  }

  /// The property's import draft, or null when there is none.
  Stream<PlanVersion?> watchDraft(String propertyId) =>
      _draftOf(propertyId).watchSingleOrNull();

  /// The property's import draft, or null when there is none.
  Future<PlanVersion?> getDraft(String propertyId) =>
      _draftOf(propertyId).getSingleOrNull();

  // Editing a saved plan (S02-12, PLN-7, PLN-9).

  SimpleSelectStatement<$PlanVersionsTable, PlanVersion> _editDraftOf(
    String propertyId,
  ) => db.select(db.planVersions)
    ..where(
      (v) =>
          v.propertyId.equals(propertyId) &
          v.status.equalsValue(PlanVersionStatus.draft) &
          v.basedOnVersionId.isNotNull() &
          v.deletedAt.isNull(),
    )
    ..orderBy([
      (v) => OrderingTerm.asc(v.createdAt),
      (v) => OrderingTerm.asc(v.id),
    ])
    ..limit(1);

  /// The property's "Edit plan" draft, or null when there is none.
  Stream<PlanVersion?> watchEditDraft(String propertyId) =>
      _editDraftOf(propertyId).watchSingleOrNull();

  /// The property's "Edit plan" draft, or null when there is none.
  Future<PlanVersion?> getEditDraft(String propertyId) =>
      _editDraftOf(propertyId).getSingleOrNull();

  /// The property's active version (the latest saved one), or null.
  Future<PlanVersion?> _activeVersionOf(String propertyId) =>
      (db.select(db.planVersions)
            ..where(
              (v) =>
                  v.propertyId.equals(propertyId) &
                  v.status.equalsValue(PlanVersionStatus.active) &
                  v.deletedAt.isNull(),
            )
            ..orderBy([(v) => OrderingTerm.desc(v.versionNumber)])
            ..limit(1))
          .getSingleOrNull();

  /// Starts editing the property's plan (S02-12 AC1): a draft based on the
  /// active version, with the next version number and import step 1. It
  /// copies the version's plan fields and activities, links the same files
  /// in the same order (the documents and their copies aren't copied), and
  /// copies each practice with a new row id, the same `practiceKey` (PLN-8)
  /// and the same sort order. The active version doesn't change. Later
  /// calls return the same draft.
  ///
  /// Throws a [StateError] when the property has no active version.
  Future<PlanVersion> startEdit(String propertyId) async {
    final s = await stamp();
    return db.transaction(() async {
      final existing = await getEditDraft(propertyId);
      if (existing != null) return existing;
      final base = await _activeVersionOf(propertyId);
      if (base == null) {
        throw StateError('Property $propertyId has no active plan to edit');
      }
      final draft = await db
          .into(db.planVersions)
          .insertReturning(
            PlanVersionsCompanion.insert(
              id: newId(),
              createdAt: s.at,
              createdBy: s.by,
              updatedAt: s.at,
              updatedBy: s.by,
              propertyId: propertyId,
              versionNumber: await _nextVersionNumber(propertyId),
              status: PlanVersionStatus.draft,
              startYear: Value(base.startYear),
              endYear: Value(base.endYear),
              targetSpecies: Value(base.targetSpecies),
              preparer: Value(base.preparer),
              preparedByOwner: Value(base.preparedByOwner),
              activities: Value(base.activities),
              basedOnVersionId: Value(base.id),
              importStep: const Value(1),
            ),
          );
      for (final practice in await getPractices(base.id)) {
        await db
            .into(db.plannedPractices)
            .insert(
              _practiceRow(
                practice,
                id: newId(),
                versionId: draft.id,
                stamp: s,
              ),
            );
      }
      final links = await _files.linksFor(base.id);
      if (links.isNotEmpty) {
        await _files.link(draft.id, [for (final l in links) l.documentId]);
      }
      return draft;
    });
  }

  /// One more than the property's highest version number (deleted versions
  /// left out), or 1.
  Future<int> _nextVersionNumber(String propertyId) async {
    final highest = db.planVersions.versionNumber.max();
    final query = db.selectOnly(db.planVersions)
      ..addColumns([highest])
      ..where(
        db.planVersions.propertyId.equals(propertyId) &
            db.planVersions.deletedAt.isNull(),
      );
    final last = await query.map((row) => row.read(highest)).getSingle();
    return (last ?? 0) + 1;
  }

  /// A new row in version [versionId] with [practice]'s fields, key and
  /// sort order.
  static PlannedPracticesCompanion _practiceRow(
    PlannedPractice practice, {
    required String id,
    required String versionId,
    required Stamp stamp,
  }) => PlannedPracticesCompanion.insert(
    id: id,
    createdAt: stamp.at,
    createdBy: stamp.by,
    updatedAt: stamp.at,
    updatedBy: stamp.by,
    planVersionId: versionId,
    practiceKey: practice.practiceKey,
    activity: practice.activity,
    catalogKey: Value(practice.catalogKey),
    description: practice.description,
    targetAmount: Value(practice.targetAmount),
    unit: practice.unit,
    location: Value(practice.location),
    years: Value(practice.years),
    windowStartMonth: practice.windowStartMonth,
    windowEndMonth: practice.windowEndMonth,
    frequencyKind: practice.frequencyKind,
    frequencyCount: Value(practice.frequencyCount),
    sortOrder: practice.sortOrder,
  );

  /// Whether [a] and [b] have the same editable fields and sort order.
  static bool _samePractice(PlannedPractice a, PlannedPractice b) =>
      a.activity == b.activity &&
      a.catalogKey == b.catalogKey &&
      a.description == b.description &&
      a.targetAmount == b.targetAmount &&
      a.unit == b.unit &&
      a.location == b.location &&
      a.years.join(',') == b.years.join(',') &&
      a.windowStartMonth == b.windowStartMonth &&
      a.windowEndMonth == b.windowEndMonth &&
      a.frequencyKind == b.frequencyKind &&
      a.frequencyCount == b.frequencyCount &&
      a.sortOrder == b.sortOrder;

  /// Whether work is logged under version [versionId] (PLN-7, Q25): an
  /// entry that isn't deleted, planned or unplanned, whose
  /// `plan_version_id` is the version, or an active Done mark for one of
  /// its practices' keys for a year Y whose targets the version sets
  /// (`versionForYear(Y, today)`, Q92), today being the clock's local date.
  /// Only then is an edit saved as a new version.
  ///
  /// Throws a [StateError] when there is no such version.
  Future<bool> hasWorkLogged(String versionId) async {
    final version = await getVersion(versionId);
    if (version == null) throw StateError('No plan version $versionId');
    final entries = db.logEntries;
    final entryCount = entries.id.count();
    final entryQuery = db.selectOnly(entries)
      ..addColumns([entryCount])
      ..where(
        entries.planVersionId.equals(versionId) & entries.deletedAt.isNull(),
      );
    if (await entryQuery.map((row) => row.read(entryCount)!).getSingle() > 0) {
      return true;
    }
    final keys = [for (final p in await getPractices(versionId)) p.practiceKey];
    if (keys.isEmpty) return false;
    final marks =
        await (db.select(db.practiceCompletions)..where(
              (m) =>
                  m.propertyId.equals(version.propertyId) &
                  m.practiceKey.isIn(keys) &
                  m.deletedAt.isNull(),
            ))
            .get();
    if (marks.isEmpty) return false;
    final today = dateOnly((await stamp()).at.toLocal());
    final versions = [
      for (final v in await getVersions(version.propertyId)) v.toInfo(),
    ];
    // Q92: a mark for year Y counts only under the version that sets Y's
    // targets.
    return marks.any(
      (m) => versionForYear(versions, m.year, today)?.id == versionId,
    );
  }

  /// The edit draft [draftId] and the active version it is based on.
  ///
  /// Throws a [StateError] when [draftId] isn't an "Edit plan" draft, or
  /// its version is no longer the active one.
  Future<(PlanVersion, PlanVersion)> _editDraftAndBase(String draftId) async {
    final draft = await getVersion(draftId);
    final baseId = draft?.basedOnVersionId;
    if (draft == null ||
        draft.status != PlanVersionStatus.draft ||
        baseId == null) {
      throw StateError('No plan edit draft $draftId');
    }
    final base = await getVersion(baseId);
    if (base == null || base.status != PlanVersionStatus.active) {
      throw StateError('Version $baseId is no longer the active plan');
    }
    return (draft, base);
  }

  /// Saves the edit draft [draftId] (S02-12, PLN-7), in one transaction.
  ///
  /// With no work logged under the version it is based on
  /// ([hasWorkLogged]), the edit is saved **in place** (AC5, AC6):
  /// - the version takes the draft's plan fields and activities, and keeps
  ///   its number and status. Version 1 is in effect from Jan 1 of its
  ///   start year; a later version keeps its effective date;
  /// - practices are matched by `practiceKey`: a kept one keeps its row,
  ///   the draft's new ones are added, and the ones it dropped are
  ///   soft-deleted. Sort orders follow the draft;
  /// - the version links the draft's files, in the draft's order;
  /// - the draft, its practices and its links are soft-deleted, and so is
  ///   each file no version or draft links any more. It is in
  ///   [PlanEditResult.releasedFiles], to delete its copy after the commit;
  /// - [effectiveFrom] and [changeNote] are ignored.
  ///
  /// With work logged, it is saved as a **new version** (AC7): the old
  /// version is superseded the day before [effectiveFrom], and the draft
  /// becomes the active version from [effectiveFrom], with the trimmed
  /// [changeNote]. Each version keeps its own files (PLN-3).
  ///
  /// Either way, entries move to the version in effect on their start
  /// date (PLN-9, AC8).
  ///
  /// Throws, changing nothing:
  /// - a [PlanValidationException] when the draft has no start year or
  ///   its end year is before it ([checkPlanYears]). A draft with no
  ///   activities, or an activity with no practice, is saved (S02-19
  ///   AC12, NFR-15);
  /// - a [PlanEditException] when a new version's [effectiveFrom] or
  ///   [changeNote] isn't valid ([validateNewVersion], today being the
  ///   clock's local date);
  /// - a [StateError] when [draftId] isn't an edit draft or its version is
  ///   no longer the active one.
  Future<PlanEditResult> saveEdit(
    String draftId, {
    DateTime? effectiveFrom,
    String? changeNote,
  }) async {
    final s = await stamp();
    return db.transaction(() async {
      final (draft, base) = await _editDraftAndBase(draftId);
      checkPlanYears(startYear: draft.startYear, endYear: draft.endYear);
      final PlanEditResult result;
      if (await hasWorkLogged(base.id)) {
        final errors = validateNewVersion(
          effectiveFrom: effectiveFrom,
          previousEffectiveFrom: base.effectiveFrom!,
          changeNote: changeNote,
          today: dateOnly(s.at.toLocal()),
        );
        if (!errors.isValid) throw PlanEditException(errors);
        result = await _saveAsNewVersion(
          draft,
          base,
          effectiveFrom: dateOnly(effectiveFrom!),
          changeNote: trimToNull(changeNote!)!,
          stamp: s,
        );
      } else {
        result = await _saveInPlace(draft, base, s);
      }
      await _applyTimeline(base.propertyId);
      await _entries.reassignEntryVersions(base.propertyId);
      return PlanEditResult(
        version: (await getVersion(result.version.id))!,
        inPlace: result.inPlace,
        releasedFiles: result.releasedFiles,
      );
    });
  }

  /// Gives each of the property's saved versions the number, status and
  /// `effective_to` that [planTimeline] works out (S02-12 AC7, D7). These
  /// are derived, so the rows aren't stamped, and only values that differ
  /// are written: running it again changes nothing. Call it inside the
  /// transaction that saved a version.
  Future<void> _applyTimeline(String propertyId) async {
    final saved = await getVersions(propertyId);
    final byId = {for (final v in saved) v.id: v};
    final timeline = planTimeline([
      for (final v in saved)
        TimelineVersion(
          id: v.id,
          effectiveFrom: v.effectiveFrom!,
          createdAt: v.createdAt,
        ),
    ]);
    for (final place in timeline) {
      final row = byId[place.id]!;
      if (row.versionNumber == place.versionNumber &&
          row.status == place.status &&
          row.effectiveTo == place.effectiveTo) {
        continue;
      }
      await (db.update(
        db.planVersions,
      )..where((v) => v.id.equals(place.id))).write(
        PlanVersionsCompanion(
          versionNumber: Value(place.versionNumber),
          status: Value(place.status),
          effectiveTo: Value(place.effectiveTo),
        ),
      );
    }
  }

  Future<PlanEditResult> _saveInPlace(
    PlanVersion draft,
    PlanVersion base,
    Stamp s,
  ) async {
    final saved =
        await (db.update(
          db.planVersions,
        )..where((v) => v.id.equals(base.id))).writeReturning(
          PlanVersionsCompanion(
            updatedAt: Value(s.at),
            updatedBy: Value(s.by),
            startYear: Value(draft.startYear),
            endYear: Value(draft.endYear),
            targetSpecies: Value(draft.targetSpecies),
            preparer: Value(draft.preparer),
            preparedByOwner: Value(draft.preparedByOwner),
            activities: Value(draft.activities),
            effectiveFrom: base.versionNumber == 1
                ? Value(DateTime.utc(draft.startYear!))
                : const Value.absent(),
          ),
        );

    final basePractices = {
      for (final p in await getPractices(base.id)) p.practiceKey: p,
    };
    final draftPractices = await getPractices(draft.id);
    final draftKeys = {for (final p in draftPractices) p.practiceKey};
    for (final practice in draftPractices) {
      final kept = basePractices[practice.practiceKey];
      if (kept == null) {
        await db
            .into(db.plannedPractices)
            .insert(
              _practiceRow(practice, id: newId(), versionId: base.id, stamp: s),
            );
      } else if (!_samePractice(kept, practice)) {
        await (db.update(
          db.plannedPractices,
        )..where((p) => p.id.equals(kept.id))).write(
          PlannedPracticesCompanion(
            updatedAt: Value(s.at),
            updatedBy: Value(s.by),
            activity: Value(practice.activity),
            catalogKey: Value(practice.catalogKey),
            description: Value(practice.description),
            targetAmount: Value(practice.targetAmount),
            unit: Value(practice.unit),
            location: Value(practice.location),
            years: Value(practice.years),
            windowStartMonth: Value(practice.windowStartMonth),
            windowEndMonth: Value(practice.windowEndMonth),
            frequencyKind: Value(practice.frequencyKind),
            frequencyCount: Value(practice.frequencyCount),
            sortOrder: Value(practice.sortOrder),
          ),
        );
      }
    }
    for (final dropped in basePractices.values) {
      if (draftKeys.contains(dropped.practiceKey)) continue;
      await (db.update(
        db.plannedPractices,
      )..where((p) => p.id.equals(dropped.id))).write(
        PlannedPracticesCompanion(
          updatedAt: Value(s.at),
          updatedBy: Value(s.by),
          deletedAt: Value(s.at),
        ),
      );
    }

    final draftFiles = [
      for (final l in await _files.linksFor(draft.id)) l.documentId,
    ];
    final removed = await _files.replaceLinks(base.id, draftFiles);
    await discardDraft(draft.id);
    await _files.unlinkAll(draft.id);
    final released = <Document>[];
    for (final documentId in removed) {
      final document = await _files.release(documentId);
      if (document != null) released.add(document);
    }
    return PlanEditResult(
      version: saved.single,
      inPlace: true,
      releasedFiles: released,
    );
  }

  Future<PlanEditResult> _saveAsNewVersion(
    PlanVersion draft,
    PlanVersion base, {
    required DateTime effectiveFrom,
    required String changeNote,
    required Stamp stamp,
  }) async {
    final s = stamp;
    // The base version's status and effective_to come from [planTimeline]
    // ([_applyTimeline]), so it isn't written or stamped here (D7). The
    // draft leaves draft status; the timeline gives its number and status.
    final saved =
        await (db.update(
          db.planVersions,
        )..where((v) => v.id.equals(draft.id))).writeReturning(
          PlanVersionsCompanion(
            updatedAt: Value(s.at),
            updatedBy: Value(s.by),
            status: const Value(PlanVersionStatus.active),
            effectiveFrom: Value(effectiveFrom),
            changeNote: Value(changeNote),
            importStep: const Value(null),
          ),
        );
    return PlanEditResult(version: saved.single, inPlace: false);
  }

  /// Discards the edit draft [draftId] (S02-12 AC14), in one transaction:
  /// the draft, its practices and its file links are soft-deleted, and so
  /// is each file attached during the edit that no other version links.
  /// The version it is based on, and its files, don't change. Returns the
  /// released files, whose copies are deleted after the commit
  /// (`PlanImportService.discardEdit` does).
  ///
  /// Throws a [StateError] when [draftId] isn't an "Edit plan" draft.
  Future<List<Document>> discardEdit(String draftId) =>
      db.transaction(() async {
        final draft = await getVersion(draftId);
        if (draft == null ||
            draft.status != PlanVersionStatus.draft ||
            draft.basedOnVersionId == null) {
          throw StateError('No plan edit draft $draftId');
        }
        await discardDraft(draftId);
        final released = <Document>[];
        for (final documentId in await _files.unlinkAll(draftId)) {
          final document = await _files.release(documentId);
          if (document != null) released.add(document);
        }
        return released;
      });

  /// The version [id], or null when there is none or it is deleted.
  Future<PlanVersion?> getVersion(String id) => _version(id).getSingleOrNull();

  /// The version [id], emitted again whenever it changes.
  Stream<PlanVersion?> watchVersion(String id) =>
      _version(id).watchSingleOrNull();

  SimpleSelectStatement<$PlanVersionsTable, PlanVersion> _version(String id) =>
      db.select(db.planVersions)
        ..where((v) => v.id.equals(id) & v.deletedAt.isNull());

  /// The property's saved versions (active and superseded, no drafts) by
  /// version number, for `versionForYear` and `versionInEffectOn`.
  Stream<List<PlanVersion>> watchVersions(String propertyId) =>
      _versionsOf(propertyId).watch();

  /// The property's saved versions (active and superseded, no drafts).
  Future<List<PlanVersion>> getVersions(String propertyId) =>
      _versionsOf(propertyId).get();

  SimpleSelectStatement<$PlanVersionsTable, PlanVersion> _versionsOf(
    String propertyId,
  ) => db.select(db.planVersions)
    ..where(
      (v) =>
          v.propertyId.equals(propertyId) &
          v.status.equalsValue(PlanVersionStatus.draft).not() &
          v.deletedAt.isNull(),
    )
    ..orderBy([(v) => OrderingTerm.asc(v.versionNumber)]);

  static const _protectedDraftColumns =
      'id, created_at, created_by, updated_at, updated_by, deleted_at, '
      'property_id, version_number, status, effective_from, effective_to';

  /// Applies [changes] (plan fields, chosen activities, source document,
  /// import step) to the draft [versionId] and returns it.
  ///
  /// Throws an [ArgumentError] when [changes] sets a column this repository
  /// manages (the common columns, property, version number, status and
  /// effective dates), and a [StateError] when [versionId] is not a draft.
  Future<PlanVersion> updateDraft(
    String versionId,
    PlanVersionsCompanion changes,
  ) async {
    if (changes.id.present ||
        changes.createdAt.present ||
        changes.createdBy.present ||
        changes.updatedAt.present ||
        changes.updatedBy.present ||
        changes.deletedAt.present ||
        changes.propertyId.present ||
        changes.versionNumber.present ||
        changes.status.present ||
        changes.effectiveFrom.present ||
        changes.effectiveTo.present) {
      throw ArgumentError.value(
        changes,
        'changes',
        'may not set $_protectedDraftColumns',
      );
    }
    final s = await stamp();
    final rows =
        await (db.update(db.planVersions)..where(
              (v) =>
                  v.id.equals(versionId) &
                  v.status.equalsValue(PlanVersionStatus.draft) &
                  v.deletedAt.isNull(),
            ))
            .writeReturning(
              changes.copyWith(updatedAt: Value(s.at), updatedBy: Value(s.by)),
            );
    if (rows.isEmpty) throw StateError('No draft $versionId');
    return rows.single;
  }

  /// The draft [versionId]. Throws a [StateError] when it is not a draft
  /// or is deleted: a saved plan's practices (and so past years' targets)
  /// never change in place; Sprint 2's edits make a new version (D01-2).
  Future<PlanVersion> _requireDraft(String versionId) async {
    final version = await getVersion(versionId);
    if (version == null || version.status != PlanVersionStatus.draft) {
      throw StateError(
        'Version $versionId is not a draft; its practices cannot change',
      );
    }
    return version;
  }

  /// The practice [practiceId], checking that it belongs to a draft (see
  /// [_requireDraft]). Throws a [StateError] when there is no such practice.
  Future<PlannedPractice> _requireDraftPractice(String practiceId) async {
    final practice =
        await (db.select(db.plannedPractices)
              ..where((p) => p.id.equals(practiceId) & p.deletedAt.isNull()))
            .getSingleOrNull();
    if (practice == null) throw StateError('No practice $practiceId');
    await _requireDraft(practice.planVersionId);
    return practice;
  }

  /// Adds a practice at the end of the draft [versionId] with a new
  /// `practiceKey` (PLN-8), a UUID v4 that differs from the row id.
  ///
  /// Throws a [StateError] when [versionId] is not a draft (D01-2).
  Future<PlannedPractice> addPractice(
    String versionId,
    PracticeFields fields,
  ) async {
    final s = await stamp();
    return db.transaction(() async {
      await _requireDraft(versionId);
      final highest = db.plannedPractices.sortOrder.max();
      final query = db.selectOnly(db.plannedPractices)
        ..addColumns([highest])
        ..where(
          db.plannedPractices.planVersionId.equals(versionId) &
              db.plannedPractices.deletedAt.isNull(),
        );
      final last = await query.map((row) => row.read(highest)).getSingle();
      return db
          .into(db.plannedPractices)
          .insertReturning(
            PlannedPracticesCompanion.insert(
              id: newId(),
              createdAt: s.at,
              createdBy: s.by,
              updatedAt: s.at,
              updatedBy: s.by,
              planVersionId: versionId,
              practiceKey: newId(),
              activity: fields.activity,
              catalogKey: Value(fields.catalogKey),
              description: fields.description,
              targetAmount: Value(fields.targetAmount),
              unit: fields.unit,
              location: Value(fields.location),
              years: Value(fields.years),
              windowStartMonth: fields.window.startMonth,
              windowEndMonth: fields.window.endMonth,
              frequencyKind: fields.frequency.kind,
              frequencyCount: Value(fields.frequency.count),
              sortOrder: (last ?? -1) + 1,
            ),
          );
    });
  }

  /// Replaces the fields of draft practice [practiceId] and returns it. Its
  /// `practiceKey`, version and place in the plan stay the same.
  ///
  /// Throws a [StateError] when there is no such practice or its version is
  /// not a draft (D01-2).
  Future<PlannedPractice> updatePractice(
    String practiceId,
    PracticeFields fields,
  ) async {
    final s = await stamp();
    return db.transaction(() async {
      await _requireDraftPractice(practiceId);
      final rows =
          await (db.update(db.plannedPractices)
                ..where((p) => p.id.equals(practiceId) & p.deletedAt.isNull()))
              .writeReturning(
                PlannedPracticesCompanion(
                  updatedAt: Value(s.at),
                  updatedBy: Value(s.by),
                  activity: Value(fields.activity),
                  catalogKey: Value(fields.catalogKey),
                  description: Value(fields.description),
                  targetAmount: Value(fields.targetAmount),
                  unit: Value(fields.unit),
                  location: Value(fields.location),
                  years: Value(fields.years),
                  windowStartMonth: Value(fields.window.startMonth),
                  windowEndMonth: Value(fields.window.endMonth),
                  frequencyKind: Value(fields.frequency.kind),
                  frequencyCount: Value(fields.frequency.count),
                ),
              );
      return rows.single;
    });
  }

  /// Marks draft practice [practiceId] deleted. The row stays, for sync.
  ///
  /// Throws a [StateError] when there is no such practice or its version is
  /// not a draft (D01-2).
  Future<void> deletePractice(String practiceId) async {
    final s = await stamp();
    await db.transaction(() async {
      await _requireDraftPractice(practiceId);
      await (db.update(
        db.plannedPractices,
      )..where((p) => p.id.equals(practiceId))).write(
        PlannedPracticesCompanion(
          updatedAt: Value(s.at),
          updatedBy: Value(s.by),
          deletedAt: Value(s.at),
        ),
      );
    });
  }

  /// Marks every practice of draft [versionId] under [activity] deleted and
  /// returns how many there were.
  ///
  /// Throws a [StateError] when [versionId] is not a draft (D01-2).
  Future<int> deletePracticesUnder(String versionId, Activity activity) async {
    final s = await stamp();
    return db.transaction(() async {
      await _requireDraft(versionId);
      return (db.update(db.plannedPractices)..where(
            (p) =>
                p.planVersionId.equals(versionId) &
                p.activity.equalsValue(activity) &
                p.deletedAt.isNull(),
          ))
          .write(
            PlannedPracticesCompanion(
              updatedAt: Value(s.at),
              updatedBy: Value(s.by),
              deletedAt: Value(s.at),
            ),
          );
    });
  }

  SimpleSelectStatement<$PlannedPracticesTable, PlannedPractice> _practices(
    String versionId,
  ) => db.select(db.plannedPractices)
    ..where((p) => p.planVersionId.equals(versionId) & p.deletedAt.isNull())
    ..orderBy([
      (p) => OrderingTerm.asc(p.sortOrder),
      (p) => OrderingTerm.asc(p.createdAt),
      (p) => OrderingTerm.asc(p.id),
    ]);

  /// The practices of version [versionId] in plan order.
  Stream<List<PlannedPractice>> watchPractices(String versionId) =>
      _practices(versionId).watch();

  /// The practices of version [versionId] in plan order.
  Future<List<PlannedPractice>> getPractices(String versionId) =>
      _practices(versionId).get();

  /// The practices of all the property's saved versions (no drafts), by
  /// version number and then plan order. Emits again when a version or a
  /// practice changes, e.g. when a draft is saved as the plan.
  Stream<List<PlannedPractice>> watchSavedPractices(String propertyId) =>
      _savedPractices(propertyId).watch();

  /// The practices of [watchSavedPractices], read once.
  Future<List<PlannedPractice>> getSavedPractices(String propertyId) =>
      _savedPractices(propertyId).get();

  Selectable<PlannedPractice> _savedPractices(String propertyId) {
    final p = db.plannedPractices;
    final v = db.planVersions;
    final query =
        db.select(p).join([innerJoin(v, v.id.equalsExp(p.planVersionId))])
          ..where(
            v.propertyId.equals(propertyId) &
                v.status.equalsValue(PlanVersionStatus.draft).not() &
                v.deletedAt.isNull() &
                p.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.asc(v.versionNumber),
            OrderingTerm.asc(p.sortOrder),
            OrderingTerm.asc(p.createdAt),
            OrderingTerm.asc(p.id),
          ]);
    return query.map((row) => row.readTable(p));
  }

  /// Marks the draft [versionId] and its practices deleted, in one
  /// transaction, and returns the draft as it was. Its source document is
  /// left to the caller, which also deletes the file (see
  /// `PlanImportService.discardDraft`).
  ///
  /// Throws a [StateError] when [versionId] is not a draft.
  Future<PlanVersion> discardDraft(String versionId) async {
    final s = await stamp();
    return db.transaction(() async {
      final draft = await getVersion(versionId);
      if (draft == null || draft.status != PlanVersionStatus.draft) {
        throw StateError('No draft $versionId');
      }
      final deleted = PlannedPracticesCompanion(
        updatedAt: Value(s.at),
        updatedBy: Value(s.by),
        deletedAt: Value(s.at),
      );
      await (db.update(db.plannedPractices)..where(
            (p) => p.planVersionId.equals(versionId) & p.deletedAt.isNull(),
          ))
          .write(deleted);
      await (db.update(
        db.planVersions,
      )..where((v) => v.id.equals(versionId))).write(
        PlanVersionsCompanion(
          updatedAt: Value(s.at),
          updatedBy: Value(s.by),
          deletedAt: Value(s.at),
        ),
      );
      return draft;
    });
  }

  /// Saves the draft [versionId] as the property's plan, in one
  /// transaction: status active, in effect from Jan 1 of its start year with
  /// no end, and no import step. Practices and their keys are unchanged.
  ///
  /// Throws a [PlanValidationException] when the draft is not complete (see
  /// [checkDraftComplete]) and a [StateError] when it is not a draft or the
  /// property already has an active plan (replacing a plan is Sprint 2).
  /// Nothing changes when it throws.
  Future<PlanVersion> activateDraft(String versionId) async {
    final s = await stamp();
    return db.transaction(() async {
      final draft = await getVersion(versionId);
      if (draft == null || draft.status != PlanVersionStatus.draft) {
        throw StateError('No draft $versionId');
      }
      checkDraftComplete(startYear: draft.startYear, endYear: draft.endYear);
      final active =
          await (db.select(db.planVersions)..where(
                (v) =>
                    v.propertyId.equals(draft.propertyId) &
                    v.status.equalsValue(PlanVersionStatus.active) &
                    v.deletedAt.isNull(),
              ))
              .get();
      if (active.isNotEmpty) {
        throw StateError('Property ${draft.propertyId} already has a plan');
      }
      final rows =
          await (db.update(
            db.planVersions,
          )..where((v) => v.id.equals(versionId))).writeReturning(
            PlanVersionsCompanion(
              status: const Value(PlanVersionStatus.active),
              effectiveFrom: Value(DateTime.utc(draft.startYear!)),
              importStep: const Value(null),
              updatedAt: Value(s.at),
              updatedBy: Value(s.by),
            ),
          );
      // Version number, status and effective_to (S02-12 AC7, D7).
      await _applyTimeline(draft.propertyId);
      return (await getVersion(rows.single.id))!;
    });
  }
}
