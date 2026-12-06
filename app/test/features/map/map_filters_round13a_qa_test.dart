// QA round 13a, S03-13: unknown types (D16, D17) and unreadable shapes in
// the filters, the bar and the legend; filters combined; the year filter
// at the year's edge and after an entry is deleted; a stored year the list
// no longer offers; "Show" with a year set (Q121); everything hidden with
// no boundary (Q122); the bar's singular; the legend while a tool runs; and
// a wider scan for activity colors (AC7). With the fake surface.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/symbol_finders.dart';
import 'add_point_test.dart' show choose, openSheet, save, typeField;
import 'map_filters_test.dart'
    show
        activityChip,
        closeSheet,
        drawn,
        filterBar,
        hilltop,
        legendAction,
        legendCard,
        openFilters,
        storedFilter,
        tapChip,
        typeChip,
        yearChip;

/// The legend's rows, by key, in order.
List<String> legendKeys(WidgetTester tester) => [
  for (final element
      in find
          .descendant(
            of: legendCard,
            matching: find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('legend-'),
            ),
          )
          .evaluate())
    (element.widget.key! as ValueKey<String>).value,
];

/// The count, "Showing 8 of 12 features", in the filter bar or, on a past
/// year, in [card], the year's card (S05-3 AC5).
String barText(WidgetTester tester, {Finder? card}) => tester
    .widgetList<Text>(
      find.descendant(of: card ?? filterBar, matching: find.byType(Text)),
    )
    .map((t) => t.data)
    .firstWhere(
      (d) => d != null && d.startsWith('Showing') && !d.endsWith(' map'),
    )!;

void main() {
  group('QA S03-13 (D16, D17): types and shapes this version may not know', () {
    testWidgets('QA S03-13 AC1 AC2 AC6: an unknown point type is an "Other '
        'point": its chip hides it, the legend lists it; a shape this '
        'version can\'t read is never counted or listed', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await map.feeder(property.id, 'Feeder 1');
      await map.raw(
        'f-windmill',
        property.id,
        type: 'windmill',
        geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
        name: 'Old windmill',
        activity: 'supplementalWater',
      );
      await map.raw(
        'f-circle',
        property.id,
        type: 'foodPlot',
        geometry: '{"type":"Circle","center":[-98.67,30.75],"radius":40}',
        name: 'Round plot',
        activity: 'supplementalFood',
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), hasLength(2));
      expect(drawn(map), contains('f-windmill'));
      expect(filterBar, findsNothing);

      await tester.tap(legendAction);
      await tester.pumpAndSettle();
      // S04-6 AC7: "Other point" has no row of its own; the windmill shows
      // its activity's picture, which Supplemental water's row shows.
      expect(legendKeys(tester), [
        'legend-activity-supplementalWater',
        'legend-activity-supplementalFood',
        'legend-type-feeder',
      ]);
      expect(
        pictureIdsIn(
          tester,
          find.byKey(const ValueKey('legend-activity-supplementalWater')),
        ),
        [defaultPictureOf(MapSymbol.supplementalWater).id],
      );

      await openFilters(tester);
      await tapChip(tester, typeChip(MapFeatureType.otherPoint));
      await closeSheet(tester);
      expect(drawn(map), isNot(contains('f-windmill')));
      // The unreadable plot isn't counted: 1 of 2, not 1 of 3.
      expect(barText(tester), 'Showing 1 of 2 features');
      expect(legendKeys(tester), [
        'legend-activity-supplementalFood',
        'legend-type-feeder',
      ]);
      // Its stored type is never rewritten by the filter.
      expect((await map.row('f-windmill')).type, 'windmill');
    });

    test('QA S03-13 AC4 (D17): a stored filter naming a type or activity '
        'this version doesn\'t know loads without it; text that isn\'t a '
        'filter loads the default', () {
      final filter = MapFilter.fromJson(
        '{"hiddenActivities":["census","beekeeping"],"hideNoActivity":true,'
        '"hiddenTypes":["windmill","gate"],"year":2026,"zoom":15}',
      );
      expect(
        filter,
        MapFilter(
          hiddenActivities: [Activity.census],
          hideNoActivity: true,
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
        ),
      );
      for (final text in ['', 'null', '[]', '{"year":"2026"}', '{']) {
        final read = MapFilter.fromJson(text);
        expect(read.hiddenActivities, isEmpty, reason: text);
        expect(read.hiddenTypes, isEmpty, reason: text);
      }
      expect(MapFilter.fromJson('{"year":"2026"}').year, isNull);
    });
  });

  group('QA S03-13 AC1 to AC3: filters combined', () {
    testWidgets('QA S03-13 AC1 AC3: a year, an activity and a type together '
        'hide what any one of them hides; "Show everything" clears the year '
        'too', (tester) async {
      final (map, property, features, practices) = await hilltop();
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 4, 1),
      );
      String id(String name) => features[name]!.info.id;
      await map.links.setFeatures(entry.id, [
        id('Feeder 1'),
        id('Plot 1'),
        id('Camera 1'),
        id('North gate'),
      ]);
      await map.pump(tester);
      await openMapTab(tester);
      await openFilters(tester);
      await tapChip(tester, yearChip(2026));
      expect(drawn(map), {
        id('Feeder 1'),
        id('Plot 1'),
        id('Camera 1'),
        id('North gate'),
      });
      await tapChip(tester, typeChip(MapFeatureType.feeder));
      expect(drawn(map), {id('Plot 1'), id('Camera 1'), id('North gate')});
      await tapChip(tester, activityChip(Activity.census));
      expect(drawn(map), {id('Plot 1'), id('North gate')});
      await tapChip(tester, activityChip(null));
      expect(drawn(map), {id('Plot 1')});
      await closeSheet(tester);
      expect(barText(tester), 'Showing 1 of 12 features');

      await openFilters(tester);
      await tapChip(
        tester,
        find.widgetWithText(OutlinedButton, MapFilterTexts.showEverything),
      );
      await closeSheet(tester);
      expect(drawn(map), hasLength(12));
      expect(await storedFilter(map, property.id), MapFilter.none());
      expect(filterBar, findsNothing);
    });

    testWidgets('QA S03-13 AC3: Dec 31 and Jan 1 count for their own years; '
        'a deleted entry stops counting', (tester) async {
      final (map, property, features, practices) = await hilltop();
      String id(String name) => features[name]!.info.id;
      final dec31 = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2025, 12, 31),
      );
      final jan1 = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 1, 1),
      );
      await map.links.setFeatures(dec31.id, [id('Feeder 1')]);
      await map.links.setFeatures(jan1.id, [id('Feeder 2')]);
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2025));
      await map.pump(tester);
      await openMapTab(tester);
      expect(drawn(map), {id('Feeder 1')});
      await openFilters(tester);
      await tapChip(tester, yearChip(2026));
      expect(drawn(map), {id('Feeder 2')});
      await closeSheet(tester);

      await map.app.entries.softDelete(jan1.id);
      await tester.pumpAndSettle();
      expect(drawn(map), isEmpty);
      expect(barText(tester), 'Showing 0 of 12 features');
    });

    testWidgets('QA S03-13 AC1: a stored year the list no longer offers '
        'still shows, selected, after "Any year" and the plan\'s years', (
      tester,
    ) async {
      final (map, property, _, _) = await hilltop();
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2019));
      await map.pump(tester);
      await openMapTab(tester);
      await openFilters(tester);
      final chips = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .map((c) => (c.key! as ValueKey<String>).value)
          .toList();
      expect(chips.first, 'filter-year-any');
      expect(chips, contains('filter-year-2019'));
      expect(chips, contains('filter-year-2025'));
      expect(tester.widget<ChoiceChip>(yearChip(2019)).selected, isTrue);
      await tapChip(tester, yearChip(null));
      expect((await storedFilter(map, property.id)).year, isNull);
    });
  });

  group('QA S03-13 AC2: the bar', () {
    testWidgets('QA S03-13 AC2: one feature, hidden: "Showing 0 of 1 '
        'feature"', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await map.feeder(property.id, 'Feeder 1');
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenActivities: [Activity.supplementalFood]),
      );
      await map.pump(tester);
      await openMapTab(tester);
      expect(barText(tester), 'Showing 0 of 1 feature');
    });
  });

  group('QA S03-13 AC5: "Show"', () {
    // Changed on 2026-12-04 by S04-31 AC1 (Q121, observation 250): it
    // pinned the Sprint 3 behavior ("Show" kept the year, so the new feeder
    // stayed hidden and the bar still counted it). "Show" now also sets
    // "Any year", so the feeder shows and the bar goes.
    // S05-3 AC8 (2026-12-06): the new feeder was there in 2026 with no work
    // logged, so "Show" now turns "Only features with work logged" off and
    // keeps the year (design 6.3's table), where S04-31 set "Any year".
    testWidgets('QA S03-13 AC5 (Q121), S04-31 AC1, S05-3 AC8: with a year '
        'set, "Show" shows the type again and turns "Only features with '
        'work logged" off, keeping the year, so the new feeder shows and the '
        'bar goes', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      await map.feeder(property.id, 'Feeder 1');
      await MapFilterStore(map.app.settings).save(
        property.id,
        MapFilter(hiddenTypes: [MapFeatureType.feeder], year: 2026),
      );
      await map.pump(tester);
      await openMapTab(tester);
      map.surface.longPress(gp(30.76, -98.67));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      expect(
        find.text('Feeder 2 added. Your filters hide it.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(SnackBarAction, 'Show'));
      await tester.pumpAndSettle();
      expect(
        await storedFilter(map, property.id),
        MapFilter(year: 2026, onlyWithWork: false),
      );
      // S04-31 AC1: both feeders show (nothing else hides Feeder 1).
      expect(drawn(map), hasLength(2));
      expect(filterBar, findsNothing);
    });
  });

  group('QA S03-13 (Q122): everything hidden, no boundary', () {
    // S04-4 AC5 (carried-over item 16) changed this test: with every
    // feature hidden there is no card, and the camera goes where it would
    // with nothing hidden. As built in Sprint 3 the card showed.
    testWidgets('QA S03-13 AC2 (Q122), S04-4 AC5: the bar "Showing 0 of 12 '
        'features" shows with no "Put your property on the map" card, and '
        'the camera fits every feature, as with nothing hidden', (
      tester,
    ) async {
      final (map, property, features, _) = await hilltop();
      await MapFilterStore(map.app.settings)
          .save(property.id, MapFilter(year: 2024));
      await map.pump(tester);
      await openMapTab(tester);
      // S05-3 AC5 (2026-12-06): 2024 is a past year, so the count is in
      // its card, "Showing the 2024 map", not a bar of its own.
      expect(
        barText(tester, card: find.byKey(const ValueKey('map-year-card'))),
        'Showing 0 of 12 features',
      );
      expect(drawn(map), isEmpty);
      expect(find.text(emptyMapTitle), findsNothing);
      expect(
        map.surface.camera!.moves.first,
        FitToBounds(
          cameraTarget(null, [for (final f in features.values) f.info])!,
        ),
      );
      // With a boundary there is still no card; the legend then lists the
      // boundary alone, not "Nothing to show".
      await map.app.properties.setBoundary(property.id, rectangle);
      await tester.pumpAndSettle();
      expect(find.text(emptyMapTitle), findsNothing);
      await tester.tap(legendAction);
      await tester.pumpAndSettle();
      expect(legendKeys(tester), ['legend-boundary']);
      expect(find.text(LegendTexts.empty), findsNothing);
    });
  });

  group('QA S03-13 AC6: the legend and the tools', () {
    testWidgets('QA S03-13 AC6: while a line is drawn, "Legend" is disabled '
        'and the open legend steps aside; it is back when the tool ends', (
      tester,
    ) async {
      final (map, _, _, _) = await hilltop();
      await map.pump(tester);
      await openMapTab(tester);
      await tester.tap(legendAction);
      await tester.pumpAndSettle();
      expect(legendCard, findsOneWidget);
      await openSheet(tester);
      final line = find.text(AddSheetTexts.line);
      await tester.ensureVisible(line);
      await tester.pumpAndSettle();
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(legendCard, findsNothing);
      final legendButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.legend_toggle),
          matching: find.byType(IconButton),
        ),
      );
      expect(legendButton.onPressed, isNull);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('drawing-bar')),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();
      expect(legendCard, findsOneWidget);
    });

    testWidgets('QA S03-13 AC6: every point type and activity at once, on a '
        '320 dp phone at 2.0x: the legend scrolls and "Close legend" stays '
        'whole', (tester) async {
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      var i = 0;
      for (final type in MapFeatureType.values) {
        if (type.kind != GeometryKind.point) continue;
        i++;
        await map.add(
          property.id,
          type.label,
          PointGeometry(gp(30.75 + i / 1000, -98.67)),
          type: type,
          activity: Activity.values[i % Activity.values.length],
        );
      }
      await map.pump(tester);
      await openMapTab(tester);
      await tester.tap(legendAction);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Each point type has its row, after every activity's; "Other point"
      // has none (S04-6 AC7). Trap and Erosion structure are points too
      // (S04-8 AC1).
      final pointTypes = [
        for (final t in MapFeatureType.values)
          if (t.kind == GeometryKind.point && t != MapFeatureType.otherPoint) t,
      ];
      expect(pointTypes, hasLength(9));
      final keys = legendKeys(tester);
      expect(keys.where((k) => k.startsWith('legend-type-')).toList(), [
        for (final t in pointTypes) 'legend-type-${t.name}',
      ]);
      expect(keys.where((k) => k.startsWith('legend-activity-')).toSet(), {
        for (final a in Activity.values) 'legend-activity-${a.name}',
      });
      for (final t in pointTypes) {
        expect(
          find.descendant(
            of: legendCard,
            matching: findDefaultPicture(featureSymbol(t, null)),
          ),
          findsWidgets,
          reason: t.name,
        );
      }
      final close = find.widgetWithText(TextButton, LegendTexts.close);
      final rect = tester.getRect(close);
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(rect.bottom, lessThanOrEqualTo(568));
      expect(rect.right, lessThanOrEqualTo(320));
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(legendCard, findsNothing);
    });
  });

  group('QA S03-13 AC7: one source for activity colors', () {
    test('QA S03-13 AC7: no file in lib/ but activity_colors.dart names a '
        "Material color equal to an activity's color or the gray, or "
        'builds one from its channels', () {
      final targets = {
        for (final activity in [...Activity.values, null])
          activityColor(activity),
      };
      // Material's named colors that equal one of them.
      final swatches = <String, ColorSwatch<int>>{
        'lightGreenAccent': Colors.lightGreenAccent,
        'orangeAccent': Colors.orangeAccent,
        'redAccent': Colors.redAccent,
        'blueAccent': Colors.blueAccent,
        'yellowAccent': Colors.yellowAccent,
        'purpleAccent': Colors.purpleAccent,
        'cyanAccent': Colors.cyanAccent,
        'grey': Colors.grey,
      };
      final names = <String>[];
      for (final MapEntry(key: name, value: swatch) in swatches.entries) {
        for (final shade in [50, 100, 200, 300, 400, 500, 600, 700, 800, 900]) {
          final color = swatch[shade];
          if (color != null && targets.contains(color.toARGB32())) {
            names.add('Colors.$name[$shade]');
            names.add('Colors.$name.shade$shade');
            if (swatch.toARGB32() == color.toARGB32()) {
              names.add('Colors.$name,');
              names.add('Colors.$name)');
              names.add('Colors.$name;');
            }
          }
        }
      }
      expect(names, isNotEmpty, reason: 'the accents and gray 500 match');
      final channels = [
        for (final c in targets)
          RegExp(
            'fromARGB\\(\\s*255\\s*,\\s*(0x)?0*(${(c >> 16) & 0xFF}|'
            '${((c >> 16) & 0xFF).toRadixString(16)})\\s*,\\s*(0x)?0*'
            '(${(c >> 8) & 0xFF}|${((c >> 8) & 0xFF).toRadixString(16)})\\s*,'
            '\\s*(0x)?0*(${c & 0xFF}|${(c & 0xFF).toRadixString(16)})\\s*\\)',
            caseSensitive: false,
          ),
      ];
      final offenders = <String>[];
      for (final file in Directory('lib').listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        if (file.path.endsWith('activity_colors.dart')) continue;
        final text = file.readAsStringSync();
        for (final name in names) {
          if (text.contains(name)) offenders.add('${file.path}: $name');
        }
        for (final pattern in channels) {
          if (pattern.hasMatch(text)) offenders.add('${file.path}: $pattern');
        }
      }
      expect(offenders, isEmpty);
    });
  });
}
