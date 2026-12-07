// S04-31: "Show" brings a hidden feature back. After adding a feature the
// filters hide, "Show" also sets "Any year" (AC1; QA's Q121 test in
// `map_filters_round13a_qa_test.dart` changed with it), and without a year
// it does as before (AC2). A hidden feature opened from an entry's
// "Location on map" says "Your filters hide this feature." with "Show"
// (AC3). With the fake surface. S05-3 AC8 (2026-12-06): for a feature
// that was there in the year with no work logged in it, "Show" now turns
// "Only features with work logged" off and keeps the year; those tests
// changed with a dated note. S05-25 AC1 (2026-12-06): the store's tests of
// "Show" (S04-31 AC4, S04-38 AC3) moved here, against `showHiddenFeature`.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_data.dart'
    show entryYearsByFeatureProvider, showHiddenFeature;

import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import '../../support/widget_ref_scope.dart';
import 'add_point_test.dart' show choose, save, typeField;
import 'feature_sheet_test.dart' show inSheet, openFeature, ranch, sheet;
import 'map_filters_test.dart' show drawn, filterBar, storedFilter;
import 'map_overlays_layout_test.dart' show useLargeText;

Finder get hiddenLine => find.byKey(const ValueKey('feature-sheet-hidden'));

Finder get hiddenShow => find.descendant(
  of: hiddenLine,
  matching: find.widgetWithText(TextButton, MapFilterTexts.show),
);

Finder get snackShow =>
    find.widgetWithText(SnackBarAction, MapFilterTexts.show);

/// The feature drawn selected, or null.
String? selectedPoint(FeatureTestApp map) {
  for (final point in map.surface.scene.points) {
    if (point.selected) return point.featureId;
  }
  return null;
}

/// A long-press on the map, then the feature form saved as a feeder.
Future<void> addFeeder(WidgetTester tester, FeatureTestApp map) async {
  map.surface.longPress(gp(30.76, -98.67));
  await tester.pumpAndSettle();
  await choose(tester, typeField, 'Feeder');
  await save(tester);
}

/// Opens the Entry screen of [entryId] and taps "Location on map: [name]".
Future<void> openFromEntry(
  WidgetTester tester,
  String entryId,
  String name,
) async {
  await pushTo(tester, AppRoutes.entry(entryId));
  await tester.tap(find.text('Location on map: $name'));
  await tester.pumpAndSettle();
}

void main() {
  group('S04-31 AC1: "Show" with a year set', () {
    // S05-3 AC8 (2026-12-06): Feeder 4 is on the 2026 map with no work
    // logged in it, so "Show" turns "Only features with work logged" off
    // and keeps 2026 (design 6.3's table), where S04-31 set "Any year".
    testWidgets('S04-31 AC1, S05-3 AC8: "Feeder 4 added. Your filters hide '
        'it." with a year, an activity and a type set: "Show" shows the '
        'activity and type again and turns "Only features with work logged" '
        'off, keeping the year, and the feature shows on the map', (
      tester,
    ) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      final before = <String>{
        for (var i = 1; i <= 3; i++)
          (await map.feeder(
            property.id,
            'Feeder $i',
            at: gp(30.75 + i / 1000, -98.68),
          )).id,
      };
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
          year: 2026,
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await addFeeder(tester, map);
      expect(
        find.text('Feeder 4 added. Your filters hide it.'),
        findsOneWidget,
      );
      expect(drawn(map), isEmpty);
      await tester.tap(snackShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(
          hiddenActivities: [Activity.census],
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
          onlyWithWork: false,
        ),
      );
      // Feeder 4 shows, and so do the others: nothing else hides them.
      expect(drawn(map), hasLength(4));
      expect(drawn(map).containsAll(before), isTrue);
      expect(filterBar, findsNothing);
    });

    // S05-3 (2026-12-06): a past year's map can't be added to until S05-11
    // (S05-3 AC7), so the feeder is added under the current year, 2026, in
    // place of 2025; it is on that map with no work logged, so "Show" turns
    // "Only features with work logged" off and keeps the year (AC8), where
    // S04-31 set "Any year". Comment changed on 2026-12-07 by S05-27 (S05-11's
    // handoff): since S05-11 a past year's map can be added to too, with
    // its own form and box; this test still adds under 2026, which checks
    // what it did.
    testWidgets('S04-31 AC1, S05-3 AC8: with only a year set, "Show" turns '
        '"Only features with work logged" off, keeps the year, and the new '
        'feature shows', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2026));
      await map.pump(tester);
      await openMapTab(tester);

      await addFeeder(tester, map);
      expect(
        find.text('Feeder 1 added. Your filters hide it.'),
        findsOneWidget,
      );
      expect(drawn(map), isEmpty);
      await tester.tap(snackShow);
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(year: 2026, onlyWithWork: false),
      );
      expect(drawn(map), hasLength(1));
    });
  });

  group('S04-31 AC2: "Show" with no year set', () {
    testWidgets('S04-31 AC2: "Show" shows the activity and type again, '
        'keeps what else is hidden, and the year stays "Any year"', (
      tester,
    ) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);

      await addFeeder(tester, map);
      expect(
        find.text('Feeder 1 added. Your filters hide it.'),
        findsOneWidget,
      );
      await tester.tap(snackShow);
      await tester.pumpAndSettle();
      final stored = await storedFilter(map, property.id);
      expect(
        stored,
        MapFilter(
          hiddenActivities: [Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gate],
        ),
      );
      expect(stored.year, isNull);
      expect(drawn(map), hasLength(1));
    });
  });

  group('S04-31 AC3: a hidden feature opened from an entry', () {
    // S05-3 AC8 (2026-12-06): Feeder 1 is on the 2026 map with work
    // logged only in 2025, so "Show" turns "Only features with work
    // logged" off and keeps 2026 (design 6.3's table), where S04-31 set
    // "Any year".
    testWidgets('S04-31 AC3, S05-3 AC8: hidden by the year and its '
        'activity, its sheet says "Your filters hide this feature." with '
        '"Show"; "Show" puts it on the map, selected, with its sheet still '
        'open', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 1',
        at: gp(30.76, -98.66),
      );
      final gate = await map.add(
        property.id,
        'North gate',
        PointGeometry(gp(30.70, -98.60)),
        type: MapFeatureType.gate,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
        ),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), isEmpty);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Feeder 1')), findsOneWidget);
      expect(
        inSheet(find.text('Your filters hide this feature.')),
        findsOneWidget,
      );
      expect(hiddenShow, findsOneWidget);
      expect(drawn(map), isEmpty);

      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      // The feature shows, drawn selected, with its sheet still open, and
      // the line has gone.
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Feeder 1')), findsOneWidget);
      expect(hiddenLine, findsNothing);
      expect(drawn(map), {feeder.id});
      expect(selectedPoint(map), feeder.id);
      // As AC1's: the activity and type, and the switch off with the year
      // kept (S05-3 AC8); the rest kept.
      expect(
        await storedFilter(map, property.id),
        MapFilter(
          hiddenActivities: [Activity.census],
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
          onlyWithWork: false,
        ),
      );
      expect(drawn(map).contains(gate.id), isFalse);

      // Closed: it stays on the map, no longer selected.
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(drawn(map), {feeder.id});
      expect(selectedPoint(map), isNull);
    });

    testWidgets('S04-31 AC3: hidden by its type only, with no year: "Show" '
        'shows the type again', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(hiddenTypes: [MapFeatureType.feeder]));
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(hiddenLine, findsNothing);
      expect(sheet, findsOneWidget);
      expect(drawn(map), {feeder.id});
      expect(selectedPoint(map), feeder.id);
      expect(await storedFilter(map, property.id), MapFilter.none());
    });

    testWidgets('S04-31 AC3: a feature the filters don\'t hide has no such '
        'line, opened from an entry or tapped on the map', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      // A filter that hides something else, and the entry's year.
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.census], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {feeder.id});

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(sheet, findsOneWidget);
      expect(hiddenLine, findsNothing);
      expect(find.text('Your filters hide this feature.'), findsNothing);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await openFeature(tester, map, feeder.id);
      expect(sheet, findsOneWidget);
      expect(hiddenLine, findsNothing);
    });

    testWidgets("S04-31 AC3: a shape this version can't read isn't hidden by "
        'the filters, so its sheet has no such line (D16)', (tester) async {
      final (map, property, practices) = await ranch();
      await map.raw(
        'f-odd',
        property.id,
        type: 'foodPlot',
        geometry: collectionGeoJson,
        name: 'Odd plot',
        activity: 'supplementalFood',
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, ['f-odd']);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Odd plot');
      expect(sheet, findsOneWidget);
      expect(
        inSheet(find.text('Shape can\'t be shown in this version')),
        findsOneWidget,
      );
      expect(hiddenLine, findsNothing);
    });

    testWidgets('S04-31 AC3: logging work on a feature hidden by the year '
        'puts it on the map, and the line goes', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 1',
        practiceKey: practices.first.practiceKey,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2026));
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(hiddenLine, findsOneWidget);
      await map.app
          .logWork(
            propertyId: property.id,
            practice: practices.first,
            date: DateTime.utc(2026, 6, 1),
          )
          .then((e) => map.links.setFeatures(e.id, [feeder.id]));
      await tester.pumpAndSettle();
      expect(hiddenLine, findsNothing);
      expect(drawn(map), {feeder.id});
      // The year was kept: only "Show" changes the filters.
      expect(await storedFilter(map, property.id), MapFilter(year: 2026));
    });

    for (final brightness in Brightness.values) {
      testWidgets('S04-31 AC3: the line and "Show" pass the guidelines '
          '(${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (map, property, practices) = await ranch();
        final feeder = await map.feeder(property.id, 'Feeder 1');
        final entry = await map.app.logWork(
          propertyId: property.id,
          practice: practices.first,
          date: DateTime.utc(2025, 6, 1),
        );
        await map.links.setFeatures(entry.id, [feeder.id]);
        await MapFilterStore(map.app.settings)
            .save(property.id, MapFilter(year: 2026));
        await map.pump(tester);
        await openMapTab(tester);

        await openFromEntry(tester, entry.id, 'Feeder 1');
        expect(hiddenLine, findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }

    testWidgets('S04-31 AC3: at 2.0x on a 320 x 568 phone, the line and '
        '"Show" are whole, "Show" is at least 48 dp and works', (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 6, 1),
      );
      await map.links.setFeatures(entry.id, [feeder.id]);
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);

      await openFromEntry(tester, entry.id, 'Feeder 1');
      expect(tester.takeException(), isNull);
      final screen = tester.getRect(find.byType(FeatureSheet));
      final show = tester.getRect(hiddenShow);
      expect(show.height, greaterThanOrEqualTo(48));
      expect(show.width, greaterThanOrEqualTo(48));
      expect(screen.contains(show.topLeft), isTrue);
      expect(screen.contains(show.bottomRight), isTrue);
      final text = tester.getRect(
        find.descendant(
          of: hiddenLine,
          matching: find.text(MapFilterTexts.hidesFeature),
        ),
      );
      expect(screen.contains(text.topLeft), isTrue);
      expect(screen.contains(text.bottomRight), isTrue);
      expect(text.right, lessThanOrEqualTo(show.left));

      await tester.tap(hiddenShow);
      await tester.pumpAndSettle();
      expect(hiddenLine, findsNothing);
      expect(drawn(map), {feeder.id});
      expect(selectedPoint(map), feeder.id);
    });
  });

  // S05-25 AC1 (2026-12-06): `MapFilterStore.showFeature` had no caller
  // since S05-3 and still applied S04-38's rule, so it went. Its tests,
  // `map_filter_store_test.dart`'s S04-31 AC4 (three) and
  // `map_filter_store_show_year_test.dart`'s S04-38 AC3 (three, the whole
  // file), are rewritten here against `showHiddenFeature`, which applies
  // design 6.3's rule (`showingInView`): no test of `showHiddenFeature` or
  // `showingInView` had their arrangement (the filter saved at the tap,
  // another property's filter, the stored text). Each keeps its
  // arrangement and assertions; where the feeder, on the 2026 map, has no
  // work in 2026, it now expects 2026 kept and "Only features with work
  // logged" off (S05-3 AC8), where S04-38 set "Any year".
  group('S04-31 AC4, S04-38 AC3: showHiddenFeature saves the changed '
      'filter', () {
    const propertyId = 'property-a';
    final feeder = MapFeatureInfo(
      id: 'feeder-1',
      type: MapFeatureType.feeder,
      name: 'Feeder 1',
      activity: Activity.supplementalFood,
      geometry: PointGeometry(gp(30.75, -98.68)),
    );

    /// A scope on today, Nov 28, 2026, whose years of work are [years],
    /// loaded as the map loads them; the app, its store and the ref.
    Future<(TestApp, MapFilterStore, WidgetRef)> scope(
      WidgetTester tester, {
      Map<String, Set<int>> years = const {},
    }) async {
      final app = TestApp();
      final ref = await pumpRefScope(tester, [
        ...app.overrides,
        entryYearsByFeatureProvider.overrideWith(
          (ref, _) => Stream.value(years),
        ),
      ], watch: (ref) => ref.watch(entryYearsByFeatureProvider(propertyId)));
      expect(ref.read(entryYearsByFeatureProvider(propertyId)).value, years);
      return (app, MapFilterStore(app.settings), ref);
    }

    /// [store]'s filter for the property as its `watch` first gives it,
    /// read in real time: the stream's timers don't run in the test's.
    Future<MapFilter?> watched(WidgetTester tester, MapFilterStore store) =>
        tester.runAsync(() => store.watch(propertyId).first);

    testWidgets('S04-31 AC4, S05-3 AC8: with a year set and no work in it, '
        "the property's saved filter is the changed one: activity and type "
        'shown, the year kept, "Only features with work logged" off, the '
        'rest kept, under the same key and JSON names; another property '
        'keeps its own', (tester) async {
      final (app, store, ref) = await scope(tester);
      final hiding = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
        year: 2026,
      );
      await store.save(propertyId, hiding);
      final other = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        year: 2025,
      );
      await store.save('property-b', other);

      expect(await showHiddenFeature(ref, propertyId, feeder), isTrue);
      final expected = MapFilter(
        hiddenActivities: [Activity.census],
        hiddenTypes: [MapFeatureType.gate],
        year: 2026,
        onlyWithWork: false,
      );
      expect(await store.load(propertyId), expected);
      expect(await watched(tester, store), expected);
      // Stored under the same key, in the same names (D6), with S05-2
      // AC9's `onlyWithWork` after the four keys.
      expect(
        await app.settings.getValue('map.filters.property-a'),
        '{"hiddenActivities":["census"],"hideNoActivity":false,'
        '"hiddenTypes":["gate"],"year":2026,"onlyWithWork":false}',
      );
      expect(await store.load('property-b'), other);
    });

    testWidgets('S04-31 AC4: with no year set, the saved filter shows the '
        'activity and type and keeps the rest', (tester) async {
      final (_, store, ref) = await scope(tester);
      await store.save(
        propertyId,
        MapFilter(hiddenTypes: [MapFeatureType.feeder], hideNoActivity: true),
      );
      expect(await showHiddenFeature(ref, propertyId, feeder), isTrue);
      expect(await store.load(propertyId), MapFilter(hideNoActivity: true));
    });

    testWidgets('S04-31 AC4, S05-3 AC8: it starts from the filter saved now, '
        'not an older copy', (tester) async {
      final (_, store, ref) = await scope(tester);
      await store.save(propertyId, MapFilter(year: 2026));
      await store.save(
        propertyId,
        MapFilter(hiddenTypes: [MapFeatureType.gate], year: 2026),
      );
      expect(await showHiddenFeature(ref, propertyId, feeder), isTrue);
      expect(
        await store.load(propertyId),
        MapFilter(
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
          onlyWithWork: false,
        ),
      );
    });

    testWidgets('S04-38 AC3: with 2026 work given, the saved filter keeps '
        '2026, under map.filters.<propertyId> with the same JSON names; '
        'another property keeps its own', (tester) async {
      final (app, store, ref) = await scope(
        tester,
        years: const {
          'feeder-1': {2026},
        },
      );
      await store.save(
        propertyId,
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
        ),
      );
      final other = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        year: 2026,
      );
      await store.save('property-b', other);

      expect(await showHiddenFeature(ref, propertyId, feeder), isTrue);
      final expected = MapFilter(
        hiddenActivities: [Activity.census],
        hiddenTypes: [MapFeatureType.gate],
        year: 2026,
      );
      expect(await store.load(propertyId), expected);
      expect(await watched(tester, store), expected);
      expect(MapFilterStore.keyFor(propertyId), 'map.filters.property-a');
      expect(
        await app.settings.getValue('map.filters.property-a'),
        '{"hiddenActivities":["census"],"hideNoActivity":false,'
        '"hiddenTypes":["gate"],"year":2026,"onlyWithWork":true}',
      );
      expect(await store.load('property-b'), other);
    });

    testWidgets('S04-38 AC3, S05-3 AC8: with no work that year given, the '
        'saved filter keeps the year and turns "Only features with work '
        'logged" off', (tester) async {
      final (app, store, ref) = await scope(
        tester,
        years: const {
          'feeder-1': {2025},
        },
      );
      await store.save(
        propertyId,
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      expect(await showHiddenFeature(ref, propertyId, feeder), isTrue);
      expect(
        await app.settings.getValue('map.filters.property-a'),
        '{"hiddenActivities":[],"hideNoActivity":false,'
        '"hiddenTypes":[],"year":2026,"onlyWithWork":false}',
      );
    });

    testWidgets('S04-38 AC3: the year is the one saved at the tap, checked '
        'against the years given at the tap', (tester) async {
      final (_, store, ref) = await scope(
        tester,
        years: const {
          'feeder-1': {2025},
        },
      );
      // The map's older copy had 2026; the filter saved now has 2025, which
      // the feeder has work in, so it is kept.
      await store.save(
        propertyId,
        MapFilter(hiddenTypes: [MapFeatureType.feeder], year: 2026),
      );
      await store.save(
        propertyId,
        MapFilter(hiddenTypes: [MapFeatureType.feeder], year: 2025),
      );
      expect(await showHiddenFeature(ref, propertyId, feeder), isTrue);
      expect(await store.load(propertyId), MapFilter(year: 2025));
    });
  });
}
