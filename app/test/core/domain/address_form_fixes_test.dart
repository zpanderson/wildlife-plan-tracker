// S04-27: the address form's rules. AC1, an owner card's State as a value
// of its own (carried-over item 5, observation 161); AC3, the State and ZIP
// limits in the lookup's query (triage R8.7).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';

void main() {
  group('S04-27 AC1: an owner card\'s State', () {
    test('S04-27 AC1: a State is a value when, trimmed, it is neither empty '
        'nor "TX" in any case', () {
      for (final state in ['CO', 'co', ' OK ', 'Tex', 'T X', 'NM']) {
        expect(ownerStateIsValue(state), isTrue, reason: '"$state"');
      }
      for (final state in ['', '   ', 'TX', 'tx', 'Tx', ' tX ', '\tTX\n']) {
        expect(ownerStateIsValue(state), isFalse, reason: '"$state"');
      }
    });

    test('S04-27 AC1: a card whose only change is State "CO" has a value; '
        'one with only "TX" or an empty State has none', () {
      expect(ownerCardHasValue(state: 'CO'), isTrue);
      expect(ownerCardHasValue(state: ' co '), isTrue);
      expect(ownerCardHasValue(state: 'TX'), isFalse);
      expect(ownerCardHasValue(state: 'tx'), isFalse);
      expect(ownerCardHasValue(state: ''), isFalse);
      expect(ownerCardHasValue(state: '  ', phone: ' '), isFalse);
      // The other fields count as before (S03-29 AC1).
      expect(ownerCardHasValue(street: 'PO Box 12', state: 'TX'), isTrue);
      expect(ownerCardHasValue(city: 'Llano', state: ''), isTrue);
      expect(ownerCardHasValue(zip: '78643'), isTrue);
      expect(ownerCardHasValue(phone: '325-555-0100'), isTrue);
    });

    test('S04-27 AC1: with only State "CO", a blank Name shows "Enter the '
        'owner\'s name" (a data validation, NFR-15)', () {
      expect(ownerNameError('', state: 'CO'), "Enter the owner's name");
      expect(ownerNameError('  ', state: 'co'), "Enter the owner's name");
      expect(ownerNameError('Jane Roe', state: 'CO'), isNull);
    });

    test('S04-27 AC1: with only the prefilled "TX", or an empty State, a '
        'blank Name has no error, so the card is dropped as before (S03-29 '
        'AC2)', () {
      for (final state in ['TX', 'tx', ' TX ', '', '  ']) {
        expect(ownerNameError('', state: state), isNull, reason: '"$state"');
      }
    });

    test('S04-27 AC1: the cleaned address is unchanged: a State alone is '
        'still no address (S03-29 AC2)', () {
      expect(cleanAddress(state: 'CO').isEmpty, isTrue);
      expect(cleanAddress(state: 'TX').isEmpty, isTrue);
    });
  });

  group('S04-27 AC3: lookupQuery\'s State and ZIP limits', () {
    const street = '1234 County Road 102';

    test('S04-27 AC3: a State over 2 user-perceived characters gives no '
        'query; at 2 it does', () {
      expect(
        lookupQuery(street: street, city: 'Llano', state: 'TX'),
        '1234 County Road 102, Llano, TX',
      );
      expect(lookupQuery(street: street, state: 'T'), isNotNull);
      expect(lookupQuery(street: street, state: 'TXS'), isNull);
      expect(lookupQuery(street: street, state: 'Texas'), isNull);
      expect(lookupQuery(street: street, state: 'T X'), isNull);
    });

    test('S04-27 AC3: a ZIP over 10 user-perceived characters gives no '
        'query; at 10 it does, and a partly typed ZIP still does', () {
      expect(
        lookupQuery(street: street, state: 'TX', zip: '78643-1234'),
        '1234 County Road 102, TX 78643-1234',
      );
      expect(lookupQuery(street: street, zip: '786'), isNotNull);
      expect(lookupQuery(street: street, zip: '78643-12345'), isNull);
      expect(lookupQuery(street: street, zip: '786431234567'), isNull);
    });

    test('S04-27 AC3: counted as the form counts: trimmed, in '
        'user-perceived characters', () {
      // Spaces around the text don't count.
      expect(lookupQuery(street: street, state: '  TX  '), isNotNull);
      expect(
        lookupQuery(street: street, zip: '  78643-1234  '),
        '1234 County Road 102, 78643-1234',
      );
      // "É" written as E and a combining accent is one character.
      expect(lookupQuery(street: street, state: 'ÉX'), isNotNull);
      expect(lookupQuery(street: street, state: 'ÉXY'), isNull);
      expect(lookupQuery(street: street, zip: '7864${'3́' * 6}'), isNotNull);
      expect(lookupQuery(street: street, zip: '7864${'3́' * 7}'), isNull);
    });

    test('S04-27 AC3: the street and city limits stay as S04-3 AC1 has '
        'them, and a blank State or ZIP is no limit', () {
      expect(lookupQuery(street: '1 ${'é' * 199}', state: 'TX'), isNull);
      expect(lookupQuery(street: street, city: 'C' * 101), isNull);
      expect(lookupQuery(street: street, state: '', zip: ''), street);
    });
  });
}
