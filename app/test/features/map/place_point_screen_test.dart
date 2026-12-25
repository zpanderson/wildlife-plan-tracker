// S12-3: a new point placed under a cross (features/map/
// place_point_screen.dart), and the feature form opened for a type.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show NotFoundScreen;
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/place_point_screen.dart';

import '../../support/feature_helpers.dart';

String _name(WidgetTester tester) => tester
    .widget<TextFormField>(find.widgetWithText(TextFormField, 'Name'))
    .controller!
    .text;

void main() {
  Future<(FeatureTestApp, String)> ranch(WidgetTester tester) async {
    final map = FeatureTestApp();
    final property = await map.property('Home Ranch');
    await map.pump(tester);
    return (map, property.id);
  }

  String place(String propertyId, {String type = 'nestBox'}) =>
      AppRoutes.placeNewPoint(propertyId, type: type, name: 'Box 1');

  testWidgets('S12-3: it starts at the property\'s point when there is no '
      'boundary and nothing on the map, and the form opens at the cross', (
    tester,
  ) async {
    final (map, id) = await ranch(tester);
    final at = GeoPoint(30.5, -98.5);
    await map.app.properties.setMapPoint(id, at);
    await pushTo(tester, place(id));
    expect(find.byType(PlacePointScreen), findsOneWidget);
    expect(map.surface.camera!.moves.first, CenterOn(at, propertyZoom));
    await tester.tap(find.widgetWithText(FilledButton, 'Place point'));
    await tester.pumpAndSettle();
    expect(find.byType(FeatureFormScreen), findsOneWidget);
    expect(find.textContaining('30.50000, -98.50000'), findsOneWidget);
  });

  testWidgets('S12-3: a link with an area\'s type, or no such type, is not '
      'found', (tester) async {
    final (_, id) = await ranch(tester);
    for (final type in ['foodPlot', 'later']) {
      await pushTo(tester, place(id, type: type));
      expect(find.byType(NotFoundScreen), findsOneWidget);
      await goTo(tester, AppRoutes.home);
    }
  });

  testWidgets('S12-3: the feature form opened for a nest box has its type, '
      'name and activity; another type renames it; a type of another shape '
      'is left out', (tester) async {
    final (_, id) = await ranch(tester);
    final point = toGeoJson(PointGeometry(gp(30.5, -98.5)));
    await pushTo(
      tester,
      AppRoutes.newMapFeature(
        id,
        geometry: point,
        type: 'nestBox',
        name: 'Box 14',
      ),
    );
    expect(_name(tester), 'Box 14');
    expect(find.text('Supplemental shelter'), findsOneWidget);
    final type = find.byKey(const ValueKey('feature-type'));
    expect(
      find.descendant(of: type, matching: find.text('Nest box or bird house')),
      findsOneWidget,
    );
    await tester.tap(type);
    await tester.pumpAndSettle();
    // The menu opens on the type chosen; Feeder is above it.
    await tester.scrollUntilVisible(
      find.text('Feeder'),
      -100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Feeder').last);
    await tester.pumpAndSettle();
    expect(_name(tester), 'Feeder 1');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    await pushTo(
      tester,
      AppRoutes.newMapFeature(
        id,
        geometry: point,
        type: 'foodPlot',
        name: 'Plot 1',
      ),
    );
    expect(_name(tester), isEmpty);
  });

  testWidgets('S15-7: a name given without a type is filled in, and a name '
      "that isn't numbered stays when a type is chosen", (tester) async {
    final (_, id) = await ranch(tester);
    final point = toGeoJson(PointGeometry(gp(30.5, -98.5)));
    for (final given in [null, 'gate']) {
      await pushTo(
        tester,
        AppRoutes.newMapFeature(
          id,
          geometry: point,
          type: given,
          name: 'Creek crossing',
        ),
      );
      expect(_name(tester), 'Creek crossing');
      await tester.tap(find.byKey(const ValueKey('feature-type')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Feeder'),
        given == null ? 100 : -100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Feeder').last);
      await tester.pumpAndSettle();
      expect(_name(tester), 'Creek crossing', reason: '$given');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
    }
  });
}
