// S04-2 AC4 and AC5: the map point's new order (D22), and the rule that
// keeps an address's point with its address (design 4.2).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

final _rectangle = [
  p(30.00, -98.00),
  p(30.00, -97.99),
  p(30.01, -97.99),
  p(30.01, -98.00),
];

final _boundary = toGeoJson(AreaGeometry.ring(_rectangle));
final _placed = toGeoJson(PointGeometry(p(30.75102, -98.67541)));
final _address = toGeoJson(PointGeometry(p(30.7509, -98.6754)));

/// Texts this version can't read as a point (D16).
final _unreadable = [
  'not json',
  '{"type":"Point","coordinates":[-98,95]}',
  '{"type":"Curve","coordinates":[]}',
  toGeoJson(AreaGeometry.ring(_rectangle)),
];

/// Texts this version can't read as a boundary.
final _unreadableBoundaries = [
  'not json',
  '{"type":"Curve","coordinates":[]}',
  toGeoJson(PointGeometry(p(30, -98))),
];

const _llano = Address(
  street: '1234 County Road 102',
  city: 'Llano',
  state: 'TX',
  zip: '78643',
);

void main() {
  group('S04-2 AC4: propertyMapPoint, first that applies', () {
    test('S04-2 AC4: a readable boundary gives its inner point, "From the '
        'property boundary", whatever points are stored', () {
      for (final (placed, address) in [
        (null, null),
        (_placed, null),
        (null, _address),
        (_placed, _address),
        ('not json', 'not json'),
      ]) {
        final result = propertyMapPoint(
          boundary: _boundary,
          mapPoint: placed,
          addressPoint: address,
        );
        expect(result, PropertyMapPoint.fromBoundary(p(30.005, -97.995)));
        expect(result.source, MapPointSource.boundary);
      }
    });

    test('S04-2 AC4: with no boundary, the placed point comes before the '
        "address's", () {
      for (final address in [null, _address, 'not json']) {
        expect(
          propertyMapPoint(
            boundary: null,
            mapPoint: _placed,
            addressPoint: address,
          ),
          PropertyMapPoint.placed(p(30.75102, -98.67541)),
          reason: address,
        );
      }
    });

    test("S04-2 AC4: with no boundary and no placed point, the address's "
        'point, "From the address (approximate)"', () {
      final result = propertyMapPoint(
        boundary: null,
        mapPoint: null,
        addressPoint: _address,
      );
      expect(result, PropertyMapPoint.fromAddress(p(30.7509, -98.6754)));
      expect(result.source, MapPointSource.address);
      expect(result.reason, isNull);
    });

    test('S04-2 AC4: none gives no point and no reason ("Not placed")', () {
      final result = propertyMapPoint(
        boundary: null,
        mapPoint: null,
        addressPoint: null,
      );
      expect(result, const PropertyMapPoint.none());
      expect(result.source, isNull);
      expect(result.reason, isNull);
    });

    test("S04-2 AC4: a boundary this version can't read falls through, to "
        "the placed point or the address's", () {
      for (final boundary in _unreadableBoundaries) {
        expect(
          propertyMapPoint(
            boundary: boundary,
            mapPoint: _placed,
            addressPoint: _address,
          ).source,
          MapPointSource.placed,
          reason: boundary,
        );
        expect(
          propertyMapPoint(
            boundary: boundary,
            mapPoint: null,
            addressPoint: _address,
          ).source,
          MapPointSource.address,
          reason: boundary,
        );
      }
    });

    test("S04-2 AC4: a placed point that can't be read gives no point and a "
        "reason, and does not fall through to the address's point", () {
      for (final placed in _unreadable) {
        final result = propertyMapPoint(
          boundary: null,
          mapPoint: placed,
          addressPoint: _address,
        );
        expect(result.point, isNull, reason: placed);
        expect(result.source, isNull, reason: placed);
        expect(result.reason, isNotEmpty, reason: placed);
      }
    });

    test("S04-2 AC4: an address's point that can't be read, with no placed "
        'point, gives no point and a reason', () {
      for (final address in _unreadable) {
        final result = propertyMapPoint(
          boundary: null,
          mapPoint: null,
          addressPoint: address,
        );
        expect(result.point, isNull, reason: address);
        expect(result.source, isNull, reason: address);
        expect(result.reason, isNotEmpty, reason: address);
      }
    });

    test('S04-2 AC4: it never throws, whatever the three texts hold', () {
      final texts = [null, _boundary, _placed, _address, '', ..._unreadable];
      for (final boundary in texts) {
        for (final placed in texts) {
          for (final address in texts) {
            expect(
              () => propertyMapPoint(
                boundary: boundary,
                mapPoint: placed,
                addressPoint: address,
              ),
              returnsNormally,
            );
          }
        }
      }
    });
  });

  group('S04-2 AC5: sameLocality', () {
    test('S04-2 AC5: the same 5-digit ZIP is the same place; ZIP+4 added to '
        'the same ZIP too; another 5-digit ZIP is not', () {
      expect(sameLocality(_llano, const Address(zip: '78643')), isTrue);
      expect(sameLocality(_llano, const Address(zip: '78643-1234')), isTrue);
      expect(
        sameLocality(
          const Address(zip: '78643-1234'),
          const Address(zip: '78643-9999'),
        ),
        isTrue,
      );
      // The ZIP decides when both have one, whatever the cities say.
      expect(
        sameLocality(
          _llano,
          const Address(city: 'Llano', state: 'TX', zip: '78639'),
        ),
        isFalse,
      );
      expect(
        sameLocality(
          const Address(city: 'Llano', zip: '78643'),
          const Address(city: 'Kingsland', zip: '78643'),
        ),
        isTrue,
      );
    });

    test('S04-2 AC5: with no ZIP on either side, the same city and state, '
        'ignoring case, are the same place; another city or state is not', () {
      const llano = Address(city: 'Llano', state: 'TX');
      expect(
        sameLocality(llano, const Address(city: 'LLANO', state: 'tx')),
        isTrue,
      );
      expect(
        sameLocality(llano, const Address(city: 'Mason', state: 'TX')),
        isFalse,
      );
      expect(
        sameLocality(llano, const Address(city: 'Llano', state: 'OK')),
        isFalse,
      );
      // A ZIP on one side only: the city and state decide.
      expect(
        sameLocality(_llano, const Address(city: 'llano', state: 'TX')),
        isTrue,
      );
    });

    test('S04-2 AC5: otherwise not the same: no ZIP on both and a city '
        'missing', () {
      expect(sameLocality(const Address(), const Address()), isFalse);
      expect(
        sameLocality(
          const Address(street: '1 Main St', state: 'TX'),
          const Address(street: '1 Main St', state: 'TX'),
        ),
        isFalse,
      );
      expect(
        sameLocality(const Address(city: 'Llano'), const Address(zip: '78643')),
        isFalse,
      );
    });
  });

  group("S04-2 AC5: addressPointOnSave, design 4.2's table", () {
    final stored = p(30.7509, -98.6754);
    final picked = p(30.7600, -98.6800);

    test('S04-2 AC5: a cleared address gives none, with or without a pick', () {
      expect(
        addressPointOnSave(
          stored: _llano,
          storedPoint: stored,
          saved: const Address(),
        ),
        isNull,
      );
      expect(
        addressPointOnSave(
          stored: _llano,
          storedPoint: stored,
          saved: const Address(),
          picked: (address: _llano, point: picked),
        ),
        isNull,
      );
    });

    test('S04-2 AC5: a pick with a point whose place matches the saved '
        "address gives the pick's point", () {
      expect(
        addressPointOnSave(
          stored: const Address(),
          storedPoint: null,
          saved: _llano,
          picked: (address: _llano, point: picked),
        ),
        picked,
      );
      // Over a stored point, and with the street then fixed by hand.
      expect(
        addressPointOnSave(
          stored: _llano,
          storedPoint: stored,
          saved: const Address(
            street: '1236 County Road 102',
            city: 'Llano',
            state: 'TX',
            zip: '78643',
          ),
          picked: (address: _llano, point: picked),
        ),
        picked,
      );
    });

    test('S04-2 AC5: with no pick, or a pick with no point, a saved address '
        'in the stored one\'s place keeps the stored point', () {
      for (final pick in <PickedAddress?>[
        null,
        (address: _llano, point: null),
      ]) {
        // An edit to the street only.
        expect(
          addressPointOnSave(
            stored: _llano,
            storedPoint: stored,
            saved: const Address(
              street: '1234 CR 102',
              city: 'Llano',
              state: 'TX',
              zip: '78643',
            ),
            picked: pick,
          ),
          stored,
        );
        // ZIP+4 added to the same ZIP.
        expect(
          addressPointOnSave(
            stored: _llano,
            storedPoint: stored,
            saved: const Address(
              street: '1234 County Road 102',
              city: 'Llano',
              state: 'TX',
              zip: '78643-1234',
            ),
            picked: pick,
          ),
          stored,
        );
        // No stored point: none to keep.
        expect(
          addressPointOnSave(
            stored: _llano,
            storedPoint: null,
            saved: _llano,
            picked: pick,
          ),
          isNull,
        );
      }
    });

    test('S04-2 AC5: another 5-digit ZIP drops the point', () {
      expect(
        addressPointOnSave(
          stored: _llano,
          storedPoint: stored,
          saved: const Address(
            street: '1234 County Road 102',
            city: 'Llano',
            state: 'TX',
            zip: '78639',
          ),
        ),
        isNull,
      );
    });

    test('S04-2 AC5: with no ZIP on either side, the same city and state, '
        'ignoring case, keep the point, and another city drops it', () {
      const stored0 = Address(street: '1 Main St', city: 'Llano', state: 'TX');
      expect(
        addressPointOnSave(
          stored: stored0,
          storedPoint: stored,
          saved: const Address(street: '2 Main St', city: 'llano', state: 'tx'),
        ),
        stored,
      );
      expect(
        addressPointOnSave(
          stored: stored0,
          storedPoint: stored,
          saved: const Address(street: '1 Main St', city: 'Mason', state: 'TX'),
        ),
        isNull,
      );
    });

    test('S04-2 AC5: a pick with a point followed by a hand edit to another '
        'town gives none, even back in the stored one\'s town', () {
      const austin = Address(
        street: '100 Congress Ave',
        city: 'Austin',
        state: 'TX',
        zip: '78701',
      );
      expect(
        addressPointOnSave(
          stored: _llano,
          storedPoint: stored,
          saved: const Address(
            street: '100 Congress Ave',
            city: 'Mason',
            state: 'TX',
            zip: '76856',
          ),
          picked: (address: austin, point: picked),
        ),
        isNull,
      );
      expect(
        addressPointOnSave(
          stored: _llano,
          storedPoint: stored,
          saved: _llano,
          picked: (address: austin, point: picked),
        ),
        isNull,
      );
    });

    test('S04-2 AC5: anything else gives none: a new address typed by hand '
        'with no pick', () {
      expect(
        addressPointOnSave(
          stored: const Address(),
          storedPoint: null,
          saved: _llano,
        ),
        isNull,
      );
    });
  });
}
