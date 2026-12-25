import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/catalog_provider.dart';
import '../data/database.dart';
import '../data/mappers.dart';
import '../data/watch_providers.dart';
import '../domain/formatting.dart';
import '../domain/map/place_uses.dart';
import '../domain/map/practice_on_map.dart';
import '../domain/practice_input.dart';
import 'practice_places_row.dart';

/// A labeled value of a plan summary: the label in the helper style, the
/// value under it. Shared by the wizard's Review (S01-9 AC13) and the Plan
/// screen (S02-13 AC1).
class SummaryRow extends StatelessWidget {
  const SummaryRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value),
        ],
      ),
    );
  }
}

/// A practice in a plan summary: its description, then its details in
/// plain words ([practiceDetails]: "40 acres a year", the window when there
/// is one, the frequency when it isn't once; S08-8 P1), then where it is done:
/// its places on the map by name, else the plan's own words (S15-7), which on
/// the Plan screen open "Choose places" ([choosePlaces], S15-9). An `each` target says what it counts,
/// from the catalog (S08-9).
class PracticeSummary extends ConsumerWidget {
  const PracticeSummary({
    super.key,
    required this.practice,
    required this.propertyId,
    this.choosePlaces = false,
  });

  final PlannedPractice practice;
  final String propertyId;
  final bool choosePlaces;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider).value;
    final details = practiceDetails(
      targetAmount: practice.targetAmount,
      unit: practice.unit,
      window: practice.window,
      frequency: practice.frequency,
      countWord: catalog?.countWordOf(practice.catalogKey),
    );
    final years = formatPracticeYears(practice.years);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8, right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            practice.description,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          Wrap(
            children: [
              for (final (index, detail) in details.indexed) ...[
                if (index > 0) const Text(' · '),
                Text(detail),
              ],
            ],
          ),
          if (choosePlaces)
            PracticePlacesRow(
              propertyId: propertyId,
              practice: practice,
              planWords: true,
            )
          else if (_where(ref) case final where?)
            Text(where),
          // "Only in 2025 and 2027" (S02-15 AC4).
          if (years != null) Text(years),
        ],
      ),
    );
  }

  /// Its places by name, else the plan's words; null while they load.
  String? _where(WidgetRef ref) {
    final uses = ref.watch(placeUsesProvider(propertyId));
    final live = ref.watch(livePlacesProvider(propertyId));
    if (uses.isLoading || live.isLoading) return null;
    final chosen = placesWithIds(
      uses.value?.placesOf(practice.practiceKey) ?? const {},
      live.value ?? const [],
    );
    return practiceWhere([
      for (final place in chosen) place.name,
    ], practice.location);
  }
}
