import 'package:material_ui/material_ui.dart';

/// The "Add to the map" sheet's texts (S03-9 AC1).
abstract final class AddSheetTexts {
  static const title = 'Add to the map';
  static const pointAtMyLocation = 'Point at my location';
  static const pointAtCentre = 'Point at the centre of the map';
  static const longPressTip = 'Or long-press the map to place a point there.';
}

/// What the user chose in the "Add to the map" sheet. S03-11 adds lines and
/// areas, and S03-12 the property boundary.
enum AddToMapChoice { pointAtMyLocation, pointAtCentre }

/// Shows the "Add to the map" sheet (S03-9 AC1) and returns the choice, or
/// null when it was closed without one.
Future<AddToMapChoice?> showAddToMapSheet(BuildContext context) =>
    showModalBottomSheet<AddToMapChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => const AddToMapSheet(),
    );

/// The sheet's content: one 48 dp row per way of adding, and the
/// long-press tip.
class AddToMapSheet extends StatelessWidget {
  const AddToMapSheet({super.key});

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
          ],
        ),
      ),
    );
  }
}
