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
import '../../support/test_dates.dart';
import '../accessibility_qa_test.dart' show expectGuidelines;
import '../log/log_work_test.dart' show dateText, entryRow;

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
  // S08-10 (2026-12-21; ux-review.md H1, H2, Q284): Home's "Scheduled in
  // December" and "Overdue practices" sections became flags on the one
  // practice list: what S02-18 AC8 to AC10 pinned of them (the rows that
  // are left to do this month and overdue, "Window ended …", opening the
  // form, today's year only) is pinned here on the list's rows.
  group('S08-10 Home: one practice list', () {
    testWidgets(
      'S08-10 H1 (S02-18 AC8, AC9): each practice shows once; overdue and '
      'due-this-month rows are flagged and first in their group, and the '
      'groups with any come first; Done and year-round rows aren\'t flagged',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final [burning, brush, water, plots, feeders, harvest, nestBox] =
            practices;
        // Brush is Done, so it isn't left to do.
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 11, 2),
          amount: 60,
        );
        await app.pump(tester);

        expect(find.text('Scheduled in December'), findsNothing);
        expect(find.text('Overdue practices'), findsNothing);
        Finder flag(PlannedPractice p) =>
            find.byKey(ValueKey('practice-flag-${p.practiceKey}'));
        for (final p in practices) {
          expect(practiceRow(p), findsOneWidget, reason: p.description);
        }
        for (final p in [burning, harvest]) {
          expect(textsIn(tester, flag(p)), ['Due now'], reason: p.description);
        }
        for (final p in [water, plots, nestBox]) {
          expect(textsIn(tester, flag(p)), ['Overdue'], reason: p.description);
        }
        expect(flag(brush), findsNothing);
        expect(flag(feeders), findsNothing);
        expect(textsIn(tester, practiceRow(nestBox)), [
          'Nest box setup',
          'Jan–Feb',
          'Window ended Feb 28',
          'Overdue',
          'Not started',
          'No entries',
          'Mark done',
        ]);
        expect(inRow(water, find.text('Window ended Sep 30')), findsOneWidget);
        expect(inRow(plots, find.text('Window ended Oct 31')), findsOneWidget);
        // Within Habitat control, burning (due) before brush (done).
        expect(
          topOf(tester, practiceRow(burning)),
          lessThan(topOf(tester, practiceRow(brush))),
        );
        // Within Supplemental food, plots (overdue) before feeders.
        expect(
          topOf(tester, practiceRow(plots)),
          lessThan(topOf(tester, practiceRow(feeders))),
        );
        // Every group has a flag here, so they keep the activities' order.
        final groupOrder = [
          Activity.habitatControl,
          Activity.supplementalWater,
          Activity.supplementalFood,
          Activity.supplementalShelter,
          Activity.census,
        ];
        for (var i = 1; i < groupOrder.length; i++) {
          expect(
            topOf(
              tester,
              find.byKey(ValueKey('practices-${groupOrder[i - 1].name}')),
            ),
            lessThan(
              topOf(
                tester,
                find.byKey(ValueKey('practices-${groupOrder[i].name}')),
              ),
            ),
          );
        }
      },
    );

    testWidgets(
      'S08-10 Q284: a group with something due comes before one without, '
      'whatever the activities\' order',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp(
          practices: [
            windowed('Brush management', Activity.habitatControl, 1, 12),
            windowed('Harvest records', Activity.census, 11, 1),
          ],
        );
        await app.pump(tester);
        final [brush, harvest] = practices;
        expect(
          topOf(tester, practiceRow(harvest)),
          lessThan(topOf(tester, practiceRow(brush))),
        );
      },
    );

    testWidgets(
      'S08-10 H2 (S02-18 AC8, AC9): tapping a row, flagged or not, opens Log '
      'work for the practice with today\'s date; each row shows its chevron',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp();
        await app.pump(tester);
        for (final p in practices) {
          expect(
            find.descendant(
              of: practiceRow(p),
              matching: find.byKey(const ValueKey('practice-row-chevron')),
            ),
            findsOneWidget,
          );
        }

        for (final p in [practices[5], practices[2], practices[4]]) {
          await tapVisible(tester, practiceRow(p));
          expect(appBarText('Log work'), findsOneWidget);
          expect(find.text(p.description), findsOneWidget);
          // Today in the zone the test runs in (D2).
          expect(dateText(tester, 'Date'), localDateText(dec10));
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'S08-10 (S02-18 AC10): with a past year selected, no row is flagged, '
      'and a row opens Log work in that year',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp(startYear: 2025);
        await app.pump(tester);
        expect(find.text('Overdue'), findsWidgets);

        await chooseYear(tester, 2025);
        expect(find.text('Activities met in 2025'), findsOneWidget);
        expect(find.text('Overdue'), findsNothing);
        expect(find.text('Due now'), findsNothing);
        expect(find.textContaining('Window ended'), findsNothing);

        await tapVisible(tester, practiceRow(practices[1]));
        expect(appBarText('Log work'), findsOneWidget);
        expect(dateText(tester, 'Date'), contains('2025'));
      },
    );

    testWidgets('S08-10 H1: "See all in agenda" heads the list and opens the '
        'agenda', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp();
      await app.pump(tester);
      final button = find.byKey(const ValueKey('see-all-in-agenda'));
      expect(
        (topOf(tester, button) - topOf(tester, find.text('Planned practices')))
            .abs(),
        lessThan(24),
      );
      await tapVisible(tester, button);
      expect(appBarText('Agenda'), findsOneWidget);
      expect(find.text('December 2026'), findsOneWidget);
    });
  });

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
          // S09-5 (2026-12-21): the practice, then one gray line.
          'Brush management',
          'Nov 7 · Habitat control',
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
    'S02-18 AC12 (S08-10): Home shows the sections in order: coverage, '
    '3-of-7 and on-track, Planned, Unplanned, Outside the plan\'s years, '
    'Recent entries',
    (tester) async {
      _useVeryTallScreen(tester);
      final (app, _, _) = await _everySection();
      await app.pump(tester);

      final order = <Finder>[
        find.byType(CoverageBanner),
        threeOfSevenCard(),
        find.byKey(const ValueKey('on-track-warning')),
        // S08-10 (2026-12-21): the one list replaces "Scheduled in
        // December" and "Overdue practices".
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
        // S08-10 (2026-12-21): the one list replaces "Scheduled in
        // December" and "Overdue practices".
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
        // S08-10 (2026-12-21): the flags on the one list.
        expect(find.text('Due now'), findsWidgets);
        expect(find.text('Overdue'), findsWidgets);
        expect(_recentSection(), findsOneWidget);
        await expectGuidelines(tester, 'Home');
      },
    );
  }
}
