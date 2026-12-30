// S17-6: the box screen (box_check_screen.dart, box_card.dart) and "Check
// this box" on the map (nest box design 1.3, 5.5 and 5.6, as sprint 17
// changed it).
import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';
import 'package:wildlife_plan_tracker/features/log/census/box_check_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/feature_helpers.dart';
import '../../../support/home_helpers.dart';
import '../../../support/nest_box_helpers.dart';
import '../../../support/system_bar_checks.dart' show GuardView;

final _today = DateTime.utc(2026, 11, 28);

/// A phone that never finds where it is.
class _LostLocation implements EntryLocation {
  @override
  Future<LoggedFix?> request() => Completer<LoggedFix?>().future;
}

/// The phone, at Box 2.
class _HereLocation implements EntryLocation {
  @override
  Future<LoggedFix?> request() async =>
      LoggedFix.tryCreate(30.7511, -98.6754, 6);
}

Finder _field(String label) => find.descendant(
  of: key('box-number-$label'),
  matching: find.byType(TextField),
);
String _typed(WidgetTester tester, String label) =>
    tester.widget<TextField>(_field(label)).controller!.text;
Finder _more(String label) => key('box-more-$label');
Finder _fewer(String label) => key('box-fewer-$label');

Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(saveBox);
  await tester.pumpAndSettle();
}

/// The box screen of round [entryId], over the app's first screen.
Future<void> _open(
  WidgetTester tester,
  BoxRanch ranch,
  String entryId, {
  String? box,
}) async {
  await ranch.map.pump(tester);
  await pushTo(tester, AppRoutes.checkBoxes(entryId, box: box));
}

void main() {
  group('S17-6: going through the boxes', () {
    testWidgets('S17-6: every box on the map when none is picked, in order, '
        'from the first not checked; the last ends on the Entry screen', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final ten = await ranch.box('Box 10');
      final two = await ranch.box('Box 2');
      final one = await ranch.box('Box 1');
      final id = await ranch.round(_today, found: {one: emptyBox()});
      await _open(tester, ranch, id);

      expect(boxShown(tester), 'Box 2, 2 of 3');
      expect(find.text('Save and next'), findsOneWidget);
      await tapShown(tester, status('empty'));
      await _tapSave(tester);
      expect((await ranch.found(id))[two]!.status, BoxStatuses.empty);
      expect(boxShown(tester), 'Box 10, 3 of 3');
      expect(find.text('Save and finish'), findsOneWidget);
      await tapShown(tester, status('nest'));
      await _tapSave(tester);
      expect(find.byType(BoxCheckScreen), findsNothing);
      expect(find.byType(EntryScreen), findsOneWidget);
      expect((await ranch.found(id)).keys, containsAll([one, two, ten]));
      expect(
        textAt(tester, 'nest-box-round-line'),
        'Nest box check · 3 boxes · 1 in use',
      );
    });

    testWidgets('S17-6: only the picked boxes, while one of them is not '
        'checked', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      final two = await ranch.box('Box 2');
      final three = await ranch.box('Box 3');
      final id = await ranch.round(_today, boxes: {two, three});
      await _open(tester, ranch, id);
      expect(boxShown(tester), 'Box 2, 1 of 2');
    });

    testWidgets('S17-6: "Skip" writes nothing: a picked box stays, not '
        'checked', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final two = await ranch.box('Box 2');
      final id = await ranch.round(_today, boxes: {one, two});
      await _open(tester, ranch, id);
      await tester.tap(skipBox);
      await tester.pumpAndSettle();
      expect(boxShown(tester), 'Box 2, 2 of 2');
      await tester.tap(skipBox);
      await tester.pumpAndSettle();
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(await ranch.found(id), isEmpty);
      expect(await ranch.map.linked(id), {one, two});
    });

    testWidgets('S17-6: "Previous box" goes back, and shows what was saved', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      await ranch.box('Box 2');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      expect(key('box-previous'), findsNothing);
      await tapShown(tester, status('eggs'));
      await tester.enterText(_field('Eggs'), '5');
      await _tapSave(tester);
      expect(boxShown(tester), 'Box 2, 2 of 2');
      await tester.tap(key('box-previous'));
      await tester.pumpAndSettle();
      expect(boxShown(tester), 'Box 1, 1 of 2');
      expect(chosen(tester, status('eggs')), isTrue);
      expect(_typed(tester, 'Eggs'), '5');
    });

    testWidgets('S17-6: from the Entry screen, finishing goes back to it, '
        'not to a second one', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.entry(id));
      await tapShown(tester, checkBoxes);
      await tapShown(tester, status('empty'));
      await _tapSave(tester);
      expect(find.byType(EntryScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryScreen), findsNothing);
    });

    testWidgets('S17-6: the round\'s date says which boxes are there, and '
        'with none it says so and offers to add one', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      expect(
        find.text('No nest boxes or bat houses on the map on this date.'),
        findsOneWidget,
      );
      expect(key('places-add'), findsOneWidget);
      expect(saveBox, findsNothing);
    });

    testWidgets('S17-6: a round deleted meanwhile says so', (tester) async {
      final ranch = await BoxRanch.make();
      await _open(tester, ranch, 'no-such-entry');
      expect(find.text('This entry was deleted.'), findsOneWidget);
    });
  });

  group('S17-6: the card', () {
    testWidgets('S17-6: an empty box is two taps, and has no species, eggs '
        'or young', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1', target: bluebird);
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      expect(textAt(tester, 'box-for'), 'For Eastern bluebird');
      await tester.tap(status('empty'));
      await tester.pumpAndSettle();
      expect(speciesChip(bluebird), findsNothing);
      expect(_field('Eggs'), findsNothing);
      expect(_field('Young'), findsNothing);
      await _tapSave(tester);
      final finding = (await ranch.found(id))[one]!;
      expect(finding.status, BoxStatuses.empty);
      expect(finding.speciesKey, isNull);
      expect((finding.adults, finding.eggs, finding.young), (null, null, null));
    });

    testWidgets('S17-6: a status never needs a number, and a blank one is '
        'not counted, never 0', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('eggs'));
      expect(find.text('Not counted'), findsNWidgets(2));
      await _tapSave(tester);
      final finding = (await ranch.found(id))[one]!;
      expect((finding.status, finding.eggs), (BoxStatuses.eggs, null));
    });

    testWidgets('S17-6: with nothing chosen, "Save and next" says what is '
        'missing and saves nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await _tapSave(tester);
      expect(
        textAt(tester, 'box-status-error'),
        "Choose what's in the box, or skip it.",
      );
      expect(await ranch.found(id), isEmpty);
      await tapShown(tester, status('nest'));
      expect(key('box-status-error'), findsNothing);
    });

    testWidgets('S17-6: the steppers: 1 from blank, up and down, blank again '
        'below 0; a number can be typed', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('young'));
      expect(tester.widget<IconButton>(_fewer('Young')).onPressed, isNull);
      await tapShown(tester, _more('Young'));
      expect(_typed(tester, 'Young'), '1');
      await tapShown(tester, _fewer('Young'));
      expect(_typed(tester, 'Young'), '0');
      await tapShown(tester, _fewer('Young'));
      expect(_typed(tester, 'Young'), '');
      await tester.enterText(_field('Young'), '4');
      await tester.pumpAndSettle();
      await tapShown(tester, _more('Young'));
      expect(_typed(tester, 'Young'), '5');
      await _tapSave(tester);
      expect((await ranch.found(id))[one]!.young, 5);
    });

    testWidgets('S17-6: "Roosting" counts adults in place of eggs and '
        'young', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final house = await ranch.box(
        'Bat house 1',
        type: MapFeatureType.batHouse,
      );
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      expect(_field('Adults'), findsNothing);
      await tapShown(tester, status('eggs'));
      await tester.enterText(_field('Eggs'), '3');
      await tapShown(tester, status('roost'));
      expect(_field('Eggs'), findsNothing);
      expect(_field('Young'), findsNothing);
      await tapShown(tester, speciesChip('bats'));
      await tester.enterText(_field('Adults'), '40');
      await _tapSave(tester);
      final finding = (await ranch.found(id))[house]!;
      expect((finding.speciesKey, finding.adults), ('bats', 40));
      expect(finding.eggs, isNull);
    });

    testWidgets('S17-6: the last check shows, and its species is '
        'highlighted; its numbers are not proposed', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      await ranch.round(
        DateTime.utc(2026, 11, 14),
        found: {one: nestOf(bluebird, eggs: 4)},
      );
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      expect(
        textAt(tester, 'box-last-check'),
        'Last check Nov 14: Eastern bluebird · 4 eggs',
      );
      expect(chosen(tester, speciesChip(bluebird)), isTrue);
      expect(chosen(tester, status('eggs')), isFalse);
      expect(_typed(tester, 'Eggs'), '');
      // A proposal is no change of the user's: Back leaves at once.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(BoxCheckScreen), findsNothing);
    });

    testWidgets('S17-6: "Not sure" saves no species; "Other" opens the '
        'species picker, box species first', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1', target: bluebird);
      final two = await ranch.box('Box 2');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('nest'));
      await tapShown(tester, speciesChip(bluebird));
      await tapShown(tester, speciesChip('not-sure'));
      expect(chosen(tester, speciesChip(bluebird)), isFalse);
      expect(chosen(tester, speciesChip('not-sure')), isTrue);
      await _tapSave(tester);

      await tapShown(tester, status('nest'));
      await tapShown(tester, speciesChip('other'));
      final picker = tester.widget<SpeciesPicker>(find.byType(SpeciesPicker));
      expect(picker.boxSpeciesFirst, isTrue);
      await tapShown(tester, key('species-box-first-carolina_chickadee'));
      expect(chosen(tester, speciesChip('carolina_chickadee')), isTrue);
      await _tapSave(tester);
      final found = await ranch.found(id);
      expect(found[one]!.speciesKey, isNull);
      expect(found[two]!.speciesKey, 'carolina_chickadee');
    });

    testWidgets('S17-6: what was done and a note are saved', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('empty'));
      await tapShown(tester, key('box-action-cleaned'));
      await tapShown(tester, key('box-action-repaired'));
      await tapShown(tester, key('box-action-repaired'));
      await tapShown(tester, key('box-action-removedPests'));
      await tester.enterText(key('box-note'), ' New door ');
      await _tapSave(tester);
      final finding = (await ranch.found(id))[one]!;
      expect(finding.actions, ['cleaned', 'removedPests']);
      expect(finding.notes, 'New door');
    });
  });

  group('S17-6: a box checked before', () {
    testWidgets('S17-6: it shows what was saved; left as it was it writes '
        'nothing, and a change writes that field alone', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(
        _today,
        found: {
          one: BoxFinding(
            status: BoxStatuses.eggs,
            speciesKey: bluebird,
            eggs: 4,
            actions: const [BoxActions.repaired],
            notes: 'Low on the post',
          ),
        },
      );
      final before = await ranch.writes(id, one);
      await _open(tester, ranch, id, box: one);
      expect(chosen(tester, status('eggs')), isTrue);
      expect(chosen(tester, speciesChip(bluebird)), isTrue);
      expect(chosen(tester, key('box-action-repaired')), isTrue);
      expect(find.text('Low on the post'), findsOneWidget);
      await _tapSave(tester);
      expect(await ranch.writes(id, one), before);

      await tapShown(tester, key('round-box-$one'));
      await tapShown(tester, _more('Eggs'));
      await _tapSave(tester);
      expect((await ranch.found(id))[one]!.eggs, 5);
      expect(await ranch.writes(id, one), before + 1);
    });

    testWidgets('S17-6: a word this build does not know stays (D16)', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(
        _today,
        found: {
          one: BoxFinding(status: 'hatching', actions: const ['painted']),
        },
      );
      await _open(tester, ranch, id, box: one);
      expect(chosen(tester, status('hatching')), isTrue);
      expect(chosen(tester, key('box-action-painted')), isTrue);
      await tapShown(tester, _more('Young'));
      await _tapSave(tester);
      final finding = (await ranch.found(id))[one]!;
      expect(finding.status, 'hatching');
      expect(finding.actions, ['painted']);
      expect(finding.young, 1);
    });
  });

  group('S17-6: what advises and what blocks', () {
    testWidgets('S17-6: who is in the box, and a house sparrow\'s advice; '
        'neither stops the save', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1', target: bluebird);
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('nest'));
      await tapShown(tester, speciesChip(bluebird));
      expect(textAt(tester, 'box-occupant'), 'The species this box is for');
      await tapShown(tester, key('box-action-removedNest'));
      expect(
        find.textContaining('Native birds, their nests and eggs'),
        findsOneWidget,
      );
      await tapShown(tester, speciesChip(houseSparrow));
      expect(key('box-occupant'), findsNothing);
      expect(
        find.textContaining('House sparrows and starlings take nest sites'),
        findsOneWidget,
      );
      expect(find.textContaining('Native birds, their nests'), findsNothing);
      await _tapSave(tester);
      expect((await ranch.found(id))[one]!.speciesKey, houseSparrow);
    });

    testWidgets('S17-6: a box checked in another round that day says so', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      await ranch.round(_today, found: {one: emptyBox()});
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      expect(
        find.textContaining('Box 1 was checked twice on Nov 28.'),
        findsOneWidget,
      );
    });

    testWidgets('S17-6: a number out of range and a note too long stop the '
        'save', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('eggs'));
      await tester.enterText(_field('Eggs'), '1000');
      await _tapSave(tester);
      expect(await ranch.found(id), isEmpty);
      await tester.enterText(_field('Eggs'), '2.5');
      await _tapSave(tester);
      expect(await ranch.found(id), isEmpty);
      await tester.enterText(_field('Eggs'), '');
      await tester.enterText(key('box-note'), 'x' * 501);
      await _tapSave(tester);
      expect(await ranch.found(id), isEmpty);
      await tester.enterText(key('box-note'), 'x' * 500);
      await _tapSave(tester);
      expect((await ranch.found(id)).keys, [one]);
    });

    testWidgets('S17-6: leaving a box with unsaved taps asks, by "Skip", '
        '"Previous box" and Back; a saved box asks nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      await ranch.box('Box 2');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('empty'));
      await _tapSave(tester);
      expect(find.byType(AlertDialog), findsNothing);
      await tapShown(tester, status('nest'));
      for (final leave in [skipBox, key('box-previous')]) {
        await tester.tap(leave);
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(chosen(tester, status('nest')), isTrue);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(BoxCheckScreen), findsNothing);
      expect(await ranch.found(id), hasLength(1));
    });
  });

  group('S17-6: "Check this box" on the map', () {
    Future<void> openSheet(
      WidgetTester tester,
      BoxRanch ranch,
      String feature,
    ) async {
      await ranch.map.pump(tester);
      await openMapTab(tester);
      ranch.map.surface.tapFeature(feature);
      await tester.pumpAndSettle();
    }

    Finder button() => key('feature-sheet-check-box');

    testWidgets('S17-6: a nest box and a bat house have it, a feeder does '
        'not', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final feeder = await ranch.map.feeder(ranch.property.id, 'Feeder 1');
      final house = await ranch.box(
        'Bat house 1',
        type: MapFeatureType.batHouse,
      );
      await openSheet(tester, ranch, feeder.id);
      expect(button(), findsNothing);
      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
      ranch.map.surface.tapFeature(house);
      await tester.pumpAndSettle();
      expect(button(), findsOneWidget);
    });

    testWidgets('S17-6: with no round today it starts one under the plan\'s '
        '"Nest box checks" with its first box, and where the phone was', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      final two = await ranch.box('Box 2');
      await ranch.round(DateTime.utc(2026, 11, 27), found: {two: emptyBox()});
      ranch.map.app.entryLocation = _HereLocation();
      await openSheet(tester, ranch, two);
      await tapShown(tester, button());
      expect(boxShown(tester), 'Box 2, 2 of 2');
      expect(await liveEntries(ranch.map.app), hasLength(1));
      await tapShown(tester, status('nest'));
      await _tapSave(tester);

      final entry = (await liveEntries(ranch.map.app)).last;
      expect(entry.practiceKey, ranch.nestBoxChecks.practiceKey);
      expect(entry.activity, Activity.census);
      expect(entry.startDate, _today);
      expect(entry.amount, 1);
      expect(entry.description, isNull);
      expect(entry.loggedLatitude, 30.7511);
      expect((await ranch.found(entry.id)).keys, [two]);
      expect(find.byType(EntryScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
    });

    testWidgets('S17-6: a position that is not found holds the first box up '
        'for 5 seconds at most, and says why', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      ranch.map.app.entryLocation = _LostLocation();
      await openSheet(tester, ranch, one);
      await tapShown(tester, button());
      await tapShown(tester, status('empty'));
      await tester.tap(saveBox);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Finding your position…'), findsOneWidget);
      expect(await liveEntries(ranch.map.app), isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final entry = (await liveEntries(ranch.map.app)).single;
      expect(entry.loggedLatitude, isNull);
      expect((await ranch.found(entry.id)).keys, [one]);
    });

    testWidgets('S17-6: a save that is refused (the box is a feeder now) '
        'says so; the box stays, and no entry is left', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      await openSheet(tester, ranch, one);
      await tapShown(tester, button());
      await tapShown(tester, status('nest'));
      await ranch.db.customStatement(
        "UPDATE map_features SET type = 'feeder' WHERE id = ?",
        [one],
      );
      await _tapSave(tester);
      expect(find.text("This box couldn't be saved."), findsOneWidget);
      expect(chosen(tester, status('nest')), isTrue);
      expect(await liveEntries(ranch.map.app), isEmpty);
    });

    testWidgets('S17-6: today\'s round goes on, on that box', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final two = await ranch.box('Box 2');
      final id = await ranch.round(_today, found: {one: emptyBox()});
      await openSheet(tester, ranch, two);
      await tapShown(tester, button());
      expect(boxShown(tester), 'Box 2, 2 of 2');
      await tapShown(tester, status('empty'));
      await _tapSave(tester);
      expect(await liveEntries(ranch.map.app), hasLength(1));
      expect((await ranch.found(id)).keys, unorderedEquals([one, two]));
    });

    testWidgets('S17-6: a plan without the practice gets unplanned "Nest box '
        'checks" work', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make(
        practices: [censusPractice('Camera survey')],
      );
      final one = await ranch.box('Box 1');
      await openSheet(tester, ranch, one);
      await tapShown(tester, button());
      await tapShown(tester, status('empty'));
      await _tapSave(tester);
      final entry = (await liveEntries(ranch.map.app)).single;
      expect(entry.practiceKey, isNull);
      expect(entry.activity, Activity.census);
      expect(entry.description, 'Nest box checks');
      expect((await ranch.found(entry.id)).keys, [one]);
    });

    testWidgets('S17-6: backing out, or skipping every box, before one is '
        'saved leaves no entry', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      await openSheet(tester, ranch, one);
      await tapShown(tester, button());
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
      await tapShown(tester, button());
      await tester.tap(skipBox);
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
      expect(await liveEntries(ranch.map.app), isEmpty);
    });
  });

  group('S17-6: on any phone', () {
    for (final view in GuardView.all) {
      testWidgets('S17-6: ${view.label}: every chip and stepper is at least '
          '48 dp, inside the width, and nothing overflows', (tester) async {
        await view.apply(tester);
        final ranch = await BoxRanch.make();
        final one = await ranch.box('Box 1', target: bluebird);
        await ranch.round(
          DateTime.utc(2026, 11, 14),
          found: {one: nestOf(bluebird, eggs: 4)},
        );
        final id = await ranch.round(_today);
        await _open(tester, ranch, id);
        final list = find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(status('young'), 80, scrollable: list);
        await tapShown(tester, status('young'));
        final controls = [
          for (final word in BoxStatuses.all) 'box-status-$word',
          'box-species-$bluebird',
          'box-species-$houseSparrow',
          'box-species-not-sure',
          'box-species-other',
          for (final label in ['Eggs', 'Young']) ...[
            'box-fewer-$label',
            'box-more-$label',
          ],
          for (final action in BoxActions.all) 'box-action-$action',
        ];
        await tester.drag(list, const Offset(0, 5000));
        await tester.pumpAndSettle();
        for (final control in controls) {
          await tester.scrollUntilVisible(key(control), 80, scrollable: list);
          final box = tester.getRect(key(control));
          expect(box.width, greaterThanOrEqualTo(48), reason: control);
          expect(box.height, greaterThanOrEqualTo(48), reason: control);
          expect(box.left, greaterThanOrEqualTo(0), reason: control);
          expect(box.right, lessThanOrEqualTo(view.width), reason: control);
        }
        expect(tester.takeException(), isNull);
        for (final button in [skipBox, saveBox]) {
          final box = tester.getRect(button);
          expect(box.height, greaterThanOrEqualTo(48));
          expect(box.right, lessThanOrEqualTo(view.width));
        }
      });
    }

    testWidgets('S17-6: a screen reader hears each chip\'s state and each '
        'stepper\'s value', (tester) async {
      final semantics = tester.ensureSemantics();
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await _open(tester, ranch, id);
      await tapShown(tester, status('eggs'));
      bool? selected(String label) => tester
          .getSemantics(find.bySemanticsLabel(label).first)
          .flagsCollection
          .isSelected
          .toBoolOrNull();
      expect(selected('Empty'), isFalse);
      expect(
        tester
            .getSemantics(
              find.descendant(
                of: status('eggs'),
                matching: find.byType(RawChip),
              ),
            )
            .flagsCollection
            .isSelected
            .toBoolOrNull(),
        isTrue,
      );
      SemanticsData more() =>
          tester.getSemantics(_more('Eggs')).getSemanticsData();
      expect(more().value, 'Not counted');
      expect(more().tooltip, 'One more: Eggs');
      await tapShown(tester, _more('Eggs'));
      expect(more().value, '1');
      semantics.dispose();
    });
  });
}
