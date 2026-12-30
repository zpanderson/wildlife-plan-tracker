// S17-5: a nest box check in Log work (nest_box_part.dart) and on the Entry
// screen (nest_box_view.dart), and its line in the lists (nest box design
// 5.5, as sprint 17 changed it).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/features/log/census/box_check_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/feature_helpers.dart';
import '../../../support/home_helpers.dart';
import '../../../support/nest_box_helpers.dart';

final _today = DateTime.utc(2026, 11, 28);

Finder get _part => key('census-part-nestBoxCheck');
Finder get _placesRow => key('places-row');

/// What the row of box [id] says of the round.
String? _found(WidgetTester tester, String id) =>
    textAt(tester, 'round-box-finding-$id');

/// The boxes listed, top to bottom.
List<String> _listed(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(
    find.byWidgetPredicate(
      (w) =>
          w is ListTile &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('round-box-'),
    ),
  ))
    (tile.title! as Text).data!,
];

Future<void> _openForm(WidgetTester tester, BoxRanch ranch) => pushTo(
  tester,
  AppRoutes.logPractice(ranch.nestBoxChecks.practiceKey, dateToday: true),
);

void main() {
  group('S17-5: Log work', () {
    testWidgets('S17-5: "Nest box checks" opens as a nest box check: the '
        'date, observers, the boxes to pick, "Boxes" and "Check boxes"; no '
        '"Location on map"; it counts as 1', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final ten = await ranch.box('Box 10');
      final two = await ranch.box('Box 2', target: bluebird);
      final bats = await ranch.box(
        'Bat house 1',
        type: MapFeatureType.batHouse,
      );
      await ranch.map.pump(tester);
      await _openForm(tester, ranch);

      expect(_part, findsOneWidget);
      expect(censusRow, findsNothing);
      expect(find.text('Observers'), findsOneWidget);
      expect(find.text('Nest boxes on the map'), findsOneWidget);
      expect(key('location-on-map'), findsNothing);
      expect(checkBoxes, findsOneWidget);
      expect(_listed(tester), ['Bat house 1', 'Box 2', 'Box 10']);
      expect(find.text('For Eastern bluebird'), findsOneWidget);
      expect(find.text('For Bats'), findsOneWidget);
      for (final box in [ten, two, bats]) {
        expect(_found(tester, box), 'Not checked');
      }
      await tapShown(tester, moreDetails);
      final amount = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Counts as'),
      );
      expect(amount.controller!.text, '1');
    });

    testWidgets('S17-5: "Add counts or a harvest record" offers it on other '
        'census work, and no other activity has the row', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final box = await ranch.box('Box 1');
      await ranch.map.pump(tester);
      await pushTo(
        tester,
        AppRoutes.logPractice(ranch.practices[1].practiceKey),
      );
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.nestBoxCheck));
      await tester.pumpAndSettle();
      expect(_part, findsOneWidget);
      await tapShown(tester, checkBoxes);
      expect(find.byType(BoxCheckScreen), findsOneWidget);
      await tapShown(tester, status('empty'));
      await tester.tap(saveBox);
      await tester.pumpAndSettle();
      final entry = (await liveEntries(ranch.map.app)).single;
      expect(entry.practiceKey, ranch.practices[1].practiceKey);
      expect((await ranch.found(entry.id)).keys, [box]);

      await goTo(tester, AppRoutes.home);
      await pushTo(
        tester,
        AppRoutes.logUnplannedWork(Activity.supplementalShelter),
      );
      expect(censusRow, findsNothing);
      expect(_part, findsNothing);
    });

    testWidgets('S17-5: unplanned census work can be one: "What was done" is '
        'proposed, and its boxes are picked too', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      await ranch.box('Box 2');
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.nestBoxCheck));
      await tester.pumpAndSettle();
      expect(find.text('Nest box checks'), findsOneWidget);

      await tapShown(tester, _placesRow);
      await tester.tap(find.text('Box 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(_listed(tester), ['Box 1']);
      await tapShown(tester, checkBoxes);
      expect(boxShown(tester), 'Box 1, 1 of 1');
      final entry = (await liveEntries(ranch.map.app)).single;
      expect(entry.description, 'Nest box checks');
      expect(await ranch.map.linked(entry.id), {one});
    });

    testWidgets('S17-5: plain Save saves the round with no box checked', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final box = await ranch.box('Box 1');
      await ranch.map.pump(tester);
      await _openForm(tester, ranch);
      await tapSave(tester);

      final entry = (await liveEntries(ranch.map.app)).single;
      expect(entry.amount, 1);
      expect(await ranch.map.linked(entry.id), isEmpty);
      await goTo(tester, AppRoutes.entries);
      expect(
        textAt(tester, 'entry-census-${entry.id}'),
        'Nest box check · no boxes checked',
      );
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(textAt(tester, 'entry-census-heading'), 'Nest box check');
      expect(
        textAt(tester, 'nest-box-round-line'),
        'Nest box check · no boxes checked',
      );
      expect(_found(tester, box), 'Not checked');
    });

    testWidgets('S17-5: "Check boxes" saves the entry and opens the box '
        'screen in the form\'s place', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      await ranch.map.pump(tester);
      await _openForm(tester, ranch);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Notes'),
        'Warm and still',
      );
      await tapShown(tester, checkBoxes);

      expect(find.byType(BoxCheckScreen), findsOneWidget);
      expect((await liveEntries(ranch.map.app)).single.notes, 'Warm and still');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(_part, findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('S17-5: with no box on the map that day it says so, and has '
        'no "Check boxes"', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.map.pump(tester);
      await _openForm(tester, ranch);
      expect(
        find.text('No nest boxes or bat houses on the map on this date.'),
        findsOneWidget,
      );
      expect(key('places-add'), findsOneWidget);
      expect(checkBoxes, findsNothing);
    });
  });

  group('S17-5: Edit entry', () {
    testWidgets('S17-5: it shows what was found, "Check boxes" goes on, and '
        'Back is the Entry screen', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final two = await ranch.box('Box 2');
      final id = await ranch.round(
        _today,
        boxes: {one, two},
        found: {one: nestOf(bluebird, eggs: 4)},
      );
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.entry(id));
      await pushTo(tester, AppRoutes.editEntry(id));
      expect(_found(tester, one), 'Eastern bluebird · 4 eggs');
      expect(_found(tester, two), 'Not checked');
      await tapShown(tester, checkBoxes);
      expect(boxShown(tester), 'Box 2, 2 of 2');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryScreen), findsOneWidget);
    });

    testWidgets('S17-5: taking a checked box out says its finding goes with '
        'it, and Save removes it', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final two = await ranch.box('Box 2');
      final id = await ranch.round(
        _today,
        found: {one: nestOf(bluebird, eggs: 4), two: emptyBox()},
      );
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(id));
      expect(key('nest-box-taken-out'), findsNothing);
      await tapShown(tester, _placesRow);
      await tester.tap(find.text('Box 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('also deletes what was found in Box 1'),
        findsOneWidget,
      );
      await tapSave(tester);
      expect((await ranch.found(id)).keys, [two]);
    });
  });

  group('S17-5: the Entry screen', () {
    testWidgets('S17-5: the round\'s line, each box with its finding, and a '
        'tap opens that box', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1', target: bluebird);
      final two = await ranch.box('Box 2');
      await ranch.box('Box 3');
      final id = await ranch.round(
        _today,
        found: {one: nestOf(bluebird), two: nestOf(houseSparrow, eggs: 2)},
      );
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.entry(id));
      expect(
        textAt(tester, 'nest-box-round-line'),
        'Nest box check · 2 boxes · 2 in use · 1 house sparrow',
      );
      expect(_listed(tester), ['Box 1', 'Box 2']);
      expect(_found(tester, one), 'Eastern bluebird · Nest');
      expect(_found(tester, two), 'House sparrow · 2 eggs');
      expect(
        textAt(tester, 'nest-box-others'),
        '1 other box on the map is not checked.',
      );
      // S17-7: the season comes last, for the year of the round.
      await tester.ensureVisible(key('nest-box-season'));
      expect(find.text('${_today.year} season'), findsOneWidget);
      expect(textAt(tester, 'nest-box-Boxes checked'), '2');
      await tapShown(tester, key('round-box-$two'));
      expect(boxShown(tester), 'Box 2, 2 of 3');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapShown(tester, checkBoxes);
      expect(boxShown(tester), 'Box 3, 3 of 3');
    });

    testWidgets('S17-5: the round has its line in Entries, unplanned too', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(
        _today,
        found: {one: emptyBox()},
        planned: false,
      );
      await ranch.map.pump(tester);
      await goTo(tester, AppRoutes.entries);
      expect(
        textAt(tester, 'entry-census-$id'),
        'Nest box check · 1 box · none in use',
      );
    });

    testWidgets('S17-5: deleting it says its box checks go with it, and '
        '"Undo" brings them back', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(_today, found: {one: emptyBox()});
      await ranch.map.pump(tester);
      await goTo(tester, AppRoutes.entries);
      await tapShown(tester, key('entry-census-$id'));
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Its box checks are deleted with it.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(await liveEntries(ranch.map.app), isEmpty);
      expect(await ranch.found(id), isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await ranch.found(id)).keys, [one]);
    });

    testWidgets('S17-5: deleting one with no box checked says nothing of '
        'checks', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final id = await ranch.round(_today);
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.entry(id));
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('deleted with it'), findsNothing);
    });
  });
}
