// QA tests for S02-7 (validation as you type) on the four screens built so
// far: the property form, the import wizard's property step, the practice
// editor and "Log work". Each row of the story's table is typed into its
// field, and its message must show under that field before Save or Next,
// word for word, and clear once the value is valid. Also: untouched fields,
// dependent fields, Save and Next revealing and focusing the first error,
// characters counted as the user sees them, and the Frequency dropdown on a
// 320 dp screen with text at 2x.
//
// Not covered here, because the screens don't exist yet: the edit wizard's
// property step (S02-13), "Edit entry" (S02-14) and "Plan years" (S02-15).
// The rows that S02-8 owns (total acres required with wildlife acres, and
// the minimum acreage note) are left out: S02-8 is not built.
// S08-8 L6 (2026-12-21): plain words in the finders: "Who did it" was
// "Performed by"; "Work that isn't in the plan" was "Unplanned work".
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';

import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/test_app.dart';

// The table's messages, word for word.
const mName = 'Enter a name';
const m100 = 'Use 100 characters or fewer';
const m200 = 'Use 200 characters or fewer';
const m2000 = 'Use 2,000 characters or fewer';
const m30 = 'Use 30 characters or fewer';
const mNumber = 'Enter a number greater than 0';
const mDecimals = 'Use at most 2 decimal places';
const mMax = 'Use 10,000,000 or less';
const mWildlife = "Wildlife acres can't be more than total acres";
const mAccountChars =
    'Use only letters, numbers, spaces, hyphens, periods and slashes';
const mAccountRepeat = 'This account number is already listed';
const mOwnerRepeat = 'This owner is already listed';
const mStart = "Enter the plan's start year";
const mStartRange = 'Enter a year between 1990 and 2027';
const mEnd = "Enter the plan's end year";
const mEndRange = 'Enter a year between 1990 and 2100';
const mEndBefore = "End year can't be before the start year";
const mSpeciesName = 'Keep each species name to 100 characters or fewer';
const mSpeciesCount = 'List 20 species or fewer';
const mDescription = 'Enter a description';
const mAmount = 'Enter an amount greater than 0';
const mUnit = 'Choose a unit';
const mTimes = 'Enter a number from 2 to 99';
const mFuture = "Date can't be in the future";
const mEndDateBefore = "End date can't be before the start date";
const mRangeYears =
    "A date range must stay within one year. Log each year's part separately.";
const mHours = 'Enter hours greater than 0';
const mHoursMax = 'Use 10,000 or less';
const mCost = 'Enter a cost of 0 or more';
const mDescribe = 'Describe the work';
const mOverTotal = "More than this property's 1,250 total acres";

void useScreen(
  WidgetTester tester, {
  double width = 540,
  double height = 1400,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

String short(String text) =>
    text.length > 20 ? '${text.substring(0, 20)}… (${text.length})' : text;

Future<void> typeInto(
  WidgetTester tester,
  String label,
  String text, {
  int index = 0,
}) async {
  final target = field(label).at(index);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.enterText(target, text);
  await tester.pumpAndSettle();
}

String? errorOf(WidgetTester tester, String label, {int index = 0}) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: field(label).at(index),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;

/// Types each (label, bad value, message): the message must show under
/// that field at once, and [valid] (by label) must clear it.
Future<void> expectRows(
  WidgetTester tester,
  List<(String, String, String)> rows, {
  required Map<String, String> valid,
}) async {
  for (final (label, bad, message) in rows) {
    final reason = '$label "${short(bad)}"';
    await typeInto(tester, label, bad);
    expect(errorOf(tester, label), message, reason: reason);
    expect(
      find.descendant(of: field(label), matching: find.text(message)),
      findsOneWidget,
      reason: '$reason: under its field',
    );
    await typeInto(tester, label, valid[label]!);
    expect(errorOf(tester, label), isNull, reason: '$reason, then valid');
  }
}

String? dropdownError<T>(WidgetTester tester, String label) => tester
    .state<FormFieldState<T>>(
      find.widgetWithText(DropdownButtonFormField<T>, label),
    )
    .errorText;

Finder saveButton() => find.widgetWithText(FilledButton, 'Save');
Finder nextButton() => find.widgetWithText(FilledButton, 'Next');

bool hasFocus(WidgetTester tester, String label, {int index = 0}) => tester
    .widget<EditableText>(
      find.descendant(
        of: field(label).at(index),
        matching: find.byType(EditableText),
      ),
    )
    .focusNode
    .hasFocus;

/// Whether [finder]'s top is on the [height]-dp screen.
void expectOnScreen(WidgetTester tester, Finder finder, double height) {
  final top = tester.getTopLeft(finder).dy;
  expect(top, inInclusiveRange(0, height - 40));
}

Future<TestApp> openAddProperty(WidgetTester tester) async {
  final app = TestApp();
  await app.pump(tester);
  await tapVisible(tester, find.widgetWithText(FilledButton, 'Add property'));
  return app;
}

Future<(TestApp, Property)> openEditProperty(
  WidgetTester tester,
  PropertyFields fields, {
  List<String> owners = const [],
  List<String> accountNumbers = const [],
}) async {
  final app = TestApp();
  // S03-21 AC4: stored below the repository's checks, as a property saved
  // before a rule existed may be. Owners and accounts are rows since
  // S03-29.
  final property = await app.seedProperty(
    fields,
    owners: owners,
    accountNumbers: accountNumbers,
  );
  await app.setLastProperty(property.id);
  await app.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  return (app, property);
}

Future<(TestApp, Property)> openPropertyStep(
  WidgetTester tester, {
  PropertyFields fields = const PropertyFields(
    name: 'Home Ranch',
    totalAcres: 1250,
  ),
  PlanVersionsCompanion draft = const PlanVersionsCompanion(),
}) async {
  final app = TestApp();
  // S03-21 AC4: stored below the repository's checks, as a property saved
  // before a rule existed may be.
  final property = await app.seedProperty(fields);
  await app.setLastProperty(property.id);
  final created = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    created.id,
    draft.copyWith(importStep: const Value(2)),
  );
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
  return (app, property);
}

Future<(TestApp, PlanVersion)> openPracticeEditor(WidgetTester tester) async {
  final app = TestApp();
  final property = await app.addProperty('Home Ranch', totalAcres: 1250);
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(
      startYear: Value(2026),
      activities: Value([Activity.habitatControl]),
      importStep: Value(4),
    ),
  );
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  await tapVisible(tester, find.text('Add custom practice'));
  expect(appBarText('Add practice'), findsOneWidget);
  return (app, draft);
}

Future<void> chooseInDropdown<T>(
  WidgetTester tester,
  String label,
  String item,
) async {
  await tapVisible(
    tester,
    find.widgetWithText(DropdownButtonFormField<T>, label),
  );
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

/// "Log work" for "Brush management" (acres; limited to [years] when
/// given) in a plan from [startYear], on a property with 1,250 total acres;
/// or for unplanned habitat work.
Future<TestApp> openLogForm(
  WidgetTester tester, {
  bool unplanned = false,
  int startYear = 2026,
  List<int> years = const [],
}) async {
  final (app, property, _) = await appWithPlan([
    practiceFields(
      'Brush management',
      Activity.habitatControl,
      target: 60,
      years: years,
    ),
  ], startYear: startYear);
  await app.properties.update(
    property.id,
    PropertyFields.of(property).copyWith(totalAcres: 1250.0),
  );
  await app.pump(tester);
  await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
  await tester.pumpAndSettle();
  if (unplanned) {
    await tapVisible(tester, find.text("Work that isn't in the plan"));
    await tapVisible(tester, find.text(Activity.habitatControl.label).last);
  } else {
    await tapVisible(tester, find.text('Brush management'));
  }
  expect(appBarText('Log work'), findsOneWidget);
  return app;
}

Finder dateField(String label) => find.byKey(ValueKey('date-$label'));

String? dateError(WidgetTester tester, String label) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: dateField(label),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;

Finder inDialog(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);

/// Picks [day] in the picker opened from [label], [months] months away
/// from the month it opens on.
Future<void> pickDay(
  WidgetTester tester,
  String label,
  int day, {
  int months = 0,
}) async {
  await tapVisible(tester, dateField(label));
  for (var i = 0; i < months.abs(); i++) {
    await tester.tap(
      inDialog(find.byTooltip(months < 0 ? 'Previous month' : 'Next month')),
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(inDialog(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(inDialog(find.text('OK')));
  await tester.pumpAndSettle();
}

void main() {
  group(
    'QA S02-7 AC1 AC5: every table row on its screen, as the user types',
    () {
      testWidgets('QA S02-7: the property form', (tester) async {
        useScreen(tester);
        final app = await openAddProperty(tester);
        await typeInto(tester, 'Name', 'x');
        await expectRows(
          tester,
          [
            ('Name', '', mName),
            ('Name', '   ', mName),
            ('Name', 'n' * 101, m100),
            ('Total acres', 'abc', mNumber),
            ('Total acres', '0', mNumber),
            ('Total acres', '-5', mNumber),
            ('Total acres', '+5', mNumber),
            ('Total acres', '1e3', mNumber),
            ('Total acres', '1.2.3', mNumber),
            ('Total acres', '0x10', mNumber),
            ('Total acres', '1.005', mDecimals),
            ('Total acres', '10,000,000.01', mMax),
            ('Wildlife acres', 'abc', mNumber),
            ('Wildlife acres', '0', mNumber),
            ('Wildlife acres', '12.345', mDecimals),
            ('Wildlife acres', '10,000,001', mMax),
          ],
          valid: {
            'Name': 'n' * 100,
            'Total acres': '10,000,000',
            'Wildlife acres': '9,999,999.99',
          },
        );
        // Wildlife acres over the total, and back.
        await typeInto(tester, 'Total acres', '1,250');
        await typeInto(tester, 'Wildlife acres', '1,250.01');
        expect(errorOf(tester, 'Wildlife acres'), mWildlife);
        await typeInto(tester, 'Wildlife acres', '1,250');
        expect(errorOf(tester, 'Wildlife acres'), isNull);

        // Account number rows.
        for (var i = 0; i < 2; i++) {
          await tapVisible(tester, find.text('Add account number'));
        }
        await typeInto(tester, 'Account number', 'R12345');
        for (final (bad, message) in [
          ('A' * 31, m30),
          ('R12345#', mAccountChars),
          ('R-12_3', mAccountChars),
          ('Ñ-1', mAccountChars),
          ('r 12345', mAccountRepeat),
          ('  R1 2345 ', mAccountRepeat),
        ]) {
          await typeInto(tester, 'Account number', bad, index: 1);
          expect(errorOf(tester, 'Account number', index: 1), message);
          expect(errorOf(tester, 'Account number'), isNull);
        }
        await typeInto(tester, 'Account number', 'A' * 30, index: 1);
        expect(errorOf(tester, 'Account number', index: 1), isNull);

        // Owner rows.
        for (var i = 0; i < 2; i++) {
          await tapVisible(tester, find.text('Add owner'));
        }
        await typeInto(tester, 'Name', 'Jane Doe', index: 1);
        for (final (bad, message) in [
          ('o' * 101, m100),
          ('jane doe', mOwnerRepeat),
          ('  JANE   DOE ', mOwnerRepeat),
        ]) {
          await typeInto(tester, 'Name', bad, index: 2);
          expect(errorOf(tester, 'Name', index: 2), message);
        }
        await typeInto(tester, 'Name', 'o' * 100, index: 2);
        expect(errorOf(tester, 'Name', index: 2), isNull);
        // A blank row in each list is dropped on save.
        await tapVisible(tester, find.text('Add owner'));
        await tapVisible(tester, find.text('Add account number'));

        await tapVisible(tester, saveButton());
        final saved = (await app.properties.getAll()).single;
        expect(saved.name, 'n' * 100);
        expect(saved.totalAcres, 1250);
        expect(saved.wildlifeAcres, 1250);
        expect(saved.accountNumbers, ['R12345', 'A' * 30]);
        expect(saved.owners, ['Jane Doe', 'o' * 100]);
      });

      testWidgets('QA S02-7: the property step', (tester) async {
        useScreen(tester, height: 1600);
        final (app, property) = await openPropertyStep(tester);
        await expectRows(
          tester,
          [
            ('Total acres', 'abc', mNumber),
            ('Total acres', '0', mNumber),
            ('Total acres', '1.005', mDecimals),
            ('Total acres', '10,000,000.01', mMax),
            ('Wildlife acres', '-1', mNumber),
            ('Wildlife acres', '0.001', mDecimals),
            ('Wildlife acres', '10,000,000.01', mMax),
            ('Wildlife acres', '1,250.01', mWildlife),
            ('Plan start year', '1989', mStartRange),
            ('Plan start year', '2028', mStartRange),
            ('Plan start year', '26', mStartRange),
            ('Plan start year', '+2026', mStartRange),
            ('Plan start year', '02026', mStartRange),
            ('Plan start year', '２０２６', mStartRange),
            ('Plan start year', '2026.0', mStartRange),
            ('Target species', 'x' * 101, mSpeciesName),
            (
              'Target species',
              [for (var i = 1; i <= 21; i++) 'Species $i'].join(', '),
              mSpeciesCount,
            ),
            ('Prepared by', 'p' * 101, m100),
          ],
          valid: {
            'Total acres': '1,250',
            'Wildlife acres': '1,250',
            'Plan start year': ' 2026 ',
            'Target species': [for (var i = 1; i <= 20; i++) 'Species $i']
                .join(', '),
            'Prepared by': 'p' * 100,
          },
        );
        await typeInto(tester, 'Plan start year', '1990');
        expect(errorOf(tester, 'Plan start year'), isNull);
        await typeInto(tester, 'Plan start year', '2027');
        expect(errorOf(tester, 'Plan start year'), isNull);
        await typeInto(tester, 'Plan start year', '');
        expect(errorOf(tester, 'Plan start year'), mStart);
        await typeInto(tester, 'Plan start year', '2026');

        // The end year, with "Ongoing plan" off.
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        await expectRows(
          tester,
          [
            ('Plan end year', '2101', mEndRange),
            ('Plan end year', '1989', mEndRange),
            ('Plan end year', '20300', mEndRange),
            ('Plan end year', '2025', mEndBefore),
          ],
          valid: {'Plan end year': '2100'},
        );
        await typeInto(tester, 'Plan end year', '2028');
        await typeInto(tester, 'Plan end year', '');
        expect(errorOf(tester, 'Plan end year'), mEnd);
        await typeInto(tester, 'Plan end year', '2026');
        expect(errorOf(tester, 'Plan end year'), isNull);

        // Repeated species are dropped on Next, keeping the first.
        await typeInto(tester, 'Target species', 'Deer, deer, Quail, DEER');
        await tapVisible(tester, nextButton());
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final draft = (await app.draftOf(property.id))!;
        expect(draft.targetSpecies, ['Deer', 'Quail']);
        expect(draft.startYear, 2026);
        expect(draft.endYear, 2026);
        expect(draft.preparer, 'p' * 100);
      });

      testWidgets('QA S02-7: the practice editor', (tester) async {
        useScreen(tester);
        final (app, draft) = await openPracticeEditor(tester);
        await typeInto(tester, 'Description', 'x');
        await expectRows(
          tester,
          [
            ('Description', '', mDescription),
            ('Description', '  ', mDescription),
            ('Description', 'd' * 201, m200),
            ('Target amount', 'abc', mAmount),
            ('Target amount', '0', mAmount),
            ('Target amount', '-2', mAmount),
            ('Target amount', '1.005', mDecimals),
            ('Target amount', '10,000,000.01', mMax),
            ('Area or location', 'l' * 201, m200),
          ],
          valid: {
            'Description': 'd' * 200,
            'Target amount': '10,000,000',
            'Area or location': 'l' * 200,
          },
        );
        await typeInto(tester, 'Target amount', '');
        expect(errorOf(tester, 'Target amount'), isNull);

        // "Times a year", with "Set number of times".
        await chooseInDropdown<FrequencyKind>(
          tester,
          'Frequency',
          'Set number of times',
        );
        expect(errorOf(tester, 'Times a year'), isNull, reason: 'untouched');
        await expectRows(
          tester,
          [
            ('Times a year', '1', mTimes),
            ('Times a year', '100', mTimes),
            ('Times a year', 'abc', mTimes),
            ('Times a year', '+5', mTimes),
            ('Times a year', '2.5', mTimes),
            ('Times a year', '0', mTimes),
          ],
          valid: {'Times a year': '99'},
        );
        await typeInto(tester, 'Times a year', '');
        expect(errorOf(tester, 'Times a year'), mTimes);
        await typeInto(tester, 'Times a year', '2');

        // Unit is required: shown on Save, cleared by choosing one.
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), isNull);
        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), mUnit);
        expect(await app.plans.getPractices(draft.id), isEmpty);
        await chooseInDropdown<PracticeUnit>(tester, 'Unit', 'acres');
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), isNull);

        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        final saved = (await app.plans.getPractices(draft.id)).single;
        expect(saved.description, 'd' * 200);
        expect(saved.location, 'l' * 200);
        expect(saved.targetAmount, isNull);
        expect(saved.frequencyCount, 2);
      });

      testWidgets('QA S02-7: "Log work" for a planned practice', (
        tester,
      ) async {
        useScreen(tester);
        final app = await openLogForm(tester);
        await typeANumber(tester);
        await expectRows(
          tester,
          [
            ('Acres', 'abc', mAmount),
            ('Acres', '0', mAmount),
            ('Acres', '1.005', mDecimals),
            ('Acres', '10,000,000.01', mMax),
            ('Hours worked', 'abc', mHours),
            ('Hours worked', '0', mHours),
            ('Hours worked', '-1', mHours),
            ('Hours worked', '1.005', mDecimals),
            ('Hours worked', '10,000.01', mHoursMax),
            ('Cost', '-0.01', mCost),
            ('Cost', 'abc', mCost),
            ('Cost', '-0', mCost),
            ('Cost', '1.005', mDecimals),
            ('Cost', '10,000,000.01', mMax),
            ('Who did it', 'p' * 101, m100),
            ('Notes', 'n' * 2001, m2000),
          ],
          valid: {
            'Acres': '10,000,000',
            'Hours worked': '10,000',
            'Cost': '0',
            'Who did it': 'p' * 100,
            'Notes': 'n' * 2000,
          },
        );
        await tapVisible(tester, saveButton());
        final saved = (await app.db.select(app.db.logEntries).get()).single;
        expect(saved.amount, 10000000);
        expect(saved.hours, 10000);
        expect(saved.costCents, 0);
        expect(saved.performedBy, 'p' * 100);
        expect(saved.notes, 'n' * 2000);
      });

      testWidgets('QA S02-7: "Log work" for unplanned work', (tester) async {
        useScreen(tester);
        final app = await openLogForm(tester, unplanned: true);
        await typeInto(tester, 'What was done', 'x');
        await expectRows(
          tester,
          [
            ('What was done', '', mDescribe),
            ('What was done', '   ', mDescribe),
            ('What was done', 'w' * 201, m200),
          ],
          valid: {'What was done': 'w' * 200},
        );
        // Unit is required with an amount.
        await typeInto(tester, 'Amount', '5');
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), mUnit);
        await chooseInDropdown<PracticeUnit>(tester, 'Unit', 'acres');
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), isNull);
        await tapVisible(tester, saveButton());
        final saved = (await app.db.select(app.db.logEntries).get()).single;
        expect(saved.description, 'w' * 200);
        expect(saved.unit, PracticeUnit.acres);
      });

      testWidgets(
        'QA S02-7: "Log work" dates: the future, a year the practice isn\'t in, and an end before the start',
        (tester) async {
          useScreen(tester);
          final app = await openLogForm(tester, startYear: 2025, years: [2026]);

          // The future: the form opens on today, Nov 28, and the picker stops
          // at today, so the clock moves back a day while the form is open.
          app.now = DateTime.utc(2026, 11, 27, 15);
          await tester.tap(saveButton());
          await tester.pumpAndSettle();
          expect(dateError(tester, 'Date'), mFuture);
          expect(await app.db.select(app.db.logEntries).get(), isEmpty);
          app.now = DateTime.utc(2026, 11, 28, 15);
          await pickDay(tester, 'Date', 28);
          expect(dateError(tester, 'Date'), isNull);

          // A year the practice isn't in: since S02-19 AC17 (NFR-15) it is
          // advice under the date, shown as soon as it is picked, and not an
          // error.
          await pickDay(tester, 'Date', 15, months: -11);
          expect(dateError(tester, 'Date'), isNull);
          expect(
            find.byKey(const ValueKey('plan-year-advice')),
            findsOneWidget,
          );
          await pickDay(tester, 'Date', 28, months: 11);
          expect(dateError(tester, 'Date'), isNull);
          expect(find.byKey(const ValueKey('plan-year-advice')), findsNothing);

          // A range: an end before the start, then a valid range in January.
          await tapVisible(
            tester,
            find.byKey(const ValueKey('date-range-toggle')),
          );
          await pickDay(tester, 'End date', 27);
          expect(dateError(tester, 'End date'), mEndDateBefore);
          await pickDay(tester, 'End date', 28);
          expect(dateError(tester, 'End date'), isNull);
          await pickDay(tester, 'Start date', 1, months: -10);
          expect(dateError(tester, 'Start date'), isNull);
          expect(dateError(tester, 'End date'), isNull);
          await pickDay(tester, 'End date', 2, months: -10);
          expect(dateError(tester, 'End date'), isNull);
          await tapVisible(tester, saveButton());
          final saved = (await app.db.select(app.db.logEntries).get()).single;
          expect(saved.startDate, DateTime.utc(2026, 1, 1));
          expect(saved.endDate, DateTime.utc(2026, 1, 2));
        },
      );

      testWidgets(
        'QA S02-7 AC6: a range across the year end shows its message on End date as soon as Start date moves into the year before',
        (tester) async {
          useScreen(tester);
          await openLogForm(tester, startYear: 2025);
          await tapVisible(
            tester,
            find.byKey(const ValueKey('date-range-toggle')),
          );
          expect(dateError(tester, 'End date'), isNull);
          await pickDay(tester, 'Start date', 30, months: -11);
          expect(dateError(tester, 'End date'), mRangeYears);
          await pickDay(tester, 'End date', 31, months: -11);
          expect(dateError(tester, 'End date'), isNull);
        },
      );
    },
  );

  group('QA S02-7 AC5: untouched fields stay quiet', () {
    testWidgets(
      'QA S02-7 AC5: a Sprint 1 property that breaks the new rules opens with no errors; Save shows them all, reveals Name\'s row first and saves nothing',
      (tester) async {
        useScreen(tester, width: 400, height: 700);
        final (app, property) = await openEditProperty(
          tester,
          PropertyFields(name: 'N' * 101, totalAcres: 800, wildlifeAcres: 900),
          accountNumbers: const ['R12345#', 'R12345'],
          owners: const ['Jane Doe', 'jane doe'],
        );
        expect(appBarText('Edit property'), findsOneWidget);
        for (final label in ['Name', 'Total acres', 'Wildlife acres']) {
          expect(errorOf(tester, label), isNull, reason: label);
        }
        expect(errorOf(tester, 'Account number'), isNull);
        expect(errorOf(tester, 'Name', index: 2), isNull);

        // Editing an unrelated field doesn't wake the others.
        await typeInto(tester, 'Name', 'Jane Doe ', index: 1);
        expect(errorOf(tester, 'Name'), isNull);
        expect(errorOf(tester, 'Account number'), isNull);

        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        expect(errorOf(tester, 'Name'), m100);
        expect(errorOf(tester, 'Wildlife acres'), mWildlife);
        expect(errorOf(tester, 'Account number'), mAccountChars);
        expect(errorOf(tester, 'Name', index: 2), mOwnerRepeat);
        expectOnScreen(tester, field('Name').first, 700);
        expect(hasFocus(tester, 'Name'), isTrue);
        expect(tester.widget<FilledButton>(saveButton()).onPressed, isNotNull);
        final stored = (await app.properties.getById(property.id))!;
        expect(stored.name, 'N' * 101);
        expect(stored.owners, ['Jane Doe', 'jane doe']);
      },
    );

    testWidgets(
      'QA S02-7 AC5 D02-6: with "Ongoing plan" off and the end year still empty, typing the start year leaves the untouched end year quiet',
      (tester) async {
        useScreen(tester, height: 1600);
        await openPropertyStep(tester);
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        expect(errorOf(tester, 'Plan end year'), isNull);
        await typeInto(tester, 'Plan start year', '2026');
        // Today "Enter the plan's end year" shows under the end year, which
        // the user hasn't reached yet.
        expect(errorOf(tester, 'Plan end year'), isNull);
      },
    );

    testWidgets(
      'QA S02-7 AC6: with "Ongoing plan" back on, a hidden invalid end year is not checked, and Next stores an ongoing plan',
      (tester) async {
        useScreen(tester, height: 1600);
        final (app, property) = await openPropertyStep(tester);
        await typeInto(tester, 'Plan start year', '2026');
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        await typeInto(tester, 'Plan end year', '2101');
        expect(errorOf(tester, 'Plan end year'), mEndRange);
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        await tapVisible(tester, nextButton());
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect((await app.draftOf(property.id))!.endYear, isNull);
      },
    );

    testWidgets(
      'QA S02-7 AC6: on the property step, Wildlife acres is checked again when Total acres changes, both ways',
      (tester) async {
        useScreen(tester, height: 1600);
        await openPropertyStep(tester);
        await typeInto(tester, 'Wildlife acres', '1,000');
        expect(errorOf(tester, 'Wildlife acres'), isNull);
        await typeInto(tester, 'Total acres', '999.99');
        expect(errorOf(tester, 'Wildlife acres'), mWildlife);
        await typeInto(tester, 'Total acres', '1,000');
        expect(errorOf(tester, 'Wildlife acres'), isNull);
        // An invalid total gives its own error; wildlife acres is not
        // compared with it.
        await typeInto(tester, 'Total acres', '900');
        expect(errorOf(tester, 'Wildlife acres'), mWildlife);
        await typeInto(tester, 'Total acres', 'abc');
        expect(errorOf(tester, 'Total acres'), mNumber);
        expect(errorOf(tester, 'Wildlife acres'), isNull);
      },
    );
  });

  group('QA S02-7 AC7: Save and Next reveal and focus the first error', () {
    testWidgets(
      'QA S02-7 AC7: Next on the property step, scrolled to "Prepared by", brings Total acres (the first error) into view, focused; Next stays enabled',
      (tester) async {
        useScreen(tester, width: 360, height: 520);
        final (app, property) = await openPropertyStep(tester);
        await typeInto(tester, 'Total acres', 'abc');
        await typeInto(tester, 'Prepared by', 'p' * 101);
        await tester.drag(
          find
              .ancestor(
                of: field('Prepared by'),
                matching: find.byType(Scrollable),
              )
              .first,
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(field('Total acres')).dy, lessThan(0));
        await tester.tap(nextButton());
        await tester.pumpAndSettle();
        expect(errorOf(tester, 'Total acres'), mNumber);
        expect(errorOf(tester, 'Plan start year'), mStart);
        expect(errorOf(tester, 'Prepared by'), m100);
        expectOnScreen(tester, field('Total acres'), 520);
        expect(hasFocus(tester, 'Total acres'), isTrue);
        expect(hasFocus(tester, 'Prepared by'), isFalse);
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNotNull);
        final draft = (await app.draftOf(property.id))!;
        expect(draft.importStep, 2);
        expect(draft.preparer, isNull);
      },
    );

    testWidgets(
      'QA S02-7 AC7: Save in the practice editor, scrolled to the bottom, brings Description into view, focused; with Description valid, the Unit dropdown comes into view',
      (tester) async {
        useScreen(tester, width: 400, height: 700);
        final (app, draft) = await openPracticeEditor(tester);
        await chooseInDropdown<FrequencyKind>(
          tester,
          'Frequency',
          'Set number of times',
        );
        await typeInto(tester, 'Times a year', '1');
        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        expect(errorOf(tester, 'Description'), mDescription);
        expect(errorOf(tester, 'Times a year'), mTimes);
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), mUnit);
        expectOnScreen(tester, field('Description'), 700);
        expect(hasFocus(tester, 'Description'), isTrue);

        await typeInto(tester, 'Description', 'Brush management');
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        expectOnScreen(
          tester,
          find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit'),
          700,
        );
        expect(tester.widget<FilledButton>(saveButton()).onPressed, isNotNull);
        expect(await app.plans.getPractices(draft.id), isEmpty);
      },
    );

    testWidgets(
      'QA S02-7 AC7: Save on unplanned "Log work", scrolled to Notes, brings "What was done" into view, focused, and saves nothing',
      (tester) async {
        useScreen(tester, width: 400, height: 700);
        final app = await openLogForm(tester, unplanned: true);
        await typeInto(tester, 'Notes', 'n' * 2001);
        await typeInto(tester, 'Amount', '5');
        await typeInto(tester, 'Notes', 'n' * 2001);
        expect(tester.getTopLeft(field('What was done')).dy, lessThan(0));
        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        expect(errorOf(tester, 'What was done'), mDescribe);
        expect(errorOf(tester, 'Notes'), m2000);
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), mUnit);
        expectOnScreen(tester, field('What was done'), 700);
        expect(hasFocus(tester, 'What was done'), isTrue);
        expect(hasFocus(tester, 'Notes'), isFalse);
        expect(tester.widget<FilledButton>(saveButton()).onPressed, isNotNull);
        expect(await app.db.select(app.db.logEntries).get(), isEmpty);
      },
    );

    testWidgets(
      'QA S02-7 AC7: Save on planned "Log work" with only Hours wrong brings Hours into view, focused',
      (tester) async {
        useScreen(tester, width: 400, height: 700);
        final app = await openLogForm(tester);
        await typeInto(tester, 'Hours worked', '0');
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
        await tester.pumpAndSettle();
        await typeInto(tester, 'Notes', 'fine');
        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        expect(errorOf(tester, 'Hours worked'), mHours);
        expectOnScreen(tester, field('Hours worked'), 700);
        expect(hasFocus(tester, 'Hours worked'), isTrue);
        expect(await app.db.select(app.db.logEntries).get(), isEmpty);
      },
    );
  });

  group('QA S02-7 AC2: characters are counted as the user sees them, on the screens', () {
    testWidgets(
      'QA S02-7 AC2: emoji (single, ZWJ families, flags, skin tones) and accents written two ways count once each, and are saved whole',
      (tester) async {
        useScreen(tester);
        final app = await openAddProperty(tester);
        const deer = '\u{1F98C}';
        const family = '\u{1F468}‍\u{1F469}‍\u{1F467}';
        const flag = '\u{1F1FA}\u{1F1F8}';
        const thumb = '\u{1F44D}\u{1F3FD}';
        const eAcute = 'é';
        for (final (unit, label) in [
          (deer, 'deer'),
          (family, 'family'),
          (flag, 'flag'),
          (thumb, 'skin tone'),
          (eAcute, 'combining accent'),
        ]) {
          await typeInto(tester, 'Name', unit * 101);
          expect(errorOf(tester, 'Name'), m100, reason: '101 $label');
          await typeInto(tester, 'Name', unit * 100);
          expect(errorOf(tester, 'Name'), isNull, reason: '100 $label');
        }
        // Surrounding spaces don't count.
        await typeInto(tester, 'Name', '  ${'a' * 100}  ');
        expect(errorOf(tester, 'Name'), isNull);
        await typeInto(tester, 'Name', 'Élan Ranch $family');
        await tapVisible(tester, find.text('Add owner'));
        await typeInto(tester, 'Name', family * 100, index: 1);
        expect(errorOf(tester, 'Name', index: 1), isNull);
        await tapVisible(tester, find.text('Add owner'));
        await typeInto(tester, 'Name', 'Élan Doe', index: 2);
        expect(errorOf(tester, 'Name', index: 2), isNull);
        await tapVisible(tester, saveButton());
        final saved = (await app.properties.getAll()).single;
        expect(saved.name, 'Élan Ranch $family');
        expect(saved.owners, [family * 100, 'Élan Doe']);
      },
    );

    testWidgets(
      'QA S02-7 AC2: in the practice editor and "Log work", 200 and 2,000 emoji are allowed and one more is not',
      (tester) async {
        useScreen(tester);
        final (_, _) = await openPracticeEditor(tester);
        const flag = '\u{1F1FA}\u{1F1F8}';
        await typeInto(tester, 'Description', flag * 201);
        expect(errorOf(tester, 'Description'), m200);
        await typeInto(tester, 'Description', flag * 200);
        expect(errorOf(tester, 'Description'), isNull);
        await typeInto(tester, 'Area or location', 'é' * 201);
        expect(errorOf(tester, 'Area or location'), m200);
        await typeInto(tester, 'Area or location', 'é' * 200);
        expect(errorOf(tester, 'Area or location'), isNull);
        await tester.pumpWidget(const SizedBox());

        final app = await openLogForm(tester);
        const thumb = '\u{1F44D}\u{1F3FD}';
        await typeInto(tester, 'Notes', thumb * 2001);
        expect(errorOf(tester, 'Notes'), m2000);
        await typeInto(tester, 'Notes', thumb * 2000);
        expect(errorOf(tester, 'Notes'), isNull);
        await typeInto(tester, 'Who did it', '\u{1F98C}' * 101);
        expect(errorOf(tester, 'Who did it'), m100);
        await typeInto(tester, 'Who did it', '\u{1F98C}' * 100);
        await tapVisible(tester, saveButton());
        final saved = (await app.db.select(app.db.logEntries).get()).single;
        expect(saved.notes, thumb * 2000);
        expect(saved.performedBy, '\u{1F98C}' * 100);
      },
    );

    testWidgets(
      'QA S02-7 AC2: on the property step, species names and "Prepared by" count emoji once',
      (tester) async {
        useScreen(tester, height: 1600);
        final (app, property) = await openPropertyStep(tester);
        await typeInto(tester, 'Plan start year', '2026');
        await typeInto(tester, 'Target species', '\u{1F98C}' * 101);
        expect(errorOf(tester, 'Target species'), mSpeciesName);
        await typeInto(tester, 'Target species', '${'\u{1F98C}' * 100}, Quail');
        expect(errorOf(tester, 'Target species'), isNull);
        await typeInto(tester, 'Prepared by', 'é' * 101);
        expect(errorOf(tester, 'Prepared by'), m100);
        await typeInto(tester, 'Prepared by', 'é' * 100);
        await tapVisible(tester, nextButton());
        final draft = (await app.draftOf(property.id))!;
        expect(draft.targetSpecies, ['\u{1F98C}' * 100, 'Quail']);
        expect(draft.preparer, 'é' * 100);
      },
    );
  });

  testWidgets(
    'QA S02-7 AC9: the acreage warning follows the unit and the amount, sits under its field in the caution style, and never blocks',
    (tester) async {
      useScreen(tester);
      final (app, draft) = await openPracticeEditor(tester);
      await typeInto(tester, 'Description', 'Brush management');
      await typeInto(tester, 'Target amount', '1,250.01');
      expect(find.text(mOverTotal), findsNothing, reason: 'no unit yet');
      await chooseInDropdown<PracticeUnit>(tester, 'Unit', 'acres');
      final warning = find.text(mOverTotal);
      expect(warning, findsOneWidget);
      expect(
        find.descendant(of: field('Target amount'), matching: warning),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(FieldWarning),
          matching: find.byIcon(Icons.info),
        ),
        findsOneWidget,
      );
      final scheme = Theme.of(tester.element(warning)).colorScheme;
      final color = tester
          .renderObject<RenderParagraph>(warning)
          .text
          .style
          ?.color;
      expect(color, scheme.onTertiaryContainer);
      expect(color, isNot(scheme.error));
      await typeInto(tester, 'Target amount', '1,250');
      expect(find.text(mOverTotal), findsNothing, reason: 'equal is fine');
      await typeInto(tester, 'Target amount', '2,000');
      // An error replaces the warning.
      await typeInto(tester, 'Target amount', '2,000.001');
      expect(errorOf(tester, 'Target amount'), mDecimals);
      await typeInto(tester, 'Target amount', '2,000');
      await tester.tap(saveButton());
      await tester.pumpAndSettle();
      expect(
        (await app.plans.getPractices(draft.id)).single.targetAmount,
        2000,
      );
    },
  );

  testWidgets(
    'QA S02-7: the Frequency dropdown on a 320 dp screen with text at 2x: every choice shows in full in the menu and in the field, with no overflow, and stays tappable',
    (tester) async {
      useScreen(tester, width: 320, height: 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openPracticeEditor(tester);
      final frequency = find.widgetWithText(
        DropdownButtonFormField<FrequencyKind>,
        'Frequency',
      );
      final fieldWidth = tester.getSize(frequency).width;
      expect(fieldWidth, lessThanOrEqualTo(320));

      await tapVisible(tester, frequency);
      for (final label in [
        'Once',
        'Set number of times',
        'Weekly',
        'Monthly',
        'Ongoing',
      ]) {
        final item = find.text(label).last;
        expect(item, findsOneWidget, reason: label);
        final paragraph = tester.renderObject<RenderParagraph>(item);
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        final rect = tester.getRect(item);
        expect(rect.left, greaterThanOrEqualTo(0), reason: label);
        expect(rect.right, lessThanOrEqualTo(320), reason: label);
        expect(tester.getSize(item).height, greaterThan(0), reason: label);
      }
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Set number of times').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final shown = find.descendant(
        of: frequency,
        matching: find.text('Set number of times'),
      );
      expect(shown, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(shown);
      expect(paragraph.didExceedMaxLines, isFalse);
      // It wraps inside the field instead of running past it.
      expect(tester.getRect(shown).right, lessThanOrEqualTo(320));
      expect(paragraph.size.width, lessThanOrEqualTo(fieldWidth));
      expect(tester.getSize(frequency).height, greaterThanOrEqualTo(48));
      expect(field('Times a year'), findsOneWidget);
      await tester.ensureVisible(field('Times a year'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final handle = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    },
  );

  testWidgets(
    'QA S02-7 AC9: on unplanned "Log work" the warning follows the chosen unit: acres warn, hours don\'t',
    (tester) async {
      useScreen(tester);
      final app = await openLogForm(tester, unplanned: true);
      await typeInto(tester, 'What was done', 'Cleared brush');
      await typeInto(tester, 'Amount', '2,000');
      expect(find.text(mOverTotal), findsNothing, reason: 'no unit yet');
      await chooseInDropdown<PracticeUnit>(tester, 'Unit', 'hours');
      expect(find.text(mOverTotal), findsNothing);
      await chooseInDropdown<PracticeUnit>(tester, 'Unit', 'acres');
      expect(find.text(mOverTotal), findsOneWidget);
      expect(errorOf(tester, 'Amount'), isNull);
      await tapVisible(tester, saveButton());
      final saved = (await app.db.select(app.db.logEntries).get()).single;
      expect(saved.amount, 2000);
      expect(saved.unit, PracticeUnit.acres);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-7 AC10: many errors at once, wrapped at 320 dp, with the warning, on the form, the step and unplanned "Log work" pass the contrast guideline (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        useScreen(tester, width: 320, height: 1600);
        Future<void> check(String screen) async {
          final handle = tester.ensureSemantics();
          try {
            await expectLater(
              tester,
              meetsGuideline(textContrastGuideline),
              reason: screen,
            );
          } finally {
            handle.dispose();
          }
          expect(tester.takeException(), isNull, reason: screen);
        }

        await openEditProperty(
          tester,
          const PropertyFields(name: 'Home Ranch'),
          accountNumbers: const ['R12345#'],
          owners: const ['Jane Doe', 'jane doe'],
        );
        await typeInto(tester, 'Name', '');
        await typeInto(tester, 'Total acres', '1.005');
        await tester.tap(saveButton());
        await tester.pumpAndSettle();
        expect(errorOf(tester, 'Account number'), mAccountChars);
        await tester.ensureVisible(field('Account number'));
        await tester.pumpAndSettle();
        await check('Property form');
        await tester.pumpWidget(const SizedBox());

        await openPropertyStep(tester);
        await typeInto(tester, 'Plan start year', '1989');
        await typeInto(tester, 'Target species', 'x' * 101);
        await typeInto(tester, 'Wildlife acres', '1,250.01');
        await check('Property step');
        await tester.pumpWidget(const SizedBox());

        await openLogForm(tester, unplanned: true);
        await typeInto(tester, 'What was done', 'w' * 201);
        await typeInto(tester, 'Amount', '2,000');
        expect(dropdownError<PracticeUnit>(tester, 'Unit'), mUnit);
        await chooseInDropdown<PracticeUnit>(tester, 'Unit', 'acres');
        await typeInto(tester, 'Cost', '-1');
        expect(find.text(mOverTotal), findsOneWidget);
        await check('Unplanned Log work');
      },
    );
  }
}
