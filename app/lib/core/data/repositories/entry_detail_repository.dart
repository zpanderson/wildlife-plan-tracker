import 'package:drift/drift.dart';

import '../../domain/details/detail_values.dart';
import '../../domain/details/last_time.dart';
import '../../domain/details/work_details.dart';
import '../../domain/ids.dart';
import '../../domain/write_refusal.dart';
import '../database.dart';
import 'stamped_repository.dart';

export '../../domain/details/work_details.dart' show DetailKind;

/// What an entry form did to the answers about its job (S10-1, D41): what
/// it [opened] with and what it shows [now], as stored values by detail key
/// (`food_plot.crops`).
final class DetailChanges {
  const DetailChanges({
    this.opened = const {},
    required this.now,
    required this.kinds,
  });

  /// No questions asked, or none answered.
  static const none = DetailChanges(now: {}, kinds: {});

  /// The stored answers the form opened with, as
  /// [EntryDetailRepository.watchForEntry] gives them; empty for a new
  /// entry.
  final Map<String, String> opened;

  /// The answers of the questions the form asks. Null or blank is not
  /// answered. A key that isn't here is left as it is stored, so a form
  /// never has to pass on an answer it doesn't know (D16).
  final Map<String, String?> now;

  /// The kind of each question in [now]: what its value is checked as.
  final Map<String, DetailKind> kinds;

  /// The keys whose answer differs from the one the form opened with, with
  /// the new answer in its written form. A key with no kind compares
  /// exactly.
  Map<String, String?> get changed {
    String? clean(String key, String? value) => switch (kinds[key]) {
      null => value,
      final kind => storedDetailValue(kind, value),
    };
    return {
      for (final MapEntry(:key, :value) in now.entries)
        if (value != opened[key] &&
            clean(key, value) != clean(key, opened[key]))
          key: clean(key, value),
    };
  }
}

/// What a person said about each job (S10-1; D84; log details design 6.1):
/// the rows of `entry_details`, one per log entry and question.
///
/// Reading is tolerant (D16): every live answer is handed out as stored,
/// whatever its key or value; what a build can't read is the reader's to
/// leave out. Writing is strict (D11, D45), for the answers that changed
/// only, and always beside the entry: `EntryService` and `CensusService`
/// call [applyChanges], [softDeleteForEntry] and [restoreDeletedWith] in
/// the entry's transaction.
class EntryDetailRepository extends StampedRepository {
  EntryDetailRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// How many entries [forEntries] asks for in one query, well under
  /// SQLite's limit on parameters.
  static const _entriesPerQuery = 500;

  /// Entry [entryId]'s answers as stored, by detail key, unanswered ones
  /// left out; emitted again whenever they change.
  Stream<Map<String, String>> watchForEntry(String entryId) =>
      _answered([entryId]).watch().map((rows) => _byEntry(rows)[entryId] ?? {});

  /// The answers of each of [entryIds], as [watchForEntry] gives them, by
  /// entry id. An entry with no answer has an empty map.
  Future<Map<String, Map<String, String>>> forEntries(
    Iterable<String> entryIds,
  ) async {
    final ids = entryIds.toSet().toList();
    final details = {for (final id in ids) id: <String, String>{}};
    for (var i = 0; i < ids.length; i += _entriesPerQuery) {
      final some = ids.skip(i).take(_entriesPerQuery).toList();
      details.addAll(_byEntry(await _answered(some).get()));
    }
    return details;
  }

  /// Property [propertyId]'s live entries of practice [practiceKey] that
  /// have an answer (S11-2), in no order; emitted again whenever one
  /// changes. Which of them is "last time" is `lastTime`'s to say.
  Stream<List<AnsweredWork>> watchAnsweredWork(
    String propertyId,
    String practiceKey,
  ) {
    final d = db.entryDetails;
    final e = db.logEntries;
    final query =
        db.select(d).join([innerJoin(e, e.id.equalsExp(d.logEntryId))])
          ..where(
            e.propertyId.equals(propertyId) &
                e.practiceKey.equals(practiceKey) &
                e.deletedAt.isNull() &
                d.deletedAt.isNull() &
                d.value.isNotNull(),
          )
          ..orderBy([OrderingTerm.asc(d.updatedAt), OrderingTerm.asc(d.id)]);
    return query.watch().map((rows) {
      final entries = {
        for (final row in rows) row.readTable(e).id: row.readTable(e),
      };
      final answers = _byEntry([for (final row in rows) row.readTable(d)]);
      return [
        for (final entry in entries.values)
          AnsweredWork(
            entryId: entry.id,
            date: entry.startDate,
            createdAt: entry.createdAt,
            answers: answers[entry.id]!,
          ),
      ];
    });
  }

  /// The live, answered rows of [entryIds]. Of two rows for one question
  /// (another writer's; the app derives the id, so it makes one), the one
  /// changed last comes last and wins.
  SimpleSelectStatement<$EntryDetailsTable, EntryDetailRow> _answered(
    List<String> entryIds,
  ) => db.select(db.entryDetails)
    ..where(
      (d) =>
          d.logEntryId.isIn(entryIds) &
          d.deletedAt.isNull() &
          d.value.isNotNull(),
    )
    ..orderBy([
      (d) => OrderingTerm.asc(d.updatedAt),
      (d) => OrderingTerm.asc(d.id),
    ]);

  static Map<String, Map<String, String>> _byEntry(List<EntryDetailRow> rows) {
    final details = <String, Map<String, String>>{};
    for (final row in rows) {
      (details[row.logEntryId] ??= {})[row.detailKey] = row.value!;
    }
    return details;
  }

  /// Writes the answers of entry [entryId] that [changes] changed (D41),
  /// and returns whether anything was written. The entry itself isn't
  /// stamped (Q71).
  ///
  /// - A first answer inserts the question's row, with [entryDetailId]'s id
  ///   and the entry's property; a cleared one writes null and keeps the
  ///   row (D27); clearing what was never answered writes nothing.
  /// - A `choices` answer is the stored list with the changed options added
  ///   or removed ([mergeDetailChoices]).
  /// - Everything else stored, unknown keys and values included, stays as
  ///   it is (D16).
  ///
  /// Refused with [WriteRefused], writing nothing: `invalid` for a changed
  /// answer with a malformed key, no kind or a value not of its kind's
  /// shape (design 6.10); `gone` without a live entry.
  Future<bool> applyChanges(String entryId, DetailChanges changes) async {
    final changed = changes.changed;
    for (final MapEntry(:key, :value) in changed.entries) {
      final kind = changes.kinds[key];
      final problem = !isWellFormedDetailKey(key)
          ? 'is not a detail key'
          : kind == null
          ? 'is a question of no known kind'
          : value != null && !isStoredDetailValue(kind, value)
          ? 'has a value that is not a ${kind.name} answer'
          : null;
      if (problem != null) {
        throw WriteRefused(WriteRefusalReason.invalid, '$key $problem');
      }
    }
    if (changed.isEmpty) return false;
    final s = await stamp();
    return db.transaction(() async {
      final entry =
          await (db.select(db.logEntries)
                ..where((e) => e.id.equals(entryId) & e.deletedAt.isNull()))
              .getSingleOrNull();
      if (entry == null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live entry $entryId');
      }
      var wrote = false;
      for (final MapEntry(:key, :value) in changed.entries) {
        final id = entryDetailId(entryId, key);
        final row = await (db.select(
          db.entryDetails,
        )..where((d) => d.id.equals(id))).getSingleOrNull();
        final stored = row?.deletedAt == null ? row?.value : null;
        final next = changes.kinds[key] == DetailKind.choices
            ? mergeDetailChoices(
                stored: stored,
                opened: changes.opened[key],
                now: value,
              )
            : value;
        if (next == stored) continue;
        wrote = true;
        if (row == null) {
          await writer.insert(
            db.entryDetails,
            EntryDetailsCompanion(
              id: Value(id),
              propertyId: Value(entry.propertyId),
              logEntryId: Value(entryId),
              detailKey: Value(key),
              value: Value(next),
            ),
            s,
          );
        } else {
          await writer.update(
            db.entryDetails,
            id,
            EntryDetailsCompanion(
              value: Value(next),
              // An answer given again brings a deleted row back (D3).
              deletedAt: const Value(null),
            ),
            s,
          );
        }
      }
      return wrote;
    });
  }

  /// Marks entry [entryId]'s live details deleted at [at], the entry's own
  /// `deleted_at` (D3).
  Future<void> softDeleteForEntry(String entryId, DateTime at) async {
    final s = (at: at, by: (await stamp()).by);
    await db.transaction(() async {
      final rows =
          await (db.select(db.entryDetails)..where(
                (d) => d.logEntryId.equals(entryId) & d.deletedAt.isNull(),
              ))
              .get();
      for (final row in rows) {
        await writer.softDelete(db.entryDetails, row.id, s);
      }
    });
  }

  /// Undoes the delete at [deletedAt] for entry [entryId] (D3): clears
  /// `deleted_at` on its details that have exactly that time.
  Future<void> restoreDeletedWith(String entryId, DateTime deletedAt) async {
    final s = await stamp();
    await db.transaction(() async {
      final rows =
          await (db.select(db.entryDetails)..where(
                (d) =>
                    d.logEntryId.equals(entryId) &
                    d.deletedAt.equals(stampTime(deletedAt)),
              ))
              .get();
      for (final row in rows) {
        await writer.update(
          db.entryDetails,
          row.id,
          const EntryDetailsCompanion(deletedAt: Value(null)),
          s,
        );
      }
    });
  }
}
