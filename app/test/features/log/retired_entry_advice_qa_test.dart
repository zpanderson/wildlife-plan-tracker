// QA round 10: S02-23 AC7 and AC8 through "Edit entry", beyond AC7's
// case: the move onto the drop date itself, into the year before the plan,
// and back again, with Save never blocked, and the screen with the advice
// against the tap-target and contrast guidelines in both themes.
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';

import '../../support/home_helpers.dart';
import '../../support/source_links.dart';
import '../../support/test_app.dart';
import '../accessibility_qa_test.dart' show expectGuidelines;
import 'entry_screen_test.dart'
    show
        addEntry,
        fieldTexts,
        localAt,
        pickDay,
        pumpApp,
        pushEntry,
        ranch,
        saveForm,
        stored,
        tapEdit;

const _retiredAdvice =
    'Brush management was dropped from your plan on Jul 1, 2026, so this '
    "entry won't count toward 2026's targets or 3-of-7. It's kept with the "
    'practice and marked "Retired". If the work is part of your plan, update '
    'the plan.';

final _guidelinesTitle = diskReferences()
    .byId(ReferenceIds.comptroller96354)!
    .title;

final _advice = find.byKey(const ValueKey('plan-year-advice'));

Finder _inAdvice(Finder matching) =>
    find.descendant(of: _advice, matching: matching);

/// AC7's setup: v1 (2026-01-01 to 2026-06-30) with Brush management, v2
/// from 2026-07-01 without it, today 2026-11-30 (local), and a Brush
/// management entry dated 2026-03-01. [now] moves today.
Future<(TestApp, LogEntry)> _retiredBrushEntry({DateTime? now}) async {
  final (app, property, [brush, _]) = await ranch(
    now: now ?? localAt(2026, 11, 30, 10),
  );
  final entry = await addEntry(
    app,
    property,
    practice: brush,
    date: DateTime.utc(2026, 3, 1),
    amount: 10,
  );
  final draft = await app.plans.startEdit(property.id);
  final copy = (await app.plans.getPractices(draft.id))
      .singleWhere((p) => p.practiceKey == brush.practiceKey);
  await app.plans.deletePractice(copy.id);
  final saved = await app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2026, 7, 1),
    changeNote: 'Dropped brush',
  );
  expect(saved.inPlace, isFalse);
  return (app, entry);
}

void main() {
  testWidgets(
    'QA S02-23 AC7: moved onto the drop date (Jul 1) the retired advice shows; moved back to Mar 15 it goes; moved to Jul 1 again and saved, "Retired" on Version 2',
    (tester) async {
      useTallScreen(tester);
      final (app, entry) = await _retiredBrushEntry();
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);

      await tapEdit(tester);
      await pickDay(tester, 'Date', 1, months: 4);
      expect(_inAdvice(find.text(_retiredAdvice)), findsOneWidget);
      await pickDay(tester, 'Date', 15, months: -4);
      expect(_advice, findsNothing);
      await pickDay(tester, 'Date', 1, months: 4);
      expect(_inAdvice(find.text(_retiredAdvice)), findsOneWidget);

      await saveForm(tester);
      expect(appBarText('Entry'), findsOneWidget);
      expect(find.text('Jul 1, 2026'), findsOneWidget);
      expect(find.text('Retired'), findsOneWidget);
      expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
    },
  );

  testWidgets(
    'QA S02-23 AC8: today Feb 1, 2027, moved into 2027 the advice is S02-19 AC17\'s for 2027 (brush was retired in 2026, not 2027) with its kind, level and source, and Save works; moved within 2026 it is the retired advice',
    (tester) async {
      useTallScreen(tester);
      final (app, entry) = await _retiredBrushEntry(
        now: localAt(2027, 2, 1, 10),
      );
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);

      await tapEdit(tester);
      await pickDay(tester, 'Date', 1, months: 5);
      expect(_inAdvice(find.text(_retiredAdvice)), findsOneWidget);
      await pickDay(tester, 'Date', 15, months: 5);
      expect(
        _inAdvice(
          find.text(
            "Brush management isn't in your plan for 2027, so this entry "
            "won't count toward 2027's progress or 3-of-7. It's kept with the "
            'practice and marked "Outside plan years". If the work is part of '
            'your plan, update the plan.',
          ),
        ),
        findsOneWidget,
      );
      expect(_inAdvice(find.text('Recommendation')), findsOneWidget);
      expect(_inAdvice(find.byIcon(Icons.info)), findsOneWidget);
      expect(
        _inAdvice(sourceLinkContaining('Based on: $_guidelinesTitle')),
        findsOneWidget,
      );

      await saveForm(tester);
      expect(appBarText('Entry'), findsOneWidget);
      expect(find.text('Jan 15, 2027'), findsOneWidget);
      expect(find.text('Outside plan years'), findsOneWidget);
      expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
      final row = await stored(app, entry.id);
      expect(row.startDate, DateTime.utc(2027, 1, 15));
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-23 AC7: "Edit entry" with the retired advice meets the tap target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        useTallScreen(tester);
        final (app, entry) = await _retiredBrushEntry();
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        await tapEdit(tester);
        await pickDay(tester, 'Date', 1, months: 5);
        expect(_inAdvice(find.text(_retiredAdvice)), findsOneWidget);

        await expectGuidelines(tester, 'Edit entry (${brightness.name})');
      },
    );
  }
}
