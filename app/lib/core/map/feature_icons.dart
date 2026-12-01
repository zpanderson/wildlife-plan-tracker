import 'package:material_ui/material_ui.dart';

import '../domain/map/map_feature.dart';

/// The icon of each feature type (S03-8 AC5), drawn in black on the
/// activity's disc. Here in `core/map/` so the surface, the lists and the
/// legend all use the same icons (D10).
IconData featureIcon(MapFeatureType type) => switch (type) {
  MapFeatureType.feeder => Icons.grain,
  MapFeatureType.waterSource => Icons.water_drop,
  MapFeatureType.nestBox => Icons.egg,
  MapFeatureType.blindOrStand => Icons.deck,
  MapFeatureType.gameCamera => Icons.videocam,
  MapFeatureType.photoPoint => Icons.photo_camera,
  MapFeatureType.gate => Icons.door_front_door,
  MapFeatureType.otherPoint => Icons.place,
  MapFeatureType.spotlightRoute => Icons.flashlight_on,
  MapFeatureType.fence => Icons.fence,
  MapFeatureType.road => Icons.add_road,
  MapFeatureType.otherLine => Icons.timeline,
  MapFeatureType.foodPlot => Icons.eco,
  MapFeatureType.brushTreatment => Icons.forest,
  MapFeatureType.burnUnit => Icons.local_fire_department,
  MapFeatureType.pasture => Icons.grass,
  MapFeatureType.otherArea => Icons.crop_square,
};
