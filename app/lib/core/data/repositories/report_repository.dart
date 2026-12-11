import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/plan_rules.dart' show dateOnly;
import '../../domain/stored_files.dart';
import '../converters.dart';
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

  /// The day it was filed ("Mark as filed", S06-14), as a date-only UTC
  /// value (D2); null when it isn't filed, or when `row.filedOn` isn't a
  /// real date (read tolerantly, D16, D17).
  DateTime? get filedOn => readFiledOn(row.filedOn);
}

/// The work date of a `reports.filed_on` text [stored], as a date-only UTC
/// value, or null when it is null or isn't a real `YYYY-MM-DD` date (the
/// CHECK lets "2026-13-45" through). Never throws.
DateTime? readFiledOn(String? stored) {
  if (stored == null) return null;
  final DateTime date;
  try {
    date = const DateOnlyConverter().fromSql(stored);
  } on FormatException {
    return null;
  }
  return DateOnlyConverter.format(date) == stored ? date : null;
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

/// What a finished build records (S06-13 AC1; D51): everything about the
/// build, set once.
final class BuiltReportFields {
  BuiltReportFields({
    required this.id,
    required this.propertyId,
    required this.year,
    required this.planVersionId,
    required this.appVersion,
    required this.formRevision,
    required List<String> sections,
    required this.pageCount,
    required this.sizeBytes,
    required this.contentHash,
  }) : sections = List.unmodifiable(sections);

  /// A UUID v4, made before the file was saved under it.
  final String id;
  final String propertyId;
  final int year;

  /// The plan version that counts for the year; null with none.
  final String? planVersionId;

  /// The app's version that built it (`appVersion`, with its build number).
  final String appVersion;

  /// The form's revision as its file gives it ("07/08").
  final String formRevision;

  /// The section keys the file holds, in order (`ReportSection.name`).
  final List<String> sections;
  final int pageCount;
  final int sizeBytes;

  /// The file's SHA-256, in lowercase hex.
  final String contentHash;
}

/// A built report as the list of built reports shows it (S06-13 AC4): the
/// row, and the number of the plan version it names (null when it names
/// none, or one this phone doesn't have).
typedef ListedReport = ({StoredReport report, int? planVersionNumber});

/// The built annual reports (S06-1; RPT-5, D51; reports design 6.2): the
/// rows of `reports`.
///
/// Reading is tolerant (D16, D17): every live row is listed, whatever its
/// sections hold, and a read never rewrites one. Recording a build,
/// deleting one (S06-13) and marking one filed (S06-14) go through the
/// write path (D5).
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

  /// [watchYear] with each row's plan version number, for the list of
  /// built reports (S06-13 AC4): the latest built first.
  Stream<List<ListedReport>> watchListed(String propertyId, int year) {
    final reports = db.reports;
    final versions = db.planVersions;
    final query =
        db.select(reports).join([
            leftOuterJoin(
              versions,
              versions.id.equalsExp(reports.planVersionId),
            ),
          ])
          ..where(
            reports.propertyId.equals(propertyId) &
                reports.year.equals(year) &
                reports.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.desc(reports.createdAt),
            OrderingTerm.desc(reports.id),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (
            report: StoredReport(row.readTable(reports)),
            planVersionNumber: row.readTableOrNull(versions)?.versionNumber,
          ),
      ],
    );
  }

  /// Records a finished build (S06-13 AC1; design 6.8, step 4): its
  /// `reports` row, through the write path (D5), and this phone's
  /// `file_states` row of kind `report` for its file (it has the original,
  /// queued for upload as a photo's is), in one transaction that joins the
  /// caller's. The file must already be at the row's path.
  Future<StoredReport> recordBuild(BuiltReportFields built) async {
    final s = await stamp();
    return db.transaction(() async {
      final row = await writer.insert(
        db.reports,
        ReportsCompanion(
          id: Value(built.id),
          propertyId: Value(built.propertyId),
          year: Value(built.year),
          planVersionId: Value(built.planVersionId),
          appVersion: Value(built.appVersion),
          formRevision: Value(built.formRevision),
          sections: Value(jsonEncode(built.sections)),
          pageCount: Value(built.pageCount),
          sizeBytes: Value(built.sizeBytes),
          contentHash: Value(built.contentHash),
        ),
        s,
      );
      final at = stampTime(s.at);
      await db
          .into(db.fileStates)
          .insert(
            FileStatesCompanion.insert(
              id: newId(),
              createdAt: at,
              createdBy: s.by,
              updatedAt: at,
              updatedBy: s.by,
              fileId: built.id,
              kind: 'report',
              hasOriginal: const Value(true),
              uploadState: const Value('queued'),
            ),
          );
      return StoredReport(row);
    });
  }

  /// "Mark as filed" and "Not filed" (S06-14 AC1; D41): sets built report
  /// [id]'s `filed_on` to the day [filedOn], a work date (D2), or clears it
  /// when [filedOn] is null, through the write path (D5). The write names
  /// that one column, so nothing else changes but the stamp; the same value
  /// again writes nothing.
  ///
  /// Throws an [ArgumentError], writing nothing, when [filedOn] has a time
  /// of day or is after today's local date by the clock (a future day is a
  /// validation), and a [StateError] when there is no such report or it is
  /// deleted.
  Future<StoredReport> setFiledOn(String id, DateTime? filedOn) async {
    final String? text;
    if (filedOn == null) {
      text = null;
    } else {
      text = DateOnlyConverter.format(filedOn);
      if (dateOnly(filedOn).isAfter(today())) {
        throw ArgumentError.value(filedOn, 'filedOn', 'is after today');
      }
    }
    final s = await stamp();
    return db.transaction(() async {
      final stored = await (db.select(
        db.reports,
      )..where((r) => r.id.equals(id))).getSingleOrNull();
      if (stored == null || stored.deletedAt != null) {
        throw StateError('No built report $id');
      }
      final row = await writer.update(
        db.reports,
        id,
        ReportsCompanion(filedOn: Value(text)),
        s,
      );
      return StoredReport(row!);
    });
  }

  /// "Delete" (S06-13 AC6; D3): marks built report [id] deleted. The row
  /// stays, for sync, and its file is left for the sweep, which removes it
  /// 30 days later (`deletedFileRetention`). Nothing happens when there is
  /// no such row or it is already deleted.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await writer.softDelete(db.reports, id, s);
  }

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
