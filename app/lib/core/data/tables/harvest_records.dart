import 'package:drift/drift.dart';

import 'common.dart';
import 'log_entries.dart';
import 'properties.dart';

/// What a harvest record has beyond its log entry (CEN-6, CEN-8; S07-1,
/// D57, O80; census design 6.2): one animal, or a bag of one kind.
///
/// One row per entry at most, with the id `harvestRecordId(logEntryId)`
/// (D1); there is no UNIQUE constraint (D8). The date, the hunter and the
/// location are the entry's. `property_id` and `log_entry_id` are set once.
///
/// `sex` is the one list CHECK, since that list can't grow (D17).
/// `age_class` and `weight_kind` are lists that will grow, with no CHECK.
/// `measurements` is one JSON object of numbers by permanent key
/// (HarvestMeasureKeys), one merge field whose unknown keys are kept (D59).
/// `{age_years, age_class}` and `{weight_lb, weight_kind}` are merge
/// groups; no CHECK spans two fields (D8). Each number column states its
/// type and its widest range in one CHECK (D63). The names are permanent
/// (D6).
@TableIndex(name: 'harvest_records_entry', columns: {#logEntryId})
@TableIndex(name: 'harvest_records_property', columns: {#propertyId})
class HarvestRecords extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get logEntryId => text().references(LogEntries, #id)();
  TextColumn get speciesKey => text()();

  /// How many were taken: one deer, or a bag of birds of one kind.
  IntColumn get quantity => integer().withDefault(const Constant(1))();

  /// `male` or `female`; null is not recorded.
  TextColumn get sex => text().nullable()();
  RealColumn get ageYears => real().nullable()();
  TextColumn get ageClass => text().nullable()();
  RealColumn get weightLb => real().nullable()();
  TextColumn get weightKind => text().nullable()();

  /// 1 yes, 0 no, null not recorded (O80).
  IntColumn get lactating => integer().nullable()();

  /// A JSON object of numbers by key, `{}` with none.
  TextColumn get measurements => text().withDefault(const Constant('{}'))();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(species_key, char(9, 10, 13, 32))) > 0)',
    'CHECK (typeof(quantity) = \'integer\' '
        'AND quantity BETWEEN 1 AND 1000000)',
    "CHECK (sex IS NULL OR sex IN ('male', 'female'))",
    'CHECK (age_years IS NULL OR (typeof(age_years) = \'real\' '
        'AND age_years >= 0 AND age_years <= 1000))',
    'CHECK (weight_lb IS NULL OR (typeof(weight_lb) = \'real\' '
        'AND weight_lb > 0 AND weight_lb <= 1000000))',
    'CHECK (lactating IS NULL OR (typeof(lactating) = \'integer\' '
        'AND lactating IN (0, 1)))',
    'CHECK (json_valid(measurements) '
        "AND json_type(measurements) = 'object')",
  ];
}
