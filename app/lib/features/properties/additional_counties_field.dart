import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog/county_directory.dart';
import '../../core/catalog/county_directory_provider.dart';
import '../../core/widgets/county_picker_screen.dart';
import 'county_names.dart';
import 'property_texts.dart';

/// "Additional counties" on the property form (S03-29 AC8): each chosen
/// county as a chip with a remove button, then "Add county", which opens
/// "Choose county" without the County above and the counties already
/// chosen. The form holds the list.
class AdditionalCountiesField extends ConsumerWidget {
  const AdditionalCountiesField({
    super.key,
    required this.counties,
    required this.countyFips,
    required this.onAdd,
    required this.onRemove,
  });

  /// The additional counties' FIPS codes, in the order chosen.
  final List<String> counties;

  /// The County's FIPS code, left out of the picker.
  final String? countyFips;
  final ValueChanged<County> onAdd;
  final ValueChanged<String> onRemove;

  Future<void> _add(BuildContext context) async {
    final county = await CountyPickerScreen.open(
      context,
      exclude: {?countyFips, ...counties},
    );
    if (county != null) onAdd(county);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final directory = ref.watch(countyDirectoryProvider);
    final failed = directory.hasError && !directory.hasValue;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      key: const ValueKey('additional-counties'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              additionalCountiesLabel,
              style: theme.textTheme.titleSmall,
            ),
          ),
          if (counties.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final fips in counties)
                  _CountyChip(
                    key: ValueKey('additional-county-$fips'),
                    name: countyDisplayName(directory.value, fips),
                    onRemove: () => onRemove(fips),
                  ),
              ],
            ),
          ],
          TextButton.icon(
            // The picker says so itself when the list can't be loaded.
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
            label: const Text(addCountyLabel),
          ),
          Text(
            // The County field above already says when the list fails; here
            // only when chosen counties can't be named.
            failed && counties.isNotEmpty
                ? countyListFailedMessage
                : additionalCountiesHelper,
            style: muted,
          ),
        ],
      ),
    );
  }
}

/// A chosen county: its name and a remove button at least 48 dp square.
class _CountyChip extends StatelessWidget {
  const _CountyChip({super.key, required this.name, required this.onRemove});

  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              name,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: scheme.onSecondaryContainer),
            ),
          ),
          IconButton(
            tooltip: removeCountyTooltip(name),
            icon: Icon(Icons.close, color: scheme.onSecondaryContainer),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
