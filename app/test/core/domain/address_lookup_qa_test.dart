// QA S04-1: edge cases of the address lookup's pure rules (AC1 to AC3),
// beyond the developer's tables.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';

LookupPlace us({
  String? number,
  String? name,
  String? city,
  String? state = 'Texas',
  String? zip,
  String? country = 'US',
  double? lat,
  double? lng,
}) => LookupPlace(
  streetNumber: number,
  streetName: name,
  city: city,
  state: state,
  postalCode: zip,
  countryCode: country,
  latitude: lat,
  longitude: lng,
);

List<AddressSuggestion> suggest(
  List<LookupPlace> places,
  Address typed, {
  bool keepPoints = true,
}) => suggestionsFrom(places, typed: typed, keepPoints: keepPoints);

void main() {
  group('QA S04-1 AC1: lookupQuery edges', () {
    test('QA S04-1 AC1: exactly 6 characters needs two words; 5 with two '
        'words is null', () {
      expect(lookupQuery(street: '12 Elm'), '12 Elm');
      expect(lookupQuery(street: '123456'), isNull);
      expect(lookupQuery(street: '1 Elm'), isNull);
      expect(lookupQuery(street: '1  Elm'), isNull, reason: 'collapsed');
    });

    test('QA S04-1 AC1: tabs and newlines count as spaces, so a pasted '
        'street still splits into words', () {
      expect(
        lookupQuery(street: '1234\tCounty\nRoad 102', state: 'TX'),
        '1234 County Road 102, TX',
      );
      expect(lookupQuery(street: '\t\n '), isNull);
    });

    test('QA S04-1 AC1: emoji and accents count as the user sees them', () {
      // 5 user-perceived characters: null; 6: a query.
      expect(lookupQuery(street: '👨‍👩‍👧 Elm'), isNull);
      expect(lookupQuery(street: '👨‍👩‍👧 Elms'), '👨‍👩‍👧 Elms');
      expect(lookupQuery(street: 'Rúa Ñu'), 'Rúa Ñu');
    });

    test('QA S04-1 AC1: the State is cleaned into capitals and a 9-digit '
        'ZIP gets its hyphen in the query', () {
      expect(
        lookupQuery(
          street: '1234 county rd 102',
          city: 'llano',
          state: 'tx',
          zip: '786431234',
        ),
        '1234 county rd 102, llano, TX 78643-1234',
      );
    });

    test('QA S04-1 AC1: a blank street is no query, whatever else is '
        'typed', () {
      expect(lookupQuery(street: '', state: 'TX'), isNull);
      expect(
        lookupQuery(street: '', city: 'Llano', state: 'TX', zip: '78643'),
        isNull,
      );
    });
  });

  group('QA S04-1 AC2: suggestionsFrom edges', () {
    const typed = Address(street: '1234 county rd 102', state: 'TX');

    test('QA S04-1 AC2: a place with a number but no street name keeps the '
        'typed street, and has no point', () {
      final s = suggest([
        us(number: '99', city: 'Llano', lat: 30.7, lng: -98.6),
      ], typed).single;
      expect(s.address.street, '1234 county rd 102');
      expect(s.address.city, 'Llano');
      expect(s.point, isNull);
    });

    test("QA S04-1 AC2: the place's own number wins over the typed one", () {
      final s = suggest([
        us(number: '1236', name: 'County Road 102', city: 'Llano'),
      ], typed).single;
      expect(s.address.street, '1236 County Road 102');
    });

    test('QA S04-1 AC2: a blank or spaces-only street name counts as '
        'none', () {
      for (final name in ['', '   ']) {
        final s = suggest([
          us(number: '1', name: name, city: 'Llano', lat: 30.7, lng: -98.6),
        ], typed).single;
        expect(s.address.street, '1234 county rd 102', reason: '"$name"');
        expect(s.point, isNull, reason: '"$name"');
      }
    });

    test('QA S04-1 AC2: a point at (0, 0) is in range; with keepPoints '
        'false no point is kept', () {
      expect(
        suggest([
          us(number: '1', name: 'Main St', lat: 0, lng: 0),
        ], typed).single.point,
        GeoPoint(0, 0),
      );
      expect(
        suggest(
          [us(number: '1', name: 'Main St', lat: 30.7, lng: -98.6)],
          typed,
          keepPoints: false,
        ).single.point,
        isNull,
      );
    });

    test('QA S04-1 AC2: a lower-case country code "us" is the US', () {
      expect(
        suggest([us(number: '1', name: 'Main St', country: 'us')], typed),
        hasLength(1),
      );
    });

    test('QA S04-1 AC2: places equal to the typed address, dropped places '
        'and repeats never count towards the 3', () {
      const full = Address(
        street: '1 Main St',
        city: 'Llano',
        state: 'TX',
        zip: '78643',
      );
      final s = suggest([
        us(number: '1', name: 'main st', city: 'llano', zip: '78643'),
        us(number: '2', name: 'Main St', city: 'Llano', country: 'MX'),
        us(number: '3', name: 'Main St', city: 'Llano', zip: '78643'),
        us(number: '3', name: 'MAIN ST', city: 'Llano', zip: '78643'),
        us(number: '4', name: 'Main St', city: 'Llano', zip: '78643'),
        us(number: '5', name: 'Main St', city: 'Llano', zip: '78643'),
        us(number: '6', name: 'Main St', city: 'Llano', zip: '78643'),
      ], full);
      expect(
        [for (final x in s) x.address.street],
        ['3 Main St', '4 Main St', '5 Main St'],
      );
    });

    test('QA S04-1 AC2: a very long street name: 200 user-perceived '
        'characters is kept, 201 is dropped', () {
      // "1 " and 198 accented letters is 200.
      expect(suggest([us(number: '1', name: 'é' * 198)], typed), hasLength(1));
      expect(suggest([us(number: '1', name: 'é' * 199)], typed), isEmpty);
    });

    test('QA S04-1 AC2: with no typed street, a town-only place gives a '
        'suggestion with no street, and nothing throws', () {
      final s = suggest([
        us(city: 'Llano', zip: '78643'),
      ], const Address(state: 'TX')).single;
      expect(
        s.address,
        const Address(city: 'Llano', state: 'TX', zip: '78643'),
      );
      expect(s.point, isNull);
    });

    test('QA S04-1 AC2: a place in another state inside the Texas box is '
        'shown with its own state (design 4.1)', () {
      final s = suggest([
        us(number: '1', name: 'Main St', city: 'Hobbs', state: 'New Mexico'),
      ], typed).single;
      expect(s.address.state, 'NM');
    });

    test('QA S04-1 AC2: today, a typed ordinal street ("1st St") with a '
        'place that has no number doubles the ordinal (D04-1)', () {
      // Pins the current behavior that D04-1 reports; delete this test
      // when D04-1 is fixed (the skipped test below then runs).
      final s = suggest([
        us(name: '1st Street', city: 'Llano', zip: '78643'),
      ], const Address(street: '1st St Llano', state: 'TX')).single;
      expect(s.address.street, '1st 1st Street');
    });

    test('QA S04-1 AC2 D04-1: a typed street that starts with an ordinal '
        '("1st St") is not a house number', () {
      for (final (typedStreet, name) in [
        ('1st St Llano', '1st Street'),
        ('2nd street', '2nd Street'),
        ('3rd St', '3rd Street'),
        ('4th Ave', '4th Avenue'),
        ('21st St', '21st Street'),
      ]) {
        final s = suggest([
          us(name: name, city: 'Llano', zip: '78643'),
        ], Address(street: typedStreet, state: 'TX')).single;
        expect(s.address.street, name, reason: typedStreet);
      }
      // A house number with one letter is still a number.
      expect(
        suggest(
          [us(name: 'Main Street')],
          const Address(street: '1234B main', state: 'TX'),
        ).single.address.street,
        '1234B Main Street',
      );
    }, skip: 'D04-1');
  });

  group('QA S04-1 AC3: usStateCode edges', () {
    test('QA S04-1 AC3: inner spaces and tabs collapse; abbreviations and '
        'partial names are null', () {
      expect(usStateCode('New  Mexico'), 'NM');
      expect(usStateCode('\tTexas\n'), 'TX');
      expect(usStateCode('Tex.'), isNull);
      expect(usStateCode('Tex'), isNull);
      expect(usStateCode('State of Texas'), isNull);
      expect(usStateCode('T X'), isNull);
    });

    test('QA S04-1 AC3: every name in usStateNames gives a code that '
        'stateError accepts', () {
      for (final MapEntry(key: name, value: code) in usStateNames.entries) {
        expect(usStateCode(name), code);
        expect(stateError(code), isNull, reason: name);
      }
    });
  });
}
