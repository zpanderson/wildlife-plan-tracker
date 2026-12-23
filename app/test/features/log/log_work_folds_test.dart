// S08-4: the Log work form, essentials first (ux-review.md L2, L4, L7;
// Q289). The plain form shows the date, a "Took more than one day?" link,
// the amount, notes and photos; hours, cost, who did it, the map location
// and receipts are under "More details", closed by default, open when one
// of them holds a value, and remembered per phone (moreDetails.logWork).
// Every field's label floats. Run with the app's own default: the fold
// closed until opened (TestApp(moreDetailsOpen: false)). D08-1 (S08-9,
// L3): the amount's label says what is counted.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart' show pushTo;
import '../../support/test_app.dart';

/// Home Ranch with a plan of brush management (acres), the fold at the
/// app's default.
Future<(TestApp, Property, PlannedPractice)> _ranch() async {
  final app = TestApp(moreDetailsOpen: false);
  final property = await app.addProperty('Home Ranch');
  await app.setLastProperty(property.id);
  final (_, added) = await app.addPlan(
    property.id,
    practices: [
      practiceFields('Brush management', Activity.habitatControl, target: 40),
    ],
  );
  return (app, property, added.single);
}

Finder get _fold => find.byKey(const ValueKey('more-details'));
Finder get _rangeLink => find.byKey(const ValueKey('date-range-toggle'));

/// Whether the fold's fields show.
bool _open(WidgetTester tester) => tester
    .widget<Visibility>(
      find.ancestor(
        of: find.byKey(
          const ValueKey('more-details-fields'),
          skipOffstage: false,
        ),
        matching: find.byType(Visibility, skipOffstage: false),
      ),
    )
    .visible;

Finder _shown(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  // S12-2: brush management's places give its acres, so the amount is the
  // row of places, which takes "Location on map"'s place too.
  testWidgets('S08-4 L2: the first screen is the date, "Took more than one '
      'day?", the amount, notes and photos; hours, cost, who did it and '
      'receipts are under a closed "More details"', (tester) async {
    final (app, _, brush) = await _ranch();
    await app.pump(tester);
    await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
    expect(find.byType(EntryFormScreen), findsOneWidget);
    final order = [
      find.byKey(const ValueKey('date-Date')),
      _rangeLink,
      placesRow,
      typeNumberLink,
      _shown('Notes'),
      find.text('Photos'),
      _fold,
    ];
    for (var i = 1; i < order.length; i++) {
      expect(
        tester.getTopLeft(order[i]).dy,
        greaterThan(tester.getTopLeft(order[i - 1]).dy),
        reason: '${order[i]}',
      );
    }
    expect(_open(tester), isFalse);
    for (final label in ['Hours worked', 'Cost', 'Who did it']) {
      expect(_shown(label), findsNothing, reason: label);
      // Still built, so Save checks it.
      expect(
        find.widgetWithText(TextFormField, label, skipOffstage: false),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.byKey(const ValueKey('location-on-map')), findsNothing);
    expect(find.text('Receipts and documents'), findsNothing);
    // The essentials are on the first screen of a phone, above Save.
    final save = tester.getRect(find.widgetWithText(FilledButton, 'Save'));
    expect(tester.getRect(typeNumberLink).bottom, lessThan(save.top));
    await typeANumber(tester);
    expect(tester.getRect(_shown('Acres')).bottom, lessThan(save.top));
    expect(
      tester.getRect(_shown('Acres')).bottom,
      lessThan(tester.getRect(_shown('Notes')).top),
    );
  });

  testWidgets('S08-4 Q289: "More details" opened stays open on this phone: '
      'the next Log work form opens with it open; closed, it stays closed', (
    tester,
  ) async {
    final (app, _, brush) = await _ranch();
    await app.pump(tester);
    await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
    await _tap(tester, _fold);
    expect(_open(tester), isTrue);
    expect(_shown('Hours worked'), findsOneWidget);
    expect(_shown('Who did it'), findsOneWidget);
    expect(find.text('Receipts and documents'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('location-on-map')),
      findsNothing,
      reason: 'S12-2: the places are beside the amount',
    );
    expect(
      await app.settings.getValue('moreDetails.$logWorkMoreDetailsForm'),
      'true',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
    expect(_open(tester), isTrue);
    await _tap(tester, _fold);
    expect(_open(tester), isFalse);
    expect(
      await app.settings.getValue('moreDetails.$logWorkMoreDetailsForm'),
      'false',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
    expect(_open(tester), isFalse);
  });

  testWidgets('S08-4 L2: an entry with hours opens with "More details" open, '
      'whatever the phone remembers; the user can still close it', (
    tester,
  ) async {
    final (app, property, brush) = await _ranch();
    await app.settings.setValue('moreDetails.logWork', 'false');
    final entry = await app.entries.add(
      EntryFields(
        propertyId: property.id,
        practiceKey: brush.practiceKey,
        activity: brush.activity,
        startDate: DateTime.utc(2026, 11, 2),
        amount: 5,
        unit: brush.unit,
        hours: 3,
      ),
    );
    await app.pump(tester);
    await pushTo(tester, AppRoutes.editEntry(entry.id));
    expect(_open(tester), isTrue);
    expect(_shown('Hours worked'), findsOneWidget);
    await _tap(tester, _fold);
    expect(_open(tester), isFalse);
    // Closing hides; it never clears.
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    final saved = await app.entries.getEntry(entry.id);
    expect(saved!.hours, 3);
  });

  testWidgets('S08-4: a field under "More details" with an error keeps it '
      'open, and the error blocks Save', (tester) async {
    final (app, _, brush) = await _ranch();
    await app.pump(tester);
    await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
    await _tap(tester, _fold);
    await tester.enterText(_shown('Hours worked'), '-2');
    await tester.pumpAndSettle();
    await _tap(tester, _fold);
    expect(_open(tester), isTrue, reason: 'an error keeps it open');
    await typeANumber(tester);
    await tester.enterText(_shown('Acres'), '5');
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.byType(EntryFormScreen), findsOneWidget);
    expect(await app.db.select(app.db.logEntries).get(), isEmpty);
  });

  testWidgets('S08-4 L7: "Took more than one day?" turns the date into a '
      'start and an end, "Just one day" turns it back; a range saves both '
      'dates', (tester) async {
    final (app, _, brush) = await _ranch();
    await app.pump(tester);
    await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('Took more than one day?'), findsOneWidget);
    await _tap(tester, _rangeLink);
    expect(find.byKey(const ValueKey('date-Start date')), findsOneWidget);
    expect(find.byKey(const ValueKey('date-End date')), findsOneWidget);
    expect(find.text('Just one day'), findsOneWidget);
    expect(
      tester.getTopLeft(_rangeLink).dy,
      greaterThan(
        tester.getTopLeft(find.byKey(const ValueKey('date-End date'))).dy,
      ),
    );
    expect(tester.getSize(_rangeLink).height, greaterThanOrEqualTo(48));
    await _tap(tester, _rangeLink);
    expect(find.byKey(const ValueKey('date-End date')), findsNothing);
    expect(find.byKey(const ValueKey('date-Date')), findsOneWidget);

    await _tap(tester, _rangeLink);
    await typeANumber(tester);
    await tester.enterText(_shown('Acres'), '5');
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    final saved = (await app.db.select(app.db.logEntries).get()).single;
    // Both dates today on the phone (Nov 28, 2026 at 3 PM UTC: Nov 29 in
    // Sydney), stored as UTC calendar dates.
    final local = app.now.toLocal();
    final today = DateTime.utc(local.year, local.month, local.day);
    expect(saved.startDate, today);
    expect(saved.endDate, today);
  });

  testWidgets('S08-4 L4: every field of the form has its label floating '
      'above it, empty or not', (tester) async {
    final (app, _, brush) = await _ranch();
    await app.settings.setValue('moreDetails.logWork', 'true');
    await app.pump(tester);
    await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
    expect(_open(tester), isTrue);
    final decorators = tester.widgetList<InputDecorator>(
      find.descendant(
        of: find.byType(EntryFormScreen),
        matching: find.byType(InputDecorator),
      ),
    );
    expect(decorators.length, greaterThanOrEqualTo(6));
    for (final decorator in decorators) {
      expect(
        decorator.decoration.floatingLabelBehavior,
        FloatingLabelBehavior.always,
        reason: decorator.decoration.labelText,
      );
    }
  });

  group('D08-1 (S08-9, L3): the amount says what is counted', () {
    Future<void> openWith(WidgetTester tester, PracticeFields fields) async {
      final app = TestApp(moreDetailsOpen: false);
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      final (_, added) = await app.addPlan(property.id, practices: [fields]);
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(added.single.practiceKey));
    }

    InputDecoration amountDecoration(WidgetTester tester) => tester
        .widget<TextField>(
          find.descendant(
            of: find.byType(TextFormField).at(1),
            matching: find.byType(TextField),
          ),
        )
        .decoration!;

    for (final (name, fields, label) in <(String, PracticeFields, String)>[
      (
        'acres',
        practiceFields('Brush management', Activity.habitatControl, target: 40),
        'Acres',
      ),
      (
        'head',
        practiceFields(
          'Feral hog control',
          Activity.predatorControl,
          unit: PracticeUnit.head,
        ),
        'Head',
      ),
      (
        'each, with the catalog word "boxes"',
        PracticeFields(
          activity: Activity.supplementalShelter,
          description: 'Nest box setup and cleaning',
          unit: PracticeUnit.each,
          catalogKey: 'nest_boxes',
        ),
        'Boxes',
      ),
      (
        'each, typed by hand with no word',
        practiceFields(
          'Bluebird nest boxes',
          Activity.supplementalShelter,
          unit: PracticeUnit.each,
          target: 12,
        ),
        'How many times',
      ),
    ]) {
      testWidgets('D08-1: a practice in $name: the amount is labeled '
          '"$label", with no unit at its end, never "Amount", "each" or '
          '"done"', (tester) async {
        await openWith(tester, fields);
        // S12-2: places that give the amount are offered first.
        if (label == 'Acres' || label == 'Boxes') await typeANumber(tester);
        expect(find.widgetWithText(TextFormField, label), findsOneWidget);
        expect(find.text('Amount'), findsNothing);
        final decoration = amountDecoration(tester);
        expect(decoration.labelText, label);
        expect(decoration.suffixText, isNull);
        expect(find.text('done'), findsNothing);
        expect(find.text('each'), findsNothing);
        // It still saves the amount as before.
        await tester.enterText(find.widgetWithText(TextFormField, label), '3');
        await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
        expect(find.byType(EntryFormScreen), findsNothing);
      });
    }
  });
}
