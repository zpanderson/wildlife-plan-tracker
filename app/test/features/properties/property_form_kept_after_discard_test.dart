// D04-19, observation 129 (S04-35 AC13): Add property, discarded by a
// tapped Home reminder's "Discard" before a form under it whose discard
// throws, is usable again, and its address suggestions with it: the
// physical address and an owner card's mailing address each ask again
// after the user's next edit, and a card following the property's address
// still asks nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart' show formGuardsOf;
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _llano = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102',
  city: 'Llano',
  state: 'Texas',
  postalCode: '78643',
  countryCode: 'US',
  latitude: 30.750912,
  longitude: -98.675401,
);
const _llanoLine = '1234 County Road 102, Llano, TX 78643';

Finder get _form => find.byType(PropertyFormScreen);

/// Types [text] into [label]'s [index]th field, with no settling.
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

/// Lets [lookupPause] pass, and the answers that came in show.
Future<void> _pausePast(WidgetTester tester) async {
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
}

List<String> _queries(TestApp app) => [
  for (final request in app.addressLookup.requests) request.query,
];

/// A guard under the form, registered now: it answers "Discard", and its
/// discard throws.
Object _throwingUnder(WidgetTester tester, List<String> log) {
  final owner = Object();
  formGuardsOf(tester).register(
    owner,
    FormGuard(
      ask: () async => true,
      discard: () async {
        log.add('discard under');
        throw StateError('under: a file not deleted');
      },
      kept: () => log.add('kept under'),
    ),
  );
  return owner;
}

void main() {
  group('D04-19, observation 129: Add property kept after the registry '
      'discarded it', () {
    testWidgets('D04-19, observation 129: once the reminder is dropped, the '
        'physical address and an owner\'s mailing address suggest again '
        'after the user\'s next edit; a card following the property\'s '
        'address asks nothing; Back then asks "Discard changes?"', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup.answer('1234 County Road 102, TX', [_llano]);
      await openAdd(tester, app);
      final log = <String>[];
      final under = _throwingUnder(tester, log);
      await _enter(tester, 'Name', 'Hill Ranch');
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Name', 'Jane Doe', index: 1);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Name', 'John Doe', index: 2);
      await _enter(tester, 'Street address', '1234 County Road');
      await _pausePast(tester);
      expect(_queries(app), ['1234 County Road, TX']);
      // The second card follows the property's address (S04-44).
      final boxes = find.byKey(const ValueKey('owner-at-property'));
      await tester.ensureVisible(boxes.at(1));
      await tester.pumpAndSettle();
      await tester.tap(boxes.at(1));
      await tester.pumpAndSettle();
      expect(textIn(tester, 'Street or PO box', index: 1), '1234 County Road');

      final asked = formGuardsOf(tester)
          .mayReplaceStack()
          .then<Object?>((_) => null, onError: (Object e) => e);
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(await asked, isA<StateError>());
      await tester.pumpAndSettle();
      expect(log, ['discard under', 'kept under']);
      formGuardsOf(tester).unregister(under);
      expect(_form, findsOneWidget);
      expect(textIn(tester, 'Name'), 'Hill Ranch');

      // The physical address asks again, and its list shows; the second
      // card follows it and asks nothing.
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_queries(app), [
        '1234 County Road, TX',
        '1234 County Road 102, TX',
      ]);
      expect(find.text(_llanoLine), findsOneWidget);
      expect(
        textIn(tester, 'Street or PO box', index: 1),
        '1234 County Road 102',
      );

      // The first card's mailing address asks again.
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _pausePast(tester);
      expect(_queries(app), [
        '1234 County Road, TX',
        '1234 County Road 102, TX',
        '500 Main Street, TX',
      ]);
      await tester.pump(lookupPause * 3);
      expect(app.addressLookup.requests, hasLength(3));

      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(_form, findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
