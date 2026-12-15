// QA for the Entries tab (features/log/entries_screen.dart) over
// `entryRowsProvider` (core/app/year_providers.dart). S07-7 AC10, round 4:
// the list as a census entry comes and goes while it shows.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/year_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/census_form_helpers.dart';
import '../../support/home_helpers.dart' show navTab;
import '../../support/test_app.dart';

/// The Entries list's scroll offset.
double _offset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position
    .pixels;

/// Pumps one frame at a time, [frames] times, while [write] runs, and says
/// whether the list's spinner showed in any of them.
Future<bool> _spinnerWhile(
  WidgetTester tester,
  Future<void> Function() write, {
  int frames = 30,
}) async {
  await tester.runAsync(write);
  var spun = false;
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 16));
    final rows = ProviderScope.containerOf(
      tester.element(find.byType(ListView)),
    ).read(entryRowsProvider((propertyId: _propertyId, year: 2026)));
    if (!rows.hasValue ||
        find.byType(CircularProgressIndicator).evaluate().isNotEmpty) {
      spun = true;
    }
  }
  await tester.pumpAndSettle();
  return spun;
}

late String _propertyId;

void main() {
  group('QA S07-7 AC10 (round 4): the list while a census entry comes and '
      'goes', () {
    Future<(TestApp, String)> open(WidgetTester tester) async {
      final (app, property, practices) = await censusApp();
      _propertyId = property.id;
      for (var day = 1; day <= 25; day++) {
        await app.logWork(
          propertyId: property.id,
          practice: practices[2],
          date: DateTime.utc(2026, 10, day),
          amount: 2,
        );
      }
      await logOtherSurvey(
        app,
        property.id,
        date: DateTime.utc(2026, 1, 5),
        counts: {deerBucks: 2},
      );
      await pumpCensusApp(tester, app);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(_offset(tester), greaterThan(0));
      return (app, property.id);
    }

    testWidgets('QA S07-7 AC10 (round 4): a plain entry added while the list '
        'shows keeps its rows and its place (as before S07-7)', (tester) async {
      final (app, propertyId) = await open(tester);
      final before = _offset(tester);

      final spun = await _spinnerWhile(
        tester,
        () => app.logWork(
          propertyId: propertyId,
          activity: Activity.habitatControl,
          description: 'Cleared a fence line',
          date: DateTime.utc(2026, 3, 1),
        ),
      );
      expect(spun, isFalse);
      expect(_offset(tester), before);
    });

    testWidgets('QA S07-7 AC10 (round 4, observation 16): a census entry added '
        'while the list shows keeps its rows and its place', (tester) async {
      final (app, propertyId) = await open(tester);
      final before = _offset(tester);

      final spun = await _spinnerWhile(
        tester,
        () => logOtherSurvey(
          app,
          propertyId,
          date: DateTime.utc(2026, 3, 1),
          counts: {deerDoes: 3},
        ),
      );
      expect(spun, isFalse, reason: 'the list showed its spinner');
      expect(_offset(tester), before, reason: 'the list lost its place');
      final rows = ProviderScope.containerOf(
        tester.element(find.byType(ListView)),
      ).read(entryRowsProvider((propertyId: propertyId, year: 2026)));
      expect(rows.requireValue, hasLength(27));
      expect([
        for (final row in rows.requireValue) ?row.censusLine,
      ], hasLength(2));
    });
  });
}
