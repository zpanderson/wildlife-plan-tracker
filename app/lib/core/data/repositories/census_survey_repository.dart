import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/census/census_records.dart';
import '../../domain/census/count_lines.dart';
import '../../domain/census/count_runs.dart' show LoggedRun;
import '../../domain/census/census_validation.dart' show countTimeError;
import '../../domain/ids.dart';
import '../../domain/map/placement.dart' show readWorkDate;
import '../../domain/write_refusal.dart';
import '../census_fields.dart';
import '../census_mappers.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// What an entry's tile needs of its census record (S07-4 AC7; design
/// 6.1): a survey's method and totals, or a harvest record's species and
/// the parts its line shows. Read from live rows only, never stored.
sealed class EntryCensusSummary {
  const EntryCensusSummary(this.entryId);

  final String entryId;
}

/// A survey's summary: its method as stored and the sums of its live
/// lines ([SurveyTotals]; empty when it has none).
final class SurveySummary extends EntryCensusSummary {
  const SurveySummary(
    super.entryId, {
    required this.method,
    required this.totals,
  });

  final String method;
  final SurveyTotals totals;
}

/// A harvest record's summary: what `harvestCensusLine` shows.
final class HarvestSummary extends EntryCensusSummary {
  const HarvestSummary(
    super.entryId, {
    required this.speciesKey,
    required this.quantity,
    this.sex,
    this.ageYears,
    this.weightLb,
  });

  final String speciesKey;
  final int quantity;
  final String? sex;
  final double? ageYears;
  final double? weightLb;
}

/// A census record's summary with its entry's date (S07-12): the night a
/// count started, the day of an observation or a harvest (O77, O78).
typedef DatedCensusSummary = ({DateTime date, EntryCensusSummary summary});

/// Census surveys (S07-4; D57; census design 6.2 and 6.4): what a survey
/// has beyond its entry, one row per entry, with the id derived from the
/// entry's (`censusSurveyId`). Every write runs the survey's blocking rules
/// again (D11) and refuses with [WriteRefused] (D45), writing nothing.
/// Every change of a shared field is kept in `changes` (the registry,
/// LOG-9).
class CensusSurveyRepository extends StampedRepository {
  CensusSurveyRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  Future<CensusSurvey?> _row(String id) => (db.select(
    db.censusSurveys,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  SimpleSelectStatement<$CensusSurveysTable, CensusSurvey> _liveFor(
    String entryId,
  ) =>
      db.select(db.censusSurveys)
        ..where((s) => s.logEntryId.equals(entryId) & s.deletedAt.isNull());

  /// Survey [id], deleted or not, or null when there is none.
  Future<CensusSurveyInfo?> getSurvey(String id) async =>
      (await _row(id))?.toInfo();

  /// Entry [entryId]'s live survey, or null.
  Future<CensusSurveyInfo?> surveyFor(String entryId) async =>
      (await _liveFor(entryId).get()).firstOrNull?.toInfo();

  /// [surveyFor], emitted again whenever the entry's surveys change.
  Stream<CensusSurveyInfo?> watchSurveyFor(String entryId) =>
      _liveFor(entryId).watch().map((rows) => rows.firstOrNull?.toInfo());

  /// The live survey [id], or [WriteRefused] `gone`.
  Future<CensusSurvey> _live(String id) async {
    final row = await _row(id);
    if (row == null || row.deletedAt != null) {
      throw WriteRefused(WriteRefusalReason.gone, 'no live survey $id');
    }
    return row;
  }

  /// Writes entry [entryId]'s survey from [fields] (AC1, AC2), with the id
  /// derived from the entry's and the entry's `property_id`, and returns
  /// it. The entry is live, its activity is `census` and it has no harvest
  /// record ([entryForDetail]).
  ///
  /// When a row with that id already exists (another phone's), it is read
  /// and updated, never doubled: the fields [fields] sets are written over
  /// it (as an edit from empty values, D41), and a deleted one is brought
  /// back. One of another method is another kind of record, and refused.
  ///
  /// Throws [WriteRefused]: `gone` without a live entry, `invalid` for a
  /// field out of shape or an entry that can't take a survey. Nothing is
  /// written then.
  Future<CensusSurveyInfo> addForEntry(
    String entryId,
    SurveyFields fields,
  ) async {
    final s = await stamp();
    return db.transaction(() async {
      final entry = await entryForDetail(db, entryId, forSurvey: true);
      refuseInvalid(fields.errors());
      final id = censusSurveyId(entryId);
      final existing = await _row(id);
      if (existing == null) {
        final row = await writer.insert(
          db.censusSurveys,
          fields.values.copyWith(
            id: Value(id),
            propertyId: Value(entry.propertyId),
            logEntryId: Value(entryId),
          ),
          s,
        );
        return row.toInfo();
      }
      if (existing.method != fields.method) {
        throw WriteRefused(
          WriteRefusalReason.invalid,
          'entry $entryId has a ${existing.method} survey, not '
          '${fields.method}',
        );
      }
      final changes = fields.changesFrom(SurveyFields(method: fields.method));
      final updated = await writer.update(
        db.censusSurveys,
        id,
        existing.deletedAt == null
            ? changes
            : changes.copyWith(deletedAt: const Value(null)),
        s,
      );
      return updated!.toInfo();
    });
  }

  /// Saves survey [id]'s form (AC3, D41): only the fields whose value
  /// [now] changed from [opened] are written, so a field another writer
  /// changed meanwhile survives. Only their blocking rules run. Returns
  /// the row as stored afterwards; when nothing changed, nothing is
  /// written.
  ///
  /// Throws [WriteRefused] `gone` when the survey is deleted or missing,
  /// `invalid` for a changed field out of shape; an [ArgumentError] when
  /// the two give different methods (set once, a caller's mistake).
  Future<CensusSurveyInfo> update(
    String id, {
    required SurveyFields opened,
    required SurveyFields now,
  }) async {
    if (opened.method != now.method) {
      throw ArgumentError.value(now.method, 'now.method', 'is set once');
    }
    final s = await stamp();
    return db.transaction(() async {
      final row = await _live(id);
      final changes = now.changesFrom(opened);
      final columns = changes.toColumns(false).keys;
      refuseInvalid(now.errors(), columns: columns);
      if (columns.isEmpty) return row.toInfo();
      return (await writer.update(db.censusSurveys, id, changes, s))!.toInfo();
    });
  }

  /// The tally's "Finish" (AC5, D62): writes survey [id]'s end minute and
  /// nothing else. Throws [WriteRefused] `gone` for a deleted survey and
  /// `invalid` for a minute that isn't a time of day, writing nothing.
  Future<CensusSurveyInfo> finish(String id, int endMinute) async {
    final error = countTimeError(endMinute);
    if (error != null) {
      throw WriteRefused(WriteRefusalReason.invalid, 'end_minute: $error');
    }
    final s = await stamp();
    return db.transaction(() async {
      await _live(id);
      return (await writer.update(
        db.censusSurveys,
        id,
        CensusSurveysCompanion(endMinute: Value(endMinute)),
        s,
      ))!.toInfo();
    });
  }

  /// Marks entry [entryId]'s live survey deleted at [at], the entry's own
  /// `deleted_at`, with each of its live lines (AC6, D3). A line deleted
  /// earlier (an undone tap) keeps its own time.
  Future<void> softDeleteForEntry(String entryId, DateTime at) async {
    final s = (at: at, by: (await stamp()).by);
    await db.transaction(() async {
      for (final survey in await _liveFor(entryId).get()) {
        await writer.softDelete(db.censusSurveys, survey.id, s);
        final lines =
            await (db.select(db.censusCounts)..where(
                  (c) => c.surveyId.equals(survey.id) & c.deletedAt.isNull(),
                ))
                .get();
        for (final line in lines) {
          await writer.softDelete(db.censusCounts, line.id, s);
        }
      }
    });
  }

  /// Undoes the delete at [deletedAt] for entry [entryId] (AC6, D3):
  /// clears `deleted_at` on its survey and lines that have exactly that
  /// time, and on nothing else. Each is stamped, as a restore is the
  /// user's own action.
  Future<void> restoreDeletedWith(String entryId, DateTime deletedAt) async {
    final s = await stamp();
    final at = stampTime(deletedAt);
    await db.transaction(() async {
      final surveys = await (db.select(
        db.censusSurveys,
      )..where((v) => v.logEntryId.equals(entryId))).get();
      for (final survey in surveys) {
        if (survey.deletedAt?.isAtSameMomentAs(at) ?? false) {
          await writer.update(
            db.censusSurveys,
            survey.id,
            const CensusSurveysCompanion(deletedAt: Value(null)),
            s,
          );
        }
        final lines =
            await (db.select(db.censusCounts)..where(
                  (c) => c.surveyId.equals(survey.id) & c.deletedAt.equals(at),
                ))
                .get();
        for (final line in lines) {
          await writer.update(
            db.censusCounts,
            line.id,
            const CensusCountsCompanion(deletedAt: Value(null)),
            s,
          );
        }
      }
    });
  }

  // -------------------------------------------------------------------------
  // A property's spotlight counts (S07-8)

  /// Property [propertyId]'s live spotlight counts (S07-8 AC2, AC6): each
  /// live survey of method `spotlight` whose entry is live, with the
  /// entry's date and observers, when the survey was made, and the
  /// features the entry names by live links. Emits again whenever a
  /// survey, an entry or a link changes. In no order.
  Stream<List<LoggedRun>> watchSpotlightRuns(String propertyId) {
    final s = db.censusSurveys;
    final e = db.logEntries;
    final f = db.entryFeatures;
    final query =
        db.select(s).join([
          innerJoin(e, e.id.equalsExp(s.logEntryId) & e.deletedAt.isNull()),
          leftOuterJoin(
            f,
            f.logEntryId.equalsExp(s.logEntryId) & f.deletedAt.isNull(),
          ),
        ])..where(
          s.propertyId.equals(propertyId) &
              s.method.equals(CensusMethods.spotlight) &
              s.deletedAt.isNull(),
        );
    return query.watch().map((rows) {
      final runs = <String, LoggedRun>{};
      final features = <String, Set<String>>{};
      for (final row in rows) {
        final survey = row.readTable(s);
        final entry = row.readTable(e);
        runs.putIfAbsent(
          entry.id,
          () => LoggedRun(
            entryId: entry.id,
            date: entry.startDate,
            createdAt: survey.createdAt,
            observers: entry.performedBy,
            featureIds: features.putIfAbsent(entry.id, () => {}),
          ),
        );
        if (row.readTableOrNull(f)?.mapFeatureId case final id?) {
          features[entry.id]!.add(id);
        }
      }
      return runs.values.toList();
    });
  }

  // -------------------------------------------------------------------------
  // A property's census records by year (S07-12)

  /// Property [propertyId]'s live census records whose live entry starts in
  /// [fromYear] to [toYear], each with its entry's date (S07-12: the
  /// season's counts, observations and harvests): a survey's method and
  /// the sums of its live lines, or a harvest record's parts, as
  /// [watchSummaries] reads them. An entry whose stored date isn't a real
  /// date is left out. Emits again whenever an entry, a survey, a line or a
  /// harvest record changes. In no order.
  Stream<List<DatedCensusSummary>> watchSummariesInYears(
    String propertyId, {
    required int fromYear,
    required int toYear,
  }) {
    String yearStart(int year) => '${year.toString().padLeft(4, '0')}-01-01';
    return db
        .customSelect(
          "SELECT 'survey' AS kind, s.log_entry_id AS entry_id, "
          'e.start_date AS start_date, '
          's.method AS method, c.species_key AS species_key, '
          'c.class_key AS class_key, SUM(c.count) AS total, '
          'NULL AS quantity, NULL AS sex, NULL AS age_years, '
          'NULL AS weight_lb '
          'FROM census_surveys s '
          'JOIN log_entries e ON e.id = s.log_entry_id '
          'AND e.deleted_at IS NULL '
          'LEFT JOIN census_counts c '
          'ON c.survey_id = s.id AND c.deleted_at IS NULL '
          'WHERE s.deleted_at IS NULL AND s.property_id = ?1 '
          'AND e.start_date >= ?2 AND e.start_date < ?3 '
          'GROUP BY s.id, c.species_key, c.class_key '
          'UNION ALL '
          "SELECT 'harvest', h.log_entry_id, e.start_date, NULL, "
          'h.species_key, NULL, NULL, '
          'h.quantity, h.sex, h.age_years, h.weight_lb '
          'FROM harvest_records h '
          'JOIN log_entries e ON e.id = h.log_entry_id '
          'AND e.deleted_at IS NULL '
          'WHERE h.deleted_at IS NULL AND h.property_id = ?1 '
          'AND e.start_date >= ?2 AND e.start_date < ?3',
          variables: [
            Variable<String>(propertyId),
            Variable<String>(yearStart(fromYear)),
            Variable<String>(yearStart(toYear + 1)),
          ],
          readsFrom: {
            db.logEntries,
            db.censusSurveys,
            db.censusCounts,
            db.harvestRecords,
          },
        )
        .watch()
        .map((rows) {
          final dates = <String, DateTime>{};
          for (final row in rows) {
            final date = readWorkDate(row.read<String>('start_date'));
            if (date != null) dates[row.read<String>('entry_id')] = date;
          }
          return [
            for (final summary in _readSummaries(rows).values)
              if (dates[summary.entryId] case final date?)
                (date: date, summary: summary),
          ];
        });
  }

  // -------------------------------------------------------------------------
  // The tiles' one query (AC7)

  /// Every census summary the entries [entryIds] need (AC7; design risk
  /// 3), by entry id, in one query: a survey's method and the sums of its
  /// live lines by species and class, or a harvest record's parts. Only
  /// live rows are read: a deleted entry, survey, line or harvest record
  /// adds nothing. An entry with neither row is absent (a plain entry).
  /// Emits again whenever an entry, a survey, a line or a harvest record
  /// changes, so a tap reruns it.
  Stream<Map<String, EntryCensusSummary>> watchSummaries(
    Iterable<String> entryIds,
  ) => _summaries(entryIds).watch().map(_readSummaries);

  /// [watchSummaries], read once.
  Future<Map<String, EntryCensusSummary>> getSummaries(
    Iterable<String> entryIds,
  ) async => _readSummaries(await _summaries(entryIds).get());

  Selectable<QueryRow> _summaries(Iterable<String> entryIds) {
    final ids = Variable<String>(jsonEncode(entryIds.toList()));
    return db.customSelect(
      // The ids go in as one JSON list, so a year's entries never reach
      // SQLite's limit on variables.
      "SELECT 'survey' AS kind, s.log_entry_id AS entry_id, "
      's.method AS method, c.species_key AS species_key, '
      'c.class_key AS class_key, SUM(c.count) AS total, '
      'NULL AS quantity, NULL AS sex, NULL AS age_years, NULL AS weight_lb '
      'FROM census_surveys s '
      'JOIN log_entries e ON e.id = s.log_entry_id AND e.deleted_at IS NULL '
      'LEFT JOIN census_counts c '
      'ON c.survey_id = s.id AND c.deleted_at IS NULL '
      'WHERE s.deleted_at IS NULL '
      'AND s.log_entry_id IN (SELECT value FROM json_each(?1)) '
      'GROUP BY s.id, c.species_key, c.class_key '
      'UNION ALL '
      "SELECT 'harvest', h.log_entry_id, NULL, h.species_key, NULL, NULL, "
      'h.quantity, h.sex, h.age_years, h.weight_lb '
      'FROM harvest_records h '
      'JOIN log_entries e ON e.id = h.log_entry_id AND e.deleted_at IS NULL '
      'WHERE h.deleted_at IS NULL '
      'AND h.log_entry_id IN (SELECT value FROM json_each(?1))',
      variables: [ids],
      readsFrom: {
        db.logEntries,
        db.censusSurveys,
        db.censusCounts,
        db.harvestRecords,
      },
    );
  }

  static Map<String, EntryCensusSummary> _readSummaries(List<QueryRow> rows) {
    final methods = <String, String>{};
    final counts = <String, Map<String, Map<String, int>>>{};
    final summaries = <String, EntryCensusSummary>{};
    for (final row in rows) {
      final entryId = row.read<String>('entry_id');
      if (row.read<String>('kind') == 'harvest') {
        summaries[entryId] = HarvestSummary(
          entryId,
          speciesKey: row.read<String>('species_key'),
          quantity: row.read<int>('quantity'),
          sex: row.read<String?>('sex'),
          ageYears: row.read<double?>('age_years'),
          weightLb: row.read<double?>('weight_lb'),
        );
        continue;
      }
      methods[entryId] = row.read<String>('method');
      final species = counts.putIfAbsent(entryId, () => {});
      final speciesKey = row.read<String?>('species_key');
      final classKey = row.read<String?>('class_key');
      if (speciesKey == null || classKey == null) continue;
      species.putIfAbsent(speciesKey, () => {})[classKey] = row.read<int>(
        'total',
      );
    }
    for (final MapEntry(key: entryId, value: method) in methods.entries) {
      summaries[entryId] = SurveySummary(
        entryId,
        method: method,
        totals: SurveyTotals(counts[entryId] ?? const {}),
      );
    }
    return summaries;
  }
}
