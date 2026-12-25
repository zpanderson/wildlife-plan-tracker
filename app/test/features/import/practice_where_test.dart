// S15-7: "Where" in the practice editor (features/import/
// practice_editor_screen.dart): the places ticked for a practice, saved with
// it, and the plan's own words.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/features/import/practice_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/map/choose_places_screen.dart';
import 'package:wildlife_plan_tracker/features/map/draw_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/plan_edit_helpers.dart' show useTallScreen;
import '../../support/practice_places_helpers.dart';
import '../../support/test_app.dart' show tapVisible;

final _editor = find.byType(PracticeEditorScreen);
final _where = find.byKey(const ValueKey('practice-where'));
final _row = placesRowOf(_where);
final _chooseIt = find.byKey(const ValueKey('choose-plan-words'));
final _useMap = find.byKey(const ValueKey('target-use-map'));
Finder _field(String label) => find.widgetWithText(TextFormField, label);
final _words = _field(WhereTexts.planWords);

String _text(WidgetTester tester, Finder field) =>
    tester.widget<TextFormField>(field).controller!.text;

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
  await tester.pumpAndSettle();
}

/// The editor of [ranch]'s only practice.
Future<void> _edit(WidgetTester tester, PlacesRanch ranch) async {
  await ranch.map.pump(tester);
  await pushTo(
    tester,
    AppRoutes.editPractice(ranch.property.id, ranch.practices.single.id),
  );
}

/// The editor of a new practice from the catalog.
Future<void> _add(WidgetTester tester, PlacesRanch ranch) async {
  await ranch.map.pump(tester);
  await pushTo(
    tester,
    AppRoutes.newPractice(
      ranch.property.id,
      Activity.supplementalFood,
      catalogKey: 'food_plots_warm_season',
    ),
  );
  expect(_editor, findsOneWidget);
}

Future<List<PlannedPractice>> _practices(PlacesRanch ranch) =>
    ranch.map.app.plans.getPractices(ranch.version.id);

/// Draws a plot from the open "Choose places" and saves it with its name.
Future<void> _draw(WidgetTester tester, PlacesRanch ranch) async {
  await tapVisible(tester, addPlace);
  expect(find.byType(DrawScreen), findsOneWidget);
  for (final point in [
    gp(30.00, -98.00),
    gp(30.00, -97.99),
    gp(30.01, -97.99),
  ]) {
    ranch.map.surface.tap(point);
    await tester.pump();
  }
  await tester.tap(find.text('Finish'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("S15-7: ticks stay in the editor until its Save; the map's "
      'measure follows them', (tester) async {
    useTallScreen(tester);
    final ranch = await PlacesRanch.make([foodPlots(target: null)]);
    final north = await ranch.plot('North plot');
    final creek = await ranch.plot('Creek plot', small: true);
    final key = ranch.practices.single.practiceKey;
    await ranch.choose(key, [north]);
    await _edit(tester, ranch);
    expect(rowTexts(tester, _row), [
      'Places on the map',
      '1 chosen · 4.5 acres',
      'North plot',
    ]);
    await tapVisible(tester, _row);
    await tickPlaces(tester, [creek]);
    await donePlaces(tester);
    expect(rowTexts(tester, _row), [
      'Places on the map',
      '2 chosen · 6.49 acres',
      'Creek plot, North plot',
    ]);
    expect(await ranch.placesOf(key), {north});
    await tapVisible(tester, _useMap);
    expect(_text(tester, _field('Target amount')), '6.49');
    await _save(tester);
    expect(_editor, findsNothing);
    expect(await ranch.placesOf(key), {north, creek});
    expect((await _practices(ranch)).single.targetAmount, 6.49);
  });

  testWidgets('S15-7: Back with other places ticked asks, and drops them; '
      'with the same ones it asks nothing', (tester) async {
    useTallScreen(tester);
    final ranch = await PlacesRanch.make([foodPlots()]);
    final north = await ranch.plot('North plot');
    final creek = await ranch.plot('Creek plot');
    final key = ranch.practices.single.practiceKey;
    await ranch.choose(key, [north]);
    await _edit(tester, ranch);
    await tapVisible(tester, _row);
    await donePlaces(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_editor, findsNothing);

    await pushTo(
      tester,
      AppRoutes.editPractice(ranch.property.id, ranch.practices.single.id),
    );
    await tapVisible(tester, _row);
    await tickPlaces(tester, [creek]);
    await donePlaces(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(DiscardTexts.text), findsOneWidget);
    await discardChanges(tester);
    expect(await ranch.placesOf(key), {north});
  });

  testWidgets("S15-7: a new practice's ticks are saved with it", (
    tester,
  ) async {
    useTallScreen(tester);
    final ranch = await PlacesRanch.make([]);
    final north = await ranch.plot('North plot');
    await _add(tester, ranch);
    expect(rowTexts(tester, _row), ['Places on the map', 'None chosen']);
    await tapVisible(tester, _row);
    await tickPlaces(tester, [north]);
    await donePlaces(tester);
    expect(await _practices(ranch), isEmpty);
    expect(find.text('Use the map: 4.5 acres'), findsOneWidget);
    await _save(tester);
    final practice = (await _practices(ranch)).single;
    expect(practice.targetAmount, isNull);
    expect(await ranch.placesOf(practice.practiceKey), {north});
  });

  testWidgets("S15-7 (D104): a place drawn from it starts with the plan's "
      'words as its name; discarded, the question says it stays, and it '
      'does', (tester) async {
    useTallScreen(tester);
    final ranch = await PlacesRanch.make([]);
    await _add(tester, ranch);
    await _type(tester, _words, 'Behind the barn');
    await tapVisible(tester, _row);
    expect(find.byType(ChoosePlacesScreen), findsOneWidget);
    await _draw(tester, ranch);
    expect(_text(tester, _field('Name')), 'Behind the barn');
    await _save(tester);
    // The next one is numbered: the name is taken.
    await _draw(tester, ranch);
    expect(_text(tester, _field('Name')), 'Food plot 1');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard').last);
    await tester.pumpAndSettle();
    await donePlaces(tester);
    expect(rowTexts(tester, _row).last, 'Behind the barn');
    expect(_chooseIt, findsNothing, reason: 'it is chosen');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.text(
        "What you changed here won't be saved. Behind the barn stays on the "
        'map.',
      ),
      findsOneWidget,
    );
    await discardChanges(tester);
    expect(await _practices(ranch), isEmpty);
    final place = (await ranch.places()).single;
    expect((place.name, place.deletedAt), ('Behind the barn', null));
  });

  testWidgets("S15-7 (D104): the plan's words that are a place's name offer "
      'it, and only a tap chooses it; the words stay', (tester) async {
    useTallScreen(tester);
    final ranch = await PlacesRanch.make([
      foodPlots(location: 'north  Pasture'),
    ]);
    final pasture = await ranch.plot('North pasture');
    final key = ranch.practices.single.practiceKey;
    await _edit(tester, ranch);
    expect(find.text('"North pasture" is on your map.'), findsOneWidget);
    expect(rowTexts(tester, _row).last, 'None chosen');
    await _type(tester, _words, 'North pasture, east half');
    expect(_chooseIt, findsNothing);
    await _type(tester, _words, 'North pasture');
    await tapVisible(tester, _chooseIt);
    expect(_chooseIt, findsNothing);
    expect(rowTexts(tester, _row).last, 'North pasture');
    expect(_text(tester, _words), 'North pasture');
    expect(await ranch.placesOf(key), isEmpty);
    await _save(tester);
    expect(await ranch.placesOf(key), {pasture});
    expect((await _practices(ranch)).single.location, 'North pasture');
  });

  testWidgets('S15-7: at 320 dp and 2.0x text "Where" stacks and every target '
      'is at least 48 dp', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final ranch = await PlacesRanch.make([
      foodPlots(location: 'The long pasture by the old windmill and the creek'),
    ]);
    await ranch.plot('The long pasture by the old windmill and the creek');
    await ranch.choose(ranch.practices.single.practiceKey, [
      await ranch.plot('The old hay field on the north side of the road'),
    ]);
    await _edit(tester, ranch);
    for (final target in [_row, _chooseIt]) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      expect(tester.getRect(target).right, lessThanOrEqualTo(320));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    expect(tester.takeException(), isNull);
  });
}
