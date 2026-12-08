import 'package:drift/drift.dart';

import '../database.dart';
import 'stamped_repository.dart';

/// A year's answers to the annual report's fields (S06-1; RPT-9, RPT-10,
/// D50; reports design 6.2): the rows of `report_answers`.
///
/// Reading is tolerant (D16, D17): every live row is handed out as stored,
/// whatever its key or value, and nothing here reads one as an answer.
/// Deciding that a key this build's form doesn't know, or a value no field
/// can hold, is "no answer" is the domain's (S06-6). Rows are never
/// rewritten by a read. The writes, through the write path (D5), come with
/// S06-4.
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
}
