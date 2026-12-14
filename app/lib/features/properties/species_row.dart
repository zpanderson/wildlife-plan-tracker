import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/census_providers.dart';
import '../../core/domain/census/species_list.dart';

/// Property details' "Species" row (S07-5 AC1; CEN-7, design 6.1), after
/// "Map icons" and built like it: how many species the property's pickers
/// show ("6 listed"), opening "Species" by route (D10). Nothing shows
/// under the label while the list loads; "The species list couldn't be
/// loaded." when it can't be read (AC9).
class SpeciesRow extends ConsumerWidget {
  const SpeciesRow({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final list = ref.watch(propertySpeciesListProvider(propertyId));
    final summary = list.hasError
        ? SpeciesTexts.loadFailed
        : switch (list.value) {
            final ready? => SpeciesTexts.listed(ready.listedCount),
            null => null,
          };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      // Read as one button: "Species, 6 listed".
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            key: const ValueKey('species-row'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => context.push(AppRoutes.species(propertyId)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          SpeciesTexts.title,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (summary != null)
                          Text(
                            summary,
                            key: const ValueKey('species-summary'),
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
