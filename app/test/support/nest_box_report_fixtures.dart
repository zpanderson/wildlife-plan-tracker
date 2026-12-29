// S17-8: a year's report with nest box rounds, from plain inputs. Every box,
// check and name is invented.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import 'census_report_fixtures.dart';
import 'placement_helpers.dart' show place;
import 'report_fixtures.dart';

const bluebird = 'eastern_bluebird';
const houseSparrow = 'house_sparrow';

/// The plan's practice for the rounds.
final PlannedPracticeInfo boxPractice = planPractice(
  'boxes',
  Activity.census,
  catalogKey: 'nest_box_checks',
  description: 'Nest box checks',
  unit: PracticeUnit.each,
);

/// A box with id and name [name], on the map from the beginning, until
/// [removedOn] when given.
ReportFeature boxFeature(
  String name, {
  MapFeatureType type = MapFeatureType.nestBox,
  bool deleted = false,
  DateTime? removedOn,
}) {
  final point = PointGeometry(GeoPoint(30, -98));
  return ReportFeature(
    MapFeatureInfo(
      id: name,
      type: type,
      name: name,
      geometry: point,
      placements: [
        place('$name-0', null, point),
        if (removedOn != null) place('$name-1', removedOn, null, order: 1),
      ],
    ),
    deleted: deleted,
  );
}

/// Round [entryId]'s check of [box] on [date], at 3 PM UTC.
BoxCheck boxCheck(
  String entryId,
  DateTime date,
  String box,
  String status, {
  String? species,
  int? adults,
  int? eggs,
  int? young,
  List<String> actions = const [],
  String? notes,
  DateTime? updatedAt,
}) => BoxCheck(
  id: '$entryId-$box',
  entryId: entryId,
  featureId: box,
  date: date,
  createdAt: date.add(const Duration(hours: 15)),
  updatedAt: updatedAt,
  finding: BoxFinding(
    status: status,
    speciesKey: species,
    adults: adults,
    eggs: eggs,
    young: young,
    actions: actions,
    notes: notes,
  ),
);

DateTime _d(int month, int day, [int year = 2026]) =>
    DateTime.utc(year, month, day);

/// 2026's rounds: four planned ones (Mar 3, Mar 17, Apr 2, Apr 20) and an
/// unplanned one of the bat house (May 5). Box 9 is deleted, and Box 2 says
/// what it is for only with [box2For].
YearReport nestBoxReport({
  Map<String, String?> answers = const {},
  Map<String, int> copiedFrom = const {},
  String? box2For,
}) => censusReportOf(
  answers: answers,
  copiedFrom: copiedFrom,
  practices: [boxPractice],
  entries: [
    censusEntry('r3', _d(4, 2), practice: boxPractice),
    censusEntry(
      'r1',
      _d(3, 3),
      practice: boxPractice,
      observers: 'Pat Smith',
      notes: 'Cold morning.',
    ),
    censusEntry('r2', _d(3, 17), practice: boxPractice),
    censusEntry('r4', _d(4, 20), practice: boxPractice),
    censusEntry('r5', _d(5, 5)),
  ],
  features: [
    boxFeature('Box 10'),
    boxFeature('Box 2'),
    boxFeature('Box 1'),
    boxFeature('Bat house 1', type: MapFeatureType.batHouse),
    boxFeature('Box 9', deleted: true),
  ],
  boxTargets: {'Box 1': bluebird, 'Box 10': bluebird, 'Box 2': box2For},
  boxChecks: [
    boxCheck(
      'r1',
      _d(3, 3),
      'Box 10',
      BoxStatuses.nest,
      species: houseSparrow,
      actions: const [BoxActions.removedNest],
      notes: 'Took the nest out.',
    ),
    boxCheck('r1', _d(3, 3), 'Box 2', BoxStatuses.empty),
    boxCheck('r1', _d(3, 3), 'Box 1', BoxStatuses.nest, species: bluebird),
    boxCheck('r1', _d(3, 3), 'Box 9', BoxStatuses.eggs, eggs: 5),
    boxCheck(
      'r2',
      _d(3, 17),
      'Box 1',
      BoxStatuses.eggs,
      species: bluebird,
      eggs: 4,
    ),
    boxCheck('r2', _d(3, 17), 'Box 10', BoxStatuses.empty),
    boxCheck('r3', _d(4, 2), 'Box 1', BoxStatuses.young, young: 3),
    boxCheck('r4', _d(4, 20), 'Box 1', BoxStatuses.fledged),
    boxCheck(
      'r5',
      _d(5, 5),
      'Bat house 1',
      BoxStatuses.roost,
      species: 'bats',
      adults: 40,
    ),
    // Of another year, and of an entry that isn't there.
    boxCheck('old', _d(4, 1, 2025), 'Box 1', BoxStatuses.eggs, eggs: 6),
    boxCheck('gone', _d(4, 1), 'Box 1', BoxStatuses.eggs, eggs: 6),
  ],
);
