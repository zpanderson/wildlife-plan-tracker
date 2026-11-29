import 'package:drift/drift.dart';

import '../database.dart';
import 'stamped_repository.dart';

/// Manual "Done" marks for practices without a target (LOG-5, Q5).
class CompletionRepository extends StampedRepository {
  CompletionRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  Expression<bool> _matches(
    $PracticeCompletionsTable c,
    String propertyId,
    String practiceKey,
    int year,
  ) =>
      c.propertyId.equals(propertyId) &
      c.practiceKey.equals(practiceKey) &
      c.year.equals(year) &
      c.deletedAt.isNull();

  /// Marks the practice done for [year] and returns the mark. Marking it
  /// again returns the same mark.
  Future<PracticeCompletion> markDone(
    String propertyId,
    String practiceKey,
    int year,
  ) async {
    final s = await stamp();
    return db.transaction(() async {
      final existing =
          await (db.select(db.practiceCompletions)
                ..where((c) => _matches(c, propertyId, practiceKey, year))
                ..limit(1))
              .getSingleOrNull();
      if (existing != null) return existing;
      return db
          .into(db.practiceCompletions)
          .insertReturning(
            PracticeCompletionsCompanion.insert(
              id: newId(),
              createdAt: s.at,
              createdBy: s.by,
              updatedAt: s.at,
              updatedBy: s.by,
              propertyId: propertyId,
              practiceKey: practiceKey,
              year: year,
            ),
          );
    });
  }

  /// Removes the practice's done mark for [year] (soft delete).
  Future<void> undoDone(String propertyId, String practiceKey, int year) async {
    final s = await stamp();
    await (db.update(
      db.practiceCompletions,
    )..where((c) => _matches(c, propertyId, practiceKey, year))).write(
      PracticeCompletionsCompanion(
        updatedAt: Value(s.at),
        updatedBy: Value(s.by),
        deletedAt: Value(s.at),
      ),
    );
  }

  /// The property's active done marks for [year].
  Stream<List<PracticeCompletion>> watchCompletions(
    String propertyId,
    int year,
  ) =>
      (db.select(db.practiceCompletions)
            ..where(
              (c) =>
                  c.propertyId.equals(propertyId) &
                  c.year.equals(year) &
                  c.deletedAt.isNull(),
            )
            ..orderBy([
              (c) => OrderingTerm.asc(c.createdAt),
              (c) => OrderingTerm.asc(c.id),
            ]))
          .watch();
}
