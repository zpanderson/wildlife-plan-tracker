import 'package:material_ui/material_ui.dart';

import '../../core/map/map_surface.dart';

/// The size of a map button, each way (S03-8 AC14, NFR-5).
const mapButtonSize = 48.0;

/// The space between two map buttons, and between two of their columns.
const mapButtonGap = 8.0;

/// The style of a map button: [mapButtonSize] each way (S03-8 AC14,
/// NFR-5). The third button a map passes to [MapButtons] uses it too.
ButtonStyle mapButtonStyle() {
  const size = Size(mapButtonSize, mapButtonSize);
  return IconButton.styleFrom(minimumSize: size, fixedSize: size);
}

/// How many of [count] map buttons fit whole in a box [width] by [height]
/// dp (D47, S05-31; `docs/design/map-overlays-small-screens.md` 5.2): each
/// [mapButtonSize] square, [mapButtonGap] apart, in columns filled top to
/// bottom. None when either side is under [mapButtonSize]; all of them
/// when both sides are unbounded, or the box is big enough.
int mapButtonsThatFit(
  int count, {
  required double width,
  required double height,
}) {
  int along(double side) => side.isInfinite
      ? count
      : ((side + mapButtonGap) / (mapButtonSize + mapButtonGap)).floor();
  final perColumn = along(height);
  final columns = along(width);
  if (count <= 0 || perColumn <= 0 || columns <= 0) return 0;
  final fit = perColumn * columns;
  return fit < count ? fit : count;
}

/// A map's own buttons, 48 dp each: "+" and "−" (S03-8 AC9, AC14) when
/// [zoomButtons] is on (off by default, S08-12, Q285: pinching zooms; the
/// switch is in "Map layers"), then
/// [last]: "Go to my location" on a property's map, "Show all properties"
/// on the overview (S04-15 AC9), and then [more]: "Show property" on a
/// property's map with something to show (S05-26), "Map layers" on the
/// overview (S04-45 AC1). New map buttons go here, so both maps lay them
/// out alike beside the cards (`MapOverlays`).
///
/// The list's order is the order they are kept (D47, S05-31): in the box
/// `MapOverlays` gives them, only the first [mapButtonsThatFit] of them
/// are built, so none is squeezed, cut or laid over something else; the
/// rest step aside while the map is too short for them (a long message
/// showing) and are back when there is room.
class MapButtons extends StatelessWidget {
  const MapButtons({
    super.key,
    required this.controller,
    required this.last,
    this.more = const [],
    this.zoomButtons = false,
  });

  final MapSurfaceController controller;

  /// Whether "+" and "−" show (S08-12): the phone's `map.zoomButtons`.
  final bool zoomButtons;

  /// The map's third button, styled with [mapButtonStyle].
  final Widget last;

  /// Any buttons under [last], each styled with [mapButtonStyle].
  final List<Widget> more;

  @override
  Widget build(BuildContext context) {
    final style = mapButtonStyle();
    return ListenableBuilder(
      listenable: controller,
      // A column; when the map is too short for one (large text on a small
      // phone, with the crosshair bar up), the buttons wrap into a second
      // column to its left rather than scroll out of view (D03-111), as
      // many as fit whole in the box (D47).
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final all = [
            if (zoomButtons) ...[
              IconButton.filledTonal(
                style: style,
                tooltip: 'Zoom in',
                onPressed: controller.canZoomIn ? controller.zoomIn : null,
                icon: const Icon(Icons.add),
              ),
              IconButton.filledTonal(
                style: style,
                tooltip: 'Zoom out',
                onPressed: controller.canZoomOut ? controller.zoomOut : null,
                icon: const Icon(Icons.remove),
              ),
            ],
            last,
            ...more,
          ];
          final shown = mapButtonsThatFit(
            all.length,
            width: constraints.maxWidth,
            height: constraints.maxHeight,
          );
          return Wrap(
            direction: Axis.vertical,
            alignment: WrapAlignment.end,
            spacing: mapButtonGap,
            runSpacing: mapButtonGap,
            children: all.take(shown).toList(),
          );
        },
      ),
    );
  }
}
