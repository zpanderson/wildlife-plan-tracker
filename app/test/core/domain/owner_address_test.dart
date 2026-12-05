// S04-40 (O39): an owner's mailing address keeps a State typed on its own
// (`cleanOwnerAddress`), while the property's physical address keeps
// S03-29 AC2 (`cleanAddress`, unchanged). S04-44 AC4: `sameAddress`, the
// rule that opens an owner card with "Mailing address is the property's
// address" checked. Pure Dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';

void main() {
  group('S04-40 AC1: cleanOwnerAddress', () {
    test('S04-40 AC1: with street, city and ZIP blank, a State of its own is '
        'kept trimmed and in capitals: "CO", "co" and " co " give "CO"', () {
      for (final state in ['CO', 'co', ' co ', '\tCo\n']) {
        expect(
          cleanOwnerAddress(state: state),
          const Address(state: 'CO'),
          reason: '"$state"',
        );
        expect(
          cleanOwnerAddress(street: ' ', city: '', state: state, zip: '  '),
          const Address(state: 'CO'),
          reason: '"$state" with blank parts',
        );
      }
    });

    test('S04-40 AC1: only "TX" ("tx", " TX ") or an empty State gives an '
        'empty address, as today', () {
      for (final state in ['TX', 'tx', ' TX ', '', '   ', null]) {
        final address = cleanOwnerAddress(
          street: '',
          city: ' ',
          state: state,
          zip: '',
        );
        expect(address.isEmpty, isTrue, reason: '"$state"');
      }
    });

    test("S04-40 AC1: with a street, city or ZIP it is cleanAddress's "
        'result, unchanged', () {
      final cases = [
        (street: ' 77  Elm Street ', city: null, state: 'co', zip: null),
        (street: null, city: 'Denver', state: ' co ', zip: null),
        (street: null, city: null, state: 'CO', zip: '802021234'),
        (street: '500 Main Street', city: 'Austin', state: 'tx', zip: '78701'),
        (street: '500 Main Street', city: null, state: '', zip: null),
      ];
      for (final c in cases) {
        expect(
          cleanOwnerAddress(
            street: c.street,
            city: c.city,
            state: c.state,
            zip: c.zip,
          ),
          cleanAddress(
            street: c.street,
            city: c.city,
            state: c.state,
            zip: c.zip,
          ),
          reason: '$c',
        );
      }
      expect(
        cleanOwnerAddress(city: 'Denver', state: ' co '),
        const Address(city: 'Denver', state: 'CO'),
      );
    });

    test('S04-40 AC1: a State that is not a state code alone is still kept '
        'as typed in capitals; the form blocks it first (AC5, stateError)', () {
      expect(cleanOwnerAddress(state: 'zz'), const Address(state: 'ZZ'));
      expect(stateError('zz'), isNotNull);
    });
  });

  group('S04-40 AC2: cleanAddress itself is unchanged', () {
    test('S04-40 AC2: cleanAddress(state: "CO") is still empty, so the '
        "property's physical address drops a State typed on its own "
        '(S03-29 AC2)', () {
      for (final state in ['CO', 'co', ' co ', 'OK']) {
        final address = cleanAddress(state: state);
        expect(address.isEmpty, isTrue, reason: '"$state"');
        expect(address.state, isNull, reason: '"$state"');
      }
      expect(
        cleanAddress(city: 'Llano', state: ' tx '),
        const Address(city: 'Llano', state: 'TX'),
      );
    });
  });

  group('S04-44 AC4: sameAddress', () {
    const property = Address(
      street: '1234 County Road 102',
      city: 'Llano',
      state: 'TX',
      zip: '78643',
    );

    test('S04-44 AC4: each of the four parts compared trimmed, with inner '
        'spaces collapsed and ignoring case', () {
      expect(sameAddress(property, property), isTrue);
      expect(
        sameAddress(
          const Address(
            street: '  1234   county road 102 ',
            city: 'LLANO',
            state: 'tx',
            zip: ' 78643 ',
          ),
          property,
        ),
        isTrue,
      );
      expect(
        sameAddress(
          property,
          const Address(
            street: '1234 COUNTY ROAD\t102',
            city: ' llano',
            state: 'Tx',
            zip: '78643',
          ),
        ),
        isTrue,
      );
    });

    test('S04-44 AC4: a different address is not the same', () {
      for (final other in [
        const Address(
          street: '1235 County Road 102',
          city: 'Llano',
          state: 'TX',
          zip: '78643',
        ),
        const Address(
          street: '1234 County Road 102',
          city: 'Kingsland',
          state: 'TX',
          zip: '78643',
        ),
        const Address(
          street: '1234 County Road 102',
          city: 'Llano',
          state: 'OK',
          zip: '78643',
        ),
        const Address(
          street: '1234 County Road 102',
          city: 'Llano',
          state: 'TX',
          zip: '78643-1234',
        ),
      ]) {
        expect(sameAddress(other, property), isFalse, reason: '$other');
        expect(sameAddress(property, other), isFalse, reason: '$other');
      }
    });

    test('S04-44 AC4: a part blank on one side only is not the same', () {
      for (final other in [
        const Address(city: 'Llano', state: 'TX', zip: '78643'),
        const Address(
          street: '1234 County Road 102',
          state: 'TX',
          zip: '78643',
        ),
        const Address(
          street: '1234 County Road 102',
          city: 'Llano',
          zip: '78643',
        ),
        const Address(
          street: '1234 County Road 102',
          city: 'Llano',
          state: 'TX',
        ),
        const Address(
          street: '1234 County Road 102',
          city: 'Llano',
          state: 'TX',
          zip: '  ',
        ),
      ]) {
        expect(sameAddress(other, property), isFalse, reason: '$other');
        expect(sameAddress(property, other), isFalse, reason: '$other');
      }
      // Blank on both sides is the same part.
      expect(
        sameAddress(
          const Address(city: 'Llano', state: 'TX'),
          const Address(city: 'llano', state: 'tx', zip: ' '),
        ),
        isTrue,
      );
    });

    test('S04-44 AC4: an empty address is never the same, so an empty '
        'physical address shows the box unchecked', () {
      expect(sameAddress(const Address(), const Address()), isFalse);
      expect(sameAddress(property, const Address()), isFalse);
      expect(sameAddress(const Address(), property), isFalse);
      expect(
        sameAddress(const Address(street: ' ', zip: ''), const Address()),
        isFalse,
      );
    });
  });
}
