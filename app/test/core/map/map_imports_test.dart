import 'package:flutter_test/flutter_test.dart';

import '../../support/import_rules.dart';

/// Map-package libraries (D21).
final _mapPackage = RegExp(r'^package:(flutter_map|latlong2)/');

/// The folder that may import them.
const _surfaceFolder = 'core/map/surface/';

/// The rule for the map seam (S03-8 AC3, D21): only files under
/// `core/map/surface/` import `package:flutter_map` or `package:latlong2`.
List<String> mapPackageViolations(String path, String source) => [
  if (!path.startsWith(_surfaceFolder))
    for (final uri in directiveUris(source))
      if (_mapPackage.hasMatch(uri)) '$path imports $uri',
];

/// The packages a pure-Dart scene file may not import.
final _flutterPackage = RegExp(
  r'^package:(flutter|flutter_test|material_ui|cupertino_ui|flutter_map|latlong2)/',
);

void main() {
  group('S03-8 AC3: map-package types stay in core/map/surface/ (D21)', () {
    test('S03-8 AC3: nothing in lib/ outside core/map/surface/ imports '
        'flutter_map or latlong2', () {
      final sources = libSources('');
      expect(sources, isNotEmpty);
      final violations = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...mapPackageViolations(path, source),
      ];
      expect(violations, isEmpty);
      // The surface does use them, so the check is looking.
      expect(
        sources.entries
            .where((e) => e.key.startsWith(_surfaceFolder))
            .expand((e) => directiveUris(e.value))
            .where(_mapPackage.hasMatch),
        isNotEmpty,
      );
    });

    test('S03-8 AC3: the check fails on a map import outside the surface', () {
      for (final path in [
        'features/map/map_screen.dart',
        'core/map/map_surface.dart',
        'core/map/map_scene.dart',
        'core/widgets/pin.dart',
      ]) {
        expect(
          mapPackageViolations(
            path,
            "import 'package:flutter_map/flutter_map.dart';\n"
            "import 'package:latlong2/latlong.dart';\n",
          ),
          hasLength(2),
          reason: path,
        );
      }
      expect(
        mapPackageViolations(
          'features/map/map_screen.dart',
          "export 'package:latlong2/latlong.dart' show LatLng;\n",
        ),
        hasLength(1),
      );
    });

    test('S03-8 AC3: the check allows the surface folder and other '
        'packages', () {
      expect(
        mapPackageViolations(
          'core/map/surface/flutter_map_surface.dart',
          "import 'package:flutter_map/flutter_map.dart';\n"
              "import 'package:latlong2/latlong.dart';\n",
        ),
        isEmpty,
      );
      expect(
        mapPackageViolations(
          'features/map/map_screen.dart',
          "import 'package:flutter_riverpod/flutter_riverpod.dart';\n"
              "import '../../core/map/map_surface.dart';\n",
        ),
        isEmpty,
      );
    });

    test('S03-8 AC4: the scene, its colors and the base layer parser are '
        'pure Dart, so the report can draw the same scene (D21)', () {
      final sources = libSources('');
      for (final path in [
        'core/map/map_scene.dart',
        'core/map/base_layer.dart',
        'core/map/tile_source.dart',
        'core/domain/map/activity_colors.dart',
      ]) {
        final source = sources[path];
        expect(source, isNotNull, reason: path);
        expect(
          directiveUris(source!).where(_flutterPackage.hasMatch),
          isEmpty,
          reason: path,
        );
        expect(directiveUris(source), isNot(contains('dart:ui')));
      }
    });
  });
}
