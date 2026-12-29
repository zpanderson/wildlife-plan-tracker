// S13-1 (design B1): a place counts once a year for a practice
// (core/domain/map/counted_once.dart; docs/design/map-work.md 4.2, 4.3;
// D91).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/counted_once.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_places.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

final _boxes = PracticePlaces(
  types: const [MapFeatureType.nestBox],
  measure: PlaceMeasure.count,
);
final _plots = PracticePlaces(
  types: const [MapFeatureType.foodPlot],
  measure: PlaceMeasure.acres,
);
final _fence = PracticePlaces(
  types: const [MapFeatureType.fence],
  measure: PlaceMeasure.miles,
);

/// A square of about [acres] acres: [_acresOf] says what the map makes of
/// it.
AreaGeometry _plot(double acres) {
  final size = _side * acres;
  return AreaGeometry.ring([
    GeoPoint(30, -98),
    GeoPoint(30, -98 + _side),
    GeoPoint(30 + size, -98 + _side),
    GeoPoint(30 + size, -98),
  ]);
}

/// The side in degrees that makes [_plot] measure about its acres.
const _side = 0.00061;

double _acresOf(double acres) => (areaAcres(_plot(acres))! * 100).round() / 100;

LineGeometry _line(double degrees) =>
    LineGeometry([GeoPoint(30, -98), GeoPoint(30 + degrees, -98)]);

/// A place [name] with [shape], or over time as [was] says (null: not
/// there).
NamedFeature _place(
  String name, {
  MapFeatureType type = MapFeatureType.foodPlot,
  Geometry? shape,
  List<(DateTime?, Geometry?)>? was,
  bool deleted = false,
}) => (
  info: MapFeatureInfo(
    id: name,
    type: type,
    name: name,
    geometry: shape ?? was?.last.$2 ?? PointGeometry(GeoPoint(30, -98)),
    placements: was == null
        ? null
        : [
            for (final (i, (from, shape)) in was.indexed)
              Placement(
                id: '$name-$i',
                effectiveFrom: from,
                shapeText: shape == null ? null : 'shape',
                geometry: shape,
              ),
          ],
  ),
  deleted: deleted,
);

NamedFeature _box(int n, {bool deleted = false}) =>
    _place('Box $n', type: MapFeatureType.nestBox, deleted: deleted);

List<NamedFeature> _boxesFrom(int first, int last) => [
  for (var n = first; n <= last; n++) _box(n),
];

EntryInfo _entry(
  String id,
  DateTime day,
  double? amount, {
  String practice = 'plots',
  PracticeUnit unit = PracticeUnit.acres,
  DateTime? createdAt,
  DateTime? deletedAt,
}) => EntryInfo(
  id: id,
  practiceKey: practice,
  activity: Activity.supplementalFood,
  startDate: day,
  amount: amount,
  unit: unit,
  createdAt: createdAt,
  deletedAt: deletedAt,
);

final _jan = DateTime.utc(2026, 1, 14);
final _may = DateTime.utc(2026, 5, 2);
final _aug = DateTime.utc(2026, 8, 9);

/// What each entry adds, and the year's total.
({List<double?> adds, double total, bool again}) _count(
  List<EntryInfo> entries,
  Map<String, PickedPlaces> picked, {
  int year = 2026,
}) {
  final counted = countedOnce(entries, picked, year: year).entries;
  final first = entries.first;
  final progress = evaluatePractice(
    practice: PlannedPracticeInfo(
      practiceKey: first.practiceKey!,
      activity: first.activity,
      description: 'Work',
      unit: first.unit!,
      targetAmount: 100,
    ),
    year: year,
    entries: counted,
  );
  return (
    adds: [for (final entry in counted) entry.yearAmount],
    total: progress.loggedTotal,
    again: progress.workedAgain,
  );
}

PickedPlaces _at(List<NamedFeature> places, [PracticePlaces? picks]) =>
    PickedPlaces(places, picks: picks ?? _plots);

void main() {
  group("S13-1: section 4.3's four cases", () {
    test('S13-1: 12 boxes cleaned in January and again in August are 12', () {
      final year = _count(
        [
          _entry('jan', _jan, 12, unit: PracticeUnit.each),
          _entry('aug', _aug, 12, unit: PracticeUnit.each),
        ],
        {
          'jan': _at(_boxesFrom(1, 12), _boxes),
          'aug': _at(_boxesFrom(1, 12), _boxes),
        },
      );
      expect(year.adds, [12, 0]);
      expect(year.total, 12);
      expect(year.again, isTrue);
    });

    test('S13-1: 2 acres disked and then planted under one practice are 2 '
        'acres', () {
      final plot = _place('North', shape: _plot(2));
      final acres = _acresOf(2);
      final year = _count(
        [_entry('disk', _jan, acres), _entry('plant', _may, acres)],
        {
          'disk': _at([plot]),
          'plant': _at([plot]),
        },
      );
      expect(year.adds, [acres, 0]);
      expect(year.total, acres);
    });

    test('S13-1: one plot under the warm and the cool season practice counts '
        'for each', () {
      final plot = _place('North', shape: _plot(2));
      final acres = _acresOf(2);
      final counted = countedOnce(
        [
          _entry('warm', _may, acres, practice: 'warm'),
          _entry('cool', _aug, acres, practice: 'cool'),
        ],
        {
          'warm': _at([plot]),
          'cool': _at([plot]),
        },
        year: 2026,
      );
      expect([for (final e in counted.entries) e.yearAmount], [acres, acres]);
      expect(counted.entries.any((e) => e.counted!.again), isFalse);
    });

    test('S13-1: six boxes in January and six others in August are 12; with '
        'two of the first among them, 10', () {
      List<EntryInfo> entries() => [
        _entry('jan', _jan, 6, unit: PracticeUnit.each),
        _entry('aug', _aug, 6, unit: PracticeUnit.each),
      ];
      final others = _count(entries(), {
        'jan': _at(_boxesFrom(1, 6), _boxes),
        'aug': _at(_boxesFrom(7, 12), _boxes),
      });
      expect(others.total, 12);
      expect(others.again, isFalse);
      final some = _count(entries(), {
        'jan': _at(_boxesFrom(1, 6), _boxes),
        'aug': _at(_boxesFrom(5, 10), _boxes),
      });
      expect(some.adds, [6, 4]);
      expect(some.again, isTrue);
    });
  });

  group("S13-1: section 4.2's table, when the map changes", () {
    final acres2 = _acresOf(2);
    final acres3 = _acresOf(3);

    ({List<double?> adds, double total, bool again}) worked(
      NamedFeature place,
      Map<DateTime, double> logged,
    ) => _count(
      [for (final day in logged.keys) _entry('$day', day, logged[day])],
      {
        for (final day in logged.keys) '$day': _at([place]),
      },
    );

    test('S13-1: a place that moved is the same place', () {
      final moved = _place(
        'North',
        was: [
          (null, _plot(2)),
          (
            DateTime.utc(2026, 3, 1),
            AreaGeometry.ring([
              for (final point in _plot(2).parts.single.outer)
                GeoPoint(point.latitude, point.longitude + 0.1),
            ]),
          ),
        ],
      );
      expect(worked(moved, {_jan: acres2, _may: acres2}).total, acres2);
    });

    test('S13-1: a place that grew after its last work adds nothing nobody '
        'worked; worked again, it counts as it is then, once', () {
      final grew = _place(
        'North',
        was: [(null, _plot(2)), (DateTime.utc(2026, 6, 1), _plot(3))],
      );
      expect(worked(grew, {_jan: acres2}).total, acres2);
      expect(worked(grew, {_jan: acres2, _may: acres2}).total, acres2);
      final again = worked(grew, {_jan: acres2, _aug: acres3});
      expect(again.total, acres3);
      expect(again.adds.first, acres2);
      expect(again.adds.last, closeTo(acres3 - acres2, 1e-9));
    });

    test('S13-1: a place that shrank takes back none of the work done', () {
      final shrank = _place(
        'North',
        was: [(null, _plot(3)), (DateTime.utc(2026, 6, 1), _plot(2))],
      );
      expect(worked(shrank, {_jan: acres3}).total, acres3);
      expect(worked(shrank, {_jan: acres3, _aug: acres2}).total, acres3);
    });

    test('S13-1: a corrected shape counts as corrected, up or down', () {
      // Logged when the plot was drawn as 3 acres; fixed to 2, then not.
      expect(worked(_place('North', shape: _plot(2)), {_jan: 3}).total, acres2);
      expect(worked(_place('North', shape: _plot(3)), {_jan: 2}).total, acres3);
    });

    test('S13-1: a place taken down after the work still counts, and once', () {
      final gone = _place(
        'North',
        shape: _plot(2),
        was: [(null, _plot(2)), (DateTime.utc(2026, 9, 1), null)],
      );
      expect(worked(gone, {_jan: acres2, _aug: acres2}).total, acres2);
    });

    test('S13-1: deleting a place takes no logged work away and counts none '
        'of it twice', () {
      final deleted = _place('North', shape: _plot(2), deleted: true);
      expect(worked(deleted, {_jan: acres2}).total, acres2);
      final twice = worked(deleted, {_jan: acres2, _may: acres2});
      expect(twice.adds, [acres2, 0]);
      expect(twice.total, acres2);
      // Its amount as logged, though its last shape says otherwise.
      expect(worked(deleted, {_jan: 1.5}).total, 1.5);
    });

    test('S13-1: with one of its places deleted, an entry counts what it '
        'logged: the rest as measured, the deleted one as what is left', () {
      final south = _place('South', shape: _plot(1));
      // Its last shape is 3 acres; it was 2 when it was worked.
      final north = _place('North', shape: _plot(3), deleted: true);
      final both = acres2 + _acresOf(1);
      final year = _count(
        [_entry('jan', _jan, both), _entry('may', _may, acres2)],
        {
          'jan': _at([north, south]),
          'may': _at([north]),
        },
      );
      expect(year.adds.first, closeTo(both, 1e-9));
      expect(year.adds.last, 0);

      final boxes = _count(
        [
          _entry('jan', _jan, 12, unit: PracticeUnit.each),
          _entry('aug', _aug, 12, unit: PracticeUnit.each),
        ],
        {
          for (final id in ['jan', 'aug'])
            id: _at([..._boxesFrom(1, 11), _box(12, deleted: true)], _boxes),
        },
      );
      expect(boxes.total, 12);
    });

    test('S13-1: an entry left with no place counts its stored amount', () {
      final year = _count(
        [_entry('jan', _jan, 2), _entry('may', _may, 2)],
        {'jan': _at(const []), 'may': _at(const [])},
      );
      expect(year.adds, [2, 2]);
      expect(year.again, isFalse);
    });
  });

  group('S13-1: what counts as before', () {
    test('S13-1: with nothing marked, the very entries given come back', () {
      final entries = [_entry('a', _jan, 2), _entry('b', _may, 2)];
      final counted = countedOnce(entries, const {}, year: 2026);
      expect(counted.entries, entries);
      for (final (i, entry) in counted.entries.indexed) {
        expect(entry, same(entries[i]));
      }
      expect(counted.workAt('plots', 'North'), isEmpty);
    });

    test('S13-1: a typed amount is added beside the places, even for the '
        'same boxes', () {
      final year = _count(
        [
          _entry('jan', _jan, 12, unit: PracticeUnit.each),
          _entry('typed', _may, 12, unit: PracticeUnit.each),
        ],
        {'jan': _at(_boxesFrom(1, 12), _boxes)},
      );
      expect(year.total, 24);
      expect(year.again, isFalse);
    });

    test('S13-1: each year starts again, on Dec 31 and Jan 1 too', () {
      final entries = [
        _entry('eve', DateTime.utc(2025, 12, 31), 12, unit: PracticeUnit.each),
        _entry('new', DateTime.utc(2026), 12, unit: PracticeUnit.each),
      ];
      final picked = {
        'eve': _at(_boxesFrom(1, 12), _boxes),
        'new': _at(_boxesFrom(1, 12), _boxes),
      };
      expect(_count(entries, picked, year: 2025).total, 12);
      expect(_count(entries, picked).total, 12);
      expect(_count(entries, picked).again, isFalse);
    });

    test('S13-1: a deleted entry counts no place', () {
      final year = _count(
        [
          _entry('gone', _jan, 12, unit: PracticeUnit.each, deletedAt: _may),
          _entry('aug', _aug, 12, unit: PracticeUnit.each),
        ],
        {
          'gone': _at(_boxesFrom(1, 12), _boxes),
          'aug': _at(_boxesFrom(1, 12), _boxes),
        },
      );
      expect(year.total, 12);
      expect(year.again, isFalse);
    });
  });

  test('S13-1: a gate ticked beside the boxes says where and is not counted, '
      'though every entry names it', () {
    final gate = _place('Gate', type: MapFeatureType.gate);
    final year = _count(
      [
        _entry('jan', _jan, 6, unit: PracticeUnit.each),
        _entry('aug', _aug, 6, unit: PracticeUnit.each),
      ],
      {
        'jan': _at([gate, ..._boxesFrom(1, 6)], _boxes),
        'aug': _at([gate, ..._boxesFrom(7, 12)], _boxes),
      },
    );
    expect(year.total, 12);
    expect(year.again, isFalse);
  });

  test('S13-1: fences are measured in miles', () {
    final fence = _place(
      'East',
      type: MapFeatureType.fence,
      shape: _line(0.02),
    );
    final miles =
        (lengthMeters(_line(0.02)) / metersPerMile * 100).round() / 100;
    final year = _count(
      [
        _entry('jan', _jan, miles, unit: PracticeUnit.miles),
        _entry('aug', _aug, miles, unit: PracticeUnit.miles),
      ],
      {
        'jan': _at([fence], _fence),
        'aug': _at([fence], _fence),
      },
    );
    expect(year.total, miles);
  });

  test('S13-1: the year is rounded once, as an entry of all the places '
      'would be, and a tiny place is never nothing', () {
    final plots = [
      for (var i = 0; i < 3; i++) _place('P$i', shape: _plot(1 / 3)),
    ];
    final each = _acresOf(1 / 3);
    final sum = 3 * areaAcres(_plot(1 / 3))!;
    final year = _count(
      [for (var i = 0; i < 3; i++) _entry('$i', _jan, each)],
      {
        for (var i = 0; i < 3; i++) '$i': _at([plots[i]]),
      },
    );
    expect(year.total, (sum * 100).round() / 100);
    final tiny = _place('Tiny', shape: _plot(0.001));
    expect(
      _count(
        [_entry('a', _jan, 0.01)],
        {
          'a': _at([tiny]),
        },
      ).total,
      0.01,
    );
  });

  test("S13-1: with a practice this version doesn't know, places are told "
      'apart and the logged amounts count', () {
    final year = _count(
      [
        _entry('jan', _jan, 12, unit: PracticeUnit.each),
        _entry('may', _may, 12, unit: PracticeUnit.each),
        _entry('aug', _aug, 2, unit: PracticeUnit.each),
      ],
      {
        'jan': PickedPlaces(_boxesFrom(1, 12)),
        'may': PickedPlaces(_boxesFrom(1, 12)),
        'aug': PickedPlaces(_boxesFrom(13, 14)),
      },
    );
    expect(year.adds.first, closeTo(12, 1e-9));
    expect(year.total, 14);
  });

  test("S13-1: a place's work in the year is listed by practice, in date "
      'order whatever the order given', () {
    final counted = countedOnce(
      [
        _entry('aug', _aug, 2),
        _entry('jan', _jan, 2),
        _entry('cool', _may, 2, practice: 'cool'),
        _entry('typed', _may, 2),
      ],
      {
        for (final id in ['aug', 'jan', 'cool'])
          id: _at([_place('North', shape: _plot(2))]),
      },
      year: 2026,
    );
    expect(counted.workAt('plots', 'North'), [
      (entryId: 'jan', date: _jan),
      (entryId: 'aug', date: _aug),
    ]);
    expect(counted.workAt('cool', 'North').single.entryId, 'cool');
    // The entries keep the order given; the earlier one counts the place.
    expect([for (final e in counted.entries) e.id].first, 'aug');
    expect(counted.entries.first.yearAmount, 0);
    expect(counted.entries.first.amount, 2, reason: 'its own line');
  });

  group('S13-2: whether a place picked again would add nothing', () {
    final north = _place('North', shape: _plot(2));
    // Two acres until June 1, then three.
    final grown = _place(
      'Grown',
      was: [(null, _plot(2)), (DateTime.utc(2026, 6), _plot(3))],
    );

    /// Whether [place] would add nothing on [date], beside [entries] that
    /// each picked it.
    bool again(
      NamedFeature place,
      List<EntryInfo> entries, {
      required DateTime date,
      PracticePlaces? picks,
      String practice = 'plots',
      String? entryId,
    }) =>
        countedOnce(entries, {
          for (final entry in entries)
            if (entry.id != 'typed') entry.id: _at([place], picks),
        }, year: 2026).countsAlready(
          practice,
          place,
          picks: picks ?? _plots,
          date: date,
          entryId: entryId,
        );

    test('S13-2: yes for a place already counted for the practice, before or '
        'after that day', () {
      final entries = [_entry('may', _may, 2)];
      expect(again(north, entries, date: _aug), isTrue);
      expect(again(north, entries, date: _jan), isTrue);
      expect(
        again(
          _box(1),
          [_entry('jan', _jan, 1, unit: PracticeUnit.each)],
          date: _aug,
          picks: _boxes,
        ),
        isTrue,
      );
    });

    test("S13-2: no for the edited entry's own places, another practice's, a "
        "typed amount's and one never worked", () {
      final entries = [_entry('may', _may, 2)];
      expect(again(north, entries, date: _aug, entryId: 'may'), isFalse);
      expect(again(north, entries, date: _aug, practice: 'cool'), isFalse);
      expect(again(north, [_entry('typed', _may, 2)], date: _aug), isFalse);
      expect(again(north, const [], date: _aug), isFalse);
      // A second entry counts it all the same.
      expect(
        again(
          north,
          [...entries, _entry('jan', _jan, 2)],
          date: _aug,
          entryId: 'may',
        ),
        isTrue,
      );
    });

    test('S13-2: a plot that has grown since would add its new ground; '
        'worked at that size, or picked for a day before, it would not', () {
      expect(again(grown, [_entry('may', _may, 2)], date: _aug), isFalse);
      expect(again(grown, [_entry('aug', _aug, 3)], date: _aug), isTrue);
      expect(again(grown, [_entry('aug', _aug, 3)], date: _jan), isTrue);
    });

    test("S13-2: no when the map doesn't measure the practice or the place, "
        'or the entry counted in another unit', () {
      final entries = [_entry('may', _may, 2)];
      final where = PracticePlaces(types: const [MapFeatureType.foodPlot]);
      expect(again(north, entries, date: _aug, picks: where), isFalse);
      expect(again(north, entries, date: _aug, picks: _fence), isFalse);
      expect(
        again(
          _place('Gone', shape: _plot(2), deleted: true),
          entries,
          date: _aug,
        ),
        isFalse,
      );
      expect(
        again(north, [
          _entry('may', _may, 1, unit: PracticeUnit.each),
        ], date: _aug),
        isFalse,
      );
    });
  });

  test("S13-1: an entry's practice is found in the plan and asked of the "
      "catalog in the entry's own unit", () {
    final asked = <(String?, PracticeUnit?)>[];
    final picked = pickedPlacesOf(
      entries: [_entry('jan', _jan, 2), _entry('typed', _may, 2)],
      places: {
        'jan': [_place('North', shape: _plot(2))],
      },
      plans: PropertyPlans(
        versions: [
          PlanVersionInfo(
            id: 'v1',
            versionNumber: 1,
            status: PlanVersionStatus.active,
            effectiveFrom: DateTime.utc(2026),
            startYear: 2026,
          ),
        ],
        practicesByVersion: {
          'v1': [
            PlannedPracticeInfo(
              practiceKey: 'plots',
              activity: Activity.supplementalFood,
              description: 'Plots',
              unit: PracticeUnit.each,
              catalogKey: 'food_plots_warm_season',
            ),
          ],
        },
      ),
      picksOf: (key, unit) {
        asked.add((key, unit));
        return _plots;
      },
      chosen: null,
      today: _aug,
    );
    expect(picked.keys, ['jan']);
    expect(asked, [('food_plots_warm_season', PracticeUnit.acres)]);
  });
}
