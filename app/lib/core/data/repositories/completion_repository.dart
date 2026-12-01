import 'package:drift/drift.dart';

import '../../domain/ids.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// Manual "Done" marks for practices without a target (LOG-5, Q5).
class CompletionRepository extends StampedRepository {
  CompletionRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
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
  ///
  /// The mark's id is [practiceCompletionId] (S03-25, D1), so every phone
  /// makes the same row. Marking again after an undo restores that row
  /// (clears `deleted_at`) rather than adding one. A live mark made before
  /// S03-25, with a random id, is kept and returned as it is.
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
      final id = practiceCompletionId(propertyId, practiceKey, year);
      final restored = await writer.update(
        db.practiceCompletions,
        id,
        const PracticeCompletionsCompanion(deletedAt: Value(null)),
        s,
      );
      if (restored != null) return restored;
      return writer.insert(
        db.practiceCompletions,
        PracticeCompletionsCompanion(
          id: Value(id),
          propertyId: Value(propertyId),
          practiceKey: Value(practiceKey),
          year: Value(year),
        ),
        s,
      );
    });
  }

  /// Removes the practice's done mark for [year] (soft delete).
  Future<void> undoDone(String propertyId, String practiceKey, int year) async {
    final s = await stamp();
    await db.transaction(() async {
      final marks = await (db.select(
        db.practiceCompletions,
      )..where((c) => _matches(c, propertyId, practiceKey, year))).get();
      for (final mark in marks) {
        await writer.softDelete(db.practiceCompletions, mark.id, s);
      }
    });
  }

  /// The property's active done marks for [year].
  Stream<List<PracticeCompletion>> watchCompletions(
    String propertyId,
    int year,
  ) => _completions(propertyId, year).watch();

  /// [watchCompletions]' rows, read once (S03-5's reminder sync).
  Future<List<PracticeCompletion>> getCompletions(
    String propertyId,
    int year,
  ) => _completions(propertyId, year).get();

  SimpleSelectStatement<$PracticeCompletionsTable, PracticeCompletion>
  _completions(String propertyId, int year) => db.select(db.practiceCompletions)
    ..where(
      (c) =>
          c.propertyId.equals(propertyId) &
          c.year.equals(year) &
          c.deletedAt.isNull(),
    )
    ..orderBy([
      (c) => OrderingTerm.asc(c.createdAt),
      (c) => OrderingTerm.asc(c.id),
    ]);
}
