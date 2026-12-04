import 'package:material_ui/material_ui.dart';

import '../domain/map/activity_colors.dart';
import '../domain/map/symbol_library.dart';
import 'map_scene.dart';
import 'map_symbol_icon.dart';

/// "Property location": the marker's legend row and its screen reader
/// label (S04-4 AC4).
const propertyLocationLabel = 'Property location';

/// The property marker (S04-4 AC3, Q172): [propertyMarkerPicture] (Material
/// `home`) in black on a white disc with the feature points' outline,
/// [size] dp across, drawn through [MapSymbolIcon] (S04-6 AC6). It is not a
/// map symbol, and users can't change it (D26). The map draws it at 32 dp
/// and the legend at its swatch's size. It takes no taps: the map under it
/// hears them (AC4).
class PropertyMarker extends StatelessWidget {
  const PropertyMarker({super.key, this.size = pointDiscDiameter});

  /// The disc's diameter, in dp.
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(propertyMarkerColor),
      shape: BoxShape.circle,
      border: Border.all(
        color: const Color(pointOutlineColor),
        width: pointOutlineWidth,
      ),
    ),
    child: Center(
      child: MapSymbolIcon(
        propertyMarkerPicture,
        size: size * 0.625,
        color: const Color(pointIconColor),
      ),
    ),
  );
}
