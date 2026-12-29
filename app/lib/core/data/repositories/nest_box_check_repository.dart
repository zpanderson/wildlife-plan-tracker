import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/census/nest_box_check.dart';
import '../../domain/ids.dart';
import '../../domain/text_input.dart' show maxLengthError;
import '../../domain/write_refusal.dart';
import '../census_fields.dart' show refuseInvalid;
import '../database.dart';
import 'entry_feature_repository.dart';
import 'stamped_repository.dart';

/// What was found in each box (S17-1; D78, D79; nest box design 5.3): the
/// rows of `nest_box_checks`, one per entry (a round) and box.
///
/// Every read is of live checks whose link and entry are live. A check of a
/// box deleted since is among them, as its round still lists it; the season
/// leaves it out (D38). Reading is tolerant (D16): a word or a species this
/// build doesn't know is handed out as stored.
///
/// `EntryService` deletes and restores the checks with their entry, and
/// [EntryFeatureRepository] with their link (D3).
class NestBoxCheckRepository extends StampedRepository {
  NestBoxCheckRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  late final _links = EntryFeatureRepository(
    db,
    clock: clock,
    currentUserId: currentUserId,
    changeSink: changeSink,
  );

  /// Entry [entryId]'s checks, in the order they were made; emitted again
  /// whenever one changes.
  Stream<List<BoxCheck>> watchForEntry(String entryId) =>
      _checks(db.logEntries.id.equals(entryId)).watch();

  /// Every check on property [propertyId], by the round's date, then in the
  /// order they were made; emitted again whenever one changes.
  Stream<List<BoxCheck>> watchForProperty(String propertyId) =>
      _checks(db.nestBoxChecks.propertyId.equals(propertyId)).watch();

  /// [watchForProperty], read once.
  Future<List<BoxCheck>> getForProperty(String propertyId) =>
      _checks(db.nestBoxChecks.propertyId.equals(propertyId)).get();

  Selectable<BoxCheck> _checks(Expression<bool> where) {
    final c = db.nestBoxChecks;
    final l = db.entryFeatures;
    final e = db.logEntries;
    final query =
        db.select(c).join([
            innerJoin(l, l.id.equalsExp(c.entryFeatureId)),
            innerJoin(e, e.id.equalsExp(l.logEntryId)),
          ])
          ..where(
            where &
                c.deletedAt.isNull() &
                l.deletedAt.isNull() &
                e.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.asc(e.startDate),
            OrderingTerm.asc(c.createdAt),
            OrderingTerm.asc(c.id),
          ]);
    return query.map((row) {
      final check = row.readTable(c);
      final link = row.readTable(l);
      return BoxCheck(
        id: check.id,
        entryId: link.logEntryId,
        featureId: link.mapFeatureId,
        date: row.readTable(e).startDate,
        createdAt: check.createdAt,
        updatedAt: check.updatedAt,
        finding: _finding(check),
      );
    });
  }

  /// Property [propertyId]'s round on the date [day] ("today's round",
  /// design 5.5): its live entry that starts that day and has a check, the
  /// one made last when there are two; null with none.
  Future<LogEntry?> roundOn(String propertyId, DateTime day) =>
      _roundOn(propertyId, day).getSingleOrNull();

  /// [roundOn], emitted again when an entry, a link or a check changes.
  Stream<LogEntry?> watchRoundOn(String propertyId, DateTime day) =>
      _roundOn(propertyId, day).watchSingleOrNull();

  Selectable<LogEntry> _roundOn(String propertyId, DateTime day) {
    final c = db.nestBoxChecks;
    final l = db.entryFeatures;
    final e = db.logEntries;
    final query =
        db.select(e).join([
            innerJoin(l, l.logEntryId.equalsExp(e.id), useColumns: false),
            innerJoin(c, c.entryFeatureId.equalsExp(l.id), useColumns: false),
          ])
          ..where(
            e.propertyId.equals(propertyId) &
                e.startDate.equalsValue(
                  DateTime.utc(day.year, day.month, day.day),
                ) &
                e.deletedAt.isNull() &
                l.deletedAt.isNull() &
                c.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.desc(e.createdAt), OrderingTerm.desc(e.id)])
          ..limit(1);
    return query.map((row) => row.readTable(e));
  }

  /// Saves [now] as what entry [entryId] found in box [featureId], in one
  /// transaction (the caller's when there is one), and returns the check as
  /// stored. The entry is linked to the box when it isn't yet.
  ///
  /// [opened] is what the screen opened with, null for a box it showed as
  /// not checked. Only the fields that differ from it are written (D41);
  /// of the actions, each one added or taken off (D16). With no [opened],
  /// another phone's live check keeps what [now] leaves blank, and one that
  /// was removed comes back holding [now] alone.
  ///
  /// Refused with [WriteRefused], writing nothing: `gone` without a live
  /// entry, or without the place on its property; also when the screen
  /// [opened] a check that is there no more; `invalid` for a changed field
  /// out of shape, a place that isn't a box ([boxTypes]) when it has no
  /// check yet, or an entry with a survey or a harvest record.
  Future<BoxCheck> save(
    String entryId,
    String featureId,
    BoxFinding now, {
    BoxFinding? opened,
  }) async {
    final s = await stamp();
    return db.transaction(() async {
      final linkId = EntryFeatureRepository.linkId(entryId, featureId);
      final id = nestBoxCheckId(linkId);
      final stored = await (db.select(
        db.nestBoxChecks,
      )..where((c) => c.id.equals(id))).getSingleOrNull();
      final live = stored != null && stored.deletedAt == null;
      if (opened != null && !live) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live check $id');
      }
      final link = await _links.link(entryId, featureId);
      if (!live) await _refuseNewCheck(entryId, featureId);

      final NestBoxChecksCompanion changes;
      if (live) {
        final was = opened ?? BoxFinding(status: stored.status);
        changes = _changes(was, now, stored: stored.actions);
      } else {
        changes = _all(now);
      }
      refuseInvalid(_errors(now), columns: changes.toColumns(false).keys);
      final row = stored == null
          ? await writer.insert(
              db.nestBoxChecks,
              changes.copyWith(
                id: Value(id),
                propertyId: Value(link.propertyId),
                entryFeatureId: Value(link.id),
              ),
              s,
            )
          : (await writer.update(
              db.nestBoxChecks,
              id,
              live ? changes : changes.copyWith(deletedAt: const Value(null)),
              s,
            ))!;
      final entry = await (db.select(
        db.logEntries,
      )..where((e) => e.id.equals(entryId))).getSingle();
      return BoxCheck(
        id: row.id,
        entryId: entryId,
        featureId: featureId,
        date: entry.startDate,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
        finding: _finding(row),
      );
    });
  }

  /// Removes entry [entryId]'s check of box [featureId] and keeps the link:
  /// the box reads "Not checked". Returns false, writing nothing, when it
  /// has no live check.
  Future<bool> remove(String entryId, String featureId) async {
    final id = nestBoxCheckId(
      EntryFeatureRepository.linkId(entryId, featureId),
    );
    return await writer.softDelete(db.nestBoxChecks, id, await stamp()) != null;
  }

  Future<void> _refuseNewCheck(String entryId, String featureId) async {
    final feature = await (db.select(
      db.mapFeatures,
    )..where((f) => f.id.equals(featureId))).getSingle();
    if (!boxTypes.any((type) => type.name == feature.type)) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        'place $featureId is a ${feature.type}, not a box',
      );
    }
    final surveys = await (db.select(
      db.censusSurveys,
    )..where((x) => x.logEntryId.equals(entryId) & x.deletedAt.isNull())).get();
    final harvests = await (db.select(
      db.harvestRecords,
    )..where((x) => x.logEntryId.equals(entryId) & x.deletedAt.isNull())).get();
    if (surveys.isNotEmpty || harvests.isNotEmpty) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        'entry $entryId already has a '
        '${surveys.isNotEmpty ? 'survey' : 'harvest record'}',
      );
    }
  }

  /// Marks entry [entryId]'s live checks deleted at [at], the entry's own
  /// `deleted_at` (D3).
  Future<void> softDeleteForEntry(String entryId, DateTime at) async {
    final s = (at: at, by: (await stamp()).by);
    await db.transaction(() async {
      for (final row in await _rowsOf(entryId)) {
        await writer.softDelete(db.nestBoxChecks, row.id, s);
      }
    });
  }

  /// Undoes the delete at [deletedAt] for entry [entryId] (D3): clears
  /// `deleted_at` on its checks that have exactly that time.
  Future<void> restoreDeletedWith(String entryId, DateTime deletedAt) async {
    final s = await stamp();
    final at = stampTime(deletedAt);
    await db.transaction(() async {
      for (final row in await _rowsOf(entryId)) {
        if (row.deletedAt == null || !row.deletedAt!.isAtSameMomentAs(at)) {
          continue;
        }
        await writer.update(
          db.nestBoxChecks,
          row.id,
          const NestBoxChecksCompanion(deletedAt: Value(null)),
          s,
        );
      }
    });
  }

  /// Every check of entry [entryId], deleted or not.
  Future<List<NestBoxCheckRow>> _rowsOf(String entryId) {
    final c = db.nestBoxChecks;
    final l = db.entryFeatures;
    final query = db.select(c).join([
      innerJoin(l, l.id.equalsExp(c.entryFeatureId), useColumns: false),
    ])..where(l.logEntryId.equals(entryId));
    return query.map((row) => row.readTable(c)).get();
  }

  static BoxFinding _finding(NestBoxCheckRow row) => BoxFinding(
    status: row.status,
    speciesKey: row.speciesKey,
    adults: row.adults,
    eggs: row.eggs,
    young: row.young,
    actions: _words(row.actions),
    notes: row.notes,
  );

  /// The words of a stored list; anything in it that isn't one is left out.
  static List<String> _words(String stored) =>
      (jsonDecode(stored) as List<Object?>).whereType<String>().toList();

  static NestBoxChecksCompanion _all(BoxFinding now) => NestBoxChecksCompanion(
    status: Value(now.status),
    speciesKey: Value(now.speciesKey),
    adults: Value(now.adults),
    eggs: Value(now.eggs),
    young: Value(now.young),
    actions: Value(jsonEncode(now.actions)),
    notes: Value(now.notes),
  );

  /// The columns [now] changed from [opened] (D41), with the changed
  /// actions applied to the [stored] list.
  static NestBoxChecksCompanion _changes(
    BoxFinding opened,
    BoxFinding now, {
    required String stored,
  }) {
    Value<T> changed<T>(T now, T opened) =>
        now == opened ? const Value.absent() : Value(now);
    final was = opened.actions.toSet();
    final next = now.actions.toSet();
    final added = next.difference(was);
    final takenOff = was.difference(next);
    return NestBoxChecksCompanion(
      status: changed(now.status, opened.status),
      speciesKey: changed(now.speciesKey, opened.speciesKey),
      adults: changed(now.adults, opened.adults),
      eggs: changed(now.eggs, opened.eggs),
      young: changed(now.young, opened.young),
      actions: added.isEmpty && takenOff.isEmpty
          ? const Value.absent()
          : Value(
              jsonEncode(
                ({..._words(stored), ...added}..removeAll(takenOff)).toList()
                  ..sort(),
              ),
            ),
      notes: changed(now.notes, opened.notes),
    );
  }

  /// What blocks a save (design 5.6), by column.
  static Map<String, String> _errors(BoxFinding now) {
    String? outside(int? value, int max) =>
        value == null || (value >= 0 && value <= max)
        ? null
        : '$value is not 0 to $max';
    return {
      if (now.status.trim().isEmpty) 'status': 'no status',
      if (now.speciesKey?.trim().isEmpty ?? false) 'species_key': 'blank',
      'adults': ?outside(now.adults, maxBoxAdults),
      'eggs': ?outside(now.eggs, maxBoxEggsOrYoung),
      'young': ?outside(now.young, maxBoxEggsOrYoung),
      'notes': ?maxLengthError(now.notes ?? '', maxBoxNotesLength),
    };
  }
}
