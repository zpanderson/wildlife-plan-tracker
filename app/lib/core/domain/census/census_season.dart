/// A spotlight count's season (S07-12; CEN-4, D60, D61, O77; design 6.1,
/// "The herd figures", 6.3 and 6.6): the year's counts read with their
/// routes and visible acres, each deer species' pooled figures, last
/// year's beside them, and the season's advice. Every number comes from
/// S07-3's rules (`route_rules.dart`, `herd_figures.dart`); nothing here
/// rounds, averages or counts again. Pure: no clock, nothing stored.
library;

import '../advice.dart';
import '../map/feature_details.dart' show NamedFeature, featureNameWithState;
import '../map/geometry.dart' show GeometryKind;
import '../map/map_views.dart' show featureHistory;
import 'census_advice.dart';
import 'count_lines.dart';
import 'count_runs.dart';
import 'herd_figures.dart';
import 'route_rules.dart';
import 'species.dart';
import 'species_list.dart';

// ---------------------------------------------------------------------------
// A count, read

/// A spotlight count as the herd figures read it: its entry, its route
/// (rule 1), its miles and visible acres with the measurement in effect on
/// its date (rules 2 to 5), and the run the figures take.
final class SeasonRun {
  const SeasonRun({
    required this.entryId,
    required this.route,
    required this.acres,
    required this.run,
    this.routeName,
  });

  /// The count's entry.
  final String entryId;

  /// Its route (rule 1).
  final RunRoute route;

  /// Its one route's name as an entry names it ("North Loop", "North Loop
  /// (deleted)"); null without one route.
  final String? routeName;

  /// Its miles, visible acres and the measurement they come from.
  final RunAcres acres;

  /// What the figures take of it.
  final SpotlightRun run;

  /// The night it started (O78).
  DateTime get date => run.date;

  /// Its route, for the advice on two counts of one route on one date.
  RunOnRoute get onRoute => (entryId: entryId, date: date, route: route);

  @override
  String toString() => 'SeasonRun($entryId, $date, $route)';
}

/// The lines [runs] dated in [fromYear] to [toYear] name, by the kinds of
/// [features] (the property's, deleted ones included): the routes whose
/// measurements the season reads.
Set<String> seasonLineIds(
  Iterable<LoggedRun> runs,
  Map<String, NamedFeature> features, {
  required int fromYear,
  required int toYear,
}) => {
  for (final run in runs)
    if (censusYearOf(run.date) >= fromYear && censusYearOf(run.date) <= toYear)
      for (final id in run.featureIds)
        if (features[id]?.info.kind == GeometryKind.line) id,
};

/// Count [logged] as the herd figures read it (S07-3 rules 1 to 5): its
/// route from its linked features, read with [features] (the property's,
/// deleted ones included); the route's shape and mapped length on the
/// count's date; the measurement in effect then, of the route's live
/// [measurements] (by route id); and its survey's [totals].
SeasonRun seasonRunOf(
  LoggedRun logged, {
  required SurveyTotals totals,
  required Map<String, NamedFeature> features,
  required Map<String, List<VisibilityMeasurement>> measurements,
}) {
  final date = logged.date;
  final route = runRouteOf(
    linkedShapes(logged.featureIds, {
      for (final id in logged.featureIds)
        if (features[id] case final feature?) id: feature.info.kind,
    }),
  );
  var acres = const RunAcres();
  String? routeName;
  if (route case OneRoute(:final featureId)) {
    final feature = features[featureId]!;
    routeName = featureNameWithState(
      feature.info.name,
      deleted: feature.deleted,
    );
    acres = runAcres(
      measurementInEffect(measurements[featureId] ?? const [], date),
      mappedLengthMeters: mappedLengthMetersOn(
        featureHistory(feature.info),
        date,
      ),
    );
  }
  return SeasonRun(
    entryId: logged.entryId,
    route: route,
    routeName: routeName,
    acres: acres,
    run: SpotlightRun(
      date: date,
      hasRoute: route is OneRoute,
      totals: totals,
      visibleAcres: acres.visibleAcres,
      miles: acres.miles,
    ),
  );
}

// ---------------------------------------------------------------------------
// The season

/// A harvest record as the season's advice reads it: its entry's date and
/// its species.
typedef SeasonHarvest = ({DateTime date, String speciesKey});

/// One species' figures over a set of runs: a count's own (S07-12 AC1).
typedef SpeciesHerd = ({SpeciesInfo species, HerdFigures figures});

/// One deer species' season (S07-12 AC2): the pooled figures over the
/// year's counts, the ratios with daylight observations, and last year's.
final class SeasonSpecies {
  const SeasonSpecies({
    required this.species,
    required this.figures,
    this.lastYear,
  });

  final SpeciesInfo species;

  /// Over the year's spotlight counts, and with its observations (D60).
  final SeasonFigures figures;

  /// Over last year's spotlight counts; null when it had none.
  final HerdFigures? lastYear;

  /// The deer identified for the ratios (Appendix M): over the counts and
  /// the year's observations together when it has any, else the counts'.
  int get identified =>
      (figures.withDaylight ?? figures.spotlight.ratios).identified;
}

/// A property's census season (O77: a calendar year), as a count's Entry
/// screen shows it (S07-12) from [censusSeason].
final class CensusSeason {
  CensusSeason._({
    required this.year,
    required this.runs,
    required this.miles,
    required this.species,
    required this.lastYearRuns,
    required this.advice,
    required this._sameRoute,
    required this._speciesList,
  });

  final int year;

  /// The year's spotlight counts, by date, then entry id.
  final List<SeasonRun> runs;

  /// Their miles added up (`seasonMiles`); null when none has miles.
  final double? miles;

  /// Each deer species counted in the year, most counted first, or the
  /// main species when none was; none without a count.
  final List<SeasonSpecies> species;

  /// Last year's spotlight counts: 0 shows no line.
  final int lastYearRuns;

  /// The season's advice (design 6.6), in order: the counts' minimum, the
  /// deer identified for each species, the methods for deer, then two
  /// counts of one route on one date.
  final List<Advice> advice;

  final List<SameRouteAdvice> _sameRoute;
  final PropertySpeciesList _speciesList;

  /// Count [entryId] of this season, or null when it isn't one.
  SeasonRun? run(String entryId) {
    for (final run in runs) {
      if (run.entryId == entryId) return run;
    }
    return null;
  }

  /// Count [entryId]'s own figures (S07-12 AC1): for each deer species it
  /// counted, most first, or the main species when it counted none. Empty
  /// when it isn't a count of this season.
  List<SpeciesHerd> runFigures(String entryId) {
    final shown = run(entryId);
    if (shown == null) return const [];
    return [
      for (final key in _deerShown([shown.run.totals], _speciesList))
        (
          species: _speciesList.info(key),
          figures: herdFigures([shown.run], key),
        ),
    ];
  }

  /// [advice] as the Entry screen of count [entryId] shows it: without the
  /// advice on two counts of one route on one date that names that count,
  /// which its own part already shows (S07-8 AC6).
  List<Advice> adviceBeside(String entryId) {
    final own = {
      for (final shared in _sameRoute)
        if (shared.entryIds.contains(entryId)) shared.advice,
    };
    return [
      for (final a in advice)
        if (!own.contains(a)) a,
    ];
  }
}

/// Whether [key] is a deer species: its group has herd figures (the
/// species file's `herdFigures`; S07-3 AC19).
bool _isDeer(PropertySpeciesList list, String key) =>
    list.info(key).group?.herdFigures ?? false;

/// The deer species [totals] counted (above 0), most counted first, then
/// by name, then key; the main species when none was.
List<String> _deerShown(
  Iterable<SurveyTotals> totals,
  PropertySpeciesList list,
) {
  final counted = <String, int>{};
  for (final survey in totals) {
    for (final key in survey.speciesKeys) {
      final total = survey.speciesTotal(key);
      if (total > 0 && _isDeer(list, key)) {
        counted[key] = (counted[key] ?? 0) + total;
      }
    }
  }
  if (counted.isEmpty) {
    final main = mainSpeciesKey(list.catalog, list.rows.values);
    return main == null ? const [] : [main];
  }
  return counted.keys.toList()..sort((a, b) {
    final byTotal = counted[b]!.compareTo(counted[a]!);
    if (byTotal != 0) return byTotal;
    final byName = list
        .info(a)
        .name
        .toLowerCase()
        .compareTo(list.info(b).name.toLowerCase());
    return byName != 0 ? byName : a.compareTo(b);
  });
}

/// Census year [year]'s season (S07-12; O77) from a property's spotlight
/// [runs], incidental [observations] and [harvests] of any years: the
/// year's counts and their miles; for each deer species counted (or the
/// main species), `seasonFigures` over the year and `herdFigures` over last
/// year's counts; and the season's advice. [species] names the species
/// and says which are deer.
CensusSeason censusSeason({
  required int year,
  required Iterable<SeasonRun> runs,
  Iterable<IncidentalObservation> observations = const [],
  Iterable<SeasonHarvest> harvests = const [],
  required PropertySpeciesList species,
}) {
  int byDate(SeasonRun a, SeasonRun b) {
    final byDay = a.date.compareTo(b.date);
    return byDay != 0 ? byDay : a.entryId.compareTo(b.entryId);
  }

  final all = runs.toList();
  final yearRuns = [
    for (final run in all)
      if (censusYearOf(run.date) == year) run,
  ]..sort(byDate);
  final lastRuns = [
    for (final run in all)
      if (censusYearOf(run.date) == year - 1) run,
  ];
  final yearObservations = seasonObservations(observations, year);
  final shown = yearRuns.isEmpty
      ? const <String>[]
      : _deerShown([for (final run in yearRuns) run.run.totals], species);
  final seasonSpecies = [
    for (final key in shown)
      SeasonSpecies(
        species: species.info(key),
        figures: seasonFigures(
          runs: [for (final run in yearRuns) run.run],
          observations: yearObservations,
          speciesKey: key,
          year: year,
        ),
        lastYear: lastRuns.isEmpty
            ? null
            : herdFigures([for (final run in lastRuns) run.run], key),
      ),
  ];
  final miles = seasonMiles([for (final run in yearRuns) run.run]);
  final sameRoute = seasonSameRouteAdvice(
    [for (final run in yearRuns) run.onRoute],
    routeNames: {
      for (final run in yearRuns)
        if ((run.route, run.routeName) case (
          OneRoute(:final featureId),
          final name?,
        ))
          featureId: name,
    },
  );
  bool countsDeer(SurveyTotals totals) => totals.speciesKeys.any(
    (key) => totals.speciesTotal(key) > 0 && _isDeer(species, key),
  );
  return CensusSeason._(
    year: year,
    runs: List.unmodifiable(yearRuns),
    miles: miles,
    species: List.unmodifiable(seasonSpecies),
    lastYearRuns: lastRuns.length,
    advice: List.unmodifiable([
      ?seasonCountsAdvice(runs: yearRuns.length, miles: miles),
      for (final season in seasonSpecies)
        ?identifiedDeerAdvice(season.species, season.identified),
      ?deerMethodsAdvice(
        spotlight: yearRuns.isNotEmpty,
        observations: yearObservations.any((o) => countsDeer(o.totals)),
        harvest: harvests.any(
          (h) => censusYearOf(h.date) == year && _isDeer(species, h.speciesKey),
        ),
      ),
      for (final shared in sameRoute) shared.advice,
    ]),
    sameRoute: sameRoute,
    speciesList: species,
  );
}
