// QA for the tally (features/log/census/tally_screen.dart), S07-9, round 6:
// a tap never counts twice when its write is slow, answers late or fails;
// "Undo" of a tap still on its way when the tally is left; and a failed tap
// among others. (Observations 21 and 22's "(as built)" tests were deleted
// by S07-26, whose tests in tally_screen_test.dart took their place.)
//
// QA round 8 (2026-12-17), S07-26: a tap made while "Set the count" is on
// its way, in either order its write and the set's can take; a tap still
// on its way when "Set" is tapped; the tally left while a set writes; a
// chip's set beside the main species' "Unidentified" taps; and "+" naming
// a species new to the tally.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ValueKey;
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/tally_helpers.dart';

/// The census write path whose taps write at once but answer only when
/// [answer] completes: the line is in the database (and read back by the
/// tally's stream) before `addTap` returns. With [failAfterWrite], the tap
/// is written and then throws, as a write whose answer is lost.
class _LateAnswer extends CensusService {
  _LateAnswer(CountRanch ranch) : this._(censusServiceOf(ranch.app));

  _LateAnswer._(CensusService base)
    : super(db: base.db, entryService: base.entryService);

  Completer<void>? answer;

  @override
  Future<String> addTap(String surveyId, CountKey key, {String? lineId}) async {
    final id = await super.addTap(surveyId, key, lineId: lineId);
    final wait = answer;
    if (wait != null) await wait.future;
    return id;
  }
}

/// The census write path whose taps each wait for their own gate (by the
/// order they were asked for) and then write, or throw when their number
/// is in [failing].
class _Scripted extends CensusService {
  _Scripted(CountRanch ranch) : this._(censusServiceOf(ranch.app));

  _Scripted._(CensusService base)
    : super(db: base.db, entryService: base.entryService);

  /// Tap number (0-based) to its gate; a tap with none writes at once.
  final gates = <int, Completer<void>>{};

  /// Taps (0-based) that throw once their gate opens.
  final failing = <int>{};

  var _asked = 0;

  @override
  Future<String> addTap(String surveyId, CountKey key, {String? lineId}) async {
    final n = _asked++;
    if (gates[n] case final gate?) await gate.future;
    if (failing.contains(n)) {
      throw WriteRefused(WriteRefusalReason.invalid, 'refused');
    }
    return super.addTap(surveyId, key, lineId: lineId);
  }
}

/// A count in progress, the app pumped at Home with [census] as the
/// census write path when given, and the tally opened from the banner.
Future<(CountRanch, String)> _openTally(
  WidgetTester tester, {
  Map<CountKey, int> counts = const {},
  CensusService Function(CountRanch ranch)? census,
}) async {
  final ranch = await CountRanch.make();
  final record = await countInProgress(ranch, counts: counts);
  final service = census?.call(ranch);
  await ranch.pump(
    tester,
    extra: [
      if (service != null) censusServiceProvider.overrideWithValue(service),
    ],
  );
  await tapAndSettle(tester, bannerContinue);
  expect(tally, findsOneWidget);
  return (ranch, record.entry.id);
}

void main() {
  group('QA S07-9 AC3 (round 6): a tap never counts twice', () {
    testWidgets('QA S07-9 AC3 (round 6): a tap whose line is read back before '
        'its write answers shows 1, not 2, before and after the answer', (
      tester,
    ) async {
      useTallScreen(tester);
      late _LateAnswer slow;
      final (ranch, entryId) = await _openTally(
        tester,
        census: (ranch) => slow = _LateAnswer(ranch),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      slow.answer = Completer<void>();
      await tester.tap(tallyButton(buckClass));
      await tester.pump();
      expect(buttonCount(tester, buckClass), '1');
      // The line is committed and read back by the tally's stream while
      // the write hasn't answered.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump();
      expect((await linesOf(ranch.app, survey.id)), hasLength(1));
      expect(buttonCount(tester, buckClass), '1');
      expect(undoText(tester), 'Buck · 1');

      slow.answer!.complete();
      slow.answer = null;
      await tester.pumpAndSettle();
      expect(buttonCount(tester, buckClass), '1');
      expect(topLineText(tester), endsWith('1 white-tailed deer'));

      // A second tap after it counts as the second.
      await tapAndSettle(tester, tallyButton(buckClass));
      expect(buttonCount(tester, buckClass), '2');
      expect(undoText(tester), 'Buck · 2');
      expect(await countsOf(ranch.app, survey.id), {
        (speciesKey: 'white_tailed_deer', classKey: buckClass): 2,
      });
    });

    testWidgets('QA S07-9 AC3 (round 6): of three taps, the second (held) '
        'fails after the third was written: only it steps back, the bar '
        'still names the third, and two lines are written', (tester) async {
      useTallScreen(tester);
      late _Scripted scripted;
      final (ranch, entryId) = await _openTally(
        tester,
        census: (ranch) => scripted = _Scripted(ranch),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      final second = Completer<void>();
      scripted
        ..gates[1] = second
        ..failing.add(1);

      await tapAndSettle(tester, tallyButton(doeClass));
      await tester.tap(tallyButton(doeClass));
      await tester.pump();
      expect(buttonCount(tester, doeClass), '2');
      await tapAndSettle(tester, tallyButton(fawnClass));
      expect(buttonCount(tester, fawnClass), '1');
      expect(undoText(tester), 'Fawn · 1');
      expect(await countsOf(ranch.app, survey.id), {
        deerDoes: 1,
        (speciesKey: 'white_tailed_deer', classKey: fawnClass): 1,
      });

      second.complete();
      await tester.pumpAndSettle();
      expect(buttonCount(tester, doeClass), '1');
      expect(buttonCount(tester, fawnClass), '1');
      expect(undoText(tester), 'Fawn · 1');
      expect(find.text("That tap couldn't be saved."), findsOneWidget);
      expect(await countsOf(ranch.app, survey.id), {
        deerDoes: 1,
        (speciesKey: 'white_tailed_deer', classKey: fawnClass): 1,
      });

      // "Undo" then removes the fawn, and the bar names the first doe.
      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, fawnClass), '0');
      expect(undoText(tester), 'Doe · 1');
      // The next tap counts from what is stored.
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(buttonCount(tester, doeClass), '2');
      expect(undoText(tester), 'Doe · 2');
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 2});
    });

    testWidgets('QA S07-9 AC4, AC10 (round 6): "Undo" of a tap still on its '
        'way, then Back before the write ends: the line is written and then '
        'removed, and the tally opened again shows 0', (tester) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await _openTally(
        tester,
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      held.gate = Completer<void>();
      await tester.tap(tallyButton(buckClass));
      await tester.pump();
      await tester.tap(undoButton);
      await tester.pump();
      expect(buttonCount(tester, buckClass), '0');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tally, findsNothing);

      held.gate!.complete();
      held.gate = null;
      await tester.pumpAndSettle();
      final lines = await linesOf(ranch.app, survey.id);
      expect(lines, hasLength(1));
      expect(lines.single.deletedAt, isNotNull);

      await tapAndSettle(tester, bannerContinue);
      expect(buttonCount(tester, buckClass), '0');
      expect(undoBar, findsNothing);
    });

    testWidgets('QA S07-9 AC10 (round 6): a tap still on its way when the '
        'tally is left is written, and the tally opened again shows it', (
      tester,
    ) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await _openTally(
        tester,
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      held.gate = Completer<void>();
      await tester.tap(tallyButton(fawnClass));
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      held.gate!.complete();
      held.gate = null;
      await tester.pumpAndSettle();
      expect(await countsOf(ranch.app, survey.id), {
        (speciesKey: 'white_tailed_deer', classKey: fawnClass): 1,
      });
      // No message for a tap that was saved, on Home or elsewhere.
      expect(find.text("That tap couldn't be saved."), findsNothing);
      await tapAndSettle(tester, bannerContinue);
      expect(buttonCount(tester, fawnClass), '1');
    });
  });

  group('QA S07-26 (round 8): the undo history around "Set the count"', () {
    /// Doe at 11, one Doe tap (12), then "Set the count" of Doe to 5 with
    /// the set held at its start ([HeldCensus.setGate]).
    Future<(CountRanch, String, HeldCensus)> setHeld(
      WidgetTester tester,
    ) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await _openTally(
        tester,
        counts: {deerDoes: 11},
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(undoText(tester), 'Doe · 12');
      held.setGate = Completer<void>();
      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '5');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      return (ranch, entryId, held);
    }

    testWidgets('QA S07-26 AC3 (round 8): a tap made while "Set the count" '
        "writes, whose line is written after the set's, stays in the "
        'history: its "Undo" removes its own line only and leaves the set '
        'number, and the first tap is gone from the history', (tester) async {
      final (ranch, entryId, held) = await setHeld(tester);
      final survey = await liveSurveyOf(ranch.app, entryId);
      held.gate = Completer<void>();
      await tester.tap(tallyButton(doeClass));
      await tester.pump();
      held.setGate!.complete();
      held.setGate = null;
      await tester.pumpAndSettle();
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 5});
      held.gate!.complete();
      held.gate = null;
      await tester.pumpAndSettle();
      expect(buttonCount(tester, doeClass), '6');
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 6});
      expect(undoBar, findsOneWidget);

      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, doeClass), '5');
      expect(undoBar, findsNothing);
      expect(find.text("The count couldn't be saved."), findsNothing);
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 5});
      expect(held.taps, 2);
    });

    testWidgets('QA S07-26 AC1, AC3 (round 8, as built, observation 28): '
        'the bar of a tap made while a set writes keeps the number shown at '
        'the tap ("Doe · 13") beside the button that reads 6 once the set '
        'is written', (tester) async {
      final (ranch, entryId, held) = await setHeld(tester);
      held.gate = Completer<void>();
      await tester.tap(tallyButton(doeClass));
      await tester.pump();
      expect(buttonCount(tester, doeClass), '13');
      expect(undoText(tester), 'Doe · 13');
      held.setGate!.complete();
      held.setGate = null;
      await tester.pumpAndSettle();
      held.gate!.complete();
      held.gate = null;
      await tester.pumpAndSettle();
      expect(buttonCount(tester, doeClass), '6');
      expect(undoText(tester), 'Doe · 13');
    });

    testWidgets('QA S07-26 AC3 (round 8, as built, observation 29): a tap '
        'made while a set is on its way whose line is written before the '
        "set's is lowered by the set; its \"Undo\" is then refused", (
      tester,
    ) async {
      final (ranch, entryId, held) = await setHeld(tester);
      final survey = await liveSurveyOf(ranch.app, entryId);
      // The tap's line is the newest, so the set lowers it first.
      ranch.app.now = ranch.app.now.add(const Duration(seconds: 1));
      await tapAndSettle(tester, tallyButton(doeClass));
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 13});
      held.setGate!.complete();
      held.setGate = null;
      await tester.pumpAndSettle();
      expect(buttonCount(tester, doeClass), '5');
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 5});
      // As built: the tap stays in the history, though the set removed its
      // line; its "Undo" is refused and the number stays.
      expect(undoText(tester), 'Doe · 13');
      await tapAndSettle(tester, undoButton);
      expect(find.text("The count couldn't be saved."), findsOneWidget);
      expect(buttonCount(tester, doeClass), '5');
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 5});
    });

    testWidgets('QA S07-26 AC3 (round 8, as built, observation 29): a tap '
        'still on its way when "Set" is tapped leaves the history with the '
        "set's taps, and its line lands on the set number: 5 reads 6 with "
        'no "Undo"', (tester) async {
      useTallScreen(tester);
      late HeldCensus held;
      final (ranch, entryId) = await _openTally(
        tester,
        counts: {deerDoes: 11},
        census: (ranch) => held = HeldCensus(ranch.app),
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      held.gate = Completer<void>();
      await tester.tap(tallyButton(doeClass));
      await tester.pump();
      expect(buttonCount(tester, doeClass), '12');
      await longPressAndSettle(tester, tallyButton(doeClass));
      await tester.enterText(setCountField, '5');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 5});
      held.gate!.complete();
      held.gate = null;
      await tester.pumpAndSettle();
      // The tap counts once, after the set; the history has nothing left.
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 6});
      expect(buttonCount(tester, doeClass), '6');
      expect(undoBar, findsNothing);
    });

    testWidgets('QA S07-26 AC3 (round 8, D48): the tally left while "Set the '
        'count" writes: the set is stored, nothing is said or thrown, and the '
        'tally opened again shows 5 with no bar', (tester) async {
      final (ranch, entryId, held) = await setHeld(tester);
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tally, findsNothing);
      held.setGate!.complete();
      held.setGate = null;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await countsOf(ranch.app, survey.id), {deerDoes: 5});
      expect(find.text("The count couldn't be saved."), findsNothing);
      await tapAndSettle(tester, bannerContinue);
      expect(buttonCount(tester, doeClass), '5');
      expect(undoBar, findsNothing);
    });

    testWidgets("QA S07-26 AC4 (round 8): a chip's set takes out its own "
        'species\' taps only: the main species\' "Unidentified" taps (the '
        'same class) stay', (tester) async {
      useTallScreen(tester);
      final (ranch, entryId) = await _openTally(
        tester,
        counts: {hogsUnknown: 2},
      );
      final survey = await liveSurveyOf(ranch.app, entryId);
      await tapAndSettle(tester, tallyButton(unidentifiedClass));
      await tapAndSettle(tester, tallyChip('feral_hog'));
      expect(undoText(tester), 'Feral hog · 3');
      await longPressAndSettle(tester, tallyChip('feral_hog'));
      await tester.enterText(setCountField, '9');
      await tester.pump();
      await tapAndSettle(tester, setCountConfirm);
      expect(chipText(tester, 'feral_hog'), 'Feral hog 9');
      expect(undoText(tester), 'Unidentified · 1');
      await tapAndSettle(tester, undoButton);
      expect(buttonCount(tester, unidentifiedClass), '0');
      expect(undoBar, findsNothing);
      expect(await countsOf(ranch.app, survey.id), {hogsUnknown: 9});
    });

    testWidgets('QA S07-26 AC1 (round 8): "+" picking a species new to the '
        'tally names its new chip\'s number, "Coyote · 1"', (tester) async {
      useTallScreen(tester);
      await _openTally(tester);
      await tapAndSettle(tester, addSpeciesChip);
      await tapAndSettle(
        tester,
        find.byKey(const ValueKey('species-pick-coyote')),
      );
      expect(chipText(tester, 'coyote'), 'Coyote 1');
      expect(undoText(tester), 'Coyote · 1');
    });
  });
}
