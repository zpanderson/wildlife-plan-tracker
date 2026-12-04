// S04-37 AC4 (v0.4.0 observation 14): an accuracy over the limit that
// reaches Property details' map point row ("Use my current location")
// shows no "Accurate to about" warning, as a fix with no accuracy does,
// and nothing throws. The point is still stored. An accuracy up to the
// limit warns as today (S03-29 AC21).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';

import '../../support/test_app.dart';
import 'map_point_test.dart'
    show
        locationButton,
        openDetails,
        rowSource,
        rowValue,
        setUpApp,
        storedPoint;

LocationFound _fix(double accuracy) =>
    LocationFound(latitude: 30.6, longitude: -98.4, accuracyMeters: accuracy);

Finder get _warning => find.byKey(const ValueKey('map-point-accuracy'));

void main() {
  group("S04-37 AC4: the property's map point row", () {
    for (final accuracy in [100000.001, 3.4028234663852886e38, 1e300, 1e308]) {
      testWidgets('S04-37 AC4: "Use my current location" with a fix of '
          '$accuracy m stores the point and shows no warning, and nothing '
          'throws', (tester) async {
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
        expect(rowSource(tester), 'Placed on the map');
        expect(_warning, findsNothing);
        expect(find.byType(FieldWarning), findsNothing);
        expect(find.textContaining('Accurate to about'), findsNothing);
      });
    }

    testWidgets('S04-37 AC4: a fix at the limit warns "Accurate to about '
        '328,084 ft" as today', (tester) async {
      final (f, _) = await setUpApp(tester);
      f.location.result = _fix(100000);
      await openDetails(tester, f);
      await tapVisible(tester, locationButton());
      expect(
        tester.widget<FieldWarning>(_warning).message,
        'Accurate to about 328,084 ft',
      );
    });
  });
}
