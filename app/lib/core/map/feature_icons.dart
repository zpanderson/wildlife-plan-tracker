import 'package:material_ui/material_ui.dart';

/// Each Material glyph the picture library names, and the property
/// marker's `home` (S04-6 AC3; design 4.6), by its name in Flutter's
/// `Icons`. Constant `IconData`, so icon tree shaking keeps only these.
/// `MapSymbolIcon` draws a glyph picture through it; which picture a
/// symbol shows is `SymbolChoices.pictureFor`, never a switch here (D26).
const materialGlyphs = <String, IconData>{
  'agriculture': Icons.agriculture,
  'cabin': Icons.cabin,
  'camera_outdoor': Icons.camera_outdoor,
  'cottage': Icons.cottage,
  'door_sliding': Icons.door_sliding,
  'fence': Icons.fence,
  'flashlight_on': Icons.flashlight_on,
  'forest': Icons.forest,
  'grass': Icons.grass,
  'holiday_village': Icons.holiday_village,
  'home': Icons.home,
  'landslide': Icons.landslide,
  'local_fire_department': Icons.local_fire_department,
  'park': Icons.park,
  'pets': Icons.pets,
  'photo_camera': Icons.photo_camera,
  'place': Icons.place,
  'propane_tank': Icons.propane_tank,
  'rice_bowl': Icons.rice_bowl,
  'route': Icons.route,
  'terrain': Icons.terrain,
  'track_changes': Icons.track_changes,
  'water_drop': Icons.water_drop,
};
