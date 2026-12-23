/// One list of columns per kind of record that is exported (S06-3; RPT-4,
/// SYN-8, D54; reports design 6.9): a permanent header, a type and one
/// value function each. The CSV, the report's tables and, later, the
/// Activity Log Sheet are written from it.
///
/// Headers, order and types are a wire format (D6): a column is only ever
/// added at the end; none is renamed, moved or removed. The value functions
/// give raw values ([ColumnType] says which Dart type), so each writer
/// formats them its own way; the CSV's are in `csv_text.dart`.
library;

import '../activity.dart';
import '../practice_unit.dart';

/// What a column holds, and so which Dart type its value function gives.
enum ColumnType {
  /// A [String].
  text,

  /// A [num]. Written in its shortest form unless the column fixes its
  /// [ExportColumn.fractionDigits].
  number,

  /// A calendar date: a [DateTime] whose year, month and day are the date
  /// (the app's work dates are UTC midnight, D2).
  date,

  /// A moment: a [DateTime], written in UTC to the millisecond (D2).
  instant,

  /// A [bool]: yes or no.
  yesNo,
}

/// One exported column of records of type [T].
final class ExportColumn<T> {
  const ExportColumn(this.header, this.type, this.value, {this.fractionDigits});

  /// The permanent header (D6).
  final String header;

  final ColumnType type;

  /// The record's raw value, of [type]'s Dart type, or null for a blank
  /// cell.
  final Object? Function(T record) value;

  /// For a [ColumnType.number] column: the digits after the point, always
  /// written; null for the number's shortest form.
  final int? fractionDigits;

  @override
  String toString() => 'ExportColumn($header, ${type.name})';
}

/// Where an entry stands against the year's plan (`classifyEntries`), as
/// the "Plan status" column says it. The list can grow; the column is
/// text.
enum ExportPlanStatus {
  /// For one of the year's practices.
  planned('Planned'),

  /// For a practice retired during the year (S02-16).
  retired('Retired'),

  /// For a practice of the property's plans that doesn't apply in the year
  /// (S02-19 AC18).
  outsidePlanYears('Outside plan years'),

  /// Not for any practice of the property's plans.
  unplanned('Unplanned');

  const ExportPlanStatus(this.label);

  /// The column's text.
  final String label;
}

/// The Activity column's text for [activity] (S06-7 AC8; D54 as amended,
/// design 6.9): seven values of the column's own, never `Activity.label`,
/// so a screen's label can be reworded or translated (NFR-13) without
/// changing what an export or the Sheet (SYN-8) says. A value is never
/// reworded; the list only grows.
String exportActivityText(Activity activity) => switch (activity) {
  Activity.habitatControl => 'Habitat control',
  Activity.erosionControl => 'Erosion control',
  Activity.predatorControl => 'Predator control',
  Activity.supplementalWater => 'Supplemental water',
  Activity.supplementalFood => 'Supplemental food',
  Activity.supplementalShelter => 'Supplemental shelter',
  Activity.census => 'Census counts',
};

/// One entry as the entries' columns read it (S06-3): plain values, built
/// from the rows by the report's model (S06-5), so the PDF and the CSV
/// agree.
final class ExportedEntry {
  ExportedEntry({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.activity,
    required this.practice,
    required this.planStatus,
    this.amount,
    this.unit,
    this.hours,
    this.costCents,
    this.performedBy,
    Iterable<String> featureNames = const [],
    this.loggedOnSite,
    this.loggedLatitude,
    this.loggedLongitude,
    this.loggedAccuracyM,
    this.notes,
    this.photoCount = 0,
    this.documentCount = 0,
    required this.isLate,
    this.planVersionNumber,
    required this.createdAt,
    required this.updatedAt,
    this.details,
  }) : featureNames = List.unmodifiable(featureNames);

  /// The entry's row id.
  final String id;

  /// The first and last day of the work: dates (D2); equal for one day.
  final DateTime startDate;
  final DateTime endDate;

  final Activity activity;

  /// The plan practice's description, or what was done for unplanned work.
  final String? practice;

  final ExportPlanStatus planStatus;
  final double? amount;
  final PracticeUnit? unit;
  final double? hours;
  final int? costCents;
  final String? performedBy;

  /// The names of the entry's map features, in any order.
  final List<String> featureNames;

  /// Whether it was logged on the property (LOG-14); null when where it
  /// was logged wasn't recorded.
  final bool? loggedOnSite;

  /// Where the phone was when the entry was first saved, as stored.
  final double? loggedLatitude;
  final double? loggedLongitude;
  final double? loggedAccuracyM;

  final String? notes;
  final int photoCount;
  final int documentCount;

  /// Saved after its year had ended (LOG-8, `isLate`).
  final bool isLate;

  /// The number of the plan version in effect on the start date; null with
  /// none.
  final int? planVersionNumber;

  /// When it was logged, and last changed (UTC instants).
  final DateTime createdAt;
  final DateTime updatedAt;

  /// What was said about the job, as running text (`EntryAnswers.text`,
  /// S11-3); null with no answers.
  final String? details;
}

/// The entries' columns. Version 1 is the first 23, in this order; later
/// columns are only ever added at the end ("Who logged it" comes with
/// USR-4). "Details" (S11-3) is for reading: its header and place are the
/// wire format, its wording is not.
final List<ExportColumn<ExportedEntry>>
entryColumns = List.unmodifiable(<ExportColumn<ExportedEntry>>[
  ExportColumn('Start date', ColumnType.date, (e) => e.startDate),
  ExportColumn('End date', ColumnType.date, (e) => e.endDate),
  ExportColumn(
    'Activity',
    ColumnType.text,
    (e) => exportActivityText(e.activity),
  ),
  ExportColumn('Practice', ColumnType.text, (e) => e.practice),
  ExportColumn('Plan status', ColumnType.text, (e) => e.planStatus.label),
  ExportColumn('Amount', ColumnType.number, (e) => e.amount),
  // No amount, no unit: the unit only says what the amount counts.
  ExportColumn(
    'Unit',
    ColumnType.text,
    (e) => e.amount == null ? null : e.unit?.name,
  ),
  ExportColumn('Hours', ColumnType.number, (e) => e.hours),
  ExportColumn(
    'Cost (USD)',
    ColumnType.number,
    (e) => switch (e.costCents) {
      final cents? => cents / 100,
      null => null,
    },
    fractionDigits: 2,
  ),
  ExportColumn('Performed by', ColumnType.text, (e) => e.performedBy),
  ExportColumn(
    'Map features',
    ColumnType.text,
    (e) => e.featureNames.isEmpty
        ? null
        : ([...e.featureNames]..sort(compareFeatureNameText)).join('; '),
  ),
  ExportColumn('Logged on site', ColumnType.yesNo, (e) => e.loggedOnSite),
  ExportColumn('Logged latitude', ColumnType.number, (e) => e.loggedLatitude),
  ExportColumn('Logged longitude', ColumnType.number, (e) => e.loggedLongitude),
  ExportColumn(
    'Logged accuracy (m)',
    ColumnType.number,
    (e) => e.loggedAccuracyM,
  ),
  ExportColumn('Notes', ColumnType.text, (e) => e.notes),
  ExportColumn('Photos', ColumnType.number, (e) => e.photoCount),
  ExportColumn('Documents', ColumnType.number, (e) => e.documentCount),
  ExportColumn('Entered late', ColumnType.yesNo, (e) => e.isLate),
  ExportColumn('Plan version', ColumnType.number, (e) => e.planVersionNumber),
  ExportColumn('Logged at (UTC)', ColumnType.instant, (e) => e.createdAt),
  ExportColumn('Last changed at (UTC)', ColumnType.instant, (e) => e.updatedAt),
  ExportColumn('Entry ID', ColumnType.text, (e) => e.id),
  ExportColumn('Details', ColumnType.text, (e) => e.details),
]);

/// Orders feature names ignoring case, then exactly, as the app lists
/// features (`compareFeatureNames`).
int compareFeatureNameText(String a, String b) {
  final byName = a.toLowerCase().compareTo(b.toLowerCase());
  return byName != 0 ? byName : a.compareTo(b);
}

/// [entries] in the export's order: by start date, then when logged
/// (`created_at`), then id. A new list; [entries] is unchanged.
List<ExportedEntry> sortExportedEntries(Iterable<ExportedEntry> entries) =>
    [...entries]..sort((a, b) {
      final byStart = a.startDate.compareTo(b.startDate);
      if (byStart != 0) return byStart;
      final byLogged = a.createdAt.compareTo(b.createdAt);
      return byLogged != 0 ? byLogged : a.id.compareTo(b.id);
    });
