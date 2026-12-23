// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';
import '../accessibility_qa_test.dart' show expectGuidelines;
import '../log/log_work_test.dart' show dateText, saveForm;

Finder _overdueSection() => find.byKey(const ValueKey('agenda-overdue'));

Finder _inside(Finder parent, Finder finder) =>
    find.descendant(of: parent, matching: finder);

/// Whether [row] responds to taps.
bool _tappable(WidgetTester tester, Finder row) =>
    tester.any(_inside(row, find.byType(InkWell)));

void main() {
  group('S02-18 Agenda', () {
    testWidgets(
      'S02-18 AC1: "See all in agenda" opens "Agenda" with December 2026 '
      '(2026 statuses, version 1) and January 2027 (2027 statuses, version '
      '2)',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final brush = practices[1];
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 11, 2),
          amount: 60,
        );
        // Version 2, from 2027-01-01, raises brush's target to 80 acres
        // and adds a 2027-only food plot.
        final draft = await app.plans.startEdit(property.id);
        final draftBrush = (await app.plans.getPractices(draft.id))
            .firstWhere((p) => p.practiceKey == brush.practiceKey);
        await app.plans.updatePractice(
          draftBrush.id,
          windowed(
            'Brush management',
            Activity.habitatControl,
            8,
            2,
            unit: PracticeUnit.acres,
            target: 80,
          ),
        );
        final plots = await app.plans.addPractice(
          draft.id,
          windowed('Winter food plots', Activity.supplementalFood, 1, 1),
        );
        await app.plans.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2027, 1, 1),
          changeNote: 'Higher brush target',
        );
        await app.pump(tester);

        await tapVisible(tester, find.text('See all in agenda'));
        expect(appBarText('Agenda'), findsOneWidget);
        expect(locationOf(tester), AppRoutes.schedule);
        expect(find.text('December 2026'), findsOneWidget);
        expect(find.text('January 2027'), findsOneWidget);
        expect(
          topOf(tester, find.text('December 2026')),
          lessThan(topOf(tester, find.text('January 2027'))),
        );

        // December: 2026's status under version 1 (60-acre target).
        final december = agendaRow(brush, 2026, 12);
        expect(_inside(december, find.text('Done')), findsOneWidget);
        expect(_inside(december, find.text('60 of 60 acres')), findsOneWidget);
        expect(agendaRow(plots, 2026, 12), findsNothing);
        // January: 2027's status under version 2 (80-acre target).
        final january = agendaRow(brush, 2027, 1);
        expect(_inside(january, find.text('Not started')), findsOneWidget);
        expect(_inside(january, find.text('0 of 80 acres')), findsOneWidget);
        expect(agendaRow(plots, 2027, 1), findsOneWidget);
      },
    );

    testWidgets(
      'S02-18 AC1: /schedule opened directly shows the current property\'s '
      'December 2026 and January 2027',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp();
        await app.pump(tester);
        await goTo(tester, AppRoutes.schedule);

        expect(appBarText('Agenda'), findsOneWidget);
        expect(find.text('December 2026'), findsOneWidget);
        expect(find.text('January 2027'), findsOneWidget);
        expect(find.text('February 2027'), findsNothing);
        expect(agendaRow(practices[0], 2026, 12), findsOneWidget);
        expect(agendaRow(practices[6], 2027, 1), findsOneWidget);
      },
    );

    testWidgets(
      'S02-18 AC2: a row shows the description, "<activity> · <window>" '
      'and its tag, the status chip, and the progress text with a target',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        final [burning, brush, _, _, feeders, harvest, nestBox] = practices;
        await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 12, 1),
          amount: 20,
        );
        await app.pump(tester);
        await goTo(tester, AppRoutes.schedule);

        expect(textsIn(tester, agendaRow(burning, 2026, 12)), [
          'Prescribed burning',
          'Habitat control · Dec–Mar · Opens this month',
          'Not started',
          '0 of 200 acres',
        ]);
        expect(textsIn(tester, agendaRow(brush, 2026, 12)), [
          'Brush management',
          'Habitat control · Aug–Feb',
          // 2026-12-21 (S08-10, QA round 3): "Started", Home's word.
          'Started',
          '20 of 60 acres',
        ]);
        // No target: no progress text.
        expect(textsIn(tester, agendaRow(feeders, 2026, 12)), [
          'Feeders and mineral supplements',
          // S08-8 H7 (2026-12-21): no "Year-round"; the window only when there is one.
          'Supplemental food',
          'Not started',
        ]);
        expect(textsIn(tester, agendaRow(harvest, 2027, 1)), [
          'Harvest records',
          'Census counts · Nov–Jan · Closes this month',
          'Not started',
        ]);
        expect(textsIn(tester, agendaRow(nestBox, 2027, 1)), [
          'Nest box setup',
          'Supplemental shelter · Jan–Feb · Opens this month',
          'Not started',
        ]);
      },
    );

    testWidgets(
      'S02-18 AC3: a current-month row opens the log form for its practice '
      'with Date set to today, even when Home shows a past year; '
      'next-month rows can\'t be tapped',
      (tester) async {
        useTallScreen(tester);
        // Burning only applies in 2026, so 2025's plan doesn't have it.
        final practices = schedulePractices();
        practices[0] = windowed(
          'Prescribed burning',
          Activity.habitatControl,
          12,
          3,
          unit: PracticeUnit.acres,
          target: 200,
          years: const [2026],
        );
        final (app, _, added) = await scheduleApp(
          practices: practices,
          startYear: 2025,
        );
        final burning = added[0];
        await app.pump(tester);
        await chooseYear(tester, 2025);
        await pushTo(tester, AppRoutes.schedule);

        final january = agendaRow(added[1], 2027, 1);
        expect(january, findsOneWidget);
        expect(_tappable(tester, january), isFalse);
        await tester.tap(january);
        await tester.pumpAndSettle();
        expect(appBarText('Agenda'), findsOneWidget);

        final december = agendaRow(burning, 2026, 12);
        expect(_tappable(tester, december), isTrue);
        await tapVisible(tester, december);
        expect(appBarText('Log work'), findsOneWidget);
        expect(find.text('Prescribed burning'), findsOneWidget);
        // QA S08 round 2 (2026-12-21): today as the clock reads in this zone
        // (test_dates.dart): `dec10` is Dec 11 in Sydney.
        expect(dateText(tester, 'Date'), localDateText(dec10));
      },
    );

    testWidgets(
      'S02-18 AC4: "Overdue" comes first in the current month, with "Window '
      'ended <MMM d>" and the chip "Overdue", oldest first; tapping opens '
      'the log form with today\'s date',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp();
        final [_, _, water, plots, _, _, nestBox] = practices;
        await app.pump(tester);
        await goTo(tester, AppRoutes.schedule);

        expect(_overdueSection(), findsOneWidget);
        expect(textsIn(tester, _overdueSection()).first, 'Overdue');
        expect(
          topOf(tester, _overdueSection()),
          lessThan(topOf(tester, find.text('December 2026'))),
        );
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
        expect(textsIn(tester, overdueRow(nestBox)), [
          'Nest box setup',
          'Window ended Feb 28',
          'Overdue',
        ]);
        // Oldest window end first.
        expect(
          topOf(tester, overdueRow(nestBox)),
          lessThan(topOf(tester, overdueRow(water))),
        );
        expect(
          topOf(tester, overdueRow(water)),
          lessThan(topOf(tester, overdueRow(plots))),
        );

        await tapVisible(tester, overdueRow(water));
        expect(appBarText('Log work'), findsOneWidget);
        expect(find.text('Water source checks'), findsOneWidget);
        // QA S08 round 2 (2026-12-21): today as the clock reads in this zone
        // (test_dates.dart): `dec10` is Dec 11 in Sydney.
        expect(dateText(tester, 'Date'), localDateText(dec10));
      },
    );

    testWidgets(
      'S02-18 AC4: with the current month given, "Overdue" shows; from '
      'another month, or with nothing overdue, it doesn\'t',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await scheduleApp();
        await app.pump(tester);

        await goTo(
          tester,
          AppRoutes.agenda(property.id, (year: 2026, month: 12)),
        );
        expect(_overdueSection(), findsOneWidget);

        await goTo(
          tester,
          AppRoutes.agenda(property.id, (year: 2027, month: 1)),
        );
        expect(find.text('January 2027'), findsOneWidget);
        expect(_overdueSection(), findsNothing);
        expect(overdueRow(practices[2]), findsNothing);
        // Neither month is the current one, so no row opens the form.
        expect(_tappable(tester, agendaRow(practices[0], 2027, 1)), isFalse);
        expect(_tappable(tester, agendaRow(practices[0], 2027, 2)), isFalse);

        // Every overdue practice done: no section.
        final [_, _, water, plots, _, _, nestBox] = practices;
        await app.completions.markDone(property.id, water.practiceKey, 2026);
        await app.completions.markDone(property.id, nestBox.practiceKey, 2026);
        await app.logWork(
          propertyId: property.id,
          practice: plots,
          date: DateTime.utc(2026, 10, 1),
          amount: 5,
        );
        await goTo(tester, AppRoutes.schedule);
        expect(find.text('December 2026'), findsOneWidget);
        expect(_overdueSection(), findsNothing);
      },
    );

    testWidgets(
      'S02-18 AC5: a month with no items says "Nothing scheduled in <Month '
      'Year>."',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await scheduleApp(
          practices: [
            windowed('Water source checks', Activity.supplementalWater, 5, 9),
          ],
        );
        await app.pump(tester);
        await goTo(tester, AppRoutes.schedule);

        expect(
          find.text('Nothing scheduled in December 2026.'),
          findsOneWidget,
        );
        expect(find.text('Nothing scheduled in January 2027.'), findsOneWidget);
        expect(
          topOf(tester, find.text('January 2027')),
          lessThan(
            topOf(tester, find.text('Nothing scheduled in January 2027.')),
          ),
        );
      },
    );

    testWidgets(
      'S02-18 AC5: a month with no plan in effect says "No plan in effect '
      'for <Month Year>."',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp(endYear: 2026);
        await app.pump(tester);
        await goTo(tester, AppRoutes.schedule);

        expect(agendaRow(practices[0], 2026, 12), findsOneWidget);
        expect(
          find.text('No plan in effect for January 2027.'),
          findsOneWidget,
        );
        expect(find.text('Nothing scheduled in January 2027.'), findsNothing);
        expect(find.text('No plan in effect for December 2026.'), findsNothing);
      },
    );

    testWidgets(
      'S02-18 AC6: /schedule?propertyId=<B>&month=2027-01 makes B current '
      'and shows January 2027 and February 2027',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await scheduleApp();
        final creek = await app.addProperty('Creek Place');
        final (_, [nestBox]) = await app.addPlan(
          creek.id,
          practices: [
            windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
          ],
        );
        await app.pump(tester);
        expect(appBarText('Home Ranch'), findsOneWidget);

        await goTo(tester, '/schedule?propertyId=${creek.id}&month=2027-01');
        expect(appBarText('Agenda'), findsOneWidget);
        expect(find.text('January 2027'), findsOneWidget);
        expect(find.text('February 2027'), findsOneWidget);
        expect(find.text('December 2026'), findsNothing);
        expect(textsIn(tester, agendaRow(nestBox, 2027, 1)), [
          'Nest box setup',
          'Supplemental shelter · Jan–Feb · Opens this month',
          'Not started',
        ]);
        expect(textsIn(tester, agendaRow(nestBox, 2027, 2)), [
          'Nest box setup',
          'Supplemental shelter · Jan–Feb · Closes this month',
          'Not started',
        ]);
        expect(find.text('Prescribed burning'), findsNothing);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          creek.id,
        );

        await goTo(tester, AppRoutes.home);
        expect(appBarText('Creek Place'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-18 AC6: AppRoutes.agenda builds the notification\'s route',
      (tester) async {
        expect(
          AppRoutes.agenda('p-1', (year: 2027, month: 1)),
          '/schedule?propertyId=p-1&month=2027-01',
        );
      },
    );

    for (final month in ['2027-13', '2027-00', '2027-1', 'January', '']) {
      testWidgets(
        'S02-18 AC6: an invalid month "$month" falls back to the current '
        'month',
        (tester) async {
          useTallScreen(tester);
          final (app, property, _) = await scheduleApp();
          await app.pump(tester);
          await goTo(
            tester,
            '/schedule?propertyId=${property.id}&month=$month',
          );

          expect(appBarText('Agenda'), findsOneWidget);
          expect(find.text('December 2026'), findsOneWidget);
          expect(find.text('January 2027'), findsOneWidget);
          expect(_overdueSection(), findsOneWidget);
        },
      );
    }

    testWidgets('S02-18 AC6: an unknown property opens Home', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp();
      await app.pump(tester);
      await goTo(tester, '/schedule?propertyId=no-such-id&month=2027-01');

      expect(appBarText('Agenda'), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
    });

    testWidgets('S02-18 AC6: a deleted property opens Home', (tester) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      await (app.db.update(app.db.properties)
            ..where((p) => p.id.equals(creek.id)))
          .write(PropertiesCompanion(deletedAt: Value(dec10)));
      await app.pump(tester);
      await goTo(tester, '/schedule?propertyId=${creek.id}');

      expect(appBarText('Agenda'), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
    });

    testWidgets(
      'S02-18 AC6: a property deleted while its agenda is open opens Home',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await scheduleApp();
        final creek = await app.addProperty('Creek Place');
        await app.pump(tester);
        await goTo(tester, '/schedule?propertyId=${creek.id}');
        expect(appBarText('Agenda'), findsOneWidget);

        await (app.db.update(app.db.properties)
              ..where((p) => p.id.equals(creek.id)))
            .write(PropertiesCompanion(deletedAt: Value(dec10)));
        await tester.pumpAndSettle();
        expect(appBarText('Agenda'), findsNothing);
        expect(locationOf(tester), AppRoutes.home);
        // The remembered property is gone, so Home falls back to the first.
        expect(appBarText('Home Ranch'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-18 AC7: after logging from the agenda, the row shows the new '
      'status and progress',
      (tester) async {
        useTallScreen(tester);
        final (app, _, practices) = await scheduleApp();
        final burning = practices[0];
        await app.pump(tester);
        await pushTo(tester, AppRoutes.schedule);
        final row = agendaRow(burning, 2026, 12);
        expect(_inside(row, find.text('Not started')), findsOneWidget);

        await tapVisible(tester, row);
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '50');
        await saveForm(tester);

        expect(appBarText('Agenda'), findsOneWidget);
        expect(find.text('Entry saved'), findsOneWidget);
        // 2026-12-21 (S08-10, QA round 3): "Started", Home's word.
        expect(_inside(row, find.text('Started')), findsOneWidget);
        expect(_inside(row, find.text('50 of 200 acres')), findsOneWidget);
        // January is 2027: nothing logged there.
        expect(
          _inside(agendaRow(burning, 2027, 1), find.text('0 of 200 acres')),
          findsOneWidget,
        );
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'S02-18 AC13: the Agenda with sample data passes the tap-target and '
        'contrast guidelines (${brightness.name})',
        (tester) async {
          useTallScreen(tester);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final (app, property, practices) = await scheduleApp();
          await app.logWork(
            propertyId: property.id,
            practice: practices[1],
            date: DateTime.utc(2026, 12, 1),
            amount: 60,
          );
          await app.logWork(
            propertyId: property.id,
            practice: practices[0],
            date: DateTime.utc(2026, 12, 2),
            amount: 20,
          );
          await app.pump(tester);
          await pushTo(tester, AppRoutes.schedule);
          expect(_overdueSection(), findsOneWidget);
          await expectGuidelines(tester, 'Agenda');
        },
      );
    }
  });
}
