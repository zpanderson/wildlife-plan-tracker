// S04-1 AC1 to AC3: the address lookup's pure rules (design 4.1).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';

/// A US place with the parts given.
LookupPlace usPlace({
  String? number,
  String? name,
  String? city,
  String? state = 'Texas',
  String? zip,
  String? country = 'US',
  double? lat,
  double? lng,
  String? county,
}) => LookupPlace(
  streetNumber: number,
  streetName: name,
  city: city,
  state: state,
  postalCode: zip,
  countryCode: country,
  latitude: lat,
  longitude: lng,
  county: county,
);

const typedLlano = Address(
  street: '1234 county rd 102 llano',
  city: '',
  state: 'TX',
  zip: '',
);

/// The Llano county road place, with a point.
LookupPlace llanoPlace({String? number = '1234'}) => usPlace(
  number: number,
  name: 'County Road 102',
  city: 'Llano',
  zip: '78643',
  lat: 30.751024,
  lng: -98.675413,
);

List<AddressSuggestion> suggest(
  List<LookupPlace> places, {
  Address typed = typedLlano,
  bool keepPoints = true,
}) => suggestionsFrom(places, typed: typed, keepPoints: keepPoints);

void main() {
  group('S04-1: the constants', () {
    test('S04-1: the pause, timeout, lengths and the Texas box are named', () {
      expect(lookupPause, const Duration(seconds: 1));
      expect(lookupTimeout, const Duration(seconds: 6));
      expect(minLookupLength, 6);
      expect(maxSuggestions, 3);
      expect(lookupResultsAsked, 5);
      expect(
        texasLookupBounds,
        GeoBounds(
          southWest: GeoPoint(25.8, -106.7),
          northEast: GeoPoint(36.6, -93.5),
        ),
      );
      // Llano and the corners of Texas are inside it.
      expect(texasLookupBounds.contains(GeoPoint(30.75, -98.67)), isTrue);
      expect(texasLookupBounds.contains(GeoPoint(25.9, -97.4)), isTrue);
      expect(texasLookupBounds.contains(GeoPoint(36.5, -103.0)), isTrue);
      expect(texasLookupBounds.contains(GeoPoint(31.8, -106.6)), isTrue);
    });
  });

  group('S04-1 AC1: lookupQuery', () {
    final cases =
        <
          ({
            String name,
            String street,
            String city,
            String state,
            String zip,
            String? query,
          })
        >[
          (
            name: 'a full address',
            street: '1234 County Road 102',
            city: 'Llano',
            state: 'TX',
            zip: '78643',
            query: '1234 County Road 102, Llano, TX 78643',
          ),
          (
            name: '"12 Elm" is 6 characters and two words',
            street: '12 Elm',
            city: '',
            state: 'TX',
            zip: '',
            query: '12 Elm, TX',
          ),
          (
            name: '"CR 10" is 5 characters',
            street: 'CR 10',
            city: 'Llano',
            state: 'TX',
            zip: '78643',
            query: null,
          ),
          (
            name: '"CountyRoad102" is one word',
            street: 'CountyRoad102',
            city: 'Llano',
            state: 'TX',
            zip: '78643',
            query: null,
          ),
          (
            name: 'a blank city and ZIP',
            street: '1234 County Road 102',
            city: '',
            state: 'TX',
            zip: '',
            query: '1234 County Road 102, TX',
          ),
          (
            name: 'blanks of spaces count as blank',
            street: '1234 County Road 102',
            city: '   ',
            state: 'TX',
            zip: ' ',
            query: '1234 County Road 102, TX',
          ),
          (
            name: 'a blank State',
            street: '1234 County Road 102',
            city: 'Llano',
            state: '',
            zip: '78643',
            query: '1234 County Road 102, Llano, 78643',
          ),
          (
            name: 'a blank State and ZIP',
            street: '1234 County Road 102',
            city: 'Llano',
            state: '',
            zip: '',
            query: '1234 County Road 102, Llano',
          ),
          (
            name: 'inner spaces collapsed and ends trimmed',
            street: '  1234   County  Road 102 ',
            city: ' Llano ',
            state: ' TX ',
            zip: '78643',
            query: '1234 County Road 102, Llano, TX 78643',
          ),
          (
            name: '"CR  10" is still 5 characters once collapsed',
            street: '  CR    10  ',
            city: '',
            state: 'TX',
            zip: '',
            query: null,
          ),
          (
            name: 'a blank street',
            street: '   ',
            city: 'Llano',
            state: 'TX',
            zip: '78643',
            query: null,
          ),
          (
            name: 'characters are counted as the user sees them',
            street: 'É́ Elm',
            city: '',
            state: '',
            zip: '',
            query: null,
          ),
          (
            name: 'a PO box',
            street: 'PO Box 12',
            city: 'Llano',
            state: 'TX',
            zip: '78643',
            query: 'PO Box 12, Llano, TX 78643',
          ),
        ];
    for (final c in cases) {
      test('S04-1 AC1: ${c.name}', () {
        expect(
          lookupQuery(
            street: c.street,
            city: c.city,
            state: c.state,
            zip: c.zip,
          ),
          c.query,
        );
      });
    }

    test('S04-1 AC1: the query joins as Address.oneLine does', () {
      const address = Address(
        street: '1234 County Road 102',
        city: 'Llano',
        state: 'TX',
        zip: '78643',
      );
      expect(
        lookupQuery(
          street: address.street!,
          city: address.city!,
          state: address.state!,
          zip: address.zip!,
        ),
        address.oneLine,
      );
    });

    test('S04-3 AC1: a street over 200 or a city over 100 user-perceived '
        "characters (the form's own limits) gives no query; at the limits it "
        'does', () {
      final street200 = '1 ${'é' * 198}';
      final street201 = '1 ${'é' * 199}';
      final city100 = 'C' * 100;
      final city101 = 'C' * 101;
      expect(lookupQuery(street: street200, state: 'TX'), isNotNull);
      expect(lookupQuery(street: street201, state: 'TX'), isNull);
      expect(
        lookupQuery(street: '1234 County Road 102', city: city100),
        isNotNull,
      );
      expect(
        lookupQuery(street: '1234 County Road 102', city: city101),
        isNull,
      );
      // User-perceived characters: 101 family emoji is over the limit.
      expect(
        lookupQuery(street: '1234 County Road 102', city: '👨‍👩‍👧' * 100),
        isNotNull,
      );
      expect(
        lookupQuery(street: '1234 County Road 102', city: '👨‍👩‍👧' * 101),
        isNull,
      );
      // The limit is the form's: spaces around the text don't count.
      expect(lookupQuery(street: '  $street200  ', state: 'TX'), isNotNull);
    });
  });

  group('S04-1 AC2: suggestionsFrom', () {
    group('S04-1 AC2: country', () {
      test('S04-1 AC2: a place outside the US is dropped', () {
        expect(suggest([usPlace(name: 'Main St', country: 'MX')]), isEmpty);
      });

      test('S04-1 AC2: a place with no country code is dropped', () {
        expect(suggest([usPlace(name: 'Main St', country: null)]), isEmpty);
        expect(suggest([usPlace(name: 'Main St', country: ' ')]), isEmpty);
      });

      test('S04-1 AC2: a US place is kept', () {
        expect(
          suggest([llanoPlace()]).single.address.street,
          '1234 County Road 102',
        );
      });
    });

    group('S04-1 AC2: street', () {
      test('S04-1 AC2: a number and a street name give both', () {
        final s = suggest([llanoPlace()]).single;
        expect(s.address.street, '1234 County Road 102');
      });

      test('S04-1 AC2: a street name with no number keeps the typed '
          'number at the start of the street', () {
        final s = suggest([llanoPlace(number: null)]).single;
        expect(s.address.street, '1234 County Road 102');
      });

      test('S04-1 AC2: a typed number with a letter ("1234B") is kept', () {
        final s = suggest([
          llanoPlace(number: null),
        ], typed: const Address(street: '1234B county road 102', state: 'TX'));
        expect(s.single.address.street, '1234B County Road 102');
      });

      test('S04-1 AC2: with no typed number, the name alone', () {
        final s = suggest([
          llanoPlace(number: null),
        ], typed: const Address(street: 'county road 102', state: 'TX')).single;
        expect(s.address.street, 'County Road 102');
      });

      test('S04-1 AC2: with no street name, the street as typed', () {
        final s = suggest([
          usPlace(number: '1234', city: 'Llano', zip: '78643'),
        ]).single;
        expect(s.address.street, '1234 county rd 102 llano');
        expect(s.address.city, 'Llano');
      });
    });

    group('S04-1 AC2: city', () {
      test("S04-1 AC2: the place's locality", () {
        expect(suggest([llanoPlace()]).single.address.city, 'Llano');
      });

      test('S04-1 AC2: with no locality, the city as typed, never the '
          'county', () {
        final s = suggest(
          [
            usPlace(
              number: '1234',
              name: 'County Road 102',
              county: 'Llano County',
              zip: '78643',
            ),
          ],
          typed: const Address(
            street: '1234 county rd 102',
            city: 'Castell',
            state: 'TX',
          ),
        ).single;
        expect(s.address.city, 'Castell');
        final noCity = suggest([
          usPlace(
            number: '1234',
            name: 'County Road 102',
            county: 'Llano County',
          ),
        ]).single;
        expect(noCity.address.city, isNull);
      });
    });

    group('S04-1 AC2: state', () {
      for (final state in ['TX', 'Texas', 'TEXAS', 'texas', ' Texas ', 'tx']) {
        test('S04-1 AC2: "$state" gives TX', () {
          final s = suggest([
            usPlace(number: '1234', name: 'County Road 102', state: state),
          ], typed: const Address(street: '1234 county rd 102', state: 'OK'));
          expect(s.single.address.state, 'TX');
        });
      }

      test('S04-1 AC2: a state it doesn\'t know ("Tejas") leaves the typed '
          'one', () {
        final s = suggest([
          usPlace(number: '1234', name: 'County Road 102', state: 'Tejas'),
        ], typed: const Address(street: '1234 county rd 102', state: 'tx'));
        expect(s.single.address.state, 'TX');
      });

      test('S04-1 AC2: another state\'s name gives its code', () {
        final s = suggest([
          usPlace(number: '1', name: 'Main St', state: 'New Mexico'),
        ]);
        expect(s.single.address.state, 'NM');
      });
    });

    group('S04-1 AC2: ZIP', () {
      test('S04-1 AC2: a postal code that fails zipError ("7864") leaves '
          'the typed one', () {
        final s = suggest(
          [usPlace(number: '1234', name: 'County Road 102', zip: '7864')],
          typed: const Address(
            street: '1234 county rd 102',
            state: 'TX',
            zip: '78643',
          ),
        );
        expect(s.single.address.zip, '78643');
      });

      test('S04-1 AC2: "78643-1234" is kept', () {
        final s = suggest([
          usPlace(number: '1234', name: 'County Road 102', zip: '78643-1234'),
        ]);
        expect(s.single.address.zip, '78643-1234');
      });

      test('S04-1 AC2: a 9-digit postal code gets its hyphen '
          '(cleanAddress)', () {
        final s = suggest([
          usPlace(number: '1234', name: 'County Road 102', zip: '786431234'),
        ]);
        expect(s.single.address.zip, '78643-1234');
      });

      test('S04-1 AC2: no postal code leaves the typed one', () {
        final s = suggest(
          [usPlace(number: '1234', name: 'County Road 102')],
          typed: const Address(
            street: '1234 county rd 102',
            state: 'TX',
            zip: '78643',
          ),
        );
        expect(s.single.address.zip, '78643');
      });
    });

    group('S04-1 AC2: point', () {
      test('S04-1 AC2: a street name and a latitude and longitude in range '
          'give a point', () {
        expect(
          suggest([llanoPlace()]).single.point,
          GeoPoint(30.751024, -98.675413),
        );
      });

      test('S04-1 AC2: the ends of the ranges are in range', () {
        for (final (lat, lng) in [(90.0, 180.0), (-90.0, -180.0)]) {
          final s = suggest([
            usPlace(number: '1', name: 'Main St', lat: lat, lng: lng),
          ]);
          expect(s.single.point, GeoPoint(lat, lng), reason: '$lat, $lng');
        }
      });

      test('S04-1 AC2: a town-only place keeps the typed street and has no '
          'point', () {
        final s = suggest([
          usPlace(city: 'Llano', zip: '78643', lat: 30.75, lng: -98.67),
        ]).single;
        expect(s.address.street, '1234 county rd 102 llano');
        expect(s.address.city, 'Llano');
        expect(s.point, isNull);
      });

      test('S04-1 AC2: a missing latitude or longitude gives no point', () {
        expect(
          suggest([usPlace(number: '1', name: 'Main St', lng: -98.6)])
              .single
              .point,
          isNull,
        );
        expect(
          suggest([usPlace(number: '1', name: 'Main St', lat: 30.7)])
              .single
              .point,
          isNull,
        );
      });

      test('S04-1 AC2: out of range or not finite gives no point', () {
        for (final (lat, lng) in [
          (90.5, -98.0),
          (-91.0, -98.0),
          (30.0, 180.5),
          (30.0, -181.0),
          (double.nan, -98.0),
          (30.0, double.infinity),
          (double.negativeInfinity, -98.0),
        ]) {
          final s = suggest([
            usPlace(number: '1', name: 'Main St', lat: lat, lng: lng),
          ]);
          expect(s.single.point, isNull, reason: '$lat, $lng');
        }
      });

      test("S04-1 AC2: keepPoints false (an owner's mailing address) gives "
          'no point', () {
        final s = suggest([
          llanoPlace(),
          usPlace(number: '9', name: 'Main St', lat: 30.7, lng: -98.6),
        ], keepPoints: false);
        expect(s, hasLength(2));
        expect(s.every((x) => x.point == null), isTrue);
      });
    });

    group('S04-1 AC2: dropped', () {
      const typedFull = Address(
        street: '1234 County Road 102',
        city: 'Llano',
        state: 'TX',
        zip: '78643',
      );

      test('S04-1 AC2: a suggestion equal to the typed address (ignoring '
          'case) with no point is dropped', () {
        expect(
          suggest([
            usPlace(
              number: '1234',
              name: 'county road 102',
              city: 'LLANO',
              zip: '78643',
            ),
          ], typed: typedFull),
          isEmpty,
        );
        // With keepPoints false, a point can't be added either.
        expect(
          suggest([llanoPlace()], typed: typedFull, keepPoints: false),
          isEmpty,
        );
      });

      test('S04-1 AC2: equal to the typed address both cleaned', () {
        expect(
          suggest(
            [
              usPlace(
                number: '1234',
                name: 'County Road 102',
                city: 'Llano',
                zip: '78643',
              ),
            ],
            typed: const Address(
              street: '  1234  County Road 102 ',
              city: ' Llano',
              state: 'tx',
              zip: '78643 ',
            ),
          ),
          isEmpty,
        );
      });

      test('S04-1 AC2: equal to the typed address but adding a point is '
          'kept', () {
        final s = suggest([llanoPlace()], typed: typedFull).single;
        expect(s.address, typedFull);
        expect(s.point, isNotNull);
      });

      test("S04-1 AC2: a repeat of an earlier suggestion's address "
          '(ignoring case) is dropped', () {
        final s = suggest([
          llanoPlace(),
          usPlace(
            number: '1234',
            name: 'COUNTY ROAD 102',
            city: 'llano',
            zip: '78643',
            lat: 30.8,
            lng: -98.7,
          ),
          usPlace(number: '1', name: 'Main St', city: 'Llano', zip: '78643'),
        ]);
        expect(
          [for (final x in s) x.address.street],
          ['1234 County Road 102', '1 Main St'],
        );
        expect(s.first.point, GeoPoint(30.751024, -98.675413));
      });

      test('S04-1 AC2: a street over 200 or a city over 100 characters is '
          'dropped', () {
        expect(
          suggest([usPlace(number: '1', name: 'A ${'b' * 199}')]),
          isEmpty,
        );
        expect(
          suggest([usPlace(number: '1', name: 'Main St', city: 'C' * 101)]),
          isEmpty,
        );
        // At the limits, kept.
        expect(
          suggest([usPlace(number: '1', name: 'A${'b' * 197}')]),
          hasLength(1),
        );
        expect(
          suggest([usPlace(number: '1', name: 'Main St', city: 'C' * 100)]),
          hasLength(1),
        );
      });
    });

    test('S04-1 AC2: at most 3, in the lookup\'s order', () {
      final s = suggest([
        for (var i = 1; i <= 5; i++)
          usPlace(number: '$i', name: 'Main St', city: 'Llano'),
      ]);
      expect(
        [for (final x in s) x.address.street],
        ['1 Main St', '2 Main St', '3 Main St'],
      );
      expect(maxSuggestions, 3);
    });

    test('S04-1 AC2: dropped places don\'t count towards the 3', () {
      final s = suggest([
        usPlace(number: '1', name: 'Main St', country: 'CA'),
        usPlace(number: '2', name: 'Main St'),
        usPlace(number: '2', name: 'MAIN ST'),
        usPlace(number: '3', name: 'Main St'),
        usPlace(number: '4', name: 'Main St'),
        usPlace(number: '5', name: 'Main St'),
      ]);
      expect(
        [for (final x in s) x.address.street],
        ['2 Main St', '3 Main St', '4 Main St'],
      );
    });

    test("S04-1 AC2: every suggestion's address is cleanAddress's output and "
        'passes the form\'s checks', () {
      final places = [
        llanoPlace(),
        usPlace(
          number: ' 12 ',
          name: '  Elm   St ',
          city: ' Llano  ',
          zip: '786431234',
        ),
        usPlace(name: 'Ranch Road 152', city: 'Castell', state: 'tx'),
        usPlace(city: 'Kingsland', zip: '78639'),
        usPlace(number: '7', name: 'Oak', state: 'Tejas', zip: '7864'),
      ];
      final typed = const Address(
        street: ' 4 ranch rd 152 ',
        city: 'castell ',
        state: 'tx',
        zip: '78609',
      );
      final s = suggest(places, typed: typed);
      expect(s, hasLength(3));
      for (final x in s) {
        final a = x.address;
        expect(
          cleanAddress(
            street: a.street,
            city: a.city,
            state: a.state,
            zip: a.zip,
          ),
          a,
        );
        expect(streetError(a.street ?? ''), isNull);
        expect(cityError(a.city ?? ''), isNull);
        expect(stateError(a.state ?? ''), isNull);
        expect(zipError(a.zip ?? ''), isNull);
      }
      expect(
        s[1].address,
        const Address(
          street: '12 Elm St',
          city: 'Llano',
          state: 'TX',
          zip: '78643-1234',
        ),
      );
    });

    test('S04-1 AC2: a typed State or ZIP the form refuses, with nothing '
        'from the place to replace it, is dropped', () {
      // Assumption (handoff): rather than offer an address the form
      // would refuse.
      expect(
        suggest([
          usPlace(number: '1', name: 'Main St', state: null),
        ], typed: const Address(street: '1 main st', state: 'Tejas')),
        isEmpty,
      );
      expect(
        suggest([
          usPlace(number: '1', name: 'Main St'),
        ], typed: const Address(street: '1 main st', state: 'TX', zip: '7864')),
        isEmpty,
      );
    });

    test('S04-1 AC2: no places give no suggestions', () {
      expect(suggest(const []), isEmpty);
    });
  });

  group('S04-1 AC3: usStateCode', () {
    test('S04-1 AC3: every code in usStateCodes, in any case, gives itself '
        'in capitals', () {
      for (final code in usStateCodes) {
        expect(usStateCode(code), code);
        expect(usStateCode(code.toLowerCase()), code);
        expect(usStateCode('${code[0]}${code[1].toLowerCase()}'), code);
        expect(usStateCode('  $code '), code);
      }
    });

    const names = {
      'Alabama': 'AL', 'Alaska': 'AK', 'Arizona': 'AZ', 'Arkansas': 'AR', //
      'California': 'CA', 'Colorado': 'CO', 'Connecticut': 'CT',
      'Delaware': 'DE', 'Florida': 'FL', 'Georgia': 'GA', 'Hawaii': 'HI',
      'Idaho': 'ID', 'Illinois': 'IL', 'Indiana': 'IN', 'Iowa': 'IA',
      'Kansas': 'KS', 'Kentucky': 'KY', 'Louisiana': 'LA', 'Maine': 'ME',
      'Maryland': 'MD', 'Massachusetts': 'MA', 'Michigan': 'MI',
      'Minnesota': 'MN', 'Mississippi': 'MS', 'Missouri': 'MO',
      'Montana': 'MT', 'Nebraska': 'NE', 'Nevada': 'NV',
      'New Hampshire': 'NH', 'New Jersey': 'NJ', 'New Mexico': 'NM',
      'New York': 'NY', 'North Carolina': 'NC', 'North Dakota': 'ND',
      'Ohio': 'OH', 'Oklahoma': 'OK', 'Oregon': 'OR', 'Pennsylvania': 'PA',
      'Rhode Island': 'RI', 'South Carolina': 'SC', 'South Dakota': 'SD',
      'Tennessee': 'TN', 'Texas': 'TX', 'Utah': 'UT', 'Vermont': 'VT',
      'Virginia': 'VA', 'Washington': 'WA', 'West Virginia': 'WV',
      'Wisconsin': 'WI', 'Wyoming': 'WY',
      'District of Columbia': 'DC',
      'American Samoa': 'AS', 'Guam': 'GU',
      'Northern Mariana Islands': 'MP', 'Puerto Rico': 'PR',
      'U.S. Virgin Islands': 'VI',
    };

    test('S04-1 AC3: the 50 states, DC and the five territories by name, '
        'in any case and with spaces trimmed, give their codes', () {
      expect(names, hasLength(56));
      expect(names.values.toSet(), hasLength(56));
      for (final MapEntry(key: name, value: code) in names.entries) {
        expect(usStateCodes, contains(code));
        expect(usStateCode(name), code, reason: name);
        expect(usStateCode(name.toUpperCase()), code, reason: name);
        expect(usStateCode(name.toLowerCase()), code, reason: name);
        expect(usStateCode('  $name  '), code, reason: name);
      }
      expect(usStateCode('new mexico'), 'NM');
      expect(usStateCode('United States Virgin Islands'), 'VI');
      expect(usStateCode('Virgin Islands'), 'VI');
    });

    test('S04-1 AC3: anything else gives null', () {
      for (final text in [
        '',
        '   ',
        'Tejas',
        'T',
        'TXX',
        'XX',
        'New',
        'Mexico',
        'Llano County',
        'United States',
        'Ontario',
        'ON',
      ]) {
        expect(usStateCode(text), isNull, reason: '"$text"');
      }
    });
  });
}
