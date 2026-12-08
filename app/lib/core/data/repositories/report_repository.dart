import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/stored_files.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// Where a built report's file is, worked out from its row (D12):
/// `reports/<propertyId>/<id>.pdf`. Null when the row's ids aren't UUIDs,
/// so a row from a backup or another phone can't name a file elsewhere.
extension ReportFiles on Report {
  FileKey? get fileKey {
    try {
      return FileKey(
        kind: FileKind.report,
        propertyId: propertyId,
        rowId: id,
        extension: 'pdf',
      );
    } on ArgumentError {
      return null;
    }
  }
}

/// A `reports` row as the repository hands it out (S06-1 AC8): the row as
/// stored, and its [sections] read tolerantly (D16, D17).
final class StoredReport {
  StoredReport(this.row) : sections = readReportSections(row.sections);

  /// The row as stored; `row.sections` is the text, kept whatever it
  /// holds.
  final Report row;

  /// The section keys in order, keys this build doesn't know included; null
  /// when the text is valid JSON but not a list of strings (from another
  /// phone or a newer app): the sections are then unknown.
  final List<String>? sections;

  String get id => row.id;
}

/// The section keys of a `reports.sections` text [stored], in order, or
/// null when it isn't a JSON list of strings. Never throws.
List<String>? readReportSections(String stored) {
  final Object? decoded;
  try {
    decoded = jsonDecode(stored);
  } on FormatException {
    return null;
  }
  if (decoded is! List<Object?> || decoded.any((key) => key is! String)) {
    return null;
  }
  return List.unmodifiable(decoded.cast<String>());
}

/// The built annual reports (S06-1; RPT-5, D51; reports design 6.2): the
/// rows of `reports`.
///
/// Reading is tolerant (D16, D17): every live row is listed, whatever its
/// sections hold, and a read never rewrites one. Recording a build and
/// deleting one, through the write path (D5), come with S06-13.
class ReportRepository extends StampedRepository {
  ReportRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Property [propertyId]'s live reports for [year], the latest built
  /// first (then by id). Another property's or year's rows never appear.
  Future<List<StoredReport>> getYear(String propertyId, int year) async => [
    for (final row in await _year(propertyId, year).get()) StoredReport(row),
  ];

  /// [getYear], emitted again whenever the rows change.
  Stream<List<StoredReport>> watchYear(String propertyId, int year) => _year(
    propertyId,
    year,
  ).watch().map((rows) => [for (final row in rows) StoredReport(row)]);

  SimpleSelectStatement<$ReportsTable, Report> _year(
    String propertyId,
    int year,
  ) => db.select(db.reports)
    ..where(
      (r) =>
          r.propertyId.equals(propertyId) &
          r.year.equals(year) &
          r.deletedAt.isNull(),
    )
    ..orderBy([
      (r) => OrderingTerm.desc(r.createdAt),
      (r) => OrderingTerm.desc(r.id),
    ]);
}

/// The built reports' rows and this phone's `file_states` rows for their
/// files, for the start-up sweep (S06-1 AC7; D12), as `PhotoFileStates`
/// does for photos.
class ReportFileStates {
  ReportFileStates(this.db);

  final AppDatabase db;

  /// Every `reports` row, deleted or not.
  Future<List<Report>> allIncludingDeleted() => db.select(db.reports).get();

  /// This phone's `file_states` rows for built reports, by file id.
  Future<Map<String, FileState>> states() async => {
    for (final row in await (db.select(
      db.fileStates,
    )..where((f) => f.kind.equals('report'))).get())
      row.fileId: row,
  };
}
