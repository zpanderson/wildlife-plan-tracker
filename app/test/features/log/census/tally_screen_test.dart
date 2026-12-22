// S07-9: the tally (features/log/census/tally_screen.dart): dark, with the
// screen kept on (AC2); the four buttons (AC3), undo (AC4), "Set the
// count" (AC5), other species (AC6), the top line (AC7), the layout (AC8),
// "Finish" (AC9), nothing lost (AC10), and D48's check (AC16). A count
// that crosses midnight is tested in both zones (the sprint's dates rule).
// S07-26: the undo bar after a chip's tap (AC1, AC2) and after "Set the
// count" (AC3 to AC5). S08-3: the tally's own theme in a light phone (C1),
// the bottom row (C3) and the larger labels (C4).
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/today.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart'
    show CountKey;
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/log/census/tally_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/late_answer_scan.dart';
import '../../../support/route_visibility_helpers.dart' show routeLine;
import '../../../support/schedule_helpers.dart' show pushTo, routerOf;
import '../../../support/species_helpers.dart' show useNarrowLargeText;
import '../../../support/system_bar_checks.dart' show GuardView;
import '../../../support/system_bar_surfaces.dart';
import '../../../support/tally_helpers.dart';
import '../../../support/test_dates.dart';

/// The ranch with a count in progress, the app pumped at Home, and the
/// tally open from the banner's "Continue".
Future<(CountRanch, String)> openTally(
  WidgetTester tester, {
  int? startMinute = 14 * 60,
  Set<String> Function(CountRanch ranch)? features,
  Map<CountKey, int> counts = const {},
  HeldCensus Function(CountRanch ranch)? census,
}) async {
  final ranch = await CountRanch.make();
  final record = await countInProgress(
    ranch,
    startMinute: startMinute,
    featureIds: features?.call(ranch) ?? const {},
    counts: counts,
  );
  final held = census?.call(ranch);
  await ranch.pump(
    tester,
    extra: [if (held != null) censusServiceProvider.overrideWithValue(held)],
  );
  await tapAndSettle(tester, bannerContinue);
  expect(tally, findsOneWidget);
  return (ranch, record.entry.id);
}

/// Survey [surveyId]'s live lines by species and class.
Future<Map<CountKey, int>> liveCounts(CountRanch ranch, String surveyId) =>
    countsOf(ranch.app, surveyId);

void main() {
  group('S07-9 AC2: dark, with the screen kept on', () {
    testWidgets("S07-9 AC2: the tally is dark whatever the phone's theme, "
        "built from the app's dark theme on a black ground", (tester) async {
      useTallScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await openTally(tester);
      final theme = Theme.of(tester.element(tallyTopLine));
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, darkTheme.colorScheme.primary);
      expect(theme.scaffoldBackgroundColor, Colors.black);
      // Home under it stays light.
      expect(
        Theme.of(tester.element(find.byType(HomeScreen, skipOffstage: false)))
            .brightness,
        Brightness.light,
      );
    });

    testWidgets('S07-9 AC2: ScreenAwake is on while the tally shows, and off '
        'once Back leaves it', (tester) async {
      useTallScreen(tester);
      final (ranch, _) = await openTally(tester);
      expect(ranch.app.screenAwake.calls, [true]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(ranch.app.screenAwake.calls, [true, false]);
    });

    testWidgets('S07-9 AC2: off once "Finish" replaces it', (tester) async {
      useTallScreen(tester);
      final (ranch, _) = await openTally(tester);
      await tapAndSettle(tester, finishButton);
      // Its own question shows over it: still on.
      expect(ranch.app.screenAwake.isOn, isTrue);
      await tapAndSettle(tester, finishConfirm);
      expect(tally, findsNothing);
      expect(ranch.app.screenAwake.isOn, isFalse);
    });

    testWidgets('S07-9 AC2: off once a route replaces it, or once the screen '
        'is disposed', (tester) async {
      useTallScreen(tester);
      final (ranch, _) = await openTally(tester);
      routerOf(tester).go(AppRoutes.entries);
      await tester.pumpAndSettle();
      expect(tally, findsNothing);
      expect(ranch.app.screenAwake.calls, [true, false]);

      await tapAndSettle(tester, bannerContinue);
      expect(ranch.app.screenAwake.isOn, isTrue);
      await tester.pumpWidget(const SizedBox());
      expect(ranch.app.screenAwake.isOn, isFalse);
    });

    testWidgets('S07-9 AC2: another screen over it lets the screen sleep, and '
        'it is kept on again when the tally shows again; its own dialogs and '
        'species picker keep it on', (tester) async {
      useTallScreen(tester);
      final (ranch, _) = await openTally(tester);
      await pushTo(tester, AppRoutes.about);
      expect(find.byType(AboutScreen), findsOneWidget);
      expect(ranch.app.screenAwake.isOn, isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(ranch.app.screenAwake.isOn, isTrue);

      await longPressAndSettle(tester, tallyButton(doeClass));
      expect(find.text('Set the count'), findsOneWidget);
      expect(ranch.app.screenAwake.isOn, isTrue);
      await tapAndSettle(tester, setCountCancel);
      await tapAndSettle(tester, addSpeciesChip);
      expect(find.byKey(const ValueKey('species-pick-coyote')), findsOneWidget);
      expect(ranch.app.screenAwake.isOn, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(ranch.app.screenAwake.isOn, isTrue);
      expect(ranch.app.screenAwake.calls, [true, false, true]);
    });
  });

  group('S07-9 AC3: the four buttons', () {
    testWidgets("S07-9 AC3: the buttons are the main species' Buck, Doe, Fawn "
        'and Unidentified with their counts', (tester) async {
      useTallScreen(tester);
      await openTally(
        tester,
        counts: {deerBucks: 14, deerDoes: 36, deerFawns: 22, deerUnknown: 18},
      );
      for (final (classKey, label, count) in [
        (buckClass, 'Buck', '14'),
        (doeClass, 'Doe', '36'),
        (fawnClass, 'Fawn', '22'),
        (unidentifiedClass, 'Unidentified', '18'),
      ]) {
        expect(
          find.descendant(
            of: tallyButton(classKey),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
        expect(buttonCount(tester, classKey), count);
      }
      // In that order: buck and doe on top, fawn and unidentified below.
      final buck = tester.getTopLeft(tallyButton(buckClass));
      final doe = tester.getTopLeft(tallyButton(doeClass));
      final fawn = tester.getTopLeft(tallyButton(fawnClass));
      expect(doe.dx, greaterThan(buck.dx));
      expect(fawn.dy, greaterThan(buck.dy));
    });

    testWidgets('S07-9 AC3: a tap anywhere on a button adds one at once, '
        'before its write commits, then commits one line, with a short '
        'vibration', (tester) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await openTally(
        tester,
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      final haptics = recordHaptics(tester);
      final survey = await liveSurveyOf(ranch.app, entryId);
      held.gate = Completer<void>();
      // A corner of the button, not its label.
      await tester.tapAt(
        tester.getTopLeft(tallyButton(doeClass)) + const Offset(6, 6),
      );
      await tester.pump();
      expect(buttonCount(tester, doeClass), '1');
      expect(await liveCounts(ranch, survey.id), isEmpty);
      expect(haptics, ['HapticFeedbackType.lightImpact']);

      held.gate!.complete();
      held.gate = null;
      await tester.pumpAndSettle();
      expect(buttonCount(tester, doeClass), '1');
      final lines = await linesOf(ranch.app, survey.id);
      expect(lines, hasLength(1));
      expect(lines.single.count, 1);
      expect(lines.single.classKey, doeClass);
      expect(lines.single.speciesKey, 'white_tailed_deer');
    });

    testWidgets('S07-9 AC3: ten taps in quick succession make ten lines and '
        'show 10', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester);
      final survey = await liveSurveyOf(ranch.app, entryId);
      for (var i = 0; i < 10; i++) {
        await tester.tap(tallyButton(doeClass));
        await tester.pump();
      }
      expect(buttonCount(tester, doeClass), '10');
      await tester.pumpAndSettle();
      expect(buttonCount(tester, doeClass), '10');
      final lines = await linesOf(ranch.app, survey.id);
      expect(lines, hasLength(10));
      expect({for (final l in lines) l.id}, hasLength(10));
      expect(await liveCounts(ranch, survey.id), {deerDoes: 10});
    });

    testWidgets('S07-9 AC3: a write that fails steps the number back and says '
        '"That tap couldn\'t be saved."', (tester) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await openTally(
        tester,
        counts: {deerDoes: 4},
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      held
        ..gate = Completer<void>()
        ..failWith = WriteRefused(WriteRefusalReason.gone, 'deleted');
      await tester.tap(tallyButton(doeClass));
      await tester.pump();
      expect(buttonCount(tester, doeClass), '5');
      held.gate!.complete();
      await tester.pumpAndSettle();
      expect(buttonCount(tester, doeClass), '4');
      expect(find.text("That tap couldn't be saved."), findsOneWidget);
      expect(undoBar, findsNothing);
      expect(await liveCounts(ranch, survey.id), {deerDoes: 4});
    });
  });

  group('S07-9 AC4: undo', () {
    testWidgets('S07-9 AC4: the undo bar names the last tap ("Doe · 12 · '
        'Undo"); "Undo" removes that tap\'s line and the bar names the one '
        'before; with none left, it is hidden', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester, counts: {deerDoes: 11});
      final survey = await liveSurveyOf(ranch.app, entryId);
      expect(undoBar, findsNothing);
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(undoText(tester), 'Doe · 12');
      expect(
        find.descendant(of: undoBar, matching: find.text('Undo')),
        findsOneWidget,
      );
      await tapAndSettle(tester, tallyButton(buckClass));
      expect(undoText(tester), 'Buck · 1');

      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, buckClass), '0');
      expect(undoText(tester), 'Doe · 12');
      var lines = await linesOf(ranch.app, survey.id);
      final buck = lines.singleWhere((l) => l.classKey == buckClass);
      expect(buck.deletedAt, isNotNull);

      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, doeClass), '11');
      expect(undoBar, findsNothing);
      // The lines this tally didn't make stay.
      expect(await liveCounts(ranch, survey.id), {deerDoes: 11});
      lines = await linesOf(ranch.app, survey.id);
      expect(lines.where((l) => l.deletedAt != null), hasLength(2));
    });

    testWidgets("S07-9 AC4: \"Undo\" of a tap whose write hasn't ended shows "
        'it gone at once and removes its line once written', (tester) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await openTally(
        tester,
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      held.gate = Completer<void>();
      await tester.tap(tallyButton(fawnClass));
      await tester.pump();
      expect(buttonCount(tester, fawnClass), '1');
      await tester.tap(undoButton);
      await tester.pump();
      expect(buttonCount(tester, fawnClass), '0');
      held.gate!.complete();
      held.gate = null;
      await tester.pumpAndSettle();
      expect(buttonCount(tester, fawnClass), '0');
      final lines = await linesOf(ranch.app, survey.id);
      expect(lines, hasLength(1));
      expect(lines.single.deletedAt, isNotNull);
    });
  });

  group('S07-9 AC5: "Set the count"', () {
    testWidgets('S07-9 AC5: a long press opens "Set the count" with the '
        'class\'s count; "Set" writes the difference, checked as typed (0 '
        'to 9,999)', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester, counts: {deerDoes: 11});
      final survey = await liveSurveyOf(ranch.app, entryId);
      await longPressAndSettle(tester, tallyButton(doeClass));
      expect(find.text('Set the count'), findsOneWidget);
      final field = tester.widget<TextField>(setCountField);
      expect(field.decoration!.labelText, 'Doe');
      expect(field.controller!.text, '11');

      await tester.enterText(setCountField, '10000');
      await tester.pump();
      expect(
        tester.widget<TextField>(setCountField).decoration!.errorText,
        'Enter a whole number from 0 to 9,999',
      );
      expect(tester.widget<TextButton>(setCountConfirm).onPressed, isNull);
      await tester.enterText(setCountField, '20');
      await tester.pump();
      expect(
        tester.widget<TextField>(setCountField).decoration!.errorText,
        isNull,
      );
      await tapAndSettle(tester, setCountConfirm);
      expect(find.text('Set the count'), findsNothing);
      expect(buttonCount(tester, doeClass), '20');
      expect(await liveCounts(ranch, survey.id), {deerDoes: 20});
      // The difference: a line of 9 beside the first.
      expect(
        [for (final l in await linesOf(ranch.app, survey.id)) l.count],
        [11, 9],
      );

      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '3');
      await tapAndSettle(tester, setCountCancel);
      expect(await liveCounts(ranch, survey.id), {deerDoes: 20});
    });
  });

  group('S07-9 AC6: other species', () {
    testWidgets('S07-9 AC6: a chip shows for each other species counted in '
        'this run with its total, other deer included; a tap adds one line '
        'of its class unidentified', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(
        tester,
        counts: {
          deerDoes: 3,
          hogsUnknown: 2,
          (speciesKey: 'mule_deer', classKey: 'adultMale'): 1,
        },
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 2');
      expect(chipText(tester, 'mule_deer'), 'Mule deer 1');
      expect(tallyChip('white_tailed_deer'), findsNothing);
      await tapAndSettle(tester, tallyChip('feral_hog'));
      expect(chipText(tester, 'feral_hog'), 'Feral hog 3');
      expect(undoText(tester), 'Feral hog · 3');
      expect((await liveCounts(ranch, survey.id))[hogsUnknown], 3);
    });

    testWidgets('S07-9 AC6 (Q255): a long press on a chip opens "Set the '
        'count" with the species\' total and writes the difference to its '
        'unidentified lines; a total below its other classes is refused', (
      tester,
    ) async {
      useTallScreen(tester);
      const boars = (speciesKey: 'feral_hog', classKey: 'adultMale');
      final (ranch, entryId) = await openTally(
        tester,
        counts: {hogsUnknown: 2, boars: 3},
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 5');
      await longPressAndSettle(tester, tallyChip('feral_hog'));
      final field = tester.widget<TextField>(setCountField);
      expect(field.decoration!.labelText, 'Feral hog');
      expect(field.controller!.text, '5');
      await tester.enterText(setCountField, '2');
      await tester.pump();
      expect(
        tester.widget<TextField>(setCountField).decoration!.errorText,
        'Enter a whole number from 3 to 9,999',
      );
      expect(tester.widget<TextButton>(setCountConfirm).onPressed, isNull);
      await tester.enterText(setCountField, '4');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 4');
      final counts = await liveCounts(ranch, survey.id);
      expect(counts[hogsUnknown], 1);
      expect(counts[boars], 3);
    });

    testWidgets('S07-9 AC6: "+ Species" ("Count another species", the '
        'last chip until S08-3) opens the species picker, and the species '
        'picked is counted', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester);
      final survey = await liveSurveyOf(ranch.app, entryId);
      expect(
        find.descendant(
          of: addSpeciesChip,
          matching: find.byTooltip('Count another species'),
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, addSpeciesChip);
      await tapAndSettle(
        tester,
        find.byKey(const ValueKey('species-pick-coyote')),
      );
      expect(tally, findsOneWidget);
      expect(chipText(tester, 'coyote'), 'Coyote 1');
      // 2026-12-21 (S08-3, C3): "+" moved from the end of the chips to the
      // bottom row, as "+ Species"; it stays after the chips, below them
      // and below the buttons.
      expect(
        tester.getTopLeft(addSpeciesChip).dy,
        greaterThan(tester.getRect(tallyChip('coyote')).bottom),
      );
      expect(
        tester.getTopLeft(addSpeciesChip).dy,
        greaterThanOrEqualTo(tester.getRect(tallyButton(fawnClass)).bottom),
      );
      expect(await liveCounts(ranch, survey.id), {
        (speciesKey: 'coyote', classKey: 'unidentified'): 1,
      });
    });
  });

  group('S07-26: the undo bar after a chip and after a set', () {
    const boars = (speciesKey: 'feral_hog', classKey: 'adultMale');

    testWidgets("S07-26 AC1: a chip's tap names the chip's number after the "
        'tap ("Feral hog · 6" beside "Feral hog 6"); a button\'s tap is '
        'unchanged ("Doe · 12")', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(
        tester,
        counts: {hogsUnknown: 2, boars: 3, deerDoes: 11},
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 5');
      await tapAndSettle(tester, tallyChip('feral_hog'));
      expect(chipText(tester, 'feral_hog'), 'Feral hog 6');
      expect(undoText(tester), 'Feral hog · 6');
      expect(
        find.descendant(of: undoBar, matching: find.text('Undo')),
        findsOneWidget,
      );
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(undoText(tester), 'Doe · 12');
      final counts = await liveCounts(ranch, survey.id);
      expect(counts[hogsUnknown], 3);
      expect(counts[boars], 3);
      expect(counts[deerDoes], 12);
    });

    testWidgets('S07-26 AC1: "+" picking a species already on a chip names '
        "the chip's number after the tap too", (tester) async {
      useTallScreen(tester);
      await openTally(tester, counts: {hogsUnknown: 2, boars: 3});
      await tapAndSettle(tester, addSpeciesChip);
      await tapAndSettle(
        tester,
        find.byKey(const ValueKey('species-pick-feral_hog')),
      );
      expect(chipText(tester, 'feral_hog'), 'Feral hog 6');
      expect(undoText(tester), 'Feral hog · 6');
    });

    testWidgets('S07-26 AC2: "Undo" of a chip\'s tap: the chip reads 5 and '
        'the bar names the tap before, a button\'s or a chip\'s', (
      tester,
    ) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(
        tester,
        counts: {hogsUnknown: 2, boars: 3, deerDoes: 11},
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tapAndSettle(tester, tallyButton(doeClass));
      await tapAndSettle(tester, tallyChip('feral_hog'));
      await tapAndSettle(tester, tallyChip('feral_hog'));
      expect(chipText(tester, 'feral_hog'), 'Feral hog 7');
      expect(undoText(tester), 'Feral hog · 7');

      await tapAndSettle(tester, undoButton);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 6');
      expect(undoText(tester), 'Feral hog · 6');
      await tapAndSettle(tester, undoButton);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 5');
      expect(undoText(tester), 'Doe · 12');
      final counts = await liveCounts(ranch, survey.id);
      expect(counts[hogsUnknown], 2);
      expect(counts[boars], 3);
      expect(counts[deerDoes], 12);
    });

    testWidgets('S07-26 AC3: "Set the count" of Doe takes the Doe taps out '
        'of the undo history: the bar names the latest tap of another class, '
        'and "Undo" removes no line the set wrote', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester, counts: {deerDoes: 11});
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tapAndSettle(tester, tallyButton(doeClass));
      await tapAndSettle(tester, tallyButton(buckClass));
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(undoText(tester), 'Doe · 13');

      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '5');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(buttonCount(tester, doeClass), '5');
      expect(undoText(tester), 'Buck · 1');

      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, buckClass), '0');
      expect(buttonCount(tester, doeClass), '5');
      expect(undoBar, findsNothing);
      expect(find.text("The count couldn't be saved."), findsNothing);
      expect(await liveCounts(ranch, survey.id), {deerDoes: 5});
    });

    testWidgets('S07-26 AC3: a set that lowers the count below a tap whose '
        'line is newest hides the bar: no "Undo" is refused', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester, counts: {deerDoes: 11});
      final survey = await liveSurveyOf(ranch.app, entryId);
      // The tap's line is the newest (the clock moves on first), so the set
      // lowers it first.
      ranch.app.now = ranch.app.now.add(const Duration(seconds: 1));
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(undoText(tester), 'Doe · 12');
      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '5');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(buttonCount(tester, doeClass), '5');
      expect(undoBar, findsNothing);
      expect(await liveCounts(ranch, survey.id), {deerDoes: 5});
    });

    testWidgets('S07-26 AC3: a set that raises the count hides the bar, so no '
        '"Undo" lowers it; a tap after the set is undone to the set number', (
      tester,
    ) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester, counts: {deerDoes: 11});
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tapAndSettle(tester, tallyButton(doeClass));
      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '20');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(buttonCount(tester, doeClass), '20');
      expect(undoBar, findsNothing);
      expect(await liveCounts(ranch, survey.id), {deerDoes: 20});

      await tapAndSettle(tester, tallyButton(doeClass));
      expect(undoText(tester), 'Doe · 21');
      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, doeClass), '20');
      expect(undoBar, findsNothing);
      expect(await liveCounts(ranch, survey.id), {deerDoes: 20});
    });

    testWidgets('S07-26 AC3 (reading): "Set" with the number shown writes '
        'nothing and takes the taps out all the same; "Cancel" keeps them', (
      tester,
    ) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester, counts: {deerDoes: 11});
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tapAndSettle(tester, tallyButton(doeClass));
      await longPressAndSettle(tester, tallyButton(doeClass));
      await tapAndSettle(tester, setCountCancel);
      expect(undoText(tester), 'Doe · 12');

      await longPressAndSettle(tester, tallyButton(doeClass));
      expect(tester.widget<TextField>(setCountField).controller!.text, '12');
      await tapAndSettle(tester, setCountConfirm);
      expect(buttonCount(tester, doeClass), '12');
      expect(undoBar, findsNothing);
      expect(await liveCounts(ranch, survey.id), {deerDoes: 12});
      expect(await linesOf(ranch.app, survey.id), hasLength(2));
    });

    testWidgets("S07-26 AC4: a chip's \"Set the count\" takes the chip's taps "
        'out of the history in the same way; the taps of other pairs stay', (
      tester,
    ) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(
        tester,
        counts: {hogsUnknown: 2, boars: 3, deerDoes: 11},
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tapAndSettle(tester, tallyButton(doeClass));
      await tapAndSettle(tester, tallyChip('feral_hog'));
      await tapAndSettle(tester, tallyChip('feral_hog'));
      expect(undoText(tester), 'Feral hog · 7');

      await longPressAndSettle(tester, tallyChip('feral_hog'));
      await tester.enterText(setCountField, '4');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 4');
      expect(undoText(tester), 'Doe · 12');

      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, doeClass), '11');
      expect(chipText(tester, 'feral_hog'), 'Feral hog 4');
      expect(undoBar, findsNothing);
      final counts = await liveCounts(ranch, survey.id);
      expect(counts[hogsUnknown], 1);
      expect(counts[boars], 3);
      expect(counts[deerDoes], 11);
    });

    testWidgets('S07-26 AC5: a "Set the count" that fails says "The count '
        'couldn\'t be saved." and leaves the history as it was', (
      tester,
    ) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await openTally(
        tester,
        counts: {hogsUnknown: 2, deerDoes: 11},
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tapAndSettle(tester, tallyChip('feral_hog'));
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(undoText(tester), 'Doe · 12');
      held.setFails = WriteRefused(WriteRefusalReason.invalid, 'refused');

      // A chip's failed set (first: the message then covers the chips).
      await longPressAndSettle(tester, tallyChip('feral_hog'));
      await tester.enterText(setCountField, '9');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(find.text("The count couldn't be saved."), findsOneWidget);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 3');
      expect(undoText(tester), 'Doe · 12');

      // A button's failed set.
      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '5');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(find.text("The count couldn't be saved."), findsOneWidget);
      expect(buttonCount(tester, doeClass), '12');
      expect(undoText(tester), 'Doe · 12');

      // "Undo" still reaches both taps.
      held.setFails = null;
      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, doeClass), '11');
      expect(undoText(tester), 'Feral hog · 3');
      await tapAndSettle(tester, undoButton);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 2');
      expect(undoBar, findsNothing);
      expect(await liveCounts(ranch, survey.id), {
        hogsUnknown: 2,
        deerDoes: 11,
      });
    });
  });

  group('S07-9 AC7: the top line', () {
    testWidgets('S07-9 AC7: "North Loop · 1 h 12 min · 47 white-tailed deer": '
        "the route, the time since the start and the four buttons' total", (
      tester,
    ) async {
      useTallScreen(tester);
      final (ranch, _) = await openTally(
        tester,
        // 3 PM less 72 minutes.
        startMinute: 13 * 60 + 48,
        features: (ranch) => {ranch.northLoop.id, ranch.feeder.id},
        counts: {
          deerBucks: 14,
          deerDoes: 20,
          deerFawns: 8,
          deerUnknown: 5,
          hogsUnknown: 2,
        },
      );
      expect(
        topLineText(tester),
        'North Loop · 1 h 12 min · 47 white-tailed deer',
      );
      // The time moves on.
      ranch.app.now = ranch.app.now.add(const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 30));
      expect(
        topLineText(tester),
        'North Loop · 1 h 15 min · 47 white-tailed deer',
      );
    });

    testWidgets('S07-9 AC7: with no route, "1 h 12 min · 47 white-tailed '
        'deer"; one deer reads "1 white-tailed deer"', (tester) async {
      useTallScreen(tester);
      await openTally(
        tester,
        startMinute: 13 * 60 + 48,
        counts: {deerBucks: 14, deerDoes: 33},
      );
      expect(topLineText(tester), '1 h 12 min · 47 white-tailed deer');
      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '1');
      await tapAndSettle(tester, setCountConfirm);
      await longPressAndSettle(tester, tallyButton(buckClass));
      await tester.enterText(setCountField, '0');
      await tapAndSettle(tester, setCountConfirm);
      expect(topLineText(tester), '1 h 12 min · 1 white-tailed deer');
    });
  });

  group('S07-9 AC8: the layout', () {
    Future<Map<String, Rect>> buttonRects(WidgetTester tester) async => {
      for (final c in [buckClass, doeClass, fawnClass, unidentifiedClass])
        c: tester.getRect(tallyButton(c)),
    };

    for (final brightness in Brightness.values) {
      testWidgets('S07-9 AC8: on a 320 dp wide screen at 200% text '
          '(${brightness.name} phone), nothing overflows, each button is at '
          'least 72 dp high, the buttons fill the lower two thirds and keep '
          'their size, and the top line scrolls', (tester) async {
        // At 100% text first, for the buttons' size.
        await GuardView(
          '320 x 640, 1.0x text',
          width: 320,
          textScale: 1,
          brightness: brightness,
          inset: 0,
        ).apply(tester);
        final ranch = await CountRanch.make();
        final long = await ranch.map.add(
          ranch.property.id,
          'The long north loop past the creek crossing and the old windmill',
          routeLine(5, longitude: -98.6),
        );
        await countInProgress(
          ranch,
          featureIds: {long.id},
          counts: {deerUnknown: 1234, hogsUnknown: 56},
        );
        await ranch.pump(tester);
        await tapAndSettle(tester, bannerContinue);
        final at100 = await buttonRects(tester);

        await useNarrowLargeText(tester, brightness);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final at200 = await buttonRects(tester);
        final body = tester.getRect(
          find.descendant(of: tally, matching: find.byType(SafeArea)).first,
        );
        for (final MapEntry(key: c, value: rect) in at200.entries) {
          expect(rect.height, greaterThanOrEqualTo(72), reason: c);
          expect(rect.size, at100[c]!.size, reason: c);
          expect(
            rect.top,
            greaterThanOrEqualTo(body.top + body.height / 3 - 0.5),
            reason: c,
          );
          expect(rect.bottom, lessThanOrEqualTo(body.bottom), reason: c);
        }
        // The two rows fill most of the lower two thirds, with the chips.
        final buttons = at200[buckClass]!.expandToInclude(
          at200[unidentifiedClass]!,
        );
        expect(buttons.height, greaterThan(body.height * 2 / 3 - 80));
        expect(
          tester.getRect(addSpeciesChip).bottom,
          lessThanOrEqualTo(body.bottom),
        );
        // The top line scrolls.
        final top = tester.state<ScrollableState>(
          find.descendant(
            of: find.byKey(const ValueKey('tally-top')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(top.position.maxScrollExtent, greaterThan(0));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      });
    }
  });

  group('S07-9 AC9: "Finish"', () {
    testWidgets('S07-9 AC9: "Finish" asks once; "Keep counting" changes '
        'nothing', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester);
      await tapAndSettle(tester, finishButton);
      expect(find.text('Finish this count?'), findsOneWidget);
      expect(
        find.text(
          'The end time is saved as 3:00 PM. You can add the weather and '
          'notes next.',
        ),
        findsOneWidget,
      );
      expect(find.text('Keep counting'), findsOneWidget);
      await tapAndSettle(tester, finishKeep);
      expect(tally, findsOneWidget);
      expect((await liveSurveyOf(ranch.app, entryId)).endMinute, isNull);
      expect(await activeRun(ranch.app), entryId);
    });

    testWidgets('S07-9 AC9: "Finish" stores the end time (now), clears '
        'census.activeRun and replaces the tally with the count\'s Entry '
        'screen with its form on top; closing the form unsaved leaves the '
        'Entry screen, and Back from it returns home', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester);
      ranch.app.now = ranch.app.now.add(const Duration(minutes: 52));
      await tapAndSettle(tester, finishButton);
      expect(find.textContaining('saved as 3:52 PM'), findsOneWidget);
      await tapAndSettle(tester, finishConfirm);
      expect(tally, findsNothing);
      expect((await liveSurveyOf(ranch.app, entryId)).endMinute, 15 * 60 + 52);
      expect(await activeRun(ranch.app), isNull);
      expect(find.byType(EditEntryScreen), findsOneWidget);
      expect(find.byType(EntryScreen, skipOffstage: false), findsOneWidget);
      expect(countBanner, findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EditEntryScreen), findsNothing);
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('count-view-time'))).data,
        '2:00 PM to 3:52 PM (1 h 52 min)',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(countBanner, findsNothing);
    });

    testWidgets('S07-9 AC9: the form opened by "Finish" saves the weather and '
        'leaves the Entry screen', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester);
      await tapAndSettle(tester, finishButton);
      await tapAndSettle(tester, finishConfirm);
      await tester.ensureVisible(windField);
      await tester.enterText(textIn(windField), '8');
      await tester.pumpAndSettle();
      await tapSave(tester);
      expect(find.byType(EditEntryScreen), findsNothing);
      expect(find.byType(EntryScreen), findsOneWidget);
      final survey = await liveSurveyOf(ranch.app, entryId);
      expect(survey.windMph, 8);
      expect(survey.endMinute, 15 * 60);
    });

    testWidgets('S07-9 AC9: "Delete entry" on the Entry screen "Finish" led '
        'to still offers "Undo" afterwards, though openEntry didn\'t open '
        'it', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester);
      await tapAndSettle(tester, finishButton);
      await tapAndSettle(tester, finishConfirm);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byTooltip('Delete entry'));
      await tapAndSettle(tester, find.widgetWithText(TextButton, 'Delete'));
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Entry deleted'), findsOneWidget);
      expect(await liveEntries(ranch.app), isEmpty);
      await tapAndSettle(tester, find.widgetWithText(SnackBarAction, 'Undo'));
      expect([for (final e in await liveEntries(ranch.app)) e.id], [entryId]);
      expect((await surveysOf(ranch.app, entryId)).single.deletedAt, isNull);
    });
  });

  group('S07-9 AC10: nothing lost', () {
    testWidgets('S07-9 AC10: every tap is already a row: Back, and the tally '
        'opened again shows the same counts', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await openTally(tester, counts: {deerDoes: 2});
      final survey = await liveSurveyOf(ranch.app, entryId);
      for (final c in [buckClass, doeClass, doeClass, fawnClass]) {
        await tester.tap(tallyButton(c));
        await tester.pump();
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(await liveCounts(ranch, survey.id), {
        deerDoes: 4,
        deerBucks: 1,
        deerFawns: 1,
      });
      await tapAndSettle(tester, bannerContinue);
      expect(buttonCount(tester, buckClass), '1');
      expect(buttonCount(tester, doeClass), '4');
      expect(buttonCount(tester, fawnClass), '1');
    });

    testWidgets('S07-9 AC10: the app closed mid-count and opened again: the '
        'count is found from Home with the same counts', (tester) async {
      useTallScreen(tester);
      final (ranch, _) = await openTally(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(tallyButton(unidentifiedClass));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      // The app closed: its widgets go, the database stays.
      await tester.pumpWidget(const SizedBox());
      await ranch.pump(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tally, findsNothing);
      await tapAndSettle(tester, bannerContinue);
      expect(buttonCount(tester, unidentifiedClass), '3');
    });
  });

  group('S07-9: a count that crosses midnight (the sprint\'s dates rule)', () {
    testWidgets('S07-9 AC1, AC7, AC9, AC11: started at 10:40 PM and finished '
        'at 12:50 AM, the run is the night it started: "2 h 10 min", '
        '"started Nov 28, 10:40 PM", an end of 12:50 AM', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make(
        now: localMoment(2026, 11, 28, 22, 40),
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.spotlight.practiceKey));
      await tester.ensureVisible(startCountingButton);
      await tapAndSettle(tester, startCountingButton);
      expect(tally, findsOneWidget);
      final entry = (await liveEntries(ranch.app)).single;
      expect(entry.startDate, DateTime.utc(2026, 11, 28));
      expect(
        (await liveSurveyOf(ranch.app, entry.id)).startMinute,
        22 * 60 + 40,
      );

      ranch.app.now = localMoment(2026, 11, 29, 0, 50);
      ProviderScope.containerOf(tester.element(tally))
          .read(todayProvider.notifier)
          .refresh();
      await tester.pump(const Duration(seconds: 30));
      expect(topLineText(tester), '2 h 10 min · 0 white-tailed deer');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        bannerText(tester),
        'Count in progress · started Nov 28, 10:40 PM',
      );
      await tapAndSettle(tester, bannerContinue);
      await tapAndSettle(tester, finishButton);
      expect(find.textContaining('saved as 12:50 AM'), findsOneWidget);
      await tapAndSettle(tester, finishConfirm);
      final survey = await liveSurveyOf(ranch.app, entry.id);
      expect(survey.startMinute, 22 * 60 + 40);
      expect(survey.endMinute, 50);
      expect(
        (await liveEntries(ranch.app)).single.startDate,
        DateTime.utc(2026, 11, 28),
      );
    });
  });

  group('S07-9 AC16: D48 and the guard\'s list', () {
    test('S07-9 AC16: every wait on the tally, the banner and the dialogs is '
        "followed by the route's check (D48)", () {
      final census = scanLateAnswers(dir: 'lib/features/log/census');
      expect(census.problems, isEmpty);
      expect(census.exemptions, isEmpty);
      final tallyScan = scanLateAnswerSource(
        'lib/features/log/census/tally_screen.dart',
        File('lib/features/log/census/tally_screen.dart').readAsStringSync(),
      );
      expect(tallyScan.waits, greaterThanOrEqualTo(8));
      expect(tallyScan.problems, isEmpty);
      final banner = scanLateAnswerSource(
        'lib/core/widgets/count_banner.dart',
        File('lib/core/widgets/count_banner.dart').readAsStringSync(),
      );
      expect(banner.problems, isEmpty);
      expect(banner.exemptions, isEmpty);
      // "Start counting"'s waits in the Log work form.
      final form = scanLateAnswerSource(
        'lib/features/log/entry_form_screen.dart',
        File('lib/features/log/entry_form_screen.dart').readAsStringSync(),
      );
      for (final name in [
        '_startCounting',
        '_checkStart',
        '_writeStart',
        '_saveStarted',
        '_markTallying',
        '_openTally',
      ]) {
        for (final problem in form.problems) {
          expect(problem, isNot(contains('_EntryFormState.$name')));
        }
      }
      expect(form.exemptions, isEmpty);
    });

    test('S07-9 AC16: the tally, "Finish this count?" and "Set the count" are '
        "on the system bar guard's list", () {
      final keys = [for (final s in barSurfaces) s.scanKey];
      expect(keys, contains("route '/log/:entryId/tally'"));
      expect(
        keys,
        contains(
          'dialog features/log/census/tally_screen.dart '
          '_TallyScreenState._finish',
        ),
      );
      expect(
        keys,
        contains(
          'dialog features/log/census/tally_screen.dart '
          '_TallyScreenState._setCount',
        ),
      );
    });
  });

  group('S08-3: the tally reads its own theme; the bottom row; labels', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance();
      final lb = b.computeLuminance();
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    for (final brightness in Brightness.values) {
      testWidgets('S08-3 C1: with a ${brightness.name} phone, the top line '
          "and the undo bar are painted in the tally's own colors, at least "
          '4.5 to 1 on black, and its dialogs are dark (Q287)', (tester) async {
        useTallScreen(tester);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await openTally(tester, counts: {deerDoes: 3});
        final scheme = tallyTheme.colorScheme;
        final topColor = tester.widget<Text>(tallyTopLine).style!.color!;
        expect(topColor, scheme.onSurfaceVariant);
        expect(contrast(topColor, Colors.black), greaterThan(4.5));

        await tapAndSettle(tester, tallyButton(doeClass));
        final bar = tester.widget<Material>(undoBar);
        expect(bar.color, scheme.surfaceContainerHigh);
        final undoColor = tester
            .widget<Text>(find.byKey(const ValueKey('tally-undo-text')))
            .style!
            .color!;
        expect(undoColor, scheme.onSurface);
        expect(contrast(undoColor, bar.color!), greaterThan(4.5));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await longPressAndSettle(tester, tallyButton(doeClass));
        expect(
          Theme.of(tester.element(find.byType(AlertDialog))).brightness,
          Brightness.dark,
        );
        await tapAndSettle(tester, setCountCancel);
        await tapAndSettle(tester, finishButton);
        expect(
          Theme.of(tester.element(find.byType(AlertDialog))).brightness,
          Brightness.dark,
        );
        await tapAndSettle(tester, finishKeep);
      });
    }

    testWidgets('S08-3 C3: "Finish" is no longer in the app bar; "+ Species" '
        '(with the word) and a wider "Finish" share the bottom row under the '
        'buttons, both outlined and 56 dp tall', (tester) async {
      useTallScreen(tester);
      await openTally(tester, counts: {hogsUnknown: 2});
      expect(
        find.descendant(of: find.byType(AppBar), matching: finishButton),
        findsNothing,
      );
      expect(tester.widget(finishButton), isA<OutlinedButton>());
      expect(
        find.descendant(
          of: addSpeciesChip,
          matching: find.byType(OutlinedButton),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: addSpeciesChip, matching: find.text('Species')),
        findsOneWidget,
      );
      final finish = tester.getRect(finishButton);
      final species = tester.getRect(addSpeciesChip);
      final buttons = tester.getRect(tallyButton(unidentifiedClass));
      expect(finish.top, species.top);
      expect(finish.height, greaterThanOrEqualTo(56));
      expect(species.height, greaterThanOrEqualTo(56));
      expect(finish.width, greaterThan(species.width));
      expect(species.right, lessThan(finish.left));
      expect(finish.top, greaterThan(buttons.bottom));
      // The other species' chips moved above the buttons.
      expect(
        tester.getRect(tallyChip('feral_hog')).bottom,
        lessThanOrEqualTo(tester.getRect(tallyButton(buckClass)).top),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets("S08-3 C4: a button's label is 22 sp and its number 48 sp, "
        'both full white', (tester) async {
      useTallScreen(tester);
      await openTally(tester);
      final label = tester.widget<Text>(
        find.descendant(
          of: tallyButton(buckClass),
          matching: find.text('Buck'),
        ),
      );
      final number = tester.widget<Text>(
        find.descendant(
          of: tallyButton(buckClass),
          matching: find.byKey(const ValueKey('tally-button-count')),
        ),
      );
      expect(label.style!.fontSize, 22);
      expect(label.style!.color, Colors.white);
      expect(number.style!.fontSize, 48);
      expect(number.style!.color, Colors.white);
    });
  });

  test('S07-9: the tally route is AppRoutes.tally', () {
    expect(AppRoutes.tally('abc'), '/log/abc/tally');
    expect(tallyTheme.brightness, Brightness.dark);
  });
}
