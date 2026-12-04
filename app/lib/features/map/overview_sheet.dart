import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/map_overview.dart';
import '../../core/app/property_labels.dart';
import '../../core/domain/map/geo_point.dart';
import 'overview_data.dart';

/// The overview's texts (S04-15; overview design, texts).
abstract final class OverviewTexts {
  /// A row's button: makes the property current and shows its map (AC5).
  static const openMap = 'Open map';

  /// The group sheet's button: fits its properties (AC6).
  static const zoomIn = 'Zoom in';

  /// The map's third button and its tooltip: fits every property (AC7).
  static const showAll = 'Show all properties';

  /// A group sheet's title: "3 properties here" (AC6).
  static String here(int count) => '$count properties here';
}

/// What the user chose in a marker's sheet.
sealed class OverviewSheetResult {
  const OverviewSheetResult();
}

/// "Open map" on property [propertyId]'s row (S04-15 AC5).
final class OverviewOpenMap extends OverviewSheetResult {
  const OverviewOpenMap(this.propertyId);

  final String propertyId;
}

/// "Zoom in": fit [points], the group's properties (S04-15 AC6).
final class OverviewZoomIn extends OverviewSheetResult {
  const OverviewZoomIn(this.points);

  final List<GeoPoint> points;
}

/// Opens the sheet of a marker standing for [propertyIds], the anchor first
/// (S04-15 AC4, AC6; overview design 4.3). It opens in the Map tab's
/// navigator, over the overview, which draws the marker selected until it
/// closes. Opening it changes nothing (Q176): only "Open map" chooses a
/// property, through the overview, after the sheet has closed.
Future<OverviewSheetResult?> showOverviewMarkerSheet(
  BuildContext context, {
  required List<String> propertyIds,
}) => showModalBottomSheet<OverviewSheetResult>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => OverviewMarkerSheet(propertyIds: propertyIds),
);

/// A marker's properties, one row each: the name in full (two lines at
/// most), county and acres, where its point comes from, and "Open map".
/// With several, the title "3 properties here" and, unless they all share
/// one point, "Zoom in" (S04-15 AC4, AC6).
///
/// The rows are read by id from the live list (overview design 4.3): a
/// property renamed while the sheet is open changes its row, one removed
/// (or no longer on the map) leaves it, and the sheet closes when no row is
/// left, or when the overview ends by any route (S04-15 AC10).
class OverviewMarkerSheet extends ConsumerStatefulWidget {
  const OverviewMarkerSheet({super.key, required this.propertyIds});

  /// The marker's properties when it was tapped, the anchor first.
  final List<String> propertyIds;

  @override
  ConsumerState<OverviewMarkerSheet> createState() =>
      _OverviewMarkerSheetState();
}

class _OverviewMarkerSheetState extends ConsumerState<OverviewMarkerSheet> {
  var _closing = false;

  /// Closes the sheet with no result, once, after the frame: the overview
  /// has ended, or every row has gone.
  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route == null || !route.isActive) return;
      final navigator = Navigator.of(context);
      if (route.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(mapOverviewProvider, (_, showing) {
      if (!showing) _close();
    });
    final data = ref.watch(overviewDataProvider).value;
    if (data == null) return const SizedBox(height: 120);
    final rows = [
      for (final id in widget.propertyIds)
        if (data.row(id) case final row? when data.placedById(id) != null)
          (id: id, name: row.name, placed: data.placedById(id)!),
    ];
    if (rows.isEmpty) {
      _close();
      return const SizedBox(height: 120);
    }
    final theme = Theme.of(context);
    final points = [for (final row in rows) row.placed.point];
    final group = rows.length > 1;
    final canZoomIn = group && points.any((p) => p != points.first);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (group)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    OverviewTexts.here(rows.length),
                    style: theme.textTheme.titleLarge,
                  ),
                  if (canZoomIn)
                    TextButton.icon(
                      key: const ValueKey('overview-zoom-in'),
                      onPressed: () =>
                          Navigator.of(context).pop(OverviewZoomIn(points)),
                      icon: const Icon(Icons.zoom_in),
                      label: const Text(OverviewTexts.zoomIn),
                    ),
                ],
              ),
            ),
          Flexible(
            child: ListView.separated(
              key: const ValueKey('overview-sheet-rows'),
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final row = rows[index];
                return _PropertyRow(
                  key: ValueKey('overview-row-${row.id}'),
                  name: row.name,
                  subtitle: data.subtitle(row.id),
                  source: mapPointSourceLabel(row.placed.source),
                  onOpenMap: () =>
                      Navigator.of(context).pop(OverviewOpenMap(row.id)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// One property's row in a marker's sheet.
class _PropertyRow extends StatelessWidget {
  const _PropertyRow({
    super.key,
    required this.name,
    required this.subtitle,
    required this.source,
    required this.onOpenMap,
  });

  final String name;
  final String? subtitle;
  final String source;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final subtitle = this.subtitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                if (subtitle != null)
                  Text(subtitle, style: theme.textTheme.bodyMedium),
                Text(source, style: theme.textTheme.bodyMedium?.merge(muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: onOpenMap,
            child: const Text(OverviewTexts.openMap),
          ),
        ],
      ),
    );
  }
}
