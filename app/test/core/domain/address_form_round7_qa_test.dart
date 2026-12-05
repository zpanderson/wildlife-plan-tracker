// QA round 7 (v0.4.0) for S04-27's rules: AC1, an owner card's State as a
// value of its own (the developer's readings 1 and 2), and AC3, the State
// and ZIP limits in the lookup's query, counted as the form counts
// (reading 7). Pure Dart; no Flutter, network or database.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';
import 'package:wildlife_plan_tracker/core/domain/text_input.dart';

const _street = '1234 County Road 102';

void main() {
  group('QA S04-27 AC1', () {
    test('QA S04-27 AC1 (reading 2): "TX" is compared after trimming any '
        'white space, a no-break space and a tab included', () {
      for (final state in [' TX ', '\ttx', 'TX\n', '  Tx ']) {
        expect(ownerStateIsValue(state), isFalse, reason: '"$state"');
        expect(ownerCardHasValue(state: state), isFalse, reason: '"$state"');
        expect(ownerNameError('', state: state), isNull, reason: '"$state"');
      }
    });

    test('QA S04-27 AC1 (reading 2): "Tex", "T X", "TX." and "Texas" are '
        'values of their own, so a blank Name is asked for, and the State '
        'shows its own error too', () {
      for (final state in ['Tex', 'T X', 'TX.', 'Texas', 'XT']) {
        expect(ownerStateIsValue(state), isTrue, reason: '"$state"');
        expect(
          ownerNameError('', state: state),
          ownerNameRequiredMessage,
          reason: '"$state"',
        );
        expect(stateError(state), isNotNull, reason: '"$state"');
      }
    });

    test('QA S04-27 AC1: a State that is a value counts with any other '
        'field blank or only spaces, and a blank Name with "TX" and a phone '
        'still needs a name, as before', () {
      expect(
        ownerCardHasValue(
          street: '   ',
          city: '\t',
          state: 'NM',
          zip: ' ',
          phone: '  ',
        ),
        isTrue,
      );
      expect(
        ownerNameError(' ', state: 'TX', phone: '325-555-0100'),
        ownerNameRequiredMessage,
      );
      expect(ownerCardHasValue(zip: '  ', phone: '\t'), isFalse);
    });

    // Changed on 2026-12-05 for S04-40 AC7 (O39, the owner's answer to
    // Q182): the cleanAddress checks stay, since that is the property's
    // rule (S03-29 AC2, unchanged for the property, S04-40 AC2); the
    // owner's rule, cleanOwnerAddress, keeps the State (S04-40 AC1). The
    // name was "… clean to no mailing address, so the State isn't saved".
    test('QA S04-27 AC1 (reading 1 replaced by S04-40, O39): only State '
        '"CO" cleans to no address by the property\'s rule (cleanAddress), '
        'and to State "CO" alone by the owner\'s (cleanOwnerAddress)', () {
      expect(ownerNameError('Jane Roe', state: 'CO'), isNull);
      final address = cleanAddress(state: 'CO');
      expect(address.isEmpty, isTrue);
      expect(address.state, isNull);
      final owner = cleanOwnerAddress(state: 'CO');
      expect(owner, const Address(state: 'CO'));
      expect(owner.street, isNull);
      expect(owner.city, isNull);
      expect(owner.zip, isNull);
    });
  });

  group('QA S04-27 AC3', () {
    test('QA S04-27 AC3 (reading 7): for every State and ZIP length from 0 '
        "to 14, no query exactly when the form's own length check fails", () {
      for (var n = 0; n <= 14; n++) {
        final state = 'A' * n;
        expect(
          lookupQuery(street: _street, state: state) == null,
          maxLengthError(state, maxLookupStateLength) != null,
          reason: 'State of $n',
        );
        final zip = '7' * n;
        expect(
          lookupQuery(street: _street, zip: zip) == null,
          maxLengthError(zip, maxLookupZipLength) != null,
          reason: 'ZIP of $n',
        );
      }
      expect(maxLookupStateLength, 2);
      expect(maxLookupZipLength, 10);
    });

    test('QA S04-27 AC3 (reading 7): white space around a State or ZIP, a '
        'no-break space and a tab included, is not counted; inner spaces '
        'are', () {
      expect(lookupQuery(street: _street, state: ' TX\t'), isNotNull);
      expect(lookupQuery(street: _street, zip: '\t78643-1234 '), isNotNull);
      expect(lookupQuery(street: _street, state: 'T X'), isNull);
      expect(lookupQuery(street: _street, zip: '78643  1234'), isNull);
      // 10 with one inner space: within the limit, though not a ZIP.
      expect(lookupQuery(street: _street, zip: '78643 1234'), isNotNull);
    });

    test('QA S04-27 AC3: a State or ZIP over its limit gives no query '
        'whatever the other parts are, and a valid street and city with a '
        'State at its limit still do', () {
      expect(
        lookupQuery(street: _street, city: 'Llano', state: 'TXX', zip: '78643'),
        isNull,
      );
      expect(
        lookupQuery(
          street: _street,
          city: 'Llano',
          state: 'TX',
          zip: '78643-12345',
        ),
        isNull,
      );
      expect(
        lookupQuery(street: _street, city: 'Llano', state: 'TX', zip: '78643'),
        '1234 County Road 102, Llano, TX 78643',
      );
    });

    test('QA S04-27 AC3 (observation 33, today): a State or ZIP within the '
        "length limits that the form can't save is still sent: AC3 names "
        'only the lengths', () {
      expect(stateError('ZZ'), isNotNull);
      expect(lookupQuery(street: _street, state: 'ZZ'), isNotNull);
      expect(zipError('78643 1234'), isNotNull);
      expect(lookupQuery(street: _street, zip: '78643 1234'), isNotNull);
      expect(zipError('ABCDE'), isNotNull);
      expect(lookupQuery(street: _street, zip: 'ABCDE'), isNotNull);
    });
  });
}
