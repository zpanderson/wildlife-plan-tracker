import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog/county_directory_provider.dart';
import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/catalog/property_location.dart';
import 'county_picker_screen.dart';

/// "County" on the property form and the wizard's property step (S02-6
/// AC1–AC5, AC10): reads "Choose county" or the county, and opens the
/// picker. Picking fills in the district and suggests the ecoregion.
class CountyField extends ConsumerWidget {
  const CountyField({
    super.key,
    required this.location,
    required this.onChanged,
  });

  final PropertyLocation location;
  final ValueChanged<PropertyLocation> onChanged;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final county = await CountyPickerScreen.open(
      context,
      query: location.hasUnpickedCounty ? location.county! : '',
    );
    if (county == null) return;
    final ecoregions = switch (ref.read(ecoregionDataProvider)) {
      AsyncData(:final value) => value.ecoregionsForCounty(county.fips),
      _ => const <Never>[],
    };
    onChanged(location.pickCounty(county, countyEcoregions: ecoregions));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final directory = ref.watch(countyDirectoryProvider);
    final failed = directory.hasError && !directory.hasValue;
    final county = location.county;
    final theme = Theme.of(context);
    final helper = failed
        ? "The county list couldn't be loaded."
        : location.hasUnpickedCounty
        ? unpickedCountyHelper
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        button: true,
        child: InkWell(
          key: const ValueKey('county-field'),
          borderRadius: BorderRadius.circular(4),
          onTap: directory.hasValue ? () => _pick(context, ref) : null,
          child: InputDecorator(
            isEmpty: false,
            decoration: InputDecoration(
              labelText: 'County',
              border: const OutlineInputBorder(),
              helperText: helper,
              helperMaxLines: 3,
              suffixIcon: county != null
                  ? IconButton(
                      tooltip: 'Clear county',
                      icon: const Icon(Icons.clear),
                      onPressed: () => onChanged(location.clearCounty()),
                    )
                  : const Icon(Icons.arrow_drop_down),
            ),
            child: Text(
              county ?? 'Choose county',
              key: const ValueKey('county-value'),
              style: county == null
                  ? theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    )
                  : theme.textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
  }
}
