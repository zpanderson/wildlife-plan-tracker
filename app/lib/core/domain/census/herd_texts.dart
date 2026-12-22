/// The herd figures' words on a count's Entry screen (S07-12; the
/// backlog's "Texts and labels", "The herd figures"; design 6.3's figures'
/// forms): the route line, where its acres come from, the three figures or
/// why each is absent, the season's heading, the ratios with daylight
/// observations and last year's line. Pure Dart: each line is built from
/// S07-3's figures as they are, never worked out again. The year's report
/// prints the same words (S07-13).
library;

import '../formatting.dart' show formatDate;
import '../map/placement.dart' show readWorkDate;
import 'census_records.dart' show CensusClassKeys;
import 'count_texts.dart' show CountTexts, routeChoiceText;
import 'herd_figures.dart';
import 'route_rules.dart';
import 'census_season.dart';
import 'species.dart';
import 'visible_acres.dart' show fromReadingsText;

abstract final class HerdTexts {
  /// The count's own figures' heading.
  static const heading = 'Herd figures';

  /// The figures' labels.
  static const acresPerDeer = 'Acres per deer';
  static const bucksToDoes = 'Bucks to does';
  static const fawnsPerDoe = 'Fawns per doe';

  /// Why a figure is absent (design 6.3).
  static const noDeerCounted = 'No deer counted';
  static const noVisibleAcres = 'No visible acres for this route';
  static const noRoute = 'No route';
  static const noDoesIdentified = 'No does identified';

  /// The line before the ratios with daylight observations.
  static const withDaylight = 'With daylight observations';

  /// The blocks when the season's records can't be read (analyst's pattern
  /// of "This entry couldn't be loaded.").
  static const loadFailed = "The herd figures couldn't be loaded.";
}

/// The count's route line (S07-12 AC1): "North Loop · 7.70 miles · 420.00
/// visible acres" (or "· No visible acres"); "No route" with none, and
/// with several, which give no single route (rule 1).
String herdRouteLine(SeasonRun run) => switch ((run.route, run.routeName)) {
  (OneRoute(), final name?) => routeChoiceText(name, run.acres),
  _ => HerdTexts.noRoute,
};

/// A measurement's date: "Sep 1, 2026"; a stored date that isn't a real
/// date as stored (D16).
String _dateText(String stored) => switch (readWorkDate(stored)) {
  final day? => formatDate(day),
  null => stored,
};

/// Where the count's visible acres come from (S07-12 AC1; design 6.7):
/// "From 78 visibility readings, measured Jul 20, 2026" (from the
/// beginning: "From 78 visibility readings, in effect from the
/// beginning"); "Entered, in effect from the beginning"; "Entered, in
/// effect from Sep 1, 2026". The readings are named only when the acres
/// were worked out from them (rule 5: they need miles). Null with no
/// visible acres.
String? acresSourceLine(RunAcres acres) {
  final measurement = acres.measurement;
  if (measurement == null || acres.visibleAcres == null) return null;
  final from = measurement.effectiveFrom;
  final readings = measurement.readings;
  if (readings != null && acres.miles != null) {
    final read = fromReadingsText(readings.length);
    return from == null
        ? '$read, in effect from the beginning'
        : '$read, measured ${_dateText(from)}';
  }
  return 'Entered, in effect from '
      '${from == null ? 'the beginning' : _dateText(from)}';
}

/// [figures]' acres per deer as a value, as the report's tables print it
/// (S07-13): "15.00"; "14.00 (from 1 of 2 counts)" from only some of the
/// counts; absent, its reason: "No deer counted", "No visible acres for
/// this route", "No route".
String acresPerDeerValue(HerdFigures figures) {
  final acres = figures.acresPerDeer;
  final text = acres.text;
  return switch (acres.absence) {
    null when figures.acresFromSomeRuns =>
      '$text (from ${figures.runsWithAcres} of ${figures.runCount} counts)',
    null => text!,
    AcresPerDeerAbsence.noDeerCounted => HerdTexts.noDeerCounted,
    AcresPerDeerAbsence.noVisibleAcres => HerdTexts.noVisibleAcres,
    AcresPerDeerAbsence.noRoute => HerdTexts.noRoute,
  };
}

/// "Acres per deer: 15.00"; from only some of the counts, "Acres per deer:
/// 14.00 (from 1 of 2 counts)"; absent, with its reason: "Acres per deer:
/// No deer counted", "… No visible acres for this route", "… No route".
String acresPerDeerLine(HerdFigures figures) =>
    '${HerdTexts.acresPerDeer}: ${acresPerDeerValue(figures)}';

/// "14 bucks, 36 does" in [species]' words ("1 buck").
String _bucksAndDoes(HerdRatios ratios, SpeciesInfo species) =>
    '${species.classLabel(CensusClassKeys.adultMale).counted(ratios.bucks)}, '
    '${species.classLabel(CensusClassKeys.adultFemale).counted(ratios.does)}';

/// "Bucks to does: 1 : 2.57 (14 bucks, 36 does)"; absent, the two counts
/// alone: "Bucks to does: 3 bucks, 0 does" (design 6.3: the two counts
/// always show).
String bucksToDoesLine(HerdRatios ratios, SpeciesInfo species) {
  final counts = _bucksAndDoes(ratios, species);
  final ratio = ratios.bucksToDoesText;
  return '${HerdTexts.bucksToDoes}: '
      '${ratio == null ? counts : '$ratio ($counts)'}';
}

/// "Fawns per doe: 0.61"; with no does, "Fawns per doe: No does
/// identified".
String fawnsPerDoeLine(HerdRatios ratios) =>
    '${HerdTexts.fawnsPerDoe}: '
    '${ratios.fawnsPerDoe?.text ?? HerdTexts.noDoesIdentified}';

/// "3 counts" ("1 count").
String _countsText(int runs) => '$runs count${runs == 1 ? '' : 's'}';

/// The season's heading (S07-12 AC2): "2026 season · 3 counts · 23.10
/// miles"; the miles left out when no count has any.
String seasonHeading(CensusSeason season) => [
  '${season.year} season',
  _countsText(season.runs.length),
  if (season.miles case final miles?) '${twoDecimalsText(miles)} miles',
].join(' · ');

/// "With daylight observations: bucks to does 1 : 2.40; 0.58 fawns per
/// doe"; without a ratio of bucks to does, its two counts ("3 bucks, 0
/// does"); without does, fawns per doe left out with its "; ".
String daylightLine(HerdRatios ratios, SpeciesInfo species) {
  final ratio = ratios.bucksToDoesText;
  final parts = [
    ratio == null ? _bucksAndDoes(ratios, species) : 'bucks to does $ratio',
    if (ratios.fawnsPerDoe case final fawns?) '${fawns.text} fawns per doe',
  ];
  return '${HerdTexts.withDaylight}: ${parts.join('; ')}';
}

/// Last year's line (S07-12 AC2; the pattern of `censusSummary`): "2025
/// season · 2 counts: 15.10 acres per deer; bucks to does 1 : 2.80; 0.55
/// fawns per doe", an absent figure left out with its "; " (and the ": "
/// when all are).
String lastYearLine(int year, int runs, HerdFigures figures) {
  final parts = [
    if (figures.acresPerDeer.text case final acres?) '$acres acres per deer',
    if (figures.ratios.bucksToDoesText case final ratio?)
      'bucks to does $ratio',
    if (figures.ratios.fawnsPerDoe case final fawns?)
      '${fawns.text} fawns per doe',
  ];
  final head = '$year season · ${_countsText(runs)}';
  return parts.isEmpty ? head : '$head: ${parts.join('; ')}';
}

// ---------------------------------------------------------------------------
// S09-6 (ux-review.md E2): the herd figures as a small table on a count's
// Entry screen, the count beside its season. The labels are the rows; the
// cells hold the values alone.

/// The column of the season (S09-6): "2026 season".
String seasonColumnTitle(int year) => '$year season';

/// The column of the count itself (S09-6).
const thisCountColumnTitle = 'This count';

/// A cell with no figure (S09-6).
const noFigureCell = '—';

/// [figures]' acres per deer in a table cell (S09-6): [acresPerDeerValue],
/// but a dash for no visible acres, which the Entry screen says once at
/// the top with "Add visible acres".
String acresPerDeerCell(HerdFigures figures) =>
    figures.acresPerDeer.absence == AcresPerDeerAbsence.noVisibleAcres
    ? noFigureCell
    : acresPerDeerValue(figures);

/// Bucks to does in a cell (S09-6; QA round 1, observation 3): the ratio
/// alone, "1 : 2.40"; without a ratio, the two counts, "3 bucks, 0 does".
String bucksToDoesCell(HerdRatios ratios, SpeciesInfo species) =>
    ratios.bucksToDoesText ?? _bucksAndDoes(ratios, species);

/// The smaller line under a ratio (S09-6): "5 bucks, 12 does"; null when
/// there is no ratio, since the cell already reads the counts.
String? bucksAndDoesLine(HerdRatios ratios, SpeciesInfo species) =>
    ratios.bucksToDoesText == null ? null : _bucksAndDoes(ratios, species);

/// The season block's heading under the herd table (S09-6, QA round 1):
/// the table already names the season, so the block holds its notes.
const seasonNotesHeading = 'Season notes';

/// Fawns per doe in a cell (S09-6): "0.67", or "No does identified".
String fawnsPerDoeCell(HerdRatios ratios) =>
    ratios.fawnsPerDoe?.text ?? HerdTexts.noDoesIdentified;

/// The count's route line on its Entry screen (S09-6): [herdRouteLine],
/// without "· No visible acres", which the screen says once at the top.
String herdRouteLineOnEntry(SeasonRun run) {
  final line = herdRouteLine(run);
  const suffix = ' · ${CountTexts.noVisibleAcres}';
  return line.endsWith(suffix)
      ? line.substring(0, line.length - suffix.length)
      : line;
}
