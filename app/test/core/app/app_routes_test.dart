// AppRoutes: the locations the app builds. S05-11 AC6, AC7: the feature
// form's routes carry the past year in view.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';

void main() {
  group('S05-11 AC6, AC7: the feature form routes carry the year in view', () {
    test('S05-11 AC6: the new-feature route has the year when one is given, '
        'and none otherwise', () {
      final withYear = Uri.parse(
        AppRoutes.newMapFeature('p1', geometry: '{}', year: 2023),
      );
      expect(withYear.path, AppRoutes.newMapFeaturePath);
      expect(withYear.queryParameters[AppRoutes.formYearParam], '2023');
      expect(withYear.queryParameters['propertyId'], 'p1');
      expect(withYear.queryParameters['geometry'], '{}');

      final today = Uri.parse(AppRoutes.newMapFeature('p1', geometry: '{}'));
      expect(
        today.queryParameters.containsKey(AppRoutes.formYearParam),
        isFalse,
      );
    });

    test('S05-11 AC7: "Edit" from a past year names the year; without one '
        'the route is as before', () {
      expect(
        AppRoutes.editMapFeature('f1', year: 2023),
        '/map-features/f1/edit?year=2023',
      );
      expect(AppRoutes.editMapFeature('f1'), '/map-features/f1/edit');
    });
  });
}
