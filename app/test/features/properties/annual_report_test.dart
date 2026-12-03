// S03-1 AC1 to AC3: the property form's "Annual report" section.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

Finder _keyStarting(String prefix) => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith(prefix),
);

Finder monthDropdown() => _keyStarting('report-due-month-');
Finder dayDropdown() => _keyStarting('report-due-day-');

Finder segment(String label) => find.descendant(
  of: find.byKey(const ValueKey('report-required')),
  matching: find.text(label),
);

Set<ReportRequirement> selected(WidgetTester tester) => tester
    .widget<SegmentedButton<ReportRequirement>>(
      find.byKey(const ValueKey('report-required')),
    )
    .selected;

int? dropdownValue(WidgetTester tester, Finder dropdown) => tester
    .widget<DropdownButton<int>>(
      find.descendant(
        of: dropdown,
        matching: find.byWidgetPredicate((w) => w is DropdownButton<int>),
      ),
    )
    .value;

void main() {
  testWidgets('S03-1 AC1: the form has "Annual report" with "Report '
      'required" (Unknown, Yes, No; Unknown by default) and "Due date" with a '
      'month, a day and "Clear", hidden when No', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    await openAdd(tester, app);
    expect(find.text('Annual report'), findsOneWidget);
    expect(find.text('Report required'), findsOneWidget);
    for (final label in ['Unknown', 'Yes', 'No']) {
      expect(segment(label), findsOneWidget, reason: label);
    }
    expect(selected(tester), {ReportRequirement.unknown});
    expect(find.text('Due date'), findsOneWidget);
    expect(monthDropdown(), findsOneWidget);
    expect(dayDropdown(), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Clear'), findsOneWidget);

    // The month lists Jan to Dec.
    await tester.ensureVisible(monthDropdown());
    await tester.pumpAndSettle();
    await tester.tap(monthDropdown());
    await tester.pumpAndSettle();
    for (final month in ['Jan', 'Jun', 'Dec']) {
      expect(find.text(month), findsWidgets, reason: month);
    }
    await tester.tap(find.text('Jun').last);
    await tester.pumpAndSettle();

    await tapVisible(tester, segment('No'));
    expect(selected(tester), {ReportRequirement.notRequired});
    expect(find.text('Due date'), findsNothing);
    expect(monthDropdown(), findsNothing);
    await tapVisible(tester, segment('Yes'));
    expect(find.text('Due date'), findsOneWidget);
    expect(dropdownValue(tester, monthDropdown()), 6);
  });

  testWidgets('S03-1 AC2: a month without a day gives "Choose a day", a day '
      'without a month "Choose a month"; Mar 31 changed to April clears the '
      'day; Feb 29 is accepted', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    await openAdd(tester, app);
    await typeIn(tester, 'Name', 'Home Ranch');

    await chooseInDropdown(tester, monthDropdown(), 'Mar');
    expect(find.text('Choose a day'), findsOneWidget);
    // Save does nothing while the error shows.
    await saveForm(tester);
    expect(appBarText('Add property'), findsOneWidget);
    expect(await app.properties.getAll(), isEmpty);

    await chooseInDropdown(tester, dayDropdown(), '31');
    expect(find.text('Choose a day'), findsNothing);
    await chooseInDropdown(tester, monthDropdown(), 'Apr');
    expect(dropdownValue(tester, dayDropdown()), isNull);
    expect(find.text('Choose a day'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(TextButton, 'Clear'));
    expect(find.text('Choose a day'), findsNothing);
    expect(dropdownValue(tester, monthDropdown()), isNull);

    await chooseInDropdown(tester, dayDropdown(), '29');
    expect(find.text('Choose a month'), findsOneWidget);
    await chooseInDropdown(tester, monthDropdown(), 'Feb');
    expect(find.text('Choose a month'), findsNothing);
    expect(dropdownValue(tester, dayDropdown()), 29);
    // February lists 29 days.
    await tester.tap(dayDropdown());
    await tester.pumpAndSettle();
    expect(find.text('30'), findsNothing);
    await tester.tap(find.text('29').last);
    await tester.pumpAndSettle();

    await saveForm(tester);
    final saved = (await app.properties.getAll()).single;
    expect(saved.reportDueMonth, 2);
    expect(saved.reportDueDay, 29);
    expect(saved.reportRequired, ReportRequirement.unknown);
  });

  testWidgets('S03-1 AC1, AC2: the report fields are saved and shown again '
      'in Edit property', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.properties.create(
      PropertyFields(
        name: 'Home Ranch',
        reportRequired: ReportRequirement.required,
        reportDue: MonthDay(4, 30),
      ),
    );
    await openEdit(tester, app, property);
    expect(selected(tester), {ReportRequirement.required});
    expect(dropdownValue(tester, monthDropdown()), 4);
    expect(dropdownValue(tester, dayDropdown()), 30);
    await tapVisible(tester, segment('No'));
    await saveForm(tester);
    final saved = (await app.properties.getById(property.id))!;
    expect(saved.reportRequired, ReportRequirement.notRequired);
    // Hidden, not cleared: reminders skip a report that isn't required.
    expect(saved.reportDueMonth, 4);
  });

  testWidgets('S03-1 AC3: with a suggestion in the county list, "Suggested '
      'by the county list: Apr 30" and "Use" fill it in; without one the line '
      'is absent', (tester) async {
    useScreenSize(tester);
    final app = TestApp(countyDirectory: directoryWithSuggestion);
    await openAdd(tester, app);
    expect(find.textContaining('Suggested by the county list'), findsNothing);
    await pickCounty(tester, 'Llano', 'Llano County');
    expect(find.text('Suggested by the county list: Apr 30'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Use'));
    expect(dropdownValue(tester, monthDropdown()), 4);
    expect(dropdownValue(tester, dayDropdown()), 30);

    // Burnet has no suggestion.
    await pickCounty(tester, 'Burnet', 'Burnet County');
    expect(find.textContaining('Suggested by the county list'), findsNothing);
    expect(dropdownValue(tester, monthDropdown()), 4);

    await typeIn(tester, 'Name', 'Home Ranch');
    await saveForm(tester);
    final saved = (await app.properties.getAll()).single;
    expect((saved.reportDueMonth, saved.reportDueDay), (4, 30));
  });

  testWidgets('S03-1 AC3: the bundled county list suggests nothing (Q21)', (
    tester,
  ) async {
    useScreenSize(tester);
    final app = TestApp();
    await openAdd(tester, app);
    await pickCounty(tester, 'Llano', 'Llano County');
    expect(find.textContaining('Suggested by the county list'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Use'), findsNothing);
  });
}
