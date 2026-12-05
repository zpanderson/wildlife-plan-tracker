import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/property_labels.dart';
import 'overview_data.dart';
import 'overview_sheet.dart';

/// The overview's card while any property isn't on the map (S04-16 AC2;
/// overview design 4.4): "2 properties aren't on the map" with "Show",
/// among the overview's status cards, where the filter bar and the offline
/// banner go on the property's map.
class NotOnMapCard extends StatelessWidget {
  const NotOnMapCard({super.key, required this.count, required this.onShow});

  /// How many properties aren't on the map: one or more.
  final int count;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: const ValueKey('overview-not-on-map-card'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        // "Show" beside the count while it fits; with larger text, on a
        // line of its own under it, as the property map's filter bar.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_off, color: colors.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      OverviewTexts.notOnMapCount(count),
                      style: TextStyle(color: colors.onSurface),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              key: const ValueKey('overview-not-on-map-show'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onShow,
              child: const Text(OverviewTexts.show),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens "Not on the map" (S04-16 AC3; overview design 4.4) in the Map
/// tab's navigator, over the overview. Opening it changes nothing.
Future<void> showNotOnMapSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const NotOnMapSheet(),
    );

/// Every property that isn't on the map, one row each: the name in full
/// (S04-16 AC7), why, in Property details' words ("Not placed" or "Shape
/// can't be shown in this version", S04-2 AC4), and "Place on map", which
/// a screen reader hears with the name (S04-16 AC8).
///
/// "Place on map" pushes the existing route, `AppRoutes.placeOnMap`, over
/// the overview and this sheet, and leaves the current property as it is.
/// The rows are read from the live list: a property placed there leaves
/// its row once it is saved, and the sheet closes when no row is left
/// (S04-16 AC4), or when the overview ends by any route.
class NotOnMapSheet extends ConsumerStatefulWidget {
  const NotOnMapSheet({super.key});

  @override
  ConsumerState<NotOnMapSheet> createState() => _NotOnMapSheetState();
}

class _NotOnMapSheetState extends ConsumerState<NotOnMapSheet>
    with OverviewSheetClosing<NotOnMapSheet> {
  @override
  Widget build(BuildContext context) {
    closeWhenOverviewEnds();
    final data = ref.watch(overviewDataProvider).value;
    if (data == null) return const SizedBox(height: 120);
    final rows = data.placement.notOnMap;
    if (rows.isEmpty) {
      closeSheet();
      return const SizedBox(height: 120);
    }
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
            child: Text(
              OverviewTexts.notOnMapTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          Flexible(
            child: ListView.separated(
              key: const ValueKey('not-on-map-rows'),
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final row = rows[index];
                return _NotOnMapRow(
                  key: ValueKey('not-on-map-row-${row.id}'),
                  name: row.name,
                  reason: notOnMapReasonLabel(row.reason),
                  onPlace: () => context.push(AppRoutes.placeOnMap(row.id)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// One property's row in "Not on the map".
class _NotOnMapRow extends StatelessWidget {
  const _NotOnMapRow({
    super.key,
    required this.name,
    required this.reason,
    required this.onPlace,
  });

  final String name;
  final String reason;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // In full, on as many lines as it needs (S04-16 AC7).
                Text(name, style: theme.textTheme.titleMedium),
                Text(reason, style: theme.textTheme.bodyMedium?.merge(muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: onPlace,
            // Read with the name: "Place on map, Bar B" (S04-16 AC8).
            child: Semantics(
              label: OverviewTexts.placeOnMapFor(name),
              excludeSemantics: true,
              child: const Text(placeOnMapLabel),
            ),
          ),
        ],
      ),
    );
  }
}
