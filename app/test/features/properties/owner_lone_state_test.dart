// S04-40 (O39): an owner card keeps a State typed on its own, through the
// whole app. The property's physical address still drops one (S03-29 AC2).
// Made-up names and addresses only.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

void main() {
  group('S04-40 AC3: a name and only State "CO"', () {
    testWidgets('S04-40 AC3: a new owner card with Name "Jane Roe" and only '
        'State "CO" saves mailing State "CO" with no street, city or ZIP; '
        'Property details shows "CO" under the name, and Edit property '
        'opens the card with State "CO"', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      await typeIn(tester, 'State', 'CO', index: 1);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);

      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(
        (
          owner.name,
          owner.mailingStreet,
          owner.mailingCity,
          owner.mailingState,
          owner.mailingZip,
        ),
        ('Jane Roe', null, null, 'CO', null),
      );

      await tapHomeMenu(tester, 'Property details');
      final item = find.byKey(ValueKey('owner-${owner.id}'));
      expect(
        find.descendant(of: item, matching: find.text('CO')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: item, matching: find.text('No mailing address')),
        findsNothing,
      );

      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
      expect(find.text('Edit property'), findsOneWidget);
      expect(textIn(tester, 'Name', index: 1), 'Jane Roe');
      // The property's own State is index 0; the card's is index 1.
      expect(textIn(tester, 'State', index: 1), 'CO');
      expect(textIn(tester, 'Street or PO box'), '');
      expect(textIn(tester, 'City', index: 1), '');
      expect(textIn(tester, 'ZIP', index: 1), '');
    });

    testWidgets('S04-40 AC3: " co " typed on the card is saved as "CO"', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      await typeIn(tester, 'State', ' co ', index: 1);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(owner.mailingState, 'CO');
      expect(owner.mailingStreet, isNull);
    });
  });

  group('S04-40 AC4: only "TX" or an empty State', () {
    for (final (name, state) in [
      ('the prefilled "TX"', null),
      ('"tx"', 'tx'),
      ('" TX "', ' TX '),
      ('an empty State', ''),
    ]) {
      testWidgets('S04-40 AC4: a card with a name and only $name saves no '
          'mailing address', (tester) async {
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        final property = await app.properties.create(
          const PropertyFields(name: 'Home Ranch'),
        );
        await openEdit(tester, app, property);
        await tapVisible(tester, find.text('Add owner'));
        await typeIn(tester, 'Name', 'Jane Roe', index: 1);
        if (state != null) await typeIn(tester, 'State', state, index: 1);
        await saveForm(tester);
        expect(find.text('Edit property'), findsNothing);
        final owner = (await app.owners.getForProperty(property.id)).single;
        expect(
          (
            owner.name,
            owner.mailingStreet,
            owner.mailingCity,
            owner.mailingState,
            owner.mailingZip,
          ),
          ('Jane Roe', null, null, null, null),
        );
      });

      testWidgets('S04-40 AC4: a card with no name and only $name shows no '
          'error and is dropped (S04-27 AC1, unchanged)', (tester) async {
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        final property = await app.properties.create(
          const PropertyFields(name: 'Home Ranch'),
        );
        await openEdit(tester, app, property);
        await tapVisible(tester, find.text('Add owner'));
        if (state != null) await typeIn(tester, 'State', state, index: 1);
        expect(errorUnder(tester, 'Name', index: 1), isNull);
        await saveForm(tester);
        expect(find.text('Edit property'), findsNothing);
        expect(await app.owners.getForProperty(property.id), isEmpty);
      });
    }
  });

  group('S04-40 AC5: a lone State that is not a state code', () {
    for (final state in ['Tex', 'ZZ']) {
      testWidgets('S04-40 AC5: "$state" alone on a named card shows the '
          "State's own error and blocks Save; nothing is stored", (
        tester,
      ) async {
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        final property = await app.properties.create(
          const PropertyFields(name: 'Home Ranch'),
        );
        await openEdit(tester, app, property);
        await tapVisible(tester, find.text('Add owner'));
        await typeIn(tester, 'Name', 'Jane Roe', index: 1);
        await typeIn(tester, 'State', state, index: 1);
        expect(
          errorUnder(tester, 'State', index: 1),
          'Use a 2-letter state code, such as TX',
        );
        await saveForm(tester);
        expect(find.text('Edit property'), findsOneWidget);
        expect(await app.owners.getForProperty(property.id), isEmpty);
      });
    }
  });

  group('S04-40 AC6: the physical address is unchanged', () {
    testWidgets('S04-40 AC6: Add property with only State "OK" typed in the '
        'physical address stores no physical address', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await typeIn(tester, 'State', 'OK');
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(
        (
          saved.addressStreet,
          saved.addressCity,
          saved.addressState,
          saved.addressZip,
        ),
        (null, null, null, null),
      );
    });
  });
}
