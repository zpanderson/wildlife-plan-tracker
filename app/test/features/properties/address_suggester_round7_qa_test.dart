// QA round 7 (v0.4.0) for S04-27 AC2, on `AddressSuggester` itself with
// `FakeAddressLookup`: after an "unavailable" answer, nothing but a user
// action ([AddressSuggester.userEdited] or [AddressSuggester.userReturned])
// ever starts a request, each action starts at most one, and nothing
// loops. Events that aren't the user's: time passing, the lookup coming
// back or being replaced, "Hide suggestions" and the form closing.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';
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

/// A lookup whose first `find` throws (an error is "unavailable"), and
/// which then answers with [_llano].
class _ThrowsOnce implements AddressLookup {
  final queries = <String>[];

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<AddressLookupResult> find(String query, {GeoBounds? within}) async {
    queries.add(query);
    if (queries.length == 1) throw StateError('no signal');
    return const AddressLookupFound([_llano]);
  }
}

/// A suggester for an address with the prefilled State "TX", with
/// [lookup], disposed at the test's end.
(AddressSuggester, List<TextEditingController>) _suggester(
  AddressLookup lookup,
) {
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
  return (suggester, controllers);
}

List<String> _queries(FakeAddressLookup lookup) => [
  for (final request in lookup.requests) request.query,
];

/// The street typed and its pause passed: the first request, answered
/// "unavailable".
Future<(AddressSuggester, FakeAddressLookup)> _unavailable(
  WidgetTester tester,
) async {
  final lookup = FakeAddressLookup()..fail(_query);
  final (suggester, controllers) = _suggester(lookup);
  controllers[0].text = _street;
  suggester.userEdited(AddressPart.street);
  await tester.pump(lookupPause);
  await tester.pump();
  expect(_queries(lookup), [_query]);
  return (suggester, lookup);
}

void main() {
  group('QA S04-27 AC2: no request without a user action', () {
    testWidgets('QA S04-27 AC2: after "unavailable", none of these asks '
        'anything: the network back, ten minutes, the lookup set to null and '
        'back, replaced by another, and "Hide suggestions"', (tester) async {
      final (suggester, lookup) = await _unavailable(tester);
      lookup.answer(_query, const [_llano]);
      await tester.pump(const Duration(minutes: 10));
      suggester.lookup = null;
      await tester.pump(const Duration(seconds: 5));
      suggester.lookup = lookup;
      await tester.pump(const Duration(seconds: 5));
      suggester.hide();
      await tester.pump(const Duration(seconds: 5));
      final other = FakeAddressLookup()..answer(_query, const [_llano]);
      suggester.lookup = other;
      await tester.pump(const Duration(minutes: 10));
      expect(_queries(lookup), [_query]);
      expect(other.requests, isEmpty);
      expect(suggester.suggestions, isEmpty);
    });

    testWidgets('QA S04-27 AC2: a lookup that throws counts as "unavailable": '
        'returning asks once more and shows the answer, and nothing more is '
        'asked by itself', (tester) async {
      final lookup = _ThrowsOnce();
      final (suggester, controllers) = _suggester(lookup);
      controllers[0].text = _street;
      suggester.userEdited(AddressPart.street);
      await tester.pump(lookupPause);
      await tester.pump();
      expect(lookup.queries, [_query]);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(minutes: 1));
      expect(lookup.queries, [_query]);

      suggester.userReturned(AddressPart.city);
      await tester.pump(lookupPause);
      await tester.pump();
      expect(lookup.queries, [_query, _query]);
      expect(suggester.suggestions, hasLength(1));
      expect(suggester.shownPart, AddressPart.city);
      // Suggestions are remembered: returning asks nothing (S04-3 AC2).
      suggester.userReturned(AddressPart.street);
      await tester.pump(const Duration(minutes: 1));
      expect(lookup.queries, [_query, _query]);
    });

    testWidgets('QA S04-27 AC2: with the lookup unavailable every time, '
        'each return asks exactly once, and an hour with no action asks '
        'nothing: it never loops', (tester) async {
      final (suggester, lookup) = await _unavailable(tester);
      for (var i = 1; i <= 5; i++) {
        suggester.userReturned(AddressPart.values[i % 3]);
        await tester.pump(lookupPause);
        await tester.pump();
        expect(lookup.requests, hasLength(1 + i), reason: 'return $i');
        await tester.pump(const Duration(minutes: 1));
        expect(lookup.requests, hasLength(1 + i), reason: 'after return $i');
      }
      await tester.pump(const Duration(hours: 1));
      expect(lookup.requests, hasLength(6));
    });

    testWidgets('QA S04-27 AC2: many returns within one pause ask once, '
        'lookupPause after the last, and the list goes under the last part '
        'returned to', (tester) async {
      final (suggester, lookup) = await _unavailable(tester);
      lookup.answer(_query, const [_llano]);
      for (final part in [
        AddressPart.city,
        AddressPart.stateZip,
        AddressPart.street,
        AddressPart.stateZip,
      ]) {
        suggester.userReturned(part);
        await tester.pump(const Duration(milliseconds: 600));
      }
      expect(_queries(lookup), [_query]);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(_queries(lookup), [_query, _query]);
      expect(suggester.shownPart, AddressPart.stateZip);
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(lookup), [_query, _query]);
    });

    testWidgets('QA S04-27 AC2: a return while the first request runs asks '
        'nothing, even when that request then comes back "unavailable"; '
        'the next return asks once more', (tester) async {
      final lookup = FakeAddressLookup()
        ..fail(_query)
        ..holding = true;
      final (suggester, controllers) = _suggester(lookup);
      controllers[0].text = _street;
      suggester.userEdited(AddressPart.street);
      await tester.pump(lookupPause);
      expect(lookup.heldQueries, [_query]);
      suggester.userReturned(AddressPart.city);
      await tester.pump(lookupPause);
      lookup.release(_query);
      await tester.pump();
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(lookup), [_query]);

      suggester.userReturned(AddressPart.city);
      await tester.pump(lookupPause);
      expect(_queries(lookup), [_query, _query]);
      lookup.release(_query);
      await tester.pump();
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(lookup), [_query, _query]);
    });

    testWidgets('QA S04-27 AC2: a return on a query not yet asked changes '
        "nothing: the typing's own pause asks it, once, on time", (
      tester,
    ) async {
      final (suggester, lookup) = await _unavailable(tester);
      final street = suggester.street..text = '1234 County Road 103';
      suggester.userEdited(AddressPart.street);
      await tester.pump(const Duration(milliseconds: 500));
      suggester.userReturned(AddressPart.city);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(_queries(lookup), [_query, '1234 County Road 103, TX']);
      expect(suggester.editedPart, AddressPart.street);
      await tester.pump(const Duration(minutes: 1));
      expect(lookup.requests, hasLength(2));
      expect(street.text, '1234 County Road 103');
    });

    testWidgets('QA S04-27 AC2: no return asks anything when nothing was '
        'asked yet, with no lookup, or once the form has closed', (
      tester,
    ) async {
      final lookup = FakeAddressLookup();
      final (fresh, controllers) = _suggester(lookup);
      controllers[0].text = _street;
      fresh.userReturned(AddressPart.street);
      await tester.pump(const Duration(minutes: 1));
      expect(lookup.requests, isEmpty, reason: 'nothing asked yet');

      final (suggester, failing) = await _unavailable(tester);
      suggester.lookup = null;
      suggester.userReturned(AddressPart.street);
      await tester.pump(const Duration(minutes: 1));
      suggester.lookup = failing;
      await tester.pump(const Duration(minutes: 1));
      expect(failing.requests, hasLength(1), reason: 'no lookup');

      suggester.userReturned(AddressPart.street);
      await tester.pump(const Duration(milliseconds: 500));
      suggester.close();
      await tester.pump(const Duration(minutes: 1));
      suggester.userReturned(AddressPart.street);
      await tester.pump(const Duration(minutes: 1));
      expect(failing.requests, hasLength(1), reason: 'closed');
    });

    testWidgets('QA S04-27 AC2: a pause on the same text while a re-ask runs, '
        'which then gets suggestions, asks nothing more', (tester) async {
      final (suggester, lookup) = await _unavailable(tester);
      lookup.holding = true;
      suggester.userReturned(AddressPart.street);
      await tester.pump(lookupPause);
      expect(lookup.heldQueries, [_query]);
      suggester.userEdited(AddressPart.street);
      await tester.pump(lookupPause);
      lookup
        ..answer(_query, const [_llano])
        ..release(_query);
      await tester.pump();
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(lookup), [_query, _query]);
      expect(suggester.suggestions, hasLength(1));
    });
  });
}
