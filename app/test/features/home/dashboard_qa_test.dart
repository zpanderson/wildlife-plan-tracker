// QA widget tests for S01-10 (Home dashboard): the year selector across
// years with no plan, exactly 3 met, unplanned-only work, Mark done and
// Undo across years, progress over 100% and decimals, the coverage banner
// per year, long text at 320 dp and the accessibility guidelines.
//
// Reads go through plain queries (`select(...).get()`), never `.first` of a
// stream the app watches (see test/support/test_app.dart).
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/core/widgets/coverage_banner.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_switcher_sheet.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

Finder logWorkFab() => find.widgetWithText(FloatingActionButton, 'Log work');

/// The years in the open year menu, top to bottom.
List<int?> menuYears(WidgetTester tester) => tester
    .widgetList<PopupMenuItem<int>>(find.byType(PopupMenuItem<int>))
    .map((item) => item.value)
    .toList();

Future<List<PracticeCompletion>> allMarks(TestApp app) =>
    app.db.select(app.db.practiceCompletions).get();

/// A 320 x 2400 dp screen.
void useNarrowScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(640, 4800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

LinearProgressIndicator barOf(WidgetTester tester, PlannedPractice practice) =>
    tester.widget(inRow(practice, find.byType(LinearProgressIndicator)));

void main() {
  group('years with no plan (AC1, AC10)', () {
    testWidgets(
      'QA S01-10 AC1 AC10: a 2024–2025 plan viewed from 2026 offers 2026 to 2024; 2026 has no plan, earlier years have the dashboard',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          fourPractices(),
          startYear: 2024,
          endYear: 2025,
        );
        final brush = practices.first;
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 3, 1),
          amount: 20,
        );
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2025, 3, 1),
          amount: 60,
        );
        await app.pump(tester);

        expect(find.text('No plan in effect for 2026.'), findsOneWidget);
        expect(threeOfSevenCard(), findsNothing);
        expect(find.text('Planned practices'), findsNothing);
        expect(find.byKey(const ValueKey('unplanned-work')), findsNothing);
        expect(find.textContaining('This plan covers'), findsNothing);
        expect(find.textContaining('On track:'), findsNothing);
        // The plan is still saved, so the year button and Log work stay.
        expect(yearButton(), findsOneWidget);
        expect(logWorkFab(), findsOneWidget);

        await tester.tap(yearButton());
        await tester.pumpAndSettle();
        expect(menuYears(tester), [2026, 2025, 2024]);
        await tester.tap(find.widgetWithText(PopupMenuItem<int>, '2025'));
        await tester.pumpAndSettle();
        expect(find.text('Activities met in 2025'), findsOneWidget);
        expect(inRow(brush, find.text('60 of 60 acres')), findsOneWidget);
        expect(find.text('No plan in effect for 2026.'), findsNothing);

        await chooseYear(tester, 2024);
        expect(find.text('Activities met in 2024'), findsOneWidget);
        expect(inRow(brush, find.text('0 of 60 acres')), findsOneWidget);
        expect(find.text('Minimum not met'), findsOneWidget);

        // Entries for 2026 still lists the year's work, as unplanned.
        await chooseYear(tester, 2026);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        final rows = await app.db.select(app.db.logEntries).get();
        final in2026 = rows.singleWhere((e) => e.startDate.year == 2026);
        final row = find.byKey(ValueKey('entry-${in2026.id}'));
        // S02-19 AC18: a plan practice logged in a year the plan doesn't
        // cover is "Outside plan years", not "Unplanned".
        expect(textsIn(tester, row), [
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Mar 1 · Habitat control',
          'Outside plan years',
          '20 acres',
        ]);
      },
    );

    testWidgets(
      'QA S01-10 AC1 AC10: a plan that starts next year offers only this year, with no plan in effect; Log work offers only unplanned work',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(fourPractices(), startYear: 2027);
        await app.pump(tester);

        expect(find.text('No plan in effect for 2026.'), findsOneWidget);
        expect(threeOfSevenCard(), findsNothing);
        // S08-10 H8 (2026-12-21): one year to offer is plain text, no menu.
        expect(
          find.descendant(of: yearButton(), matching: find.text('2026')),
          findsOneWidget,
        );
        expect(find.byType(PopupMenuButton<int>), findsNothing);

        await tester.tap(logWorkFab());
        await tester.pumpAndSettle();
        expect(appBarText('Pick a practice'), findsOneWidget);
        expect(find.text('Brush management'), findsNothing);
        expect(find.text('Recent'), findsNothing);
        expect(find.byKey(const ValueKey('pick-unplanned')), findsOneWidget);
        expect(find.byType(ListTile), findsOneWidget);
      },
    );

    testWidgets(
      'QA S01-10 AC1: a year chosen on Entries shows on Home; a property whose selector lacks it shows its current year and keeps the choice for switching back',
      (tester) async {
        useTallScreen(tester);
        final (app, first, _) = await appWithPlan(
          fourPractices(),
          startYear: 2024,
        );
        await app.properties.update(
          first.id,
          const PropertyFields(name: 'A Ranch'),
        );
        final second = await app.addProperty('B Ranch');
        await app.addPlan(
          second.id,
          practices: [practiceFields('Gully shaping', Activity.erosionControl)],
        );
        await app.pump(tester);
        expect(appBarText('A Ranch'), findsOneWidget);

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        await chooseYear(tester, 2024);
        expect(find.text('No work logged in 2024 yet.'), findsOneWidget);
        await tester.tap(navTab('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Activities met in 2024'), findsOneWidget);
        expect(
          find.descendant(of: yearButton(), matching: find.text('2024')),
          findsOneWidget,
        );

        // B's plan starts in 2026, so it shows 2026.
        await tester.tap(appBarText('A Ranch'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(PropertySwitcherSheet),
            matching: find.text('B Ranch'),
          ),
        );
        await tester.pumpAndSettle();
        expect(appBarText('B Ranch'), findsOneWidget);
        expect(find.text('Activities met in 2026'), findsOneWidget);
        // S08-10 H8 (2026-12-21): B offers one year, so it is plain text
        // with nothing to choose; A's choice is kept for switching back.
        expect(
          find.descendant(of: yearButton(), matching: find.text('2026')),
          findsOneWidget,
        );
        expect(find.byType(PopupMenuButton<int>), findsNothing);

        // Back on A it is still the year chosen there.
        await tester.tap(appBarText('B Ranch'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(PropertySwitcherSheet),
            matching: find.text('A Ranch'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Activities met in 2024'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S01-10 AC1: switching away and back without choosing keeps the earlier year',
      (tester) async {
        useTallScreen(tester);
        final (app, first, _) = await appWithPlan(
          fourPractices(),
          startYear: 2024,
        );
        final second = await app.addProperty('B Ranch');
        await app.addPlan(
          second.id,
          practices: [practiceFields('Gully shaping', Activity.erosionControl)],
        );
        await app.pump(tester);
        await chooseYear(tester, 2025);
        expect(find.text('Activities met in 2025'), findsOneWidget);

        Future<void> switchTo(String from, String to) async {
          await tester.tap(appBarText(from));
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(
              of: find.byType(PropertySwitcherSheet),
              matching: find.text(to),
            ),
          );
          await tester.pumpAndSettle();
        }

        await switchTo('Home Ranch', 'B Ranch');
        expect(find.text('Activities met in 2026'), findsOneWidget);
        await switchTo('B Ranch', 'Home Ranch');
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Activities met in 2025'), findsOneWidget);
        expect(first.id, isNotEmpty);
      },
    );
  });

  group('3-of-7 (AC2, AC3, AC5, AC9)', () {
    testWidgets(
      'QA S01-10 AC3 AC5: exactly 3 met on Oct 1 shows "3 of 7", "Minimum met" and no on-track warning',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          fourPractices(),
          now: DateTime.utc(2026, 10, 1, 12),
        );
        final [brush, _, water, spotlight] = practices;
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 3, 1),
          amount: 60,
        );
        await app.completions.markDone(property.id, water.practiceKey, 2026);
        await app.completions.markDone(
          property.id,
          spotlight.practiceKey,
          2026,
        );
        await app.pump(tester);

        expect(find.text('3 of 7'), findsOneWidget);
        expect(find.text('Minimum met'), findsOneWidget);
        expect(find.textContaining('On track:'), findsNothing);
        expect(find.byKey(const ValueKey('on-track-warning')), findsNothing);
        expect(find.textContaining('This plan covers'), findsNothing);
        expect(textsIn(tester, activityRow(Activity.predatorControl)), [
          'Predator control',
          'Not started',
        ]);

        // Undo one: 2 met, 2 on track, and from Oct 1 the warning shows.
        await tapVisible(tester, inRow(water, find.text('Undo')));
        expect(find.text('2 of 7'), findsOneWidget);
        expect(find.text('Not met yet, 1 more needed'), findsOneWidget);
        expect(
          find.text(
            'On track: 2 of 7 activities, with 3 months left in 2026. At least '
            '3 are needed.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QA S01-10 AC5 AC9: only unplanned work, under three activities, leaves "0 of 7" and every state as it was; on Oct 1 the warning counts 0',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          fourPractices(),
          now: DateTime.utc(2026, 10, 1, 12),
        );
        for (final activity in [
          Activity.habitatControl,
          Activity.supplementalFood,
          Activity.census,
        ]) {
          await app.logWork(
            propertyId: property.id,
            activity: activity,
            date: DateTime.utc(2026, 5, 1),
            description: 'Unplanned ${activity.label}',
            amount: 500,
            unit: PracticeUnit.acres,
          );
        }
        await app.pump(tester);

        expect(find.text('0 of 7'), findsOneWidget);
        expect(find.text('Not met yet, 3 more needed'), findsOneWidget);
        const expected = {
          Activity.habitatControl: 'Not started',
          Activity.erosionControl: 'Not in plan',
          Activity.predatorControl: 'Not started',
          Activity.supplementalWater: 'Not started',
          Activity.supplementalFood: 'Not in plan',
          Activity.supplementalShelter: 'Not in plan',
          Activity.census: 'Not started',
        };
        for (final MapEntry(key: activity, value: state) in expected.entries) {
          expect(textsIn(tester, activityRow(activity)).last, state);
        }
        expect(
          find.text(
            'On track: 0 of 7 activities, with 3 months left in 2026. At least '
            '3 are needed.',
          ),
          findsOneWidget,
        );
        expect(
          inRow(practices.first, find.text('0 of 60 acres')),
          findsOneWidget,
        );
        for (final activity in [
          Activity.habitatControl,
          Activity.supplementalFood,
          Activity.census,
        ]) {
          expect(
            textsIn(tester, find.byKey(ValueKey('unplanned-${activity.name}'))),
            [activity.label, '1 entry', 'Unplanned'],
          );
        }
      },
    );
  });

  group('Mark done and Undo (AC8)', () {
    testWidgets(
      'QA S01-10 AC8: marks in 2025 and 2026 are separate; Undo in 2026 leaves 2025 Done, and both survive a restart',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(
          fourPractices(),
          startYear: 2025,
        );
        final spotlight = practices[3];
        await app.pump(tester);

        await tapVisible(tester, inRow(spotlight, find.text('Mark done')));
        expect(inRow(spotlight, find.text('Done')), findsOneWidget);
        expect(textsIn(tester, activityRow(Activity.census)).last, 'Met');
        expect(find.text('1 of 7'), findsOneWidget);

        await chooseYear(tester, 2025);
        expect(inRow(spotlight, find.text('Not started')), findsOneWidget);
        expect(find.text('0 of 7'), findsOneWidget);
        await tapVisible(tester, inRow(spotlight, find.text('Mark done')));
        expect(inRow(spotlight, find.text('Undo')), findsOneWidget);
        expect(find.text('1 of 7'), findsOneWidget);

        await chooseYear(tester, 2026);
        await tapVisible(tester, inRow(spotlight, find.text('Undo')));
        expect(inRow(spotlight, find.text('Not started')), findsOneWidget);
        expect(inRow(spotlight, find.text('No entries')), findsOneWidget);
        expect(
          textsIn(tester, activityRow(Activity.census)).last,
          'Not started',
        );
        expect(find.text('0 of 7'), findsOneWidget);

        await chooseYear(tester, 2025);
        expect(inRow(spotlight, find.text('Done')), findsOneWidget);
        expect(inRow(spotlight, find.text('Undo')), findsOneWidget);

        var marks = await allMarks(app);
        expect(marks, hasLength(2));
        expect(marks.singleWhere((m) => m.year == 2025).deletedAt, isNull);
        expect(marks.singleWhere((m) => m.year == 2026).deletedAt, isNotNull);

        // Mark 2026 again: the same row comes back (S03-25 AC1; before
        // S03-25 this made a third row); a restart shows both years Done.
        final undone2026 = marks.singleWhere((m) => m.year == 2026).id;
        await chooseYear(tester, 2026);
        await tapVisible(tester, inRow(spotlight, find.text('Mark done')));
        marks = await allMarks(app);
        expect(marks, hasLength(2));
        expect(marks.singleWhere((m) => m.year == 2026).id, undone2026);
        expect(marks.where((m) => m.deletedAt == null).map((m) => m.year), {
          2025,
          2026,
        });

        await tester.pumpWidget(const SizedBox());
        await app.pump(tester);
        expect(find.text('Activities met in 2026'), findsOneWidget);
        expect(inRow(spotlight, find.text('Undo')), findsOneWidget);
        await chooseYear(tester, 2025);
        expect(inRow(spotlight, find.text('Undo')), findsOneWidget);
        expect(property.id, isNotEmpty);
      },
    );

    testWidgets(
      'QA S01-10 AC8 (Q5): a target practice has no Mark done, even with a stored mark',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan(fourPractices());
        final brush = practices.first;
        await app.completions.markDone(property.id, brush.practiceKey, 2026);
        await app.pump(tester);

        expect(inRow(brush, find.text('Mark done')), findsNothing);
        expect(inRow(brush, find.text('Undo')), findsNothing);
        expect(inRow(brush, find.text('Not started')), findsOneWidget);
        expect(inRow(brush, find.text('0 of 60 acres')), findsOneWidget);
        expect(
          textsIn(tester, activityRow(Activity.habitatControl)).last,
          'Not started',
        );
      },
    );
  });

  group('progress (AC7)', () {
    testWidgets(
      'QA S01-10 AC7: 600 of 60 fills the bar; 0.25 of 0.5 fills half; 12.5 + 0.25 of 12.75 is Done',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan([
          practiceFields(
            'Brush management',
            Activity.habitatControl,
            target: 60,
          ),
          practiceFields(
            'Fence-line management',
            Activity.supplementalShelter,
            unit: PracticeUnit.miles,
            target: 0.5,
          ),
          practiceFields(
            'Food plots',
            Activity.supplementalFood,
            target: 12.75,
          ),
        ]);
        final [brush, fence, food] = practices;
        Future<void> log(PlannedPractice practice, double amount) =>
            app.logWork(
              propertyId: property.id,
              practice: practice,
              date: DateTime.utc(2026, 3, 1),
              amount: amount,
            );
        await log(brush, 600);
        await log(fence, 0.25);
        await log(food, 12.5);
        await log(food, 0.25);
        await app.pump(tester);

        expect(barOf(tester, brush).value, 1.0);
        expect(inRow(brush, find.text('600 of 60 acres')), findsOneWidget);
        expect(inRow(brush, find.text('Done')), findsOneWidget);

        expect(barOf(tester, fence).value, 0.5);
        expect(inRow(fence, find.text('0.25 of 0.5 miles')), findsOneWidget);
        // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
        expect(inRow(fence, find.text('Started')), findsOneWidget);

        expect(barOf(tester, food).value, 1.0);
        expect(inRow(food, find.text('12.75 of 12.75 acres')), findsOneWidget);
        expect(inRow(food, find.text('Done')), findsOneWidget);
        expect(find.text('2 of 7'), findsOneWidget);
      },
    );
  });

  testWidgets(
    'QA S01-10 AC4: the coverage banner counts the practices of the shown year',
    (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan([
        ...fourPractices().sublist(0, 3),
        practiceFields(
          'Spotlight counts',
          Activity.census,
          unit: PracticeUnit.each,
          years: [2025],
        ),
      ], startYear: 2025);
      await app.pump(tester);

      expect(
        find.text(
          'This plan covers 3 of the 7 activities. If any one of them is '
          'missed in a year, the property drops below the minimum of 3.',
        ),
        findsOneWidget,
      );
      // In the coverage banner: the on-track warning, shown in November, is
      // a caution too since S02-19 AC7.
      expect(
        find.descendant(
          of: find.byType(CoverageBanner),
          matching: find.byIcon(Icons.info),
        ),
        findsOneWidget,
      );
      expect(textsIn(tester, activityRow(Activity.census)).last, 'Not in plan');

      await chooseYear(tester, 2025);
      expect(find.textContaining('This plan covers'), findsNothing);
      expect(textsIn(tester, activityRow(Activity.census)).last, 'Not started');
    },
  );

  group('320 dp and the accessibility guidelines (AC6, AC12)', () {
    Future<(TestApp, List<PlannedPractice>)> longData({
      int startYear = 2026,
    }) async {
      final (app, property, practices) = await appWithPlan(
        [
          PracticeFields(
            activity: Activity.habitatControl,
            description: 'Brush management ${'and mesquite control ' * 9}'
                .substring(0, 200),
            unit: PracticeUnit.acres,
            targetAmount: 9999999.99,
            location: 'North pasture ${'by the old windmill ' * 6}'.trim(),
            window: TimingWindow(8, 2),
          ),
          practiceFields(
            'W' * 120,
            Activity.supplementalWater,
            unit: PracticeUnit.gallons,
          ),
          practiceFields(
            'Spotlight counts',
            Activity.census,
            unit: PracticeUnit.each,
          ),
        ],
        startYear: startYear,
        now: DateTime.utc(2026, 10, 2, 12),
      );
      await app.properties.update(property.id, PropertyFields(name: 'R' * 100));
      await app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 2, 1),
        amount: 1234567.89,
      );
      await app.logWork(
        propertyId: property.id,
        activity: Activity.supplementalShelter,
        date: DateTime.utc(2026, 4, 1),
        description: 'U' * 200,
      );
      await app.completions.markDone(
        property.id,
        practices[2].practiceKey,
        2026,
      );
      return (app, practices);
    }

    testWidgets(
      'QA S01-10 AC6: 200-character descriptions, long locations, big numbers and a 100-character name fit a 320 dp screen',
      (tester) async {
        useNarrowScreen(tester);
        final (app, practices) = await longData();
        await app.pump(tester);
        expect(tester.takeException(), isNull);

        final brush = practices.first;
        final width =
            tester.view.physicalSize.width / tester.view.devicePixelRatio;
        expect(width, 320);
        for (final finder in [
          inRow(brush, find.textContaining('Brush management')),
          inRow(brush, find.textContaining('North pasture')),
          inRow(brush, find.text('1,234,567.89 of 9,999,999.99 acres')),
          inRow(brush, find.text('Aug–Feb')),
          // S08-10 QA round 2 (2026-12-21): Home's word, as the card's.
          inRow(brush, find.text('Started')),
          inRow(practices[1], find.text('W' * 120)),
          inRow(practices[1], find.text('Mark done')),
          inRow(practices[2], find.text('Undo')),
        ]) {
          // The list builds lazily: scroll each one into view first.
          await tester.scrollUntilVisible(
            finder,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(finder, findsOneWidget);
          final rect = tester.getRect(finder);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(width));
          expect(tester.takeException(), isNull);
        }
        // Scrolling the 3-of-7 card and the unplanned section into view
        // also overflows nothing.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('unplanned-supplementalShelter')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          threeOfSevenCard(),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        // The AppBar keeps the year button and menu on screen.
        expect(tester.getRect(yearButton()).right, lessThanOrEqualTo(width));
        expect(
          tester.getRect(find.byTooltip('Show menu')).right,
          lessThanOrEqualTo(width),
        );
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S01-10 AC12: at 320 dp, Home with long text and the open year menu meet the tap-target and contrast guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final handle = tester.ensureSemantics();
          useNarrowScreen(tester);
          // S08-10 H8 (2026-12-21): the year menu shows only with a second
          // year, so the plan starts in 2025.
          final (app, _) = await longData(startYear: 2025);
          await app.pump(tester);
          expect(
            Theme.of(tester.element(threeOfSevenCard())).brightness,
            brightness,
          );
          expect(find.textContaining('This plan covers 3'), findsOneWidget);
          expect(find.textContaining('On track:'), findsOneWidget);

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));

          await tester.tap(yearButton());
          await tester.pumpAndSettle();
          expect(find.byType(PopupMenuItem<int>), findsNWidgets(2));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
      );
    }
  });
}
