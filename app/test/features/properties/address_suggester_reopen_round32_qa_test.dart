// QA round 32 (v0.4.0): `AddressSuggester.reopen()` and its two fixes
// (D04-19, observation 129). The developer's address_suggester_reopen_test
// covers an edit after a reopen, a list kept, an answer that came while
// closed, and a request running at the reopen. These add: S04-3's "the
// last query isn't asked again" across a close and a reopen, S04-27 AC2's
// "unavailable" after a reopen, an "unavailable" answer that came while
// closed, the lookup and `held` given while closed (the property form's
// `_resumeLookups` order), and when the re-ask of a running request goes
// out.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/features/properties/address_suggestions.dart';

import '../../support/address_lookup_fakes.dart';

const _street = '1234 County Road 102';
const _query = '1234 County Road 102, TX';
const _other = '500 Main Street';
const _otherQuery = '500 Main Street, TX';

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

/// A suggester for an address with the prefilled State "TX", given
/// [lookup] (none when null), disposed at the test's end; and its street
/// field.
(AddressSuggester, TextEditingController) _suggester(
  FakeAddressLookup? lookup,
) {
  final controllers = [for (var i = 0; i < 4; i++) TextEditingController()];
  controllers[2].text = 'TX';
  final suggester = AddressSuggester(
    street: controllers[0],
    city: controllers[1],
    state: controllers[2],
    zip: controllers[3],
    keepPoints: true,
  );
  if (lookup != null) suggester.lookup = lookup;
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
  group('QA round 32: AddressSuggester.reopen', () {
    testWidgets('QA D04-19, S04-3: closed with no request running and '
        'reopened, the query last asked isn\'t asked again on a pause with '
        'the same text; a new text is asked once', (tester) async {
      final lookup = FakeAddressLookup()..answer(_query, [_llano]);
      final (suggester, street) = _suggester(lookup);
      await _typeAndPause(tester, suggester, street, _street);
      expect(_queries(lookup), [_query]);

      suggester
        ..close()
        ..reopen();
      await _typeAndPause(tester, suggester, street, _street);
      suggester.userReturned(AddressPart.street);
      await tester.pump(lookupPause * 2);
      expect(_queries(lookup), [_query], reason: 'answered; not asked again');

      await _typeAndPause(tester, suggester, street, _other);
      await tester.pump(lookupPause * 3);
      expect(_queries(lookup), [_query, _otherQuery]);
    });

    testWidgets('QA D04-19: a request running when the suggester closes and '
        'reopens is asked once more as soon as its answer comes, with no '
        'edit; that answer shows, and nothing more is asked after a return '
        'to the field or a pause', (tester) async {
      final lookup = FakeAddressLookup()
        ..answer(_query, [_llano])
        ..holding = true;
      final (suggester, street) = _suggester(lookup);
      await _typeAndPause(tester, suggester, street, _street);
      expect(lookup.heldQueries, [_query]);

      suggester
        ..close()
        ..reopen();
      expect(_queries(lookup), [_query], reason: 'reopening asks nothing');
      lookup.holding = false;
      lookup.release(_query);
      await tester.pump();
      await tester.pump();
      // The first answer is dropped (asked before the close); the same
      // query goes out again at once, and its answer shows.
      expect(_queries(lookup), [_query, _query]);
      expect(suggester.suggestions, hasLength(1));

      suggester.userReturned(AddressPart.street);
      await tester.pump(lookupPause * 3);
      expect(_queries(lookup), [_query, _query], reason: 'no third ask');
    });

    testWidgets('QA D04-19, S04-27 AC2: an "unavailable" answer that comes '
        'while closed is no one\'s: once reopened, a return to the field '
        'asks nothing, and the next edit asks', (tester) async {
      final lookup = FakeAddressLookup()
        ..fail(_query)
        ..holding = true;
      final (suggester, street) = _suggester(lookup);
      await _typeAndPause(tester, suggester, street, _street);

      suggester.close();
      lookup.release(_query);
      await tester.pump();
      suggester.reopen();
      lookup.holding = false;
      suggester.userReturned(AddressPart.street);
      await tester.pump(lookupPause * 2);
      expect(_queries(lookup), [_query]);

      lookup.answer(_query, [_llano]);
      suggester.userEdited(AddressPart.street);
      await tester.pump(lookupPause);
      await tester.pump();
      expect(_queries(lookup), [_query, _query]);
      expect(suggester.suggestions, hasLength(1));
    });

    testWidgets('QA D04-19, S04-27 AC2: after a reopen, an "unavailable" '
        'answer is asked once more on a return to the field, and never by '
        'itself', (tester) async {
      final lookup = FakeAddressLookup()..fail(_query);
      final (suggester, street) = _suggester(lookup);
      suggester
        ..close()
        ..reopen();
      await _typeAndPause(tester, suggester, street, _street);
      await tester.pump(lookupPause * 3);
      expect(_queries(lookup), [_query], reason: 'no loop');

      suggester.userReturned(AddressPart.street);
      await tester.pump(lookupPause);
      await tester.pump();
      expect(_queries(lookup), [_query, _query]);
      await tester.pump(lookupPause * 3);
      expect(lookup.requests, hasLength(2));
    });

    testWidgets('QA D04-19, S04-44: the lookup and "held" given while closed '
        'are ignored; given again after reopen (as the property form does), '
        'they hold: a held card asks nothing, and released, it asks on the '
        'next edit', (tester) async {
      final lookup = FakeAddressLookup()..answer(_query, [_llano]);
      final (suggester, street) = _suggester(null);
      suggester
        ..close()
        ..lookup = lookup
        ..held = true;
      expect(suggester.lookup, isNull);
      expect(suggester.held, isFalse);

      suggester
        ..reopen()
        ..lookup = lookup
        ..held = true;
      expect(suggester.lookup, same(lookup));
      expect(suggester.held, isTrue);
      await _typeAndPause(tester, suggester, street, _street);
      expect(lookup.requests, isEmpty, reason: 'held (S04-44)');

      suggester.held = false;
      await tester.pump(lookupPause * 2);
      expect(lookup.requests, isEmpty, reason: 'releasing asks nothing');
      suggester.userEdited(AddressPart.street);
      await tester.pump(lookupPause);
      await tester.pump();
      expect(_queries(lookup), [_query]);
      expect(suggester.suggestions, hasLength(1));
    });
  });
}
