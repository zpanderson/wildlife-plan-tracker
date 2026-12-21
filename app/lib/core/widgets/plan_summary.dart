import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/catalog_provider.dart';

import '../data/database.dart';
import '../data/mappers.dart';
import '../domain/formatting.dart';
import '../domain/practice_input.dart';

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
/// is one, the frequency when it isn't once; S08-8 P1), then its location
/// when set (S01-9 AC13, S02-13 AC1). An `each` target says what it counts,
/// from the catalog (S08-9).
class PracticeSummary extends ConsumerWidget {
  const PracticeSummary({super.key, required this.practice});

  final PlannedPractice practice;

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
    final location = practice.location;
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
          if (location != null) Text(location),
          // "Only in 2025 and 2027" (S02-15 AC4).
          if (years != null) Text(years),
        ],
      ),
    );
  }
}
