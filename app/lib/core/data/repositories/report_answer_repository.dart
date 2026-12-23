import 'package:drift/drift.dart';

import '../../domain/ids.dart';
import '../../domain/report/answer_rules.dart';
import '../../domain/report/form_definition.dart';
import '../../domain/write_refusal.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// An earlier year's answers that a form shows unsaved (S11-1's "Use 2025's
/// answers"): the year, and each value as stored, by field key.
typedef EarlierAnswers = ({int fromYear, Map<String, String> answers});

/// A year's answers to the annual report's fields (S06-1; RPT-9, RPT-10,
/// D50; reports design 6.2): the rows of `report_answers`.
///
/// Reading is tolerant (D16, D17): every live row is handed out as stored,
/// whatever its key or value, and nothing here reads one as an answer.
/// Deciding that a key this build's form doesn't know, or a value no field
/// can hold, is "no answer" is the domain's (S06-6). Rows are never
/// rewritten by a read.
///
/// Writing is strict (S06-4; D5, D11, D41, D45): every write goes through
/// [writer], after the domain's validation (`answerProblem`), which refuses
/// with [WriteRefused] and the reason `invalid`, writing nothing. A key this
/// build doesn't know is refused too, so a row this build can only keep is
/// never rewritten (D16). "Use the app's value" writes null and keeps the
/// row (D27, D50); the app never deletes an answer.
class ReportAnswerRepository extends StampedRepository {
  ReportAnswerRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Property [propertyId]'s live answers for [year], as stored, by field
  /// key, then id. Another property's or year's rows never appear.
  Future<List<ReportAnswer>> getYear(String propertyId, int year) =>
      _year(propertyId, year).get();

  /// [getYear], emitted again whenever the rows change.
  Stream<List<ReportAnswer>> watchYear(String propertyId, int year) =>
      _year(propertyId, year).watch();

  SimpleSelectStatement<$ReportAnswersTable, ReportAnswer> _year(
    String propertyId,
    int year,
  ) => db.select(db.reportAnswers)
    ..where(
      (a) =>
          a.propertyId.equals(propertyId) &
          a.year.equals(year) &
          a.deletedAt.isNull(),
    )
    ..orderBy([
      (a) => OrderingTerm.asc(a.fieldKey),
      (a) => OrderingTerm.asc(a.id),
    ]);

  /// Writes [value] as property [propertyId]'s answer to [fieldKey] for
  /// [year] on [form] (S06-4 AC1, AC4): a person's answer, so a mark of
  /// "Start from last year" goes in the same write ("Keep" when the value
  /// is the one stored). Null is "Use the app's value".
  ///
  /// - The first answer inserts the row with [reportAnswerId]'s id (D1).
  /// - The value already stored, on a row with no copy mark, writes
  ///   nothing: no `updated_at`, no `changes` row.
  /// - Null keeps the row and sets `value` to null; with no live row it
  ///   writes nothing.
  /// - A blank's text is stored trimmed ([cleanAnswer]): the empty text is
  ///   "Blank on purpose".
  ///
  /// Refused, writing nothing: as `invalid` when [answerProblem] gives a
  /// problem (a malformed or unknown key, a year after today's, a text too
  /// long, a value a box or choice can't hold); as `gone` when the
  /// property is missing or deleted.
  Future<void> writeAnswer(
    FormDefinition form, {
    required String propertyId,
    required int year,
    required String fieldKey,
    required String? value,
  }) => _save(form, propertyId, year, {fieldKey: value});

  /// Saves an editor's fields (S06-4 AC3, D41): [values] are the fields now,
  /// [opened] what the editor opened with, by key (a key missing from
  /// [opened] opened with no answer). Only the fields whose value differs
  /// from what the editor opened with are written, each as [writeAnswer]
  /// writes it, so a field another write changed meanwhile, and that the
  /// editor didn't touch, keeps that write's value. Values are compared as
  /// stored ([cleanAnswer]).
  ///
  /// The changed fields are validated first: one refusal refuses the whole
  /// save, writing nothing. They are written in one transaction.
  ///
  /// With [copied], what the editor filled in from an earlier year (S11-1):
  /// a written answer that is still the copied one is marked as copied from
  /// that year, as "Start from last year" marks it.
  Future<void> saveAnswers(
    FormDefinition form, {
    required String propertyId,
    required int year,
    required Map<String, String?> opened,
    required Map<String, String?> values,
    EarlierAnswers? copied,
  }) => _save(form, propertyId, year, {
    for (final MapEntry(:key, :value) in values.entries)
      if (!_sameAnswer(form, key, opened[key], value)) key: value,
  }, copied: copied);

  /// "Keep" on a copied answer (S06-4 AC4, S06-9): its copy mark is cleared
  /// and its value stays. Writes nothing when the row has no mark, or there
  /// is no live row. Refused as [writeAnswer] refuses.
  Future<void> keepAnswer(
    FormDefinition form, {
    required String propertyId,
    required int year,
    required String fieldKey,
  }) async {
    _check(form, year, fieldKey, null);
    final id = reportAnswerId(propertyId, year, fieldKey);
    final s = await stamp();
    await db.transaction(() async {
      await _requireProperty(propertyId);
      final row = await _byId(id);
      if (row == null || row.deletedAt != null) return;
      await writer.update(
        db.reportAnswers,
        id,
        const ReportAnswersCompanion(copiedFromYear: Value(null)),
        s,
      );
    });
  }

  /// Writes [value] (already validated and cleaned) to [fieldKey]'s row of
  /// [year], with [copiedFromYear] as its copy mark, through [writer], in
  /// the caller's transaction: for this repository's saves and for "Start
  /// from last year" (`ReportService.startFromYear`), which validate first.
  /// Null with no live row writes nothing; a value brings a deleted row
  /// back (D3).
  Future<void> putAnswer(
    String propertyId,
    int year,
    String fieldKey,
    String? value,
    Stamp s, {
    int? copiedFromYear,
  }) async {
    final id = reportAnswerId(propertyId, year, fieldKey);
    final row = await _byId(id);
    if (row == null) {
      if (value == null) return;
      await writer.insert(
        db.reportAnswers,
        ReportAnswersCompanion(
          id: Value(id),
          propertyId: Value(propertyId),
          year: Value(year),
          fieldKey: Value(fieldKey),
          value: Value(value),
          copiedFromYear: Value(copiedFromYear),
        ),
        s,
      );
      return;
    }
    if (row.deletedAt != null && value == null) return;
    await writer.update(
      db.reportAnswers,
      id,
      ReportAnswersCompanion(
        value: Value(value),
        copiedFromYear: Value(copiedFromYear),
        deletedAt: row.deletedAt == null
            ? const Value.absent()
            : const Value(null),
      ),
      s,
    );
  }

  Future<void> _save(
    FormDefinition form,
    String propertyId,
    int year,
    Map<String, String?> values, {
    EarlierAnswers? copied,
  }) async {
    final cleaned = <String, String?>{};
    for (final MapEntry(:key, :value) in values.entries) {
      _check(form, year, key, value);
      cleaned[key] = cleanAnswer(answerSpec(form, key)!, value);
    }
    if (cleaned.isEmpty) return;
    final s = await stamp();
    await db.transaction(() async {
      await _requireProperty(propertyId);
      for (final MapEntry(:key, :value) in cleaned.entries) {
        final isCopy =
            value != null &&
            copied != null &&
            copied.answers.containsKey(key) &&
            _sameAnswer(form, key, copied.answers[key], value);
        await putAnswer(
          propertyId,
          year,
          key,
          value,
          s,
          copiedFromYear: isCopy ? copied.fromYear : null,
        );
      }
    });
  }

  /// Throws [WriteRefused] with `invalid` when [answerProblem] refuses
  /// [value] for [key] and [year], judged on today's date by the clock.
  void _check(FormDefinition form, int year, String key, String? value) {
    final problem = answerProblem(
      form,
      key: key,
      value: value,
      year: year,
      today: today(),
    );
    if (problem != null) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        '${problem.name}: $key for $year',
      );
    }
  }

  /// Whether [a] and [b] are the same answer to [key] as stored. A key this
  /// build doesn't know compares exactly.
  static bool _sameAnswer(
    FormDefinition form,
    String key,
    String? a,
    String? b,
  ) {
    final spec = answerSpec(form, key);
    if (spec == null) return a == b;
    return cleanAnswer(spec, a) == cleanAnswer(spec, b);
  }

  Future<ReportAnswer?> _byId(String id) => (db.select(
    db.reportAnswers,
  )..where((a) => a.id.equals(id))).getSingleOrNull();

  /// Throws [WriteRefused] with `gone` when property [propertyId] is
  /// missing or deleted.
  Future<void> _requireProperty(String propertyId) async {
    final property =
        await (db.select(db.properties)
              ..where((p) => p.id.equals(propertyId) & p.deletedAt.isNull()))
            .getSingleOrNull();
    if (property == null) {
      throw WriteRefused(WriteRefusalReason.gone, 'No property $propertyId');
    }
  }
}
