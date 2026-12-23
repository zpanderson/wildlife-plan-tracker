import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/ecoregion_data_provider.dart';
import '../catalog/property_location.dart';

/// "Ecoregion" (S02-6 AC6–AC10): "Not set" and every ecoregion in the data
/// file, in the file's order. The list never depends on the county (Q81).
class EcoregionField extends ConsumerWidget {
  const EcoregionField({
    super.key,
    required this.location,
    required this.onChanged,
    this.note,
  });

  final PropertyLocation location;
  final ValueChanged<PropertyLocation> onChanged;

  /// Said under the ecoregion when nothing else is, e.g. where it came
  /// from (S14-4).
  final String? note;

  /// The dropdown's value for "Not set" (no ecoregion key is empty).
  static const _notSet = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final data = ref.watch(ecoregionDataProvider);
    if (!data.hasValue) {
      final failed = data.hasError;
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Ecoregion',
            border: const OutlineInputBorder(),
            helperText: failed
                ? "The ecoregion list couldn't be loaded."
                : null,
            helperMaxLines: 3,
            // Not `enabled: false`: the disabled color fails the contrast
            // guideline outdoors (D02-4). Nothing here can be tapped anyway.
          ),
          child: Text(
            location.ecoregion ?? (failed ? 'Not set' : 'Loading…'),
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }
    final ecoregions = data.requireValue;
    final helper = ecoregionHelper(location, data: ecoregions) ?? note;
    // A key the data doesn't have shows as "Not set" (D02-5); the dropdown
    // needs its value to be one of its items.
    final key = location.ecoregionKey;
    final value = key != null && ecoregions.byKey(key) != null ? key : _notSet;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InputDecorator(
            decoration: InputDecoration(
              labelText: 'Ecoregion',
              border: const OutlineInputBorder(),
              helperText: helper,
              helperMaxLines: 3,
              contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const ValueKey('ecoregion-dropdown'),
                isExpanded: true,
                value: value,
                items: [
                  const DropdownMenuItem(
                    value: _notSet,
                    child: Text('Not set'),
                  ),
                  for (final ecoregion in ecoregions.ecoregions)
                    DropdownMenuItem(
                      value: ecoregion.key,
                      child: Text(ecoregion.name),
                    ),
                ],
                onChanged: (key) => onChanged(
                  location.chooseEcoregion(
                    key == null || key == _notSet
                        ? null
                        : ecoregions.byKey(key),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
