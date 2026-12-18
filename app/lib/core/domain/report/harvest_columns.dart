/// "Harvest records, version 1" (S07-15 AC2, AC3, AC4; RPT-4, CEN-6, D54,
/// D65; census design 6.8): one list of columns, a permanent header, a type
/// and one value function each, and its rows: one per harvest record of the
/// year, worked out from the report's model (S07-13's Census section and
/// "Work by activity").
///
/// Headers, order and types are a wire format (D6): a column is only ever
/// added at the end. "Sex", "Age class" and "Weight type" write their own
/// words, and a stored word this build doesn't know writes as stored (D54
/// as amended). A measure stored as something other than a number is
/// blank: "not recorded" (D16).
library;

import '../census/census_records.dart';
import 'census_columns.dart' show fixedWord;
import 'census_section.dart';
import 'entry_columns.dart';
import 'year_report.dart';

/// "Sex"'s words, by stored word.
String? exportSexText(String word) => switch (word) {
  HarvestSexes.male => 'Male',
  HarvestSexes.female => 'Female',
  _ => null,
};

/// "Age class"'s words, by stored word.
String? exportAgeClassText(String word) => switch (word) {
  AgeClasses.juvenile => 'Juvenile',
  AgeClasses.adult => 'Adult',
  _ => null,
};

/// "Weight type"'s words, by stored word.
String? exportWeightTypeText(String word) => switch (word) {
  WeightKinds.fieldDressed => 'Field dressed',
  WeightKinds.live => 'Live',
  _ => null,
};

/// One row of the harvest records: a record with its entry.
final class ExportedHarvest {
  const ExportedHarvest({required this.record, required this.work});

  final CensusHarvestRecord record;

  /// Its entry in "Work by activity": the practice, plan status, map
  /// features, "Logged on site" and photos as the entries' file has them.
  final ReportWorkEntry work;

  HarvestInfo get row => record.row;

  /// The later of the entry's and the record's changes (Q259).
  DateTime get lastChangedAt {
    final entry = work.entry.updatedAt;
    final own = row.stamps.updatedAt;
    return own.isAfter(entry) ? own : entry;
  }
}

/// A measure column: [key]'s value when it is a number, else blank.
ExportColumn<ExportedHarvest> _measure(String header, String key) =>
    ExportColumn(header, ColumnType.number, (r) => r.row.measurements[key]);

/// "Harvest records, version 1": 28 columns (design 6.8). Later columns
/// are only ever added at the end.
final List<ExportColumn<ExportedHarvest>> harvestColumns = List.unmodifiable(
  <ExportColumn<ExportedHarvest>>[
    ExportColumn('Date', ColumnType.date, (r) => r.record.date),
    ExportColumn('Species', ColumnType.text, (r) => r.record.species.name),
    ExportColumn('Species key', ColumnType.text, (r) => r.row.speciesKey),
    ExportColumn('Number', ColumnType.number, (r) => r.row.quantity),
    ExportColumn(
      'Sex',
      ColumnType.text,
      (r) => fixedWord(r.row.sex, exportSexText),
    ),
    ExportColumn('Age (years)', ColumnType.number, (r) => r.row.ageYears),
    ExportColumn(
      'Age class',
      ColumnType.text,
      (r) => fixedWord(r.row.ageClass, exportAgeClassText),
    ),
    ExportColumn('Weight (lb)', ColumnType.number, (r) => r.row.weightLb),
    ExportColumn(
      'Weight type',
      ColumnType.text,
      (r) => fixedWord(r.row.weightKind, exportWeightTypeText),
    ),
    _measure('Antler points (left)', HarvestMeasureKeys.pointsLeft),
    _measure('Antler points (right)', HarvestMeasureKeys.pointsRight),
    _measure('Inside spread (in)', HarvestMeasureKeys.insideSpreadIn),
    _measure('Main beam left (in)', HarvestMeasureKeys.mainBeamLeftIn),
    _measure('Main beam right (in)', HarvestMeasureKeys.mainBeamRightIn),
    _measure('Base circumference left (in)', HarvestMeasureKeys.baseLeftIn),
    _measure('Base circumference right (in)', HarvestMeasureKeys.baseRightIn),
    _measure('Gross score (in)', HarvestMeasureKeys.grossScoreIn),
    ExportColumn('Lactating', ColumnType.yesNo, (r) => r.row.lactating),
    ExportColumn('Hunter', ColumnType.text, (r) => r.record.hunter),
    ExportColumn(
      'Map features',
      ColumnType.text,
      (r) => r.work.featureNames.isEmpty
          ? null
          : ([...r.work.featureNames]..sort(compareFeatureNameText)).join('; '),
    ),
    ExportColumn('Practice', ColumnType.text, (r) => r.work.exported.practice),
    ExportColumn(
      'Plan status',
      ColumnType.text,
      (r) => r.work.exported.planStatus.label,
    ),
    ExportColumn(
      'Logged on site',
      ColumnType.yesNo,
      (r) => r.work.exported.loggedOnSite,
    ),
    ExportColumn('Notes', ColumnType.text, (r) => r.work.entry.notes),
    ExportColumn(
      'Photos',
      ColumnType.number,
      (r) => r.work.exported.photoCount,
    ),
    ExportColumn(
      'Logged at (UTC)',
      ColumnType.instant,
      (r) => r.work.entry.createdAt,
    ),
    ExportColumn(
      'Last changed at (UTC)',
      ColumnType.instant,
      (r) => r.lastChangedAt,
    ),
    ExportColumn('Entry ID', ColumnType.text, (r) => r.record.harvest.entryId),
  ],
);

/// [report]'s harvest records (S07-15 AC2): one row a record of the year's
/// Census section, by date, then when logged, then entry id. Empty with no
/// Census section.
List<ExportedHarvest> exportedHarvests(YearReport report) {
  final census = report.census;
  if (census == null) return const [];
  final work = {for (final entry in report.workEntries) entry.entry.id: entry};
  return [
    for (final record in census.harvests)
      ExportedHarvest(record: record, work: work[record.harvest.entryId]!),
  ]..sort((a, b) {
    final byDate = a.record.date.compareTo(b.record.date);
    if (byDate != 0) return byDate;
    final byLogged = a.work.entry.createdAt.compareTo(b.work.entry.createdAt);
    return byLogged != 0
        ? byLogged
        : a.record.harvest.entryId.compareTo(b.record.harvest.entryId);
  });
}
