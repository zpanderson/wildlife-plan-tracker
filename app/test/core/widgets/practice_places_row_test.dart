// S15-7, S15-9: the "Places" of a practice (core/widgets/
// practice_places_row.dart) on the wizard's Practices step and on the Plan
// screen, and the line they become on Review (core/widgets/plan_summary.dart).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/practice_places_row.dart';
import 'package:wildlife_plan_tracker/features/import/practices_step.dart';
import 'package:wildlife_plan_tracker/features/map/choose_places_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/plan_edit_helpers.dart' show nextStep, useTallScreen;
import '../../support/practice_places_helpers.dart';
import '../../support/test_app.dart' show tapVisible;

final _useAll = find.byKey(const ValueKey('places-use-all'));

/// The step's row of [ranch]'s practice number [i].
Finder _stepRow(PlacesRanch ranch, [int i = 0]) =>
    placesRowOf(find.byKey(ValueKey('places-${ranch.practices[i].id}')));

/// The Plan screen's.
Finder _planRow(PlacesRanch ranch, [int i = 0]) => placesRowOf(
  find.byKey(ValueKey('plan-practice-${ranch.practices[i].practiceKey}')),
);

Future<void> _openStep(WidgetTester tester, PlacesRanch ranch) async {
  await ranch.map.pump(tester);
  await pushTo(tester, AppRoutes.importPlan(ranch.property.id));
  expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
}

Future<void> _openPlan(WidgetTester tester, PlacesRanch ranch) async {
  await ranch.map.pump(tester);
  await pushTo(tester, AppRoutes.plan(ranch.property.id));
}

void main() {
  group('S15-7: the Practices step', () {
    testWidgets('S15-7: each practice says its places against its target, '
        'what is on the map, or that nothing is; Next never waits for one', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([
        foodPlots(),
        feederPractice(),
        PracticeFields(
          activity: Activity.supplementalFood,
          description: 'Nest boxes',
          unit: PracticeUnit.each,
          catalogKey: 'nest_boxes',
        ),
      ]);
      final north = await ranch.plot('North plot');
      final creek = await ranch.plot('Creek plot', small: true);
      for (var i = 1; i <= 6; i++) {
        await ranch.feeder('Feeder $i');
      }
      await ranch.choose(ranch.practices.first.practiceKey, [north, creek]);
      await _openStep(tester, ranch);

      expect(find.text(placesOptionalText), findsOneWidget);
      expect(rowTexts(tester, _stepRow(ranch)), [
        'Places',
        "Creek plot, North plot · 6.5 of the plan's 8 acres",
      ]);
      expect(rowTexts(tester, _stepRow(ranch, 1)), [
        'Places',
        'None chosen. 6 feeders are on the map.',
      ]);
      expect(rowTexts(tester, _stepRow(ranch, 2)), ['Places', 'None chosen']);
      expect(_useAll, findsOneWidget);
      expect(await ranch.placesOf(ranch.practices[1].practiceKey), isEmpty);
      await nextStep(tester);
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
    });

    testWidgets('S15-7: with no place on the map there is nothing to use', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([foodPlots()]);
      await _openStep(tester, ranch);
      expect(rowTexts(tester, _stepRow(ranch)), [
        'Places',
        'None on the map yet',
      ]);
      expect(_useAll, findsNothing);
    });

    testWidgets('S15-7: "Use all 6" chooses them at once, and goes', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([feederPractice()]);
      await ranch.plot('North plot');
      final ids = {
        for (var i = 1; i <= 6; i++) await ranch.feeder('Feeder $i'),
      };
      await _openStep(tester, ranch);
      await tapVisible(tester, find.text('Use all 6'));
      final key = ranch.practices.single.practiceKey;
      expect(await ranch.placesOf(key), ids);
      expect(_useAll, findsNothing);
      expect(
        rowTexts(tester, _stepRow(ranch)).last,
        'Feeder 1 and 5 more · 6 feeders',
      );
    });

    testWidgets('S15-7: the row opens "Choose places" with its places ticked '
        "and the plan's number; Done writes them, Back doesn't", (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([foodPlots()]);
      final north = await ranch.plot('North plot');
      final creek = await ranch.plot('Creek plot', small: true);
      final key = ranch.practices.single.practiceKey;
      await ranch.choose(key, [north]);
      await _openStep(tester, ranch);
      await tapVisible(tester, _stepRow(ranch));
      expect(find.text('Places for Warm-season food plots'), findsOneWidget);
      expect(
        find.text('4.5 acres chosen. Your plan says 8 acres.'),
        findsOneWidget,
      );
      await tickPlaces(tester, [creek]);
      await pageBackDiscarding(tester);
      expect(await ranch.placesOf(key), {north});

      await tapVisible(tester, _stepRow(ranch));
      await tickPlaces(tester, [creek]);
      await donePlaces(tester);
      expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
      expect(await ranch.placesOf(key), {north, creek});
      expect(rowTexts(tester, _stepRow(ranch)).last, contains('Creek plot'));
    });

    testWidgets('S15-7: a choice that can\'t be written says so and changes '
        'nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([foodPlots()]);
      final north = await ranch.plot('North plot');
      await _openStep(tester, ranch);
      await tapVisible(tester, _stepRow(ranch));
      await tickPlaces(tester, [north]);
      // The practice goes meanwhile, as sync may make it.
      await ranch.map.app.plans.deletePractice(ranch.practices.single.id);
      await donePlaces(tester);
      expect(find.text(PracticePlacesTexts.saveFailed), findsOneWidget);
      expect(await ranch.placesOf(ranch.practices.single.practiceKey), isEmpty);
    });

    testWidgets('S15-7: Review names the places, else the plan\'s words', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([
        foodPlots(location: 'North pasture'),
        foodPlots(description: 'Cool-season plots', location: 'Creek bottom'),
      ]);
      final ids = [
        for (final name in ['Plot 1', 'Plot 2', 'Plot 10'])
          await ranch.plot(name),
      ];
      await ranch.choose(ranch.practices.first.practiceKey, ids);
      await _openStep(tester, ranch);
      await nextStep(tester);
      expect(find.text('Plot 1 and 2 more'), findsOneWidget);
      expect(find.text('North pasture'), findsNothing);
      expect(find.text('Creek bottom'), findsOneWidget);
    });

    testWidgets('S15-7: discarding the import keeps the places and drops '
        'their use', (tester) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([foodPlots()]);
      final north = await ranch.plot('North plot');
      final key = ranch.practices.single.practiceKey;
      await ranch.choose(key, [north]);
      await _openStep(tester, ranch);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard import'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(await ranch.placesOf(key), isEmpty);
      expect((await ranch.places()).single.deletedAt, isNull);
    });
  });

  group('S15-7: Edit plan', () {
    testWidgets('S15-7 (D102): with only places changed it still asks '
        '"Discard this edit?", says they are kept, and keeps them', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([foodPlots()], saved: true);
      final north = await ranch.plot('North plot');
      final draft = await ranch.map.app.plans.startEdit(ranch.property.id);
      await ranch.map.app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(importStep: Value(4)),
      );
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.editPlan(ranch.property.id));
      await tapVisible(tester, _useAll);
      final key = ranch.practices.single.practiceKey;
      expect(await ranch.placesOf(key), {north});
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this edit?'), findsOneWidget);
      expect(
        find.textContaining('So are places you chose or drew'),
        findsOneWidget,
      );
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(await ranch.placesOf(key), {north});
      expect(await ranch.map.app.plans.getEditDraft(ranch.property.id), isNull);
      expect(
        await ranch.map.app.plans.getVersions(ranch.property.id),
        hasLength(1),
      );
    });
  });

  group('S15-9: the Plan screen', () {
    testWidgets('S15-9: the line opens "Choose places" and Done saves it: no '
        'draft, no new version, also with work logged', (tester) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([
        foodPlots(location: 'North pasture'),
      ], saved: true);
      final north = await ranch.plot('North plot');
      final practice = ranch.practices.single;
      await ranch.map.app.logWork(
        propertyId: ranch.property.id,
        practice: practice,
        date: DateTime.utc(2026, 3, 10),
        amount: 2,
      );
      final before = '${await ranch.versions()}';
      await _openPlan(tester, ranch);
      expect(rowTexts(tester, _planRow(ranch)), ['Places', 'North pasture']);
      await tapVisible(tester, _planRow(ranch));
      expect(find.byType(ChoosePlacesScreen), findsOneWidget);
      await tickPlaces(tester, [north]);
      await donePlaces(tester);
      expect(rowTexts(tester, _planRow(ranch)), [
        'Places',
        "North plot · 4.5 of the plan's 8 acres",
      ]);
      expect(await ranch.placesOf(practice.practiceKey), {north});
      expect('${await ranch.versions()}', before);
      expect(find.text('Unsaved plan changes'), findsNothing);
    });

    testWidgets("S15-9: with no plan's words it offers what is on the map", (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await PlacesRanch.make([feederPractice()], saved: true);
      final ids = {await ranch.feeder('Feeder 1'), await ranch.feeder('F 2')};
      await _openPlan(tester, ranch);
      expect(
        rowTexts(tester, _planRow(ranch)).last,
        'None chosen. 2 feeders are on the map.',
      );
      await tapVisible(tester, find.text('Use all 2'));
      expect(await ranch.placesOf(ranch.practices.single.practiceKey), ids);
    });
  });

  for (final (name, width, scale) in [
    ('393 dp', 393.0, 1.0),
    ('320 dp and 2.0x text', 320.0, 2.0),
  ]) {
    testWidgets('S15-7, S15-9: 20 practices with long names at $name: every '
        'row stacks or fits, and is at least 48 dp', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 640);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final ranch = await PlacesRanch.make([
        for (var i = 1; i <= 20; i++)
          i.isEven
              ? feederPractice()
              : foodPlots(
                  description:
                      'Establish and maintain warm-season food plots along '
                      'the creek bottom and the old hay field, number $i',
                ),
      ], saved: false);
      final long = [
        for (var i = 1; i <= 3; i++)
          await ranch.plot('The long plot by the old windmill $i'),
      ];
      for (var i = 1; i <= 12; i++) {
        await ranch.feeder('Feeder $i');
      }
      await ranch.choose(ranch.practices.first.practiceKey, long);
      await _openStep(tester, ranch);
      for (var i = 0; i < 20; i++) {
        final row = _stepRow(ranch, i);
        await tester.ensureVisible(row);
        await tester.pump();
        expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
        expect(tester.getRect(row).right, lessThanOrEqualTo(width));
      }
      expect(_useAll, findsNWidgets(19));
      for (final button in _useAll.evaluate()) {
        expect(button.size!.height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
      await tapVisible(tester, _stepRow(ranch, 19));
      expect(find.byType(ChoosePlacesScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
