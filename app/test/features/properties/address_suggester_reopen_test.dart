// D04-19, observation 129 (S04-35 AC13): `AddressSuggester.reopen`. The
// property form's discard closes its suggesters; when a tapped reminder's
// navigation is then dropped (a form under it whose discard threw), the
// form is open again and reopens them, so the user's next edit asks as
// before. A request running when it closed is answered to no one.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/features/properties/address_suggestions.dart';

import '../../support/address_lookup_fakes.dart';

const _street = '1234 County Road 102';
const _query = '1234 County Road 102, TX';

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

/// A suggester for an address with the prefilled State "TX", with
/// [lookup], disposed at the test's end; and its street field.
(AddressSuggester, TextEditingController) _suggester(FakeAddressLookup lookup) {
  final controllers = [for (var i = 0; i < 4; i++) TextEditingController()];
  controllers[2].text = 'TX';
  final suggester = AddressSuggester(
    street: controllers[0],
    city: controllers[1],
    state: controllers[2],
    zip: controllers[3],
    keepPoints: true,
  )..lookup = lookup;
  addTearDown(() {
    suggester.dispose();
    for (final controller in controllers) {
      controller.dispose();
    }
  });
  return (suggester, controllers[0]);
}

List<String> _queries(FakeAddressLookup lookup) => [
  for (final request in lookup.requests) request.query,
];

/// The user types [street] and the pause passes.
Future<void> _typeAndPause(
  WidgetTester tester,
  AddressSuggester suggester,
  TextEditingController field,
  String street,
) async {
  field.text = street;
  suggester.userEdited(AddressPart.street);
  await tester.pump(lookupPause);
  await tester.pump();
}

void main() {
  group('D04-19, observation 129: AddressSuggester.reopen', () {
    testWidgets('D04-19: closed, the user\'s edit asks nothing; reopened, '
        'the next edit asks after the pause and its answer shows', (
      tester,
    ) async {
      final lookup = FakeAddressLookup()..answer(_query, [_llano]);
      final (suggester, street) = _suggester(lookup);
      suggester.close();
      await _typeAndPause(tester, suggester, street, _street);
      expect(lookup.requests, isEmpty);

      suggester.reopen();
      await tester.pump(lookupPause * 2);
      expect(lookup.requests, isEmpty, reason: 'reopening asks nothing');
      suggester.userEdited(AddressPart.street);
      await tester.pump(lookupPause);
      await tester.pump();
      expect(_queries(lookup), [_query]);
      expect(suggester.suggestions, hasLength(1));
    });

    testWidgets('D04-19: a list showing when it closed still shows once '
        'reopened, and a pick fills the address', (tester) async {
      final lookup = FakeAddressLookup()..answer(_query, [_llano]);
      final (suggester, street) = _suggester(lookup);
      await _typeAndPause(tester, suggester, street, _street);
      expect(suggester.suggestions, hasLength(1));

      suggester
        ..close()
        ..reopen();
      expect(suggester.suggestions, hasLength(1));
      suggester.pick(suggester.suggestions.single);
      expect(suggester.suggestions, isEmpty);
      expect(suggester.picked, isNotNull);
    });

    testWidgets('D04-19: a request whose answer came while closed isn\'t '
        'taken as answered: once reopened, the user\'s next pause on the same '
        'address asks it again', (tester) async {
      final lookup = FakeAddressLookup()
        ..answer(_query, [_llano])
        ..holding = true;
      final (suggester, street) = _suggester(lookup);
      await _typeAndPause(tester, suggester, street, _street);
      expect(lookup.heldQueries, [_query]);

      suggester.close();
      lookup.release(_query);
      await tester.pump();
      expect(suggester.suggestions, isEmpty, reason: 'answered to no one');

      suggester.reopen();
      lookup.holding = false;
      suggester.userEdited(AddressPart.street);
      await tester.pump(lookupPause);
      await tester.pump();
      expect(_queries(lookup), [_query, _query]);
      expect(suggester.suggestions, hasLength(1));
    });

    testWidgets('D04-19: a request still running when it is reopened is '
        'answered to no one, and its query is asked once more', (tester) async {
      final lookup = FakeAddressLookup()
        ..answer(_query, [_llano])
        ..holding = true;
      final (suggester, street) = _suggester(lookup);
      await _typeAndPause(tester, suggester, street, _street);

      suggester
        ..close()
        ..reopen();
      lookup.release(_query);
      await tester.pump();
      expect(suggester.suggestions, isEmpty);
      expect(_queries(lookup), [_query, _query]);

      lookup.release(_query);
      await tester.pump();
      expect(suggester.suggestions, hasLength(1));
      await tester.pump(lookupPause * 3);
      expect(lookup.requests, hasLength(2), reason: 'no loop');
    });
  });
}
