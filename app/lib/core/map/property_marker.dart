import 'package:material_ui/material_ui.dart';

import '../domain/map/activity_colors.dart';
import '../domain/map/overview.dart';
import '../domain/map/symbol_library.dart';
import 'map_scene.dart';
import 'map_symbol_icon.dart';

/// "Property location": the marker's legend row and its screen reader
/// label (S04-4 AC4).
const propertyLocationLabel = 'Property location';

/// The label under an overview marker: white text (S04-13 AC1)...
const propertyLabelTextColor = 0xFFFFFFFF;

/// ...on a dark pill, so it reads on imagery and on the map's gray
/// background (NFR-5).
const propertyLabelBackground = 0xCC000000;

/// The label's text size, in sp.
const propertyLabelFontSize = 12.0;

/// The label's line height, as a multiple of its text size. Set here
/// rather than taken from the theme (whose body text is 1.43), so the
/// label's height is known (S04-13 AC8).
const propertyLabelLineHeight = 1.2;

/// The largest text scale the label follows, as the map's credit
/// (`MapCredit.maxTextScale`, D03-111): the label must stay inside the
/// marker's box ([overviewMarkerWidth] by [overviewMarkerHeight]), which
/// the grouping assumes (S04-12 AC2, AC3; S04-13 AC8). At 1.3 the label
/// is 15.6 sp on an 18.7 dp line, and with the pill's padding takes
/// 22.7 dp of the 24 dp under the disc. The full name is in the marker's
/// sheet and its screen reader label.
const propertyLabelMaxTextScale = 1.3;

/// The property marker (S04-4 AC3, Q172): [propertyMarkerPicture] (Material
/// `home`) in black on a white disc with the feature points' outline,
/// [size] dp across, drawn through [MapSymbolIcon] (S04-6 AC6). It is not a
/// map symbol, and users can't change it (D26). The map draws it at 32 dp
/// and the legend at its swatch's size. It takes no taps itself: the
/// surface decides whether a tap on it is the map's (S04-4 AC4) or the
/// marker's (S04-13 AC2).
///
/// On the overview (S04-13 AC1, AC4), a marker for several properties
/// shows their [count] instead of the house, and a [selected] marker has
/// the selected feature points' wider outline.
class PropertyMarker extends StatelessWidget {
  const PropertyMarker({
    super.key,
    this.size = pointDiscDiameter,
    this.count,
    this.selected = false,
  });

  /// The disc's diameter, in dp.
  final double size;

  /// The number shown instead of the house, or null for the house.
  final int? count;

  /// Whether the outline is the selected one.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(propertyMarkerColor),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(pointOutlineColor),
          width: selected ? selectedPointOutlineWidth : pointOutlineWidth,
        ),
      ),
      child: Center(
        child: count == null
            ? MapSymbolIcon(
                propertyMarkerPicture,
                size: size * 0.625,
                color: const Color(pointIconColor),
              )
            : Padding(
                padding: EdgeInsets.all(size * 0.15),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$count',
                    key: const ValueKey('property-marker-count'),
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(pointIconColor),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// An overview marker (S04-13 AC1, AC3, AC4; overview design 4.2): the
/// [PropertyMarker] disc, with the count for several properties, and
/// [property]'s label under it, in a box of [overviewMarkerWidth] by
/// [overviewMarkerHeight]. The disc's center is [discCenter] from the box's
/// top left; the surface puts that on the marker's point.
///
/// It draws what the scene says (D29): the label, the members' count and
/// whether it is selected. A screen reader hears one button named with the
/// label, whose action is [onTap]; without [onTap] it hears the label only.
/// The surface draws it only for a property with a label; without one it
/// would show the name.
class LabeledPropertyMarker extends StatelessWidget {
  const LabeledPropertyMarker({super.key, required this.property, this.onTap});

  final SceneProperty property;
  final VoidCallback? onTap;

  /// Where the disc's center is in the box: [overviewMarkerBoxOffset]
  /// above the box's center, which is the disc's top half (S04-13 AC8; a
  /// test pins that the two agree).
  static const discCenter = Offset(
    overviewMarkerWidth / 2,
    overviewMarkerHeight / 2 - overviewMarkerBoxOffset,
  );

  @override
  Widget build(BuildContext context) {
    final count = property.memberIds.length;
    final label = property.label ?? property.name;
    return Semantics(
      container: true,
      button: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: SizedBox(
        width: overviewMarkerWidth,
        height: overviewMarkerHeight,
        child: Column(
          children: [
            PropertyMarker(
              count: count > 1 ? count : null,
              selected: property.selected,
            ),
            Expanded(child: Center(child: _PropertyLabel(label))),
          ],
        ),
      ),
    );
  }
}

/// The label's pill: one line, ellipsized, white on dark.
class _PropertyLabel extends StatelessWidget {
  const _PropertyLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(propertyLabelBackground),
        borderRadius: BorderRadius.circular(overviewMarkerHeight),
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textScaler: MediaQuery.textScalerOf(context)
            .clamp(maxScaleFactor: propertyLabelMaxTextScale),
        style: const TextStyle(
          color: Color(propertyLabelTextColor),
          fontSize: propertyLabelFontSize,
          height: propertyLabelLineHeight,
          leadingDistribution: TextLeadingDistribution.even,
        ),
      ),
    );
  }
}
