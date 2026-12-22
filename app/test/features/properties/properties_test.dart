import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';

import '../../support/location_helpers.dart';
import '../../support/test_app.dart';

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Finder addPropertyButton() => find.widgetWithText(FilledButton, 'Add property');

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(navTab(label));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'S01-7 AC1: with no properties, Home and Properties offer Add property',
    (tester) async {
      final app = TestApp();
      await app.pump(tester);

      // 2026-12-22 (S09-10): Home with no property shows the first-run
      // welcome, with its own Add property button.
      expect(find.byKey(const ValueKey('home-welcome')), findsOneWidget);
      expect(addPropertyButton(), findsOneWidget);
      expect(appBarText('Home'), findsOneWidget);

      await tapTab(tester, 'Properties');
      expect(find.text('No properties yet'), findsOneWidget);
      expect(addPropertyButton(), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );

  testWidgets('S01-7 AC2: the Add property form has every field', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);
    await tester.tap(addPropertyButton());
    await tester.pumpAndSettle();

    expect(appBarText('Add property'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    for (final label in ['Name', 'Total acres', 'Wildlife acres']) {
      expect(field(label), findsOneWidget, reason: label);
    }
    // County and Ecoregion are pickers since S02-6, and the district shows
    // once a county is picked (no text field for it).
    expect(countyField(), findsOneWidget);
    expect(countyFieldText(tester), 'Choose county');
    expect(ecoregionDropdown(), findsOneWidget);
    expect(find.text('Ecoregion'), findsOneWidget);
    expect(field('County'), findsNothing);
    expect(field('Appraisal district'), findsNothing);
    expect(find.text('Appraisal account numbers'), findsOneWidget);
    expect(find.text('Add account number'), findsOneWidget);
    expect(find.text('Owners'), findsOneWidget);
    expect(find.text('Add owner'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);

    await tapVisible(tester, find.text('Add account number'));
    expect(field('Account number'), findsOneWidget);
    await tapVisible(tester, find.text('Add owner'));
    expect(field('Name'), findsNWidgets(2));
  });

  testWidgets(
    'S01-7 AC3: invalid values show their errors and nothing is saved',
    (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await tester.tap(addPropertyButton());
      await tester.pumpAndSettle();

      Future<void> expectError(
        Map<String, String> values,
        String message,
      ) async {
        for (final label in ['Name', 'Total acres', 'Wildlife acres']) {
          await tester.enterText(field(label), values[label] ?? '');
        }
        await save(tester);
        expect(find.text(message), findsOneWidget, reason: '$values');
        expect(appBarText('Add property'), findsOneWidget);
        expect(await app.properties.getAll(), isEmpty);
      }

      await expectError({}, 'Enter a name');
      await expectError({'Name': '   '}, 'Enter a name');
      await expectError({'Name': 'a' * 101}, 'Use 100 characters or fewer');
      for (final acres in ['abc', '0', '-5']) {
        await expectError({
          'Name': 'Ranch',
          'Total acres': acres,
        }, 'Enter a number greater than 0');
      }
      await expectError({
        'Name': 'Ranch',
        'Total acres': '12.345',
      }, 'Use at most 2 decimal places');
      await expectError({
        'Name': 'Ranch',
        'Total acres': '800',
        'Wildlife acres': '900',
      }, "Wildlife acres can't be more than total acres");
    },
  );

  testWidgets(
    'S01-7 AC4 AC5: a valid form saves, becomes current and opens Home',
    (tester) async {
      final app = TestApp();
      await app.pump(tester);
      await tester.tap(addPropertyButton());
      await tester.pumpAndSettle();

      await tester.enterText(field('Name'), '  Home Ranch  ');
      await pickCounty(tester, 'llano', 'Llano County');
      await tester.enterText(field('Total acres'), '1,250.5');
      await tester.enterText(field('Wildlife acres'), '800');
      // Let the focused field finish scrolling its caret into view first:
      // since S03-1 and S03-29 the form is taller, and that scroll would
      // otherwise undo the ensureVisible below.
      await tester.pumpAndSettle();
      for (final value in [' A-1 ', '   ', 'B-2']) {
        await tapVisible(tester, find.text('Add account number'));
        await tester.enterText(field('Account number').last, value);
      }
      await tapVisible(tester, find.text('Add owner'));
      await tester.enterText(field('Name').last, '');
      // 2026-12-21 (S08-2, L1): as above; the Save bar now covers the
      // form's foot, where that scroll would leave "Add owner".
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Add owner'));
      await tester.enterText(field('Name').last, ' Pat Smith ');
      await save(tester);

      final saved = (await app.properties.getAll()).single;
      expect(saved.name, 'Home Ranch');
      expect(saved.county, 'Llano County');
      expect(saved.countyFips, '48299');
      expect(saved.totalAcres, 1250.5);
      expect(saved.wildlifeAcres, 800);
      // Picking the county fills in its district (S02-6).
      expect(saved.appraisalDistrict, 'Llano Appraisal District');
      expect(saved.accountNumbers, ['A-1', 'B-2']);
      expect(saved.owners, ['Pat Smith']);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), saved.id);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
      );
    },
  );

  testWidgets(
    'S01-7 AC6: properties are listed by name with county and acres, and a FAB',
    (tester) async {
      final app = TestApp();
      await app.addProperty(
        'b Ranch',
        county: 'Llano County',
        totalAcres: 1250,
      );
      await app.addProperty('A Ranch', county: 'Mason');
      await app.addProperty('c Ranch ${'with a very long name ' * 6}');
      await app.pump(tester);
      await tapTab(tester, 'Properties');

      final titles = tester
          .widgetList<ListTile>(find.byType(ListTile))
          .map((tile) => (tile.title! as Text).data)
          .toList();
      expect(titles, [
        'A Ranch',
        'b Ranch',
        'c Ranch ${'with a very long name ' * 6}',
      ]);
      expect(find.text('Llano County · 1,250 acres'), findsOneWidget);
      expect(find.text('Mason County'), findsOneWidget);
      final longTitle = tester.widget<Text>(find.textContaining('c Ranch'));
      expect(longTitle.maxLines, 1);
      expect(longTitle.overflow, TextOverflow.ellipsis);
      expect(
        find.widgetWithText(FloatingActionButton, 'Add property'),
        findsOneWidget,
      );
    },
  );

  testWidgets('S01-7 AC7: tapping a property makes it current on Home', (
    tester,
  ) async {
    final app = TestApp();
    await app.addProperty('A Ranch');
    final b = await app.addProperty('B Ranch');
    await app.pump(tester);
    expect(appBarText('A Ranch'), findsOneWidget);

    await tapTab(tester, 'Properties');
    await tester.tap(find.text('B Ranch'));
    await tester.pumpAndSettle();

    expect(appBarText('B Ranch'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    expect(await app.settings.getValue(SettingKeys.lastPropertyId), b.id);
  });

  testWidgets(
    'S01-7 AC8: the title opens Switch property, which switches Home',
    (tester) async {
      final app = TestApp();
      final a = await app.addProperty('A Ranch');
      await app.addProperty('B Ranch');
      await app.setLastProperty(a.id);
      await app.pump(tester);

      await tester.tap(appBarText('A Ranch'));
      await tester.pumpAndSettle();
      expect(find.text('Switch property'), findsOneWidget);
      final sheet = find.byType(BottomSheet);
      final aRow = find.descendant(
        of: sheet,
        matching: find.widgetWithText(ListTile, 'A Ranch'),
      );
      final bRow = find.descendant(
        of: sheet,
        matching: find.widgetWithText(ListTile, 'B Ranch'),
      );
      expect(
        find.descendant(of: aRow, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bRow, matching: find.byIcon(Icons.check)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(ListTile, 'Add property'),
        ),
        findsOneWidget,
      );

      await tester.tap(bRow);
      await tester.pumpAndSettle();
      expect(find.text('Switch property'), findsNothing);
      expect(appBarText('B Ranch'), findsOneWidget);

      // "Add property" in the sheet opens the form.
      await tester.tap(appBarText('B Ranch'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Add property'));
      await tester.pumpAndSettle();
      expect(appBarText('Add property'), findsOneWidget);
    },
  );

  testWidgets(
    'S01-7 AC9: Edit property shows saved values and Save updates the property',
    (tester) async {
      final app = TestApp();
      final property = await app.addProperty(
        'Home Ranch',
        county: 'Llano',
        totalAcres: 1250,
        wildlifeAcres: 800,
        ecoregion: 'Edwards Plateau',
      );
      await app.pump(tester);
      app.now = app.now.add(const Duration(hours: 1));

      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit property'));
      await tester.pumpAndSettle();

      expect(appBarText('Edit property'), findsOneWidget);
      String text(String label) =>
          tester.widget<TextFormField>(field(label)).controller!.text;
      expect(text('Name'), 'Home Ranch');
      expect(countyFieldText(tester), 'Llano');
      expect(text('Total acres'), '1,250');
      expect(text('Wildlife acres'), '800');
      // The saved text matches the list's Edwards Plateau (S02-6 AC9).
      expect(ecoregionValue(tester), 'edwards_plateau');

      await tester.enterText(field('Name'), 'Hill Country Ranch');
      await save(tester);

      final updated = (await app.properties.getById(property.id))!;
      expect(updated.name, 'Hill Country Ranch');
      expect(updated.totalAcres, 1250);
      expect(updated.updatedAt, isNot(property.updatedAt));
      expect(updated.createdAt, property.createdAt);
      expect(appBarText('Hill Country Ranch'), findsOneWidget);
    },
  );

  testWidgets('S01-7 AC10: Home opens the property lastPropertyId names', (
    tester,
  ) async {
    final app = TestApp();
    await app.addProperty('A Ranch');
    final b = await app.addProperty('B Ranch');
    await app.setLastProperty(b.id);
    await app.pump(tester);

    expect(appBarText('B Ranch'), findsOneWidget);
  });

  testWidgets(
    'S01-7 AC10: a missing or deleted lastPropertyId falls back to the first by name',
    (tester) async {
      final app = TestApp();
      await app.addProperty('b Ranch');
      await app.addProperty('A Ranch');
      final gone = await app.addProperty('0 Deleted Ranch');
      await app.db.customUpdate(
        "UPDATE properties SET deleted_at = '2026-11-28T00:00:00.000Z' "
        'WHERE id = ?',
        variables: [Variable(gone.id)],
      );
      await app.setLastProperty(gone.id);
      await app.pump(tester);
      expect(appBarText('A Ranch'), findsOneWidget);

      await app.setLastProperty('no-such-property');
      await tester.pumpAndSettle();
      expect(appBarText('A Ranch'), findsOneWidget);
    },
  );

  testWidgets('D01-3: a 400-digit acreage is refused with the maximum, and the '
      'maximum saves and reopens', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await tester.tap(addPropertyButton());
    await tester.pumpAndSettle();

    await tester.enterText(field('Name'), 'Big Ranch');
    await tester.enterText(field('Total acres'), '9' * 400);
    await save(tester);
    expect(find.text('Use 10,000,000 or less'), findsOneWidget);
    expect(appBarText('Add property'), findsOneWidget);
    expect(await app.properties.getAll(), isEmpty);

    await tester.enterText(field('Total acres'), '10,000,000');
    await save(tester);
    final saved = (await app.properties.getAll()).single;
    expect(saved.totalAcres, 10000000);
    expect(appBarText('Big Ranch'), findsOneWidget);

    // The Edit form accepts its own saved value.
    await tester.tap(find.byTooltip('Show menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit property'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(field('Total acres')).controller!.text,
      '10,000,000',
    );
    await save(tester);
    expect(appBarText('Big Ranch'), findsOneWidget);
    expect(find.text('Use 10,000,000 or less'), findsNothing);
  });
}
