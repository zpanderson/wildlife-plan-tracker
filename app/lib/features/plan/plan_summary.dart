import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/practice_input.dart';

/// A labelled value of a plan summary: the label in the helper style, the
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

/// A practice in a plan summary: its description, then target, window
/// label and frequency label, then its location when set (S01-9 AC13,
/// S02-13 AC1).
class PracticeSummary extends StatelessWidget {
  const PracticeSummary({super.key, required this.practice});

  final PlannedPractice practice;

  @override
  Widget build(BuildContext context) {
    final details = [
      targetLabel(practice.targetAmount, practice.unit),
      practice.window.label,
      practice.frequency.label,
    ];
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
