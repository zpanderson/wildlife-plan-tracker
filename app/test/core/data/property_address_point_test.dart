// S04-2 AC6: the address's point in PropertyFields and PropertyRepository.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import '../../support/test_app.dart' show FakeFileStore;
import 'data_test_helpers.dart';

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

final _area = AreaGeometry.ring([
  GeoPoint(30.00, -98.00),
  GeoPoint(30.00, -97.99),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98.00),
]);

const _llano = PropertyFields(
  name: 'Home Ranch',
  addressStreet: '1234 County Road 102',
  addressCity: 'Llano',
  addressState: 'TX',
  addressZip: '78643',
);

final _point = GeoPoint(30.750912, -98.675401);

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  Future<Property> read(String id) async =>
      (await data.properties.getById(id))!;

  /// Puts [text] in property [id]'s address_point as it is, as another
  /// build or a backup could have.
  Future<void> storeRaw(String id, String? text) => data.db.customStatement(
    'UPDATE properties SET address_point = ? WHERE id = ?',
    [text, id],
  );

  group('S04-2 AC6: written form', () {
    test("S04-2 AC6: create and update write the address's point in D15's "
        'one form', () async {
      final created = await data.properties.create(
        _llano.copyWith(addressPoint: _point),
      );
      expect(
        created.addressPoint,
        '{"type":"Point","coordinates":[-98.675401,30.750912]}',
      );
      expect(created.addressPoint, toGeoJson(PointGeometry(_point)));
      expect(PropertyFields.of(created).addressPoint, _point);

      final moved = GeoPoint(30.76, -98.68);
      final updated = await data.properties.update(
        created.id,
        PropertyFields.of(created).copyWith(addressPoint: moved),
      );
      expect(updated.addressPoint, toGeoJson(PointGeometry(moved)));

      final cleared = await data.properties.update(
        created.id,
        PropertyFields.of(updated).copyWith(addressPoint: null),
      );
      expect(cleared.addressPoint, isNull);
    });

    test('S04-2 AC6: a property with no address point stores null', () async {
      final created = await data.properties.create(_llano);
      expect(created.addressPoint, isNull);
      expect(PropertyFields.of(created).addressPoint, isNull);
    });
  });

  group('S04-2 AC6: validate', () {
    test('S04-2 AC6: a point with no address throws an ArgumentError from '
        'validate, and nothing is written', () async {
      final fields = PropertyFields(name: 'Home Ranch', addressPoint: _point);
      expect(
        fields.validate,
        throwsA(
          isA<ArgumentError>()
              .having((e) => e.name, 'name', 'addressPoint')
              .having(
                (e) => e.message,
                'message',
                addressPointWithoutAddressMessage,
              ),
        ),
      );
      // Blank parts are no address.
      expect(
        PropertyFields(
          name: 'Home Ranch',
          addressStreet: '  ',
          addressCity: '',
          addressPoint: _point,
        ).validate,
        throwsArgumentError,
      );
      await expectLater(data.properties.create(fields), throwsArgumentError);
      expect(await data.rawCount('properties'), 0);

      final property = await data.properties.create(
        _llano.copyWith(addressPoint: _point),
      );
      // Clearing the address while keeping the point is refused too.
      await expectLater(
        data.properties.update(
          property.id,
          PropertyFields.of(property).copyWith(
            addressStreet: null,
            addressCity: null,
            addressState: null,
            addressZip: null,
          ),
        ),
        throwsArgumentError,
      );
      expect((await read(property.id)).addressCity, 'Llano');
    });

    test('S04-2 AC6: any one address part is enough', () {
      for (final fields in [
        const PropertyFields(name: 'A', addressStreet: '1 Main St'),
        const PropertyFields(name: 'A', addressCity: 'Llano'),
        const PropertyFields(name: 'A', addressState: 'TX'),
        const PropertyFields(name: 'A', addressZip: '78643'),
      ]) {
        expect(fields.copyWith(addressPoint: _point).validate, returnsNormally);
      }
    });
  });

  group("S04-2 AC6: a stored text this version can't read (D16)", () {
    const unreadable = '{"type":"Point","coordinates":[-98.6,30.7],"m":1}';
    // Valid JSON (the CHECK refuses anything else), but no point here.
    const notAPoint = '{"type":"Point","coordinates":[-98,95]}';

    test('S04-2 AC6: it reads as no point, and is left as it is by an '
        'update while the four address parts are unchanged', () async {
      for (final text in [notAPoint, '[1,2]']) {
        final property = await data.properties.create(_llano);
        await storeRaw(property.id, text);
        final stored = await read(property.id);
        expect(PropertyFields.of(stored).addressPoint, isNull, reason: text);

        final updated = await data.properties.update(
          property.id,
          PropertyFields.of(stored).copyWith(name: 'Renamed', totalAcres: 50.0),
        );
        expect(updated.name, 'Renamed');
        expect(updated.addressPoint, text, reason: text);
      }
      // A JSON text with members this version doesn't know is kept too.
      final property = await data.properties.create(_llano);
      await storeRaw(property.id, unreadable);
      final stored = await read(property.id);
      await data.properties.update(
        property.id,
        PropertyFields.of(stored).copyWith(name: 'Renamed'),
      );
      expect((await read(property.id)).addressPoint, unreadable);
    });

    test('S04-2 AC6: an update that changes an address part clears it, and '
        'one with a new point replaces it', () async {
      final property = await data.properties.create(_llano);
      await storeRaw(property.id, notAPoint);
      final updated = await data.properties.update(
        property.id,
        PropertyFields.of(await read(property.id))
            .copyWith(addressZip: '78639'),
      );
      expect(updated.addressPoint, isNull);

      await storeRaw(property.id, notAPoint);
      final replaced = await data.properties.update(
        property.id,
        PropertyFields.of(await read(property.id))
            .copyWith(addressPoint: _point),
      );
      expect(replaced.addressPoint, toGeoJson(PointGeometry(_point)));
    });

    test('S04-2 AC6: a readable text in another form is never rewritten by '
        'an update that keeps the point', () async {
      const otherForm = '{"coordinates":[-98.675401,30.750912],"type":"Point"}';
      final property = await data.properties.create(_llano);
      await storeRaw(property.id, otherForm);
      final stored = await read(property.id);
      expect(PropertyFields.of(stored).addressPoint, _point);
      await data.properties.update(
        property.id,
        PropertyFields.of(stored).copyWith(name: 'Renamed'),
      );
      expect((await read(property.id)).addressPoint, otherForm);
    });
  });

  test("S04-2 AC6: the import wizard's property step keeps the address's "
      'point', () async {
    final property = await data.propertyWith(
      _llano.copyWith(addressPoint: _point),
    );
    final service = PlanImportService(
      db: data.db,
      plans: data.plans,
      properties: data.properties,
      documents: data.documents,
      planDocuments: data.planDocuments,
      store: FakeFileStore(),
    );
    final draft = (await service.openDraft(property.id))!;
    await service.savePropertyStep(
      draft.id,
      const PropertyStepValues(
        county: 'Llano',
        appraisalDistrict: 'Llano CAD',
        totalAcres: 1250,
        wildlifeAcres: 800,
        startYear: 2026,
      ),
    );
    final updated = await read(property.id);
    expect(updated.county, 'Llano');
    expect(updated.addressPoint, toGeoJson(PointGeometry(_point)));

    // An unreadable stored text is kept as it is, too.
    await storeRaw(property.id, '{"type":"Curve","coordinates":[]}');
    await service.savePropertyStep(
      draft.id,
      const PropertyStepValues(
        county: 'Llano',
        appraisalDistrict: 'Llano CAD',
        totalAcres: 1300,
        wildlifeAcres: 800,
        startYear: 2026,
      ),
    );
    final again = await read(property.id);
    expect(again.totalAcres, 1300);
    expect(again.addressPoint, '{"type":"Curve","coordinates":[]}');
  });

  group('S04-2 AC6: clearAddressPoint', () {
    test('S04-2 AC6: it clears only address_point, through RowWriter, and '
        'stamps the property; the address is kept', () async {
      final sink = _RecordingSink();
      final repository = PropertyRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      );
      final property = await repository.create(
        _llano.copyWith(addressPoint: _point),
      );
      sink.changes.clear();
      data.stamps.advance(const Duration(hours: 1));

      final cleared = await repository.clearAddressPoint(property.id);
      expect(cleared.addressPoint, isNull);
      expect(cleared.updatedAt, data.stamps.stamp.at);
      expect(cleared.addressStreet, '1234 County Road 102');
      expect(cleared.addressCity, 'Llano');
      expect(cleared.addressState, 'TX');
      expect(cleared.addressZip, '78643');

      final change = sink.changes.single;
      expect(change.table.name, 'properties');
      expect(change.kind, RowChangeKind.update);
      expect(change.rowId, property.id);
      expect(change.before, {
        'address_point': toGeoJson(PointGeometry(_point)),
      });
      expect(change.after, {'address_point': null});
    });

    test('S04-2 AC6: an unknown property throws a StateError', () async {
      await expectLater(
        data.properties.clearAddressPoint('missing'),
        throwsStateError,
      );
    });
  });

  test('S04-2 AC6: none of them ever changes map_point or boundary', () async {
    final property = await data.properties.create(_llano);
    await data.properties.setBoundary(property.id, _area);
    await data.properties.setMapPoint(property.id, GeoPoint(30.5, -98.5));
    final before = await read(property.id);
    expect(before.boundary, isNotNull);
    expect(before.mapPoint, isNotNull);

    Future<void> expectKept() async {
      final now = await read(property.id);
      expect(now.boundary, before.boundary);
      expect(now.mapPoint, before.mapPoint);
    }

    await data.properties.update(
      property.id,
      PropertyFields.of(await read(property.id)).copyWith(addressPoint: _point),
    );
    expect((await read(property.id)).addressPoint, isNotNull);
    await expectKept();

    await data.properties.update(
      property.id,
      PropertyFields.of(await read(property.id))
          .copyWith(addressZip: '78639', addressPoint: null),
    );
    await expectKept();

    await storeRaw(property.id, '{"type":"Curve","coordinates":[]}');
    await data.properties.update(
      property.id,
      PropertyFields.of(await read(property.id)).copyWith(name: 'Renamed'),
    );
    await expectKept();

    await data.properties.clearAddressPoint(property.id);
    await expectKept();
  });
}
