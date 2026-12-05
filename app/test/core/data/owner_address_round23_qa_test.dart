// QA round 23 (S04-40, S04-44 AC4): the owner's address rule against the
// property's, the owner repository's check of a lone State, and
// `sameAddress`'s edges. Made-up names and addresses only.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';

import 'data_test_helpers.dart';

typedef _Parts = ({String? street, String? city, String? state, String? zip});

void main() {
  group('QA S04-40 AC1, AC2: cleanOwnerAddress against cleanAddress', () {
    test('QA S04-40 AC1, AC2: the two rules differ only for a lone State '
        'that is a value of its own; every other input cleans the same', () {
      // Inputs where the owner's rule must equal the property's.
      const same = <_Parts>[
        (street: null, city: null, state: null, zip: null),
        (street: '', city: ' ', state: 'TX', zip: ''),
        (street: null, city: null, state: ' tx ', zip: null),
        (street: null, city: null, state: '\t', zip: null),
        (street: '77  Elm Street', city: null, state: 'co', zip: null),
        (street: null, city: 'Denver', state: 'CO', zip: null),
        (street: null, city: null, state: 'CO', zip: '802021234'),
        (street: 'PO Box 12', city: 'Llano', state: '', zip: '78643'),
        (street: '1 Main', city: null, state: 'zz', zip: null),
      ];
      for (final p in same) {
        expect(
          cleanOwnerAddress(
            street: p.street,
            city: p.city,
            state: p.state,
            zip: p.zip,
          ),
          cleanAddress(
            street: p.street,
            city: p.city,
            state: p.state,
            zip: p.zip,
          ),
          reason: '$p',
        );
      }
      // A lone State of its own: the property drops it, the owner keeps it.
      for (final (state, kept) in [
        ('CO', 'CO'),
        (' ok ', 'OK'),
        ('Nm', 'NM'),
        (' co ', 'CO'),
        ('zz', 'ZZ'),
        ('Tex', 'TEX'),
        (' c  o ', 'C O'),
      ]) {
        expect(cleanAddress(state: state).isEmpty, isTrue, reason: state);
        expect(
          cleanOwnerAddress(street: ' ', city: '', state: state, zip: '\t'),
          Address(state: kept),
          reason: '"$state"',
        );
      }
    });

    test('QA S04-40 reading 2: every invalid lone State the owner rule keeps '
        "is one the State's own check blocks, so the form never saves it", () {
      for (final state in ['zz', 'Tex', ' c  o ', 'T X', '12', 'TXX']) {
        final kept = cleanOwnerAddress(state: state).state;
        expect(kept, isNotNull, reason: '"$state" is kept by the rule');
        expect(stateError(state), isNotNull, reason: '"$state" as typed');
        expect(stateError(kept!), isNotNull, reason: '"$kept" as cleaned');
        expect(
          ownerNameError('Jane Roe', state: state),
          isNull,
          reason: 'the Name has no error, so only the State blocks',
        );
      }
    });
  });

  group('QA S04-40 reading 2: the owner repository checks a lone State', () {
    late TestData data;

    setUp(() => data = TestData());
    tearDown(() => data.close());

    test('QA S04-40: OwnerFields with only mailing State "ZZ" breaks the '
        'State rule; with only "CO" it breaks none', () {
      expect(
        const OwnerFields(name: 'Jane Roe', mailingState: 'ZZ').problem(),
        ('mailingState', stateCodeMessage),
      );
      expect(
        const OwnerFields(name: 'Jane Roe', mailingState: 'CO').problem(),
        isNull,
      );
    });

    test('QA S04-40: setOwners refuses an owner with only State "ZZ" and '
        'writes nothing; with only "CO" it stores the State alone', () async {
      final property = await data.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await expectLater(
        data.owners.setOwners(property.id, const [
          OwnerFields(name: 'Jane Roe', mailingState: 'ZZ'),
        ]),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'mailingState'),
        ),
      );
      expect(await data.owners.getForProperty(property.id), isEmpty);

      await data.owners.setOwners(property.id, const [
        OwnerFields(name: 'Jane Roe', mailingState: 'CO'),
      ]);
      final owner = (await data.owners.getForProperty(property.id)).single;
      expect(owner.mailingState, 'CO');
      expect(owner.mailingStreet, isNull);
      expect(owner.mailingCity, isNull);
      expect(owner.mailingZip, isNull);
      final rows = await data.db
          .customSelect('SELECT mailing_state FROM property_owners')
          .get();
      expect([for (final r in rows) r.data['mailing_state']], ['CO']);
    });
  });

  group('QA S04-44 AC4: sameAddress at its edges', () {
    const ranch = Address(
      street: '1234 County Road 102',
      city: 'Llano',
      state: 'TX',
      zip: '78643',
    );

    test('QA S04-44 AC4: addresses with every part blank are never the '
        'same, whether the parts are null, empty or only spaces', () {
      const blanks = [
        Address(),
        Address(street: '', city: '', state: '', zip: ''),
        Address(street: '  ', city: '\t', state: ' ', zip: '\n'),
        Address(street: ' '),
      ];
      for (final a in blanks) {
        for (final b in blanks) {
          expect(sameAddress(a, b), isFalse, reason: '$a and $b');
        }
        expect(sameAddress(a, ranch), isFalse, reason: '$a and the ranch');
        expect(sameAddress(ranch, a), isFalse, reason: 'the ranch and $a');
      }
    });

    test('QA S04-44 AC4: a part blank on one side only differs, each part '
        'and each way round; blank as null, empty or spaces is one blank', () {
      for (final blank in [null, '', '   ']) {
        final without = [
          Address(street: blank, city: 'Llano', state: 'TX', zip: '78643'),
          Address(
            street: '1234 County Road 102',
            city: blank,
            state: 'TX',
            zip: '78643',
          ),
          Address(
            street: '1234 County Road 102',
            city: 'Llano',
            state: blank,
            zip: '78643',
          ),
          Address(
            street: '1234 County Road 102',
            city: 'Llano',
            state: 'TX',
            zip: blank,
          ),
        ];
        for (final other in without) {
          expect(sameAddress(ranch, other), isFalse, reason: '$other');
          expect(sameAddress(other, ranch), isFalse, reason: '$other');
        }
      }
      // A part blank on both sides, written differently, is the same.
      expect(
        sameAddress(
          const Address(street: 'PO Box 12', city: null, zip: '78643'),
          const Address(street: 'PO Box 12', city: '  ', zip: '78643'),
        ),
        isTrue,
      );
    });

    test('QA S04-44 AC4: a lone State on the owner is never the property: '
        'the physical address as cleaned has no lone State, and a lone '
        'State differs from a full address', () {
      for (final state in ['TX', 'tx', 'CO']) {
        final owner = cleanOwnerAddress(state: state);
        final physical = cleanAddress(state: state);
        expect(physical.isEmpty, isTrue);
        expect(sameAddress(owner, physical), isFalse, reason: state);
        expect(sameAddress(Address(state: state), ranch), isFalse);
        expect(sameAddress(ranch, Address(state: state)), isFalse);
      }
    });

    test('QA S04-44 AC4: trimmed, inner spaces (tabs too) collapsed and case '
        'ignored, in every part; punctuation and ZIP formats are not', () {
      expect(
        sameAddress(
          ranch,
          const Address(
            street: ' 1234\tcounty  ROAD 102 ',
            city: 'lLANO ',
            state: ' tx',
            zip: ' 78643',
          ),
        ),
        isTrue,
      );
      // As built: compared as text, not as places.
      expect(
        sameAddress(
          ranch,
          const Address(
            street: '1234 County Rd 102',
            city: 'Llano',
            state: 'TX',
            zip: '78643',
          ),
        ),
        isFalse,
      );
      expect(
        sameAddress(
          const Address(street: 'PO Box 12', zip: '78643-1234'),
          const Address(street: 'PO Box 12', zip: '786431234'),
        ),
        isFalse,
      );
    });
  });
}
