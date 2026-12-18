/// "Census counts, version 1" (S07-15 AC1, AC3, AC4; RPT-4, D54, D65;
/// census design 6.8): one list of columns, a permanent header, a type and
/// one value function each, and its rows: one per survey, species and
/// class (the sum of the live lines), worked out from the report's model
/// (S07-13's Census section and "Work by activity"), never from the rows
/// again.
///
/// Headers, order and types are a wire format (D6): a column is only ever
/// added at the end. Each fixed list ("Survey", "Observed from", "Wind
/// direction", "Class") writes its own words, never a screen's label, and
/// a stored word this build doesn't know writes as stored (D54 as
/// amended). No figure is exported (D51): acres per deer and the ratios
/// are worked out from "Visible acres", "Class" and "Count".
library;

import '../census/census_records.dart';
import '../census/herd_figures.dart' show hundredthsHalfUp;
import 'census_section.dart';
import 'entry_columns.dart';
import 'year_report.dart';

/// "Survey"'s words, by stored method (design 6.8). The list grows with
/// CEN-2.
String? exportSurveyText(String method) => switch (method) {
  CensusMethods.spotlight => 'Spotlight count',
  CensusMethods.incidental => 'Incidental observation',
  CensusMethods.custom => 'Other survey',
  _ => null,
};

/// "Observed from"'s words, by stored word.
String? exportObservedFromText(String word) => switch (word) {
  ObservedFromWords.feeder => 'Feeder',
  ObservedFromWords.foodPlot => 'Food plot',
  ObservedFromWords.blind => 'Blind',
  ObservedFromWords.vehicle => 'Vehicle',
  ObservedFromWords.other => 'Other',
  _ => null,
};

/// "Wind direction"'s words, by stored word (Q254): the eight points as
/// stored, "Calm" and "Variable".
String? exportWindDirectionText(String word) => switch (word) {
  'calm' => 'Calm',
  'variable' => 'Variable',
  _ when WindDirections.all.contains(word) => word,
  _ => null,
};

/// "Class"'s words, by stored class key.
String? exportClassText(String classKey) => switch (classKey) {
  CensusClassKeys.adultMale => 'Adult male',
  CensusClassKeys.adultFemale => 'Adult female',
  CensusClassKeys.young => 'Young',
  CensusClassKeys.adult => 'Adult',
  CensusClassKeys.unidentified => 'Unidentified',
  _ => null,
};

/// [word] in its column's words ([words]), or as stored when this build
/// doesn't know it (D16, D54 as amended); null for none.
String? fixedWord(String? word, String? Function(String word) words) =>
    word == null ? null : words(word) ?? word;

/// A time of day in minutes after midnight as "21:42" (24 hours).
String exportTimeText(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// [value] rounded half up to two decimals as the app shows it (D60's
/// rounding), so the file and the report agree on the last digit.
double? _twoDecimals(double? value) =>
    value == null || !value.isFinite ? null : hundredthsHalfUp(value) / 100;

/// One row of the census counts: a survey with one species and class, or
/// a survey with no counts ([speciesKey] null, [count] 0).
final class ExportedCensusCount {
  const ExportedCensusCount({
    required this.record,
    required this.work,
    this.run,
    this.speciesKey,
    this.speciesName,
    this.classKey,
    this.classLabel,
    required this.count,
  });

  /// The survey and its entry.
  final CensusSurveyRecord record;

  /// Its entry in "Work by activity": the practice, plan status, map
  /// features and photos as the entries' file has them.
  final ReportWorkEntry work;

  /// The count as the season reads it (its miles and acres); null for an
  /// observation or another survey.
  final CensusRun? run;

  final String? speciesKey;
  final String? speciesName;
  final String? classKey;

  /// The species' own word for the class ("Buck"; "Other" for a class its
  /// labels don't name).
  final String? classLabel;
  final int count;

  CensusSurveyInfo get survey => record.row;

  /// The latest of the entry's, the survey's and its lines' changes,
  /// deleted lines included (Q259): the same on every row of the survey.
  DateTime get lastChangedAt => [
    work.entry.updatedAt,
    survey.stamps.updatedAt,
    ?record.survey.linesChangedAt,
  ].reduce((a, b) => b.isAfter(a) ? b : a);
}

/// "Census counts, version 1": 27 columns (design 6.8). Later columns are
/// only ever added at the end.
final List<ExportColumn<ExportedCensusCount>>
censusCountColumns = List.unmodifiable(<ExportColumn<ExportedCensusCount>>[
  ExportColumn('Date', ColumnType.date, (r) => r.record.date),
  ExportColumn(
    'Survey',
    ColumnType.text,
    (r) => fixedWord(r.survey.method, exportSurveyText),
  ),
  ExportColumn('Survey name', ColumnType.text, (r) => r.survey.methodName),
  ExportColumn('Practice', ColumnType.text, (r) => r.work.exported.practice),
  ExportColumn(
    'Plan status',
    ColumnType.text,
    (r) => r.work.exported.planStatus.label,
  ),
  ExportColumn(
    'Map features',
    ColumnType.text,
    (r) => r.work.featureNames.isEmpty
        ? null
        : ([...r.work.featureNames]..sort(compareFeatureNameText)).join('; '),
  ),
  ExportColumn(
    'Start time',
    ColumnType.text,
    (r) => switch (r.survey.startMinute) {
      final minute? => exportTimeText(minute),
      null => null,
    },
  ),
  ExportColumn(
    'End time',
    ColumnType.text,
    (r) => switch (r.survey.endMinute) {
      final minute? => exportTimeText(minute),
      null => null,
    },
  ),
  ExportColumn('Observers', ColumnType.text, (r) => r.record.observers),
  ExportColumn(
    'Observed from',
    ColumnType.text,
    (r) => fixedWord(r.survey.observedFrom, exportObservedFromText),
  ),
  ExportColumn(
    'Temperature (F)',
    ColumnType.number,
    (r) => r.survey.temperatureF,
  ),
  ExportColumn('Wind (mph)', ColumnType.number, (r) => r.survey.windMph),
  ExportColumn(
    'Wind direction',
    ColumnType.text,
    (r) => fixedWord(r.survey.windDirection, exportWindDirectionText),
  ),
  ExportColumn(
    'Cloud cover (%)',
    ColumnType.number,
    (r) => r.survey.cloudCoverPct,
  ),
  ExportColumn('Weather notes', ColumnType.text, (r) => r.survey.weatherNotes),
  ExportColumn(
    'Route miles',
    ColumnType.number,
    (r) => _twoDecimals(r.run?.acres.miles),
    fractionDigits: 2,
  ),
  ExportColumn(
    'Visible acres',
    ColumnType.number,
    (r) => _twoDecimals(r.run?.acres.visibleAcres),
    fractionDigits: 2,
  ),
  ExportColumn('Species', ColumnType.text, (r) => r.speciesName),
  ExportColumn('Species key', ColumnType.text, (r) => r.speciesKey),
  ExportColumn(
    'Class',
    ColumnType.text,
    (r) => fixedWord(r.classKey, exportClassText),
  ),
  ExportColumn('Class label', ColumnType.text, (r) => r.classLabel),
  ExportColumn('Count', ColumnType.number, (r) => r.count),
  ExportColumn('Notes', ColumnType.text, (r) => r.record.notes),
  ExportColumn('Photos', ColumnType.number, (r) => r.work.exported.photoCount),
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
  ExportColumn('Entry ID', ColumnType.text, (r) => r.record.entryId),
]);

/// [report]'s census counts (S07-15 AC1): one row per survey of the year's
/// Census section, species and class, the sum of its live lines (a class
/// whose lines add up to 0 adds none); a survey with none has one row with
/// no species and a count of 0. By date, then when logged, then entry id;
/// a survey's rows by species name (then key), its classes in the species'
/// labels' order, then the classes they don't name. Empty with no Census
/// section.
List<ExportedCensusCount> exportedCensusCounts(YearReport report) {
  final census = report.census;
  if (census == null) return const [];
  final work = {for (final entry in report.workEntries) entry.entry.id: entry};
  final runs = {for (final run in census.runs) run.record.entryId: run};
  final records =
      [
        ...[for (final run in census.runs) run.record],
        ...census.observations,
        ...census.otherSurveys,
      ]..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        if (byDate != 0) return byDate;
        final byLogged = work[a.entryId]!.entry.createdAt.compareTo(
          work[b.entryId]!.entry.createdAt,
        );
        return byLogged != 0 ? byLogged : a.entryId.compareTo(b.entryId);
      });
  return [
    for (final record in records)
      ..._rowsOf(record, work[record.entryId]!, runs[record.entryId], census),
  ];
}

List<ExportedCensusCount> _rowsOf(
  CensusSurveyRecord record,
  ReportWorkEntry work,
  CensusRun? run,
  CensusSection census,
) {
  final totals = record.survey.totals;
  final keys =
      [
        for (final key in totals.speciesKeys)
          if (totals.speciesTotal(key) > 0) key,
      ]..sort((a, b) {
        final nameA = census.speciesOf(a).name.toLowerCase();
        final nameB = census.speciesOf(b).name.toLowerCase();
        final byName = nameA.compareTo(nameB);
        return byName != 0 ? byName : a.compareTo(b);
      });
  final rows = <ExportedCensusCount>[];
  for (final key in keys) {
    final species = census.speciesOf(key);
    final classes = totals.classesOf(key);
    final named = species.labels?.classKeys ?? const <String>[];
    final ordered = [
      for (final classKey in named)
        if ((classes[classKey] ?? 0) > 0) classKey,
      for (final classKey in classes.keys)
        if (!named.contains(classKey) && classes[classKey]! > 0) classKey,
    ];
    for (final classKey in ordered) {
      rows.add(
        ExportedCensusCount(
          record: record,
          work: work,
          run: run,
          speciesKey: key,
          speciesName: species.name,
          classKey: classKey,
          classLabel: species.classLabel(classKey).label,
          count: classes[classKey]!,
        ),
      );
    }
  }
  if (rows.isEmpty) {
    rows.add(
      ExportedCensusCount(record: record, work: work, run: run, count: 0),
    );
  }
  return rows;
}
