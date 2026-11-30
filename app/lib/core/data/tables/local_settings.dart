import 'package:drift/drift.dart';

import 'common.dart';

/// Device-local settings, never synced: `currentUserId`, `lastPropertyId`,
/// `deviceId`.
class LocalSettings extends Table with CommonColumns {
  TextColumn get key => text().unique()();
  TextColumn get value => text()();
}
