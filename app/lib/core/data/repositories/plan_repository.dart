import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/frequency.dart';
import '../../domain/plan_rules.dart';
import '../../domain/practice_unit.dart';
import '../../domain/timing_window.dart';
import '../database.dart';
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

/// Plan versions and their practices: the import draft, saving it as a
/// plan, and reading versions for the year rules.
class PlanRepository extends StampedRepository {
  PlanRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  SimpleSelectStatement<$PlanVersionsTable, PlanVersion> _draftOf(
    String propertyId,
  ) => db.select(db.planVersions)
    ..where(
      (v) =>
          v.propertyId.equals(propertyId) &
          v.status.equalsValue(PlanVersionStatus.draft) &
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
      final practices = await getPractices(versionId);
      checkDraftComplete(
        startYear: draft.startYear,
        endYear: draft.endYear,
        activities: draft.activities,
        practiceActivities: [for (final p in practices) p.activity],
      );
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
              effectiveTo: const Value(null),
              importStep: const Value(null),
              updatedAt: Value(s.at),
              updatedBy: Value(s.by),
            ),
          );
      return rows.single;
    });
  }
}
