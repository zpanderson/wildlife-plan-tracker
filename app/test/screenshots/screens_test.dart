// Screenshots of the main screens for design review (docs/design/
// ux-review.md): PNGs with demo data, light and dark, at 393 x 851 dp and
// device pixel ratio 2. Not a check: it runs only when UX_SHOTS_DIR names
// the folder to write to, so CI skips it.
//
//   UX_SHOTS_DIR=/tmp/ux flutter test test/screenshots/screens_test.dart
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart'
    show PlannedPractice;
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../support/census_form_helpers.dart';
import '../support/census_helpers.dart' show bucks, does, fawns, hogs, buck;
import '../support/fake_map_surface.dart';
import '../support/feature_helpers.dart';
import '../support/photo_widget_helpers.dart';
import '../support/test_app.dart';
import '../support/test_dates.dart';

final _dir = Platform.environment['UX_SHOTS_DIR'];

/// Real fonts, so text and icons aren't drawn as boxes: Roboto from the
/// Flutter cache (the phone's font) or else the report's Liberation Sans.
Future<void> _loadFonts() async {
  final flutterBin = File(Platform.resolvedExecutable).parent;
  var cache = flutterBin;
  while (!Directory('${cache.path}/artifacts/material_fonts').existsSync()) {
    if (cache.parent.path == cache.path) break;
    cache = cache.parent;
  }
  final fonts = '${cache.path}/artifacts/material_fonts';
  Future<ByteData> bytes(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());
  final roboto = FontLoader('Roboto');
  if (File('$fonts/Roboto-Regular.ttf').existsSync()) {
    for (final weight in ['Regular', 'Medium', 'Bold', 'Italic']) {
      roboto.addFont(bytes('$fonts/Roboto-$weight.ttf'));
    }
  } else {
    for (final face in ['Regular', 'Bold', 'Italic']) {
      roboto.addFont(bytes('assets/fonts/LiberationSans-$face.ttf'));
    }
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('$fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

/// Settles, or after a screen that never rests, pumps a second.
Future<void> _settle(WidgetTester tester) async {
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
  } on FlutterError {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Writes what is on screen to `<name>-<mode>.png`.
Future<void> _shot(WidgetTester tester, String name, String mode) async {
  await _settle(tester);
  final view = tester.binding.renderViews.first;
  // ignore: invalid_use_of_protected_member
  final layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(view.paintBounds);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name-$mode.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

/// Opens [location] over Home.
Future<void> _open(WidgetTester tester, String location) async {
  await goTo(tester, AppRoutes.home);
  await pushTo(tester, location);
}

Future<void> _scroll(WidgetTester tester, double dy) async {
  await tester.drag(find.byType(Scrollable).first, Offset(0, -dy));
  await _settle(tester);
}

/// The phone's size, with real shadows and no debug banner, as on a phone.
void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(786, 1702);
  tester.view.devicePixelRatio = 2;
  debugDisableShadows = false;
  WidgetsApp.debugAllowBannerOverride = false;
  addTearDown(() {
    tester.view.reset();
    debugDisableShadows = true;
    WidgetsApp.debugAllowBannerOverride = true;
  });
}

void main() {
  setUpAll(() async {
    if (_dir == null) return;
    await _loadFonts();
  });

  for (final brightness in Brightness.values) {
    final mode = brightness.name;
    testWidgets('screens, $mode', (tester) async {
      _usePhone(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      // --- Demo data: one ranch's 2026, seen on Nov 28.
      // The app's own defaults: no "+" or "−" on the map (S08-12), and
      // the folds closed until opened (S08-4, S08-5).
      final photos = PhotoTestApp(
        now: localMoment(2026, 11, 28),
        zoomButtons: false,
        moreDetailsOpen: false,
      );
      final map = photos.map;
      final app = photos.app;
      final ranch = await app.seedProperty(
        const PropertyFields(
          name: 'Cedar Hollow Ranch',
          county: 'Llano',
          totalAcres: 212,
          wildlifeAcres: 198,
          ecoregion: 'Edwards Plateau',
          addressCity: 'Llano',
          addressState: 'TX',
        ),
        owners: ['Dale and Ruth Whitaker'],
        accountNumbers: ['R000045871'],
      );
      await app.setLastProperty(ranch.id);
      await app.properties.setBoundary(
        ranch.id,
        AreaGeometry.ring([
          gp(30.745, -98.682),
          gp(30.745, -98.668),
          gp(30.757, -98.668),
          gp(30.757, -98.682),
        ]),
      );
      final (_, p) = await app.addPlan(
        ranch.id,
        practices: [
          practiceFields(
            'Brush management',
            Activity.habitatControl,
            target: 40,
          ),
          practiceFields(
            'Feral hog control',
            Activity.predatorControl,
            unit: PracticeUnit.head,
            target: 15,
          ),
          practiceFields(
            'Water trough upkeep',
            Activity.supplementalWater,
            unit: PracticeUnit.each,
            target: 4,
          ),
          practiceFields(
            'Protein feeders',
            Activity.supplementalFood,
            unit: PracticeUnit.each,
            target: 3,
          ),
          practiceFields(
            'Bluebird nest boxes',
            Activity.supplementalShelter,
            unit: PracticeUnit.each,
            target: 12,
          ),
          censusPractice(
            'Spotlight counts',
            catalogKey: 'spotlight_counts',
            target: 3,
          ),
          censusPractice(
            'Harvest records',
            catalogKey: 'harvest_records',
            unit: PracticeUnit.head,
            target: 8,
          ),
        ],
      );
      final [brush, hog, water, feed, boxes, spot, harvest] = p;
      Future<void> log(
        PlannedPractice practice,
        int month,
        int day,
        double amount, [
        String? note,
      ]) => app.logWork(
        propertyId: ranch.id,
        practice: practice,
        date: DateTime.utc(2026, month, day),
        amount: amount,
        description: note,
      );
      await log(brush, 2, 14, 18);
      await log(brush, 3, 9, 12);
      await log(hog, 4, 2, 4);
      await log(hog, 6, 21, 3);
      await log(water, 5, 17, 4);
      await log(boxes, 3, 1, 12);
      await log(feed, 9, 30, 2);
      await app.logWork(
        propertyId: ranch.id,
        activity: Activity.erosionControl,
        date: DateTime.utc(2026, 10, 3),
        description: 'Rock berm on the creek crossing',
      );
      final feeder = await map.feeder(
        ranch.id,
        'North feeder',
        at: gp(30.754, -98.676),
        notes: 'Fill every two weeks in winter',
      );
      await map.add(
        ranch.id,
        'Stock tank',
        PointGeometry(gp(30.748, -98.672)),
        type: MapFeatureType.waterSource,
        activity: Activity.supplementalWater,
      );
      await map.add(
        ranch.id,
        'Box 7',
        PointGeometry(gp(30.751, -98.679)),
        type: MapFeatureType.nestBox,
        activity: Activity.supplementalShelter,
      );
      final loop = await map.add(
        ranch.id,
        'North Loop',
        LineGeometry([
          gp(30.746, -98.681),
          gp(30.755, -98.680),
          gp(30.756, -98.670),
          gp(30.747, -98.669),
        ]),
        type: MapFeatureType.spotlightRoute,
      );
      await map.add(
        ranch.id,
        'South plot',
        AreaGeometry.ring([
          gp(30.746, -98.677),
          gp(30.746, -98.673),
          gp(30.748, -98.673),
          gp(30.748, -98.677),
        ]),
        type: MapFeatureType.foodPlot,
      );
      final census = censusServiceOf(app);
      Future<CensusRecord> count(DateTime date, Map<CountKey, int> counts) {
        app.now = app.now.add(const Duration(seconds: 1));
        return census.add(
          EntryFields(
            propertyId: ranch.id,
            practiceKey: spot.practiceKey,
            activity: Activity.census,
            startDate: date,
            amount: 1,
            unit: spot.unit,
            performedBy: 'Dale, Ruth',
          ),
          const SurveyFields(
            method: CensusMethods.spotlight,
            startMinute: 21 * 60 + 10,
            endMinute: 22 * 60 + 25,
            temperatureF: 78,
            windMph: 6,
            windDirection: 'S',
            cloudCoverPct: 20,
          ),
          featureIds: {loop.id},
          counts: counts,
        );
      }

      final counted = await count(DateTime.utc(2026, 8, 12), const {
        bucks: 4,
        does: 11,
        fawns: 6,
        hogs: 3,
      });
      final tonight = await count(localDate(app.now), const {
        bucks: 2,
        does: 5,
        fawns: 1,
      });
      await app.settings.setValue(
        SettingKeys.censusActiveRun,
        tonight.entry.id,
      );
      app.now = app.now.add(const Duration(seconds: 1));
      final harvested = await census.add(
        EntryFields(
          propertyId: ranch.id,
          practiceKey: harvest.practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 14),
          amount: 1,
          unit: PracticeUnit.head,
          performedBy: 'Dale',
        ),
        buck,
      );
      final bare = await app.addProperty('Pecan Bottom', county: 'Mason');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...app.overrides,
            // The real map surface over blank tiles, so features draw.
            ...mapOverrides(tiles: map.tiles, location: map.location),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      Future<void> shot(String name) => _shot(tester, name, mode);
      Future<void> open(String location) => _open(tester, location);

      // --- Home and its menus.
      await shot('01-home');
      await _scroll(tester, 600);
      await shot('02-home-scrolled');
      await _scroll(tester, 900);
      await shot('03-home-end');
      await goTo(tester, AppRoutes.home);
      await tester.tap(find.byTooltip('Year'));
      await shot('04-home-year-menu');
      await tester.tapAt(const Offset(10, 400));
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await shot('05-home-menu');
      await tester.tapAt(const Offset(10, 400));
      await _settle(tester);

      // --- Logging work.
      await open(AppRoutes.logPick);
      await shot('10-log-pick-practice');
      await open(AppRoutes.logUnplanned);
      await shot('11-log-unplanned');
      await open(AppRoutes.logPractice(brush.practiceKey, dateToday: true));
      await shot('12-log-form');
      await _scroll(tester, 650);
      await shot('13-log-form-scrolled');
      await open(AppRoutes.logPractice(spot.practiceKey, dateToday: true));
      await shot('14-log-count');
      await _scroll(tester, 650);
      await shot('15-log-count-scrolled');
      await _scroll(tester, 650);
      await shot('16-log-count-scrolled-2');
      await open(AppRoutes.logPractice(harvest.practiceKey, dateToday: true));
      await shot('17-log-harvest');
      await _scroll(tester, 650);
      await shot('18-log-harvest-scrolled');
      await open(AppRoutes.logPractice(boxes.practiceKey, dateToday: true));
      await shot('19-log-nest-boxes');

      // --- Entries.
      await goTo(tester, AppRoutes.entries);
      await shot('20-entries');
      await open(AppRoutes.entry(counted.entry.id));
      await shot('21-entry-count');
      await _scroll(tester, 650);
      await shot('22-entry-count-scrolled');
      await open(AppRoutes.entry(harvested.entry.id));
      await shot('23-entry-harvest');
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await shot('24-entry-delete-dialog');
      await open(AppRoutes.tally(tonight.entry.id));
      await shot('25-tally');

      // --- Plan and schedule.
      await open(AppRoutes.plan(ranch.id));
      await shot('30-plan');
      await _scroll(tester, 650);
      await shot('31-plan-scrolled');
      await open(AppRoutes.editPlan(ranch.id));
      await shot('32-plan-edit');
      await open(AppRoutes.schedule);
      await shot('33-agenda');
      await open(AppRoutes.chores(ranch.id));
      await shot('34-chores');
      await open(AppRoutes.newChore(ranch.id));
      await shot('35-chore-new');

      // --- Map.
      await goTo(tester, AppRoutes.map);
      await shot('40-map');
      await goTo(tester, AppRoutes.mapFeature(ranch.id, feeder.id));
      await shot('41-map-feature-sheet');
      await open(AppRoutes.editMapFeature(feeder.id));
      await shot('42-feature-form');

      // --- Properties, species, report, settings.
      await goTo(tester, AppRoutes.properties);
      await shot('50-properties');
      await open(AppRoutes.propertyDetails(ranch.id));
      await shot('51-property-details');
      await _scroll(tester, 650);
      await shot('52-property-details-scrolled');
      await _scroll(tester, 650);
      await shot('53-property-details-scrolled-2');
      await open(AppRoutes.editProperty(ranch.id));
      await shot('54-property-form');
      await open(AppRoutes.species(ranch.id));
      await shot('55-species');
      await open(AppRoutes.annualReport(ranch.id, 2026));
      await shot('60-report');
      await _scroll(tester, 650);
      await shot('61-report-scrolled');
      await _scroll(tester, 650);
      await shot('62-report-scrolled-2');
      await _scroll(tester, 20000);
      await shot('63-report-end');
      await open(AppRoutes.backup);
      await shot('70-backup');
      await open(AppRoutes.reminders);
      await shot('71-reminders');
      await open(AppRoutes.about);
      await shot('72-about');

      // --- The guided import, for a property with no plan.
      await open(AppRoutes.importPlan(bare.id));
      await shot('80-import-step-1');
      await tester.tap(find.text('Continue without a document'));
      await shot('81-import-step-2');
      await open(AppRoutes.newProperty);
      await shot('85-property-new');
    }, skip: _dir == null);
  }

  testWidgets('first run, no property', (tester) async {
    _usePhone(tester);
    final map = FeatureTestApp(now: localMoment(2026, 11, 28));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...map.app.overrides,
          ...mapOverrides(tiles: map.tiles, location: map.location),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await _shot(tester, '90-empty-home', 'light');
    await goTo(tester, AppRoutes.entries);
    await _shot(tester, '91-empty-entries', 'light');
    await goTo(tester, AppRoutes.map);
    await _shot(tester, '92-empty-map', 'light');
    await goTo(tester, AppRoutes.properties);
    await _shot(tester, '93-empty-properties', 'light');
  }, skip: _dir == null);
}
