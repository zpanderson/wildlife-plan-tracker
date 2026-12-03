import 'package:material_ui/material_ui.dart';

import '../domain/map/activity_colors.dart';
import 'map_scene.dart';

/// The property marker's picture (Q172): Material `home`, the same for a
/// placed point and the address's. A stand-in until S04-6 draws the marker
/// with the fixed `propertyMarkerPicture` through `MapSymbolIcon` (D26); it
/// is not a map symbol, and users can't change it.
const propertyMarkerIcon = Icons.home;

/// "Property location": the marker's legend row and its screen reader
/// label (S04-4 AC4).
const propertyLocationLabel = 'Property location';

/// The property marker (S04-4 AC3, Q172): [propertyMarkerIcon] in black on
/// a white disc with the feature points' outline, [size] dp across. The
/// map draws it at 32 dp and the legend at its swatch's size. It takes no
/// taps: the map under it hears them (AC4).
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
    child: Icon(
      propertyMarkerIcon,
      size: size * 0.625,
      color: const Color(pointIconColor),
    ),
  );
}
