// QA widget tests for S01-7: limits of the form, long names, switching,
// restarts and the last-used property after one is deleted.
//
// Reads use plain queries (see the note in test/support/test_app.dart).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/test_app.dart';

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(navTab(label));
  await tester.pumpAndSettle();
}

Future<void> openAddForm(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Add property'));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

String fieldText(WidgetTester tester, String label, {int index = 0}) => tester
    .widgetList<TextFormField>(field(label))
    .elementAt(index)
    .controller!
    .text;

/// Soft-deletes the property [id] the way sync or a later delete would,
/// through drift so the app's streams see it.
Future<void> softDelete(TestApp app, String id) =>
    (app.db.update(app.db.properties)..where((p) => p.id.equals(id))).write(
      PropertiesCompanion(deletedAt: Value(DateTime.utc(2026, 11, 28, 16))),
    );

/// Replaces the app with an empty tree, then pumps a new app on the same
/// database: a restart as far as the database is concerned.
Future<void> restart(TestApp app, WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  await app.pump(tester);
}

void main() {
  group('form limits', () {
    testWidgets(
      'QA S01-7 AC3: a 100-character name saves trimmed; 101 characters do not',
      (tester) async {
        final app = TestApp();
        await app.pump(tester);
        await openAddForm(tester);

        await tester.enterText(field('Name'), 'b' * 101);
        await save(tester);
        expect(find.text('Use 100 characters or fewer'), findsOneWidget);
        expect(await app.properties.getAll(), isEmpty);

        // Fixing the name clears the error as it is typed.
        final name = 'B' * 100;
        await tester.enterText(field('Name'), '   $name   ');
        await tester.pump();
        expect(find.text('Use 100 characters or fewer'), findsNothing);
        await save(tester);

        final saved = (await app.properties.getAll()).single;
        expect(saved.name, name);
        expect(appBarText(name), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QA S01-7 AC3 AC4: 0.01 acres, wildlife acres equal to the total and 1,000,000 acres save',
      (tester) async {
        final app = TestApp();
        await app.pump(tester);
        await openAddForm(tester);

        await tester.enterText(field('Name'), 'Big Ranch');
        await tester.enterText(field('Total acres'), ' 1,000,000 ');
        await tester.enterText(field('Wildlife acres'), '1000000.00');
        await save(tester);
        final big = (await app.properties.getAll()).single;
        expect(big.totalAcres, 1000000);
        expect(big.wildlifeAcres, 1000000);

        await tapTab(tester, 'Properties');
        expect(find.text('1,000,000 acres'), findsOneWidget);

        await tester.tap(
          find.widgetWithText(FloatingActionButton, 'Add property'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(field('Name'), 'Tiny Tract');
        await tester.enterText(field('Total acres'), '0.01');
        await tester.enterText(field('Wildlife acres'), '.01');
        await save(tester);
        final tiny = (await app.properties.getAll()).firstWhere(
          (p) => p.name == 'Tiny Tract',
        );
        expect(tiny.totalAcres, 0.01);
        expect(tiny.wildlifeAcres, 0.01);
      },
    );

    // S02-8 changed this rule: total acres are now required whenever
    // wildlife acres are entered (Sprint 1 saved wildlife acres alone).
    testWidgets(
      'QA S01-7 AC3 (S02-8): wildlife acres alone, with no total, don\'t save',
      (tester) async {
        final app = TestApp();
        await app.pump(tester);
        await openAddForm(tester);

        await tester.enterText(field('Name'), 'Ranch');
        await tester.enterText(field('Wildlife acres'), '900');
        await save(tester);

        expect(find.text('Enter the total acres'), findsOneWidget);
        expect(await app.properties.getAll(), isEmpty);
      },
    );

    testWidgets(
      'QA S01-7 AC3: an error on wildlife acres alone blocks Save, and every error shows at once',
      (tester) async {
        final app = TestApp();
        await app.pump(tester);
        await openAddForm(tester);

        await tester.enterText(field('Total acres'), '-1');
        await tester.enterText(field('Wildlife acres'), '1.005');
        await save(tester);
        expect(find.text('Enter a name'), findsOneWidget);
        expect(find.text('Enter a number greater than 0'), findsOneWidget);
        expect(find.text('Use at most 2 decimal places'), findsOneWidget);

        await tester.enterText(field('Name'), 'Ranch');
        await tester.enterText(field('Total acres'), '');
        await save(tester);
        expect(find.text('Use at most 2 decimal places'), findsOneWidget);
        expect(appBarText('Add property'), findsOneWidget);
        expect(await app.properties.getAll(), isEmpty);
      },
    );

    testWidgets('QA S01-7 AC5: tapping Save twice stores one property', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester);
      await openAddForm(tester);

      await tester.enterText(field('Name'), 'Home Ranch');
      final saveButton = find.widgetWithText(FilledButton, 'Save');
      await tester.tap(saveButton);
      await tester.tap(saveButton, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(await app.properties.getAll(), hasLength(1));
      expect(appBarText('Home Ranch'), findsOneWidget);
    });
  });

  group('long names and lists', () {
    testWidgets(
      'QA S01-7 AC6 AC8: a 100-character name stays on one line in the list, the Home title and the switcher',
      (tester) async {
        final app = TestApp();
        // One unbroken word and one with spaces, both at the 100 limit.
        final word = 'W' * 100;
        final spaced = 'Rancho ${'de la Loma ' * 9}'.substring(0, 100);
        final a = await app.addProperty(
          word,
          county: 'Llano',
          totalAcres: 1250,
        );
        await app.addProperty(spaced);
        await app.setLastProperty(a.id);
        await app.pump(tester);

        final title = tester.widget<Text>(appBarText(word));
        expect(title.overflow, TextOverflow.ellipsis);
        expect(tester.getSize(appBarText(word)).height, lessThan(40));

        await tester.tap(appBarText(word));
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet);
        for (final name in [word, spaced]) {
          final text = find.descendant(of: sheet, matching: find.text(name));
          expect(tester.widget<Text>(text).maxLines, 1, reason: name);
          expect(tester.getSize(text).height, lessThan(40), reason: name);
        }
        await tester.tap(
          find.descendant(of: sheet, matching: find.text(spaced)),
        );
        await tester.pumpAndSettle();
        expect(appBarText(spaced), findsOneWidget);

        await tapTab(tester, 'Properties');
        for (final name in [word, spaced]) {
          expect(tester.getSize(find.text(name)).height, lessThan(40));
        }
        expect(find.text('Llano County · 1,250 acres'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QA S01-7 AC6: a row shows only acres, only the county, or no second line',
      (tester) async {
        final app = TestApp();
        await app.addProperty('A Ranch', totalAcres: 12.75);
        await app.addProperty('B Ranch', county: 'Gillespie County');
        await app.addProperty('C Ranch', county: '   ');
        await app.pump(tester);
        await tapTab(tester, 'Properties');

        ListTile row(String name) =>
            tester.widget<ListTile>(find.widgetWithText(ListTile, name));
        expect((row('A Ranch').subtitle! as Text).data, '12.75 acres');
        expect((row('B Ranch').subtitle! as Text).data, 'Gillespie County');
        expect(row('C Ranch').subtitle, isNull);
      },
    );

    testWidgets(
      'QA S01-7 AC8: with 30 properties the switcher scrolls to the last one and switches to it',
      (tester) async {
        final app = TestApp();
        for (var i = 1; i <= 30; i++) {
          await app.addProperty('Ranch ${i.toString().padLeft(2, '0')}');
        }
        await app.pump(tester);
        expect(appBarText('Ranch 01'), findsOneWidget);

        await tester.tap(appBarText('Ranch 01'));
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet);
        final last = find.descendant(
          of: sheet,
          matching: find.widgetWithText(ListTile, 'Ranch 30'),
        );
        await tester.scrollUntilVisible(
          last,
          200,
          scrollable: find.descendant(
            of: sheet,
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: sheet,
            matching: find.widgetWithText(ListTile, 'Add property'),
          ),
          findsOneWidget,
        );
        await tester.tap(last);
        await tester.pumpAndSettle();

        expect(appBarText('Ranch 30'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('switching, restarts and deleted properties', () {
    testWidgets(
      'QA S01-7 AC8 AC10: the property switched to is the one Home opens after a restart',
      (tester) async {
        final app = TestApp();
        final a = await app.addProperty('A Ranch');
        final b = await app.addProperty('B Ranch');
        await app.pump(tester);
        expect(appBarText('A Ranch'), findsOneWidget);

        await tester.tap(appBarText('A Ranch'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'B Ranch'));
        await tester.pumpAndSettle();
        expect(await app.settings.getValue(SettingKeys.lastPropertyId), b.id);

        await restart(app, tester);
        expect(appBarText('B Ranch'), findsOneWidget);

        // And back again, from the Properties tab.
        await tapTab(tester, 'Properties');
        await tester.tap(find.text('A Ranch'));
        await tester.pumpAndSettle();
        await restart(app, tester);
        expect(appBarText('A Ranch'), findsOneWidget);
        expect(await app.settings.getValue(SettingKeys.lastPropertyId), a.id);
      },
    );

    testWidgets(
      'QA S01-7 AC10: when the current property is deleted, Home moves to the first by name and the switcher drops it',
      (tester) async {
        final app = TestApp();
        await app.addProperty('c Ranch');
        await app.addProperty('B Ranch');
        final a = await app.addProperty('A Ranch');
        await app.setLastProperty(a.id);
        await app.pump(tester);
        expect(appBarText('A Ranch'), findsOneWidget);

        await softDelete(app, a.id);
        await tester.pumpAndSettle();
        expect(appBarText('B Ranch'), findsOneWidget);

        await tester.tap(appBarText('B Ranch'));
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet);
        expect(
          find.descendant(of: sheet, matching: find.text('A Ranch')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.widgetWithText(ListTile, 'B Ranch'),
            matching: find.byIcon(Icons.check),
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(ListTile, 'c Ranch'));
        await tester.pumpAndSettle();
        expect(appBarText('c Ranch'), findsOneWidget);

        await restart(app, tester);
        expect(appBarText('c Ranch'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S01-7 AC10: a lastPropertyId left over after the only property is deleted shows the AC1 prompts',
      (tester) async {
        final app = TestApp();
        final only = await app.addProperty('Only Ranch');
        await app.setLastProperty(only.id);
        await app.pump(tester);
        expect(appBarText('Only Ranch'), findsOneWidget);

        await softDelete(app, only.id);
        await tester.pumpAndSettle();
        // S09-10 (2026-12-21; I2): Home's first run is the welcome.
        expect(find.byKey(const ValueKey('home-welcome')), findsOneWidget);
        expect(appBarText('Home'), findsOneWidget);
        await tapTab(tester, 'Properties');
        expect(find.text('No properties yet'), findsOneWidget);

        await restart(app, tester);
        // S09-10 (2026-12-21; I2): Home's first run is the welcome.
        expect(find.byKey(const ValueKey('home-welcome')), findsOneWidget);
        expect(
          find.widgetWithText(FilledButton, 'Add property'),
          findsOneWidget,
        );
      },
    );
  });

  group('edit', () {
    testWidgets(
      'QA S01-7 AC9: Edit shows every saved value, including the district and both lists, and Save keeps them',
      (tester) async {
        final app = TestApp();
        final other = await app.addProperty('A Ranch');
        // Owners and accounts are rows since S03-29.
        final property = await app.propertyService.save(
          fields: const PropertyFields(
            name: 'Home Ranch',
            county: 'Llano',
            appraisalDistrict: 'Llano CAD',
            totalAcres: 1250.5,
            wildlifeAcres: 0.25,
            ecoregion: 'Edwards Plateau',
          ),
          accounts: const [
            AccountFields(number: 'R-100'),
            AccountFields(number: 'R-200'),
          ],
          owners: const [
            OwnerFields(name: 'Pat Smith'),
            OwnerFields(name: 'Lee Smith'),
          ],
        );
        await app.setLastProperty(property.id);
        await app.pump(tester);
        app.now = app.now.add(const Duration(hours: 2));

        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit property'));
        await tester.pumpAndSettle();

        // Since S02-6 the district is a read-only section; Sprint 1's text
        // shows there until a county is picked.
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('district-section')),
            matching: find.text('Llano CAD'),
          ),
          findsOneWidget,
        );
        expect(fieldText(tester, 'Total acres'), '1,250.5');
        expect(fieldText(tester, 'Wildlife acres'), '0.25');
        expect(field('Account number'), findsNWidgets(2));
        expect(fieldText(tester, 'Account number'), 'R-100');
        expect(fieldText(tester, 'Account number', index: 1), 'R-200');
        expect(field('Name'), findsNWidgets(3));
        expect(fieldText(tester, 'Name', index: 1), 'Pat Smith');
        expect(fieldText(tester, 'Name', index: 2), 'Lee Smith');

        // An invalid edit saves nothing.
        await tester.enterText(field('Total acres'), '0');
        await save(tester);
        expect(find.text('Enter a number greater than 0'), findsOneWidget);
        expect(
          (await app.properties.getById(property.id))!.updatedAt,
          property.updatedAt,
        );

        // Remove the first owner, then save with the shown values.
        await tester.enterText(field('Total acres'), '1,250.5');
        // Let the focused field finish scrolling its caret into view first;
        // since S02-8 the minimum acreage note makes the form taller, and that
        // scroll would otherwise undo ensureVisible below.
        await tester.pumpAndSettle();
        final removeOwner = find.text('Remove owner').first;
        await tester.ensureVisible(removeOwner);
        await tester.pumpAndSettle();
        await tester.tap(removeOwner);
        await tester.pumpAndSettle();
        await save(tester);

        final updated = (await app.properties.getById(property.id))!;
        expect(updated.name, 'Home Ranch');
        expect(updated.appraisalDistrict, 'Llano CAD');
        expect(updated.totalAcres, 1250.5);
        expect(updated.wildlifeAcres, 0.25);
        expect(updated.accountNumbers, ['R-100', 'R-200']);
        expect(updated.owners, ['Lee Smith']);
        // The form matched the ecoregion text to the list (S02-6 AC9), so
        // the property is stamped. Since S03-29 the removed owner's row is
        // stamped and soft-deleted too.
        expect(updated.updatedAt, app.now);
        final removed = (await app.db.select(app.db.propertyOwners).get())
            .singleWhere((o) => o.name == 'Pat Smith');
        expect(removed.deletedAt, app.now);
        expect(removed.updatedAt, app.now);
        expect(updated.createdAt, property.createdAt);
        expect(appBarText('Home Ranch'), findsOneWidget);
        // Editing does not change which property is current.
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          property.id,
        );
        expect(other.id, isNot(property.id));
      },
    );
  });
}
