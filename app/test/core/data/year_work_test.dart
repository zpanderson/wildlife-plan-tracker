// S13-1 (design B1, D91): a year's entries read with their places
// (core/data/year_work.dart, LogEntryRepository.watchYearWork), and what
// every reader of a practice's progress makes of them: Home, Pick a
// practice, the schedule, 3 of 7, the reminders, and the report's summary
// and form. The two checks the sprint names: with no marked entry nothing
// changes, and with places picked the readers agree.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/app/year_providers.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/details/entry_marks.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/features/log/pick_practice_screen.dart';
import 'package:wildlife_plan_tracker/features/schedule/schedule_providers.dart';

import '../../support/feature_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/report_fixtures.dart' show pwd888;

/// The practices, each with a window that ends in a month of its own, so
/// its reminder names it alone.
PracticeFields _practice(
  String description,
  Activity activity,
  String? catalogKey, {
  PracticeUnit unit = PracticeUnit.acres,
  double? target,
  TimingWindow? window,
}) => PracticeFields(
  activity: activity,
  description: description,
  unit: unit,
  catalogKey: catalogKey,
  targetAmount: target,
  window: window ?? TimingWindow.yearRound,
);

final _northShape = squareArea(0.001);
final _southShape = squareArea(0.0015, lat: 30.8);
final _north = storedAcres(_northShape);
final _south = storedAcres(_southShape);

class _Ranch {
  _Ranch() : map = FeatureTestApp(now: DateTime.utc(2026, 9, 10, 18));

  final FeatureTestApp map;
  late final container = ProviderContainer(
    overrides: [
      ...map.app.overrides,
      formDefinitionProvider.overrideWith((ref) => pwd888),
    ],
  );
  late final Property property;
  late final Map<String, PlannedPractice> practices;

  Future<void> seed({double coolSeason = 50}) async {
    addTearDown(map.db.close);
    addTearDown(container.dispose);
    property = await map.property('Home Ranch');
    final (_, added) = await map.app.addPlan(
      property.id,
      startYear: 2025,
      practices: [
        _practice(
          'Nest boxes',
          Activity.supplementalShelter,
          'nest_boxes',
          unit: PracticeUnit.each,
          target: 14,
          window: TimingWindow(1, 9),
        ),
        _practice(
          'Brush management',
          Activity.habitatControl,
          'brush_management',
          target: 40,
          window: TimingWindow(1, 10),
        ),
        _practice(
          'Warm-season plots',
          Activity.supplementalFood,
          'food_plots_warm_season',
          target: _north,
        ),
        _practice(
          'Cool-season plots',
          Activity.supplementalFood,
          'food_plots_cool_season',
          target: coolSeason,
          window: TimingWindow(2, 11),
        ),
        // In the plan's own words: a line of its own on the form.
        _practice('Cedar chopping', Activity.habitatControl, null, target: 30),
        _practice(
          'Troughs',
          Activity.supplementalWater,
          'troughs_and_drinkers',
          unit: PracticeUnit.each,
        ),
      ],
    );
    practices = {for (final p in added) p.description: p};
  }

  Future<String> place(
    String name,
    MapFeatureType type,
    Geometry shape,
  ) async => (await map.add(property.id, name, shape, type: type)).id;

  Future<LogEntry> log(
    String practice,
    DateTime date,
    double amount, {
    Iterable<String> places = const [],
    bool fromMap = false,
  }) {
    map.app.now = map.app.now.add(const Duration(seconds: 1));
    final planned = practices[practice]!;
    return container
        .read(entryServiceProvider)
        .add(
          EntryFields(
            propertyId: property.id,
            practiceKey: planned.practiceKey,
            activity: planned.activity,
            startDate: date,
            amount: amount,
            unit: planned.unit,
          ),
          featureIds: places,
          detailChanges: fromMap
              ? const DetailChanges(
                  now: {amountFromKey: amountFromPlaces},
                  kinds: {amountFromKey: DetailKind.choice},
                )
              : DetailChanges.none,
        );
  }

  Future<T> settled<T>(ProviderListenable<AsyncValue<T>> provider) async {
    container.listen(provider, (_, _) {});
    for (var i = 0; i < 400; i++) {
      final AsyncValue<T> value = container.read(provider);
      if (value case AsyncError(:final error)) throw error;
      if (value.hasValue) return value.requireValue;
      await Future<void>.delayed(Duration.zero);
    }
    fail('$provider never had a value');
  }

  Future<YearReport> report(int year) async => (await settled<YearReport?>(
    yearReportProvider((propertyId: property.id, year: year)),
  ))!;

  /// `evaluatePractice` on the year's entries as they are stored, with
  /// nothing between.
  Future<Map<String, PracticeProgress>> plain(int year) async {
    final entries = await map.app.entries.getForYear(property.id, year);
    final plans = await settled(propertyPlansProvider(property.id));
    return {
      for (final practice in practices.values)
        practice.description: evaluatePractice(
          practice: plans.latestPractice(practice.practiceKey)!,
          year: year,
          entries: [for (final entry in entries) entry.toInfo()],
        ),
    };
  }

  /// What each reader says of [year]: every line it shows for a practice,
  /// by practice.
  Future<Map<String, Map<String, String>>> readers(int year) async {
    final key = (propertyId: property.id, year: year);
    String line(PracticeProgress p) =>
        '${p.status.label}: ${p.progressLabel ?? p.entryCountLabel}';
    final dashboard = await settled(yearDashboardProvider(key));
    final agenda = await settled(
      agendaMonthProvider((propertyId: property.id, year: year, month: 9)),
    );
    final filled = await report(year);
    return {
      'Home': {
        for (final p in dashboard.practices) p.practice.description: line(p),
      },
      'Pick a practice': {
        for (final p in dashboard.practices)
          p.practice.description: '${p.status.label}: ${pickProgressLabel(p)}',
      },
      'The schedule': {
        for (final item in agenda.items)
          item.practice.description: line(item.progress),
      },
      "The report's summary": {
        for (final p in filled.summary!.practices)
          p.practice.description: line(p),
      },
    };
  }

  /// The "2 weeks left" reminders' texts, by practice.
  Future<Map<String, String>> reminders() async => {
    for (final planned in await container.read(reminderSyncProvider).plan())
      if (planned.title.startsWith('2 weeks left: '))
        for (final name in practices.keys)
          if (planned.title.contains(name))
            name: planned.body.replaceFirst('Home Ranch · ', ''),
  };
}

/// A field of the form, by its key in Part IV.
String _field(YearReport report, String key) =>
    report.filledForm['pwd888.$key']!.value;

String _reminder(PracticeProgress p, String ends) =>
    // The reminders have no catalog words (S08-9): "12 of 14 done".
    '${p.status.label}, '
    '${p.progressLabel!.replaceFirst('boxes', 'done')} · Window ends $ends';

void main() {
  group('S13-1: with no marked entry, every number is what it was', () {
    test('S13-1: each reader shows evaluatePractice of the entries as '
        'stored, places named or not', () async {
      final ranch = _Ranch();
      await ranch.seed();
      final box = await ranch.place(
        'Box 1',
        MapFeatureType.nestBox,
        PointGeometry(gp(30.75, -98.67)),
      );
      final north = await ranch.place(
        'North',
        MapFeatureType.foodPlot,
        _northShape,
      );
      for (final year in [2025, 2026]) {
        // The same box twice, only named as "where".
        await ranch.log('Nest boxes', DateTime.utc(year), 6, places: [box]);
        await ranch.log('Nest boxes', DateTime.utc(year, 8), 6, places: [box]);
        await ranch.log('Brush management', DateTime.utc(year, 2), 12.25);
        await ranch.log('Brush management', DateTime.utc(year, 3), 12.5);
        for (final month in [4, 5]) {
          await ranch.log(
            'Warm-season plots',
            DateTime.utc(year, month),
            2,
            places: [north],
          );
        }
        await ranch.log('Cool-season plots', DateTime.utc(year, 9), 3);
        await ranch.log('Cedar chopping', DateTime.utc(year, 1, 31), 4);
        await ranch.log('Cedar chopping', DateTime.utc(year, 6), 4);
        await ranch.log('Troughs', DateTime.utc(year, 6, 30), 1);
      }
      await ranch.log('Nest boxes', DateTime.utc(2025, 12, 31), 1);

      for (final year in [2025, 2026]) {
        final plain = await ranch.plain(year);
        final expected = {
          for (final MapEntry(:key, value: p) in plain.entries)
            key: '${p.status.label}: ${p.progressLabel ?? p.entryCountLabel}',
        };
        for (final MapEntry(key: reader, value: lines) in (await ranch.readers(
          year,
        )).entries) {
          expect(lines, expected, reason: '$reader, $year');
        }
        expect(expected.values.join(), isNot(contains(' · ')));

        final dashboard = await ranch.settled(
          yearDashboardProvider((propertyId: ranch.property.id, year: year)),
        );
        final threeOfSeven = evaluateThreeOfSeven(
          year: year,
          today: DateTime.utc(2026, 9, 10),
          statuses: [for (final p in plain.values) p.activityStatus],
        );
        expect(dashboard.threeOfSeven!.states, threeOfSeven.states);
        expect(dashboard.threeOfSeven!.metCount, threeOfSeven.metCount);

        final report = await ranch.report(year);
        expect(report.summary!.threeOfSeven!.states, threeOfSeven.states);
        String total(String name) => formatNumber(plain[name]!.loggedTotal);
        expect(
          _field(report, 'habitat.brush_management.acres'),
          total('Brush management'),
        );
        expect(
          _field(report, 'food.food_plots.size'),
          total('Warm-season plots'),
        );
        expect(
          _field(report, 'shelter.nest_boxes.additional'),
          startsWith(
            '${plain['Nest boxes']!.entryCountLabel}, '
            '${total('Nest boxes')} done, ',
          ),
        );
        expect(
          report.filledForm.ownLines.single.amount,
          '${total('Cedar chopping')} acres',
        );
      }

      final plain = await ranch.plain(2026);
      expect(await ranch.reminders(), {
        'Nest boxes': _reminder(plain['Nest boxes']!, 'Sep 30'),
        'Brush management': _reminder(plain['Brush management']!, 'Oct 31'),
        'Cool-season plots': _reminder(plain['Cool-season plots']!, 'Nov 30'),
      });
    });
  });

  group('S13-1: with places picked, every reader agrees', () {
    late _Ranch ranch;
    late List<String> boxes;
    late String north;
    late String thicket;

    /// Marked and typed entries of one practice, one plot under two
    /// practices, and the same boxes on Dec 31 and Jan 1.
    Future<void> seed() async {
      ranch = _Ranch();
      await ranch.seed();
      boxes = [
        for (var i = 1; i <= 12; i++)
          await ranch.place(
            'Box $i',
            MapFeatureType.nestBox,
            PointGeometry(gp(30.75, -98.67 + i / 1000)),
          ),
      ];
      north = await ranch.place('North', MapFeatureType.foodPlot, _northShape);
      thicket = await ranch.place(
        'Thicket',
        MapFeatureType.brushTreatment,
        _southShape,
      );
      final trough = await ranch.place(
        'Trough',
        MapFeatureType.waterSource,
        PointGeometry(gp(30.76, -98.67)),
      );
      Future<LogEntry> marked(
        String practice,
        DateTime date,
        double amount,
        Iterable<String> places,
      ) => ranch.log(practice, date, amount, places: places, fromMap: true);
      await marked('Nest boxes', DateTime.utc(2025, 12, 31), 12, boxes);
      await marked('Nest boxes', DateTime.utc(2026), 12, boxes);
      await ranch.log('Nest boxes', DateTime.utc(2026, 6), 1);
      await marked('Nest boxes', DateTime.utc(2026, 8, 9), 12, boxes);
      await marked('Brush management', DateTime.utc(2026, 2), _south, [
        thicket,
      ]);
      await ranch.log('Brush management', DateTime.utc(2026, 3), 12.25);
      await marked('Brush management', DateTime.utc(2026, 6), _south, [
        thicket,
      ]);
      await marked('Warm-season plots', DateTime.utc(2026, 4), _north, [north]);
      await marked('Warm-season plots', DateTime.utc(2026, 5), _north, [north]);
      await marked('Cool-season plots', DateTime.utc(2026, 9), _north, [north]);
      await ranch.log('Cool-season plots', DateTime.utc(2026, 9, 2), 3);
      await marked('Cedar chopping', DateTime.utc(2026, 1, 31), _south, [
        thicket,
      ]);
      await marked('Cedar chopping', DateTime.utc(2026, 7), _south, [thicket]);
      await marked('Troughs', DateTime.utc(2026, 6, 30), 1, [trough]);
      await marked('Troughs', DateTime.utc(2026, 7), 1, [trough]);
    }

    String n(double amount) => formatNumber(amount);

    test('S13-1: Home, Pick a practice, the schedule, the reminders, 3 of 7 '
        'and the report give one amount for each practice', () async {
      await seed();
      final expected = {
        'Nest boxes': 'In progress: 13 of 14 boxes · 3 entries',
        'Brush management':
            'In progress: ${n(_south + 12.25)} of 40 acres · 3 entries',
        'Warm-season plots':
            'Done: ${n(_north)} of ${n(_north)} acres · 2 entries',
        // The same plot as the warm season's, once; nothing worked again.
        'Cool-season plots': 'In progress: ${n(_north + 3)} of 50 acres',
        'Cedar chopping': 'In progress: ${n(_south)} of 30 acres · 2 entries',
        'Troughs': 'In progress: 2 entries',
      };
      for (final MapEntry(key: reader, value: lines) in (await ranch.readers(
        2026,
      )).entries) {
        expect(lines, expected, reason: reader);
      }
      final before = {
        for (final MapEntry(key: reader, value: lines) in (await ranch.readers(
          2025,
        )).entries)
          reader: lines['Nest boxes'],
      };
      expect(before.values.toSet(), {'In progress: 12 of 14 boxes'});

      final dashboard = await ranch.settled(
        yearDashboardProvider((propertyId: ranch.property.id, year: 2026)),
      );
      final report = await ranch.report(2026);
      for (final threeOfSeven in [
        dashboard.threeOfSeven!,
        report.summary!.threeOfSeven!,
      ]) {
        // Boxes counted twice would have made the shelter met.
        expect(
          threeOfSeven.states[Activity.supplementalShelter],
          ActivityState.inProgress,
        );
        expect(threeOfSeven.metCount, 1);
      }

      expect(
        _field(report, 'habitat.brush_management.acres'),
        n(_south + 12.25),
      );
      expect(
        _field(report, 'habitat.brush_management.additional'),
        startsWith('3 entries, ${n(_south + 12.25)} acres, '),
      );
      expect(_field(report, 'food.food_plots.size'), n(_north + 3));
      expect(
        _field(report, 'food.food_plots.additional'),
        allOf(
          contains('Warm-season plots: 2 entries, ${n(_north)} acres, '),
          contains('Cool-season plots: 2 entries, ${n(_north + 3)} acres, '),
        ),
      );
      expect(
        _field(report, 'shelter.nest_boxes.additional'),
        startsWith('3 entries, 13 done, '),
      );
      expect(report.filledForm.ownLines.single.amount, '${n(_south)} acres');
      expect(
        [
          for (final box in report.filledForm.partTwo)
            if (box.activity == Activity.supplementalShelter) box.reading,
        ],
        ['In progress: 13 of 14 boxes · 3 entries'],
      );
      // An entry's own line keeps what it logged.
      expect(
        [
          for (final entry in report.exportedEntries)
            if (entry.practice == 'Nest boxes') entry.amount,
        ],
        [12, 1, 12],
      );

      expect(await ranch.reminders(), {
        'Nest boxes':
            'In progress, 13 of 14 done · 3 entries · Window ends Sep 30',
        'Brush management':
            'In progress, ${n(_south + 12.25)} of 40 acres · 3 entries · '
            'Window ends Oct 31',
        'Cool-season plots':
            'In progress, ${n(_north + 3)} of 50 acres · Window ends Nov 30',
      });
    });

    test('S13-1: when the map changes, the year follows a corrected shape and '
        'a deleted place takes nothing away', () async {
      await seed();
      final key = (propertyId: ranch.property.id, year: 2026);
      Future<String> warm() async {
        // The database's streams give the change on later turns.
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        final dashboard = await ranch.settled(yearDashboardProvider(key));
        return dashboard
            .progressOf(ranch.practices['Warm-season plots']!.practiceKey)!
            .progressLabel!;
      }

      final target = '${n(_north)} acres · 2 entries';
      expect(await warm(), '${n(_north)} of $target');
      await ranch.map.features.setGeometry(north, toGeoJson(_southShape));
      expect(await warm(), '${n(_south)} of $target');
      await ranch.map.features.softDelete(north);
      expect(await warm(), '${n(_north)} of $target');
    });

    test(
      'S13-1: the year is read with each marked entry and its places, the '
      'deleted ones too; a typed amount and a cleared mark have none',
      () async {
        await seed();
        final container = ranch.container;
        final key = (propertyId: ranch.property.id, year: 2026);
        await ranch.map.features.softDelete(boxes.first);
        final work = await ranch.settled(yearWorkProvider(key));
        final plain = await ranch.map.app.entries.getForYear(
          ranch.property.id,
          2026,
        );
        expect(work.entries, plain, reason: 'the same rows, in the same order');
        expect(work.places, hasLength(plain.length - 3));
        final august = plain.firstWhere(
          (e) => e.startDate == DateTime.utc(2026, 8, 9),
        );
        expect({for (final f in work.places[august.id]!) f.id}, boxes.toSet());
        expect(
          [
            for (final f in work.places[august.id]!)
              if (f.deletedAt != null) f.id,
          ],
          [boxes.first],
        );

        await container
            .read(entryDetailRepositoryProvider)
            .applyChanges(
              august.id,
              const DetailChanges(
                opened: {amountFromKey: amountFromPlaces},
                now: {amountFromKey: null},
                kinds: {amountFromKey: DetailKind.choice},
              ),
            );
        final again = await ranch.map.app.entries.getYearWork(
          ranch.property.id,
          2026,
        );
        expect(again.places.keys, isNot(contains(august.id)));
        expect(again.places, hasLength(plain.length - 4));
      },
    );
  });

  test('S13-2: a plot disked and planted in the warm season, then planted '
      'in the cool season, is "Size: 2" once, from the database to the form; '
      'its bat house is on the form too', () async {
    final ranch = _Ranch();
    await ranch.seed();
    final shape = squareArea(0.0008735);
    final acres = storedAcres(shape);
    final plot = await ranch.place('North', MapFeatureType.foodPlot, shape);
    await ranch.place(
      'Bat house 1',
      MapFeatureType.batHouse,
      PointGeometry(gp(30.75, -98.67)),
    );
    for (final (practice, month) in [
      ('Warm-season plots', 3),
      ('Warm-season plots', 4),
      ('Cool-season plots', 9),
    ]) {
      await ranch.log(
        practice,
        DateTime.utc(2026, month, 3),
        acres,
        places: [plot],
        fromMap: true,
      );
    }
    final report = await ranch.report(2026);
    expect(acres, 2);
    expect(_field(report, 'food.food_plots.size'), '2');
    expect(_field(report, 'shelter.nest_boxes.bat_boxes'), 'yes');
    expect(_field(report, 'shelter.nest_boxes.bat_boxes.number'), '1');
    expect(_field(report, 'shelter.nest_boxes.cavity'), '');
  });

  test("S16-1: a practice's own plots, worked on two days and measuring close "
      "to its target, are the plan's acres for every reader once the last is "
      'worked', () async {
    final ranch = _Ranch();
    await ranch.seed(coolSeason: 2);
    // 1.99 acres together, as they were drawn.
    final plots = [
      for (final (name, size) in [('Creek', 0.0006), ('North', 0.000632)])
        await ranch.place(name, MapFeatureType.foodPlot, squareArea(size)),
    ];
    final year = (propertyId: ranch.property.id, year: 2026);
    const cool = 'Cool-season plots';
    Future<void> work(int day, double amount, String plot) => ranch.log(
      cool,
      DateTime.utc(2026, 9, day),
      amount,
      places: [plot],
      fromMap: true,
    );
    Future<void> reads(String line, {required String size}) async {
      for (final MapEntry(key: reader, value: lines) in (await ranch.readers(
        2026,
      )).entries) {
        expect(lines[cool], line, reason: reader);
      }
      expect(_field(await ranch.report(2026), 'food.food_plots.size'), size);
    }

    await ranch.map.uses.setPlaces(
      ranch.property.id,
      ranch.practices[cool]!.practiceKey,
      plots,
    );
    await work(1, 0.94, plots.first);
    await reads('In progress: 0.94 of 2 acres', size: '0.94');
    expect((await ranch.reminders())[cool], contains('0.94 of 2 acres'));

    ranch.container
      ..invalidate(yearDashboardProvider(year))
      ..invalidate(yearReportProvider(year));
    await work(2, 1.05, plots.last);
    await pumpEventQueue(times: 200);
    await reads('Done: 2 of 2 acres', size: '2');
    expect(await ranch.reminders(), isNot(contains(cool)));
    // Each entry's own line keeps what it logged.
    expect(
      [
        for (final entry in (await ranch.report(2026)).exportedEntries)
          if (entry.practice == cool) entry.amount,
      ],
      [0.94, 1.05],
    );

    // With none chosen the app can't know that these are all of them.
    await ranch.map.uses.setPlaces(
      ranch.property.id,
      ranch.practices[cool]!.practiceKey,
      const [],
    );
    await pumpEventQueue(times: 200);
    await reads('In progress: 1.99 of 2 acres', size: '1.99');
  });

  group('QA S16-1 (round 1)', () {
    test('QA S16-1: other plots chosen for a practice next year leave this '
        "year's work done", () async {
      final ranch = _Ranch();
      await ranch.seed(coolSeason: 2);
      final [creek, north, east] = [
        for (final (name, size) in [
          ('Creek', 0.0006),
          ('North', 0.000632),
          ('East', 0.000632),
        ])
          await ranch.place(name, MapFeatureType.foodPlot, squareArea(size)),
      ];
      const cool = 'Cool-season plots';
      final key = ranch.practices[cool]!.practiceKey;
      await ranch.map.uses.setPlaces(ranch.property.id, key, [creek, north]);
      await ranch.log(
        cool,
        DateTime.utc(2026, 9),
        2,
        places: [creek, north],
        fromMap: true,
      );
      Future<List<String>> reads() async => [
        for (final lines in (await ranch.readers(2026)).values) lines[cool]!,
        _field(await ranch.report(2026), 'food.food_plots.size'),
      ];
      final done = [for (var i = 0; i < 4; i++) 'Done: 2 of 2 acres', '2'];
      expect(await reads(), done);

      // January: North plot rests this year, and East plot takes its place.
      ranch.map.app.now = DateTime.utc(2027, 1, 15, 18);
      await ranch.map.uses.setPlaces(ranch.property.id, key, [creek, east]);
      await pumpEventQueue(times: 200);
      expect(await reads(), done);
    });
  });
}
