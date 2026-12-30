// S17-2: "For (species)" on the map form of a nest box or a bat house, the
// species picker with box species first, and "For Eastern bluebird" on the
// place's sheet (nest box design 5.2; D109).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_fact_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart'
    show BoxFinding, BoxStatuses;
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';

import '../../support/census_helpers.dart' show CensusData;
import '../../support/feature_helpers.dart';
import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

final _field = find.byKey(const ValueKey('feature-for-species'));
final _clear = find.byKey(const ValueKey('feature-for-species-clear'));
final _line = find.byKey(const ValueKey('feature-sheet-for-species'));

Finder _first(String key) => find.byKey(ValueKey('species-box-first-$key'));

Finder _inField(String text) =>
    find.descendant(of: _field, matching: find.text(text));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) =>
    _tap(tester, find.widgetWithText(FilledButton, FeatureFormTexts.save));

Future<void> _chooseType(WidgetTester tester, String label) async {
  await _tap(tester, find.byKey(const ValueKey('feature-type')));
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// "Home Ranch" with a place "Box 1" of [type].
class _World {
  final map = FeatureTestApp();
  late final facts = FeatureFactRepository(
    map.db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );
  late final String ranch;
  late final String box;

  Future<void> start(
    WidgetTester tester, {
    MapFeatureType type = MapFeatureType.nestBox,
    String? target,
  }) async {
    useTallScreen(tester);
    ranch = (await map.property('Home Ranch')).id;
    box = (await map.add(
      ranch,
      'Box 1',
      PointGeometry(gp(30.75102, -98.67541)),
      type: type,
    )).id;
    if (target != null) {
      await facts.set(box, FeatureFactKeys.targetSpecies, target);
    }
    await map.pump(tester);
    await openMapTab(tester);
  }

  Future<void> openSheet(WidgetTester tester) async {
    map.surface.tapFeature(box);
    await tester.pumpAndSettle();
  }

  Future<void> openForm(WidgetTester tester) async {
    await pushTo(tester, AppRoutes.editMapFeature(box));
    await tester.pumpAndSettle();
  }

  Future<String?> target() => facts.get(box, FeatureFactKeys.targetSpecies);
}

void main() {
  testWidgets('S17-2: a species is chosen on the form, box species first, '
      'saved with the place, and read on its sheet; cleared, the line goes', (
    tester,
  ) async {
    final w = _World();
    await w.start(tester);
    await w.openSheet(tester);
    expect(_line, findsNothing);
    await _tap(tester, find.text('Edit'));
    expect(_inField(FeatureFormTexts.noSpecies), findsOneWidget);
    expect(_clear, findsNothing);

    await _tap(tester, _field);
    expect(find.byType(SpeciesPicker), findsOneWidget);
    await _tap(tester, _first('eastern_bluebird'));
    expect(_inField('Eastern bluebird'), findsOneWidget);
    expect(await w.target(), isNull);
    await _save(tester);
    expect(await w.target(), 'eastern_bluebird');
    expect(
      find.descendant(of: _line, matching: find.text('For Eastern bluebird')),
      findsOneWidget,
    );

    await _tap(tester, find.text('Edit'));
    await _tap(tester, _clear);
    expect(_inField(FeatureFormTexts.noSpecies), findsOneWidget);
    await _save(tester);
    expect(await w.target(), isNull);
    expect(_line, findsNothing);
  });

  testWidgets('S17-2: a bat house with nothing set is for bats, on the form '
      'and the sheet, and nothing is stored', (tester) async {
    final w = _World();
    await w.start(tester, type: MapFeatureType.batHouse);
    await w.openSheet(tester);
    expect(
      find.descendant(of: _line, matching: find.text('For Bats')),
      findsOneWidget,
    );
    await _tap(tester, find.text('Edit'));
    expect(_inField('Bats'), findsOneWidget);
    expect(_clear, findsNothing);
    await _save(tester);
    expect(await w.map.db.select(w.map.db.featureFacts).get(), isEmpty);
  });

  testWidgets('S17-2: only a box asks; a type changed away and back keeps the '
      'species, and a place saved as something else says nothing of it', (
    tester,
  ) async {
    final w = _World();
    await w.start(tester, target: 'wood_duck');
    await w.openForm(tester);
    expect(_inField('Wood duck'), findsOneWidget);
    await _chooseType(tester, 'Feeder');
    expect(_field, findsNothing);
    await _chooseType(tester, 'Nest box or bird house');
    expect(_inField('Wood duck'), findsOneWidget);
    await _chooseType(tester, 'Feeder');
    await _save(tester);
    expect(await w.target(), 'wood_duck');
    await w.openSheet(tester);
    expect(_line, findsNothing);
  });

  testWidgets('S17-2: a new nest box is added with its species', (
    tester,
  ) async {
    final w = _World();
    await w.start(tester);
    await pushTo(
      tester,
      AppRoutes.newMapFeature(
        w.ranch,
        geometry: toGeoJson(PointGeometry(gp(30.76, -98.66))),
      ),
    );
    await tester.pumpAndSettle();
    expect(_field, findsNothing);
    await _chooseType(tester, 'Nest box or bird house');
    await _tap(tester, _field);
    await _tap(tester, _first('purple_martin'));
    await _save(tester);
    final facts = await w.facts.getForProperty(
      w.ranch,
      FeatureFactKeys.targetSpecies,
    );
    expect(facts.values, ['purple_martin']);
    expect(facts.keys, isNot(contains(w.box)));
  });

  testWidgets('S17-2 (D31): a species chosen is a change Back asks about', (
    tester,
  ) async {
    final w = _World();
    await w.start(tester);
    await w.openForm(tester);
    await _tap(tester, _field);
    await _tap(tester, _first('barn_owl'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
  });

  testWidgets("S17-2: the box's picker offers the file's box species first, "
      'each once, then the species counted and the rest; one picked is not '
      'listed for the property', (tester) async {
    useTallScreen(tester);
    final h = await speciesHarness(TestApp());
    await h.pump(tester, boxSpeciesFirst: true);
    await h.openPicker(tester);
    final bluebird = _first('eastern_bluebird');
    final deer = find.byKey(const ValueKey('species-pick-white_tailed_deer'));
    expect(
      tester.getTopLeft(bluebird).dy,
      lessThan(tester.getTopLeft(deer).dy),
    );
    expect(_first('white_tailed_deer'), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('species-more')));
    await openSpeciesGroups(tester, find.byType(SpeciesPicker));
    final list = find
        .descendant(
          of: find.byType(SpeciesPicker),
          matching: find.byType(Scrollable),
        )
        .first;
    final below = <String>{};
    final position = tester.state<ScrollableState>(list).position;
    while (true) {
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile))) {
        if (tile.key case ValueKey<String>(:final value)
            when value.startsWith('species-more-') ||
                value.startsWith('species-pick-')) {
          below.add(value);
        }
      }
      if (position.pixels >= position.maxScrollExtent) break;
      position.jumpTo(
        (position.pixels + 300).clamp(0, position.maxScrollExtent),
      );
      await tester.pumpAndSettle();
    }
    expect(below, contains('species-more-house_sparrow'));
    expect(below, isNot(contains('species-more-eastern_bluebird')));
    position.jumpTo(0);
    await tester.pumpAndSettle();
    await _tap(tester, bluebird);
    expect(h.picked.single?.key, 'eastern_bluebird');
    expect(await h.app.db.select(h.app.db.propertySpecies).get(), isEmpty);
  });

  for (final brightness in Brightness.values) {
    testWidgets('S17-2: at 320 dp and 2.0x text the field fits, with 48 dp '
        'targets (${brightness.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      final w = _World();
      await w.start(tester, target: 'black_bellied_whistling_duck');
      await useNarrowLargeText(tester, brightness);
      await w.openForm(tester);
      await tester.ensureVisible(_field);
      await tester.pumpAndSettle();
      await expectGuidelines(tester);
      expectNoClippedText(tester, _field);
      semantics.dispose();
    });
  }

  testWidgets("S17-7: a box's sheet has its last check, and the year when it "
      'was checked more than once; last year\'s check has its year', (
    tester,
  ) async {
    final w = _World();
    await w.start(tester);
    final census = CensusData(w.map.db);
    Future<void> check(DateTime date, BoxFinding finding) async {
      final entry = await census.entryService.add(
        census.countEntry(w.ranch, date: date),
      );
      await census.entryService.boxChecks.save(entry.id, w.box, finding);
    }

    String? line(int i) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(ValueKey('feature-sheet-box-$i')),
            matching: find.byType(Text),
          ),
        )
        .data;
    final second = find.byKey(const ValueKey('feature-sheet-box-1'));

    await w.openSheet(tester);
    expect(find.byKey(const ValueKey('feature-sheet-box-0')), findsNothing);
    await check(
      DateTime.utc(2025, 5, 1),
      BoxFinding(status: BoxStatuses.empty),
    );
    await tester.pumpAndSettle();
    expect(line(0), 'Last check May 1, 2025: Empty');
    expect(second, findsNothing);

    BoxFinding bluebird(String status, {int? eggs, int? young}) => BoxFinding(
      status: status,
      speciesKey: 'eastern_bluebird',
      eggs: eggs,
      young: young,
    );
    await check(DateTime.utc(2026, 3, 14), bluebird(BoxStatuses.eggs, eggs: 4));
    await check(
      DateTime.utc(2026, 4, 2),
      bluebird(BoxStatuses.young, eggs: 1, young: 3),
    );
    await tester.pumpAndSettle();
    expect(line(0), 'Last check Apr 2: Eastern bluebird · 1 egg · 3 young');
    expect(
      line(1),
      '2026: 2 checks · Eastern bluebird · 1 nest · 4 eggs · 3 young',
    );
  });
}
