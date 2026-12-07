import 'package:material_ui/material_ui.dart';

import '../../core/map/map_surface.dart';

/// The style of a map button: 48 dp each way (S03-8 AC14, NFR-5). The
/// third button a map passes to [MapButtons] uses it too.
ButtonStyle mapButtonStyle() {
  const size = Size(48, 48);
  return IconButton.styleFrom(minimumSize: size, fixedSize: size);
}

/// A map's own buttons, 48 dp each: "+" and "−" (S03-8 AC9, AC14), then
/// [last]: "Go to my location" on a property's map, "Show all properties"
/// on the overview (S04-15 AC9), and then [more]: "Show property" on a
/// property's map with something to show (S05-26), "Map layers" on the
/// overview (S04-45 AC1). New map buttons go here, so both maps lay them
/// out alike beside the cards (`MapOverlays`).
class MapButtons extends StatelessWidget {
  const MapButtons({
    super.key,
    required this.controller,
    required this.last,
    this.more = const [],
  });

  final MapSurfaceController controller;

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
      // column to its left rather than scroll out of view (D03-111).
      builder: (context, _) => Wrap(
        direction: Axis.vertical,
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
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
          last,
          ...more,
        ],
      ),
    );
  }
}
