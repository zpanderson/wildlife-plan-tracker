// S02-7 AC5–AC10: fields are checked as the user types, dependent fields
// are checked again, Save and Next reveal the first error, owners can't
// repeat, and acreage over the property's total gets a warning. Also the
// practice editor's dropdowns on a 320 dp screen with large text.
// S08-8 L6 (2026-12-21): plain words in the finders: "Work that isn't in the
// plan" was "Unplanned work".
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';

import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/test_app.dart';

const notNumber = 'Enter a number greater than 0';
const overTotal = "More than this property's 1,250 total acres";

void useScreen(
  WidgetTester tester, {
  double width = 540,
  double height = 1200,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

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

/// The error text shown under the field labeled [label], or null.
String? errorOf(WidgetTester tester, String label, {int index = 0}) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: field(label).at(index),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;

Future<TestApp> openAddProperty(WidgetTester tester) async {
  final app = TestApp();
  await app.pump(tester);
  await tapVisible(tester, find.widgetWithText(FilledButton, 'Add property'));
  return app;
}

/// The wizard's property step for a property with 1,250 total acres.
Future<(TestApp, Property)> openPropertyStep(WidgetTester tester) async {
  final app = TestApp();
  final property = await app.addProperty('Home Ranch', totalAcres: 1250);
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(importStep: Value(2)),
  );
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
  return (app, property);
}

/// The practice editor for a new custom Habitat control practice, for a
/// property with [totalAcres].
Future<(TestApp, PlanVersion)> openPracticeEditor(
  WidgetTester tester, {
  double? totalAcres = 1250,
}) async {
  final app = TestApp();
  final property = await app.addProperty('Home Ranch', totalAcres: totalAcres);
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

/// The "Log work" form for the plan's "Brush management" (acres), for a
/// property with [totalAcres].
Future<TestApp> openLogForm(
  WidgetTester tester, {
  double? totalAcres = 1250,
  bool unplanned = false,
}) async {
  final (app, property, _) = await appWithPlan([
    practiceFields('Brush management', Activity.habitatControl, target: 60),
  ]);
  await app.properties.update(
    property.id,
    PropertyFields.of(property).copyWith(totalAcres: totalAcres),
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

void main() {
  group(
    'S02-7 AC5: errors show as the user types, and untouched fields stay quiet',
    () {
      testWidgets('S02-7 AC5: the property form', (tester) async {
        useScreen(tester);
        await openAddProperty(tester);
        await typeInto(tester, 'Total acres', 'abc');
        expect(errorOf(tester, 'Total acres'), notNumber);
        expect(errorOf(tester, 'Name'), isNull);
        expect(errorOf(tester, 'Wildlife acres'), isNull);
        await typeInto(tester, 'Total acres', '1,250');
        expect(errorOf(tester, 'Total acres'), isNull);
      });

      testWidgets('S02-7 AC5: the property step', (tester) async {
        useScreen(tester);
        await openPropertyStep(tester);
        await typeInto(tester, 'Wildlife acres', 'abc');
        expect(errorOf(tester, 'Wildlife acres'), notNumber);
        expect(errorOf(tester, 'Plan start year'), isNull);
        await typeInto(tester, 'Wildlife acres', '800');
        expect(errorOf(tester, 'Wildlife acres'), isNull);
      });

      testWidgets('S02-7 AC5: the practice editor', (tester) async {
        useScreen(tester);
        await openPracticeEditor(tester);
        await typeInto(tester, 'Target amount', 'abc');
        expect(
          errorOf(tester, 'Target amount'),
          'Enter an amount greater than 0',
        );
        expect(errorOf(tester, 'Description'), isNull);
        await typeInto(tester, 'Target amount', '200');
        expect(errorOf(tester, 'Target amount'), isNull);
      });

      testWidgets('S02-7 AC5: the entry form', (tester) async {
        useScreen(tester);
        await openLogForm(tester);
        await typeANumber(tester);
        await typeInto(tester, 'Hours worked', 'abc');
        expect(errorOf(tester, 'Hours worked'), 'Enter hours greater than 0');
        expect(errorOf(tester, 'Acres'), isNull);
        await typeInto(tester, 'Hours worked', '3.5');
        expect(errorOf(tester, 'Hours worked'), isNull);
      });
    },
  );

  group('S02-7 AC6: a field is checked again when the field it depends on changes', () {
    testWidgets('S02-7 AC6: Wildlife acres when Total acres changes', (
      tester,
    ) async {
      useScreen(tester);
      await openAddProperty(tester);
      await typeInto(tester, 'Total acres', '1,000');
      await typeInto(tester, 'Wildlife acres', '900');
      expect(errorOf(tester, 'Wildlife acres'), isNull);
      await typeInto(tester, 'Total acres', '800');
      expect(
        errorOf(tester, 'Wildlife acres'),
        "Wildlife acres can't be more than total acres",
      );
      await typeInto(tester, 'Total acres', '900');
      expect(errorOf(tester, 'Wildlife acres'), isNull);
    });

    testWidgets(
      'S02-7 AC6: Plan end year when the start year or "Ongoing plan" changes',
      (tester) async {
        useScreen(tester);
        await openPropertyStep(tester);
        await typeInto(tester, 'Plan start year', '2024');
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        await typeInto(tester, 'Plan end year', '2025');
        expect(errorOf(tester, 'Plan end year'), isNull);
        await typeInto(tester, 'Plan start year', '2026');
        expect(
          errorOf(tester, 'Plan end year'),
          "End year can't be before the start year",
        );

        // Ongoing on and off again: the typed end year is checked again.
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        expect(field('Plan end year'), findsNothing);
        await typeInto(tester, 'Plan start year', '2025');
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        expect(errorOf(tester, 'Plan end year'), isNull);
      },
    );

    testWidgets(
      'S02-7 D02-6: typing a start year shows no error under an empty end year the user hasn\'t reached; Next still shows it',
      (tester) async {
        useScreen(tester);
        final (app, property) = await openPropertyStep(tester);
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        expect(errorOf(tester, 'Plan end year'), isNull);

        await typeInto(tester, 'Plan start year', '2026');
        expect(errorOf(tester, 'Plan start year'), isNull);
        expect(errorOf(tester, 'Plan end year'), isNull);

        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        expect(errorOf(tester, 'Plan end year'), "Enter the plan's end year");
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        expect((await app.draftOf(property.id))!.importStep, 2);

        // Once shown, the error stays while the start year changes, and
        // follows it once the end year is typed.
        await typeInto(tester, 'Plan start year', '2025');
        expect(errorOf(tester, 'Plan end year'), "Enter the plan's end year");
        await typeInto(tester, 'Plan end year', '2024');
        expect(
          errorOf(tester, 'Plan end year'),
          "End year can't be before the start year",
        );
        await typeInto(tester, 'Plan start year', '2024');
        expect(errorOf(tester, 'Plan end year'), isNull);
      },
    );

    testWidgets(
      'S02-7 D02-6: an end year typed and cleared is checked again when the start year changes',
      (tester) async {
        useScreen(tester);
        await openPropertyStep(tester);
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        await typeInto(tester, 'Plan end year', '2030');
        await typeInto(tester, 'Plan end year', '');
        expect(errorOf(tester, 'Plan end year'), "Enter the plan's end year");
        await typeInto(tester, 'Plan start year', '2026');
        expect(errorOf(tester, 'Plan end year'), "Enter the plan's end year");
      },
    );

    testWidgets('S02-7 AC6: End date when Date changes', (tester) async {
      useScreen(tester);
      final app = await openLogForm(tester);
      expect(app.now, DateTime.utc(2026, 11, 28, 15));
      await tapVisible(tester, find.byKey(const ValueKey('date-range-toggle')));
      // Start Nov 28 – End Nov 28. Move the start to Nov 27 and the end to
      // Nov 27, then the start to Nov 28: the end is now before it.
      await _pick(tester, 'Start date', 27);
      await _pick(tester, 'End date', 27);
      expect(_dateError(tester, 'End date'), isNull);
      await _pick(tester, 'Start date', 28);
      expect(
        _dateError(tester, 'End date'),
        "End date can't be before the start date",
      );
    });

    testWidgets('S02-7 AC6: Unit when Amount changes, for unplanned work', (
      tester,
    ) async {
      useScreen(tester);
      await openLogForm(tester, unplanned: true);
      Finder unit() =>
          find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit');
      String? unitError() =>
          tester.state<FormFieldState<PracticeUnit>>(unit()).errorText;
      expect(unitError(), isNull);
      await typeInto(tester, 'Amount', '5');
      expect(unitError(), 'Choose a unit');
      await typeInto(tester, 'Amount', '');
      expect(unitError(), isNull);
    });
  });

  group(
    'S02-7 AC7: Save and Next show every error and bring the first into view',
    () {
      testWidgets(
        'S02-7 AC7: on a 400 × 700 screen, the property form scrolled to Owners brings Name into view, focused',
        (tester) async {
          useScreen(tester, width: 400, height: 700);
          final app = await openAddProperty(tester);
          await typeInto(tester, 'Total acres', '0');
          for (var i = 1; i <= 3; i++) {
            await tapVisible(tester, find.text('Add account number'));
            await tester.enterText(field('Account number').last, 'R-$i');
            await tapVisible(tester, find.text('Add owner'));
            await tester.enterText(field('Name').last, 'Owner $i');
          }
          await tester.ensureVisible(field('Name').last);
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(field('Name').first).dy, lessThan(0));

          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();

          expect(errorOf(tester, 'Name'), 'Enter a name');
          expect(errorOf(tester, 'Total acres'), notNumber);
          final nameTop = tester.getTopLeft(field('Name').first).dy;
          expect(nameTop, greaterThanOrEqualTo(0));
          expect(nameTop, lessThan(700));
          final editable = tester.widget<EditableText>(
            find.descendant(
              of: field('Name').first,
              matching: find.byType(EditableText),
            ),
          );
          expect(editable.focusNode.hasFocus, isTrue);
          expect(await app.properties.getAll(), isEmpty);
          final save = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Save'),
          );
          expect(save.onPressed, isNotNull);
        },
      );

      testWidgets(
        'S02-7 AC7: Next on the property step shows every error and saves nothing',
        (tester) async {
          useScreen(tester, width: 400, height: 700);
          final (app, property) = await openPropertyStep(tester);
          await typeInto(
            tester,
            'Target species',
            [for (var i = 0; i < 21; i++) 'S$i'].join(', '),
          );
          await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
          expect(find.text('Step 2 of 5: Property'), findsOneWidget);
          expect(
            errorOf(tester, 'Plan start year'),
            "Enter the plan's start year",
          );
          expect(errorOf(tester, 'Target species'), 'List 20 species or fewer');
          expect(
            tester.getTopLeft(field('Plan start year')).dy,
            inInclusiveRange(0, 700),
          );
          final draft = (await app.draftOf(property.id))!;
          expect(draft.importStep, 2);
          expect(draft.targetSpecies, isEmpty);
        },
      );

      testWidgets(
        'S02-7 AC7: the practice editor\'s Save shows every error and saves nothing',
        (tester) async {
          useScreen(tester);
          final (app, draft) = await openPracticeEditor(tester);
          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();
          expect(errorOf(tester, 'Description'), 'Enter a description');
          expect(find.text('Choose a unit'), findsOneWidget);
          expect(await app.plans.getPractices(draft.id), isEmpty);
        },
      );

      testWidgets(
        'S02-7 AC7: the entry form\'s Save shows every error and saves nothing',
        (tester) async {
          useScreen(tester, width: 400, height: 700);
          final app = await openLogForm(tester);
          await typeANumber(tester);
          await typeInto(tester, 'Notes', 'n' * 2001);
          await typeInto(tester, 'Acres', '0');
          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();
          expect(errorOf(tester, 'Acres'), 'Enter an amount greater than 0');
          expect(errorOf(tester, 'Notes'), 'Use 2,000 characters or fewer');
          expect(
            tester.getTopLeft(field('Acres')).dy,
            inInclusiveRange(0, 700),
          );
          expect(await app.db.select(app.db.logEntries).get(), isEmpty);
        },
      );
    },
  );

  testWidgets(
    'S02-7 AC8: a repeated owner shows an error on the later row, cleared by removing either',
    (tester) async {
      useScreen(tester);
      await openAddProperty(tester);
      for (final name in ['Jane Doe', 'jane doe']) {
        await tapVisible(tester, find.text('Add owner'));
        await tester.enterText(field('Name').last, name);
        await tester.pumpAndSettle();
      }
      expect(errorOf(tester, 'Name', index: 2), 'This owner is already listed');
      expect(errorOf(tester, 'Name', index: 1), isNull);

      await tapVisible(tester, find.text('Remove owner').first);
      expect(field('Name'), findsNWidgets(2));
      expect(errorOf(tester, 'Name', index: 1), isNull);

      // And removing the second instead.
      await tapVisible(tester, find.text('Add owner'));
      await tester.enterText(field('Name').last, 'JANE DOE');
      await tester.pumpAndSettle();
      expect(errorOf(tester, 'Name', index: 2), 'This owner is already listed');
      await tapVisible(tester, find.text('Remove owner').last);
      expect(errorOf(tester, 'Name', index: 1), isNull);
    },
  );

  testWidgets(
    'S02-7 AC4: account numbers are checked as typed and saved trimmed with spaces collapsed',
    (tester) async {
      useScreen(tester);
      final app = await openAddProperty(tester);
      await typeInto(tester, 'Name', 'Home Ranch');
      for (final value in ['  R  12345 ', 'r12345']) {
        await tapVisible(tester, find.text('Add account number'));
        await tester.enterText(field('Account number').last, value);
        await tester.pumpAndSettle();
      }
      expect(
        errorOf(tester, 'Account number', index: 1),
        'This account number is already listed',
      );
      await tester.enterText(field('Account number').last, 'R-12_3');
      await tester.pumpAndSettle();
      expect(
        errorOf(tester, 'Account number', index: 1),
        'Use only letters, numbers, spaces, hyphens, periods and slashes',
      );
      await tester.enterText(field('Account number').last, '12.345/A');
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
      expect((await app.properties.getAll()).single.accountNumbers, [
        'R 12345',
        '12.345/A',
      ]);
    },
  );

  group('S02-7 AC9: acreage over the property\'s total acres gets a warning, not an error', () {
    testWidgets('S02-7 AC9: a practice target of 2,000 acres', (tester) async {
      useScreen(tester);
      final (app, draft) = await openPracticeEditor(tester);
      await typeInto(tester, 'Description', 'Brush management');
      await tapVisible(
        tester,
        find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit'),
      );
      await tester.tap(find.text('acres').last);
      await tester.pumpAndSettle();
      await typeInto(tester, 'Target amount', '2,000');
      expect(find.text(overTotal), findsOneWidget);
      expect(find.byIcon(Icons.info), findsOneWidget);
      expect(errorOf(tester, 'Target amount'), isNull);

      // Another unit: no warning.
      await tapVisible(
        tester,
        find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit'),
      );
      await tester.tap(find.text('hours').last);
      await tester.pumpAndSettle();
      expect(find.text(overTotal), findsNothing);
      await tapVisible(
        tester,
        find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit'),
      );
      await tester.tap(find.text('acres').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        (await app.plans.getPractices(draft.id)).single.targetAmount,
        2000,
      );
    });

    testWidgets('S02-7 AC9: no warning when the property has no total acres', (
      tester,
    ) async {
      useScreen(tester);
      await openPracticeEditor(tester, totalAcres: null);
      await tapVisible(
        tester,
        find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit'),
      );
      await tester.tap(find.text('acres').last);
      await tester.pumpAndSettle();
      await typeInto(tester, 'Target amount', '2,000');
      expect(find.byType(FieldWarning), findsNothing);
    });

    testWidgets('S02-7 AC9: an entry amount of 2,000 acres', (tester) async {
      useScreen(tester);
      final app = await openLogForm(tester);
      await typeANumber(tester);
      await typeInto(tester, 'Acres', '2,000');
      expect(find.text(overTotal), findsOneWidget);
      expect(errorOf(tester, 'Acres'), isNull);
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        (await app.db.select(app.db.logEntries).get()).single.amount,
        2000,
      );
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-7 AC10: each screen with an error and a warning passes the contrast guideline (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        useScreen(tester);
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
        }

        await openAddProperty(tester);
        await typeInto(tester, 'Total acres', 'abc');
        await check('Property form');
        await tester.pumpWidget(const SizedBox());

        await openPropertyStep(tester);
        await typeInto(tester, 'Plan start year', '1989');
        await check('Property step');
        await tester.pumpWidget(const SizedBox());

        await openPracticeEditor(tester);
        await tapVisible(
          tester,
          find.widgetWithText(DropdownButtonFormField<PracticeUnit>, 'Unit'),
        );
        await tester.tap(find.text('acres').last);
        await tester.pumpAndSettle();
        await typeInto(tester, 'Target amount', '2,000');
        await typeInto(tester, 'Description', 'd' * 201);
        await check('Practice editor');
        await tester.pumpWidget(const SizedBox());

        await openLogForm(tester);
        await typeANumber(tester);
        await typeInto(tester, 'Acres', '2,000');
        await typeInto(tester, 'Hours worked', '0');
        expect(find.text(overTotal), findsOneWidget);
        await check('Entry form');
      },
    );
  }

  testWidgets(
    'S02-7: the practice editor\'s dropdowns fit a 320 dp screen with large text',
    (tester) async {
      useScreen(tester, width: 320, height: 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openPracticeEditor(tester);
      await tapVisible(tester, find.text('Once'));
      await tester.tap(find.text('Set number of times').last);
      await tester.pumpAndSettle();
      expect(find.text('Set number of times'), findsOneWidget);
      expect(field('Times a year'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _pick(WidgetTester tester, String label, int day) async {
  await tapVisible(tester, find.byKey(ValueKey('date-$label')));
  final dialog = find.byType(DatePickerDialog);
  await tester.tap(find.descendant(of: dialog, matching: find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: dialog, matching: find.text('OK')));
  await tester.pumpAndSettle();
}

String? _dateError(WidgetTester tester, String label) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: find.byKey(ValueKey('date-$label')),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;
