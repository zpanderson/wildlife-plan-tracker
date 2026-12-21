// QA round 23 (S04-44, with S04-22 AC8 and S04-43): an owner card's box
// "Mailing address is the property's address" beyond the developer's
// tests: an answer already on its way when the box is checked, a list
// showing, releasing the hold, "Discard" and a tapped reminder, the
// developer's readings 4 and 5, removing and moving checked cards, the
// Name check, an invalid physical State, and the navigation bar at 1.3x
// text. Through the whole app with `FakeAddressLookup`; made-up names and
// addresses only.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart'
    show stateCodeMessage;
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';

import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/system_bar_checks.dart';
import '../../support/system_bar_surfaces.dart';
import '../../support/test_app.dart';

const _ranchStreet = '1234 County Road 102';

/// The physical address's query, which the card shows once checked.
const _ranch = (_ranchStreet, 'Llano', 'TX', '78643');

/// A place the card's own query finds (made up).
const _elm = LookupPlace(
  streetNumber: '77',
  streetName: 'Elm Street',
  city: 'Kingsland',
  state: 'Texas',
  postalCode: '78639',
  countryCode: 'US',
  latitude: 30.66,
  longitude: -98.44,
);

/// The card's query once "77 Elm Street" is typed over Jane Doe's PO box.
const _elmQuery = '77 Elm Street, Llano, TX 78643';

/// The physical address's query, and a card's typed as it.
const _ranchQuery = '1234 County Road 102, Llano, TX 78643';

/// A place [_ranchQuery] finds (made up), and its row.
const _kingsland = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102',
  city: 'Kingsland',
  state: 'Texas',
  postalCode: '78639',
  countryCode: 'US',
  latitude: 30.66,
  longitude: -98.44,
);
const _kingslandLine = '1234 County Road 102, Kingsland, TX 78639';

Finder get _boxes => find.byKey(const ValueKey('owner-at-property'));

CheckboxListTile _tile(WidgetTester tester, int index) =>
    tester.widget<CheckboxListTile>(_boxes.at(index));

Future<void> _tapBox(WidgetTester tester, int index) =>
    tapVisible(tester, _boxes.at(index));

Finder get _suggestionLists =>
    find.byKey(const ValueKey('address-suggestions'));

/// The [index]th card's Street, City, State and ZIP (the physical address
/// is City, State and ZIP's index 0).
(String, String, String, String) _card(WidgetTester tester, int index) => (
  textIn(tester, 'Street or PO box', index: index),
  textIn(tester, 'City', index: index + 1),
  textIn(tester, 'State', index: index + 1),
  textIn(tester, 'ZIP', index: index + 1),
);

(String?, String?, String?, String?) _mailing(PropertyOwner owner) => (
  owner.mailingStreet,
  owner.mailingCity,
  owner.mailingState,
  owner.mailingZip,
);

/// Types [text] into [label]'s [index]th field with no settling, so no
/// pause passes.
Future<void> _enter(
  WidgetTester tester,
  String label,
  String text, {
  int index = 0,
}) async {
  final target = textField(label, index: index);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.enterText(target, text);
  await tester.pump();
}

Future<void> _pausePast(WidgetTester tester) async {
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
}

const _janeAtPoBox = OwnerFields(
  name: 'Jane Doe',
  mailingStreet: 'PO Box 12',
  mailingCity: 'Llano',
  mailingState: 'TX',
  mailingZip: '78643',
  phone: '325-555-0100',
);

/// "Home Ranch" at 1234 County Road 102, Llano, with [owners].
Future<Property> _seed(
  TestApp app, {
  List<OwnerFields> owners = const [_janeAtPoBox],
}) => app.propertyService.save(
  fields: const PropertyFields(
    name: 'Home Ranch',
    addressStreet: _ranchStreet,
    addressCity: 'Llano',
    addressState: 'TX',
    addressZip: '78643',
  ),
  owners: owners,
  accounts: const [],
);

bool _hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

void main() {
  group("QA S04-44 AC2: the card's lookup while the box is checked", () {
    testWidgets('QA S04-44 AC2: an answer already on its way for the card '
        'when the box is checked shows nothing, though following leaves the '
        "card's query as it was; unchecking asks nothing; the card's next "
        'edit asks as on any card', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup
        ..holding = true
        ..answer(_ranchQuery, [_kingsland]);
      final property = await _seed(app);
      await openEdit(tester, app, property);
      // The card typed as the physical address, so following it keeps the
      // card's query: only the hold keeps the answer from showing.
      await _enter(tester, 'Street or PO box', _ranchStreet);
      await _pausePast(tester);
      expect(app.addressLookup.heldQueries, [_ranchQuery]);

      await _tapBox(tester, 0);
      expect(_card(tester, 0), _ranch);
      app.addressLookup.release(_ranchQuery);
      await tester.pumpAndSettle();
      await tester.pump(lookupPause * 3);
      await tester.pumpAndSettle();
      expect(_suggestionLists, findsNothing);
      expect(find.text(_kingslandLine), findsNothing);
      expect(_card(tester, 0), _ranch);
      expect(app.addressLookup.requests, hasLength(1));

      // Releasing the hold asks nothing by itself.
      app.addressLookup.holding = false;
      await _tapBox(tester, 0);
      expect(_tile(tester, 0).value, isFalse);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, hasLength(1));
      expect(_suggestionLists, findsNothing);

      // The card's own edit asks, with no Texas box (an owner's address).
      await _enter(tester, 'City', 'Kingsland', index: 1);
      await _pausePast(tester);
      expect(app.addressLookup.requests, hasLength(2));
      expect(
        app.addressLookup.requests.last.query,
        '$_ranchStreet, Kingsland, TX 78643',
      );
      expect(app.addressLookup.requests.last.within, isNull);
    });

    testWidgets('QA S04-44 AC2 (the control for the test above): with the box '
        'left unchecked, the same held answer shows its list under the card', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup
        ..holding = true
        ..answer(_ranchQuery, [_kingsland]);
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street or PO box', _ranchStreet);
      await _pausePast(tester);
      app.addressLookup.release(_ranchQuery);
      await tester.pumpAndSettle();
      expect(_suggestionLists, findsOneWidget);
      expect(find.text(_kingslandLine), findsOneWidget);
    });

    testWidgets("QA S04-44 AC2: the card's list showing goes when the box is "
        'checked, and nothing is asked while it stays checked', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup.answer(_elmQuery, [_elm]);
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street or PO box', '77 Elm Street');
      await _pausePast(tester);
      expect(_suggestionLists, findsOneWidget);
      expect(find.text('77 Elm Street, Kingsland, TX 78639'), findsOneWidget);

      await _tapBox(tester, 0);
      expect(_suggestionLists, findsNothing);
      expect(_card(tester, 0), _ranch);
      // As built (observation 88): the lookup's notice still shows under the
      // checked card, though nothing typed there is sent.
      expect(
        find.text(
          'With signal, the address you type is sent to Google to suggest '
          'matches.',
        ),
        findsNWidgets(2),
      );
      // The physical address edited: the card follows, and only the
      // physical address's query is asked.
      await _enter(tester, 'Street address', '1236 County Road 102');
      await _pausePast(tester);
      expect(_card(tester, 0), (
        '1236 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      expect(app.addressLookup.requests, hasLength(2));
      expect(app.addressLookup.requests.last.within, texasLookupBounds);
    });
  });

  group('QA S04-44 AC8: "Discard changes?" with the box', () {
    testWidgets('QA S04-44 AC8: a tapped reminder over a form whose only '
        'change is a checked box asks first; "Keep editing" keeps the box '
        'checked; "Discard" goes on and saves nothing', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app);
      final creek = await app.addProperty('Creek Place');
      await openEdit(tester, app, property);
      await _tapBox(tester, 0);
      expect(_hasChanges(tester), isTrue);
      final payload = notificationPayload(
        route: '/home?propertyId=${creek.id}',
        fireAt: DateTime.utc(2026, 12, 10, 8),
      );

      app.notifications.tap(payload);
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await keepEditing(tester);
      expect(find.text('Edit property'), findsOneWidget);
      expect(_tile(tester, 0).value, isTrue);
      expect(_card(tester, 0), _ranch);

      app.notifications.tap(payload);
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Edit property'), findsNothing);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(_mailing(owner), ('PO Box 12', 'Llano', 'TX', '78643'));
    });

    testWidgets('QA S04-44 AC8, S04-3 AC6: "Discard" stops the lookups: a '
        "pause running in an unchecked card's fields asks nothing after it", (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp()..addressLookup.available = true;
      final property = await _seed(
        app,
        owners: const [
          OwnerFields(
            name: 'Jane Doe',
            mailingStreet: _ranchStreet,
            mailingCity: 'Llano',
            mailingState: 'TX',
            mailingZip: '78643',
          ),
        ],
      );
      await openEdit(tester, app, property);
      expect(_tile(tester, 0).value, isTrue);
      await _tapBox(tester, 0);
      await _enter(tester, 'Street or PO box', '77 Elm Street');
      // Back and "Discard" within the pause (lookupPause is 1 s).
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pump();
      await tester.pump(lookupPause * 3);
      await tester.pumpAndSettle();
      expect(find.text('Edit property'), findsNothing);
      expect(app.addressLookup.requests, isEmpty);
    });

    testWidgets('QA S04-44 reading 4 (as built): on Add property, a blank '
        'card checked and then left over an emptied physical address is no '
        'change: Back closes with no dialog and nothing is saved', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Street address', _ranchStreet);
      await tapVisible(tester, find.text('Add owner'));
      await _tapBox(tester, 0);
      expect(_card(tester, 0), (_ranchStreet, '', 'TX', ''));
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
      await typeIn(tester, 'Street address', '');
      expect(_card(tester, 0), ('', '', '', ''));
      expect(_tile(tester, 0).value, isTrue);
      expect(errorUnder(tester, 'Name', index: 1), isNull);
      expect(_hasChanges(tester), isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(find.text('Add property'), findsWidgets);
      expect(await app.properties.getAll(), isEmpty);
    });

    testWidgets('QA S04-44 reading 5 (as built): an owner whose saved address '
        "differs only in case opens checked with the property's text, and "
        'Back closes with no dialog, leaving the saved case', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(
        app,
        owners: const [
          OwnerFields(
            name: 'Jane Doe',
            mailingStreet: '1234 county road 102',
            mailingCity: 'LLANO',
            mailingState: 'tx',
            mailingZip: '78643',
          ),
        ],
      );
      await openEdit(tester, app, property);
      expect(_tile(tester, 0).value, isTrue);
      expect(_card(tester, 0), _ranch);
      expect(_hasChanges(tester), isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(_mailing(owner), ('1234 county road 102', 'LLANO', 'tx', '78643'));
    });
  });

  group('QA S04-44 AC7: checked cards moved and removed, and the Name', () {
    testWidgets('QA S04-44 AC7: a checked card moved up stays checked and '
        'following; removing another checked card leaves the rest following; '
        'Save writes the address', (tester) async {
      useScreenSize(tester, height: 3200);
      final app = TestApp();
      final property = await _seed(
        app,
        owners: const [
          _janeAtPoBox,
          OwnerFields(
            name: 'John Doe',
            mailingStreet: _ranchStreet,
            mailingCity: 'Llano',
            mailingState: 'TX',
            mailingZip: '78643',
          ),
        ],
      );
      await openEdit(tester, app, property);
      expect(_tile(tester, 0).value, isFalse);
      expect(_tile(tester, 1).value, isTrue);
      await _tapBox(tester, 0);
      await tapVisible(tester, find.text('Move up'));
      expect(textIn(tester, 'Name', index: 1), 'John Doe');
      expect(_tile(tester, 0).value, isTrue);
      expect(_tile(tester, 1).value, isTrue);

      // Remove Jane (now second).
      await tapVisible(
        tester,
        find.widgetWithText(TextButton, 'Remove owner').at(1),
      );
      expect(_boxes, findsOneWidget);
      await typeIn(tester, 'Street address', '1236 County Road 102');
      expect(tester.takeException(), isNull);
      expect(_card(tester, 0), (
        '1236 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(owner.name, 'John Doe');
      expect(_mailing(owner), ('1236 County Road 102', 'Llano', 'TX', '78643'));
    });

    testWidgets('QA S04-44 AC7 (S04-27 AC1): a checked card whose Name is '
        'cleared shows "Enter the owner\'s name" and blocks Save; unchecked, '
        'the copied values still count; a repeated name is refused too', (
      tester,
    ) async {
      useScreenSize(tester, height: 3200);
      final app = TestApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _tapBox(tester, 0);
      await typeIn(tester, 'Name', '', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      await _tapBox(tester, 0);
      expect(_card(tester, 0), _ranch);
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
      await _tapBox(tester, 0);
      await typeIn(tester, 'Name', 'Jane Doe', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), isNull);

      // A second checked card repeating the name.
      await tapVisible(tester, find.text('Add owner'));
      await _tapBox(tester, 1);
      await typeIn(tester, 'Name', 'Jane Doe', index: 2);
      expect(errorUnder(tester, 'Name', index: 2), isNotNull);
      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(_mailing(owner), ('PO Box 12', 'Llano', 'TX', '78643'));
    });
  });

  group('QA S04-44 AC2: an invalid physical State, copied', () {
    testWidgets('QA S04-44 AC2 (as built): State "ZZ" in the physical address '
        "is copied to a checked card; both State fields show the State's "
        'error and Save is blocked; fixing the physical State fixes the card', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _tapBox(tester, 0);
      await typeIn(tester, 'State', 'zz');
      expect(_card(tester, 0), (_ranchStreet, 'Llano', 'ZZ', '78643'));
      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      expect(errorUnder(tester, 'State'), stateCodeMessage);
      expect(errorUnder(tester, 'State', index: 1), stateCodeMessage);
      expect(_mailing((await app.owners.getForProperty(property.id)).single), (
        'PO Box 12',
        'Llano',
        'TX',
        '78643',
      ));

      await typeIn(tester, 'State', 'tx');
      expect(_card(tester, 0), _ranch);
      expect(errorUnder(tester, 'State', index: 1), isNull);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      expect(_mailing((await app.owners.getForProperty(property.id)).single), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
    });
  });

  // Changed on 2026-12-05 by S04-49 AC3 (observation 89): the hint is now
  // drawn in the theme's helper-text color (onSurfaceVariant), not the
  // disabled color, so it has at least 4.5:1 against the card in both
  // themes. The names keep the old text and add the change; the box itself
  // still shows as disabled, and textContrastGuideline still passes.
  group('QA S04-44 AC1 (as built, observation 89): the reason under the '
      'disabled box is drawn in the disabled color; changed by S04-49: in '
      'onSurfaceVariant', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S04-44 AC1 (as built, observation 89): "Type the '
          "property's address above first.\" has about 2.7:1 (light) or 3.6:1 "
          '(dark) contrast against the card (${brightness.name}), under 4.5:1; '
          'textContrastGuideline skips it, as a disabled control; changed by '
          'S04-49 (observation 89): at least 4.5:1', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        await openAdd(tester, app);
        await tapVisible(tester, find.text('Add owner'));
        expect(_tile(tester, 0).enabled, isFalse);
        final hint = find.text("Type the property's address above first.");
        final color = tester
            .widget<RichText>(
              find.descendant(of: hint, matching: find.byType(RichText)),
            )
            .text
            .style!
            .color!;
        final card = find.ancestor(of: hint, matching: find.byType(Card));
        final material = tester.widget<Material>(
          find.descendant(of: card, matching: find.byType(Material)).first,
        );
        final background = material.color!;
        expect(background.a, 1.0);
        final shown = Color.alphaBlend(color, background);
        final lighter = [
          shown.computeLuminance(),
          background.computeLuminance(),
        ]..sort();
        final ratio = (lighter[1] + 0.05) / (lighter[0] + 0.05);
        // S04-49 (observation 89): onSurfaceVariant, opaque, at least
        // 4.5:1, where S04-44 as built drew it in the disabled color (alpha
        // under 0.5) at under 4.5:1.
        expect(color.a, 1.0, reason: 'not the disabled color');
        expect(
          color,
          Theme.of(tester.element(hint)).colorScheme.onSurfaceVariant,
        );
        expect(ratio, greaterThanOrEqualTo(4.5), reason: 'ratio $ratio');
        expect(_tile(tester, 0).enabled, isFalse, reason: 'still disabled');

        final handle = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      });
    }
  });

  group("QA S04-43 with S04-44: Android's navigation bar at 1.3x text", () {
    const view = GuardView(
      '360 x 640, 1.3x text, light, 48 dp bar',
      textScale: 1.3,
    );

    testWidgets("QA S04-43, S04-44 AC9: Edit property with an owner card's "
        'box checked, at 360 x 640 with 1.3x text and 3-button navigation: '
        'every control lies above the bar and a tap reaches the last, "Add '
        'owner"', (tester) async {
      await view.apply(tester);
      final world = await GuardWorld.seed();
      final surface = barSurfaces.singleWhere(
        (s) => s.name == "Edit property with an owner card's box checked",
      );
      await surface.open!(tester, world);
      expect(surface.shows, findsOneWidget);
      expect(_tile(tester, 0).value, isTrue);
      expect(_tile(tester, 1).value, isFalse);
      final last = await expectClearOfBar(tester, view, surface: surface.name);
      // 2026-12-21 (S08-2, L1): Save, in the bar at the form's foot, is now
      // the last control; "Add owner", the form's last, shows above it.
      expect('$last', contains('Save'));
      expect(
        tester.getRect(find.text('Add owner')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.widgetWithText(FilledButton, 'Save')).top,
        ),
      );
    });

    testWidgets('QA S04-43, S04-44 AC1: Add property with a new owner card '
        '(the box disabled, with its hint), at 360 x 640 with 1.3x text and '
        '3-button navigation: every control lies above the bar', (
      tester,
    ) async {
      await view.apply(tester);
      final world = await GuardWorld.seed();
      await pushThenTap(
        (_) => AppRoutes.newProperty,
        (_) => find.text('Add owner'),
      )(tester, world);
      expect(_tile(tester, 0).enabled, isFalse);
      expect(
        find.text("Type the property's address above first."),
        findsOneWidget,
      );
      final last = await expectClearOfBar(tester, view, surface: 'Add');
      // 2026-12-21 (S08-2, L1): Save, in the bar at the form's foot, is now
      // the last control; "Add owner", the form's last, shows above it.
      expect('$last', contains('Save'));
      expect(
        tester.getRect(find.text('Add owner')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.widgetWithText(FilledButton, 'Save')).top,
        ),
      );
    });
  });
}
