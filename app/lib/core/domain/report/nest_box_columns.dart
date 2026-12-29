/// "Nest box checks, version 1" (S17-8; RPT-4, D54; nest box design 5.7):
/// one list of columns and its rows, one per check of the report's Nest
/// boxes section, a deleted box's included. No worked-out figure.
///
/// Headers, order and types are a wire format (D6): a column is only ever
/// added at the end. "Status" and "Actions" write their own words, never a
/// screen's label, and a stored word this build doesn't know writes as
/// stored (D54 as amended).
library;

import '../census/nest_box_check.dart';
import '../census/species_list.dart';
import 'census_columns.dart' show fixedWord;
import 'entry_columns.dart';
import 'nest_box_section.dart';
import 'year_report.dart';

/// "Status"'s words, by stored word.
String? exportBoxStatusText(String word) => switch (word) {
  BoxStatuses.empty => 'Empty',
  BoxStatuses.nest => 'Nest',
  BoxStatuses.eggs => 'Eggs',
  BoxStatuses.young => 'Young',
  BoxStatuses.fledged => 'Fledged',
  BoxStatuses.failed => 'Failed',
  BoxStatuses.roost => 'Roosting',
  _ => null,
};

/// "Actions"' words, by stored word.
String? exportBoxActionText(String word) => switch (word) {
  BoxActions.cleaned => 'Cleaned out',
  BoxActions.removedNest => 'Removed nest',
  BoxActions.repaired => 'Repaired',
  BoxActions.removedPests => 'Removed wasps or ants',
  _ => null,
};

/// One row of the nest box checks: a check with its round's entry.
final class ExportedBoxCheck {
  const ExportedBoxCheck({
    required this.row,
    required this.work,
    required this.species,
  });

  final NestBoxRoundCheck row;

  /// The round in "Work by activity": its practice and activity as the
  /// entries' file has them.
  final ReportWorkEntry work;
  final PropertySpeciesList species;

  BoxFinding get finding => row.finding;

  String? nameOf(String? key) => key == null ? null : species.info(key).name;

  /// The later of the entry's and the check's changes (Q259).
  DateTime get lastChangedAt {
    final entry = work.entry.updatedAt;
    final own = row.check.updatedAt;
    return own != null && own.isAfter(entry) ? own : entry;
  }
}

/// "Nest box checks, version 1": 17 columns. "Logged at (UTC)" is when the
/// box was checked: a round is saved box by box (D83).
final List<ExportColumn<ExportedBoxCheck>>
nestBoxCheckColumns = List.unmodifiable(<ExportColumn<ExportedBoxCheck>>[
  ExportColumn('Date', ColumnType.date, (r) => r.work.exported.startDate),
  ExportColumn('Practice', ColumnType.text, (r) => r.work.exported.practice),
  ExportColumn(
    'Activity',
    ColumnType.text,
    (r) => exportActivityText(r.work.exported.activity),
  ),
  ExportColumn('Box', ColumnType.text, (r) => r.row.box.name),
  ExportColumn('Box ID', ColumnType.text, (r) => r.row.box.id),
  ExportColumn('For', ColumnType.text, (r) => r.nameOf(r.row.box.targetKey)),
  ExportColumn(
    'Status',
    ColumnType.text,
    (r) => fixedWord(r.finding.status, exportBoxStatusText),
  ),
  ExportColumn(
    'Species',
    ColumnType.text,
    (r) => r.nameOf(r.finding.speciesKey),
  ),
  ExportColumn('Species key', ColumnType.text, (r) => r.finding.speciesKey),
  ExportColumn('Adults', ColumnType.number, (r) => r.finding.adults),
  ExportColumn('Eggs', ColumnType.number, (r) => r.finding.eggs),
  ExportColumn('Young', ColumnType.number, (r) => r.finding.young),
  ExportColumn(
    'Actions',
    ColumnType.text,
    (r) => r.finding.actions.isEmpty
        ? null
        : [
            for (final action in r.finding.actions)
              fixedWord(action, exportBoxActionText),
          ].join('; '),
  ),
  ExportColumn('Notes', ColumnType.text, (r) => r.finding.notes),
  ExportColumn(
    'Observers',
    ColumnType.text,
    (r) => r.work.exported.performedBy,
  ),
  ExportColumn(
    'Logged at (UTC)',
    ColumnType.instant,
    (r) => r.row.check.createdAt,
  ),
  ExportColumn(
    'Last changed at (UTC)',
    ColumnType.instant,
    (r) => r.lastChangedAt,
  ),
]);

/// [report]'s nest box checks, round by round in the section's order. Empty
/// with no section.
List<ExportedBoxCheck> exportedBoxChecks(YearReport report) {
  final section = report.nestBoxes;
  if (section == null) return const [];
  final work = {for (final entry in report.workEntries) entry.entry.id: entry};
  return [
    for (final round in section.rounds)
      for (final check in round.checks)
        ExportedBoxCheck(
          row: check,
          work: work[round.entryId]!,
          species: section.speciesList,
        ),
  ];
}
