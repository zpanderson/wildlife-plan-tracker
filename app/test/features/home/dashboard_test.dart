// S08-8 L6 (2026-12-21): plain words in the finders: "Work that isn't in the
// plan" was "Unplanned work".
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_theme.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/core/widgets/coverage_banner.dart';

import '../../support/feature_helpers.dart' show FeatureTestApp;
import '../../support/home_helpers.dart';
import '../../support/marked_entry_helpers.dart';
import '../../support/places_helpers.dart' show squareArea;
import '../../support/test_app.dart';

void main() {
  testWidgets(
    'S01-10 AC1: the year button lists the selectable years, redraws Home, '
    'is shared with Entries and resets on restart',
    (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(fourPractices(), startYear: 2024);
      await app.pump(tester);

      expect(yearButton(), findsOneWidget);
      expect(
        find.descendant(of: yearButton(), matching: find.text('2026')),
        findsOneWidget,
      );
      expect(find.text('Activities met in 2026'), findsOneWidget);

      await tester.tap(yearButton());
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<PopupMenuItem<int>>(find.byType(PopupMenuItem<int>))
            .map((item) => item.value),
        [2026, 2025, 2024],
      );
      await tester.tap(find.widgetWithText(PopupMenuItem<int>, '2025'));
      await tester.pumpAndSettle();
      expect(find.text('Activities met in 2025'), findsOneWidget);
      expect(
        find.descendant(of: yearButton(), matching: find.text('2025')),
        findsOneWidget,
      );

      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(appBarText('Entries'), findsOneWidget);
      expect(
        find.descendant(of: yearButton(), matching: find.text('2025')),
        findsOneWidget,
      );
      expect(find.text('No work logged in 2025 yet.'), findsOneWidget);

      // A restart: a new ProviderScope on the same database.
      await tester.pumpWidget(const SizedBox());
      await app.pump(tester);
      expect(find.text('Activities met in 2026'), findsOneWidget);
      expect(
        find.descendant(of: yearButton(), matching: find.text('2026')),
        findsOneWidget,
      );
    },
  );

  testWidgets('S01-10 AC1: without a saved plan there is no year button', (
    tester,
  ) async {
    final app = TestApp();
    final property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
    await app.pump(tester);

    expect(find.text('No plan yet'), findsOneWidget);
    expect(yearButton(), findsNothing);
  });

  testWidgets(
    'S01-10 AC2: the 3-of-7 card counts activities and shows each state in '
    'enum order, met first (S08-10 H4)',
    (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(fourPractices());
      await logAc2Data(app, property, practices, 2026);
      await app.pump(tester);

      final card = threeOfSevenCard();
      expect(
        find.descendant(
          of: card,
          matching: find.text('Activities met in 2026'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('2 of 7')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text('Not met yet, 1 more needed'),
        ),
        findsOneWidget,
      );
      // S08-10 H4 (2026-12-21): met rows first, then the rest in enum
      // order; "Started" for has work but not met.
      const expected = {
        Activity.habitatControl: 'Met',
        Activity.supplementalWater: 'Met',
        Activity.erosionControl: 'Not in plan',
        Activity.predatorControl: 'Not started',
        Activity.supplementalFood: 'Not in plan',
        Activity.supplementalShelter: 'Not in plan',
        Activity.census: 'Started',
      };
      var lastTop = double.negativeInfinity;
      for (final MapEntry(key: activity, value: state) in expected.entries) {
        final row = activityRow(activity);
        expect(find.descendant(of: card, matching: row), findsOneWidget);
        expect(textsIn(tester, row), [activity.label, state]);
        final top = tester.getTopLeft(row).dy;
        expect(top, greaterThan(lastTop), reason: activity.name);
        lastTop = top;
      }
    },
  );

  testWidgets(
    'S01-10 AC3: a past year is "Minimum not met"; 3 met is "Minimum met"',
    (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(
        fourPractices(),
        startYear: 2025,
      );
      await logAc2Data(app, property, practices, 2025);
      await logAc2Data(app, property, practices, 2026);
      await app.pump(tester);
      expect(find.text('Not met yet, 1 more needed'), findsOneWidget);

      await chooseYear(tester, 2025);
      expect(find.text('Activities met in 2025'), findsOneWidget);
      expect(find.text('2 of 7'), findsOneWidget);
      expect(find.text('Minimum not met'), findsOneWidget);

      final spotlight = practices[3];
      await tapVisible(tester, inRow(spotlight, find.text('Mark done')));
      expect(find.text('3 of 7'), findsOneWidget);
      expect(find.text('Minimum met'), findsOneWidget);

      await chooseYear(tester, 2026);
      await tapVisible(tester, inRow(spotlight, find.text('Mark done')));
      expect(find.text('Activities met in 2026'), findsOneWidget);
      expect(find.text('Minimum met'), findsOneWidget);
    },
  );

  group('S01-10 AC4: the coverage banner above the 3-of-7 card', () {
    final cases = {
      3: (Icons.info, 'If any one of them is missed in a year'),
      2: (Icons.error_outline, "It doesn't meet the minimum of 3."),
    };
    for (final MapEntry(key: count, value: (icon, text)) in cases.entries) {
      testWidgets('S01-10 AC4: a plan covering $count activities', (
        tester,
      ) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(
          fourPractices().sublist(0, count),
        );
        await app.pump(tester);

        final message = find.textContaining(
          'This plan covers $count of the 7 activities.',
        );
        expect(message, findsOneWidget);
        expect(find.textContaining(text), findsOneWidget);
        // In the banner itself: the on-track warning, shown in November, is
        // a caution too since S02-19 AC7.
        expect(
          find.descendant(
            of: find.byType(CoverageBanner),
            matching: find.byIcon(icon),
          ),
          findsOneWidget,
        );
        expect(
          tester.getBottomLeft(message).dy,
          lessThan(tester.getTopLeft(threeOfSevenCard()).dy),
        );
      });
    }

    testWidgets('S01-10 AC4: a plan covering 4 activities has no banner', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(fourPractices());
      await app.pump(tester);

      expect(threeOfSevenCard(), findsOneWidget);
      expect(find.textContaining('This plan covers'), findsNothing);
      // The on-track warning (a caution since S02-19 AC7) may show in
      // November; the coverage banner doesn't.
      for (final icon in [Icons.info, Icons.error_outline]) {
        expect(
          find.descendant(
            of: find.byType(CoverageBanner),
            matching: find.byIcon(icon),
          ),
          findsNothing,
        );
      }
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });
  });

  group('S01-10 AC5: the on-track warning', () {
    const warning =
        'On track: 2 of 7 activities, with 3 months left in 2026. At least 3 '
        'are needed.';

    /// Habitat Met and census In progress in 2026: 2 on track.
    Future<TestApp> twoOnTrack(DateTime now) async {
      final (app, property, practices) = await appWithPlan(
        fourPractices(),
        startYear: 2025,
        now: now,
      );
      final [brush, _, _, spotlight] = practices;
      await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 3, 1),
        amount: 60,
      );
      await app.logWork(
        propertyId: property.id,
        practice: spotlight,
        date: DateTime.utc(2026, 8, 15),
      );
      return app;
    }

    testWidgets('S01-10 AC5: on 2026-10-01 it shows under the 3-of-7 card, '
        'and never for 2025', (tester) async {
      useTallScreen(tester);
      final app = await twoOnTrack(DateTime.utc(2026, 10, 1, 12));
      await app.pump(tester);

      expect(find.text(warning), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(warning)).dy,
        greaterThan(tester.getBottomLeft(threeOfSevenCard()).dy),
      );

      await chooseYear(tester, 2025);
      expect(find.text('Activities met in 2025'), findsOneWidget);
      expect(find.textContaining('On track:'), findsNothing);
    });

    testWidgets('S01-10 AC5: on 2026-09-30 it does not show', (tester) async {
      useTallScreen(tester);
      final app = await twoOnTrack(DateTime.utc(2026, 9, 30, 12));
      await app.pump(tester);

      expect(threeOfSevenCard(), findsOneWidget);
      expect(find.textContaining('On track:'), findsNothing);
    });

    // S02-17 AC1 replaces S01-5 AC7's fixed "3 months left".
    testWidgets('S01-10 AC5 (S02-17 AC1): on 2026-11-30 Home says "with 2 '
        'months left"', (tester) async {
      useTallScreen(tester);
      final app = await twoOnTrack(DateTime.utc(2026, 11, 30, 12));
      await app.pump(tester);

      expect(
        find.text(
          'On track: 2 of 7 activities, with 2 months left in 2026. At least '
          '3 are needed.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('3 months left'), findsNothing);
    });

    testWidgets('S01-10 AC5 (S02-17 AC1): on 2026-12-01 Home says "with 1 '
        'month left"', (tester) async {
      useTallScreen(tester);
      final app = await twoOnTrack(DateTime.utc(2026, 12, 1, 12));
      await app.pump(tester);

      expect(
        find.text(
          'On track: 2 of 7 activities, with 1 month left in 2026. At least '
          '3 are needed.',
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.textContaining('On track:')).dy,
        greaterThan(tester.getBottomLeft(threeOfSevenCard()).dy),
      );
    });
  });

  testWidgets(
    'S01-10 AC6: planned practices that apply in the year, by activity in '
    'enum order, in plan order, with window and status',
    (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(
        [
          practiceFields(
            'Spotlight counts',
            Activity.census,
            unit: PracticeUnit.each,
          ),
          practiceFields(
            'Brush management',
            Activity.habitatControl,
            target: 60,
          ),
          practiceFields(
            'Feral hog control',
            Activity.predatorControl,
            unit: PracticeUnit.head,
            target: 10,
          ),
          PracticeFields(
            activity: Activity.habitatControl,
            description: 'Prescribed burning',
            unit: PracticeUnit.acres,
            targetAmount: 200,
            window: TimingWindow(12, 3),
          ),
          practiceFields(
            'Nest box setup',
            Activity.supplementalShelter,
            unit: PracticeUnit.each,
            years: [2027],
          ),
        ],
        startYear: 2026,
        endYear: 2028,
      );
      final [spotlight, brush, hogs, burning, nestBoxes] = practices;
      await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 2, 1),
        amount: 10,
      );
      await app.logWork(
        propertyId: property.id,
        practice: hogs,
        date: DateTime.utc(2026, 4, 1),
        amount: 10,
      );
      await app.pump(tester);

      expect(find.text('Planned practices'), findsOneWidget);
      final groups = [
        for (final activity in [
          Activity.habitatControl,
          Activity.predatorControl,
          Activity.census,
        ])
          find.byKey(ValueKey('practices-${activity.name}')),
      ];
      for (final group in groups) {
        expect(group, findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('practices-supplementalShelter')),
        findsNothing,
      );
      expect(practiceRow(nestBoxes), findsNothing);
      expect(
        [for (final group in groups) tester.getTopLeft(group).dy],
        orderedEquals(
          [for (final group in groups) tester.getTopLeft(group).dy]..sort(),
        ),
      );
      expect(
        find.descendant(of: groups[0], matching: find.text('Habitat control')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: groups[0], matching: practiceRow(brush)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: groups[0], matching: practiceRow(burning)),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(practiceRow(brush)).dy,
        lessThan(tester.getTopLeft(practiceRow(burning)).dy),
      );

      expect(inRow(brush, find.text('Brush management')), findsOneWidget);
      // S08-8 H7 (2026-12-21): the window only when there is one.
      expect(inRow(brush, find.text('Year-round')), findsNothing);
      // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
      expect(inRow(brush, find.text('Started')), findsOneWidget);
      expect(inRow(burning, find.text('Dec–Mar')), findsOneWidget);
      expect(inRow(burning, find.text('Not started')), findsOneWidget);
      expect(inRow(hogs, find.text('Done')), findsOneWidget);
      expect(inRow(spotlight, find.text('Not started')), findsOneWidget);
    },
  );

  testWidgets(
    'S01-10 AC7: a target practice shows a progress bar and "40 of 60 '
    'acres", full at 75',
    (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(fourPractices());
      final brush = practices.first;
      await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 2, 1),
        amount: 40,
      );
      await app.pump(tester);

      LinearProgressIndicator bar() => tester.widget<LinearProgressIndicator>(
        inRow(brush, find.byType(LinearProgressIndicator)),
      );
      expect(bar().value, 40 / 60);
      expect(inRow(brush, find.text('40 of 60 acres')), findsOneWidget);

      await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 3, 1),
        amount: 35,
      );
      await tester.pumpAndSettle();
      expect(bar().value, 1.0);
      expect(inRow(brush, find.text('75 of 60 acres')), findsOneWidget);
      expect(inRow(brush, find.text('Done')), findsOneWidget);
    },
  );

  testWidgets(
    'S01-10 AC8: a no-target practice shows its entry count and Mark done, '
    'for the selected year only, and Undo restores it',
    (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(
        fourPractices(),
        startYear: 2025,
      );
      final spotlight = practices[3];
      await app.pump(tester);

      expect(
        inRow(spotlight, find.byType(LinearProgressIndicator)),
        findsNothing,
      );
      expect(inRow(spotlight, find.text('No entries')), findsOneWidget);
      expect(inRow(spotlight, find.text('Not started')), findsOneWidget);

      await app.logWork(
        propertyId: property.id,
        practice: spotlight,
        date: DateTime.utc(2026, 8, 1),
      );
      await tester.pumpAndSettle();
      expect(inRow(spotlight, find.text('1 entry')), findsOneWidget);
      await app.logWork(
        propertyId: property.id,
        practice: spotlight,
        date: DateTime.utc(2026, 9, 1),
      );
      await tester.pumpAndSettle();
      expect(inRow(spotlight, find.text('2 entries')), findsOneWidget);
      // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
      expect(inRow(spotlight, find.text('Started')), findsOneWidget);
      // S08-10 H4 (2026-12-21): the card's word is "Started".
      expect(textsIn(tester, activityRow(Activity.census)).last, 'Started');

      await tapVisible(tester, inRow(spotlight, find.text('Mark done')));
      expect(inRow(spotlight, find.text('Done')), findsOneWidget);
      expect(inRow(spotlight, find.text('Undo')), findsOneWidget);
      expect(inRow(spotlight, find.text('Mark done')), findsNothing);
      expect(textsIn(tester, activityRow(Activity.census)).last, 'Met');
      final marks = await app.db.select(app.db.practiceCompletions).get();
      expect(marks.single.year, 2026);
      expect(marks.single.practiceKey, spotlight.practiceKey);

      await chooseYear(tester, 2025);
      expect(inRow(spotlight, find.text('Not started')), findsOneWidget);
      expect(inRow(spotlight, find.text('Mark done')), findsOneWidget);
      expect(textsIn(tester, activityRow(Activity.census)).last, 'Not started');

      await chooseYear(tester, 2026);
      await tapVisible(tester, inRow(spotlight, find.text('Undo')));
      // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
      expect(inRow(spotlight, find.text('Started')), findsOneWidget);
      expect(inRow(spotlight, find.text('Mark done')), findsOneWidget);
      // S08-10 H4 (2026-12-21): the card's word is "Started".
      expect(textsIn(tester, activityRow(Activity.census)).last, 'Started');
    },
  );

  testWidgets(
    'S01-10 AC9: unplanned work shows per activity with a chip and never '
    'changes the 3-of-7 card',
    (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(
        fourPractices().sublist(0, 1),
      );
      await app.pump(tester);
      expect(find.text("Work that isn't in the plan"), findsNothing);
      expect(find.byKey(const ValueKey('unplanned-work')), findsNothing);

      for (final day in [1, 2]) {
        await app.logWork(
          propertyId: property.id,
          activity: Activity.census,
          date: DateTime.utc(2026, 5, day),
          description: 'Counted turkeys',
        );
      }
      await app.logWork(
        propertyId: property.id,
        activity: Activity.supplementalWater,
        date: DateTime.utc(2026, 6, 1),
        description: 'Hauled water',
        amount: 300,
        unit: PracticeUnit.gallons,
      );
      await tester.pumpAndSettle();

      final section = find.byKey(const ValueKey('unplanned-work'));
      expect(section, findsOneWidget);
      expect(
        find.descendant(
          of: section,
          matching: find.text("Work that isn't in the plan"),
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "Work that isn't in the plan may not count until your plan is "
          'amended.',
        ),
        findsOneWidget,
      );
      final water = find.byKey(const ValueKey('unplanned-supplementalWater'));
      final census = find.byKey(const ValueKey('unplanned-census'));
      expect(textsIn(tester, water), [
        'Supplemental water',
        '1 entry',
        'Unplanned',
      ]);
      expect(textsIn(tester, census), [
        'Census counts',
        '2 entries',
        'Unplanned',
      ]);
      expect(
        tester.getTopLeft(water).dy,
        lessThan(tester.getTopLeft(census).dy),
      );
      expect(
        find.byKey(const ValueKey('unplanned-habitatControl')),
        findsNothing,
      );

      expect(find.text('0 of 7'), findsOneWidget);
      expect(textsIn(tester, activityRow(Activity.census)).last, 'Not in plan');
      expect(
        textsIn(tester, activityRow(Activity.supplementalWater)).last,
        'Not in plan',
      );
      expect(inRow(practices.first, find.text('Not started')), findsOneWidget);
    },
  );

  testWidgets(
    'S01-10 AC10: a 2020–2024 plan viewed in 2026 shows "No plan in effect '
    'for 2026."',
    (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(
        fourPractices(),
        startYear: 2020,
        endYear: 2024,
      );
      await app.pump(tester);

      expect(find.text('No plan in effect for 2026.'), findsOneWidget);
      expect(threeOfSevenCard(), findsNothing);
      expect(find.textContaining('Activities met'), findsNothing);
      expect(find.text('Planned practices'), findsNothing);
      expect(find.text('Brush management'), findsNothing);

      await chooseYear(tester, 2024);
      expect(find.text('Activities met in 2024'), findsOneWidget);
      expect(find.text('Brush management'), findsOneWidget);
    },
  );

  testWidgets(
    'S01-10 AC11: an entry added through the repository updates the row '
    'without navigation',
    (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(fourPractices());
      final brush = practices.first;
      await app.pump(tester);
      expect(inRow(brush, find.text('0 of 60 acres')), findsOneWidget);
      expect(inRow(brush, find.text('Not started')), findsOneWidget);

      await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 4, 1),
        amount: 40,
      );
      await tester.pumpAndSettle();

      expect(inRow(brush, find.text('40 of 60 acres')), findsOneWidget);
      // S08-10 QA round 2 (2026-12-21): Home's chip says "Started".
      expect(inRow(brush, find.text('Started')), findsOneWidget);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'S01-10 AC12: Home with a plan meets the tap target and text contrast '
      'guidelines (${brightness.name} theme)',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final handle = tester.ensureSemantics();
        useTallScreen(tester);
        // From Oct 1, so the on-track warning shows too.
        // Three activities, so the caution banner shows; a no-target
        // practice with "Mark done" and a marked one with "Undo".
        final (app, property, practices) = await appWithPlan([
          ...fourPractices().sublist(0, 3),
          practiceFields(
            'Fence-line management',
            Activity.habitatControl,
            unit: PracticeUnit.miles,
          ),
        ], now: DateTime.utc(2026, 10, 2, 12));
        final [brush, _, water, _] = practices;
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 2, 1),
          amount: 25,
        );
        await app.completions.markDone(property.id, water.practiceKey, 2026);
        await app.logWork(
          propertyId: property.id,
          activity: Activity.census,
          date: DateTime.utc(2026, 5, 1),
          description: 'Counted turkeys',
        );
        await app.pump(tester);

        expect(
          Theme.of(tester.element(threeOfSevenCard())).brightness,
          brightness,
        );
        expect(find.textContaining('This plan covers 3'), findsOneWidget);
        expect(find.textContaining('On track:'), findsOneWidget);
        expect(find.text("Work that isn't in the plan"), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
        expect(find.text('Mark done'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNWidgets(2));

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );
  }

  group('S08-10: Home', () {
    testWidgets('S08-10 H4: met activities come first, bold with a filled '
        'check in the done color; the others are gray', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan(fourPractices());
      await logAc2Data(app, property, practices, 2026);
      await app.pump(tester);
      final status = AppStatusColors.read(tester.element(threeOfSevenCard()));
      final gray = Theme.of(tester.element(threeOfSevenCard()))
          .colorScheme
          .onSurfaceVariant;
      for (final activity in [
        Activity.habitatControl,
        Activity.supplementalWater,
      ]) {
        final row = activityRow(activity);
        final icon = tester.widget<Icon>(
          find.descendant(of: row, matching: find.byType(Icon)),
        );
        expect(icon.icon, Icons.check_circle);
        expect(icon.color, status.done);
        final label = tester.widget<Text>(
          find.descendant(of: row, matching: find.text(activity.label)),
        );
        expect(label.style?.fontWeight, FontWeight.bold);
        expect(
          tester.getTopLeft(row).dy,
          lessThan(tester.getTopLeft(activityRow(Activity.erosionControl)).dy),
        );
      }
      final started = tester.widget<Text>(
        find.descendant(
          of: activityRow(Activity.census),
          matching: find.text('Started'),
        ),
      );
      expect(started.style?.color, gray);
    });

    testWidgets("S15-11: a practice's line is its places on the map, and "
        "the plan's words again once it has none", (tester) async {
      useTallScreen(tester);
      final map = FeatureTestApp();
      final property = await map.property('Home Ranch');
      final (_, [plots]) = await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [
          PracticeFields(
            activity: Activity.supplementalFood,
            description: 'Food plots',
            unit: PracticeUnit.acres,
            location: 'North pasture',
          ),
        ],
      );
      await map.app.setLastProperty(property.id);
      await map.pump(tester);
      expect(find.text('North pasture'), findsOneWidget);
      for (final name in ['North plot', 'Creek plot']) {
        await map.add(
          property.id,
          name,
          squareArea(0.001),
          practiceKey: plots.practiceKey,
        );
      }
      await tester.pumpAndSettle();
      expect(find.text('Creek plot, North plot'), findsOneWidget);
      expect(find.text('North pasture'), findsNothing);
      await map.uses.setPlaces(property.id, plots.practiceKey, const []);
      await tester.pumpAndSettle();
      expect(find.text('North pasture'), findsOneWidget);
    });

    testWidgets('S08-10 H5: "2026 annual report" is the card\'s last row and '
        'opens the report; the lone "Annual report" button is gone; the '
        'menu\'s "Report" opens it too', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(fourPractices());
      await app.pump(tester);
      expect(
        find.widgetWithText(OutlinedButton, 'Annual report'),
        findsNothing,
      );
      final row = find.descendant(
        of: threeOfSevenCard(),
        matching: find.byKey(const ValueKey('open-annual-report')),
      );
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text('2026 annual report')),
        findsOneWidget,
      );
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      expect(
        tester.getTopLeft(row).dy,
        greaterThan(tester.getTopLeft(activityRow(Activity.census)).dy),
      );
      await tapVisible(tester, row);
      expect(appBarText('2026 annual report'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(appBarText('2026 annual report'), findsOneWidget);
    });

    testWidgets('S08-10 H6: at the end of the list, its last row clears the '
        '"Log work" button by 16 dp', (tester) async {
      final (app, _, _) = await appWithPlan(fourPractices());
      await app.pump(tester);
      final list = find.byType(Scrollable).first;
      final position = tester.state<ScrollableState>(list).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final last = practiceRow(
        (await app.plans.getSavedPractices(
          (await app.properties.getAll()).single.id,
        )).last,
      );
      final fab = find.byType(FloatingActionButton);
      expect(
        tester.getBottomLeft(last).dy,
        lessThanOrEqualTo(tester.getTopLeft(fab).dy - 16),
      );
    });

    testWidgets('S08-10 H8: with one year the year is plain text with no '
        'menu; with two it is the menu', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(fourPractices());
      await app.pump(tester);
      expect(find.byType(PopupMenuButton<int>), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('year-text')),
          matching: find.text('2026'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S08-10 H8: a plan from 2025 offers both years in the menu', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(fourPractices(), startYear: 2025);
      await app.pump(tester);
      expect(find.byKey(const ValueKey('year-text')), findsNothing);
      await tester.tap(yearButton());
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuItem<int>), findsNWidgets(2));
    });
  });

  group('S09-10: the first run (I2)', () {
    testWidgets('S09-10 I2: with no property, Home names the app, says what '
        'it does and lists the three steps; "Add property" opens the new '
        'property form; Entries keeps its short prompt', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      final welcome = find.byKey(const ValueKey('home-welcome'));
      expect(welcome, findsOneWidget);
      expect(
        find.descendant(
          of: welcome,
          matching: find.text('Wildlife Plan Tracker'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: welcome,
          matching: find.text(
            'Track your wildlife plan and build the yearly report.',
          ),
        ),
        findsOneWidget,
      );
      final steps = [
        for (var i = 0; i < 3; i++) find.byKey(ValueKey('welcome-step-$i')),
      ];
      for (final (i, step) in [
        'Add your property',
        'Enter your plan',
        'Log work',
      ].indexed) {
        expect(
          find.descendant(of: steps[i], matching: find.text(step)),
          findsOneWidget,
        );
        if (i > 0) {
          expect(
            tester.getTopLeft(steps[i - 1]).dy,
            lessThan(tester.getTopLeft(steps[i]).dy),
          );
        }
      }
      expect(find.text('Add a property to get started'), findsNothing);

      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(find.text('Add a property to get started'), findsOneWidget);
      await tester.tap(navTab('Home'));
      await tester.pumpAndSettle();

      final add = find.byKey(const ValueKey('welcome-add-property'));
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(appBarText('Add property'), findsOneWidget);
    });
  });

  group('S13-1: a place counts once', () {
    testWidgets('S13-1: 12 boxes cleaned in January and in August read "12 of '
        '14 boxes · 2 entries" and aren\'t Done; typed amounts add up as '
        'before', (tester) async {
      useTallScreen(tester);
      final (app, property, practices) = await appWithPlan([
        PracticeFields(
          activity: Activity.supplementalShelter,
          description: 'Nest boxes',
          unit: PracticeUnit.each,
          targetAmount: 14,
          catalogKey: 'nest_boxes',
        ),
        practiceFields('Brush management', Activity.habitatControl, target: 60),
      ]);
      final [boxes, brush] = practices;
      final places = await addBoxes(app, property.id, 12);
      final entries = [
        for (final date in [
          DateTime.utc(2026, 1, 14),
          DateTime.utc(2026, 8, 9),
        ])
          await app.logWork(
            propertyId: property.id,
            practice: boxes,
            date: date,
            amount: 12,
          ),
      ];
      for (final month in [2, 3]) {
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, month),
          amount: 10,
        );
      }
      await app.pump(tester);
      expect(inRow(boxes, find.text('24 of 14 boxes')), findsOneWidget);
      expect(inRow(boxes, find.text('Done')), findsOneWidget);

      // The entries say their amount is their places.
      for (final entry in entries) {
        await markFromPlaces(app, entry, places);
      }
      await tester.pumpAndSettle();
      expect(
        inRow(boxes, find.text('12 of 14 boxes · 2 entries')),
        findsOneWidget,
      );
      expect(inRow(boxes, find.text('Started')), findsOneWidget);
      expect(inRow(brush, find.text('20 of 60 acres')), findsOneWidget);
      expect(
        textsIn(tester, activityRow(Activity.supplementalShelter)).last,
        'Started',
      );
    });
  });
}
