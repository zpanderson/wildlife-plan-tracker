// QA round 8, S04-37 AC4 (v0.4.0 observation 14): Property details' map
// point row ("Use my current location") at the edges. Over the limit (the
// next double above 100,000, or an infinity the fake gives though the
// location service refuses one) the point is stored and no "Accurate to
// about" warning shows; a fix just rough (over 100 ft) still warns; -0.0
// shows no warning (a good fix).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';

import '../../support/test_app.dart';
import 'map_point_test.dart'
    show locationButton, openDetails, rowValue, setUpApp, storedPoint;

/// The next double above 100,000.
final double aboveLimit = () {
  final bits = ByteData(8)..setFloat64(0, 100000);
  bits.setInt64(0, bits.getInt64(0) + 1);
  return bits.getFloat64(0);
}();

LocationFound _fix(double accuracy) =>
    LocationFound(latitude: 30.6, longitude: -98.4, accuracyMeters: accuracy);

Finder get _warning => find.byKey(const ValueKey('map-point-accuracy'));

void main() {
  group("QA S04-37 AC4 (round 8): the property's map point row", () {
    for (final (name, accuracy) in [
      ('the next double above 100,000', aboveLimit),
      ('infinity', double.infinity),
      ('-0.0', -0.0),
    ]) {
      testWidgets('QA S04-37 AC4: a fix of $name stores the point and shows '
          'no warning, and nothing throws', (tester) async {
        final (f, property) = await setUpApp(tester);
        f.location.result = _fix(accuracy);
        await openDetails(tester, f);
        await tapVisible(tester, locationButton());
        expect(tester.takeException(), isNull);
        expect(
          await storedPoint(f, property.id),
          '{"type":"Point","coordinates":[-98.4,30.6]}',
        );
        expect(rowValue(tester), '30.60000, -98.40000');
        expect(_warning, findsNothing);
        expect(find.byType(FieldWarning), findsNothing);
        expect(find.textContaining(' ft'), findsNothing);
      });
    }

    testWidgets('QA S04-37 AC4: a fix just over 100 ft (30.49 m) still warns '
        '"Accurate to about 100 ft"', (tester) async {
      final (f, _) = await setUpApp(tester);
      f.location.result = _fix(30.49);
      await openDetails(tester, f);
      await tapVisible(tester, locationButton());
      expect(
        tester.widget<FieldWarning>(_warning).message,
        'Accurate to about 100 ft',
      );
    });
  });
}
