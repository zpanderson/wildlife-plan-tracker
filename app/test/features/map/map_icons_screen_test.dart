// S04-9 AC5 to AC8 and AC10: a property's own map icons, everywhere a
// symbol is drawn, and the "Map icons" screen with its picker (O31, D26,
// D27, Q175; design 4.6). With the fake map surface.
// S05-21 AC3 (D45): the picker's Save uses the one rule.
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_symbol_choice_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_icons.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/map/feature_badge.dart';
import 'package:wildlife_plan_tracker/core/map/map_symbol_icon.dart';
import 'package:wildlife_plan_tracker/features/log/map_location_picker.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_icons_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/map_icons_row.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/import_rules.dart';
import '../../support/symbol_finders.dart';
import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'feature_sheet_test.dart' show openFeature, tapSheetButton;

const barrel = 'game-icons:barrel';
const wolf = 'game-icons:wolf-head';
const silo = 'game-icons:round-silo';

String defaultOf(MapSymbol symbol) => defaultPictureOf(symbol).id;

/// The app with the map's fakes, saved imagery in memory (Property
/// details shows it), and [extra] overrides.
Future<void> pumpApp(
  WidgetTester tester,
  FeatureTestApp f, {
  List<Override> extra = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(
          tiles: f.tiles,
          surface: f.surface,
          location: f.location,
          savedImagery: FakeSavedImagery(0),
        ),
        ...extra,
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

MapSymbolChoiceRepository symbolsOf(FeatureTestApp f) =>
    MapSymbolChoiceRepository(
      f.app.db,
      clock: f.app.clock,
      currentUserId: () async => 'local:test-user',
    );

/// Property [propertyId]'s stored rows, by symbol name.
Future<Map<String, String?>> storedPictures(
  FeatureTestApp f,
  String propertyId,
) async {
  final db = f.app.db;
  final rows = await (db.select(
    db.mapSymbolChoices,
  )..where((c) => c.propertyId.equals(propertyId))).get();
  return {for (final row in rows) row.symbol: row.picture};
}

/// A property with a boundary, a feeder and an "Other point" with
/// Predator control.
typedef Ranch = ({Property property, String feeder, String trap});

Future<Ranch> ranch(
  FeatureTestApp f,
  String name, {
  bool current = false,
}) async {
  final property = current
      ? await f.property(name)
      : await f.app.addProperty(name);
  await f.app.properties.setBoundary(property.id, rectangle);
  final feeder = await f.feeder(
    property.id,
    'Feeder 1',
    at: gp(30.002, -97.998),
  );
  final trap = await f.add(
    property.id,
    'Hog trap',
    PointGeometry(gp(30.008, -97.992)),
    type: MapFeatureType.otherPoint,
    activity: Activity.predatorControl,
  );
  return (property: property, feeder: feeder.id, trap: trap.id);
}

/// "Home Ranch" (A, current) with Feeder set to the barrel and Predator
/// control to the wolf, and "Bar B" (B) with no choices.
Future<(FeatureTestApp, Ranch, Ranch)> twoRanches() async {
  final f = FeatureTestApp();
  final a = await ranch(f, 'Home Ranch', current: true);
  final b = await ranch(f, 'Bar B');
  final symbols = symbolsOf(f);
  await symbols.setPicture(a.property.id, MapSymbol.feeder, barrel);
  await symbols.setPicture(a.property.id, MapSymbol.predatorControl, wolf);
  return (f, a, b);
}

/// The picture of the feature [id]'s point on the map.
String scenePicture(FeatureTestApp f, String id) =>
    f.surface.scene.points.singleWhere((p) => p.featureId == id).picture.id;

/// The picture a [FeatureBadge] under [of] draws.
String badgePicture(WidgetTester tester, Finder of) => tester
    .widget<FeatureBadge>(
      find.descendant(of: of, matching: find.byType(FeatureBadge)),
    )
    .picture
    .id;

String? _pictureOf(Widget widget) => switch (widget) {
  MapSymbolIcon(:final picture) => picture.id,
  ActivitySwatch(:final picture) => picture.id,
  Padding(child: final Widget inner) => _pictureOf(inner),
  Row(:final children) => children.map(_pictureOf).nonNulls.firstOrNull,
  _ => null,
};

/// The picture each item of the dropdown [field] draws, by item value.
Map<Object?, String?> itemPictures(WidgetTester tester, Finder field) {
  final button = tester.widget<DropdownButton<Object?>>(
    find.descendant(
      of: field,
      matching: find.byWidgetPredicate((w) => w is DropdownButton),
    ),
  );
  return {for (final item in button.items!) item.value: _pictureOf(item.child)};
}

Finder get typeField => find.byKey(const ValueKey('feature-type'));
Finder get activityField => find.byWidgetPredicate(
  (w) =>
      w is DropdownButtonFormField<String> &&
      (w.key as ValueKey<String>?)?.value.startsWith('feature-activity-') ==
          true,
);

Future<void> openLegend(WidgetTester tester) async {
  // 2026-12-21 (S09-1): "Legend" is a row in "Layers".
  await openLegendFromLayers(tester);
  expect(find.byType(MapLegendCard), findsOneWidget);
}

Finder iconRow(MapSymbol symbol) =>
    find.byKey(ValueKey('map-icon-${symbol.name}'));
Finder pictureTile(String id) => find.byKey(ValueKey('map-icon-picture-$id'));
Finder get resetButton => find.byKey(const ValueKey('map-icons-reset'));

/// Scrolls the screen's list until [finder] is built and shows.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// "Map icons" of [propertyId], opened by route.
Future<void> openMapIcons(WidgetTester tester, String propertyId) async {
  await pushTo(tester, AppRoutes.mapIcons(propertyId));
  expect(find.byType(MapIconsScreen), findsOneWidget);
}

/// Taps [symbol]'s row: its picker opens.
Future<void> openPicker(WidgetTester tester, MapSymbol symbol) async {
  await scrollTo(tester, iconRow(symbol));
  await tester.tap(iconRow(symbol));
  await tester.pumpAndSettle();
  expect(find.byType(MapIconPickerScreen), findsOneWidget);
}

/// Whether [symbol]'s row says "Changed".
bool rowChanged(MapSymbol symbol) => find
    .descendant(of: iconRow(symbol), matching: find.text(MapIconsTexts.changed))
    .evaluate()
    .isNotEmpty;

/// The picture [symbol]'s row draws.
String rowPicture(WidgetTester tester, MapSymbol symbol) =>
    badgePicture(tester, iconRow(symbol));

/// The ids of the picker's tiles, in the list's order (all of them, built
/// or not).
List<String> pickerOrder(WidgetTester tester) {
  final list = tester.widget<ListView>(
    find.descendant(
      of: find.byType(MapIconPickerScreen),
      matching: find.byType(ListView),
    ),
  );
  final children = (list.childrenDelegate as SliverChildListDelegate).children;
  return [
    for (final child in children)
      if (child.key case ValueKey<String>(:final value)
          when value.startsWith('map-icon-picture-'))
        value.substring('map-icon-picture-'.length)
      else if (child.key case ValueKey<String>(:final value))
        '[$value]',
  ];
}

/// Fails every write (S04-9 AC7).
class FailingChoices extends MapSymbolChoiceRepository {
  FailingChoices(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  @override
  Future<void> setPicture(
    String propertyId,
    MapSymbol symbol,
    String? pictureId,
  ) async => throw StateError('disk full');
}

/// Throws [error] from every write (S05-21 AC3).
class _ThrowingChoices extends MapSymbolChoiceRepository {
  _ThrowingChoices(super.db, {required super.clock, required this.error})
    : super(currentUserId: () async => 'local:test-user');

  final Object error;
  var writes = 0;

  @override
  Future<void> setPicture(
    String propertyId,
    MapSymbol symbol,
    String? pictureId,
  ) async {
    writes++;
    throw error;
  }
}

void main() {
  group("S05-21 AC3: the picker's Save uses the one rule", () {
    for (final (name, error) in <(String, Object Function())>[
      ('a WriteRefused', () => const WriteRefused(WriteRefusalReason.gone)),
      ('an Exception', () => Exception('disk full')),
      ('an ArgumentError', () => ArgumentError('refused')),
    ]) {
      testWidgets('S05-21 AC3: a Save refused with $name says "The icon '
          'couldn\'t be saved. Try again." as before and stays on the '
          'picker', (tester) async {
        final (f, a, _) = await twoRanches();
        final before = await storedPictures(f, a.property.id);
        final choices = _ThrowingChoices(
          f.app.db,
          clock: f.app.clock,
          error: error(),
        );
        await pumpApp(
          tester,
          f,
          extra: [mapSymbolChoiceRepositoryProvider.overrideWithValue(choices)],
        );
        await openMapIcons(tester, a.property.id);
        await openPicker(tester, MapSymbol.feeder);
        await tester.tap(pictureTile(silo));
        await tester.pumpAndSettle();

        expect(choices.writes, 1);
        expect(tester.takeException(), isNull);
        expect(find.text(MapIconsTexts.saveFailed), findsOneWidget);
        expect(find.byType(MapIconPickerScreen), findsOneWidget);
        expect(tester.widget<ListTile>(pictureTile(silo)).enabled, isTrue);
        expect(await storedPictures(f, a.property.id), before);
      });
    }

    testWidgets('S05-21 AC3: a Save that fails with an error that isn\'t a '
        'refusal (an UnsupportedError) surfaces, and says nothing', (
      tester,
    ) async {
      final (f, a, _) = await twoRanches();
      final choices = _ThrowingChoices(
        f.app.db,
        clock: f.app.clock,
        error: UnsupportedError('a bug'),
      );
      await pumpApp(
        tester,
        f,
        extra: [mapSymbolChoiceRepositoryProvider.overrideWithValue(choices)],
      );
      await openMapIcons(tester, a.property.id);
      await openPicker(tester, MapSymbol.feeder);
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tester.tap(pictureTile(silo));
        await tester.pumpAndSettle();
      }, (error, _) => errors.add(error));
      await tester.pumpAndSettle();

      expect(choices.writes, 1);
      expect(errors, [isUnsupportedError]);
      expect(find.text(MapIconsTexts.saveFailed), findsNothing);
    });
  });

  group('S04-9 AC5: every place that draws a symbol follows the property', () {
    for (final onA in [true, false]) {
      final who = onA
          ? 'A (Feeder the barrel, Predator control the wolf)'
          : 'B (no choices)';
      testWidgets('S04-9 AC5: on $who: the discs, the legend, the filter '
          "chips, the form's Type and Activity lists, the feature sheet's "
          "badge and the log's location picker", (tester) async {
        final (f, a, b) = await twoRanches();
        final here = onA ? a : b;
        final feeder = onA ? barrel : defaultOf(MapSymbol.feeder);
        final predator = onA ? wolf : defaultOf(MapSymbol.predatorControl);
        if (!onA) await f.app.setLastProperty(b.property.id);
        await pumpApp(tester, f);
        await openMapTab(tester);
        expect(appBarText(here.property.name), findsOneWidget);

        // The map's discs.
        expect(scenePicture(f, here.feeder), feeder);
        expect(scenePicture(f, here.trap), predator);

        // The legend.
        await openLegend(tester);
        expect(
          pictureIdsIn(
            tester,
            find.byKey(const ValueKey('legend-type-feeder')),
          ),
          [feeder],
        );
        expect(
          pictureIdsIn(
            tester,
            find.byKey(const ValueKey('legend-activity-predatorControl')),
          ),
          [predator],
        );
        await tester.tap(find.text(LegendTexts.close));
        await tester.pumpAndSettle();

        // The filter sheet's type and activity chips.
        // 2026-12-21 (S09-1): the filters are in "Layers".
        await tester.tap(mapLayersButton);
        await tester.pumpAndSettle();
        final typeChip = find.byKey(const ValueKey('filter-type-feeder'));
        final activityChip = find.byKey(
          const ValueKey('filter-activity-predatorControl'),
        );
        await tester.ensureVisible(typeChip);
        expect(pictureIdsIn(tester, typeChip), [feeder]);
        await tester.ensureVisible(activityChip);
        expect(pictureIdsIn(tester, activityChip), [predator]);
        Navigator.of(tester.element(typeChip)).pop();
        await tester.pumpAndSettle();

        // The feature sheet's badge, then the form's lists.
        await openFeature(tester, f, here.trap);
        expect(badgePicture(tester, find.byType(FeatureSheet)), predator);
        await tapSheetButton(tester, FeatureSheetTexts.edit);
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        final types = itemPictures(tester, typeField);
        expect(types[MapFeatureType.feeder], feeder);
        expect(types[MapFeatureType.otherPoint], predator);
        expect(types[MapFeatureType.gate], defaultOf(MapSymbol.gate));
        final activities = itemPictures(tester, activityField);
        expect(activities['predatorControl'], predator);
        expect(
          activities['supplementalFood'],
          defaultOf(MapSymbol.supplementalFood),
        );
        Navigator.of(tester.element(typeField.first)).pop();
        await tester.pumpAndSettle();
        // The trap's sheet, under the form, closes too.
        if (find.byType(FeatureSheet).evaluate().isNotEmpty) {
          Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
          await tester.pumpAndSettle();
        }

        await openFeature(tester, f, here.feeder);
        expect(badgePicture(tester, find.byType(FeatureSheet)), feeder);
        Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
        await tester.pumpAndSettle();

        // The log's location picker.
        Navigator.of(tester.element(find.byType(MapScreen))).push(
          MaterialPageRoute<Set<String>>(
            builder: (_) => MapLocationPickerScreen(
              propertyId: here.property.id,
              activity: Activity.supplementalFood,
              date: DateTime.utc(2026, 3, 14),
              chosen: const {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          badgePicture(
            tester,
            find.byKey(ValueKey('picker-feature-${here.feeder}')),
          ),
          feeder,
        );
        expect(
          badgePicture(
            tester,
            find.byKey(ValueKey('picker-feature-${here.trap}')),
          ),
          predator,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('S04-9 AC5: a change shows on the map at once, and switching '
        "property shows the other property's own", (tester) async {
      final (f, a, b) = await twoRanches();
      await pumpApp(tester, f);
      await openMapTab(tester);
      expect(scenePicture(f, a.feeder), barrel);
      await symbolsOf(f).setPicture(a.property.id, MapSymbol.feeder, silo);
      await tester.pumpAndSettle();
      expect(scenePicture(f, a.feeder), silo);
      await goTo(tester, AppRoutes.mapOf(b.property.id));
      expect(scenePicture(f, b.feeder), defaultOf(MapSymbol.feeder));
      expect(scenePicture(f, b.trap), defaultOf(MapSymbol.predatorControl));
    });

    test(
      'S04-9 AC5: no file under lib/features/ passes SymbolChoices.none',
      () {
        final sources = libSources('features');
        expect(sources, isNotEmpty);
        expect([
          for (final MapEntry(key: path, value: source) in sources.entries)
            if (source.contains('SymbolChoices.none')) path,
        ], isEmpty);
      },
    );

    test('S04-9 AC5 (QA round 4 on S04-6): no parameter under lib/ takes '
        'SymbolChoices with a default, so no caller gets the defaults '
        'without naming them; buildMapScene requires its choices, and the '
        "feature form has no choices parameter (it reads the property's)", () {
      final defaulted = RegExp(r'SymbolChoices\??\s+(this\.)?\w+\s*=');
      // S13-3 (2026-12-23): the report's are required, which is the rule.
      final optional = RegExp(r'(?<!required )this\.symbolChoices');
      expect(optional.hasMatch('{this.symbolChoices}'), isTrue);
      expect(optional.hasMatch('{required this.symbolChoices}'), isFalse);
      final sources = {...libSources('core'), ...libSources('features')};
      expect([
        for (final MapEntry(key: path, value: source) in sources.entries)
          if (defaulted.hasMatch(source) || optional.hasMatch(source)) path,
      ], isEmpty);
      expect(
        sources['core/map/map_scene.dart'],
        contains('required SymbolChoices choices'),
      );
      expect(
        sources['features/map/feature_form_screen.dart'],
        contains('symbolChoicesOrDefaultsProvider(widget.propertyId)'),
      );
    });

    testWidgets("S04-9 AC5: the new feature form's route and \"Place on map\" "
        "draw the property's own icons", (tester) async {
      final (f, a, b) = await twoRanches();
      await pumpApp(tester, f);
      for (final (property, feeder) in [
        (a.property, barrel),
        (b.property, defaultOf(MapSymbol.feeder)),
      ]) {
        await pushTo(
          tester,
          AppRoutes.newMapFeature(
            property.id,
            geometry: toGeoJson(PointGeometry(gp(30.005, -97.995))),
          ),
        );
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        expect(itemPictures(tester, typeField)[MapFeatureType.feeder], feeder);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await pushTo(tester, AppRoutes.placeOnMap(property.id));
        expect(
          scenePicture(f, property == a.property ? a.feeder : b.feeder),
          feeder,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  });

  group('S04-9 AC6: the "Map icons" list', () {
    testWidgets('S04-9 AC6: every symbol under Points, Lines, Areas and '
        'Activities, "No activity" last, each with its picture on its disc '
        'and "Changed" when changed', (tester) async {
      final (f, a, _) = await twoRanches();
      await pumpApp(tester, f);
      await openMapIcons(tester, a.property.id);
      expect(appBarText(MapIconsTexts.title), findsOneWidget);

      final list = tester.widget<ListView>(find.byType(ListView).last);
      final keys = [
        for (final child
            in (list.childrenDelegate as SliverChildListDelegate).children)
          (child.key! as ValueKey<String>).value,
      ];
      expect(keys, [
        for (final group in MapIconGroup.values) ...[
          'map-icons-${group.name}',
          for (final row in mapIconRows())
            if (row.group == group) 'map-icon-${row.symbol.name}',
        ],
      ]);
      expect(keys.last, 'map-icon-noActivity');

      for (final row in mapIconRows()) {
        await scrollTo(tester, iconRow(row.symbol));
        final badge = tester.widget<FeatureBadge>(
          find.descendant(
            of: iconRow(row.symbol),
            matching: find.byType(FeatureBadge),
          ),
        );
        final changed =
            row.symbol == MapSymbol.feeder ||
            row.symbol == MapSymbol.predatorControl;
        expect(badge.activity, row.discActivity, reason: row.label);
        expect(badge.picture.id, switch (row.symbol) {
          MapSymbol.feeder => barrel,
          MapSymbol.predatorControl => wolf,
          _ => defaultOf(row.symbol),
        }, reason: row.label);
        expect(
          find.descendant(
            of: iconRow(row.symbol),
            matching: find.text(row.label),
          ),
          findsOneWidget,
        );
        expect(rowChanged(row.symbol), changed, reason: row.label);
      }
    });

    testWidgets("S04-9 AC6: the legend's \"Change icons\" opens the list of "
        'the property the map shows', (tester) async {
      final (f, a, b) = await twoRanches();
      await pumpApp(tester, f);
      await goTo(tester, AppRoutes.mapOf(b.property.id));
      await openLegend(tester);
      await tester.tap(find.text(LegendTexts.changeIcons));
      await tester.pumpAndSettle();
      expect(find.byType(MapIconsScreen), findsOneWidget);
      expect(
        tester.widget<MapIconsScreen>(find.byType(MapIconsScreen)).propertyId,
        b.property.id,
      );
      expect(rowChanged(MapSymbol.feeder), isFalse);
      // Back to the map, its legend still open; then the same for A.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MapLegendCard), findsOneWidget);
      // A becomes current (Home's link), and the Map tab shows A.
      await goTo(tester, '/home?propertyId=${a.property.id}');
      await openMapTab(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
      if (find.byType(MapLegendCard).evaluate().isEmpty) {
        await openLegend(tester);
      }
      await tester.tap(find.text(LegendTexts.changeIcons));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MapIconsScreen>(find.byType(MapIconsScreen)).propertyId,
        a.property.id,
      );
      expect(rowChanged(MapSymbol.feeder), isTrue);
    });

    testWidgets("S04-9 AC6: Property details' \"Map icons\" row, after the map "
        'point, says "App defaults", "1 changed" or "3 changed" and opens the '
        'list', (tester) async {
      final (f, a, b) = await twoRanches();
      await pumpApp(tester, f);
      Future<String> summaryOf(String propertyId) async {
        await pushTo(tester, AppRoutes.propertyDetails(propertyId));
        final row = find.byKey(const ValueKey('map-icons-row'));
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        final text = tester
            .widget<Text>(find.byKey(const ValueKey('map-icons-summary')))
            .data!;
        // Right after the map point row.
        expect(
          tester.getRect(row).top,
          greaterThanOrEqualTo(
            tester.getRect(find.byKey(const ValueKey('map-point-row'))).bottom,
          ),
        );
        return text;
      }

      expect(await summaryOf(b.property.id), 'App defaults');
      expect(
        tester.getSemantics(find.byKey(const ValueKey('map-icons-row'))),
        isSemantics(label: 'Map icons\nApp defaults', isButton: true),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('map-icons-row'))).height,
        greaterThanOrEqualTo(48),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await symbolsOf(f).setPicture(b.property.id, MapSymbol.gate, wolf);
      expect(await summaryOf(b.property.id), '1 changed');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await symbolsOf(f).setPicture(a.property.id, MapSymbol.road, silo);
      expect(await summaryOf(a.property.id), '3 changed');

      await tester.tap(find.byKey(const ValueKey('map-icons-row')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MapIconsScreen>(find.byType(MapIconsScreen)).propertyId,
        a.property.id,
      );
      // Back on Property details, a change shows at once.
      await openPicker(tester, MapSymbol.road);
      await tester.tap(pictureTile(defaultOf(MapSymbol.road)));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('2 changed'), findsOneWidget);
      expect(mapIconsSummary(SymbolChoices.none), 'App defaults');
    });

    test('S04-9 AC6: features/map/ and features/properties/ import nothing '
        'from each other (D10)', () {
      for (final (from, other) in [
        ('features/map', 'properties'),
        ('features/properties', 'map'),
      ]) {
        for (final MapEntry(key: path, value: source) in libSources(
          from,
        ).entries) {
          expect(featureImportViolations(path, source), isEmpty);
          expect(
            [
              for (final uri in directiveUris(source))
                if (libTarget(path, uri) case final target?
                    when featureOf(target) == other)
                  uri,
            ],
            isEmpty,
            reason: path,
          );
        }
      }
    });
  });

  group('S04-9 AC7: the picker', () {
    testWidgets('S04-9 AC7: "Icon for Feeder": Suggested with the default '
        'first and marked "Default", All icons with the rest by label, none '
        'twice, then "Reset to default"; the current picture has a check', (
      tester,
    ) async {
      final (f, a, _) = await twoRanches();
      await pumpApp(tester, f);
      await openMapIcons(tester, a.property.id);
      await openPicker(tester, MapSymbol.feeder);
      expect(appBarText('Icon for Feeder'), findsOneWidget);

      final offered = mapIconChoices(MapSymbol.feeder);
      expect(pickerOrder(tester), [
        '[map-icons-suggested]',
        for (final p in offered.suggested) p.id,
        '[map-icons-all]',
        for (final p in offered.others) p.id,
      ]);
      expect([
        for (final p in offered.suggested) p.id,
      ], symbolSuggestions['feeder']!.suggested);
      final ids = [
        for (final id in pickerOrder(tester))
          if (!id.startsWith('[')) id,
      ];
      expect(ids.toSet(), hasLength(ids.length));
      expect(ids.toSet(), symbolPictures.keys.toSet());
      expect(ids.first, defaultOf(MapSymbol.feeder));

      final defaultTile = pictureTile(defaultOf(MapSymbol.feeder));
      expect(
        find.descendant(
          of: defaultTile,
          matching: find.text(MapIconsTexts.defaultPicture),
        ),
        findsOneWidget,
      );
      expect(find.text(MapIconsTexts.defaultPicture), findsOneWidget);
      // The barrel is current: a check, not color alone.
      expect(
        find.descendant(
          of: pictureTile(barrel),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(tester.widget<ListTile>(pictureTile(barrel)).selected, isTrue);
      expect(tester.widget<ListTile>(defaultTile).selected, isFalse);
      // Each tile draws its picture on the feeder's disc.
      expect(
        tester
            .widget<FeatureBadge>(
              find.descendant(
                of: pictureTile(silo),
                matching: find.byType(FeatureBadge),
              ),
            )
            .activity,
        Activity.supplementalFood,
      );

      await scrollTo(tester, resetButton);
      expect(tester.widget<OutlinedButton>(resetButton).onPressed, isNotNull);
      expect(
        find.descendant(
          of: resetButton,
          matching: find.text(MapIconsTexts.reset),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S04-9 AC7: tapping a picture saves it and returns to the '
        'list, which shows it at once', (tester) async {
      final (f, _, b) = await twoRanches();
      await pumpApp(tester, f);
      await openMapIcons(tester, b.property.id);
      expect(rowChanged(MapSymbol.feeder), isFalse);
      await openPicker(tester, MapSymbol.feeder);
      await tester.tap(pictureTile(silo));
      await tester.pumpAndSettle();
      expect(find.byType(MapIconPickerScreen), findsNothing);
      expect(find.byType(MapIconsScreen), findsOneWidget);
      expect(rowPicture(tester, MapSymbol.feeder), silo);
      expect(rowChanged(MapSymbol.feeder), isTrue);
      expect(await storedPictures(f, b.property.id), {'feeder': silo});

      // A picture from "All icons".
      await openPicker(tester, MapSymbol.feeder);
      const pick = 'mdi:tent';
      await scrollTo(tester, pictureTile(pick));
      await tester.tap(pictureTile(pick));
      await tester.pumpAndSettle();
      expect(rowPicture(tester, MapSymbol.feeder), pick);
      expect(await storedPictures(f, b.property.id), {'feeder': pick});
    });

    testWidgets('S04-9 AC7: tapping the default resets; "Reset to default" '
        'is on only when changed, and resets', (tester) async {
      final (f, a, _) = await twoRanches();
      await pumpApp(tester, f);
      await openMapIcons(tester, a.property.id);

      // Tapping the default.
      await openPicker(tester, MapSymbol.feeder);
      await tester.tap(pictureTile(defaultOf(MapSymbol.feeder)));
      await tester.pumpAndSettle();
      expect(find.byType(MapIconPickerScreen), findsNothing);
      expect(rowPicture(tester, MapSymbol.feeder), defaultOf(MapSymbol.feeder));
      expect(rowChanged(MapSymbol.feeder), isFalse);
      expect((await storedPictures(f, a.property.id))['feeder'], isNull);
      expect(
        (await storedPictures(f, a.property.id)).containsKey('feeder'),
        isTrue,
      );

      // "Reset to default", off for an unchanged symbol.
      await openPicker(tester, MapSymbol.feeder);
      await scrollTo(tester, resetButton);
      expect(tester.widget<OutlinedButton>(resetButton).onPressed, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // On for a changed one; it resets and returns.
      await openPicker(tester, MapSymbol.predatorControl);
      await scrollTo(tester, resetButton);
      await tester.tap(resetButton);
      await tester.pumpAndSettle();
      expect(find.byType(MapIconsScreen), findsOneWidget);
      expect(find.byType(MapIconPickerScreen), findsNothing);
      await scrollTo(tester, iconRow(MapSymbol.predatorControl));
      expect(
        rowPicture(tester, MapSymbol.predatorControl),
        defaultOf(MapSymbol.predatorControl),
      );
      expect(rowChanged(MapSymbol.predatorControl), isFalse);
      expect(await storedPictures(f, a.property.id), {
        'feeder': null,
        'predatorControl': null,
      });
    });

    testWidgets('S04-9 AC7: Back changes nothing', (tester) async {
      final (f, a, _) = await twoRanches();
      final before = await storedPictures(f, a.property.id);
      await pumpApp(tester, f);
      await openMapIcons(tester, a.property.id);
      await openPicker(tester, MapSymbol.feeder);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MapIconsScreen), findsOneWidget);
      expect(rowPicture(tester, MapSymbol.feeder), barrel);
      expect(await storedPictures(f, a.property.id), before);
    });

    testWidgets('S04-9 AC7: a write that fails says "The icon couldn\'t be '
        'saved. Try again." and stays on the picker', (tester) async {
      final (f, a, _) = await twoRanches();
      final before = await storedPictures(f, a.property.id);
      await pumpApp(
        tester,
        f,
        extra: [
          mapSymbolChoiceRepositoryProvider.overrideWithValue(
            FailingChoices(
              f.app.db,
              clock: f.app.clock,
              currentUserId: () async => 'local:test-user',
            ),
          ),
        ],
      );
      await openMapIcons(tester, a.property.id);
      await openPicker(tester, MapSymbol.feeder);
      await tester.tap(pictureTile(silo));
      await tester.pumpAndSettle();
      expect(
        find.text("The icon couldn't be saved. Try again."),
        findsOneWidget,
      );
      expect(find.byType(MapIconPickerScreen), findsOneWidget);
      // Still usable: the tiles are on again.
      expect(tester.widget<ListTile>(pictureTile(silo)).enabled, isTrue);
      await scrollTo(tester, resetButton);
      await tester.tap(resetButton);
      await tester.pumpAndSettle();
      expect(find.byType(MapIconPickerScreen), findsOneWidget);
      expect(await storedPictures(f, a.property.id), before);
    });
  });

  group("S04-9 AC8: a stored id this build doesn't have", () {
    testWidgets('S04-9 AC8: the row shows the default and isn\'t "Changed", '
        'the summary leaves it out, "Reset to default" is off, and the '
        'stored text stays until a picture is picked', (tester) async {
      final f = FeatureTestApp();
      final a = await ranch(f, 'Home Ranch', current: true);
      const newer = 'game-icons:a-newer-picture';
      await f.app.db
          .into(f.app.db.mapSymbolChoices)
          .insert(
            MapSymbolChoicesCompanion.insert(
              id: mapSymbolChoiceId(a.property.id, 'feeder'),
              createdAt: DateTime.utc(2026, 12, 1),
              createdBy: 'other-user',
              updatedAt: DateTime.utc(2026, 12, 1),
              updatedBy: 'other-user',
              propertyId: a.property.id,
              symbol: 'feeder',
              picture: const Value(newer),
            ),
          );
      await pumpApp(tester, f);

      await openMapTab(tester);
      expect(scenePicture(f, a.feeder), defaultOf(MapSymbol.feeder));

      await pushTo(tester, AppRoutes.propertyDetails(a.property.id));
      await tester.ensureVisible(find.byKey(const ValueKey('map-icons-row')));
      expect(find.text('App defaults'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('map-icons-row')));
      await tester.pumpAndSettle();

      expect(rowPicture(tester, MapSymbol.feeder), defaultOf(MapSymbol.feeder));
      expect(rowChanged(MapSymbol.feeder), isFalse);
      await openPicker(tester, MapSymbol.feeder);
      expect(
        find.descendant(
          of: pictureTile(defaultOf(MapSymbol.feeder)),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      await scrollTo(tester, resetButton);
      expect(tester.widget<OutlinedButton>(resetButton).onPressed, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(await storedPictures(f, a.property.id), {'feeder': newer});

      // Picking a picture replaces it.
      await openPicker(tester, MapSymbol.feeder);
      await tester.tap(pictureTile(barrel));
      await tester.pumpAndSettle();
      expect(await storedPictures(f, a.property.id), {'feeder': barrel});
      expect(rowChanged(MapSymbol.feeder), isTrue);
    });
  });

  group('S04-9 AC10: 320 dp with 2.0x text', () {
    Future<FeatureTestApp> setUpLarge(
      WidgetTester tester,
      Brightness brightness,
    ) async {
      final fonts = materialFonts();
      if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
      await tester.runAsync(() => loadRoboto(fonts));
      tester.view.physicalSize = const Size(320, 640) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final (f, _, _) = await twoRanches();
      return f;
    }

    /// Moves the list so no row is half under the app bar: the contrast
    /// guideline would read a half-covered row's text against the bar.
    Future<void> unclipTop(WidgetTester tester) async {
      final barBottom = tester.getRect(find.byType(AppBar)).bottom;
      final rows = find.byWidgetPredicate(
        (w) => switch (w.key) {
          ValueKey<String>(:final value) => value.startsWith('map-icon'),
          _ => false,
        },
      );
      for (final element in rows.evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        if (rect.top < barBottom && rect.bottom > barBottom) {
          await tester.drag(
            find.byType(ListView).last,
            Offset(0, barBottom - rect.top),
          );
          await tester.pumpAndSettle();
          return;
        }
      }
    }

    Future<void> meetsGuidelines(WidgetTester tester) async {
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    void noClippedText(WidgetTester tester, Finder within) {
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.descendant(of: within, matching: find.byType(RichText)),
      )) {
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: '${paragraph.text}',
        );
      }
    }

    for (final brightness in Brightness.values) {
      testWidgets('S04-9 AC10 (${brightness.name}): the list: nothing '
          'overflows, every row is at least 48 dp and reachable, and it '
          'passes the guidelines', (tester) async {
        final f = await setUpLarge(tester, brightness);
        final a = (await f.app.properties.getAll()).firstWhere(
          (p) => p.name == 'Home Ranch',
        );
        await pumpApp(tester, f);
        await openMapIcons(tester, a.id);
        await meetsGuidelines(tester);
        for (final row in mapIconRows()) {
          await scrollTo(tester, iconRow(row.symbol));
          expect(
            tester.getSize(iconRow(row.symbol)).height,
            greaterThanOrEqualTo(48),
          );
          noClippedText(tester, iconRow(row.symbol));
          expect(tester.takeException(), isNull);
        }
        await unclipTop(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('S04-9 AC10 (${brightness.name}): the picker: nothing '
          'overflows, every tile is at least 48 dp and reachable, says its '
          'label (told apart as Q175 says) and when it is current, and it '
          'passes the guidelines', (tester) async {
        final semantics = tester.ensureSemantics();
        final f = await setUpLarge(tester, brightness);
        final a = (await f.app.properties.getAll()).firstWhere(
          (p) => p.name == 'Home Ranch',
        );
        await pumpApp(tester, f);
        await openMapIcons(tester, a.id);
        await openPicker(tester, MapSymbol.feeder);
        await meetsGuidelines(tester);
        final current = tester.getSemantics(pictureTile(barrel));
        expect(current.label, contains('Barrel'));
        expect(current, isSemantics(isSelected: true, isButton: true));
        expect(
          tester.getSemantics(pictureTile(silo)),
          isSemantics(isSelected: false),
        );
        for (final id in pickerOrder(tester)) {
          final tile = id.startsWith('[')
              ? find.byKey(ValueKey(id.substring(1, id.length - 1)))
              : pictureTile(id);
          await scrollTo(tester, tile);
          expect(tester.getSize(tile).height, greaterThanOrEqualTo(48));
          noClippedText(tester, tile);
          if (!id.startsWith('[')) {
            expect(
              tester.getSemantics(tile).label,
              startsWith(spokenPictureLabel(symbolPictures[id]!)),
              reason: id,
            );
          }
          if (id == 'mdi:corn') {
            expect(tester.getSemantics(tile).label, startsWith('Corn, 3 of 3'));
          }
          expect(tester.takeException(), isNull);
        }
        await unclipTop(tester);
        await meetsGuidelines(tester);
        semantics.dispose();
      });

      testWidgets('S04-9 AC10 (${brightness.name}): the legend card with '
          '"Change icons" beside "Close legend" passes the same', (
        tester,
      ) async {
        final f = await setUpLarge(tester, brightness);
        await pumpApp(tester, f);
        await openMapTab(tester);
        await openLegend(tester);
        final change = find.widgetWithText(TextButton, LegendTexts.changeIcons);
        final close = find.widgetWithText(TextButton, LegendTexts.close);
        await tester.ensureVisible(close);
        await tester.pumpAndSettle();
        expect(change, findsOneWidget);
        expect(close, findsOneWidget);
        expect(tester.getSize(change).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(close).height, greaterThanOrEqualTo(48));
        noClippedText(tester, find.byType(MapLegendCard));
        await meetsGuidelines(tester);
      });
    }
  });
}
