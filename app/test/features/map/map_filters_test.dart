// S03-13: the "Filters" sheet (AC1), the bar over the map (AC2), the year
// filter read from the links (AC3), filters per property (AC4), hidden
// features and the new feature's snackbar (AC5), the legend (AC6), the
// colors (AC7) and the guidelines (AC8). With the fake surface.
// 2026-12-21 (S09-1, M4): the app bar's "Filters" and "Legend" are one
// "Layers" button on the map; "Legend" is a row in its sheet.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/symbol_finders.dart';
import '../../support/test_app.dart';
import '../../support/year_map_helpers.dart'
    show
        RefusingFilterStore,
        YearRanch,
        onlyWithWorkSwitch,
        switchShown,
        tapInSheet;
import 'add_point_test.dart' show choose, save, typeField;
import 'feature_sheet_test.dart' show tapSheetButton;

// 2026-12-21 (S09-1, M4): the filters are in "Layers", a button with its
// word in the app bar.
Finder get filtersAction => find.byKey(const ValueKey('map-layers'));
Finder get legendAction => find.byKey(const ValueKey('map-open-legend'));
Finder get filtersSheet => find.byType(MapFiltersSheet);
Finder get filterBar => find.byKey(const ValueKey('map-filter-bar'));
Finder get legendCard => find.byType(MapLegendCard);

Finder activityChip(Activity? activity) =>
    find.byKey(ValueKey('filter-activity-${activity?.name ?? 'none'}'));
Finder typeChip(MapFeatureType type) =>
    find.byKey(ValueKey('filter-type-${type.name}'));
Finder yearChip(int? year) =>
    find.byKey(ValueKey('filter-year-${year ?? 'any'}'));

Future<void> openFilters(WidgetTester tester) async {
  await tester.tap(filtersAction);
  await tester.pumpAndSettle();
}

/// Taps [chip] in the sheet, scrolled into view.
Future<void> tapChip(WidgetTester tester, Finder chip) async {
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> closeSheet(WidgetTester tester) async {
  Navigator.of(tester.element(filtersSheet)).pop();
  await tester.pumpAndSettle();
}

/// The ids the map draws.
Set<String> drawn(FeatureTestApp map) => map.surface.scene.featureIds.toSet();

/// The filter stored for [propertyId] on this phone.
Future<MapFilter> storedFilter(FeatureTestApp map, String propertyId) =>
    MapFilterStore(map.app.settings).load(propertyId);

/// "Hilltop Ranch", current, with a plan from 2025, and 12 features: 4 for
/// Supplemental food (2 feeders, 2 food plots), 3 game cameras and a
/// spotlight route (Census), a water source, a brush treatment, a gate and
/// a fence (no activity).
Future<
  (
    FeatureTestApp,
    Property,
    Map<String, StoredMapFeature>,
    List<PlannedPractice>,
  )
>
hilltop({bool plan = true}) async {
  final map = FeatureTestApp();
  final property = await map.property('Hilltop Ranch');
  var practices = <PlannedPractice>[];
  if (plan) {
    (_, practices) = await map.app.addPlan(
      property.id,
      startYear: 2025,
      practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
    );
  }
  final features = <String, StoredMapFeature>{};
  Future<void> add(
    String name,
    Geometry shape,
    MapFeatureType type,
    Activity? activity,
  ) async => features[name] = await map.add(
    property.id,
    name,
    shape,
    type: type,
    activity: activity,
  );
  final pt = PointGeometry.new;
  await add(
    'Feeder 1',
    pt(gp(30.001, -97.999)),
    MapFeatureType.feeder,
    Activity.supplementalFood,
  );
  await add(
    'Feeder 2',
    pt(gp(30.002, -97.998)),
    MapFeatureType.feeder,
    Activity.supplementalFood,
  );
  await add(
    'Plot 1',
    rectangle,
    MapFeatureType.foodPlot,
    Activity.supplementalFood,
  );
  await add(
    'Plot 2',
    AreaGeometry.ring([
      gp(30.003, -97.997),
      gp(30.003, -97.996),
      gp(30.004, -97.996),
      gp(30.004, -97.997),
    ]),
    MapFeatureType.foodPlot,
    Activity.supplementalFood,
  );
  for (var i = 1; i <= 3; i++) {
    await add(
      'Camera $i',
      pt(gp(30.005 + i / 1000, -97.995)),
      MapFeatureType.gameCamera,
      Activity.census,
    );
  }
  await add('Route', route, MapFeatureType.spotlightRoute, Activity.census);
  await add(
    'Tank',
    pt(gp(30.009, -97.991)),
    MapFeatureType.waterSource,
    Activity.supplementalWater,
  );
  await add(
    'Brush',
    AreaGeometry.ring([
      gp(30.006, -97.994),
      gp(30.006, -97.993),
      gp(30.007, -97.993),
      gp(30.007, -97.994),
    ]),
    MapFeatureType.brushTreatment,
    Activity.habitatControl,
  );
  await add('North gate', pt(gp(30.0095, -97.9905)), MapFeatureType.gate, null);
  await add(
    'Fence',
    LineGeometry([gp(30.0, -98.0), gp(30.0, -97.99)]),
    MapFeatureType.fence,
    null,
  );
  return (map, property, features, practices);
}

/// Scrolls the filter sheet, at its end, back just far enough that no chip
/// is cut by the sheet's top edge (2026-12-21, S08-1: with the 14 sp
/// floor the year note is a line taller, and the end now cuts a chip row
/// by a few dp; a cut row isn't a tap target the guideline can judge).
Future<void> uncutChips(WidgetTester tester) async {
  final sheet = find.byKey(const ValueKey('map-filters-sheet'));
  final top = tester.getRect(sheet).top;
  for (final chip in find.byType(RawChip).evaluate().toList()) {
    final rect = tester.getRect(find.byWidget(chip.widget));
    if (rect.top < top && rect.bottom > top) {
      // A jump: a drag this short is under the touch slop.
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: sheet, matching: find.byType(Scrollable)),
          )
          .position;
      position.jumpTo(position.pixels - (top - rect.top));
      await tester.pumpAndSettle();
      return;
    }
  }
}

void main() {
  group('S03-13 AC1: the "Filters" sheet', () {
    testWidgets('S03-13 AC1: activities with their colors then "No '
        'activity", types under Points, Lines and Areas with their icons, '
        'the years, the helper and "Show everything"; all selected', (
      tester,
    ) async {
      final (map, _, _, _) = await hilltop();
      await map.pump(tester);
      await openMapTab(tester);
      await openFilters(tester);

      expect(filtersSheet, findsOneWidget);
      // In the sheet: "Layers" is the app bar's button's word too (S09-1).
      expect(
        find.descendant(
          of: filtersSheet,
          matching: find.text(MapFilterTexts.title),
        ),
        findsOneWidget,
      );
      for (final heading in [
        MapFilterTexts.activities,
        MapFilterTexts.featureTypes,
        MapFilterTexts.points,
        MapFilterTexts.lines,
        MapFilterTexts.areas,
        MapFilterTexts.year,
      ]) {
        expect(find.text(heading), findsOneWidget, reason: heading);
      }

      // Activities in their order, then "No activity", each selected.
      final activityChips = tester
          .widgetList<FilterChip>(find.byType(FilterChip))
          .where(
            (c) => (c.key! as ValueKey<String>).value.startsWith(
              'filter-activity-',
            ),
          )
          .toList();
      expect(
        [for (final c in activityChips) (c.key! as ValueKey<String>).value],
        [
          for (final a in Activity.values) 'filter-activity-${a.name}',
          'filter-activity-none',
        ],
      );
      for (final activity in [...Activity.values, null]) {
        final chip = activityChip(activity);
        expect(tester.widget<FilterChip>(chip).selected, isTrue);
        expect(
          find.descendant(
            of: chip,
            matching: find.textContaining(
              activity?.label ?? 'No activity',
              findRichText: true,
            ),
          ),
          findsOneWidget,
        );
        final swatch = tester.widget<ActivitySwatch>(
          find.descendant(of: chip, matching: find.byType(ActivitySwatch)),
        );
        expect(swatch.activity, activity);
      }

      // Types under their kind's heading, "Other line" among the lines.
      for (final type in MapFeatureType.values) {
        final chip = typeChip(type);
        await tester.ensureVisible(chip);
        expect(tester.widget<FilterChip>(chip).selected, isTrue);
        expect(
          // S04-6 AC6: the type's picture; an "Other" type shows the "No
          // activity" pin (Q173).
          find.descendant(
            of: chip,
            matching: findDefaultPicture(featureSymbol(type, null)),
          ),
          findsOneWidget,
        );
        final heading = switch (type.kind) {
          GeometryKind.point => MapFilterTexts.points,
          GeometryKind.line => MapFilterTexts.lines,
          GeometryKind.area => MapFilterTexts.areas,
        };
        final next = switch (type.kind) {
          GeometryKind.point => MapFilterTexts.lines,
          GeometryKind.line => MapFilterTexts.areas,
          GeometryKind.area => MapFilterTexts.year,
        };
        final y = tester.getCenter(chip).dy;
        expect(y, greaterThan(tester.getCenter(find.text(heading)).dy));
        expect(y, lessThan(tester.getCenter(find.text(next)).dy));
      }
      expect(
        find.descendant(
          of: typeChip(MapFeatureType.otherLine),
          matching: find.textContaining('Other line', findRichText: true),
        ),
        findsOneWidget,
      );

      // "Any year", then the plan's years, newest first.
      await tester.ensureVisible(yearChip(null));
      final years = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .map((c) => (c.key! as ValueKey<String>).value)
          .toList();
      expect(years, [
        'filter-year-any',
        'filter-year-2026',
        'filter-year-2025',
      ]);
      expect(tester.widget<ChoiceChip>(yearChip(null)).selected, isTrue);
      expect(find.text(MapFilterTexts.anyYear), findsOneWidget);
      expect(find.text(MapFilterTexts.yearHelper), findsOneWidget);
      await tester.ensureVisible(find.text(MapFilterTexts.showEverything));
      expect(
        find.widgetWithText(OutlinedButton, MapFilterTexts.showEverything),
        findsOneWidget,
      );
    });

    testWidgets('S03-13 AC1: with no plan, only the current year', (
      tester,
    ) async {
      final (map, _, _, _) = await hilltop(plan: false);
      await map.pump(tester);
      await openMapTab(tester);
      await openFilters(tester);
      await tester.ensureVisible(yearChip(null));
      final years = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .map((c) => (c.key! as ValueKey<String>).value)
          .toList();
      expect(years, ['filter-year-any', 'filter-year-2026']);
    });

    testWidgets('S03-13 AC1: each change applies to the map at once, and '
        '"Show everything" resets them', (tester) async {
      final (map, property, features, _) = await hilltop();
      await map.pump(tester);
      await openMapTab(tester);
      final all = {for (final f in features.values) f.info.id};
      expect(drawn(map), all);
      await openFilters(tester);

      await tapChip(tester, activityChip(Activity.census));
      expect(
        tester.widget<FilterChip>(activityChip(Activity.census)).selected,
        isFalse,
      );
      expect(
        drawn(map),
        all.difference({
          for (final n in ['Camera 1', 'Camera 2', 'Camera 3', 'Route'])
            features[n]!.info.id,
        }),
      );
      await tapChip(tester, activityChip(null));
      expect(drawn(map).contains(features['North gate']!.info.id), isFalse);
      await tapChip(tester, typeChip(MapFeatureType.foodPlot));
      expect(drawn(map).contains(features['Plot 1']!.info.id), isFalse);
      expect(drawn(map).contains(features['Feeder 1']!.info.id), isTrue);
      await tapChip(tester, yearChip(2026));
      expect(drawn(map), isEmpty);
      expect(
        await storedFilter(map, property.id),
        MapFilter(
          hiddenActivities: [Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.foodPlot],
          year: 2026,
        ),
      );

      await tapChip(
        tester,
        find.widgetWithText(OutlinedButton, MapFilterTexts.showEverything),
      );
      expect(drawn(map), all);
      expect(await storedFilter(map, property.id), MapFilter.none());
      for (final activity in [...Activity.values, null]) {
        expect(
          tester.widget<FilterChip>(activityChip(activity)).selected,
          isTrue,
        );
      }
      expect(tester.widget<ChoiceChip>(yearChip(null)).selected, isTrue);
    });
  });

  group('S03-13 AC2: the bar over the map', () {
    testWidgets('S03-13 AC2: with Supplemental food deselected, its food '
        'plots and feeders leave the map, the others stay, and the bar says '
        '"Showing 8 of 12 features"; "Clear" shows everything and the bar '
        'goes', (tester) async {
      final (map, property, features, _) = await hilltop();
      await map.pump(tester);
      await openMapTab(tester);
      expect(filterBar, findsNothing);

      await openFilters(tester);
      await tapChip(tester, activityChip(Activity.supplementalFood));
      await closeSheet(tester);

      final food = {
        for (final n in ['Feeder 1', 'Feeder 2', 'Plot 1', 'Plot 2'])
          features[n]!.info.id,
      };
      expect(drawn(map).intersection(food), isEmpty);
      expect(drawn(map), hasLength(8));
      expect(filterBar, findsOneWidget);
      expect(
        find.descendant(
          of: filterBar,
          matching: find.text('Showing 8 of 12 features'),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: filterBar, matching: find.text('Clear')),
      );
      await tester.pumpAndSettle();
      expect(filterBar, findsNothing);
      expect(drawn(map), hasLength(12));
      expect(await storedFilter(map, property.id), MapFilter.none());
    });

    testWidgets('S03-13 AC2: a filter that hides none of this property\'s '
        'features shows no bar', (tester) async {
      final (map, property, _, _) = await hilltop();
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.predatorControl]),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), hasLength(12));
      expect(filterBar, findsNothing);
    });
  });

  group('S03-13 AC3: the year filter', () {
    testWidgets('S03-13 AC3: with 2026, a feeder whose only entry is from '
        '2025 is hidden; work logged on it for 2026 through "Log work here" '
        'shows it without reopening the tab', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      final (_, practices) = await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
      );
      final feeder = await map.feeder(
        property.id,
        'Feeder 1',
        practiceKey: practices.first.practiceKey,
      );
      final old = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(old.id, [feeder.info.id]);
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {feeder.info.id});

      await openFilters(tester);
      await tapChip(tester, yearChip(2026));
      await closeSheet(tester);
      expect(drawn(map), isEmpty);

      // The hidden feeder's sheet, from its 2025 entry (S03-10 AC9).
      await pushTo(tester, AppRoutes.entry(old.id));
      await tester.tap(find.text('Location on map: Feeder 1'));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
      expect(drawn(map), isEmpty);
      await tapSheetButton(tester, 'Log work here');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
      expect(drawn(map), {feeder.info.id});
      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(MapScreen), findsOneWidget);
      expect(drawn(map), {feeder.info.id});
      expect(filterBar, findsNothing);
    });

    testWidgets('S03-13 AC3: one 2026 entry linked to Feeder 1 and Feeder 2 '
        '(O9) shows both; unlinking Feeder 2 hides it; a gate with no '
        'activity and a 2026 entry shows with "No activity" selected', (
      tester,
    ) async {
      final (map, property, features, practices) = await hilltop();
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 3, 1),
      );
      final f1 = features['Feeder 1']!.info.id;
      final f2 = features['Feeder 2']!.info.id;
      final gate = features['North gate']!.info.id;
      await map.links.setFeatures(entry.id, [f1, f2, gate]);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2026));
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {f1, f2, gate});

      // S03-10 AC8's picker writes the links through the same repository.
      await map.links.setFeatures(entry.id, [f1, gate]);
      await tester.pumpAndSettle();
      expect(drawn(map), {f1, gate});

      await openFilters(tester);
      await tapChip(tester, activityChip(null));
      expect(drawn(map), {f1});
      await tapChip(tester, activityChip(null));
      expect(drawn(map), {f1, gate});
    });
  });

  group('S03-13 AC4: filters per property', () {
    testWidgets('S03-13 AC4: another property shows its own filters (the '
        'default at first); switching back, or restarting the app, restores '
        "Hilltop Ranch's", (tester) async {
      final (map, hilltopRanch, _, _) = await hilltop();
      final other = await map.app.addProperty('Bar Q');
      await map.feeder(other.id, 'Feeder 9', at: gp(26.30, -98.16));
      await map.pump(tester);
      await openMapTab(tester);
      await openFilters(tester);
      await tapChip(tester, activityChip(Activity.census));
      await closeSheet(tester);
      expect(drawn(map), hasLength(8));

      await map.app.setLastProperty(other.id);
      await tester.pumpAndSettle();
      expect(find.text('Bar Q'), findsWidgets);
      expect(drawn(map), hasLength(1));
      expect(filterBar, findsNothing);
      await openFilters(tester);
      expect(
        tester.widget<FilterChip>(activityChip(Activity.census)).selected,
        isTrue,
      );
      await closeSheet(tester);

      await map.app.setLastProperty(hilltopRanch.id);
      await tester.pumpAndSettle();
      expect(drawn(map), hasLength(8));
      expect(find.text('Showing 8 of 12 features'), findsOneWidget);

      // Restarted.
      await tester.pumpWidget(const SizedBox());
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), hasLength(8));
      await openFilters(tester);
      expect(
        tester.widget<FilterChip>(activityChip(Activity.census)).selected,
        isFalse,
      );
    });
  });

  group('S03-13 AC5: hidden features', () {
    testWidgets("S03-13 AC5: a hidden feature can't be tapped, and the "
        "camera's target counts only the visible ones", (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      final feeder = await map.feeder(
        property.id,
        'Feeder 1',
        at: gp(30.75, -98.68),
      );
      final camera = await map.add(
        property.id,
        'Camera 1',
        PointGeometry(gp(26.30, -98.16)),
        type: MapFeatureType.gameCamera,
        activity: Activity.census,
      );
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(hiddenActivities: [Activity.census]));
      await map.pump(tester);
      await openMapTab(tester);
      // Fitted to the feeder alone, as one point.
      expect(map.surface.camera!.moves, [CenterOn(gp(30.75, -98.68), 17)]);
      expect(drawn(map), {feeder.info.id});

      // Not in the scene, so the surface has nothing of it to tap: it
      // reports taps only on what it draws (S03-8 AC3).
      expect(map.surface.scene.points.map((p) => p.featureId), [
        feeder.info.id,
      ]);
      expect(drawn(map).contains(camera.info.id), isFalse);
      map.surface.tapFeature(feeder.info.id);
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
    });

    testWidgets('S03-13 AC5: a feature saved while the filters hide it: '
        '"Feeder 4 added. Your filters hide it." with "Show", which shows its '
        'activity and type again', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      for (var i = 1; i <= 3; i++) {
        await map.feeder(
          property.id,
          'Feeder $i',
          at: gp(30.75 + i / 1000, -98.68),
        );
      }
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      map.surface.longPress(gp(30.76, -98.67));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(
        find.text('Feeder 4 added. Your filters hide it.'),
        findsOneWidget,
      );
      expect(drawn(map), isEmpty);

      await tester.tap(find.widgetWithText(SnackBarAction, 'Show'));
      await tester.pumpAndSettle();
      expect(drawn(map), hasLength(4));
      expect(
        await storedFilter(map, property.id),
        MapFilter(
          hiddenActivities: [Activity.census],
          hiddenTypes: [MapFeatureType.gate],
        ),
      );
    });

    testWidgets('S03-13 AC5: a feature the filters show says only "Feeder 4 '
        'added"', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await map.feeder(property.id, 'Feeder 3');
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(hiddenActivities: [Activity.census]));
      await map.pump(tester);
      await openMapTab(tester);
      map.surface.longPress(gp(30.76, -98.67));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      expect(find.text('Feeder 4 added'), findsOneWidget);
      expect(find.widgetWithText(SnackBarAction, 'Show'), findsNothing);
    });
  });

  group('S03-13 AC6: the legend', () {
    testWidgets('S03-13 AC6: each activity on show with its color, "No '
        'activity" in gray, each point type on show with its icon, and '
        '"Property boundary" with a dashed line; "Close legend" closes it', (
      tester,
    ) async {
      final (map, property, _, _) = await hilltop();
      await map.app.properties.setBoundary(property.id, rectangle);
      await map.pump(tester);
      await openMapTab(tester);
      expect(legendCard, findsNothing);
      await openLegendFromLayers(tester);
      await tester.pumpAndSettle();
      expect(legendCard, findsOneWidget);

      List<String> keys() => [
        for (final element
            in find
                .descendant(
                  of: legendCard,
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w.key is ValueKey<String> &&
                        (w.key! as ValueKey<String>).value.startsWith(
                          'legend-',
                        ),
                  ),
                )
                .evaluate())
          (element.widget.key! as ValueKey<String>).value,
      ];
      expect(keys(), [
        'legend-activity-habitatControl',
        'legend-activity-supplementalWater',
        'legend-activity-supplementalFood',
        'legend-activity-census',
        'legend-no-activity',
        'legend-type-feeder',
        'legend-type-waterSource',
        'legend-type-gameCamera',
        'legend-type-gate',
        'legend-boundary',
      ]);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('legend-type-gate')),
          // S04-6 AC6: the gate's picture.
          matching: findDefaultPicture(MapSymbol.gate),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('legend-boundary')),
          matching: find.byType(BoundarySwatch),
        ),
        findsOneWidget,
      );
      expect(find.text('Property boundary'), findsOneWidget);
      expect(find.text('Census counts'), findsOneWidget);

      // The filters change what it lists.
      await openFilters(tester);
      await tapChip(tester, activityChip(Activity.census));
      await tapChip(tester, activityChip(null));
      await closeSheet(tester);
      expect(keys(), [
        'legend-activity-habitatControl',
        'legend-activity-supplementalWater',
        'legend-activity-supplementalFood',
        'legend-type-feeder',
        'legend-type-waterSource',
        'legend-boundary',
      ]);

      await tester.tap(find.widgetWithText(TextButton, LegendTexts.close));
      await tester.pumpAndSettle();
      expect(legendCard, findsNothing);
    });

    testWidgets('S03-13 AC6: with nothing on show, "Nothing to show. Change '
        'your filters to see features."', (tester) async {
      final (map, property, _, _) = await hilltop();
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2024));
      await map.pump(tester);
      await openMapTab(tester);
      await openLegendFromLayers(tester);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: legendCard,
          matching: find.text(
            'Nothing to show. Change your filters to see features.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: legendCard, matching: find.text(LegendTexts.close)),
        findsOneWidget,
      );
    });
  });

  group('S03-13 AC7: the colors', () {
    testWidgets('S03-13 AC7: the chips and the legend take each activity\'s '
        'color, and the gray for none, from activityColor, as the map '
        'does', (tester) async {
      final (map, _, _, _) = await hilltop();
      await map.pump(tester);
      await openMapTab(tester);
      await openLegendFromLayers(tester);
      await tester.pumpAndSettle();
      for (final swatch in tester.widgetList<ActivitySwatch>(
        find.descendant(of: legendCard, matching: find.byType(ActivitySwatch)),
      )) {
        expect(swatch.color, Color(activityColor(swatch.activity)));
        final box =
            tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byWidget(swatch),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration;
        expect(box.color, Color(activityColor(swatch.activity)));
      }
      // The map's points use the same numbers.
      for (final point in map.surface.scene.points) {
        expect([
          ...Activity.values.map(activityColor),
          noActivityColor,
        ], contains(point.color));
      }

      await openFilters(tester);
      for (final activity in [...Activity.values, null]) {
        final swatch = tester.widget<ActivitySwatch>(
          find.descendant(
            of: activityChip(activity),
            matching: find.byType(ActivitySwatch),
          ),
        );
        final box =
            tester
                    .widget<Container>(
                      find
                          .descendant(
                            of: activityChip(activity),
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration;
        expect(swatch.activity, activity);
        expect(box.color, Color(activityColor(activity)));
      }
      expect(
        tester
            .widget<Container>(
              find
                  .descendant(
                    of: activityChip(null),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration,
        isA<BoxDecoration>().having(
          (d) => d.color,
          'color',
          const Color(noActivityColor),
        ),
      );
    });
  });

  group('S03-13 AC8: guidelines', () {
    for (final brightness in Brightness.values) {
      testWidgets('S03-13 AC1 AC8: on a 320 dp phone at 2.0x text '
          '(${brightness.name}), the sheet fits: nothing overflows, every '
          'chip is whole and reachable, and "Show everything" works', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568) * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final (map, property, _, _) = await hilltop();
        await MapFilterStore(map.app.settings)
            .save(property.id, MapFilter(hiddenActivities: [Activity.census]));
        await map.pump(tester);
        await openMapTab(tester);
        await openFilters(tester);
        expect(tester.takeException(), isNull);
        for (final chip in [
          for (final a in [...Activity.values, null]) activityChip(a),
          for (final t in MapFeatureType.values) typeChip(t),
          yearChip(null),
          yearChip(2026),
          yearChip(2025),
        ]) {
          await tester.ensureVisible(chip);
          await tester.pumpAndSettle();
          final rect = tester.getRect(chip);
          expect(rect.left, greaterThanOrEqualTo(0), reason: '$chip');
          expect(rect.right, lessThanOrEqualTo(320), reason: '$chip');
          expect(rect.height, greaterThanOrEqualTo(48), reason: '$chip');
        }
        final everything = find.widgetWithText(
          OutlinedButton,
          MapFilterTexts.showEverything,
        );
        await tapChip(tester, everything);
        expect(await storedFilter(map, property.id), MapFilter.none());
        expect(tester.takeException(), isNull);
      });

      testWidgets('S03-13 AC2 AC6: on a 320 dp phone at 2.0x text '
          '(${brightness.name}), "Close legend" and "Clear" are whole and '
          'work', (tester) async {
        tester.view.physicalSize = const Size(320, 568) * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final (map, property, _, _) = await hilltop();
        await map.app.properties.setBoundary(property.id, rectangle);
        await MapFilterStore(map.app.settings)
            .save(property.id, MapFilter(hiddenActivities: [Activity.census]));
        await map.pump(tester);
        await openMapTab(tester);
        await openLegendFromLayers(tester);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final close = find.widgetWithText(TextButton, LegendTexts.close);
        final rect = tester.getRect(close);
        expect(rect.height, greaterThanOrEqualTo(48));
        await tester.tap(close);
        await tester.pumpAndSettle();
        expect(legendCard, findsNothing);
        await tester.tap(
          find.descendant(of: filterBar, matching: find.text('Clear')),
        );
        await tester.pumpAndSettle();
        expect(filterBar, findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('S03-13 AC8: the sheet passes the tap-target and contrast '
          'guidelines (${brightness.name})', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final handle = tester.ensureSemantics();
        final (map, property, _, _) = await hilltop();
        await MapFilterStore(map.app.settings).save(
          property.id,
          MapFilter(hiddenActivities: [Activity.census], year: 2025),
        );
        await map.pump(tester);
        await openMapTab(tester);
        await openFilters(tester);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.drag(
          find.byKey(const ValueKey('map-filters-sheet')),
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        await uncutChips(tester);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });

      testWidgets('S03-13 AC8: the legend and the filter bar pass the '
          'tap-target and contrast guidelines (${brightness.name})', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final handle = tester.ensureSemantics();
        final (map, property, _, _) = await hilltop();
        await map.app.properties.setBoundary(property.id, rectangle);
        await MapFilterStore(map.app.settings)
            .save(property.id, MapFilter(hiddenActivities: [Activity.census]));
        await map.pump(tester);
        await openMapTab(tester);
        await openLegendFromLayers(tester);
        await tester.pumpAndSettle();
        expect(legendCard, findsOneWidget);
        expect(filterBar, findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });

  group('S05-3 AC2: "Only features with work logged" under "Year"', () {
    testWidgets('S05-3 AC2: the helper reads "Shows where things were that '
        'year."; the switch is on by default, and disabled with "Any year"', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await openFilters(tester);
      await tester.ensureVisible(onlyWithWorkSwitch);
      expect(find.text('Shows where things were that year.'), findsOneWidget);
      expect(
        find.text('Shows only features with work logged that year.'),
        findsNothing,
      );
      expect(
        find.descendant(
          of: onlyWithWorkSwitch,
          matching: find.text('Only features with work logged'),
        ),
        findsOneWidget,
      );
      expect(switchShown(tester).value, isTrue);
      expect(switchShown(tester).onChanged, isNull);
      // A tap on the disabled row changes nothing.
      await tester.tap(onlyWithWorkSwitch);
      await tester.pumpAndSettle();
      expect(await ranch.storedFilter(), MapFilter.none());

      await tapInSheet(tester, yearChip(2025));
      expect(switchShown(tester).onChanged, isNotNull);
    });

    testWidgets('S05-3 AC2: with "Any year" the switch shows its saved '
        'value, which is kept when a year is chosen and when "Any year" is '
        'chosen again', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(onlyWithWork: false));
      await ranch.open(tester);
      await openFilters(tester);
      await tester.ensureVisible(onlyWithWorkSwitch);
      expect(switchShown(tester).value, isFalse);
      expect(switchShown(tester).onChanged, isNull);

      await tapInSheet(tester, yearChip(2023));
      expect(switchShown(tester).value, isFalse);
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});

      await tapInSheet(tester, yearChip(null));
      expect(switchShown(tester).value, isFalse);
      expect(await ranch.storedFilter(), MapFilter(onlyWithWork: false));
    });

    testWidgets('S05-3 AC2: a tap on the row\'s text turns the switch, and '
        '"Show everything" turns it back on', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      await openFilters(tester);
      await tapInSheet(tester, find.text('Only features with work logged'));
      expect(switchShown(tester).value, isFalse);
      expect(
        await ranch.storedFilter(),
        MapFilter(year: 2023, onlyWithWork: false),
      );
      await tapInSheet(
        tester,
        find.widgetWithText(OutlinedButton, MapFilterTexts.showEverything),
      );
      expect(await ranch.storedFilter(), MapFilter.none());
      await tester.ensureVisible(onlyWithWorkSwitch);
      expect(switchShown(tester).value, isTrue);
    });

    testWidgets('S05-3 AC2 (S04-34 AC6): a switch that can\'t be saved says '
        'so, and the switch and the map stay as they were', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023));
      final store = RefusingFilterStore(ranch.map.app.settings);
      await ranch.open(tester, store: store);
      expect(ranch.drawn, {ranch.f1});
      await openFilters(tester);
      store.refuse = true;
      await tapInSheet(tester, onlyWithWorkSwitch);
      expect(
        find.descendant(
          of: filtersSheet,
          matching: find.text(photoChangeFailedMessage),
        ),
        findsOneWidget,
      );
      expect(switchShown(tester).value, isTrue);
      expect(await ranch.storedFilter(), MapFilter(year: 2023));
      expect(ranch.drawn, {ranch.f1});
    });

    testWidgets('S05-3 AC2: the switch row passes the tap-target and '
        'contrast guidelines, on and off', (tester) async {
      final handle = tester.ensureSemantics();
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      await openFilters(tester);
      // The switch scrolled into view (2026-12-21, S09-1: the legend, the
      // zoom buttons and saved imagery follow it in "Layers", so it is no
      // longer at the sheet's end).
      await tester.ensureVisible(onlyWithWorkSwitch);
      await tester.pumpAndSettle();
      await uncutChips(tester);
      expect(
        tester.getSize(onlyWithWorkSwitch).height,
        greaterThanOrEqualTo(48),
      );
      for (final on in [true, false]) {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        expect(
          tester.getSemantics(onlyWithWorkSwitch),
          matchesSemantics(
            label: 'Only features with work logged',
            hasToggledState: true,
            isToggled: on,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
        if (on) {
          await tester.tap(onlyWithWorkSwitch);
          await tester.pumpAndSettle();
        }
      }
      handle.dispose();
    });
  });
}
