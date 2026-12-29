// S16-1 (D108): the places chosen for a practice count as the plan's amount
// once all are worked and measure within a tenth of it
// (core/domain/map/plan_amount.dart, counted_once.dart, entry_map_check.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/counted_once.dart';
import 'package:wildlife_plan_tracker/core/domain/map/entry_map_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/picked_places.dart';
import 'package:wildlife_plan_tracker/core/domain/map/place_uses.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/plan_amount.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_places.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

final _plots = PracticePlaces(
  types: const [MapFeatureType.foodPlot],
  measure: PlaceMeasure.acres,
);
final _boxes = PracticePlaces(
  types: const [MapFeatureType.nestBox],
  measure: PlaceMeasure.count,
);

AreaGeometry _area(double height) => AreaGeometry.ring([
  GeoPoint(30, -98),
  GeoPoint(30, -97.999),
  GeoPoint(30 + height, -97.999),
  GeoPoint(30 + height, -98),
]);

/// A narrow area of [acres], to a hundredth: points keep six decimals.
AreaGeometry _acres(double acres) =>
    _area(0.001 * acres / areaAcres(_area(0.001))!);

NamedFeature _plot(
  String id,
  double acres, {
  bool deleted = false,
  DateTime? from,
  MapFeatureType type = MapFeatureType.foodPlot,
}) {
  final shape = _acres(acres);
  return (
    info: MapFeatureInfo(
      id: id,
      type: type,
      name: id,
      geometry: shape,
      placements: from == null
          ? null
          : [
              Placement(
                id: '$id-1',
                effectiveFrom: from,
                shapeText: 'shape',
                geometry: shape,
              ),
            ],
    ),
    deleted: deleted,
  );
}

final _jan = DateTime.utc(2026, 1, 14);
final _may = DateTime.utc(2026, 5, 2);
final _aug = DateTime.utc(2026, 8, 9);
final _today = DateTime.utc(2026, 12, 29);

EntryInfo _entry(
  String id,
  DateTime day,
  double amount, {
  String practice = 'plots',
  PracticeUnit unit = PracticeUnit.acres,
}) => EntryInfo(
  id: id,
  practiceKey: practice,
  activity: Activity.supplementalFood,
  startDate: day,
  amount: amount,
  unit: unit,
);

PropertyPlans _plans(
  Map<String, double?> targets, {
  PracticeUnit unit = PracticeUnit.acres,
}) => PropertyPlans(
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
      for (final MapEntry(:key, :value) in targets.entries)
        PlannedPracticeInfo(
          practiceKey: key,
          activity: Activity.supplementalFood,
          description: key,
          unit: unit,
          targetAmount: value,
          catalogKey: key,
        ),
    ],
  },
);

typedef _Work = (EntryInfo, List<NamedFeature>);

/// The property's year: [work] done with a plan of [target] acres for
/// 'plots', whose [chosen] places are chosen in [since] (2026).
final class _Year {
  _Year(
    this.work, {
    required double? target,
    required List<NamedFeature> chosen,
    Map<String, int> since = const {},
    PracticeUnit unit = PracticeUnit.acres,
    PracticePlaces? picks,
  }) : plans = _plans({'plots': target}, unit: unit) {
    picked = pickedPlacesOf(
      entries: [for (final (entry, _) in work) entry],
      places: {for (final (entry, places) in work) entry.id: places},
      plans: plans,
      picksOf: (_, _) => picks ?? _plots,
      chosen: (
        uses: PlaceUses.stored([
          for (final place in chosen)
            (
              featureId: place.info.id,
              practiceKey: 'plots',
              sinceYear: since[place.info.id] ?? 2026,
              deleted: place.deleted,
            ),
        ]),
        live: [
          for (final place in chosen)
            if (!place.deleted) place.info,
        ],
      ),
      today: _today,
    );
  }

  final List<_Work> work;
  final PropertyPlans plans;
  late final Map<String, PickedPlaces> picked;

  List<EntryInfo> get counted => countedOnce(
    [for (final (entry, _) in work) entry],
    picked,
    year: 2026,
  ).entries;

  List<double?> get adds => [for (final entry in counted) entry.yearAmount];

  PracticeProgress get progress => evaluatePractice(
    practice: plans.latestPractice('plots')!,
    year: 2026,
    entries: counted,
  );

  double get total => progress.loggedTotal;
  bool get done => progress.status == PracticeStatus.done;
}

/// What the form of work on [date] at [chosen] records, with a plan of
/// [target] and the practice's [own] places.
PlacesAmount _records(
  List<NamedFeature> chosen, {
  required double target,
  required List<NamedFeature> own,
  DateTime? date,
}) => workAmount(
  _plots,
  chosen,
  date ?? _may,
  plan: planAmountOf(
    plans: _plans({'plots': target}),
    practiceKey: 'plots',
    picks: _plots,
    unit: PracticeUnit.acres,
    places: (
      uses: PlaceUses([
        for (final place in own)
          (featureId: place.info.id, practiceKey: 'plots'),
      ]),
      live: [for (final place in own) place.info],
    ),
    year: 2026,
    today: _today,
  ),
);

void main() {
  test('S16-1: a tenth of the plan, either way, is close; a hundredth more '
      "isn't", () {
    for (final (target, low, high) in [
      (2.0, 1.8, 2.2),
      (8.0, 7.2, 8.8),
      (0.3, 0.27, 0.33),
    ]) {
      expect(isCloseToPlan(low, target), isTrue, reason: '$low of $target');
      expect(isCloseToPlan(high, target), isTrue, reason: '$high of $target');
      expect(isCloseToPlan(low - 0.01, target), isFalse);
      expect(isCloseToPlan(high + 0.01, target), isFalse);
    }
  });

  group("S16-1: the practice's year", () {
    final north = _plot('North', 1.2);
    final creek = _plot('Creek', 0.79);

    test('S16-1: 1.99 acres worked in one entry are the 2 of the plan, and '
        'the practice is done', () {
      final year = _Year(
        [
          (_entry('a', _may, 1.99), [north, creek]),
        ],
        target: 2,
        chosen: [north, creek],
      );
      expect(year.adds, [2]);
      expect(year.done, isTrue);
      expect(year.progress.progressLabel, '2 of 2 acres');
    });

    test('S16-1: worked on separate days, the measured acres show until the '
        'last plot, which makes it 2', () {
      final first = _Year(
        [
          (_entry('a', _jan, 1.2), [north]),
        ],
        target: 2,
        chosen: [north, creek],
      );
      expect(first.total, 1.2);
      expect(first.done, isFalse);

      final both = _Year(
        [
          (_entry('a', _jan, 1.2), [north]),
          (_entry('b', _may, 0.79), [creek]),
        ],
        target: 2,
        chosen: [north, creek],
      );
      expect(both.adds, [1.2, 0.8]);
      expect(both.done, isTrue);
    });

    test('S16-1: outlines a little too large are the 2 as well, and work '
        'again adds nothing', () {
      final big = _plot('Big', 1.3);
      final year = _Year(
        [
          (_entry('a', _jan, 2.09), [big, creek]),
          (_entry('b', _aug, 2.09), [big, creek]),
        ],
        target: 2,
        chosen: [big, creek],
      );
      expect(year.adds, [2, 0]);
      expect(year.progress.workedAgain, isTrue);
    });

    test('S16-1: more than a tenth apart, the measured acres stay and the '
        "practice isn't done", () {
      final year = _Year(
        [
          (_entry('a', _may, 1.99), [north, creek]),
        ],
        target: 2.5,
        chosen: [north, creek],
      );
      expect(year.total, 1.99);
      expect(year.done, isFalse);
    });

    test('S16-1: with a small plot not worked yet, the measured acres show, '
        'though they are within a tenth', () {
      final corner = _plot('Corner', 0.1);
      final large = _plot('Large', 1.89);
      final year = _Year(
        [
          (_entry('a', _may, 1.89), [large]),
        ],
        target: 2,
        chosen: [large, corner],
      );
      expect(year.total, 1.89);
      expect(year.done, isFalse);
    });

    test('S16-1: a plot worked beside its own adds what it measures', () {
      final extra = _plot('Extra', 0.5);
      final year = _Year(
        [
          (_entry('a', _may, 2.5), [north, creek, extra]),
        ],
        target: 2,
        chosen: [north, creek],
      );
      expect(year.total, 2.5);
    });

    test('S16-1: with no places chosen, no target or a typed amount, nothing '
        'changes', () {
      final work = [
        (_entry('a', _may, 1.99), [north, creek]),
      ];
      expect(_Year(work, target: 2, chosen: const []).total, 1.99);
      expect(_Year(work, target: null, chosen: [north, creek]).total, 1.99);
      final typed = _Year(work, target: 2, chosen: [north, creek]);
      expect(countedOnce([work.single.$1], const {}, year: 2026).entries, [
        work.single.$1,
      ], reason: "an entry that isn't marked as its places");
      expect(typed.total, 2);
    });

    test("S16-1: 11 boxes are never the plan's 12", () {
      final boxes = [
        for (var n = 1; n <= 11; n++)
          _plot('Box $n', 1, type: MapFeatureType.nestBox),
      ];
      final year = _Year(
        [(_entry('a', _may, 11, unit: PracticeUnit.each), boxes)],
        target: 12,
        chosen: boxes,
        unit: PracticeUnit.each,
        picks: _boxes,
      );
      expect(year.picked['a']!.plan, isNull);
      expect(year.total, 11);
      expect(year.done, isFalse);
    });

    test("S16-1: a plot chosen next year, or put in after the work, isn't "
        'waited for', () {
      final next = _plot('Next', 1);
      final work = [
        (_entry('a', _may, 1.99), [north, creek]),
      ];
      final later = _Year(
        work,
        target: 2,
        chosen: [north, creek, next],
        since: {'Next': 2027},
      );
      expect(later.total, 2);
      final autumn = _plot('Autumn', 1, from: _aug);
      expect(_Year(work, target: 2, chosen: [north, creek, autumn]).total, 2);
      // One there all along and chosen this year is.
      expect(_Year(work, target: 2, chosen: [north, creek, next]).total, 1.99);
    });

    test(
      'S16-1: deleting a worked plot, or all of them, takes nothing back',
      () {
        final gone = _plot('Creek', 0.79, deleted: true);
        final goneNorth = _plot('North', 1.2, deleted: true);
        for (final (a, b) in [(north, gone), (goneNorth, gone)]) {
          final apart = _Year(
            [
              (_entry('a', _jan, 1.2), [a]),
              (_entry('b', _may, 0.79), [b]),
            ],
            target: 2,
            chosen: [a, b],
          );
          expect(apart.total, 2);
          final together = _Year(
            [
              (_entry('a', _may, 2), [a, b]),
            ],
            target: 2,
            chosen: [a, b],
          );
          expect(together.total, 2);
        }
        // One deleted before it was worked isn't waited for.
        final mistake = _plot('Mistake', 3, deleted: true);
        final year = _Year(
          [
            (_entry('a', _may, 2), [north, creek]),
          ],
          target: 2,
          chosen: [north, creek, mistake],
        );
        expect(year.total, 2);
      },
    );

    test("S16-1: the form's size of plots two practices share is the plan's "
        'too', () {
      final year = _Year(
        [
          (_entry('a', _jan, 2), [north, creek]),
          (_entry('b', _aug, 2), [north, creek]),
        ],
        target: 2,
        chosen: [north, creek],
      );
      expect(
        distinctPlacesAmount(
          [for (final (entry, _) in year.work) entry],
          year.picked,
          year: 2026,
          unit: PracticeUnit.acres,
        ),
        2,
      );
    });
  });

  group('S16-1: what Log work records', () {
    final north = _plot('North', 1.2);
    final creek = _plot('Creek', 0.79);

    test("S16-1: with all of the practice's places, the plan's number and "
        'what the map measures', () {
      final all = _records([north, creek], target: 2, own: [north, creek]);
      expect((all.amount, all.measured), (2, 1.99));
      expect(all.offPlan, isNull);

      final part = _records([north], target: 2, own: [north, creek]);
      expect((part.amount, part.measured, part.offPlan), (1.2, null, null));

      final same = _records([north, creek], target: 1.99, own: [north, creek]);
      expect((same.amount, same.measured, same.offPlan), (1.99, null, null));
    });

    test('S16-1: too far apart, what the map measures and the difference', () {
      final off = _records([north, creek], target: 8, own: [north, creek]);
      expect((off.amount, off.measured), (1.99, null));
      expect(off.offPlan, (target: 8.0, measured: 1.99));
    });

    test('S16-1: a place beside them adds its own acres to either', () {
      final extra = _plot('Extra', 0.5);
      final close = _records(
        [north, creek, extra],
        target: 2,
        own: [north, creek],
      );
      expect((close.amount, close.measured), (2.5, 2.49));
      final off = _records(
        [north, creek, extra],
        target: 8,
        own: [north, creek],
      );
      expect(off.amount, 2.49);
      expect(off.offPlan!.measured, 1.99);
    });
  });

  group('S16-1: the Entry screen', () {
    EntryMapCheck check(
      double logged, {
      required double target,
      required double acres,
      List<NamedFeature> more = const [],
    }) {
      final plot = _plot('North', acres);
      final entry = _entry('a', _may, logged);
      final year = _Year(
        [
          (entry, [plot]),
        ],
        target: target,
        chosen: [plot, ...more],
      );
      return entryMapCheck(entry, year.picked['a']!);
    }

    test("S16-1: says nothing of the plan's number, nor of the map's own in "
        'an older entry', () {
      expect(check(2, target: 2, acres: 1.99).measureAdvice, isNull);
      expect(check(1.99, target: 2, acres: 1.99).measureAdvice, isNull);
      // Another plot chosen since changes neither.
      final more = [_plot('New', 1)];
      expect(check(2, target: 2, acres: 1.99, more: more).measureAdvice, null);
    });

    test('S16-1: a corrected outline that is close now offers the plan, one '
        "that isn't any more what it measures", () {
      final close = check(1.5, target: 2, acres: 1.99);
      expect(
        close.measureAdvice!.text,
        "The map now measures 1.99 acres. That's close enough to count as "
        "your plan's 2 acres.",
      );
      expect(close.mapAmount, 2);
      final off = check(2, target: 2, acres: 1.5);
      expect(off.measureAdvice!.text, 'The map now measures 1.5 acres.');
      expect(off.mapAmount, 1.5);
    });
  });
}
