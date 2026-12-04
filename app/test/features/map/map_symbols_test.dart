// S04-6 AC6 and AC7: every renderer draws the picture it is given through
// `MapSymbolIcon`, and none chooses one itself (D26): the map's point
// discs, `FeatureBadge`, the filter sheet's chips, the legend and the
// feature form's Type and Activity lists.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_symbol_choice_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_legend.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/feature_badge.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_symbol_icon.dart';
import 'package:wildlife_plan_tracker/core/map/property_marker.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../core/map/flutter_map_surface_test.dart' show Harness, center;
import '../../support/symbol_finders.dart';
import '../../support/test_app.dart';
import 'add_point_test.dart' show PointTestApp, activityField, openMap;
import 'feature_activity_list_test.dart' show showAllButton, tapShowAll;

const _boar = 'game-icons:boar';
const _barrel = 'game-icons:barrel';
const _pin = 'material:place';
const _red = Color(0xFFFF1744);

/// Feeder set to the barrel by hand (AC6).
final _barrelChoices = SymbolChoices({'feeder': _barrel});

/// The color of the nearest disc around [icon].
Color? _discAround(WidgetTester tester, Finder icon) {
  for (final container in tester.widgetList<Container>(
    find.ancestor(of: icon, matching: find.byType(Container)),
  )) {
    final decoration = container.decoration;
    if (decoration is BoxDecoration && decoration.shape == BoxShape.circle) {
      return decoration.color;
    }
  }
  return null;
}

/// The picture each item of the dropdown [field] draws, by item value.
Map<Object?, String> _itemPictures(WidgetTester tester, Finder field) {
  final button = tester.widget<DropdownButton<Object?>>(
    find.descendant(
      of: field,
      matching: find.byWidgetPredicate((w) => w is DropdownButton),
    ),
  );
  return {
    for (final item in button.items!) item.value: _pictureOf(item.child)!,
  };
}

/// The swatch each item of the dropdown [field] draws, by item value.
Map<Object?, ActivitySwatch> _itemSwatches(WidgetTester tester, Finder field) {
  final button = tester.widget<DropdownButton<Object?>>(
    find.descendant(
      of: field,
      matching: find.byWidgetPredicate((w) => w is DropdownButton),
    ),
  );
  return {
    for (final item in button.items!)
      item.value: _row(item.child).children.whereType<ActivitySwatch>().single,
  };
}

/// An item's row, inside the padding D04-2's wrapping items have.
Row _row(Widget child) => switch (child) {
  Padding(child: final Widget inner) => _row(inner),
  _ => child as Row,
};

String? _pictureOf(Widget widget) => switch (widget) {
  MapSymbolIcon(:final picture) => picture.id,
  ActivitySwatch(:final picture) => picture.id,
  Padding(child: final Widget inner) => _pictureOf(inner),
  Row(:final children) => children.map(_pictureOf).nonNulls.firstOrNull,
  _ => null,
};

Finder get _typeField => find.byKey(const ValueKey('feature-type'));

Widget _onCard(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Future<void> _pumpSheet(WidgetTester tester, SymbolChoices choices) async {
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
            choices: choices,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _chip(String key) => find.byKey(ValueKey(key));

/// Opens the form of a stored "Other point" with Predator control, with
/// [choices] stored as the property's (S04-9: the form reads them), over
/// the map.
Future<void> _editOtherPoint(
  WidgetTester tester, {
  SymbolChoices choices = SymbolChoices.none,
}) async {
  final map = PointTestApp();
  final property = await map.property('Rocking R');
  final symbols = MapSymbolChoiceRepository(
    map.app.db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );
  for (final MapEntry(:key, :value) in choices.pictures.entries) {
    await symbols.setPicture(property.id, MapSymbol.values.byName(key), value);
  }
  final trap = await map.addPoint(
    property.id,
    'Hog trap',
    GeoPoint(30.76, -98.69),
    type: MapFeatureType.otherPoint,
    activity: Activity.predatorControl,
  );
  await map.pump(tester);
  await openMap(tester);
  Navigator.of(tester.element(find.byType(MapScreen))).push(
    MaterialPageRoute<String>(
      builder: (_) => FeatureFormScreen.edit(featureId: trap.id),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(FeatureFormScreen), findsOneWidget);
}

void main() {
  group('S04-6 AC6: the map\'s point discs (real surface)', () {
    final trap = MapFeatureInfo(
      id: 'trap',
      type: MapFeatureType.otherPoint,
      name: 'Hog trap',
      activity: Activity.predatorControl,
      geometry: PointGeometry(GeoPoint(30.0, -98.001)),
    );
    final feeder = MapFeatureInfo(
      id: 'feeder',
      type: MapFeatureType.feeder,
      name: 'Feeder 1',
      activity: Activity.supplementalFood,
      geometry: PointGeometry(GeoPoint(30.0, -97.999)),
    );
    MapScene scene(SymbolChoices choices) => buildMapScene(
      [trap, feeder],
      null,
      MapFilter.none(),
      null,
      choices: choices,
      properties: [
        SceneProperty(
          propertyId: 'home',
          name: 'Home Ranch',
          point: center,
          approximate: false,
        ),
      ],
    );

    testWidgets('S04-6 AC6: an "Other point" with Predator control shows the '
        'boar on the red disc; Feeder set to the barrel shows the barrel; the '
        'property marker draws propertyMarkerPicture', (tester) async {
      final harness = Harness(scene: scene(_barrelChoices));
      await harness.pump(tester);

      expect(findPicture(_boar), findsOneWidget);
      expect(_discAround(tester, findPicture(_boar)), _red);
      expect(findPicture(_barrel), findsOneWidget);
      expect(
        _discAround(tester, findPicture(_barrel)),
        Color(activityColor(Activity.supplementalFood)),
      );
      expect(findPicture('material:propane_tank'), findsNothing);
      // The property marker: Material "home" on its white disc.
      final marker = find.descendant(
        of: find.byType(PropertyMarker),
        matching: find.byType(MapSymbolIcon),
      );
      expect(
        tester.widget<MapSymbolIcon>(marker).picture,
        propertyMarkerPicture,
      );
      expect(find.byIcon(Icons.home), findsOneWidget);
    });

    testWidgets('S04-6 AC6: with no choices the feeder shows its default', (
      tester,
    ) async {
      final harness = Harness(scene: scene(SymbolChoices.none));
      await harness.pump(tester);
      expect(findPicture('material:propane_tank'), findsOneWidget);
      expect(findPicture(_barrel), findsNothing);
      expect(findPicture(_boar), findsOneWidget);
    });
  });

  group('S04-6 AC6: FeatureBadge', () {
    testWidgets('S04-6 AC6: the badge draws the picture it is given: the boar '
        'on the red disc, or the barrel', (tester) async {
      await tester.pumpWidget(
        _onCard(
          Column(
            children: [
              FeatureBadge(
                picture: SymbolChoices.none.pictureFor(
                  featureSymbol(
                    MapFeatureType.otherPoint,
                    Activity.predatorControl,
                  ),
                ),
                activity: Activity.predatorControl,
              ),
              FeatureBadge(
                picture: _barrelChoices.pictureFor(
                  featureSymbol(MapFeatureType.feeder, null),
                ),
                activity: Activity.supplementalFood,
              ),
            ],
          ),
        ),
      );
      expect(findPicture(_boar), findsOneWidget);
      expect(_discAround(tester, findPicture(_boar)), _red);
      expect(findPicture(_barrel), findsOneWidget);
      expect(
        _discAround(tester, findPicture(_barrel)),
        Color(activityColor(Activity.supplementalFood)),
      );
    });
  });

  group("S04-6 AC6: the filter sheet's chips", () {
    testWidgets('S04-6 AC6: Predator control\'s chip is the boar on the red '
        'disc; Feeder\'s, given the barrel, is the barrel; each "Other" type '
        "shows Q173's pin", (tester) async {
      await _pumpSheet(tester, _barrelChoices);

      final predator = _chip('filter-activity-predatorControl');
      expect(pictureIdsIn(tester, predator), [_boar]);
      expect(
        _discAround(
          tester,
          find.descendant(of: predator, matching: findPicture(_boar)),
        ),
        _red,
      );
      expect(pictureIdsIn(tester, _chip('filter-type-feeder')), [_barrel]);
      for (final type in [
        MapFeatureType.otherPoint,
        MapFeatureType.otherLine,
        MapFeatureType.otherArea,
      ]) {
        expect(pictureIdsIn(tester, _chip('filter-type-${type.name}')), [
          _pin,
        ], reason: type.name);
      }
      // No other chip changed.
      expect(pictureIdsIn(tester, _chip('filter-type-gate')), [
        defaultPictureOf(MapSymbol.gate).id,
      ]);
    });
  });

  group('S04-6 AC6, AC7: the legend', () {
    testWidgets('S04-6 AC6: Predator control\'s row is the boar on the red '
        'disc, Feeder given the barrel is the barrel, and "Property location" '
        'draws propertyMarkerPicture', (tester) async {
      await tester.pumpWidget(
        _onCard(
          MapLegendCard(
            legend: MapLegend(
              activities: [Activity.predatorControl],
              noActivity: true,
              pointTypes: [MapFeatureType.feeder],
              propertyLocation: true,
            ),
            choices: _barrelChoices,
            onClose: () {},
          ),
        ),
      );
      final predator = find.byKey(
        const ValueKey('legend-activity-predatorControl'),
      );
      expect(pictureIdsIn(tester, predator), [_boar]);
      expect(_discAround(tester, findPicture(_boar)), _red);
      expect(
        pictureIdsIn(tester, find.byKey(const ValueKey('legend-type-feeder'))),
        [_barrel],
      );
      expect(
        pictureIdsIn(
          tester,
          find.byKey(const ValueKey('legend-property-location')),
        ),
        [propertyMarkerPicture.id],
      );
    });

    testWidgets('S04-6 AC7: each activity\'s row is its color with its '
        'picture; "No activity" is the gray disc with the pin; an "Other '
        'point" has no row of its own', (tester) async {
      final features = [
        for (final (i, activity) in Activity.values.indexed)
          MapFeatureInfo(
            id: 'other $i',
            type: MapFeatureType.otherPoint,
            name: 'Other $i',
            activity: activity,
            geometry: PointGeometry(GeoPoint(30, -98)),
          ),
        MapFeatureInfo(
          id: 'pin',
          type: MapFeatureType.otherPoint,
          name: 'Pin',
          geometry: PointGeometry(GeoPoint(30, -98)),
        ),
      ];
      final legend = MapLegend.of(features, hasBoundary: false);
      expect(legend.pointTypes, isEmpty);
      await tester.pumpWidget(
        _onCard(
          MapLegendCard(
            legend: legend,
            choices: SymbolChoices.none,
            onClose: () {},
          ),
        ),
      );
      for (final activity in Activity.values) {
        final row = find.byKey(ValueKey('legend-activity-${activity.name}'));
        final swatch = tester.widget<ActivitySwatch>(
          find.descendant(of: row, matching: find.byType(ActivitySwatch)),
        );
        expect(swatch.color, Color(activityColor(activity)));
        expect(swatch.picture, defaultPictureOf(activitySymbol(activity)));
        expect(pictureIdsIn(tester, row), [
          defaultPictureOf(activitySymbol(activity)).id,
        ]);
      }
      final none = find.byKey(const ValueKey('legend-no-activity'));
      final noneSwatch = tester.widget<ActivitySwatch>(
        find.descendant(of: none, matching: find.byType(ActivitySwatch)),
      );
      expect(noneSwatch.color, const Color(noActivityColor));
      expect(pictureIdsIn(tester, none), [_pin]);
      expect(
        find.byKey(const ValueKey('legend-type-otherPoint')),
        findsNothing,
      );
    });

    test('S04-6 AC7: MapLegend.of lists no "Other point" row, whatever its '
        'activity', () {
      final legend = MapLegend.of([
        MapFeatureInfo(
          id: 'trap',
          type: MapFeatureType.otherPoint,
          name: 'Trap',
          activity: Activity.predatorControl,
          geometry: PointGeometry(GeoPoint(30, -98)),
        ),
        MapFeatureInfo(
          id: 'gate',
          type: MapFeatureType.gate,
          name: 'Gate',
          geometry: PointGeometry(GeoPoint(30, -98)),
        ),
      ], hasBoundary: false);
      expect(legend.activities, [Activity.predatorControl]);
      expect(legend.noActivity, isTrue);
      expect(legend.pointTypes, [MapFeatureType.gate]);
    });

    test('S04-6 AC7: black keeps at least 4.5:1 on each activity color and '
        'the gray', () {
      for (final activity in [...Activity.values, null]) {
        expect(
          contrastRatio(pointIconColor, activityColor(activity)),
          greaterThanOrEqualTo(4.5),
          reason: '$activity',
        );
      }
    });
  });

  group("S04-6 AC6, AC7: the feature form's lists", () {
    testWidgets('S04-6 AC6: an "Other point" with Predator control: Type '
        'shows the boar for "Other point", and Activity the boar on the red '
        'disc', (tester) async {
      await _editOtherPoint(tester);
      final types = _itemPictures(tester, _typeField);
      expect(types[MapFeatureType.otherPoint], _boar);
      expect(types[MapFeatureType.feeder], 'material:propane_tank');
      final swatches = _itemSwatches(tester, activityField());
      expect(swatches['predatorControl']!.picture.id, _boar);
      expect(swatches['predatorControl']!.color, _red);
    });

    testWidgets('S04-6 AC6: given choices, Feeder in the Type list '
        'shows the barrel and nothing else changes', (tester) async {
      await _editOtherPoint(tester, choices: _barrelChoices);
      final types = _itemPictures(tester, _typeField);
      expect(types[MapFeatureType.feeder], _barrel);
      expect(types[MapFeatureType.otherPoint], _boar);
      expect(types[MapFeatureType.gate], defaultPictureOf(MapSymbol.gate).id);
    });

    testWidgets('S04-6 AC6: with no activity, "Other point" in the Type list '
        "shows Q173's pin", (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      Navigator.of(tester.element(find.byType(MapScreen))).push(
        MaterialPageRoute<Object>(
          builder: (_) => FeatureFormScreen.add(
            propertyId: property.id,
            geometry: PointGeometry(GeoPoint(30.76, -98.69)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final types = _itemPictures(tester, _typeField);
      expect(types[MapFeatureType.otherPoint], _pin);
    });

    testWidgets("S04-6 AC7: the form's Activity list shows the legend's and "
        "the chips' discs", (tester) async {
      await _editOtherPoint(tester);
      // With no plan the list may hold every activity already.
      if (showAllButton.evaluate().isNotEmpty) await tapShowAll(tester);
      final swatches = _itemSwatches(tester, activityField());
      for (final activity in [...Activity.values, null]) {
        final swatch = swatches[activity?.name ?? '']!;
        expect(
          swatch.color,
          Color(activityColor(activity)),
          reason: '$activity',
        );
        expect(
          swatch.picture,
          defaultPictureOf(activitySymbol(activity)),
          reason: '$activity',
        );
      }
    });

    testWidgets("S04-6 AC7: the filter sheet's activity chips show the same "
        'discs', (tester) async {
      await _pumpSheet(tester, SymbolChoices.none);
      for (final activity in [...Activity.values, null]) {
        final chip = _chip('filter-activity-${activity?.name ?? 'none'}');
        final swatch = tester.widget<ActivitySwatch>(
          find.descendant(of: chip, matching: find.byType(ActivitySwatch)),
        );
        expect(
          swatch.color,
          Color(activityColor(activity)),
          reason: '$activity',
        );
        expect(swatch.picture, defaultPictureOf(activitySymbol(activity)));
      }
    });
  });
}
