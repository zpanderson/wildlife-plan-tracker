// Raw `reports` and `report_answers` rows for S06-1's tests (schema 6):
// written with SQL, so a test can store what this build's writers never
// would (a key or value no field knows, sections that aren't a list of
// strings) and read back exactly what is stored.
import 'package:drift/drift.dart';

/// The stamps the rows get unless a test gives others.
const reportRowTime = '2026-03-14T10:30:15.123Z';
const reportRowUser = 'local:11111111-2222-4333-8444-555555555555';

/// A SHA-256 in lowercase hex, as `reports.content_hash` holds.
final reportRowHash = 'ab' * 32;

const _stamps =
    'id, created_at, created_by, updated_at, updated_by, deleted_at';

/// Inserts a `reports` row on [db] with raw SQL.
Future<void> insertReportRow(
  DatabaseConnectionUser db, {
  required String id,
  required String propertyId,
  int year = 2026,
  String createdAt = reportRowTime,
  String updatedAt = reportRowTime,
  String? deletedAt,
  String? planVersionId,
  String appVersion = '0.6.0',
  String? formRevision = '07/08',
  String sections = '["form","cover","summary","work"]',
  int pageCount = 38,
  int sizeBytes = 4200000,
  String? contentHash,
  String? filedOn,
  String? driveFileId,
}) => db.customStatement(
  'INSERT INTO reports ($_stamps, property_id, year, plan_version_id, '
  'app_version, form_revision, sections, page_count, size_bytes, '
  'content_hash, filed_on, drive_file_id) '
  'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  [
    id,
    createdAt,
    reportRowUser,
    updatedAt,
    reportRowUser,
    deletedAt,
    propertyId,
    year,
    planVersionId,
    appVersion,
    formRevision,
    sections,
    pageCount,
    sizeBytes,
    contentHash ?? reportRowHash,
    filedOn,
    driveFileId,
  ],
);

/// Inserts a `report_answers` row on [db] with raw SQL.
Future<void> insertAnswerRow(
  DatabaseConnectionUser db, {
  required String id,
  required String propertyId,
  int year = 2026,
  required String fieldKey,
  String? value,
  int? copiedFromYear,
  String createdAt = reportRowTime,
  String? deletedAt,
}) => db.customStatement(
  'INSERT INTO report_answers ($_stamps, property_id, year, field_key, '
  'value, copied_from_year) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  [
    id,
    createdAt,
    reportRowUser,
    createdAt,
    reportRowUser,
    deletedAt,
    propertyId,
    year,
    fieldKey,
    value,
    copiedFromYear,
  ],
);

/// Every row of [table] on [db] as SQLite stores it: each value with its
/// storage class (`typeof`) and its bytes in hex, in id order, so "byte
/// for byte as they were" can be compared.
Future<List<Map<String, Object?>>> storedRows(
  DatabaseConnectionUser db,
  String table,
  List<String> columns,
) async => [
  for (final row
      in await db
          .customSelect(
            'SELECT ${[for (final c in columns) 'typeof($c) AS "t_$c", hex($c) AS "h_$c"'].join(', ')} '
            'FROM $table ORDER BY id',
          )
          .get())
    row.data,
];

/// The columns of `report_answers`.
const reportAnswerColumns = [
  'id',
  'created_at',
  'created_by',
  'updated_at',
  'updated_by',
  'deleted_at',
  'property_id',
  'year',
  'field_key',
  'value',
  'copied_from_year',
];

/// The columns of `reports`.
const reportColumns = [
  'id',
  'created_at',
  'created_by',
  'updated_at',
  'updated_by',
  'deleted_at',
  'property_id',
  'year',
  'plan_version_id',
  'app_version',
  'form_revision',
  'sections',
  'page_count',
  'size_bytes',
  'content_hash',
  'filed_on',
  'drive_file_id',
];
