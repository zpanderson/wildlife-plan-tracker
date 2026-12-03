import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/map/map_providers.dart';

/// The row's label.
const mapIconsLabel = 'Map icons';

/// The row's summary: "App defaults", or how many symbols are changed
/// ("1 changed", "3 changed").
String mapIconsSummary(SymbolChoices choices) {
  final changed = choices.changedCount;
  return changed == 0 ? 'App defaults' : '$changed changed';
}

/// Property details' "Map icons" row (S04-9 AC6, AC8): how many of the
/// property's map icons are changed, opening "Map icons" by route (D10).
/// The defaults show while the choices load.
class MapIconsRow extends ConsumerWidget {
  const MapIconsRow({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final choices = ref.watch(symbolChoicesOrDefaultsProvider(propertyId));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      // Read as one button: "Map icons, App defaults".
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            key: const ValueKey('map-icons-row'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => context.push(AppRoutes.mapIcons(propertyId)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mapIconsLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          mapIconsSummary(choices),
                          key: const ValueKey('map-icons-summary'),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
