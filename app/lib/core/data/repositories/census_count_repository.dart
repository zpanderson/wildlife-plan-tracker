import 'package:drift/drift.dart';

import '../../domain/census/census_records.dart';
import '../../domain/census/census_validation.dart';
import '../../domain/census/count_lines.dart';
import '../../domain/write_refusal.dart';
import '../census_mappers.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// A species and class of a survey's counts: the pair a number is for.
typedef CountKey = ({String speciesKey, String classKey});

/// A survey's count lines (S07-4; D58; census design 6.2 and 6.4): lines
/// that add up. A tap adds a line; a number set in a form or by "Set the
/// count" is written as S07-3 AC11's differences against the lines as
/// stored at the moment of the write, so lines another phone adds are
/// kept. Only a line's `count` and `deleted_at` ever change; each line's
/// id is a UUID v4. A survey or line that is deleted is `gone`; a count
/// out of range is `invalid` ([WriteRefused], D45), and nothing is
/// written then. A line's `count` changes are kept in `changes`.
class CensusCountRepository extends StampedRepository {
  CensusCountRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  SimpleSelectStatement<$CensusCountsTable, CensusCount> _lines(
    String surveyId, {
    CountKey? of,
    bool liveOnly = true,
  }) => db.select(db.censusCounts)
    ..where((c) {
      var where = c.surveyId.equals(surveyId);
      if (liveOnly) where &= c.deletedAt.isNull();
      if (of != null) {
        where &=
            c.speciesKey.equals(of.speciesKey) & c.classKey.equals(of.classKey);
      }
      return where;
    })
    ..orderBy([
      (c) => OrderingTerm.asc(c.createdAt),
      (c) => OrderingTerm.asc(c.id),
    ]);

  /// Survey [surveyId]'s live lines, oldest first.
  Future<List<CensusCountLine>> linesFor(String surveyId) async => [
    for (final row in await _lines(surveyId).get()) row.toLine(),
  ];

  /// [linesFor], emitted again whenever the survey's lines change.
  Stream<List<CensusCountLine>> watchLines(String surveyId) =>
      _lines(surveyId)
          .watch()
          .map((rows) => [for (final row in rows) row.toLine()]);

  /// The live survey [surveyId], or [WriteRefused] `gone`.
  Future<CensusSurvey> _liveSurvey(String surveyId) async {
    final survey = await (db.select(
      db.censusSurveys,
    )..where((s) => s.id.equals(surveyId))).getSingleOrNull();
    if (survey == null || survey.deletedAt != null) {
      throw WriteRefused(WriteRefusalReason.gone, 'no live survey $surveyId');
    }
    return survey;
  }

  static void _checkKey(CountKey key) {
    if (key.speciesKey.trim().isEmpty || key.classKey.trim().isEmpty) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        'a line needs a species and a class: $key',
      );
    }
  }

  /// [count] as a count's field reads it (0 to 9,999, S07-3 AC12), or
  /// [WriteRefused] `invalid` naming [what].
  static void _checkCount(int count, String what) {
    final error = censusCountError('$count');
    if (error != null) {
      throw WriteRefused(WriteRefusalReason.invalid, '$what $count: $error');
    }
  }

  /// The tally's tap (AC5): one line of 1 for [key] in survey [surveyId],
  /// in one insert, and its id once committed. Refused with `gone` when the
  /// survey is deleted, and `invalid` when the pair's total would pass
  /// 9,999 (the field's limit holds for a pair's total, the backlog's gap
  /// 14).
  ///
  /// S07-9 AC18: the pair's live total is read as one row, a `SUM` in SQL
  /// ([_liveTotal]), never as its lines, so a tap late in a long count
  /// reads as little as the first.
  ///
  /// [lineId], when given, is the new line's id: a UUID v4 the tally made
  /// with the tap, so it knows the line before the write answers (S07-9
  /// AC3). Without it the line gets a new one.
  Future<String> addTap(String surveyId, CountKey key, {String? lineId}) async {
    _checkKey(key);
    final s = await stamp();
    return db.transaction(() async {
      final survey = await _liveSurvey(surveyId);
      final total = await _liveTotal(surveyId, key);
      _checkCount(total + 1, 'the total');
      final line = _newLine(survey, key, 1);
      final row = await writer.insert(
        db.censusCounts,
        lineId == null ? line : line.copyWith(id: Value(lineId)),
        s,
      );
      return row.id;
    });
  }

  /// "Undo" of a tap (AC5): soft-deletes line [lineId]. Refused with
  /// `gone` when the line or its survey is deleted or missing.
  Future<void> undoTap(String lineId) async {
    final s = await stamp();
    await db.transaction(() async {
      final line = await (db.select(
        db.censusCounts,
      )..where((c) => c.id.equals(lineId))).getSingleOrNull();
      if (line == null || line.deletedAt != null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live line $lineId');
      }
      await _liveSurvey(line.surveyId);
      await writer.softDelete(db.censusCounts, lineId, s);
    });
  }

  /// "Set the count" (AC5): brings [key]'s lines in survey [surveyId] to
  /// [count], by S07-3 AC11's differences against the lines as stored now
  /// (`countLineWrites`). Refused with `gone` for a deleted survey and
  /// `invalid` for a count out of range.
  Future<void> setCount(String surveyId, CountKey key, int count) async {
    _checkKey(key);
    _checkCount(count, 'count');
    final s = await stamp();
    await db.transaction(() async {
      final survey = await _liveSurvey(surveyId);
      await _bringTo(survey, key, count, s);
    });
  }

  /// A counts table's Save for [key] (AC3, AC4; design 6.4): the form
  /// opened with [from] and now shows [to], so the pair's lines as stored
  /// now change by `to - from`, never below zero. Lines another phone
  /// added since the form opened are kept and add to the total. No change,
  /// no write. Refused with `gone` for a deleted survey and `invalid` when
  /// [to] or the total it gives is out of range.
  Future<void> applyChange(
    String surveyId,
    CountKey key, {
    required int from,
    required int to,
  }) async {
    if (from == to) return;
    _checkKey(key);
    _checkCount(to, 'count');
    final s = await stamp();
    await db.transaction(() async {
      final survey = await _liveSurvey(surveyId);
      final target = await _total(surveyId, key) + to - from;
      final clamped = target < 0 ? 0 : target;
      _checkCount(clamped, 'the total');
      await _bringTo(survey, key, clamped, s);
    });
  }

  /// The sum of [key]'s live lines in survey [surveyId], read as one row
  /// (S07-9 AC18): 0 with none.
  Future<int> _liveTotal(String surveyId, CountKey key) async {
    final lines = db.censusCounts;
    final sum = lines.count.sum();
    final query = db.selectOnly(lines)
      ..addColumns([sum])
      ..where(
        lines.surveyId.equals(surveyId) &
            lines.deletedAt.isNull() &
            lines.speciesKey.equals(key.speciesKey) &
            lines.classKey.equals(key.classKey),
      );
    return (await query.getSingle()).read(sum) ?? 0;
  }

  Future<int> _total(String surveyId, CountKey key) async {
    var total = 0;
    for (final line in await _lines(surveyId, of: key).get()) {
      total += line.count;
    }
    return total;
  }

  CensusCountsCompanion _newLine(
    CensusSurvey survey,
    CountKey key,
    int count,
  ) => CensusCountsCompanion(
    propertyId: Value(survey.propertyId),
    surveyId: Value(survey.id),
    speciesKey: Value(key.speciesKey),
    classKey: Value(key.classKey),
    count: Value(count),
  );

  Future<void> _bringTo(
    CensusSurvey survey,
    CountKey key,
    int target,
    Stamp s,
  ) async {
    final lines = [
      for (final row in await _lines(survey.id, of: key).get())
        row.toLine().toCountLine(),
    ];
    for (final write in countLineWrites(lines, target)) {
      switch (write) {
        case AddCountLine(:final count):
          await writer.insert(db.censusCounts, _newLine(survey, key, count), s);
        case LowerCountLine(:final lineId, :final count):
          await writer.update(
            db.censusCounts,
            lineId,
            CensusCountsCompanion(count: Value(count)),
            s,
          );
        case DeleteCountLine(:final lineId):
          await writer.softDelete(db.censusCounts, lineId, s);
      }
    }
  }

  /// New lines for survey [surveyId] holding [counts] (AC1, AC2): one line
  /// a pair, for each pair above zero, each a UUID v4. Refused with `gone`
  /// for a deleted survey and `invalid` for a count out of range, writing
  /// none.
  Future<void> addCounts(String surveyId, Map<CountKey, int> counts) async {
    for (final MapEntry(:key, :value) in counts.entries) {
      _checkKey(key);
      _checkCount(value, 'count');
    }
    final s = await stamp();
    await db.transaction(() async {
      final survey = await _liveSurvey(surveyId);
      for (final MapEntry(:key, :value) in counts.entries) {
        if (value == 0) continue;
        _checkCount(await _total(surveyId, key) + value, 'the total');
        await writer.insert(db.censusCounts, _newLine(survey, key, value), s);
      }
    });
  }
}
