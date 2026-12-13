// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/document_kind.dart';
import '../converters.dart';
import 'common.dart';
import 'log_entries.dart';
import 'properties.dart';

/// A file kept for a property, such as the plan's source PDF (PLN-3).
class Documents extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The entry it belongs to (receipts, S03-18), or null. A foreign key
  /// since S03-7: S02-5 removed the cycle through `plan_versions`.
  TextColumn get logEntryId => text().nullable().references(LogEntries, #id)();

  TextColumn get kind => textEnum<DocumentKind>().check(
    kind.isIn(const ['planSource', 'receipt', 'letter', 'other']),
  )();

  /// The original file name, e.g. "Plan 2024.PDF".
  TextColumn get fileName => text()();

  /// Path of the local copy, relative to the app documents folder.
  TextColumn get localPath => text()();
  TextColumn get mimeType => text().nullable()();

  /// The file's size in bytes, or null when unknown. Read tolerantly: a
  /// value that isn't a whole number of zero or more reads as null, never
  /// failing the row (S07-17; D16, D17). Still INTEGER in SQL.
  IntColumn get sizeBytes =>
      customType(const StoredSizeBytesType())
          .nullable()
          .map(const StoredSizeBytesConverter())();

  /// Null until the file is synced.
  TextColumn get driveFileId => text().nullable()();

  /// The file's SHA-256 in lowercase hex: with the id, its identity (D12,
  /// F7). Set when the file is saved; documents saved before S03-7 get it
  /// from a pass after the database opens (AC13).
  TextColumn get contentHash =>
      text().nullable().check(contentHash.length.equals(64))();
}
