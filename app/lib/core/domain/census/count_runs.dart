/// A property's spotlight counts as the count's form reads them (S07-8;
/// design 6.1): the last count, whose route and observers a new count
/// proposes, and each count's route, for the advice on two counts of one
/// route on one date. Pure: nothing is stored ("the last one used" is read
/// from the records, gap 15).
library;

import '../map/geometry.dart' show GeometryKind;
import 'route_rules.dart';

/// A live spotlight count of a property, read: its entry, its date, when
/// its survey was made, its observers and the features its entry names.
final class LoggedRun {
  const LoggedRun({
    required this.entryId,
    required this.date,
    required this.createdAt,
    this.observers,
    this.featureIds = const {},
  });

  /// The count's entry.
  final String entryId;

  /// The entry's start date: the night the count started (O78).
  final DateTime date;

  /// When the survey row was made (`census_surveys.created_at`).
  final DateTime createdAt;

  /// The entry's "Performed by": the observers.
  final String? observers;

  /// The features the entry names (live links), of any kind.
  final Set<String> featureIds;

  @override
  String toString() => 'LoggedRun($entryId, $date)';
}

/// The property's last count (S07-8 notes): the latest of [runs] by when
/// its survey was made, then by entry id; null with none.
LoggedRun? lastLoggedRun(Iterable<LoggedRun> runs) {
  LoggedRun? last;
  for (final run in runs) {
    if (last == null) {
      last = run;
      continue;
    }
    final byCreated = run.createdAt.compareTo(last.createdAt);
    if (byCreated > 0 ||
        (byCreated == 0 && run.entryId.compareTo(last.entryId) > 0)) {
      last = run;
    }
  }
  return last;
}

/// [featureIds] as the route rule reads them (rule 1): each with its kind
/// from [kinds]; an id [kinds] doesn't name is left out.
List<LinkedShape> linkedShapes(
  Iterable<String> featureIds,
  Map<String, GeometryKind> kinds,
) => [
  for (final id in featureIds)
    if (kinds[id] case final kind?) (id: id, kind: kind),
];

/// A count's route, for the advice on two counts of one route on one date:
/// its entry, its date and its route (rule 1).
typedef RunOnRoute = ({String entryId, DateTime date, RunRoute route});

/// [runs] with their routes, read with [kinds] (rule 1).
List<RunOnRoute> runsOnRoutes(
  Iterable<LoggedRun> runs,
  Map<String, GeometryKind> kinds,
) => [
  for (final run in runs)
    (
      entryId: run.entryId,
      date: run.date,
      route: runRouteOf(linkedShapes(run.featureIds, kinds)),
    ),
];

/// [featureIds] with its lines replaced by [routeId] (S07-8 AC3; D41,
/// D61): the entry's points and areas stay, every line [kinds] names as a
/// line goes, and [routeId] is added when given. An id [kinds] doesn't
/// name stays, since it can't be told from a point.
Set<String> withRoute(
  Set<String> featureIds,
  String? routeId,
  Map<String, GeometryKind> kinds,
) => {
  for (final id in featureIds)
    if (kinds[id] != GeometryKind.line) id,
  ?routeId,
};
