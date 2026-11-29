import 'package:drift/drift.dart';

import 'common.dart';
import 'properties.dart';

/// A manual "Done" mark for a practice without a target, for one year
/// (LOG-5, Q5).
class PracticeCompletions extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get practiceKey => text()();
  IntColumn get year => integer()();
}
