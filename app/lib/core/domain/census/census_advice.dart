/// The census advice of design 6.6 (NFR-15): each a pure function that
/// returns an [Advice] with its source, or a Recommendation with its
/// reason, and never stops a save (D64). Each story writes the functions
/// it shows here (the backlog's "Gaps and readings", 2); S07-6 first.
library;

import '../advice.dart';
import '../formatting.dart' show formatDate, formatMonthDay;
import '../map/geometry.dart' show metersPerMile;
import '../map/placements.dart';
import 'census_kinds.dart' show runLengthMinutes;
import 'census_records.dart' show HarvestMeasureKeys, HarvestSexes;
import 'count_runs.dart' show RunOnRoute;
import 'count_texts.dart' show durationText;
import 'herd_figures.dart' show hundredthsHalfUp, hundredthsText;
import 'route_rules.dart';
import 'species.dart' show SpeciesGroup, SpeciesInfo;

// ---------------------------------------------------------------------------
// S07-6 AC6: a route's measurement against its map line

/// How far, in hundredths of a mile, the measurement's miles and the map's
/// line may differ before the screen says so: a tenth of a mile (design
/// 6.5).
const routeMilesToleranceHundredths = 10;

/// "The map's line is 7.42 miles; this measurement says 8.40."
/// (Recommendation, O18; S07-6 AC6) when the measurement's [measuredMiles]
/// and the map's line of [mappedMeters] differ by more than 0.10 mile;
/// else null, and null with no miles recorded.
///
/// Both are compared as shown, to hundredths rounded half up, so the
/// advice never contradicts the two numbers it names: 7.30 and 7.40 are
/// 0.10 apart and say nothing; 7.30 and 7.41 advise.
Advice? routeMilesAdvice({
  required double mappedMeters,
  required double? measuredMiles,
}) {
  if (measuredMiles == null ||
      !measuredMiles.isFinite ||
      measuredMiles < 0 ||
      !mappedMeters.isFinite ||
      mappedMeters < 0) {
    return null;
  }
  final mapped = hundredthsHalfUp(mappedMeters / metersPerMile);
  final measured = hundredthsHalfUp(measuredMiles);
  if ((mapped - measured).abs() <= routeMilesToleranceHundredths) return null;
  return Advice.recommendation(
    "The map's line is ${hundredthsText(mapped)} miles; "
    'this measurement says ${hundredthsText(measured)}.',
  );
}

// ---------------------------------------------------------------------------
// S07-6 AC6: the route changed after its visible acres were measured

/// The first day of the route's latest change of shape in [history]: the
/// last place with a shape whose shape differs from the place with a shape
/// before it ("It changed", D40, or put back somewhere else after "not
/// there"). Null when the shape never changed: a route put in on a date
/// ("On the property since") or put back as it was ("It's back") hasn't
/// changed, and a place from the beginning has no date.
DateTime? routeShapeChangedOn(PlaceHistory history) {
  DateTime? changedOn;
  Place? before;
  for (final place in history.places) {
    if (place.isNotThere || place.holdsNoDay) continue;
    if (before != null && !_sameShape(before, place)) {
      changedOn = place.firstDay ?? changedOn;
    }
    before = place;
  }
  return changedOn;
}

/// Whether [a] and [b] hold the same shape: equal shapes when both can be
/// read, else the same stored text.
bool _sameShape(Place a, Place b) {
  final aShape = a.shape;
  final bShape = b.shape;
  if (aShape != null && bShape != null) return aShape == bShape;
  return a.placement.shapeText == b.placement.shapeText;
}

/// The route's latest measurement: of the live [measurements] that say
/// something, the last in D35's order (`compareMeasurements`); null with
/// none. It is the one in effect today, since no date is in the future.
VisibilityMeasurement? latestMeasurement(
  Iterable<VisibilityMeasurement> measurements,
) {
  final live = [
    for (final row in measurements)
      if (!row.deleted && !row.saysNothing) row,
  ]..sort(compareMeasurements);
  return live.isEmpty ? null : live.last;
}

/// "The route changed on Jun 1, 2027, after its visible acres were
/// measured. Measure again." (Recommendation, based on Appendix L; S07-6
/// AC6) when the route's shape changed on [shapeChangedOn]
/// ([routeShapeChangedOn]) after its latest measurement's date: a
/// measurement from the beginning is before every date, and one dated the
/// same day as the change is not before it. Null with no change or no
/// measurement.
Advice? routeChangedAdvice({
  required DateTime? shapeChangedOn,
  required Iterable<VisibilityMeasurement> measurements,
}) {
  if (shapeChangedOn == null) return null;
  final latest = latestMeasurement(measurements);
  if (latest == null) return null;
  final measuredFrom = latest.effectiveFrom;
  if (measuredFrom != null &&
      workDateText(shapeChangedOn).compareTo(measuredFrom) <= 0) {
    return null;
  }
  return Advice.recommendation(
    'The route changed on ${formatDate(shapeChangedOn)}, after its visible '
    'acres were measured. Measure again.',
    referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixL,
  );
}

// ---------------------------------------------------------------------------
// S07-8 AC2: TPWD's two counting rules, above the counts

/// TPWD's two counting rules (Appendix L), shown on the count's form above
/// the counts as sourced advice (S07-8 AC2; design 6.1).
const countingRulesAdvice = [
  Advice.sourced(
    'TPWD: count a group as Unidentified unless every deer in it can be '
    'identified.',
    referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixL,
  ),
  Advice.sourced(
    "TPWD: don't count deer more than 250 yards from the vehicle.",
    referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixL,
  ),
];

// ---------------------------------------------------------------------------
// S07-8 AC6: a count's advice (design 6.6)

/// "Acres per deer needs the route's visible acres." (sourced, Appendix L;
/// S07-8 AC6) for a count with no route ([NoRoute]), or with one route
/// ([OneRoute]) and no [visibleAcres] on its date (no measurement in
/// effect, or one that gives no acres). Null with acres, and with several
/// routes, which have their own advice ([severalRoutesAdvice]). The form
/// offers "Add visible acres" beside it when the count has one route.
Advice? countAcresAdvice(RunRoute route, {required double? visibleAcres}) {
  final needs = switch (route) {
    NoRoute() => true,
    OneRoute() => visibleAcres == null,
    SeveralRoutes() => false,
  };
  if (!needs) return null;
  return const Advice.sourced(
    "Acres per deer needs the route's visible acres.",
    referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixL,
  );
}

/// Whether "Add visible acres" goes beside [countAcresAdvice] (S07-24 AC3;
/// S07-8 AC6): only for a count with one route ([OneRoute]) that is live
/// ([routeDeleted] false) and has no [acres] on its date. A deleted route
/// can't be measured (its measurements went with it, D38), so it gets
/// none, as several routes and no route get none. [acres] is null while the
/// route's measurements load: no button yet.
bool offersAddVisibleAcres(
  RunRoute route, {
  required bool routeDeleted,
  required RunAcres? acres,
}) =>
    route is OneRoute &&
    !routeDeleted &&
    acres != null &&
    acres.visibleAcres == null;

/// "This count names two routes. Remove one." (Recommendation; S07-8 AC6;
/// O18) for a count whose entry names several lines (rule 1); with three
/// or more, "This count names 3 routes. Remove all but one.". Null with
/// one route or none.
Advice? severalRoutesAdvice(RunRoute route) => switch (route) {
  SeveralRoutes(:final featureIds) when featureIds.length == 2 =>
    const Advice.recommendation('This count names two routes. Remove one.'),
  SeveralRoutes(:final featureIds) => Advice.recommendation(
    'This count names ${featureIds.length} routes. Remove all but one.',
  ),
  _ => null,
};

/// Whether [a] and [b] are the same calendar day.
bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Two counts of North Loop on Aug 12. If they are one count, delete one:
/// each adds its acres." (Recommendation; S07-8 AC6; design 6.6) when the
/// count of entry [entryId] (null: not saved yet) on route [routeId],
/// named [routeName], on [date] has another live count of [others] on the
/// same one route on the same date. With three or more, "3 counts of …".
/// A count with several routes has no route of its own (rule 1), so it
/// matches none. Null otherwise.
Advice? sameRouteSameDateAdvice({
  required String? entryId,
  required String routeId,
  required String routeName,
  required DateTime date,
  required Iterable<RunOnRoute> others,
}) {
  var counts = 1;
  for (final other in others) {
    if (other.entryId == entryId) continue;
    if (other.route != OneRoute(routeId)) continue;
    if (!_sameDay(other.date, date)) continue;
    counts++;
  }
  if (counts < 2) return null;
  final many = counts == 2 ? 'Two' : '$counts';
  return Advice.recommendation(
    '$many counts of $routeName on ${formatMonthDay(date)}. If they are one '
    'count, delete one: each adds its acres.',
  );
}

/// "The route changed on Jun 1, 2027, after its visible acres were
/// measured. Measure again." on a count (S07-8 AC6; design 6.5): the
/// route's advice ([routeChangedAdvice]) on a count dated on or after the
/// change, [runDate]. A count before the change read the shape it had and
/// the measurement made for it, so it says nothing.
Advice? countRouteChangedAdvice({
  required DateTime? shapeChangedOn,
  required Iterable<VisibilityMeasurement> measurements,
  required DateTime runDate,
}) {
  if (shapeChangedOn == null) return null;
  if (workDateText(runDate).compareTo(workDateText(shapeChangedOn)) < 0) {
    return null;
  }
  return routeChangedAdvice(
    shapeChangedOn: shapeChangedOn,
    measurements: measurements,
  );
}

/// The wind above which TPWD's counting conditions advise (mph).
const countWindLimitMph = 20;

/// The cloud cover above which TPWD's counting conditions advise (%).
const countCloudLimitPct = 50;

/// "Wind 25 mph. TPWD: winds under 20 mph." (sourced, "Deer Census
/// Techniques"; S07-8 AC6) for a count's wind over 20 mph; null at 20 or
/// under, and with none recorded.
Advice? countWindAdvice(int? windMph) =>
    windMph == null || windMph <= countWindLimitMph
    ? null
    : Advice.sourced(
        'Wind $windMph mph. TPWD: winds under $countWindLimitMph mph.',
        level: AdviceLevel.caution,
        referenceId: ReferenceIds.tpwdDeerCensusTechniques,
      );

/// "Cloud cover 80%. TPWD: under 50%." (sourced, "Deer Census
/// Techniques"; S07-8 AC6) for a count's cloud cover over 50%; null at 50
/// or under, and with none recorded.
Advice? countCloudAdvice(int? cloudCoverPct) =>
    cloudCoverPct == null || cloudCoverPct <= countCloudLimitPct
    ? null
    : Advice.sourced(
        'Cloud cover $cloudCoverPct%. TPWD: under $countCloudLimitPct%.',
        level: AdviceLevel.caution,
        referenceId: ReferenceIds.tpwdDeerCensusTechniques,
      );

/// The length above which a count's times are questioned: 6 hours (O78).
const countLengthLimitMinutes = 6 * 60;

/// "This count ran 9 h 40 min. Check the times." (Recommendation; S07-8
/// AC6; O78) for a count longer than 6 hours from [startMinute] to
/// [endMinute], an end earlier than the start being the next morning
/// (`runLengthMinutes`). Null at 6 hours or less, and without both times.
Advice? countLengthAdvice(int? startMinute, int? endMinute) {
  final length = runLengthMinutes(startMinute, endMinute);
  if (length == null || length <= countLengthLimitMinutes) return null;
  return Advice.recommendation(
    'This count ran ${durationText(length)}. Check the times.',
  );
}

// ---------------------------------------------------------------------------
// S07-11 AC9: the data TPWD asks of each deer harvested

/// "TPWD asks for the age, weight and antler data of every deer
/// harvested." (sourced, Appendix A, "Harvest Data Collection"; S07-11
/// AC9; design 6.6) for a harvest record of a deer (a species whose group
/// has herd figures, the species file's `herdFigures`) without its age in
/// years ([ageYears]), its weight ([weightLb]), or, for a male of a group
/// with antler measures, any of its antler measures ([measures], by key).
/// Null for a record that has them, and for a species of another group or
/// none known. It never stops a save (D64).
Advice? harvestDataAdvice({
  required SpeciesGroup? group,
  required String? sex,
  required double? ageYears,
  required double? weightLb,
  required Map<String, num> measures,
}) {
  if (group == null || !group.herdFigures) return null;
  final antlersMissing =
      sex == HarvestSexes.male &&
      group.antlers &&
      !HarvestMeasureKeys.all.any(measures.containsKey);
  if (ageYears != null && weightLb != null && !antlersMissing) return null;
  return harvestDataAdviceText;
}

/// The advice [harvestDataAdvice] gives.
const harvestDataAdviceText = Advice.sourced(
  'TPWD asks for the age, weight and antler data of every deer harvested.',
  referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
);

// ---------------------------------------------------------------------------
// S07-12 AC2: the season's advice (design 6.6)

/// The counts a season needs: three (Appendix A, "Spotlight Counts").
const seasonCountsMinimum = 3;

/// Or the surveyed miles, in hundredths: 15.00 miles.
const seasonMilesMinimumHundredths = 1500;

/// "1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed miles,
/// each year." (sourced, Appendix A, "Spotlight Counts"; S07-12 AC2;
/// design 6.6) for a season of [runs] spotlight counts, at least one and
/// fewer than 3, whose [miles] (`seasonMiles`; null when no run has
/// miles) are under 15.00. The miles are compared as shown, in hundredths
/// rounded half up, so 14.995 miles reads "15.00" and says nothing. Null
/// with no run (the backlog's gap 16: Home's practice row says "0 of 3"),
/// with 3 or more, and from 15.00 miles.
Advice? seasonCountsAdvice({required int runs, required double? miles}) {
  if (runs < 1 || runs >= seasonCountsMinimum) return null;
  if (miles != null &&
      miles.isFinite &&
      miles >= 0 &&
      hundredthsHalfUp(miles) >= seasonMilesMinimumHundredths) {
    return null;
  }
  return Advice.sourced(
    '$runs of $seasonCountsMinimum counts. TPWD: a minimum of three counts, '
    'or 15 surveyed miles, each year.',
    referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
  );
}

/// The deer a season's ratios need identified: 100 (Appendix M).
const identifiedDeerMinimum = 100;

/// "72 white-tailed deer identified. TPWD recommends at least 100 for the
/// ratios." (sourced, Appendix M; S07-12 AC2; design 6.6; Q252: one for
/// each deer species, in its own word, "1 white-tailed deer" for one) when
/// [identified] (bucks, does and fawns) is under 100; null from 100.
Advice? identifiedDeerAdvice(SpeciesInfo species, int identified) {
  if (identified >= identifiedDeerMinimum) return null;
  return Advice.sourced(
    '${species.counted(identified)} identified. TPWD recommends at least '
    '$identifiedDeerMinimum for the ratios.',
    referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixM,
  );
}

/// "For deer, TPWD asks for spotlight counts, daylight or incidental
/// observations, and harvest data together." (sourced, Appendix A's note;
/// S07-12 AC2; design 6.6) when the year has deer census work of one or two
/// of the three methods: [spotlight] counts, [observations] and [harvest]
/// data. Null with none of them, and with all three.
Advice? deerMethodsAdvice({
  required bool spotlight,
  required bool observations,
  required bool harvest,
}) {
  final methods = [spotlight, observations, harvest].where((m) => m).length;
  if (methods == 0 || methods == 3) return null;
  return deerMethodsAdviceText;
}

/// The advice [deerMethodsAdvice] gives.
const deerMethodsAdviceText = Advice.sourced(
  'For deer, TPWD asks for spotlight counts, daylight or incidental '
  'observations, and harvest data together.',
  referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
);

/// A season's advice on two or more counts of one route on one date, with
/// the counts it names.
typedef SameRouteAdvice = ({Advice advice, Set<String> entryIds});

/// The season's "Two counts of North Loop on Aug 12. If they are one
/// count, delete one: each adds its acres." (Recommendation; S07-12 AC2;
/// design 6.6), one for each route and date that two or more of [runs]
/// share ("3 counts of …" for three), with [sameRouteSameDateAdvice]'s
/// words. [routeNames] names each route by id; a route it doesn't name is
/// named by its id. A count with several routes, or none, matches none
/// (rule 1). By date, then route name, then route id.
List<SameRouteAdvice> seasonSameRouteAdvice(
  Iterable<RunOnRoute> runs, {
  Map<String, String> routeNames = const {},
}) {
  final groups = <(String, String), List<RunOnRoute>>{};
  for (final run in runs) {
    if (run.route case OneRoute(:final featureId)) {
      groups
          .putIfAbsent((featureId, workDateText(run.date)), () => [])
          .add(run);
    }
  }
  final shared = [
    for (final MapEntry(:key, :value) in groups.entries)
      if (value.length > 1) (routeId: key.$1, day: key.$2, runs: value),
  ];
  String nameOf(String routeId) => routeNames[routeId] ?? routeId;
  shared.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) return byDay;
    final byName = nameOf(a.routeId).compareTo(nameOf(b.routeId));
    return byName != 0 ? byName : a.routeId.compareTo(b.routeId);
  });
  return [
    for (final group in shared)
      if (sameRouteSameDateAdvice(
            entryId: group.runs.first.entryId,
            routeId: group.routeId,
            routeName: nameOf(group.routeId),
            date: group.runs.first.date,
            others: group.runs,
          )
          case final advice?)
        (advice: advice, entryIds: {for (final run in group.runs) run.entryId}),
  ];
}

/// TPWD's note beside every acres per deer figure (sourced, the
/// guidelines' "Census"; S07-12 AC1, AC2; design 6.6): shown with the
/// figure, not in the advice list.
const smallAcreagesNote = Advice.sourced(
  "TPWD: spotlight counts aren't a reliable way to estimate deer density "
  'on small acreages.',
  referenceId: ReferenceIds.tpwdGuidelinesEpxtCensus,
);

// ---------------------------------------------------------------------------
// S07-13 AC9: the report counts the deer harvested without their data

/// The report's count of [harvestDataAdvice] (S07-13 AC9; sourced,
/// Appendix A, "Harvest Data Collection"; design 6.6): "3 deer harvested
/// without age, weight or antler data." for [deer] deer (the records'
/// numbers harvested added up), "1 deer harvested …" for one. Null for
/// none.
Advice? harvestDataCountAdvice(int deer) => deer <= 0
    ? null
    : Advice.sourced(
        '$deer deer harvested without age, weight or antler data.',
        referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixACensus,
      );
