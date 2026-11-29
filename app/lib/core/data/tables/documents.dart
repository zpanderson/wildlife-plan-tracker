// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/document_kind.dart';
import 'common.dart';
import 'properties.dart';

/// A file kept for a property, such as the plan's source PDF (PLN-3).
class Documents extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The entry it belongs to (receipts, later sprints); null this sprint.
  /// Not a foreign key, since `log_entries` points back here through
  /// `plan_versions`, and drift can't order tables that form a cycle.
  TextColumn get logEntryId => text().nullable()();

  TextColumn get kind => textEnum<DocumentKind>().check(
    kind.isIn(const ['planSource', 'receipt', 'letter', 'other']),
  )();

  /// The original file name, e.g. "Plan 2024.PDF".
  TextColumn get fileName => text()();

  /// Path of the local copy, relative to the app documents folder.
  TextColumn get localPath => text()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get sizeBytes => integer().nullable()();

  /// Null until the file is synced.
  TextColumn get driveFileId => text().nullable()();
}
