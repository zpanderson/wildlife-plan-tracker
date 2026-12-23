// S04-8 AC4: Trap and Erosion structure (and, S13-2, Bat house and Raptor
// pole) in the new point form, the filter
// sheet's type chips and the legend.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_legend.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_symbol_icon.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';

import '../../support/symbol_finders.dart';
import '../../support/test_app.dart';
import 'add_point_test.dart'
    show
        PointTestApp,
        activityField,
        choose,
        menuLabels,
        nameField,
        openMap,
        p,
        selectedText,
        typeField;

const _boxTrap = 'game-icons:box-trap';
const _dam = 'game-icons:dam';

/// The picture each item of the Type field draws, by type.
Map<Object?, String> _typePictures(WidgetTester tester) {
  final button = tester.widget<DropdownButton<Object?>>(
    find.descendant(
      of: typeField,
      matching: find.byWidgetPredicate((w) => w is DropdownButton),
    ),
  );
  String? pictureOf(Widget widget) => switch (widget) {
    MapSymbolIcon(:final picture) => picture.id,
    Padding(child: final Widget inner) => pictureOf(inner),
    Row(:final children) => children.map(pictureOf).nonNulls.firstOrNull,
    _ => null,
  };
  return {for (final item in button.items!) item.value: pictureOf(item.child)!};
}

void main() {
  group('S04-8 AC4: the new point form', () {
    testWidgets('S04-8 AC4: "Trap" presets Predator control and "Trap 1"; '
        '"Erosion structure" presets Erosion control; each shows its '
        'picture in the Type list', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();

      final labels = await menuLabels(tester, typeField);
      expect(labels.sublist(labels.length - 4), [
        'Gate',
        'Trap',
        'Erosion structure',
        'Other point',
      ]);
      final pictures = _typePictures(tester);
      expect(pictures[MapFeatureType.trap], _boxTrap);
      expect(pictures[MapFeatureType.erosionStructure], _dam);

      await choose(tester, typeField, 'Trap');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Trap 1',
      );
      expect(selectedText(tester, activityField()), 'Predator control');

      await choose(tester, typeField, 'Erosion structure');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Erosion structure 1',
      );
      expect(selectedText(tester, activityField()), 'Erosion control');
    });

    testWidgets('S13-2: "Bat house" and "Raptor pole" follow "Nest box or '
        'bird house" in the Type list, each with its picture, and preset '
        'Supplemental shelter', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      final labels = await menuLabels(tester, typeField);
      final first = labels.indexOf('Nest box or bird house');
      expect(labels.sublist(first, first + 3), [
        'Nest box or bird house',
        'Bat house',
        'Raptor pole',
      ]);
      final pictures = _typePictures(tester);
      for (final (type, picture) in [
        (MapFeatureType.batHouse, 'mdi:bat'),
        (MapFeatureType.raptorPole, 'mdi:owl'),
      ]) {
        expect(pictures[type], picture);
        await choose(tester, typeField, type.label);
        expect(
          tester.widget<TextFormField>(nameField).controller!.text,
          '${type.label} 1',
        );
        expect(selectedText(tester, activityField()), 'Supplemental shelter');
      }
    });

    testWidgets('S04-8 AC4: a second trap is "Trap 2"', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(
        property.id,
        'Trap 1',
        p(30.75, -98.68),
        type: MapFeatureType.trap,
        activity: Activity.predatorControl,
      );
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Trap');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Trap 2',
      );
    });
  });

  testWidgets("S04-8 AC4: the filter sheet's type chips list both, each "
      'with its picture, among the points', (tester) async {
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final app = TestApp();
    final property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
    await tester.pumpWidget(
      ProviderScope(
        overrides: app.overrides,
        child: MaterialApp(
          home: Scaffold(
            body: MapFiltersSheet(
              propertyId: property.id,
              initial: MapFilter.none(),
              choices: SymbolChoices.none,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final (type, picture) in [
      (MapFeatureType.trap, _boxTrap),
      (MapFeatureType.erosionStructure, _dam),
    ]) {
      final chip = find.byKey(ValueKey('filter-type-${type.name}'));
      expect(chip, findsOneWidget);
      expect(
        find.descendant(
          of: chip,
          matching: find.textContaining(type.label, findRichText: true),
        ),
        findsOneWidget,
      );
      expect(pictureIdsIn(tester, chip), [picture]);
    }
    // Among the points: after Gate's chip and before "Other point"'s.
    double left(MapFeatureType t) =>
        tester.getTopLeft(find.byKey(ValueKey('filter-type-${t.name}'))).dx;
    double top(MapFeatureType t) =>
        tester.getTopLeft(find.byKey(ValueKey('filter-type-${t.name}'))).dy;
    final order = [
      MapFeatureType.gate,
      MapFeatureType.trap,
      MapFeatureType.erosionStructure,
      MapFeatureType.otherPoint,
    ];
    for (var i = 1; i < order.length; i++) {
      final before = order[i - 1];
      final after = order[i];
      expect(
        top(after) > top(before) ||
            (top(after) == top(before) && left(after) > left(before)),
        isTrue,
        reason: '${after.name} after ${before.name}',
      );
    }
    expect(
      top(MapFeatureType.otherPoint),
      lessThan(top(MapFeatureType.spotlightRoute)),
    );
  });

  testWidgets('S04-8 AC4: the legend lists both, each with its picture', (
    tester,
  ) async {
    final legend = MapLegend.of([
      for (final (i, type) in [
        MapFeatureType.trap,
        MapFeatureType.erosionStructure,
      ].indexed)
        MapFeatureInfo(
          id: 'f$i',
          type: type,
          name: type.defaultName,
          activity: type.suggestedActivity,
          geometry: PointGeometry(GeoPoint(30, -98)),
        ),
    ], hasBoundary: false);
    expect(legend.pointTypes, [
      MapFeatureType.trap,
      MapFeatureType.erosionStructure,
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MapLegendCard(
              legend: legend,
              choices: SymbolChoices.none,
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    for (final (type, picture) in [
      (MapFeatureType.trap, _boxTrap),
      (MapFeatureType.erosionStructure, _dam),
    ]) {
      final row = find.byKey(ValueKey('legend-type-${type.name}'));
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text(type.label)),
        findsOneWidget,
      );
      expect(pictureIdsIn(tester, row), [picture]);
    }
    // And their activities' rows.
    expect(
      find.byKey(const ValueKey('legend-activity-predatorControl')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('legend-activity-erosionControl')),
      findsOneWidget,
    );
  });
}
