/// CEN-4's herd figures by TPWD's pooled method (S07-3 AC5 to AC8; D60;
/// design 6.3, "The figures"): acres per deer, bucks to does and fawns per
/// doe, for one run or for a season of runs. Worked out, never stored.
///
/// Every function takes plain values: a run's date, whether it has a
/// route, its visible acres and miles (from `route_rules.dart`) and its
/// survey's totals (from `count_lines.dart`). Nothing here reads a clock.
library;

import 'package:intl/intl.dart';

import 'census_records.dart' show CensusClassKeys;
import 'count_lines.dart';

// ---------------------------------------------------------------------------
// Rounding (AC6): once, when shown, to two decimals, half up.

/// [value] in hundredths, rounded half up as the number reads in decimal:
/// 2.675 gives 268 although its binary form sits just under a half, and
/// 170.2974... gives 17030. Rounding the shortest decimal text that reads
/// back as [value] (`toString`) keeps a value typed or worked out to a half
/// from falling below it, which `(value * 100).round()` would (267.4999...
/// for 2.675). [value] is at least 0 and finite.
int hundredthsHalfUp(double value) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError.value(value, 'value', 'must be finite and at least 0');
  }
  final text = value.toString();
  // Exponent form: under 0.000001 (0 hundredths) or 1e21 and over.
  if (text.contains('e') || value >= 1e15) return (value * 100).round();
  final point = text.indexOf('.');
  final whole = int.parse(point < 0 ? text : text.substring(0, point));
  final fraction = (point < 0 ? '' : text.substring(point + 1)).padRight(
    3,
    '0',
  );
  final hundredths = whole * 100 + int.parse(fraction.substring(0, 2));
  return fraction.codeUnitAt(2) >= 0x35 ? hundredths + 1 : hundredths;
}

/// [numerator] / [denominator] in hundredths, rounded half up in
/// whole-number arithmetic: 1 / 8 gives 13, 5 / 8 gives 63, 36 / 14 gives
/// 257. [denominator] is above 0 and [numerator] at least 0.
int ratioHundredths(int numerator, int denominator) {
  if (denominator <= 0 || numerator < 0) {
    throw ArgumentError('$numerator / $denominator');
  }
  return (200 * numerator + denominator) ~/ (2 * denominator);
}

final _wholeFormat = NumberFormat('#,##0', 'en_US');

/// [hundredths] shown with two decimals: 1403 gives "14.03", 126000 gives
/// "1,260.00". Built from the whole number, never from a double.
String hundredthsText(int hundredths) {
  final whole = hundredths ~/ 100;
  final cents = (hundredths % 100).toString().padLeft(2, '0');
  return '${_wholeFormat.format(whole)}.$cents';
}

/// [value] rounded half up to two decimals and shown: "170.30".
String twoDecimalsText(double value) => hundredthsText(hundredthsHalfUp(value));

// ---------------------------------------------------------------------------
// Inputs

/// A spotlight run, read: what the figures need (design 6.3).
final class SpotlightRun {
  const SpotlightRun({
    required this.date,
    required this.hasRoute,
    required this.totals,
    this.visibleAcres,
    this.miles,
  });

  /// The entry's start date, the date the run started (O78).
  final DateTime date;

  /// Whether the run has one route (rule 1).
  final bool hasRoute;

  /// The run's visible acres (rules 3 to 5), or null.
  final double? visibleAcres;

  /// The run's miles (rule 4), or null.
  final double? miles;

  /// The survey's totals.
  final SurveyTotals totals;
}

/// A daylight or incidental observation, read: its date and totals.
final class IncidentalObservation {
  const IncidentalObservation({required this.date, required this.totals});

  final DateTime date;
  final SurveyTotals totals;
}

// ---------------------------------------------------------------------------
// The season (O77): the calendar year of the entry's start date.

/// The census year of a record whose entry starts on [date]: its calendar
/// year (O77). A run on Dec 31 at 11:40 PM is that year's; a harvest on
/// Jan 3 is the next year's.
int censusYearOf(DateTime date) => date.year;

/// The runs of [runs] in census year [year], in the order given.
List<SpotlightRun> seasonRuns(Iterable<SpotlightRun> runs, int year) => [
  for (final run in runs)
    if (censusYearOf(run.date) == year) run,
];

/// The observations of [observations] in census year [year].
List<IncidentalObservation> seasonObservations(
  Iterable<IncidentalObservation> observations,
  int year,
) => [
  for (final observation in observations)
    if (censusYearOf(observation.date) == year) observation,
];

/// A season's miles (AC9): its runs' miles added up, runs without miles
/// adding nothing; null when no run has miles.
double? seasonMiles(Iterable<SpotlightRun> runs) {
  double? miles;
  for (final run in runs) {
    final runMiles = run.miles;
    if (runMiles != null) miles = (miles ?? 0) + runMiles;
  }
  return miles;
}

// ---------------------------------------------------------------------------
// The figures

/// Why acres per deer is absent (design 6.3, "An absent figure is absent").
enum AcresPerDeerAbsence {
  /// No run has a route: "No route".
  noRoute,

  /// No run with a route has visible acres: "No visible acres for this
  /// route".
  noVisibleAcres,

  /// The runs with acres counted no deer: "No deer counted".
  noDeerCounted,
}

/// Acres per deer: the visible acres of the runs that have them, added up,
/// over those runs' deer, added up (D60). Either a value or the reason
/// there is none.
final class AcresPerDeer {
  const AcresPerDeer._({
    required this.acres,
    required this.deer,
    required this.absence,
  });

  /// The acres of the runs with acres, added up.
  final double acres;

  /// The deer of those same runs, every class counted.
  final int deer;

  /// Why there is no figure, or null when there is one.
  final AcresPerDeerAbsence? absence;

  /// Whether there is a figure.
  bool get isPresent => absence == null;

  /// The unrounded figure, or null.
  double? get value => isPresent ? acres / deer : null;

  /// The figure in hundredths, rounded once, half up; or null.
  int? get hundredths {
    final figure = value;
    return figure == null ? null : hundredthsHalfUp(figure);
  }

  /// "14.00", or null.
  String? get text {
    final h = hundredths;
    return h == null ? null : hundredthsText(h);
  }
}

/// A ratio of two whole counts, rounded once in whole-number arithmetic.
final class CountRatio {
  const CountRatio(this.numerator, this.denominator)
    : assert(denominator > 0 && numerator >= 0);

  final int numerator;
  final int denominator;

  /// Rounded half up: 36 / 14 gives 257.
  int get hundredths => ratioHundredths(numerator, denominator);

  /// "2.57".
  String get text => hundredthsText(hundredths);
}

/// The ratios over a set of surveys, from identified deer only (D60).
final class HerdRatios {
  const HerdRatios({
    required this.bucks,
    required this.does,
    required this.fawns,
  });

  /// Over [totals], for [speciesKey].
  factory HerdRatios.of(Iterable<SurveyTotals> totals, String speciesKey) {
    var bucks = 0;
    var does = 0;
    var fawns = 0;
    for (final survey in totals) {
      bucks += survey.count(speciesKey, CensusClassKeys.adultMale);
      does += survey.count(speciesKey, CensusClassKeys.adultFemale);
      fawns += survey.count(speciesKey, CensusClassKeys.young);
    }
    return HerdRatios(bucks: bucks, does: does, fawns: fawns);
  }

  final int bucks;
  final int does;
  final int fawns;

  /// Bucks, does and fawns: the deer identified.
  int get identified => bucks + does + fawns;

  /// Does per buck, shown "1 : 2.57"; null unless both are above zero.
  CountRatio? get bucksToDoes =>
      bucks > 0 && does > 0 ? CountRatio(does, bucks) : null;

  /// "1 : 2.57", or null.
  String? get bucksToDoesText {
    final ratio = bucksToDoes;
    return ratio == null ? null : '1 : ${ratio.text}';
  }

  /// Fawns per doe; null with no does. Zero fawns gives 0.00.
  CountRatio? get fawnsPerDoe => does > 0 ? CountRatio(fawns, does) : null;
}

/// A species' herd figures over a set of runs: one run's, or a season's.
final class HerdFigures {
  const HerdFigures._({
    required this.speciesKey,
    required this.runCount,
    required this.runsWithAcres,
    required this.deer,
    required this.acresPerDeer,
    required this.ratios,
  });

  final String speciesKey;

  /// The runs the figures are over.
  final int runCount;

  /// Of those, the runs with visible acres ("from 1 of 2 counts").
  final int runsWithAcres;

  /// Every deer of the species counted in the runs, unidentified and any
  /// class this build doesn't know included.
  final int deer;

  final AcresPerDeer acresPerDeer;

  /// Bucks to does and fawns per doe, over all the runs.
  final HerdRatios ratios;

  /// Whether acres per deer comes from only some of the runs.
  bool get acresFromSomeRuns =>
      acresPerDeer.isPresent && runsWithAcres < runCount;
}

/// The herd figures of [speciesKey] over [runs] (D60): one run for the
/// run's own figures, the season's runs for the season's. A run with no
/// deer still counts its acres (Example D); a run without acres still
/// counts in the ratios (Example E). Per-run figures are never averaged.
HerdFigures herdFigures(Iterable<SpotlightRun> runs, String speciesKey) {
  final all = runs.toList();
  var acres = 0.0;
  var deerOnAcres = 0;
  var deer = 0;
  var runsWithAcres = 0;
  for (final run in all) {
    final runDeer = run.totals.speciesTotal(speciesKey);
    deer += runDeer;
    final runAcres = run.visibleAcres;
    if (runAcres != null) {
      runsWithAcres++;
      acres += runAcres;
      deerOnAcres += runDeer;
    }
  }
  final AcresPerDeerAbsence? absence;
  if (runsWithAcres == 0) {
    absence = all.any((run) => run.hasRoute)
        ? AcresPerDeerAbsence.noVisibleAcres
        : AcresPerDeerAbsence.noRoute;
  } else if (deerOnAcres == 0) {
    absence = AcresPerDeerAbsence.noDeerCounted;
  } else {
    absence = null;
  }
  return HerdFigures._(
    speciesKey: speciesKey,
    runCount: all.length,
    runsWithAcres: runsWithAcres,
    deer: deer,
    acresPerDeer: AcresPerDeer._(
      acres: acres,
      deer: deerOnAcres,
      absence: absence,
    ),
    ratios: HerdRatios.of([for (final run in all) run.totals], speciesKey),
  );
}

/// A season's figures for a species: the spotlight runs', and the ratios
/// with daylight observations (AC8).
final class SeasonFigures {
  const SeasonFigures({required this.spotlight, this.withDaylight});

  /// Over the year's spotlight runs.
  final HerdFigures spotlight;

  /// The ratios over the runs and the year's incidental observations
  /// together (Appendix M); null when the year has no observation.
  /// Density never uses them.
  final HerdRatios? withDaylight;
}

/// [speciesKey]'s figures for census year [year] (O77) from every run and
/// observation given: the runs and observations whose date is in [year].
SeasonFigures seasonFigures({
  required Iterable<SpotlightRun> runs,
  Iterable<IncidentalObservation> observations = const [],
  required String speciesKey,
  required int year,
}) {
  final yearRuns = seasonRuns(runs, year);
  final yearObservations = seasonObservations(observations, year);
  return SeasonFigures(
    spotlight: herdFigures(yearRuns, speciesKey),
    withDaylight: yearObservations.isEmpty
        ? null
        : HerdRatios.of([
            for (final run in yearRuns) run.totals,
            for (final observation in yearObservations) observation.totals,
          ], speciesKey),
  );
}
