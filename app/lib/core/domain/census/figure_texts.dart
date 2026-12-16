/// The herd figures' words (S07-12, S07-13; D60; design 6.3, 6.7; the
/// backlog's "Texts and labels", "The herd figures"): each figure with its
/// label or the reason it is absent, a season's heading, last year's line,
/// the ratios with daylight observations, and where a route's visible
/// acres come from. Pure Dart, so the count's Entry screen and the year's
/// report print the same words from the same figures.
library;

import '../formatting.dart' show formatDate;
import '../map/placement.dart' show readWorkDate;
import 'census_records.dart' show CensusClassKeys;
import 'herd_figures.dart';
import 'route_rules.dart';
import 'species.dart';

/// The figures' labels and the reasons a figure is absent.
abstract final class HerdFigureTexts {
  static const acresPerDeer = 'Acres per deer';
  static const bucksToDoes = 'Bucks to does';
  static const fawnsPerDoe = 'Fawns per doe';

  /// Why acres per deer is absent (design 6.3).
  static const noDeerCounted = 'No deer counted';
  static const noVisibleAcres = 'No visible acres for this route';
  static const noRoute = 'No route';

  /// Why fawns per doe is absent.
  static const noDoesIdentified = 'No does identified';

  /// The start of the ratios with daylight observations.
  static const withDaylight = 'With daylight observations';
}

/// The reason acres per deer is absent, as shown.
String acresAbsenceText(AcresPerDeerAbsence absence) => switch (absence) {
  AcresPerDeerAbsence.noDeerCounted => HerdFigureTexts.noDeerCounted,
  AcresPerDeerAbsence.noVisibleAcres => HerdFigureTexts.noVisibleAcres,
  AcresPerDeerAbsence.noRoute => HerdFigureTexts.noRoute,
};

/// [figures]' acres per deer as a value: "15.00"; "14.00 (from 1 of 2
/// counts)" when only some of the runs have visible acres; or the reason
/// it is absent ("No deer counted").
String acresPerDeerValue(HerdFigures figures) {
  final acres = figures.acresPerDeer;
  final text = acres.text;
  if (text == null) return acresAbsenceText(acres.absence!);
  if (!figures.acresFromSomeRuns) return text;
  return '$text (from ${figures.runsWithAcres} of ${figures.runCount} '
      'counts)';
}

/// "Acres per deer: 15.00", "Acres per deer: 14.00 (from 1 of 2 counts)",
/// "Acres per deer: No deer counted".
String acresPerDeerLine(HerdFigures figures) =>
    '${HerdFigureTexts.acresPerDeer}: ${acresPerDeerValue(figures)}';

/// "14 bucks", "1 doe": [count] of class [classKey] in [species]' words,
/// else "males" and "females".
String _classCounted(SpeciesInfo species, String classKey, int count) {
  final label = species.labels?.labelFor(classKey);
  if (label != null) return label.counted(count);
  final male = classKey == CensusClassKeys.adultMale;
  return '$count ${male ? 'male' : 'female'}${count == 1 ? '' : 's'}';
}

/// "14 bucks, 36 does": [ratios]' bucks and does in [species]' words.
String _bucksAndDoes(SpeciesInfo species, HerdRatios ratios) =>
    '${_classCounted(species, CensusClassKeys.adultMale, ratios.bucks)}, '
    '${_classCounted(species, CensusClassKeys.adultFemale, ratios.does)}';

/// "Bucks to does: 1 : 2.57 (14 bucks, 36 does)"; without both, "Bucks to
/// does: 3 bucks, 0 does" (design 6.3: the two counts always show).
String bucksToDoesLine(SpeciesInfo species, HerdRatios ratios) {
  final counts = _bucksAndDoes(species, ratios);
  return switch (ratios.bucksToDoesText) {
    final ratio? => '${HerdFigureTexts.bucksToDoes}: $ratio ($counts)',
    null => '${HerdFigureTexts.bucksToDoes}: $counts',
  };
}

/// "Fawns per doe: 0.61"; with no does, "Fawns per doe: No does
/// identified". Zero fawns gives 0.00.
String fawnsPerDoeLine(HerdRatios ratios) =>
    '${HerdFigureTexts.fawnsPerDoe}: '
    '${ratios.fawnsPerDoe?.text ?? HerdFigureTexts.noDoesIdentified}';

/// "3 counts", "1 count".
String countsText(int runs) => '$runs ${runs == 1 ? 'count' : 'counts'}';

/// A season's heading: "2026 season · 3 counts · 23.10 miles"; the miles
/// left out when no run has any.
String seasonHeading(int year, int runs, double? miles) => [
  '$year season',
  countsText(runs),
  if (miles != null && miles.isFinite && miles >= 0)
    '${twoDecimalsText(miles)} miles',
].join(' · ');

/// The figures' parts of a line, an absent figure left out: "15.10 acres
/// per deer", "bucks to does 1 : 2.80", "0.55 fawns per doe".
List<String> _figureParts(HerdRatios ratios, {AcresPerDeer? acres}) => [
  if (acres?.text case final text?) '$text acres per deer',
  if (ratios.bucksToDoesText case final ratio?) 'bucks to does $ratio',
  if (ratios.fawnsPerDoe case final ratio?) '${ratio.text} fawns per doe',
];

/// Last year's line (the pattern of `censusSummary`): "2025 season · 2
/// counts: 15.10 acres per deer; bucks to does 1 : 2.80; 0.55 fawns per
/// doe", an absent figure left out with its "; "; "2025 season · 2
/// counts" when every figure is absent.
String lastYearLine(int year, HerdFigures figures) {
  final head = '$year season · ${countsText(figures.runCount)}';
  final parts = _figureParts(figures.ratios, acres: figures.acresPerDeer);
  return parts.isEmpty ? head : '$head: ${parts.join('; ')}';
}

/// "With daylight observations: bucks to does 1 : 2.40; 0.58 fawns per
/// doe", an absent ratio left out with its "; "; with neither, the bucks
/// and does counted ("With daylight observations: 3 bucks, 0 does").
String withDaylightLine(SpeciesInfo species, HerdRatios ratios) {
  final parts = _figureParts(ratios);
  return '${HerdFigureTexts.withDaylight}: '
      '${parts.isEmpty ? _bucksAndDoes(species, ratios) : parts.join('; ')}';
}

/// A measurement's date as a phrase: "the beginning", "Sep 1, 2026", or a
/// stored date that isn't a real date as stored (D16).
String _fromText(VisibilityMeasurement measurement) {
  final stored = measurement.effectiveFrom;
  if (stored == null) return 'the beginning';
  final day = readWorkDate(stored);
  return day == null ? stored : formatDate(day);
}

/// Where a run's visible acres come from (design 6.7): "From 78
/// visibility readings, measured Jul 20, 2026" when [acres] were worked out
/// from readings (from the beginning: "From 78 visibility readings, in
/// effect from the beginning"); "Entered, in effect from the beginning" or
/// "Entered, in effect from Sep 1, 2026" when entered. Null with no
/// visible acres.
String? acresSourceLine(RunAcres acres) {
  final measurement = acres.measurement;
  if (measurement == null || acres.visibleAcres == null) return null;
  final readings = measurement.readings;
  if (readings != null && acres.miles != null) {
    final count = readings.length;
    final from = 'From $count visibility reading${count == 1 ? '' : 's'}';
    return measurement.effectiveFrom == null
        ? '$from, in effect from the beginning'
        : '$from, measured ${_fromText(measurement)}';
  }
  return 'Entered, in effect from ${_fromText(measurement)}';
}
