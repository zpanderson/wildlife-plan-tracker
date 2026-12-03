import 'package:drift/drift.dart';

import 'common.dart';
import 'log_entries.dart';
import 'map_features.dart';
import 'properties.dart';

/// A link between a log entry and a map feature it names (MAP-5, O9; map
/// design M1, D19). One row per link; its id is the UUID v5 of the entry id
/// and the feature id, so unlinking and linking again uses one row. No
/// UNIQUE constraint (D8): the id makes a second row for a pair impossible
/// from this app. That the entry and the feature belong to the link's
/// property is the repository's rule.
@TableIndex(name: 'entry_features_entry', columns: {#logEntryId})
@TableIndex(name: 'entry_features_feature', columns: {#mapFeatureId})
class EntryFeatures extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get logEntryId => text().references(LogEntries, #id)();
  TextColumn get mapFeatureId => text().references(MapFeatures, #id)();
}
