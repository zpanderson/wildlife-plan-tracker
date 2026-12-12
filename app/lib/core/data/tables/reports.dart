import 'package:drift/drift.dart';

import 'common.dart';
import 'plan_versions.dart';
import 'properties.dart';

/// One built annual report PDF (RPT-5; S06-1, D51; reports design 6.2).
///
/// Everything about the build is set once: the row records a file that
/// never changes. The id is a UUID v4 made before the file is saved under
/// it; the file is `reports/<propertyId>/<id>.pdf`, built from the ids
/// (D12), and what this phone holds of it is a `file_states` row of kind
/// `report`. "Delete" is a soft delete (D3); the file goes later, by the
/// sweep. Only `filed_on` and `drive_file_id` change.
///
/// `sections` is a JSON list of section keys (`form`, `cover`, `summary`,
/// `work`, `census`, `map`, `photos`, `documents`, `expenses`) with no
/// CHECK listing them (D17): keys a newer build writes are kept. No merge
/// groups and no UNIQUE (D8). The names are permanent (D6).
@TableIndex(name: 'reports_property_year', columns: {#propertyId, #year})
class Reports extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// The report's year.
  IntColumn get year => integer()();

  /// The plan version that counts for the year (`versionForYear`); null
  /// with no plan in effect.
  TextColumn get planVersionId =>
      text().nullable().references(PlanVersions, #id)();

  /// The app's version that built it (`appVersion`).
  TextColumn get appVersion => text()();

  /// The form's revision as its file gives it ("07/08"). Every build sets
  /// it (O68); null only in a row this build didn't write.
  TextColumn get formRevision => text().nullable()();

  /// The package's section keys, in order, as a JSON list.
  TextColumn get sections => text()();

  IntColumn get pageCount => integer()();
  IntColumn get sizeBytes => integer()();

  /// The file's SHA-256 in lowercase hex: with the id, its identity (D12).
  TextColumn get contentHash => text()();

  /// When the report was filed ("Mark as filed"), a work date
  /// `YYYY-MM-DD` (D2), or null.
  TextColumn get filedOn => text().nullable()();

  /// The file's id in Drive, as `photos.drive_file_id`.
  TextColumn get driveFileId => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(app_version, char(9, 10, 13, 32))) > 0)',
    'CHECK (json_valid(sections))',
    'CHECK (page_count > 0)',
    'CHECK (size_bytes > 0)',
    'CHECK (length(content_hash) = 64 AND '
        "content_hash NOT GLOB '*[^0-9a-f]*')",
    'CHECK (filed_on IS NULL OR filed_on GLOB '
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
  ];
}
