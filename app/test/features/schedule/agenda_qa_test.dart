// QA (Sprint 2, round 8b): S02-18, the Agenda and Home's schedule and
// recent-entries sections. Probes beyond the developer's tests: AC11
// against S02-14's real Entry screen (delete and Undo from Home), the
// month parameter (past, far future, December to January), the current
// property deleted under the Agenda, the current year against another
// year on Home, windows that wrap the year end, local midnight in Central
// time, large text at 320 dp, and observation 6a-5.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import '../accessibility_qa_test.dart' show expectGuidelines;
import '../log/log_work_test.dart' show dateText, entryRow;

Finder _inside(Finder parent, Finder finder) =>
    find.descendant(of: parent, matching: finder);

Finder _recentSection() => find.byKey(const ValueKey('recent-entries'));

Finder _agendaOverdue() => find.byKey(const ValueKey('agenda-overdue'));

bool _tappable(WidgetTester tester, Finder row) =>
    tester.any(_inside(row, find.byType(InkWell)));

Finder _snack(String text) =>
    find.descendant(of: find.byType(SnackBar), matching: find.text(text));

/// The Flutter SDK's copy of Roboto, or null when there is none.
String? _robotoDirectory() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return null;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  return File('$dir/Roboto-Regular.ttf').existsSync() ? dir : null;
}

/// Loads Roboto (regular and medium) from [dir] as the "Roboto" family,
/// which the theme's text styles use on Android.
Future<void> _loadRoboto(String dir) async {
  final loader = FontLoader('Roboto');
  for (final name in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']) {
    final bytes = File('$dir/$name').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// A 540 x 6000 screen, so Home builds every section.
void _useVeryTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 12000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

void main() {
  group('QA S02-18 AC11 with S02-14\'s Entry screen', () {
    testWidgets(
      'QA S02-18 AC11: a recent entry on Home opens the real Entry screen; '
      'deleting it returns to Home with "Entry deleted" and "Undo", and Undo '
      'brings the row and the progress back',
      (tester) async {
        _useVeryTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final brush = practices[1];
        final kept = await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 11, 2),
          amount: 4,
        );
        final entry = await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 11, 3),
          amount: 6,
        );
        await app.pump(tester);
        expect(inRow(brush, find.text('10 of 60 acres')), findsOneWidget);

        await tapVisible(tester, _inside(_recentSection(), entryRow(entry)));
        expect(find.byType(EntryScreen), findsOneWidget);
        expect(appBarText('Entry'), findsOneWidget);
        expect(locationOf(tester), AppRoutes.entry(entry.id));
        expect(find.text('Nov 3, 2026'), findsOneWidget);
        expect(find.text('Brush management'), findsOneWidget);
        expect(find.text('6 acres'), findsOneWidget);
        expect(find.text('Version 1'), findsOneWidget);
        expect(find.textContaining('Logged by '), findsOneWidget);

        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();
        expect(
          find.text('It will no longer count toward 2026 progress.'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();

        // Back on Home, with the snackbar and the row gone.
        expect(find.byType(EntryScreen), findsNothing);
        expect(locationOf(tester), AppRoutes.home);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(_snack('Entry deleted'), findsOneWidget);
        expect(find.widgetWithText(SnackBarAction, 'Undo'), findsOneWidget);
        expect(_inside(_recentSection(), entryRow(entry)), findsNothing);
        expect(_inside(_recentSection(), entryRow(kept)), findsOneWidget);
        expect(inRow(brush, find.text('4 of 60 acres')), findsOneWidget);
        expect((await app.entries.getEntry(entry.id)), isNull);

        app.now = app.now.add(const Duration(seconds: 2));
        await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
        await tester.pumpAndSettle();

        expect(_inside(_recentSection(), entryRow(entry)), findsOneWidget);
        expect(inRow(brush, find.text('10 of 60 acres')), findsOneWidget);
        final restored = (await app.entries.getEntry(entry.id))!;
        expect(restored.amount, 6);
        expect(restored.updatedAt, app.now);
        expect(restored.createdAt, entry.createdAt);
      },
    );

    testWidgets(
      'QA S02-18 AC11: a recent entry of a past year opens its Entry screen '
      'and Back returns to Home on that year',
      (tester) async {
        _useVeryTallScreen(tester);
        final (app, property, practices) = await scheduleApp(startYear: 2025);
        final old = await app.logWork(
          propertyId: property.id,
          practice: practices[1],
          date: DateTime.utc(2025, 9, 2),
          amount: 4,
        );
        await app.pump(tester);
        await chooseYear(tester, 2025);

        await tapVisible(tester, _inside(_recentSection(), entryRow(old)));
        expect(appBarText('Entry'), findsOneWidget);
        expect(find.text('Sep 2, 2025'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Activities met in 2025'), findsOneWidget);
        expect(_inside(_recentSection(), entryRow(old)), findsOneWidget);
      },
    );
  });

  group('QA S02-18 AC6: the month parameter', () {
    testWidgets(
      'QA S02-18 AC6: a past month shows that month and the next, with no '
      '"Overdue" and no tappable rows, and "No plan in effect" before the '
      'plan',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp(startYear: 2025);
        await app.pump(tester);

        await goTo(
          tester,
          AppRoutes.agenda(property.id, (year: 2025, month: 3)),
        );
        expect(find.text('March 2025'), findsOneWidget);
        expect(find.text('April 2025'), findsOneWidget);
        expect(_agendaOverdue(), findsNothing);
        final burning = agendaRow(practices[0], 2025, 3);
        expect(textsIn(tester, burning), [
          'Prescribed burning',
          'Habitat control · Dec–Mar · Closes this month',
          'Not started',
          '0 of 200 acres',
        ]);
        expect(_tappable(tester, burning), isFalse);

        await goTo(
          tester,
          AppRoutes.agenda(property.id, (year: 2024, month: 12)),
        );
        expect(
          find.text('No plan in effect for December 2024.'),
          findsOneWidget,
        );
        expect(agendaRow(practices[0], 2025, 1), findsOneWidget);
        expect(_tappable(tester, agendaRow(practices[0], 2025, 1)), isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QA S02-18 AC6: December 2027 runs into January 2028 with each year\'s '
      'own statuses; the Nov–Jan window closes in January',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final harvest = practices[5];
        await app.pump(tester);

        await goTo(tester, '/schedule?propertyId=${property.id}&month=2027-12');
        expect(find.text('December 2027'), findsOneWidget);
        expect(find.text('January 2028'), findsOneWidget);
        expect(
          textsIn(tester, agendaRow(harvest, 2027, 12))[1],
          'Census counts · Nov–Jan',
        );
        expect(
          textsIn(tester, agendaRow(harvest, 2028, 1))[1],
          'Census counts · Nov–Jan · Closes this month',
        );
        expect(_agendaOverdue(), findsNothing);
      },
    );

    for (final (month, first, second) in [
      ('9999-12', 'December 9999', 'January 10000'),
      ('0001-01', 'January 1', 'February 1'),
    ]) {
      testWidgets('QA S02-18 AC6: an extreme month "$month" shows "$first" and '
          '"$second" with no plan in effect, and no error', (tester) async {
        useTallScreen(tester);
        final (app, property, _) = await scheduleApp(endYear: 2030);
        await app.pump(tester);

        await goTo(tester, '/schedule?propertyId=${property.id}&month=$month');

        expect(tester.takeException(), isNull);
        expect(appBarText('Agenda'), findsOneWidget);
        expect(find.text("Your agenda couldn't be loaded."), findsNothing);
        expect(find.text('No plan in effect for $first.'), findsOneWidget);
        expect(find.text('No plan in effect for $second.'), findsOneWidget);
      });
    }

    for (final month in [
      '2027-01-01',
      ' 2027-01',
      '2027/01',
      '27-01',
      '-001-01',
    ]) {
      testWidgets(
        'QA S02-18 AC6: a malformed month "$month" falls back to the current '
        'month',
        (tester) async {
          useTallScreen(tester);
          final (app, property, _) = await scheduleApp();
          await app.pump(tester);
          await goTo(
            tester,
            Uri(
              path: AppRoutes.schedule,
              queryParameters: {'propertyId': property.id, 'month': month},
            ).toString(),
          );
          expect(find.text('December 2026'), findsOneWidget);
          expect(find.text('January 2027'), findsOneWidget);
          expect(_agendaOverdue(), findsOneWidget);
        },
      );
    }
  });

  group('QA S02-18: properties under the Agenda', () {
    testWidgets(
      'QA S02-18 AC6: the current property deleted while "/schedule" (no '
      'propertyId) is open leaves the Agenda with no error',
      (tester) async {
        useTallScreen(tester);
        final (app, property, _) = await scheduleApp();
        await app.pump(tester);
        await pushTo(tester, AppRoutes.schedule);
        expect(appBarText('Agenda'), findsOneWidget);

        await (app.db.update(app.db.properties)
              ..where((p) => p.id.equals(property.id)))
            .write(PropertiesCompanion(deletedAt: Value(dec10)));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(appBarText('Agenda'), findsNothing);
        expect(locationOf(tester), AppRoutes.home);
      },
    );
  });

  group('QA S02-18 AC8–AC10: the current year against another year', () {
    testWidgets(
      'QA S02-18 AC8 AC10 AC11: Home on 2027-01-15 shows January\'s work with '
      '2027 statuses; a Dec–Feb practice done in 2026 is to do again; '
      'switching to 2026 hides the schedule and shows 2026\'s entries, and '
      'back to 2027 shows it again',
      (tester) async {
        _useVeryTallScreen(tester);
        final (app, property, practices) = await scheduleApp(
          now: DateTime.utc(2027, 1, 15, 15),
          practices: [
            windowed(
              'Winter burning',
              Activity.habitatControl,
              12,
              2,
              unit: PracticeUnit.acres,
              target: 100,
            ),
            windowed('Harvest records', Activity.census, 11, 1),
            windowed('Brush management', Activity.habitatControl, 8, 2),
            windowed('Feeders', Activity.supplementalFood, 1, 12),
          ],
        );
        final [burning, harvest, brush, feeders] = practices;
        final december = await app.logWork(
          propertyId: property.id,
          practice: burning,
          date: DateTime.utc(2026, 12, 20),
          amount: 100,
        );
        await app.pump(tester);

        // S08-10 (2026-12-21): Home's one list flags what is due in
        // January (was "Scheduled in January"); a year-round practice is
        // never flagged.
        expect(textsIn(tester, homeRow(burning)), [
          'Winter burning',
          'Dec–Feb',
          'Due now',
          'Not started',
          '0 of 100 acres',
        ]);
        expect(homeFlag(tester, harvest), 'Due now');
        expect(homeFlag(tester, brush), 'Due now');
        expect(homeFlag(tester, feeders), isNull);
        // Wrapping and year-round windows are never overdue.
        expect(find.text('Overdue'), findsNothing);
        // No 2027 entries yet.
        expect(_recentSection(), findsNothing);

        await chooseYear(tester, 2026);
        expect(find.text('Due now'), findsNothing);
        expect(find.text('Overdue'), findsNothing);
        expect(_inside(_recentSection(), entryRow(december)), findsOneWidget);
        expect(inRow(burning, find.text('Done')), findsOneWidget);

        await chooseYear(tester, 2027);
        expect(homeFlag(tester, burning), 'Due now');
        expect(_recentSection(), findsNothing);

        // The Agenda: January has no tag for Dec–Feb; February closes it.
        await tapVisible(tester, find.text('See all in agenda'));
        expect(find.text('January 2027'), findsOneWidget);
        expect(find.text('February 2027'), findsOneWidget);
        expect(
          textsIn(tester, agendaRow(burning, 2027, 2))[1],
          'Habitat control · Dec–Feb · Closes this month',
        );
        expect(_agendaOverdue(), findsNothing);
      },
    );
  });

  group('QA S02-18: local midnight (D2)', () {
    // The clock's instant is just after midnight UTC. In UTC "today" is the
    // new day; in Central time it is still the evening before. Each test
    // reads the expected texts from the local date, so it checks the zone
    // it runs in (CI runs both).
    testWidgets(
      'QA S02-18 AC1 AC8: at 2027-01-01 03:00 UTC, Home and the Agenda use '
      'the local month, and a row logs with the local date',
      (tester) async {
        _useVeryTallScreen(tester);
        final instant = DateTime.utc(2027, 1, 1, 3);
        final local = instant.toLocal();
        final (app, _, practices) = await scheduleApp(now: instant);
        final feeders = practices[4];
        await app.pump(tester);

        // S08-10 (2026-12-21): the local month's flags on Home's one list:
        // Nest box setup (Jan–Feb) is due in January, overdue in December.
        expect(
          homeFlag(tester, practices[6]),
          local.month == 1 ? 'Due now' : 'Overdue',
        );
        await tapVisible(tester, homeRow(feeders));
        expect(appBarText('Log work'), findsOneWidget);
        expect(
          dateText(tester, 'Date'),
          formatDate(DateTime.utc(local.year, local.month, local.day)),
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tapVisible(tester, find.text('See all in agenda'));
        final next = local.month == 12
            ? (year: local.year + 1, month: 1)
            : (year: local.year, month: local.month + 1);
        expect(
          find.text(formatMonthYear(local.year, local.month)),
          findsOneWidget,
        );
        expect(
          find.text(formatMonthYear(next.year, next.month)),
          findsOneWidget,
        );
        expect(
          _tappable(tester, agendaRow(feeders, local.year, local.month)),
          isTrue,
        );
      },
    );

    testWidgets(
      'QA S02-18 AC4 AC9: at 2026-10-01 03:00 UTC, a May–Sep practice is '
      'overdue only where the local date is Oct 1',
      (tester) async {
        _useVeryTallScreen(tester);
        final instant = DateTime.utc(2026, 10, 1, 3);
        final local = instant.toLocal();
        final (app, _, practices) = await scheduleApp(
          now: instant,
          practices: [
            windowed('Water source checks', Activity.supplementalWater, 5, 9),
            windowed('Feeders', Activity.supplementalFood, 1, 12),
          ],
        );
        final water = practices[0];
        await app.pump(tester);

        final isOctober = local.month == 10;
        // S08-10 (2026-12-21): the flag on Home's one list.
        expect(homeFlag(tester, water), isOctober ? 'Overdue' : 'Due now');
        expect(
          find.descendant(
            of: homeRow(water),
            matching: find.text('Window ended Sep 30'),
          ),
          isOctober ? findsOneWidget : findsNothing,
        );
      },
    );
  });

  group('QA S02-18: large text at 320 dp', () {
    // The test font draws every glyph 1 em wide, about twice as wide as
    // Roboto, so at 2x on 320 dp it overflows rows that fit on a phone
    // (observation 92). These tests load the SDK's Roboto, as Android
    // draws it, and are skipped when the SDK has no copy.
    final fonts = _robotoDirectory();
    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S02-18 AC13: in Roboto at 2x text on a 320 dp screen, with long '
        'names, Home\'s schedule sections and the Agenda lay out without '
        'overflow and meet the guidelines (${brightness.name})',
        skip: fonts == null,
        (tester) async {
          await tester.runAsync(() => _loadRoboto(fonts!));
          tester.view.physicalSize = const Size(640, 12000);
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final long =
              'Prescribed burning of the north and east pastures '
              'with a ${'very ' * 20}long description';
          final (app, property, practices) = await scheduleApp(
            practices: [
              windowed(
                long.substring(0, 160),
                Activity.supplementalShelter,
                12,
                3,
                unit: PracticeUnit.acres,
                target: 9999999.99,
              ),
              windowed('Water source checks', Activity.supplementalWater, 5, 9),
              windowed('Brush management', Activity.habitatControl, 8, 2),
            ],
          );
          await app.logWork(
            propertyId: property.id,
            practice: practices[0],
            date: DateTime.utc(2026, 12, 2),
            amount: 1234567.89,
          );
          await app.logWork(
            propertyId: property.id,
            practice: practices[2],
            date: DateTime.utc(2026, 12, 3),
            amount: 10,
          );
          await app.pump(tester);
          expect(tester.takeException(), isNull);
          // S08-10 (2026-12-21): the rows of Home's one list.
          expect(homeFlag(tester, practices[0]), 'Due now');
          expect(
            textsIn(tester, homeRow(practices[2])),
            // S08-10 QA round 2 (2026-12-21): Home's word, as the card's.
            contains('Started'),
          );
          await expectGuidelines(tester, 'Home, 2x text, 320 dp');
          // 2026-12-21 (S08-1): with the 14 sp floor the scheduled rows are
          // taller, and the overdue section is now built only once
          // scrolled to.
          final overdue = find.byKey(
            ValueKey('practice-flag-${practices[1].practiceKey}'),
          );
          await tester.scrollUntilVisible(overdue, 300);
          expect(textsIn(tester, overdue), ['Overdue']);
          await tester.scrollUntilVisible(_recentSection(), 300);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectGuidelines(tester, 'Home, 2x text, 320 dp, scrolled');

          await tapVisible(tester, find.text('See all in agenda'));
          expect(tester.takeException(), isNull);
          expect(appBarText('Agenda'), findsOneWidget);
          await expectGuidelines(tester, 'Agenda, 2x text, 320 dp');
        },
      );
    }
  });

  group('QA S02-18 observation 6a-5', () {
    testWidgets(
      'QA S02-18 AC4 AC9 (observation 6a-5): a practice added by a version '
      'from Jul 1 with a Mar–May window is overdue on Jul 2, as S02-17 '
      'specifies',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp(
          now: DateTime.utc(2026, 6, 20, 15),
          practices: [
            windowed('Water source checks', Activity.supplementalWater, 5, 9),
          ],
        );
        await app.logWork(
          propertyId: property.id,
          practice: practices[0],
          date: DateTime.utc(2026, 6, 1),
        );
        final draft = await app.plans.startEdit(property.id);
        final plots = await app.plans.addPractice(
          draft.id,
          windowed('Spring food plots', Activity.supplementalFood, 3, 5),
        );
        await app.plans.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2026, 7, 1),
          changeNote: 'Added food plots',
        );
        app.now = DateTime.utc(2026, 7, 2, 15);
        await app.pump(tester);

        // S02-23 AC9 words this case: the label says the practice was
        // added after its window ("Window ended May 31" before S02-23).
        // S08-10 (2026-12-21): the flagged row on Home's one list.
        expect(homeFlag(tester, plots), 'Overdue');
        expect(
          find.descendant(
            of: homeRow(plots),
            matching: find.text(
              'Window ended May 31, before it was added to your plan',
            ),
          ),
          findsOneWidget,
        );
        await pushTo(tester, AppRoutes.schedule);
        expect(_inside(_agendaOverdue(), overdueRow(plots)), findsOneWidget);
      },
    );
  });
}
