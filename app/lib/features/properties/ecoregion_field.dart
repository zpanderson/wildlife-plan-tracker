import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog/ecoregion_data.dart';
import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/catalog/property_location.dart';

/// "Ecoregion" (S02-6 AC6–AC10): "Not set" and TPWD's ecoregions in the
/// data file's order, with the county's suggestions.
class EcoregionField extends ConsumerWidget {
  const EcoregionField({
    super.key,
    required this.location,
    required this.onChanged,
  });

  final PropertyLocation location;
  final ValueChanged<PropertyLocation> onChanged;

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
    final fips = location.countyFips;
    final countyEcoregions = fips == null
        ? const <Ecoregion>[]
        : ecoregions.ecoregionsForCounty(fips);
    final county = location.hasPickedCounty ? location.county : null;
    final helper = ecoregionHelper(
      location,
      county: county,
      countyEcoregions: countyEcoregions,
      data: ecoregions,
    );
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
          if (county != null && countyEcoregions.length > 1) ...[
            const SizedBox(height: 8),
            Text(
              severalEcoregionsNote(county),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final ecoregion in countyEcoregions)
                  ActionChip(
                    label: Text(ecoregion.name),
                    onPressed: () =>
                        onChanged(location.chooseEcoregion(ecoregion)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
