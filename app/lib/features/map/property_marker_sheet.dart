import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/property_labels.dart';
import '../../core/domain/map/inner_point.dart';
import 'map_data.dart';
import 'overview_sheet.dart' show OverviewSheetClosing;

/// Opens the sheet of the property marker on property [propertyId]'s own
/// map (S04-18 AC1): the property's name, where its point came from, and
/// "Place on map". True when "Place on map" was tapped; the map then opens
/// that route, after the sheet has closed.
Future<bool?> showPropertyMarkerSheet(
  BuildContext context, {
  required String propertyId,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => PropertyMarkerSheet(propertyId: propertyId),
);

/// The marker's sheet on a property's own map (S04-18 AC1, MAP-14): the
/// name in full, "Placed on the map" or "From the address (approximate)",
/// and "Place on map". It reads the property live, so a rename shows, and
/// it closes when the marker has gone (no placed point and no address's
/// point, or a boundary that shows the property instead).
class PropertyMarkerSheet extends ConsumerStatefulWidget {
  const PropertyMarkerSheet({super.key, required this.propertyId});

  final String propertyId;

  @override
  ConsumerState<PropertyMarkerSheet> createState() =>
      _PropertyMarkerSheetState();
}

class _PropertyMarkerSheetState extends ConsumerState<PropertyMarkerSheet>
    with OverviewSheetClosing<PropertyMarkerSheet> {
  @override
  Widget build(BuildContext context) {
    final property = ref.watch(mapPropertyPointProvider(widget.propertyId));
    final value = property.value;
    if (value == null) {
      // Loading, or an error (the map shows its own): nothing to read yet.
      if (property.hasError) closeSheet();
      return const SizedBox(height: 120);
    }
    // The marker shows a placed point or the address's (S04-4 AC3); with
    // neither, or once a boundary shows the property instead, it is gone.
    final source = switch (value.point) {
      PropertyMapPoint(
        point: _?,
        source: final source? &&
            (MapPointSource.placed || MapPointSource.address),
      ) =>
        source,
      _ => null,
    };
    if (source == null) {
      closeSheet();
      return const SizedBox(height: 120);
    }
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // In full, on as many lines as it needs (as S04-16 AC7's rows).
            Text(
              value.name,
              key: const ValueKey('property-marker-name'),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              mapPointSourceLabel(source),
              key: const ValueKey('property-marker-source'),
              style: theme.textTheme.bodyMedium?.merge(muted),
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              key: const ValueKey('property-marker-place-on-map'),
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.push_pin),
              label: const Text(placeOnMapLabel),
            ),
          ],
        ),
      ),
    );
  }
}
