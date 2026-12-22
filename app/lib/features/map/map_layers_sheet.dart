import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import '../../core/domain/write_refusal.dart';
import '../../core/map/saved_imagery_section.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/sheet_messenger.dart';
import 'overview_sheet.dart';

/// The "Layers" texts (S04-45 AC1; texts table; S09-1, M4).
abstract final class MapLayersTexts {
  /// The maps' one "Layers" button's tooltip, and its sheet's title
  /// (S09-1: was "Map layers" on the overview, and the property map had
  /// "Filters" and "Legend" in its app bar).
  static const title = 'Layers';

  /// The property map's section of the legend and the switches.
  static const onTheMap = 'On the map';

  /// The row that shows the legend over the map (S09-1).
  static const legend = 'Legend';
  static const legendNote = 'What each icon and line means';

  /// The sheet's switch.
  static const countyLines = 'County lines and names';

  /// Under the switch.
  static const countyLinesNote =
      'Approximate. They show when the map is zoomed out.';

  /// The zoom buttons' switch (S08-12, Q285), and under it.
  static const zoomButtons = 'Zoom buttons';
  static const zoomButtonsNote =
      'Show + and − on the map, for use with gloves. Pinching always zooms.';
}

/// Opens the overview's "Layers" (S04-45 AC1; overview design 10.4; S09-1)
/// in the Map tab's navigator: "County lines and names", "Zoom buttons" and
/// "Saved imagery" (R2: the store every property shares, and clearing
/// it). A property's map opens its own "Layers" (`showMapFiltersSheet`),
/// which holds its filters, the legend, the zoom buttons and saving that
/// property's imagery. Its switches are saved on this phone as they turn,
/// so the map behind the sheet follows them.
Future<void> showMapLayersSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const MapLayersSheet(),
    );

/// The overview's "Layers": [MapLayersSwitches] for the overview, then
/// [SavedImagerySection]. It closes when the overview ends by any route.
class MapLayersSheet extends ConsumerStatefulWidget {
  const MapLayersSheet({super.key});

  @override
  ConsumerState<MapLayersSheet> createState() => _MapLayersSheetState();
}

class _MapLayersSheetState extends ConsumerState<MapLayersSheet>
    with OverviewSheetClosing<MapLayersSheet> {
  /// The sheet's own messenger, so a choice that can't be saved says so
  /// over the sheet (S04-34 AC7).
  final _sheetMessenger = GlobalKey<SheetMessengerState>();

  @override
  Widget build(BuildContext context) {
    closeWhenOverviewEnds();
    final theme = Theme.of(context);
    return SheetMessenger(
      key: _sheetMessenger,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    MapLayersTexts.title,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              MapLayersSwitches(
                overview: true,
                onFailed: (message) =>
                    _sheetMessenger.currentState?.show(message),
              ),
              const SizedBox(height: 8),
              // R2 (S09-1): from Property details; it covers every
              // property.
              const SavedImagerySection(inset: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// On the overview, the switch "County lines and names", off until the
/// user turns it on (D34): the overview's county lines and the counties'
/// names, together. Under it, "Approximate. They show when the map is
/// zoomed out.", since the lines are simplified for small-scale maps and
/// hide past the file's `maxZoom` (D39). On both maps, "Zoom buttons", off
/// until turned on (S08-12, Q285): the maps' "+" and "−". A choice that
/// can't be saved goes to [onFailed] and the switch shows the stored value
/// again (S04-34 AC6).
class MapLayersSwitches extends ConsumerStatefulWidget {
  const MapLayersSwitches({
    super.key,
    required this.overview,
    required this.onFailed,
  });

  /// Whether it is on the overview (county lines), not a property's map.
  final bool overview;
  final ValueChanged<String> onFailed;

  @override
  ConsumerState<MapLayersSwitches> createState() => _MapLayersSwitchesState();
}

class _MapLayersSwitchesState extends ConsumerState<MapLayersSwitches>
    with SheetAsking<MapLayersSwitches> {
  /// The value last turned to here, shown in place of the stored one, so
  /// the switch moves at once rather than when the stored value comes
  /// back. Dropped when it can't be saved.
  bool? _turning;

  /// The zoom buttons' value last turned to here, as [_turning] (S08-12).
  bool? _turningZoom;

  /// Saves [on] on this phone. When it can't be saved, "The change
  /// couldn't be saved." shows over the sheet, and the switch shows the
  /// stored value again (S04-34 AC6, as the map's filters do).
  void _set(bool on) {
    setState(() => _turning = on);
    final asked = ask();
    unawaited(() async {
      final saved = await writeSucceeded(
        () => ref.read(mapLayersStoreProvider).setCountyLines(on),
      );
      // Saved, or the sheet has closed (the overview ended): nothing to
      // put back or say over it.
      if (!asked.still || saved) return;
      if (_turning == on) setState(() => _turning = null);
      widget.onFailed(photoChangeFailedMessage);
    }());
  }

  /// Saves the zoom buttons' [on] on this phone, as [_set] does (S08-12).
  void _setZoom(bool on) {
    setState(() => _turningZoom = on);
    final asked = ask();
    unawaited(() async {
      final saved = await writeSucceeded(
        () => ref.read(mapLayersStoreProvider).setZoomButtons(on),
      );
      if (!asked.still || saved) return;
      if (_turningZoom == on) setState(() => _turningZoom = null);
      widget.onFailed(photoChangeFailedMessage);
    }());
  }

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(countyLinesProvider).value ?? false;
    final on = _turning ?? stored;
    final zoom = _turningZoom ?? ref.watch(zoomButtonsProvider).value ?? false;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.overview)
          SwitchListTile(
            key: const ValueKey('map-layers-county-lines'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: const Text(MapLayersTexts.countyLines),
            subtitle: const Text(MapLayersTexts.countyLinesNote),
            value: on,
            onChanged: _set,
          ),
        SwitchListTile(
          key: const ValueKey('map-layers-zoom-buttons'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          title: const Text(MapLayersTexts.zoomButtons),
          subtitle: const Text(MapLayersTexts.zoomButtonsNote),
          value: zoom,
          onChanged: _setZoom,
        ),
      ],
    );
  }
}
