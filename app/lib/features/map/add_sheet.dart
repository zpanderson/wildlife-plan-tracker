import 'package:material_ui/material_ui.dart';

/// The "Add to the map" sheet's texts (S03-9 AC1).
abstract final class AddSheetTexts {
  static const title = 'Add to the map';
  static const pointAtMyLocation = 'Point at my location';
  static const pointAtCentre = 'Point at the centre of the map';
  static const longPressTip = 'Or long-press the map to place a point there.';
  static const line = 'Line';
  static const area = 'Area';
  static const boundary = 'Property boundary';
  static const editBoundary = 'Edit property boundary';
}

/// What the user chose in the "Add to the map" sheet: a point (S03-9), a
/// line or an area (S03-11), or the property boundary (S03-12).
enum AddToMapChoice { pointAtMyLocation, pointAtCentre, line, area, boundary }

/// Shows the "Add to the map" sheet (S03-9 AC1) and returns the choice, or
/// null when it was closed without one. With [hasBoundary], the boundary's
/// row reads "Edit property boundary" (S03-12).
Future<AddToMapChoice?> showAddToMapSheet(
  BuildContext context, {
  bool hasBoundary = false,
}) => showModalBottomSheet<AddToMapChoice>(
  context: context,
  showDragHandle: true,
  builder: (context) => AddToMapSheet(hasBoundary: hasBoundary),
);

/// The sheet's content: one 56 dp row per way of adding, the long-press
/// tip under the points, then lines, areas and the boundary.
class AddToMapSheet extends StatelessWidget {
  const AddToMapSheet({super.key, this.hasBoundary = false});

  /// Whether the property has a boundary (S03-12: "Edit property
  /// boundary").
  final bool hasBoundary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void choose(AddToMapChoice choice) => Navigator.of(context).pop(choice);
    return SafeArea(
      // Scrolls when larger text makes it taller than a sheet may be.
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                AddSheetTexts.title,
                style: theme.textTheme.titleLarge,
              ),
            ),
            ListTile(
              key: const ValueKey('add-point-at-my-location'),
              minTileHeight: 56,
              leading: const Icon(Icons.my_location),
              title: const Text(AddSheetTexts.pointAtMyLocation),
              onTap: () => choose(AddToMapChoice.pointAtMyLocation),
            ),
            ListTile(
              key: const ValueKey('add-point-at-centre'),
              minTileHeight: 56,
              leading: const Icon(Icons.filter_center_focus),
              title: const Text(AddSheetTexts.pointAtCentre),
              onTap: () => choose(AddToMapChoice.pointAtCentre),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Row(
                children: [
                  Icon(
                    Icons.touch_app_outlined,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AddSheetTexts.longPressTip,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const ValueKey('add-line'),
              minTileHeight: 56,
              leading: const Icon(Icons.polyline),
              title: const Text(AddSheetTexts.line),
              onTap: () => choose(AddToMapChoice.line),
            ),
            ListTile(
              key: const ValueKey('add-area'),
              minTileHeight: 56,
              leading: const Icon(Icons.pentagon_outlined),
              title: const Text(AddSheetTexts.area),
              onTap: () => choose(AddToMapChoice.area),
            ),
            ListTile(
              key: const ValueKey('add-boundary'),
              minTileHeight: 56,
              leading: const Icon(Icons.fence),
              title: Text(
                hasBoundary
                    ? AddSheetTexts.editBoundary
                    : AddSheetTexts.boundary,
              ),
              onTap: () => choose(AddToMapChoice.boundary),
            ),
          ],
        ),
      ),
    );
  }
}
