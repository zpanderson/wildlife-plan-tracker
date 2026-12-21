// S02-19 batch 2 on the app's screens: plans with no activities or an
// activity without practices save (AC12), work for a plan's practice in a
// year the plan doesn't include it is kept and shown apart (AC17, AC18).
//
// Reads use plain queries (see the note in test/support/test_app.dart).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/coverage_banner.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

Finder inFinder(Finder of, Finder matching) =>
    find.descendant(of: of, matching: matching);

Finder outsideSection() => find.byKey(const ValueKey('outside-plan-years'));

/// A draft for "Home Ranch" at Review with start year 2026, [activities]
/// and [practices], opened from Home.
Future<(TestApp, Property)> openReview(
  WidgetTester tester, {
  List<Activity> activities = const [],
  List<PracticeFields> practices = const [],
}) async {
  useTallScreen(tester);
  final app = TestApp();
  final property = await app.addProperty('Home Ranch');
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      startYear: const Value(2026),
      activities: Value(activities),
      importStep: const Value(5),
    ),
  );
  for (final practice in practices) {
    await app.plans.addPractice(draft.id, practice);
  }
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 5 of 5: Review'), findsOneWidget);
  return (app, property);
}

Future<void> savePlan(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save plan'));

/// Picks [day] in the date picker opened from the "Date" field, going
/// forward [months] months first.
Future<void> pickForward(WidgetTester tester, int day, {int months = 0}) async {
  await tapVisible(tester, find.byKey(const ValueKey('date-Date')));
  final dialog = find.byType(DatePickerDialog);
  for (var i = 0; i < months; i++) {
    await tester.tap(inFinder(dialog, find.byTooltip('Next month')));
    await tester.pumpAndSettle();
  }
  await tester.tap(inFinder(dialog, find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(inFinder(dialog, find.text('OK')));
  await tester.pumpAndSettle();
}

void main() {
  group('S02-19 AC12: plans that used to be refused', () {
    testWidgets(
      'S02-19 AC12: a draft with no activities saves as version 1, and Home shows the error-level banner, every activity "Not in plan" and "No practices in your plan for 2026."',
      (tester) async {
        final (app, property) = await openReview(tester);
        expect(
          inFinder(
            find.byType(CoverageBanner),
            find.byIcon(Icons.error_outline),
          ),
          findsOneWidget,
        );
        await savePlan(tester);

        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final saved = (await app.plans.getVersions(property.id)).single;
        expect(saved.versionNumber, 1);
        expect(saved.activities, isEmpty);

        final banner = find.byType(CoverageBanner);
        expect(
          inFinder(
            banner,
            find.text(
              "This plan covers 0 of the 7 activities. It doesn't meet the "
              'minimum of 3.',
            ),
          ),
          findsOneWidget,
        );
        expect(
          inFinder(banner, find.byIcon(Icons.error_outline)),
          findsOneWidget,
        );
        expect(inFinder(banner, find.text('Recommendation')), findsOneWidget);
        expect(threeOfSevenCard(), findsOneWidget);
        for (final activity in Activity.values) {
          expect(
            textsIn(tester, activityRow(activity)).last,
            'Not in plan',
            reason: activity.name,
          );
        }
        expect(find.text('Planned practices'), findsOneWidget);
        expect(
          find.text('No practices in your plan for 2026.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S02-19 AC12: a draft with an activity that has no practice saves as version 1',
      (tester) async {
        final (app, property) = await openReview(
          tester,
          activities: const [Activity.habitatControl, Activity.census],
          practices: [
            practiceFields(
              'Spotlight counts',
              Activity.census,
              unit: PracticeUnit.each,
            ),
          ],
        );
        expect(
          find.text(
            "Habitat control has no practice yet, so it can't count toward "
            '3-of-7. Add one, or go back and untick it.',
          ),
          findsOneWidget,
        );
        await savePlan(tester);

        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final saved = (await app.plans.getVersions(property.id)).single;
        expect(saved.activities, [Activity.habitatControl, Activity.census]);
        expect(find.text('No practices in your plan for 2026.'), findsNothing);
      },
    );
  });

  group('S02-19 AC17 AC18: work outside the plan\'s years', () {
    testWidgets(
      'S02-19 AC17: in a 2024–2028 plan, Brush management dated 2029-03-01 gets the Recommendation for 2029 and saves with its practice and version',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await appWithPlan(
          [practiceFields('Brush management', Activity.habitatControl)],
          startYear: 2024,
          endYear: 2028,
          now: DateTime.utc(2029, 6, 1, 15),
        );
        await app.pump(tester);
        await chooseYear(tester, 2028);
        await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Brush management'));
        await tester.pumpAndSettle();
        // A past year opens on Dec 31, 2028; go to March 2029.
        await pickForward(tester, 1, months: 3);

        expect(
          find.text(
            "Brush management isn't in your plan for 2029, so this entry "
            "won't count toward 2029's progress or 3-of-7. It's kept with the "
            'practice and marked "Outside plan years". If the work is part of '
            'your plan, update the plan.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        final entry = (await app.db.select(app.db.logEntries).get()).single;
        expect(entry.startDate, DateTime.utc(2029, 3, 1));
        expect(entry.practiceKey, practices.single.practiceKey);
        expect(entry.planVersionId, practices.single.planVersionId);
      },
    );

    testWidgets(
      'S02-19 AC18: Home lists work for a practice the plan doesn\'t include in 2026 under "Outside the plan\'s years", after "Unplanned work", and Entries shows the chip',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan([
          practiceFields('Brush management', Activity.habitatControl),
          practiceFields(
            'Spotlight counts',
            Activity.census,
            unit: PracticeUnit.each,
            years: [2027],
          ),
        ], startYear: 2025);
        final spotlight = practices.last;
        for (final day in [1, 8]) {
          await app.logWork(
            propertyId: property.id,
            practice: spotlight,
            date: DateTime.utc(2026, 9, day),
          );
        }
        await app.logWork(
          propertyId: property.id,
          activity: Activity.erosionControl,
          date: DateTime.utc(2026, 4, 1),
          description: 'Fixed a gully',
          unit: PracticeUnit.acres,
          amount: 2,
        );
        await app.pump(tester);

        final section = outsideSection();
        expect(section, findsOneWidget);
        expect(
          inFinder(section, find.text("Outside the plan's years")),
          findsOneWidget,
        );
        expect(
          inFinder(
            section,
            find.text(
              "Logged for practices your plan doesn't include in 2026. They "
              "don't count toward this year's targets or 3-of-7.",
            ),
          ),
          findsOneWidget,
        );
        final row = find.byKey(ValueKey('outside-${spotlight.practiceKey}'));
        expect(textsIn(tester, row), [
          'Spotlight counts',
          'Census counts',
          '2 entries',
          'Outside plan years',
        ]);
        final unplanned = find.byKey(const ValueKey('unplanned-work'));
        expect(unplanned, findsOneWidget);
        expect(
          tester.getTopLeft(section).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(unplanned).dy),
        );
        // They don't count: census is still "Not in plan" for 2026.
        expect(
          textsIn(tester, activityRow(Activity.census)).last,
          'Not in plan',
        );

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        final entries = await app.db.select(app.db.logEntries).get();
        for (final e in entries.where((e) => e.practiceKey != null)) {
          final tile = find.byKey(ValueKey('entry-${e.id}'));
          expect(
            inFinder(tile, find.text('Outside plan years')),
            findsOneWidget,
          );
          expect(inFinder(tile, find.text('Unplanned')), findsNothing);
        }
        final gully = entries.singleWhere((e) => e.practiceKey == null);
        expect(
          inFinder(
            find.byKey(ValueKey('entry-${gully.id}')),
            find.text('Unplanned'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S02-19 AC18: with no work outside the plan\'s years, the section is absent',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          fourPractices(),
          startYear: 2025,
        );
        await app.logWork(
          propertyId: property.id,
          practice: practices.first,
          date: DateTime.utc(2026, 3, 1),
          amount: 10,
        );
        await app.pump(tester);
        expect(threeOfSevenCard(), findsOneWidget);
        expect(outsideSection(), findsNothing);
      },
    );
  });
}
