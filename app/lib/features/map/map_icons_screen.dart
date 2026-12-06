import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/map_icons.dart';
import '../../core/domain/map/map_symbol.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/map/feature_badge.dart';
import '../../core/map/map_providers.dart';
import '../../core/widgets/system_bar.dart';

/// The texts of "Map icons" and its picker (S04-9).
abstract final class MapIconsTexts {
  static const title = 'Map icons';
  static const changed = 'Changed';
  static String pickerTitle(String label) => 'Icon for $label';
  static const suggested = 'Suggested';
  static const allIcons = 'All icons';
  static const defaultPicture = 'Default';
  static const current = 'Current';
  static const reset = 'Reset to default';
  static const saveFailed = "The icon couldn't be saved. Try again.";
  static const loadFailed = "The map icons couldn't be loaded.";
  static const propertyMissing = 'This property no longer exists.';
}

/// "Map icons" for property [propertyId] (S04-9 AC6; O31, design 4.6):
/// every symbol of this build under "Points", "Lines", "Areas" and
/// "Activities", each with its picture on its disc, its label, and
/// "Changed" when the property shows another picture than the default.
/// A row opens its picker. Reached by route from the legend and from
/// Property details (D10).
class MapIconsScreen extends ConsumerWidget {
  const MapIconsScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final property = ref.watch(propertyProvider(propertyId));
    final choices = ref.watch(symbolChoicesProvider(propertyId));
    final Widget body;
    if (property.hasValue && property.value == null) {
      body = const _Message(MapIconsTexts.propertyMissing);
    } else if (property.hasError || choices.hasError) {
      body = const _Message(MapIconsTexts.loadFailed);
    } else if (!property.hasValue || !choices.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = _list(context, choices.requireValue);
    }
    return Scaffold(
      appBar: AppBar(title: const Text(MapIconsTexts.title)),
      body: body,
    );
  }

  Widget _list(BuildContext context, SymbolChoices choices) {
    final rows = mapIconRows();
    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
      children: [
        for (final group in MapIconGroup.values) ...[
          _Heading(group.label, key: ValueKey('map-icons-${group.name}')),
          for (final row in rows)
            if (row.group == group)
              ListTile(
                key: ValueKey('map-icon-${row.symbol.name}'),
                minTileHeight: 56,
                leading: FeatureBadge(
                  picture: choices.pictureFor(row.symbol),
                  activity: row.discActivity,
                ),
                title: Text(row.label),
                subtitle: choices.isChanged(row.symbol)
                    ? const Text(MapIconsTexts.changed)
                    : null,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(
                  AppRoutes.mapIconPicker(propertyId, row.symbol),
                ),
              ),
        ],
      ],
    );
  }
}

/// The picker "Icon for Feeder" (S04-9 AC7): "Suggested", the default
/// first and marked "Default"; "All icons", the rest of the library by
/// label (Q175); then "Reset to default", on only when [symbol] is
/// changed. The current picture has a check. Tapping a picture saves it at
/// once and returns to the list; tapping the default resets; Back changes
/// nothing.
class MapIconPickerScreen extends ConsumerStatefulWidget {
  const MapIconPickerScreen({
    super.key,
    required this.propertyId,
    required this.symbol,
  });

  final String propertyId;
  final MapSymbol symbol;

  @override
  ConsumerState<MapIconPickerScreen> createState() =>
      _MapIconPickerScreenState();
}

class _MapIconPickerScreenState extends ConsumerState<MapIconPickerScreen> {
  var _saving = false;

  late final MapIconRow _row = mapIconRowOf(widget.symbol);
  late final MapIconChoices _pictures = mapIconChoices(widget.symbol);

  /// Saves [pictureId] (null resets) and returns to the list; on a failure
  /// says so and stays.
  Future<void> _save(String? pictureId) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(mapSymbolChoiceRepositoryProvider)
          .setPicture(widget.propertyId, widget.symbol, pictureId);
    } on Object catch (error) {
      // A refusal or a failed save; anything else is a bug and surfaces
      // (S05-21 AC3).
      if (!isWriteRefusal(error)) rethrow;
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(MapIconsTexts.saveFailed)));
      return;
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final choices = ref.watch(symbolChoicesProvider(widget.propertyId));
    final Widget body;
    if (choices.hasError) {
      body = const _Message(MapIconsTexts.loadFailed);
    } else if (!choices.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = _list(choices.requireValue);
    }
    return Scaffold(
      appBar: AppBar(title: Text(MapIconsTexts.pickerTitle(_row.label))),
      body: body,
    );
  }

  Widget _list(SymbolChoices choices) {
    final current = choices.pictureFor(widget.symbol).id;
    final defaultId = defaultPictureOf(widget.symbol).id;
    Widget tile(SymbolPicture picture) {
      final isCurrent = picture.id == current;
      final isDefault = picture.id == defaultId;
      return ListTile(
        key: ValueKey('map-icon-picture-${picture.id}'),
        minTileHeight: 56,
        selected: isCurrent,
        enabled: !_saving,
        leading: FeatureBadge(picture: picture, activity: _row.discActivity),
        title: Text(picture.label, semanticsLabel: spokenPictureLabel(picture)),
        subtitle: isDefault ? const Text(MapIconsTexts.defaultPicture) : null,
        trailing: isCurrent
            ? const Icon(Icons.check, semanticLabel: MapIconsTexts.current)
            : null,
        // The default is stored as no choice: the same write as a reset.
        onTap: () => _save(isDefault ? null : picture.id),
      );
    }

    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
      children: [
        const _Heading(
          MapIconsTexts.suggested,
          key: ValueKey('map-icons-suggested'),
        ),
        for (final picture in _pictures.suggested) tile(picture),
        const _Heading(MapIconsTexts.allIcons, key: ValueKey('map-icons-all')),
        for (final picture in _pictures.others) tile(picture),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              key: const ValueKey('map-icons-reset'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: !_saving && choices.isChanged(widget.symbol)
                  ? () => _save(null)
                  : null,
              child: const Text(MapIconsTexts.reset),
            ),
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
