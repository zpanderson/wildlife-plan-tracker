// S03-29 AC1, AC2, AC7 and AC11's rule: the property and owner details
// TPWD's forms ask for (O16).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

String chars(int n) => 'a' * n;

void main() {
  group('S03-29 AC1: the validators', () {
    test('S03-29 AC1: each length rule at its boundary, with section 1\'s '
        'message', () {
      final cases = <(String, String? Function(String), int, String)>[
        (
          'Location',
          locationDescriptionError,
          500,
          'Use 500 characters or fewer',
        ),
        (
          'High fence note',
          highFenceNoteError,
          500,
          'Use 500 characters or fewer',
        ),
        (
          'Legal description',
          legalDescriptionError,
          10000,
          'Use 10,000 characters or fewer',
        ),
        ('Street', streetError, 200, 'Use 200 characters or fewer'),
        ('City', cityError, 100, 'Use 100 characters or fewer'),
        ('Phone', phoneError, 30, 'Use 30 characters or fewer'),
      ];
      for (final (label, error, max, message) in cases) {
        expect(error(chars(max)), isNull, reason: '$label at $max');
        expect(error(chars(max + 1)), message, reason: '$label at ${max + 1}');
        expect(error(''), isNull, reason: '$label empty');
        // Lengths count characters as the user sees them, after trimming.
        expect(error('  ${chars(max)}  '), isNull, reason: '$label trimmed');
        expect(error('🦌' * max), isNull, reason: '$label emoji');
      }
    });

    test('S03-29 AC1: State takes a 2-letter US postal code in any case', () {
      for (final valid in ['TX', 'tx', 'ok', 'DC', 'PR', 'AE', '', '  ']) {
        expect(stateError(valid), isNull, reason: valid);
      }
      for (final invalid in ['Tex', 'T', 'ZZ', 'T1']) {
        expect(
          stateError(invalid),
          'Use a 2-letter state code, such as TX',
          reason: invalid,
        );
      }
      // The 50 states, DC, the territories and the military codes.
      expect(usStateCodes, hasLength(59));
      for (final code in ['AS', 'GU', 'MP', 'VI', 'AA', 'AP', 'WY', 'HI']) {
        expect(stateError(code), isNull, reason: code);
      }
    });

    test('S03-29 AC1: ZIP takes 5 digits, or ZIP+4 with or without the '
        'hyphen', () {
      for (final valid in ['78643', '78643-1234', '786431234', '']) {
        expect(zipError(valid), isNull, reason: valid);
      }
      for (final invalid in [
        '7864',
        '786430',
        '78643-12',
        '78643 1234',
        'ABCDE',
      ]) {
        expect(
          zipError(invalid),
          'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234',
          reason: invalid,
        );
      }
    });

    test('S03-29 AC1: an owner\'s name is required when another field has a '
        'value, and a card with every field blank gives null', () {
      expect(ownerNameError(''), isNull);
      expect(ownerNameError('  ', phone: '  '), isNull);
      // The prefilled "TX" alone doesn't count (AC2).
      expect(ownerNameError('', state: 'TX'), isNull);
      for (final other in <String? Function()>[
        () => ownerNameError('', street: 'PO Box 12'),
        () => ownerNameError('', city: 'Llano'),
        () => ownerNameError('', zip: '78643'),
        () => ownerNameError('', phone: '325-555-0100'),
        () => ownerNameError(' ', city: 'Llano', state: 'TX'),
      ]) {
        expect(other(), "Enter the owner's name");
      }
    });

    test('S03-29 AC1: the 100-character and repeat rules are S02-7\'s '
        'ownerError, unchanged', () {
      for (final (name, earlier) in [
        (chars(100), <String>[]),
        (chars(101), <String>[]),
        ('jane  doe', ['Jane Doe']),
        ('Jane Doe', ['John Doe']),
      ]) {
        expect(
          ownerNameError(name, city: 'Llano', earlier: earlier),
          ownerError(name, earlier: earlier),
          reason: name,
        );
      }
      expect(ownerNameError(chars(101)), 'Use 100 characters or fewer');
      expect(
        ownerNameError('JANE DOE', earlier: ['Jane Doe']),
        'This owner is already listed',
      );
    });
  });

  group('S03-29 AC2: cleanAddress and the multi-line fields', () {
    test('S03-29 AC2: values are trimmed, inner spaces collapsed, blanks '
        'null, the state upper-cased and a 9-digit ZIP hyphenated', () {
      expect(
        cleanAddress(
          street: '  1234   County Road  102 ',
          city: ' Llano ',
          state: ' tx ',
          zip: '786431234',
        ),
        const Address(
          street: '1234 County Road 102',
          city: 'Llano',
          state: 'TX',
          zip: '78643-1234',
        ),
      );
      expect(
        cleanAddress(street: '', city: 'Llano', state: '', zip: ' 78643 '),
        const Address(city: 'Llano', zip: '78643'),
      );
      expect(cleanAddress(zip: '78643-1234').zip, '78643-1234');
    });

    test('S03-29 AC2: the state is null when street, city and ZIP are all '
        'blank, so the prefilled "TX" alone is never saved', () {
      final address = cleanAddress(
        street: ' ',
        city: '',
        state: 'TX',
        zip: '  ',
      );
      expect(address, const Address());
      expect(address.isEmpty, isTrue);
      expect(cleanAddress(state: 'CO').state, isNull);
      // An address outside the US: street and city, no state or ZIP.
      expect(
        cleanAddress(street: '10 Downing St', city: 'London', state: ''),
        const Address(street: '10 Downing St', city: 'London'),
      );
    });

    test('S03-29 AC2: Location, Legal description and High fence note are '
        'trimmed only, blank to null', () {
      expect(
        cleanMultiline('  North of  Llano\n  on FM 152  '),
        'North of  Llano\n  on FM 152',
      );
      expect(cleanMultiline(' \n '), isNull);
      expect(cleanMultiline(null), isNull);
    });

    test('S03-29 AC13: an address on one line leaves out parts not set', () {
      expect(
        const Address(
          street: '1234 County Road 102',
          city: 'Llano',
          state: 'TX',
          zip: '78643',
        ).oneLine,
        '1234 County Road 102, Llano, TX 78643',
      );
      expect(
        const Address(street: 'PO Box 12', city: 'Llano', state: 'TX').oneLine,
        'PO Box 12, Llano, TX',
      );
      expect(
        const Address(city: 'Llano', zip: '78643').oneLine,
        'Llano, 78643',
      );
      expect(const Address().oneLine, isNull);
    });
  });

  group('S03-29 AC7: highFenceAdvice', () {
    test('S03-29 AC7: "Partial" with a blank note gives an info '
        'Recommendation with no link', () {
      for (final note in [null, '', '   ']) {
        final advice = highFenceAdvice(HighFence.partial, note);
        expect(
          advice,
          const Advice.recommendation(
            "TPWD's wildlife management plan form asks you to describe a "
            'partial high fence.',
            level: AdviceLevel.info,
          ),
          reason: '$note',
        );
        expect(advice!.referenceId, isNull);
        expect(advice.link, isNull);
      }
    });

    test('S03-29 AC7: every other combination gives null', () {
      expect(highFenceAdvice(HighFence.partial, 'East side only'), isNull);
      for (final fence in [null, HighFence.yes, HighFence.no]) {
        for (final note in [null, '', 'A note']) {
          expect(highFenceAdvice(fence, note), isNull, reason: '$fence $note');
        }
      }
    });
  });

  group('S03-29 AC3, AC11, AC25: additional counties', () {
    test('S03-29 AC11, AC25: withoutCounty takes the County out of the '
        'additional counties, keeping the order', () {
      expect(withoutCounty(['48053', '48299', '48411'], '48299'), [
        '48053',
        '48411',
      ]);
      expect(withoutCounty(['48053'], '48299'), ['48053']);
      // With no County (it was cleared), the list stays as it is.
      expect(withoutCounty(['48053', '48411'], null), ['48053', '48411']);
    });

    test('S03-29 AC3: additionalCountiesError refuses a code that isn\'t 48 '
        'and 3 digits, a repeat, or the County\'s code', () {
      expect(additionalCountiesError(const []), isNull);
      expect(
        additionalCountiesError(['48053', '48411'], countyFips: '48299'),
        isNull,
      );
      expect(additionalCountiesError(['4805']), isNotNull);
      expect(additionalCountiesError(['47053']), isNotNull);
      expect(additionalCountiesError(['48053', '48053']), isNotNull);
      expect(
        additionalCountiesError(['48299'], countyFips: '48299'),
        isNotNull,
      );
    });

    test('S03-29 notes (D16): additional counties are read tolerantly and '
        'shown without a repeat or the County', () {
      expect(readAdditionalCounties('["48053","48411"]'), ['48053', '48411']);
      for (final odd in [null, '', 'not json', '{"a":1}', '[1,2]', '"48053"']) {
        expect(readAdditionalCounties(odd), isEmpty, reason: '$odd');
      }
      expect(
        shownAdditionalCounties(['48053', '48299', '48053', '48411'], '48299'),
        ['48053', '48411'],
      );
      expect(writeAdditionalCounties(['48053']), '["48053"]');
    });
  });
}
