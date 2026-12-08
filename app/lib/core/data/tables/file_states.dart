// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'common.dart';

/// What this phone holds of a photo, document or built report's file (F3,
/// D12; S03-7, S06-1).
/// Local like `local_settings`, never synced: each phone has its own. No
/// row means this phone has nothing for that file yet.
class FileStates extends Table with CommonColumns {
  /// The photo's, document's or report's id. UNIQUE, which a local table
  /// may have (D8 is about shared tables); no foreign key, since it can
  /// name any of those tables.
  TextColumn get fileId => text().unique()();

  /// `photo`, `document` or `report` (S06-1). From schema 6 the CHECK is
  /// only "not blank" (spaces, tabs and line breaks alone are refused;
  /// D17), so a later kind needs no rebuild.
  TextColumn get kind => text()();

  /// Whether this phone has the original, and the display copy.
  BoolColumn get hasOriginal => boolean().withDefault(const Constant(false))();
  BoolColumn get hasDisplay => boolean().withDefault(const Constant(false))();

  /// The display copy's size: set, and above 0, exactly when [hasDisplay].
  IntColumn get displaySizeBytes => integer().nullable()();

  /// `queued` or `uploaded` (PHO-6); null when this phone has nothing to
  /// upload. The sync sprint may add states.
  TextColumn get uploadState =>
      text().nullable().check(uploadState.isIn(const ['queued', 'uploaded']))();

  /// Whether a photo taken with the app's camera was also saved to this
  /// phone's gallery: `saved` or `failed` (Q69, Q73). Set for camera photos
  /// and null for gallery ones, by the photo repository's rule.
  TextColumn get galleryCopy =>
      text().nullable().check(galleryCopy.isIn(const ['saved', 'failed']))();

  /// A NULL comparison must not let a row through, so each side says
  /// IS NULL or IS NOT NULL explicitly.
  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(kind, char(9, 10, 13, 32))) > 0)',
    'CHECK ((has_display = 0 AND display_size_bytes IS NULL) OR '
        '(has_display = 1 AND display_size_bytes IS NOT NULL AND '
        'display_size_bytes > 0))',
  ];
}
