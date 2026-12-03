// QA, Sprint 4 round 2: S04-2 AC5 and AC6 through the property form's
// Save. The rule (`addressPointOnSave`) and the repository are unit tested
// by the developer; these check that "Edit property" wires them: the
// address's point is kept while the address stays in its place, dropped
// once it moves or is cleared, and the placed point and the boundary are
// never touched.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

final _point = GeoPoint(30.750912, -98.675401);
final _pointText = toGeoJson(PointGeometry(_point));
final _placed = GeoPoint(30.75102, -98.67541);
final _boundary = AreaGeometry.ring([
  GeoPoint(30.00, -98.00),
  GeoPoint(30.00, -97.99),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98.00),
]);

/// A property in Llano with its address's point; with [placedToo], a
/// placed point and a boundary as well.
Future<Property> _seed(TestApp app, {bool placedToo = false}) async {
  final created = await app.addProperty('Home Ranch');
  final property = await app.properties.update(
    created.id,
    PropertyFields.of(created).copyWith(
      addressStreet: '1234 County Road 102',
      addressCity: 'Llano',
      addressState: 'TX',
      addressZip: '78643',
      addressPoint: _point,
    ),
  );
  if (!placedToo) return property;
  await app.properties.setMapPoint(property.id, _placed);
  return app.properties.setBoundary(property.id, _boundary);
}

Future<Property> _stored(TestApp app, String id) async =>
    (await app.properties.getById(id))!;

/// Opens "Edit property" on [property], runs [edit], saves.
Future<Property> _editAndSave(
  WidgetTester tester,
  TestApp app,
  Property property,
  Future<void> Function() edit,
) async {
  useScreenSize(tester, height: 2400);
  await openEdit(tester, app, property);
  await edit();
  await saveForm(tester);
  expect(tester.takeException(), isNull);
  return _stored(app, property.id);
}

void main() {
  testWidgets('QA S04-2 AC5: an edit to the street only, in the form, keeps '
      "the address's point as stored", (tester) async {
    final app = TestApp();
    final property = await _seed(app);
    final saved = await _editAndSave(
      tester,
      app,
      property,
      () => typeIn(tester, 'Street address', '1236 County Road 102'),
    );
    expect(saved.addressStreet, '1236 County Road 102');
    expect(saved.addressPoint, _pointText);
  });

  testWidgets('QA S04-2 AC5: ZIP+4 added to the same ZIP in the form keeps '
      'the point; another 5-digit ZIP drops it', (tester) async {
    final app = TestApp();
    final property = await _seed(app);
    final kept = await _editAndSave(
      tester,
      app,
      property,
      () => typeIn(tester, 'ZIP', '78643-1234'),
    );
    expect(kept.addressZip, '78643-1234');
    expect(kept.addressPoint, _pointText);

    await tester.pumpWidget(const SizedBox());
    final dropped = await _editAndSave(
      tester,
      app,
      kept,
      () => typeIn(tester, 'ZIP', '78639'),
    );
    expect(dropped.addressZip, '78639');
    expect(dropped.addressPoint, isNull);
  });

  testWidgets('QA S04-2 AC5: clearing the four address parts in the form '
      'drops the point, and nothing else is refused', (tester) async {
    final app = TestApp();
    final property = await _seed(app);
    final saved = await _editAndSave(tester, app, property, () async {
      for (final label in ['Street address', 'City', 'State', 'ZIP']) {
        await typeIn(tester, label, '');
      }
    });
    expect(saved.addressStreet, isNull);
    expect(saved.addressCity, isNull);
    expect(saved.addressState, isNull);
    expect(saved.addressZip, isNull);
    expect(saved.addressPoint, isNull);
  });

  testWidgets('QA S04-2 AC6: an edit away from the address (the name) keeps '
      "a point this version can't read, as stored", (tester) async {
    final app = TestApp();
    final property = await _seed(app);
    // A newer build's shape: json_valid, but not a point this one reads.
    const curve = '{"type":"Curve","coordinates":[]}';
    await app.db.customStatement(
      'UPDATE properties SET address_point = ? WHERE id = ?',
      [curve, property.id],
    );
    final saved = await _editAndSave(
      tester,
      app,
      await _stored(app, property.id),
      () => typeIn(tester, 'Name', 'Home Ranch North'),
    );
    expect(saved.name, 'Home Ranch North');
    expect(saved.addressPoint, curve);
  });

  testWidgets("QA S04-2 AC6: Saves that keep and then drop the address's "
      'point leave the placed point and the boundary exactly as stored', (
    tester,
  ) async {
    final app = TestApp();
    final property = await _seed(app, placedToo: true);
    final mapPoint = property.mapPoint;
    final boundary = property.boundary;
    expect(mapPoint, isNotNull);
    expect(boundary, isNotNull);
    final kept = await _editAndSave(
      tester,
      app,
      property,
      () => typeIn(tester, 'Street address', '1 Main St'),
    );
    expect(kept.addressPoint, _pointText);
    expect(kept.mapPoint, mapPoint);
    expect(kept.boundary, boundary);

    await tester.pumpWidget(const SizedBox());
    final dropped = await _editAndSave(tester, app, kept, () async {
      await typeIn(tester, 'City', 'Mason');
      await typeIn(tester, 'ZIP', '');
    });
    // No ZIP on one side: city and state decide, and Mason isn't Llano.
    expect(dropped.addressZip, isNull);
    expect(dropped.addressPoint, isNull);
    expect(dropped.mapPoint, mapPoint);
    expect(dropped.boundary, boundary);
  });

  testWidgets('QA S04-2 AC5 (observation): the rule compares each Save with '
      'the stored address only, so two Saves that are each "in the same '
      'place" can move the address to another town and keep the point', (
    tester,
  ) async {
    final app = TestApp();
    final property = await _seed(app);
    // Save 1: the City changes, the ZIP doesn't; the ZIP decides (kept).
    final first = await _editAndSave(
      tester,
      app,
      property,
      () => typeIn(tester, 'City', 'Mason'),
    );
    expect(first.addressCity, 'Mason');
    expect(first.addressPoint, _pointText);
    // Save 2: the ZIP is cleared; city and state decide against the stored
    // "Mason, TX" (kept). The point is still Llano's.
    await tester.pumpWidget(const SizedBox());
    final second = await _editAndSave(
      tester,
      app,
      first,
      () => typeIn(tester, 'ZIP', ''),
    );
    expect(second.addressZip, isNull);
    expect(second.addressPoint, _pointText);
  });
}
