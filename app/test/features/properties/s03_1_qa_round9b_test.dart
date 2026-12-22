// QA, Sprint 3 round 9b: S03-1 probes. The due date at February's edge
// (Feb 29 kept, Feb 30 never offered, a month change clearing a day the
// new month can't have), "No" hiding the due date but keeping it, the
// county list's suggestion with a fixture, "Visit <website>" through
// openLink, Edit returning to where it was opened, and a report reminder
// tapped from a notification opening Property details.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/annual_report.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import 'annual_report_test.dart'
    show dayDropdown, dropdownValue, monthDropdown, segment, selected;
import 'property_details_test.dart' show detail, llanoFields;

const _unknown = 'Unknown, check with your appraisal district';

void main() {
  group('QA S03-1 AC2: the due date at February\'s edge (domain)', () {
    test('QA S03-1 AC2: February lists 1 to 29; Feb 29 is a due date, '
        'Feb 30 is not; a month change keeps a day the month can have and '
        'clears one it can\'t', () {
      expect(daysOfMonth(2), [for (var d = 1; d <= 29; d++) d]);
      expect(daysOfMonth(4).last, 30);
      expect(daysOfMonth(12).last, 31);
      expect(daysOfMonth(null).last, 31);
      expect(MonthDay.isValid(2, 29), isTrue);
      expect(MonthDay.isValid(2, 30), isFalse);
      expect(() => MonthDay(2, 30), throwsA(anything));
      expect(dayForMonth(29, 2), 29);
      expect(dayForMonth(30, 2), isNull);
      expect(dayForMonth(31, 2), isNull);
      expect(dayForMonth(31, 4), isNull);
      expect(dayForMonth(31, 12), 31);
      expect(dayForMonth(30, 4), 30);
      expect(dayForMonth(null, 4), isNull);
      // With no month the day is kept.
      expect(dayForMonth(31, null), 31);
      expect(reportDueLabel(MonthDay(2, 29)), 'Feb 29 each year');
      expect(reportDueLabel(MonthDay(12, 31)), 'Dec 31 each year');
      expect(reportDueLabel(null), _unknown);
    });
  });

  group('QA S03-1 AC2: the due date at February\'s edge (form)', () {
    testWidgets('QA S03-1 AC2: day 30, then February, clears the day and '
        'shows "Choose a day" (Feb 30 is refused); day 31 with January, then '
        'February, does the same; Save waits until a day is chosen', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');

      await chooseInDropdown(tester, dayDropdown(), '30');
      expect(find.text('Choose a month'), findsOneWidget);
      await chooseInDropdown(tester, monthDropdown(), 'Feb');
      expect(dropdownValue(tester, dayDropdown()), isNull);
      expect(find.text('Choose a day'), findsOneWidget);
      expect(find.text('Choose a month'), findsNothing);

      await chooseInDropdown(tester, monthDropdown(), 'Jan');
      await chooseInDropdown(tester, dayDropdown(), '31');
      expect(find.text('Choose a day'), findsNothing);
      await chooseInDropdown(tester, monthDropdown(), 'Feb');
      expect(dropdownValue(tester, dayDropdown()), isNull);
      expect(find.text('Choose a day'), findsOneWidget);

      await saveForm(tester);
      expect(appBarText('Add property'), findsOneWidget);
      expect(await app.properties.getAll(), isEmpty);

      // Feb 29 is kept when the month changes to one that has it.
      await chooseInDropdown(tester, dayDropdown(), '29');
      await chooseInDropdown(tester, monthDropdown(), 'Mar');
      expect(dropdownValue(tester, dayDropdown()), 29);
      await chooseInDropdown(tester, monthDropdown(), 'Feb');
      expect(dropdownValue(tester, dayDropdown()), 29);
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect((saved.reportDueMonth, saved.reportDueDay), (2, 29));
    });

    testWidgets('QA S03-1 AC2, AC4: a stored Feb 29 shows in Edit property '
        'and on Property details as "Feb 29 each year"', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(
        PropertyFields(
          name: 'Leap Ranch',
          reportRequired: ReportRequirement.required,
          reportDue: MonthDay(2, 29),
        ),
      );
      await openDetails(tester, app, property);
      expect(detail(tester, 'Due date'), ['Due date', 'Feb 29 each year']);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
      expect(dropdownValue(tester, monthDropdown()), 2);
      expect(dropdownValue(tester, dayDropdown()), 29);
    });
  });

  group('QA S03-1 AC1: "No" hides the due date but keeps it', () {
    testWidgets('QA S03-1 AC1: Yes with Apr 30, then No and Save: both month '
        'and day are kept, Property details hides "Due date", and Edit shows '
        'No, then Apr 30 again on Yes', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(
        llanoFields.copyWith(
          reportRequired: ReportRequirement.required,
          reportDue: MonthDay(4, 30),
        ),
      );
      await openDetails(tester, app, property);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
      await tapVisible(tester, segment('No'));
      expect(monthDropdown(), findsNothing);
      expect(dayDropdown(), findsNothing);
      expect(find.text('Clear'), findsNothing);
      await saveForm(tester);

      final saved = (await app.properties.getById(property.id))!;
      expect(saved.reportRequired, ReportRequirement.notRequired);
      expect((saved.reportDueMonth, saved.reportDueDay), (4, 30));

      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(detail(tester, 'Report required'), ['Report required', 'No']);
      expect(find.text('Due date'), findsNothing);
      expect(find.text('Apr 30 each year'), findsNothing);
      // No with a website and a (hidden) due date: no link (assumption 1).
      expect(find.textContaining('Visit '), findsNothing);

      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
      expect(selected(tester), {ReportRequirement.notRequired});
      await tapVisible(tester, segment('Yes'));
      expect(dropdownValue(tester, monthDropdown()), 4);
      expect(dropdownValue(tester, dayDropdown()), 30);
    });

    testWidgets('QA S03-1 AC1 (assumption 2): a half-filled due date hidden '
        'by No doesn\'t stop Save and isn\'t saved', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await chooseInDropdown(tester, monthDropdown(), 'Jun');
      expect(find.text('Choose a day'), findsOneWidget);
      await tapVisible(tester, segment('No'));
      expect(find.text('Choose a day'), findsNothing);
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(saved.reportRequired, ReportRequirement.notRequired);
      expect(saved.reportDueMonth, isNull);
      expect(saved.reportDueDay, isNull);
    });
  });

  group('QA S03-1 AC3: the county list\'s suggestion (fixture)', () {
    testWidgets('QA S03-1 AC3: "Use" replaces a date already chosen; the '
        'line hides with No; a free-text County (no FIPS) gets none', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp(countyDirectory: directoryWithSuggestion);
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await chooseInDropdown(tester, monthDropdown(), 'Jun');
      await chooseInDropdown(tester, dayDropdown(), '15');
      await pickCounty(tester, 'Llano', 'Llano County');
      expect(find.text('Suggested by the county list: Apr 30'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Use'));
      expect(dropdownValue(tester, monthDropdown()), 4);
      expect(dropdownValue(tester, dayDropdown()), 30);

      await tapVisible(tester, segment('No'));
      expect(find.textContaining('Suggested by the county list'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Use'), findsNothing);
      await tapVisible(tester, segment('Unknown'));
      expect(find.text('Suggested by the county list: Apr 30'), findsOneWidget);
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect((saved.reportDueMonth, saved.reportDueDay), (4, 30));
    });

    testWidgets('QA S03-1 AC3: a Sprint 1 County typed as text has no FIPS '
        'code, so no suggestion shows, even with the fixture', (tester) async {
      useScreenSize(tester);
      final app = TestApp(countyDirectory: directoryWithSuggestion);
      final property = await app.seedProperty(
        const PropertyFields(name: 'Old Ranch', county: 'Llano'),
      );
      await openEdit(tester, app, property);
      expect(find.textContaining('Suggested by the county list'), findsNothing);
    });
  });

  group('QA S03-1 AC5: "Visit <website>"', () {
    testWidgets('QA S03-1 AC5: Unknown with a due date set shows the link; '
        'Yes with no due date shows it; No with no due date shows none '
        '(assumption 1); the link opens through the opener once per tap', (
      tester,
    ) async {
      useScreenSize(tester);
      final opener = FakeLinkOpener();
      final app = TestApp(linkOpener: opener);
      final property = await app.properties.create(
        llanoFields.copyWith(reportDue: MonthDay(4, 30)),
      );
      await openDetails(tester, app, property);
      final link = find.widgetWithText(
        TextButton,
        'Visit http://www.llanocad.net',
      );
      expect(link, findsOneWidget);
      // 2026-12-21 (S09-3, R1): an unknown "Report required" is hidden
      // behind the card's "Add …" link.
      expect(find.text('Report required'), findsNothing);
      expect(find.text('Add report required'), findsOneWidget);
      expect(detail(tester, 'Due date'), ['Due date', 'Apr 30 each year']);

      await app.properties.update(
        property.id,
        llanoFields.copyWith(reportRequired: ReportRequirement.notRequired),
      );
      await tester.pumpAndSettle();
      expect(link, findsNothing);

      await app.properties.update(
        property.id,
        llanoFields.copyWith(reportRequired: ReportRequirement.required),
      );
      await tester.pumpAndSettle();
      expect(link, findsOneWidget);
      await tapVisible(tester, link);
      await tapVisible(tester, link);
      expect(opener.opened, [
        Uri.parse('http://www.llanocad.net'),
        Uri.parse('http://www.llanocad.net'),
      ]);
    });

    testWidgets('QA S03-1 AC5: with the real opener and the phone offline, '
        'nothing is launched and the offline message shows (S02-4)', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      app.network.online = false;
      final property = await app.properties.create(llanoFields);
      await openDetails(tester, app, property);
      await tapVisible(
        tester,
        find.widgetWithText(TextButton, 'Visit http://www.llanocad.net'),
      );
      expect(
        find.text("You're offline. Connect to the internet to open this link."),
        findsOneWidget,
      );
      expect(app.launcher.calls, isEmpty);
    });
  });

  group('QA S03-1 AC6: Edit returns to where it was opened', () {
    testWidgets('QA S03-1 AC6: Edit from Home\'s menu returns to Home after '
        'Save; Back from Property details returns to Home', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(llanoFields);
      await openEdit(tester, app, property);
      await typeIn(tester, 'Total acres', '1,400');
      await saveForm(tester);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect((await app.properties.getById(property.id))!.totalAcres, 1400);

      await tapHomeMenu(tester, 'Property details');
      expect(detail(tester, 'Total acres'), ['Total acres', '1,400 acres']);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('QA S03-1 AC6: Edit, then Back without saving, returns to '
        'Property details unchanged; Edit opened on its own (go) goes Home '
        'after Save', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(llanoFields);
      await openDetails(tester, app, property);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
      await typeIn(tester, 'Total acres', '9');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      // Changed on 2026-12-04 (S04-22 AC1, AC5): Back on a changed form now
      // asks "Discard changes?"; "Discard" leaves it as Back did before.
      await discardChanges(tester);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(detail(tester, 'Total acres'), ['Total acres', '1,250 acres']);

      GoRouter.of(tester.element(find.byType(PropertyDetailsScreen)))
          .go('/properties/${property.id}/edit');
      await tester.pumpAndSettle();
      expect(appBarText('Edit property'), findsOneWidget);
      await typeIn(tester, 'Total acres', '1,500');
      await saveForm(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(PropertyFormScreen), findsNothing);
      expect((await app.properties.getById(property.id))!.totalAcres, 1500);
    });
  });

  group('QA S03-1 with S03-5: a report reminder opens Property details', () {
    testWidgets('QA S03-1 / S03-5 AC8: the route of the report reminder the '
        'sync schedules opens that property\'s Property details over Home, '
        'even when another property is current; Back returns', (tester) async {
      useScreenSize(tester);
      final app = TestApp(now: DateTime.utc(2026, 11, 29, 16));
      final current = await app.properties.create(
        const PropertyFields(name: 'Creek Place'),
      );
      final reported = await app.properties.create(
        llanoFields.copyWith(
          name: 'Hilltop Ranch',
          reportRequired: ReportRequirement.required,
          reportDue: MonthDay(1, 15),
        ),
      );
      final scheduler = FakeNotificationScheduler();
      final sync = ReminderSync(
        scheduler: scheduler,
        properties: app.properties,
        plans: app.plans,
        entries: app.entries,
        completions: app.completions,
        reminders: ReminderRepository(
          app.db,
          clock: app.clock,
          currentUserId: () async => 'local:test-user',
        ),
        settings: app.settings,
        currentUserId: () async => 'local:test-user',
        now: () => DateTime.utc(2026, 11, 29, 10),
      );
      await sync.run();
      final report = scheduler.held.values.firstWhere(
        (r) => r.title == 'Annual report due in 30 days',
      );
      expect(routeOfPayload(report.payload), '/properties/${reported.id}');

      await app.setLastProperty(current.id);
      await app.pump(tester);
      expect(appBarText('Creek Place'), findsOneWidget);
      app.notifications.tap(report.payload);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(appBarText('Hilltop Ranch'), findsOneWidget);
      expect(detail(tester, 'Due date'), ['Due date', 'Jan 15 each year']);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('QA S03-1 / S03-5 AC8: a report reminder for a property that '
        'no longer exists shows a message, not an error', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await app.setLastProperty(property.id);
      await app.pump(tester);
      app.notifications.tap(
        notificationPayload(
          route: '/properties/no-such-property',
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(find.text('Page not found'), findsNothing);
      expect(appBarText('Property details'), findsOneWidget);
      expect(find.text('This property no longer exists.'), findsOneWidget);
    });
  });
}
