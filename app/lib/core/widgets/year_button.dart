import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/year_providers.dart';

/// The AppBar's year button (LOG-8, S01-10 AC1): shows the year Home and
/// Entries show, and its menu lists the selectable years newest first.
class YearButton extends ConsumerWidget {
  const YearButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = ref.watch(shownYearProvider);
    final years = ref.watch(selectableYearsProvider) ?? [year];
    return PopupMenuButton<int>(
      tooltip: 'Year',
      initialValue: year,
      onSelected: ref.read(selectedYearProvider.notifier).select,
      itemBuilder: (_) => [
        for (final y in years) PopupMenuItem(value: y, child: Text('$y')),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$year', style: Theme.of(context).textTheme.titleMedium),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}
