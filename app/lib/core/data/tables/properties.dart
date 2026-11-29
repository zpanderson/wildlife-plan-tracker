import 'package:drift/drift.dart';

import '../converters.dart';
import 'common.dart';

/// A tract the user manages (PLN-1). No boundary yet.
class Properties extends Table with CommonColumns {
  TextColumn get name => text()();
  TextColumn get county => text().nullable()();
  TextColumn get appraisalDistrict => text().nullable()();
  RealColumn get totalAcres => real().nullable()();
  RealColumn get wildlifeAcres => real().nullable()();
  TextColumn get ecoregion => text().nullable()();

  /// Appraisal account numbers, as JSON text.
  TextColumn get accountNumbers => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();

  /// Owner names, as JSON text.
  TextColumn get owners => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();
}
