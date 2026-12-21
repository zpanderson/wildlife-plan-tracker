// S02-23 AC7 (observations 6a-6, 90 and 100): "Edit entry"'s advice for a
// retired practice's entry moved within its year names "Retired".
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

/// v1 (2026-01-01 to 2026-06-30) with Brush management and Spotlight
/// counts, v2 from 2026-07-01 without Brush management, today 2026-11-30,
/// and a Brush management entry dated 2026-03-01.
Future<(TestApp, LogEntry)> _retiredBrushEntry() async {
  final (app, property, [brush, _]) = await ranch(
    now: localAt(2026, 11, 30, 10),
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
    'S02-23 AC7: a retired practice\'s entry moved to Aug 1 shows "dropped from your plan on Jul 1, 2026 … marked "Retired"", saves, and shows "Retired" and "Version 2"',
    (tester) async {
      useTallScreen(tester);
      final (app, entry) = await _retiredBrushEntry();
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      expect(find.text('Retired'), findsOneWidget);
      expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 1']);

      await tapEdit(tester);
      expect(_advice, findsNothing);
      await pickDay(tester, 'Date', 1, months: 5);
      expect(_advice, findsOneWidget);
      expect(_inAdvice(find.text(_retiredAdvice)), findsOneWidget);
      expect(_inAdvice(find.text('Recommendation')), findsOneWidget);
      expect(_inAdvice(find.byIcon(Icons.info)), findsOneWidget);
      expect(
        _inAdvice(sourceLinkContaining('Based on: $_guidelinesTitle')),
        findsOneWidget,
      );
      expect(find.textContaining('Outside plan years'), findsNothing);

      await saveForm(tester);
      expect(appBarText('Entry'), findsOneWidget);
      expect(find.text('Aug 1, 2026'), findsOneWidget);
      expect(find.text('Retired'), findsOneWidget);
      expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
    },
  );

  testWidgets(
    'S02-23 AC7: the same entry moved to Apr 1 instead shows no advice, since v1 has the practice',
    (tester) async {
      useTallScreen(tester);
      final (app, entry) = await _retiredBrushEntry();
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);

      await tapEdit(tester);
      await pickDay(tester, 'Date', 1, months: 1);
      expect(_advice, findsNothing);
      await saveForm(tester);
      expect(find.text('Apr 1, 2026'), findsOneWidget);
      expect(find.text('Retired'), findsOneWidget);
      expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 1']);
    },
  );
}
