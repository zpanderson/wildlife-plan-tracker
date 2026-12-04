// QA, Sprint 4 round 2: S04-2 AC4 and AC5 edge cases the criteria imply.
// The developer's address_point_test.dart covers each row of design 4.2's
// table; these probe the texts and addresses around them.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';

final _address = toGeoJson(PointGeometry(GeoPoint(30.7509, -98.6754)));
final _stored = GeoPoint(30.7509, -98.6754);
final _picked = GeoPoint(30.76, -98.68);

void main() {
  group('QA S04-2 AC4: propertyMapPoint', () {
    test('QA S04-2 AC4: a placed text that is blank, JSON null, an empty '
        'object or a point with extra members a newer build might add: '
        'blank and the non-points give no point and a reason and never the '
        "address's; the point with extra members is read as placed", () {
      for (final placed in ['', '   ', 'null', '{}', '[]', '"Point"']) {
        final result = propertyMapPoint(
          boundary: null,
          mapPoint: placed,
          addressPoint: _address,
        );
        expect(result.point, isNull, reason: '"$placed"');
        expect(result.source, isNull, reason: '"$placed"');
        expect(result.reason, isNotEmpty, reason: '"$placed"');
      }
      final extra = propertyMapPoint(
        boundary: null,
        mapPoint:
            '{"type":"Point","coordinates":[-98.67541,30.75102],'
            '"source":"gps"}',
        addressPoint: _address,
      );
      expect(extra.source, MapPointSource.placed);
      expect(extra.point, GeoPoint(30.75102, -98.67541));
    });

    test('QA S04-2 AC4: a boundary with no area (an empty polygon) falls '
        "through to the address's point", () {
      final result = propertyMapPoint(
        boundary: '{"type":"Polygon","coordinates":[]}',
        mapPoint: null,
        addressPoint: _address,
      );
      expect(result, PropertyMapPoint.fromAddress(_stored));
    });

    test("QA S04-2 AC4: an address's point stored in another written form "
        '(members reordered, more decimals) is still read', () {
      final result = propertyMapPoint(
        boundary: null,
        mapPoint: null,
        addressPoint:
            '{ "coordinates" : [ -98.67540000, 30.75090000 ], '
            '"type" : "Point" }',
      );
      expect(result.source, MapPointSource.address);
      expect(result.point, _stored);
    });
  });

  group('QA S04-2 AC5: sameLocality', () {
    test(
      'QA S04-2 AC5: spaces round a ZIP, a city or a state do not count',
      () {
        expect(
          sameLocality(
            const Address(zip: ' 78643 '),
            const Address(zip: '78643-1234'),
          ),
          isTrue,
        );
        expect(
          sameLocality(
            const Address(city: ' Llano ', state: 'TX '),
            const Address(city: 'llano', state: ' tx'),
          ),
          isTrue,
        );
      },
    );

    test('QA S04-2 AC5: a ZIP that is not 5 digits counts as none, so city '
        'and state decide', () {
      expect(
        sameLocality(
          const Address(city: 'Llano', state: 'TX', zip: '7864'),
          const Address(city: 'Llano', state: 'TX', zip: '78643'),
        ),
        isTrue,
      );
      expect(
        sameLocality(
          const Address(city: 'Llano', state: 'TX', zip: '7864'),
          const Address(city: 'Mason', state: 'TX', zip: '78643'),
        ),
        isFalse,
      );
    });

    test('QA S04-2 AC5: with no ZIP, a state on one side only is not the '
        'same place; no state on both sides and the same city is', () {
      expect(
        sameLocality(
          const Address(city: 'Llano', state: 'TX'),
          const Address(city: 'Llano'),
        ),
        isFalse,
      );
      expect(
        sameLocality(
          const Address(city: 'Llano'),
          const Address(city: 'Llano'),
        ),
        isTrue,
      );
    });

    test('QA S04-2 AC5: it is symmetric for every pair of these addresses', () {
      const addresses = [
        Address(),
        Address(zip: '78643'),
        Address(zip: '78643-1234'),
        Address(zip: '78639'),
        Address(city: 'Llano', state: 'TX'),
        Address(city: 'LLANO', state: 'tx', zip: '78643'),
        Address(city: 'Mason', state: 'TX', zip: '76856'),
        Address(street: '1 Main St'),
        Address(city: 'Llano'),
      ];
      for (final a in addresses) {
        for (final b in addresses) {
          expect(sameLocality(a, b), sameLocality(b, a), reason: '$a, $b');
        }
      }
    });
  });

  group('QA S04-2 AC5: addressPointOnSave', () {
    const llano = Address(
      street: '1234 County Road 102',
      city: 'Llano',
      state: 'TX',
      zip: '78643',
    );

    test('QA S04-2 AC5: a pick with a point over no stored address, then '
        'only the ZIP removed by hand: city and state still match the '
        "pick's, so the pick's point", () {
      expect(
        addressPointOnSave(
          stored: const Address(),
          storedPoint: null,
          saved: const Address(
            street: '1234 County Road 102',
            city: 'Llano',
            state: 'TX',
          ),
          picked: (address: llano, point: _picked),
        ),
        _picked,
      );
    });

    test('QA S04-2 AC5: a pick with no point, then a hand edit to another '
        'town: none (the stored place no longer matches)', () {
      expect(
        addressPointOnSave(
          stored: llano,
          storedPoint: _stored,
          saved: const Address(city: 'Mason', state: 'TX', zip: '76856'),
          picked: (address: llano, point: null),
        ),
        isNull,
      );
    });

    test('QA S04-2 AC5: a street-only address keeps no point, even saved '
        'unchanged (no ZIP and no city: never the same place)', () {
      const street = Address(street: '1 Main St');
      expect(
        addressPointOnSave(stored: street, storedPoint: _stored, saved: street),
        isNull,
      );
    });

    test('QA S04-2 AC5: the saved address unchanged keeps the stored point '
        'for every address with a ZIP or a city', () {
      for (final address in const [
        llano,
        Address(zip: '78643'),
        Address(city: 'Llano', state: 'TX'),
        Address(street: '1 Main St', city: 'Llano'),
      ]) {
        expect(
          addressPointOnSave(
            stored: address,
            storedPoint: _stored,
            saved: address,
          ),
          _stored,
          reason: '$address',
        );
      }
    });
  });
}
