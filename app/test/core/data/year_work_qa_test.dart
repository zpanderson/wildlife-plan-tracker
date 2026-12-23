// QA's tests of a year's work counted once (core/data/year_work.dart;
// S13-1; D91), filed by unit (T1); helpers only from `test/support/` (T2).
//
// QA Sprint 13 round 1 (2026-12-23): one property with typed and picked
// entries, a plot under two practices, a corrected shape, a deleted box and
// work in two years. What v0.8.2 says of the typed
// entries was read by running this seed on its code.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/app/year_providers.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/details/entry_marks.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/features/log/pick_practice_screen.dart';
import 'package:wildlife_plan_tracker/features/schedule/schedule_providers.dart';

import '../../support/feature_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/report_fixtures.dart' show pwd888;

const _boxes = 'Nest boxes';
const _brush = 'Brush management';
const _warm = 'Warm-season plots';
const _cool = 'Cool-season plots';

final _northShape = squareArea(0.0012);
final _southShape = squareArea(0.0009, lat: 30.8);
final _thicketShape = squareArea(0.0015, lat: 30.9);

void main() {
  /// The ranch with 2025's and 2026's work, the same in both; [picked]
  /// says whether the entries that name every place they worked have their
  /// amount from the map, or typed with the places as "where".
  Future<
    ({
      FeatureTestApp map,
      ProviderContainer container,
      String id,
      String north,
      String box4,
    })
  >
  seed({required bool picked}) async {
    final map = FeatureTestApp(now: DateTime.utc(2026, 12, 31, 18));
    final container = ProviderContainer(
      overrides: [
        ...map.app.overrides,
        formDefinitionProvider.overrideWith((ref) => pwd888),
      ],
    );
    addTearDown(map.db.close);
    addTearDown(container.dispose);
    final ranch = await map.property('Home Ranch');
    PracticeFields practice(
      String description,
      Activity activity,
      String key,
      PracticeUnit unit,
      double target,
    ) => PracticeFields(
      activity: activity,
      description: description,
      unit: unit,
      catalogKey: key,
      targetAmount: target,
    );
    final (_, added) = await map.app.addPlan(
      ranch.id,
      startYear: 2025,
      practices: [
        practice(
          _boxes,
          Activity.supplementalShelter,
          'nest_boxes',
          PracticeUnit.each,
          6,
        ),
        practice(
          _brush,
          Activity.habitatControl,
          'brush_management',
          PracticeUnit.acres,
          20,
        ),
        practice(
          _warm,
          Activity.supplementalFood,
          'food_plots_warm_season',
          PracticeUnit.acres,
          5,
        ),
        practice(
          _cool,
          Activity.supplementalFood,
          'food_plots_cool_season',
          PracticeUnit.acres,
          5,
        ),
      ],
    );
    final practices = {for (final p in added) p.description: p};
    Future<String> place(
      String name,
      MapFeatureType type,
      Geometry shape,
    ) async => (await map.add(ranch.id, name, shape, type: type)).id;
    final boxes = [
      for (var i = 1; i <= 4; i++)
        await place(
          'Box $i',
          MapFeatureType.nestBox,
          PointGeometry(gp(30.75, -98.67 + i / 1000)),
        ),
    ];
    final north = await place('North', MapFeatureType.foodPlot, _northShape);
    final south = await place('South', MapFeatureType.foodPlot, _southShape);
    final thicket = await place(
      'Thicket',
      MapFeatureType.brushTreatment,
      _thicketShape,
    );
    Future<LogEntry> log(
      String name,
      DateTime date,
      double amount, [
      List<String> places = const [],
    ]) {
      map.app.now = map.app.now.add(const Duration(seconds: 1));
      final planned = practices[name]!;
      return container
          .read(entryServiceProvider)
          .add(
            EntryFields(
              propertyId: ranch.id,
              practiceKey: planned.practiceKey,
              activity: planned.activity,
              startDate: date,
              amount: amount,
              unit: planned.unit,
            ),
            featureIds: places,
            detailChanges: picked && places.isNotEmpty
                ? const DetailChanges(
                    now: {amountFromKey: amountFromPlaces},
                    kinds: {amountFromKey: DetailKind.choice},
                  )
                : DetailChanges.none,
          );
    }

    for (final year in [2025, 2026]) {
      await log(_boxes, DateTime.utc(year), 4, boxes);
      await log(_boxes, DateTime.utc(year, 8, 9), 4, boxes);
      await log(_boxes, DateTime.utc(year, 12, 31), 1);
      await log(_brush, DateTime.utc(year, 2), 5.89, [thicket]);
      await log(_brush, DateTime.utc(year, 3), 12.25);
      await log(_warm, DateTime.utc(year, 4), 3.78, [north]);
      await log(_warm, DateTime.utc(year, 5), 3.78, [north]);
      await log(_cool, DateTime.utc(year, 9), 5.9, [north, south]);
      await log(_cool, DateTime.utc(year, 9, 2), 1.1);
    }
    return (
      map: map,
      container: container,
      id: ranch.id,
      north: north,
      box4: boxes.last,
    );
  }

  Future<T> settled<T>(
    ProviderContainer container,
    ProviderListenable<AsyncValue<T>> provider,
  ) async {
    container.listen(provider, (_, _) {});
    for (var i = 0; i < 400; i++) {
      final AsyncValue<T> value = container.read(provider);
      if (value case AsyncError(:final error)) throw error;
      if (value.hasValue) return value.requireValue;
      await Future<void>.delayed(Duration.zero);
    }
    fail('$provider never had a value');
  }

  /// Checks that every reader of [year] says [lines] for the practices and
  /// [met] activities, that the form has [form], and that the CSV has each
  /// entry's own amount.
  Future<void> check(
    ProviderContainer container,
    String propertyId,
    int year, {
    required Map<String, String> lines,
    required int met,
    required Map<String, String> form,
  }) async {
    final key = (propertyId: propertyId, year: year);
    String line(PracticeProgress p) =>
        '${p.status.label}: ${p.progressLabel ?? p.entryCountLabel}';
    final home = await settled(container, yearDashboardProvider(key));
    final agenda = await settled(
      container,
      agendaMonthProvider((propertyId: propertyId, year: year, month: 6)),
    );
    final report = (await settled(container, yearReportProvider(key)))!;
    expect(
      {for (final p in home.practices) p.practice.description: line(p)},
      lines,
      reason: 'Home, $year',
    );
    expect(
      {
        for (final p in home.practices)
          p.practice.description: '${p.status.label}: ${pickProgressLabel(p)}',
      },
      lines,
      reason: 'Pick a practice, $year',
    );
    expect(
      {for (final i in agenda.items) i.practice.description: line(i.progress)},
      lines,
      reason: 'the schedule, $year',
    );
    expect(
      {
        for (final p in report.summary!.practices)
          p.practice.description: line(p),
      },
      lines,
      reason: "the report's summary, $year",
    );
    expect(home.threeOfSeven!.metCount, met);
    expect(report.summary!.threeOfSeven!.metCount, met);
    expect(
      {
        for (final field in form.keys)
          field: report.filledForm['pwd888.$field']!.value,
      },
      form,
      reason: 'the form, $year',
    );
    expect(
      [
        for (final row in csvText(
          entryColumns,
          report.exportedEntries,
        ).trim().split('\r\n').skip(1))
          row.split(',').sublist(3, 6)..removeAt(1),
      ],
      [
        [_boxes, '4'],
        [_brush, '5.89'],
        [_brush, '12.25'],
        [_warm, '3.78'],
        [_warm, '3.78'],
        [_boxes, '4'],
        [_cool, '5.9'],
        [_cool, '1.1'],
        [_boxes, '1'],
      ],
      reason: 'the CSV, $year',
    );
  }

  test('QA S13-1 (round 1): typed entries, places named as "where" or not, '
      "read as in v0.8.2 in both years, after a shape's correction and a "
      "box's deletion too", () async {
    final s = await seed(picked: false);
    await s.map.features.setGeometry(s.north, toGeoJson(squareArea(0.0014)));
    await s.map.features.softDelete(s.box4);
    for (final year in [2025, 2026]) {
      await check(
        s.container,
        s.id,
        year,
        lines: {
          _boxes: 'Done: 9 of 6 boxes',
          _brush: 'In progress: 18.14 of 20 acres',
          _warm: 'Done: 7.56 of 5 acres',
          _cool: 'Done: 7 of 5 acres',
        },
        met: 2,
        form: {
          'habitat.brush_management.acres': '18.14',
          'food.food_plots.size': '7.56',
          'food.food_plots.additional':
              'Warm-season plots: 2 entries, 7.56 acres, Apr 1 to May 1, '
              '$year. Cool-season plots: 2 entries, 7 acres, Sep 1 to Sep 2, '
              '$year. See Work by activity.',
          'shelter.nest_boxes.additional':
              '3 entries, 9 done, Jan 1 to Dec 31, $year. See Work by '
              'activity.',
        },
      );
    }
  });

  test('QA S13-1, S13-2 (round 1): with those places picked, every reader '
      'says the same in both years: the deleted box counted, the corrected '
      'plot as it measures now, once under each practice and once in '
      '"Size:", and typed amounts added', () async {
    final s = await seed(picked: true);
    final corrected = squareArea(0.0014);
    await s.map.features.setGeometry(s.north, toGeoJson(corrected));
    await s.map.features.softDelete(s.box4);
    expect(storedAcres(corrected), 5.14);
    // 7.27 acres together: rounded once, as one entry of both is.
    expect(storedAcres(_southShape), 2.12);
    for (final year in [2025, 2026]) {
      await check(
        s.container,
        s.id,
        year,
        lines: {
          _boxes: 'In progress: 5 of 6 boxes · 3 entries',
          _brush: 'In progress: 18.14 of 20 acres',
          _warm: 'Done: 5.14 of 5 acres · 2 entries',
          _cool: 'Done: 8.37 of 5 acres',
        },
        met: 1,
        form: {
          'habitat.brush_management.acres': '18.14',
          'food.food_plots.size': '8.37',
          'shelter.nest_boxes.cavity': 'yes',
          'shelter.nest_boxes.cavity.number': '3',
          'shelter.nest_boxes.additional':
              '3 entries, 5 done, Jan 1 to Dec 31, $year. See Work by '
              'activity.',
        },
      );
    }
  });
}
