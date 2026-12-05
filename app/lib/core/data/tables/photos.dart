// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'common.dart';
import 'log_entries.dart';
import 'map_features.dart';
import 'properties.dart';

/// A photo on a log entry or a map feature (PHO-1 to PHO-4, PHO-10; S03-7).
///
/// Only what is true on every phone is here (F3). What this phone holds of
/// the file (the original, the display copy, the upload and gallery state)
/// is in the local `file_states` table, and no path is stored: the file
/// store builds it from the kind, the ids and the extension (D12).
@TableIndex(name: 'photos_entry_position', columns: {#logEntryId, #position})
@TableIndex(
  name: 'photos_feature_position',
  columns: {#mapFeatureId, #position},
)
@TableIndex(name: 'photos_property', columns: {#propertyId})
class Photos extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();

  /// What the photo is on: exactly one of these is set. A photo belongs to
  /// one thing, so this is a column, unlike an entry's features (M1).
  TextColumn get logEntryId => text().nullable().references(LogEntries, #id)();
  TextColumn get mapFeatureId =>
      text().nullable().references(MapFeatures, #id)();

  /// The photo's place among its entry's or feature's photos, 1 to n. Not
  /// UNIQUE; the repository keeps 1 to n.
  IntColumn get position => integer().check(position.isBiggerOrEqualValue(1))();

  /// `camera` (taken with the app's camera) or `gallery` (PHO-10). Set
  /// once, when the photo is added.
  TextColumn get origin =>
      text().check(origin.isIn(const ['camera', 'gallery']))();

  /// The name the picker gave.
  TextColumn get fileName => text()();
  TextColumn get mimeType => text().check(
    mimeType.isIn(const [
      'image/jpeg',
      'image/png',
      'image/heic',
      'image/heif',
    ]),
  )();

  /// The original's size, unmodified (PHO-3).
  IntColumn get sizeBytes => integer().check(sizeBytes.isBiggerThanValue(0))();

  /// The original's pixels as stored, before orientation.
  IntColumn get width =>
      integer().nullable().check(width.isBiggerThanValue(0))();
  IntColumn get height =>
      integer().nullable().check(height.isBiggerThanValue(0))();

  /// The EXIF orientation, 1 to 8.
  IntColumn get orientation => integer()
      .withDefault(const Constant(1))
      .check(orientation.isBetweenValues(1, 8))();

  /// The original's SHA-256 in lowercase hex: with the id, the file's
  /// identity (D12).
  TextColumn get contentHash => text().check(contentHash.length.equals(64))();

  /// When the photo was taken (UTC), and where that came from: `exif` or
  /// `device`. Both or neither.
  DateTimeColumn get takenAt => dateTime().nullable()();
  TextColumn get takenAtSource =>
      text().nullable().check(takenAtSource.isIn(const ['exif', 'device']))();

  /// The photo's own position (WGS84), from EXIF or the phone's GPS when
  /// taken in the app. Both or neither, with `location_source` set exactly
  /// when they are, and an accuracy only from the phone (`device`).
  RealColumn get latitude =>
      real().nullable().check(latitude.isBetweenValues(-90, 90))();
  RealColumn get longitude =>
      real().nullable().check(longitude.isBetweenValues(-180, 180))();
  TextColumn get locationSource =>
      text().nullable().check(locationSource.isIn(const ['exif', 'device']))();
  RealColumn get locationAccuracyM => real()
      .named('location_accuracy_m')
      .nullable()
      .check(locationAccuracyM.isBiggerOrEqualValue(0))();

  TextColumn get caption => text().nullable()();

  /// Whether the annual report includes it. Its default depends on what the
  /// photo is on (Q68), so the repository always sets it.
  BoolColumn get includeInReport => boolean()();

  /// The file's id in Drive: the same for every account that can see it.
  TextColumn get driveFileId => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK ((log_entry_id IS NULL) != (map_feature_id IS NULL))',
    'CHECK ((latitude IS NULL) = (longitude IS NULL))',
    'CHECK ((location_source IS NULL) = (latitude IS NULL))',
    // IS, not =, so a NULL source can't let an accuracy through.
    "CHECK (location_accuracy_m IS NULL OR location_source IS 'device')",
    'CHECK ((taken_at IS NULL) = (taken_at_source IS NULL))',
  ];
}
