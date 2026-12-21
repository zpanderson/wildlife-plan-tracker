// S08-8 L6 (2026-12-21): plain words in the finders: "Work that isn't in the
// plan" was "Unplanned work".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/coverage_banner.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import '../accessibility_qa_test.dart' show expectGuidelines;
import '../log/log_work_test.dart' show dateText, entryRow;

Finder _scheduledSection() =>
    find.byKey(const ValueKey('scheduled-this-month'));

Finder _overdueSection() => find.byKey(const ValueKey('overdue-practices'));

Finder _recentSection() => find.byKey(const ValueKey('recent-entries'));

Finder _inside(Finder parent, Finder finder) =>
    find.descendant(of: parent, matching: finder);

/// A 540 x 6000 screen, so Home builds every section.
void _useVeryTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 12000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Home on 2026-12-10 with a section of every kind (AC12): 3 activities
/// (the caution coverage banner), the on-track warning, work scheduled in
/// December, an overdue practice, unplanned work, work outside the plan's
/// years and recent entries. [extra] practices follow the four.
Future<(TestApp, Property, List<PlannedPractice>)> _everySection({
  List<PracticeFields> extra = const [],
}) async {
  final (app, property, practices) = await scheduleApp(
    practices: [
      windowed('Prescribed burning', Activity.habitatControl, 12, 3),
      windowed('Water source checks', Activity.supplementalWater, 5, 9),
      windowed('Harvest records', Activity.census, 11, 1),
      // Only in 2027: work logged for it in 2026 is outside the plan's
      // years.
      windowed(
        'Nest box setup',
        Activity.supplementalShelter,
        1,
        2,
        years: const [2027],
      ),
      ...extra,
    ],
  );
  await app.logWork(
    propertyId: property.id,
    practice: practices[3],
    date: DateTime.utc(2026, 11, 3),
  );
  await app.logWork(
    propertyId: property.id,
    activity: Activity.predatorControl,
    description: 'Trapped hogs',
    date: DateTime.utc(2026, 11, 4),
  );
  await app.logWork(
    propertyId: property.id,
    practice: practices[2],
    date: DateTime.utc(2026, 12, 1),
  );
  return (app, property, practices);
}

void main() {
  group('S02-18 Home: Scheduled in <Month>', () {
    testWidgets(
      'S02-18 AC8: "Scheduled in December" lists scheduledThisMonth as '
      'agenda rows, then "See all in agenda"',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final [burning, brush, _, _, feeders, harvest, _] = practices;
        // Brush is Done, so it isn't left to do.
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 11, 2),
          amount: 60,
        );
        await app.pump(tester);

        expect(
          textsIn(tester, _scheduledSection()).first,
          'Scheduled in December',
        );
        expect(scheduledRow(brush), findsNothing);
        expect(textsIn(tester, scheduledRow(burning)), [
          'Prescribed burning',
          'Habitat control · Dec–Mar · Opens this month',
          'Not started',
          '0 of 200 acres',
        ]);
        expect(textsIn(tester, scheduledRow(feeders)), [
          'Feeders and mineral supplements',
          // S08-8 H7 (2026-12-21): no "Year-round"; the window only when there is one.
          'Supplemental food',
          'Not started',
        ]);
        final rows = [burning, feeders, harvest];
        for (var i = 1; i < rows.length; i++) {
          expect(
            topOf(tester, scheduledRow(rows[i - 1])),
            lessThan(topOf(tester, scheduledRow(rows[i]))),
          );
        }
        final button = _inside(
          _scheduledSection(),
          find.widgetWithText(TextButton, 'See all in agenda'),
        );
        expect(button, findsOneWidget);
        expect(
          topOf(tester, button),
          greaterThan(topOf(tester, scheduledRow(harvest))),
        );

        await tapVisible(tester, button);
        expect(appBarText('Agenda'), findsOneWidget);
        expect(find.text('December 2026'), findsOneWidget);
      },
    );

    testWidgets('S02-18 AC8: at most 5 items are listed', (tester) async {
      useTallScreen(tester);
      final (app, _, practices) = await scheduleApp(
        practices: [
          for (var i = 1; i <= 7; i++)
            windowed('Practice $i', Activity.habitatControl, 1, 12),
        ],
      );
      await app.pump(tester);

      for (final (index, practice) in practices.indexed) {
        expect(
          scheduledRow(practice),
          index < 5 ? findsOneWidget : findsNothing,
          reason: practice.description,
        );
      }
      expect(find.text('See all in agenda'), findsOneWidget);
    });

    testWidgets(
      'S02-18 AC8: tapping a row opens the log form with today\'s date',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp();
        await app.pump(tester);

        await tapVisible(tester, scheduledRow(practices[5]));
        expect(appBarText('Log work'), findsOneWidget);
        expect(find.text('Harvest records'), findsOneWidget);
        expect(dateText(tester, 'Date'), 'Dec 10, 2026');
      },
    );

    testWidgets(
      'S02-18 AC8: with nothing left this month it says "Nothing left to do '
      'this month."',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp(
          practices: [
            windowed('Water source checks', Activity.supplementalWater, 5, 9),
            windowed('Harvest records', Activity.census, 11, 1),
          ],
        );
        await app.completions.markDone(
          property.id,
          practices[1].practiceKey,
          2026,
        );
        await app.pump(tester);

        expect(textsIn(tester, _scheduledSection()), [
          'Scheduled in December',
          'Nothing left to do this month.',
          'See all in agenda',
        ]);
      },
    );
  });

  group('S02-18 Home: Overdue practices', () {
    testWidgets(
      'S02-18 AC9: "Overdue practices" lists each with "Window ended …" and '
      '"Overdue"; tapping one opens the log form',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp();
        final [_, _, water, plots, _, _, nestBox] = practices;
        await app.pump(tester);

        expect(textsIn(tester, _overdueSection()).first, 'Overdue practices');
        expect(textsIn(tester, overdueRow(nestBox)), [
          'Nest box setup',
          'Window ended Feb 28',
          'Overdue',
        ]);
        expect(textsIn(tester, overdueRow(water)), [
          'Water source checks',
          'Window ended Sep 30',
          'Overdue',
        ]);
        expect(textsIn(tester, overdueRow(plots)), [
          'Cool-season food plots',
          'Window ended Oct 31',
          'Overdue',
        ]);

        await tapVisible(tester, overdueRow(water));
        expect(appBarText('Log work'), findsOneWidget);
        expect(find.text('Water source checks'), findsOneWidget);
        expect(dateText(tester, 'Date'), 'Dec 10, 2026');
      },
    );

    testWidgets('S02-18 AC9: with none overdue, the section is absent', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp(
        practices: [
          windowed('Prescribed burning', Activity.habitatControl, 12, 3),
          windowed('Brush management', Activity.habitatControl, 8, 2),
        ],
      );
      await app.pump(tester);

      expect(_scheduledSection(), findsOneWidget);
      expect(_overdueSection(), findsNothing);
      expect(find.text('Overdue practices'), findsNothing);
    });
  });

  testWidgets(
    'S02-18 AC10: with a past year selected, neither "Scheduled in …" nor '
    '"Overdue practices" shows',
    (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp(startYear: 2025);
      await app.pump(tester);
      expect(_scheduledSection(), findsOneWidget);
      expect(_overdueSection(), findsOneWidget);

      await chooseYear(tester, 2025);
      expect(find.text('Activities met in 2025'), findsOneWidget);
      expect(_scheduledSection(), findsNothing);
      expect(find.textContaining('Scheduled in'), findsNothing);
      expect(find.text('See all in agenda'), findsNothing);
      expect(_overdueSection(), findsNothing);
      expect(find.text('Overdue practices'), findsNothing);
    },
  );

  group('S02-18 Home: Recent entries', () {
    testWidgets(
      'S02-18 AC11: "Recent entries" shows the year\'s first 5 entries in '
      'the Entries order, as Entries rows, then "See all entries"',
      (tester) async {
        _useVeryTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final entries = <LogEntry>[];
        for (var day = 1; day <= 7; day++) {
          entries.add(
            await app.logWork(
              propertyId: property.id,
              practice: practices[1],
              date: DateTime.utc(2026, 11, day),
              amount: 1,
            ),
          );
        }
        await app.pump(tester);

        expect(textsIn(tester, _recentSection()).first, 'Recent entries');
        // Newest start date first: Nov 7 down to Nov 3.
        final shown = entries.reversed.take(5).toList();
        for (final entry in entries) {
          expect(
            _inside(_recentSection(), entryRow(entry)),
            shown.contains(entry) ? findsOneWidget : findsNothing,
          );
        }
        for (var i = 1; i < shown.length; i++) {
          expect(
            topOf(tester, entryRow(shown[i - 1])),
            lessThan(topOf(tester, entryRow(shown[i]))),
          );
        }
        // An Entries row: date, practice, activity and amount.
        expect(textsIn(tester, entryRow(shown.first)), [
          'Nov 7, 2026',
          'Brush management',
          'Habitat control',
          '1 acres',
        ]);
        final button = _inside(
          _recentSection(),
          find.widgetWithText(TextButton, 'See all entries'),
        );
        expect(
          topOf(tester, button),
          greaterThan(topOf(tester, entryRow(shown.last))),
        );

        await tapVisible(tester, button);
        expect(appBarText('Entries'), findsOneWidget);
        expect(locationOf(tester), AppRoutes.entries);
      },
    );

    testWidgets(
      'S02-18 AC11: tapping a recent entry opens its Entry screen route',
      (tester) async {
        _useVeryTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final entry = await app.logWork(
          propertyId: property.id,
          practice: practices[1],
          date: DateTime.utc(2026, 11, 2),
          amount: 4,
        );
        await app.pump(tester);

        await tapVisible(tester, _inside(_recentSection(), entryRow(entry)));
        // S02-14's Entry screen lives at /log/<id>.
        expect(locationOf(tester), AppRoutes.entry(entry.id));
        expect(locationOf(tester), '/log/${entry.id}');
      },
    );

    testWidgets('S02-18 AC11: a past year shows its own entries; with none the '
        'section is absent', (tester) async {
      _useVeryTallScreen(tester);
      final (app, property, practices) = await scheduleApp(startYear: 2025);
      final old = await app.logWork(
        propertyId: property.id,
        practice: practices[1],
        date: DateTime.utc(2025, 9, 2),
        amount: 4,
      );
      await app.pump(tester);
      expect(_recentSection(), findsNothing);
      expect(find.text('Recent entries'), findsNothing);
      expect(find.text('See all entries'), findsNothing);

      await chooseYear(tester, 2025);
      expect(_inside(_recentSection(), entryRow(old)), findsOneWidget);
    });
  });

  testWidgets(
    'S02-18 AC12: Home shows the sections in order: coverage, 3-of-7 and '
    'on-track, Scheduled, Overdue, Planned, Unplanned, Outside the plan\'s '
    'years, Recent entries',
    (tester) async {
      _useVeryTallScreen(tester);
      final (app, _, _) = await _everySection();
      await app.pump(tester);

      final order = <Finder>[
        find.byType(CoverageBanner),
        threeOfSevenCard(),
        find.byKey(const ValueKey('on-track-warning')),
        find.text('Scheduled in December'),
        find.text('Overdue practices'),
        find.text('Planned practices'),
        // "Retired practices" (S02-16) goes here: see the next test.
        find.text("Work that isn't in the plan"),
        find.text("Outside the plan's years"),
        find.text('Recent entries'),
      ];
      for (final finder in order) {
        expect(finder, findsOneWidget, reason: '$finder');
      }
      for (var i = 1; i < order.length; i++) {
        expect(
          topOf(tester, order[i - 1]),
          lessThan(topOf(tester, order[i])),
          reason: '${order[i - 1]} before ${order[i]}',
        );
      }
    },
  );

  testWidgets(
    'S02-18 AC12: Home shows every section in order, with Retired practices '
    '(S02-16) between Planned practices and Unplanned work',
    (tester) async {
      _useVeryTallScreen(tester);
      final (app, property, practices) = await _everySection(
        extra: [
          windowed(
            'Brush management',
            Activity.habitatControl,
            8,
            2,
            unit: PracticeUnit.acres,
            target: 60,
          ),
        ],
      );
      // Work under v1, then v2 from Jul 1 drops Brush management.
      await app.logWork(
        propertyId: property.id,
        practice: practices.last,
        date: DateTime.utc(2026, 3, 10),
        amount: 20,
      );
      final draft = await app.plans.startEdit(property.id);
      final copy = (await app.plans.getPractices(draft.id))
          .singleWhere((p) => p.description == 'Brush management');
      await app.plans.deletePractice(copy.id);
      final saved = await app.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'Dropped brush management',
      );
      expect(saved.inPlace, isFalse);
      await app.pump(tester);

      final order = <Finder>[
        find.byType(CoverageBanner),
        threeOfSevenCard(),
        find.byKey(const ValueKey('on-track-warning')),
        find.text('Scheduled in December'),
        find.text('Overdue practices'),
        find.text('Planned practices'),
        find.text('Retired practices'),
        find.text("Work that isn't in the plan"),
        find.text("Outside the plan's years"),
        find.text('Recent entries'),
      ];
      for (final finder in order) {
        expect(finder, findsOneWidget, reason: '$finder');
      }
      for (var i = 1; i < order.length; i++) {
        expect(
          topOf(tester, order[i - 1]),
          lessThan(topOf(tester, order[i])),
          reason: '${order[i - 1]} before ${order[i]}',
        );
      }
      expect(
        find.byKey(ValueKey('retired-${practices.last.practiceKey}')),
        findsOneWidget,
      );
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-18 AC13: Home with every section passes the tap-target and '
      'contrast guidelines (${brightness.name})',
      (tester) async {
        _useVeryTallScreen(tester);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (app, _, _) = await _everySection();
        await app.pump(tester);
        expect(_scheduledSection(), findsOneWidget);
        expect(_overdueSection(), findsOneWidget);
        expect(_recentSection(), findsOneWidget);
        await expectGuidelines(tester, 'Home');
      },
    );
  }
}
