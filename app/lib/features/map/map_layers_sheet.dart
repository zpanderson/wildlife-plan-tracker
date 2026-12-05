import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/sheet_messenger.dart';
import 'overview_sheet.dart';

/// The "Map layers" texts (S04-45 AC1; texts table).
abstract final class MapLayersTexts {
  /// The overview's fourth map button's tooltip, and the sheet's title.
  static const title = 'Map layers';

  /// The sheet's switch.
  static const countyLines = 'County lines and names';

  /// Under the switch.
  static const countyLinesNote =
      'Approximate. They show when the map is zoomed out.';
}

/// Opens "Map layers" (S04-45 AC1; overview design 10.4) in the Map tab's
/// navigator, over the overview. Its switch is saved on this phone as it
/// turns, so the map behind the sheet follows it.
Future<void> showMapLayersSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const MapLayersSheet(),
    );

/// One switch, "County lines and names", off until the user turns it on
/// (D34): the overview's county lines and the counties' names, together.
/// Under it, "Approximate. They show when the map is zoomed out.", since
/// the lines are simplified for small-scale maps and hide past the file's
/// `maxZoom` (D39). It closes when the overview ends by any route.
class MapLayersSheet extends ConsumerStatefulWidget {
  const MapLayersSheet({super.key});

  @override
  ConsumerState<MapLayersSheet> createState() => _MapLayersSheetState();
}

class _MapLayersSheetState extends ConsumerState<MapLayersSheet>
    with OverviewSheetClosing<MapLayersSheet>, SheetAsking<MapLayersSheet> {
  /// The sheet's own messenger, so a choice that can't be saved says so
  /// over the sheet (S04-34 AC7).
  final _sheetMessenger = GlobalKey<SheetMessengerState>();

  /// The value last turned to here, shown in place of the stored one, so
  /// the switch moves at once rather than when the stored value comes
  /// back. Dropped when it can't be saved.
  bool? _turning;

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
      _sheetMessenger.currentState?.show(photoChangeFailedMessage);
    }());
  }

  @override
  Widget build(BuildContext context) {
    closeWhenOverviewEnds();
    final stored = ref.watch(countyLinesProvider).value ?? false;
    final on = _turning ?? stored;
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
              SwitchListTile(
                key: const ValueKey('map-layers-county-lines'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: const Text(MapLayersTexts.countyLines),
                subtitle: const Text(MapLayersTexts.countyLinesNote),
                value: on,
                onChanged: _set,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
