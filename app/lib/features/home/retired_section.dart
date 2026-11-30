import 'package:material_ui/material_ui.dart';

import '../../core/domain/entry_rules.dart';
import '../../core/domain/retired_practices.dart';
import '../../core/widgets/status_pill.dart';

/// Home's "Retired practices" (S02-16 AC7): one row per practice dropped
/// from the plan during [year], with its activity, the day it was dropped,
/// the work logged for it and the chip "Retired". It never changes the
/// 3-of-7 card or the planned practices' progress.
class RetiredPracticesSection extends StatelessWidget {
  const RetiredPracticesSection({
    super.key,
    required this.year,
    required this.groups,
  });

  final int year;
  final List<RetiredGroup> groups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            header: true,
            child: Text(
              retiredPracticesTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(retiredPracticesText),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, group) in groups.indexed) ...[
                if (index > 0)
                  const Divider(height: 1, indent: 16, endIndent: 16),
                _RetiredRow(
                  key: ValueKey('retired-${group.retired.practiceKey}'),
                  year: year,
                  group: group,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RetiredRow extends StatelessWidget {
  const _RetiredRow({super.key, required this.year, required this.group});

  final int year;
  final RetiredGroup group;

  @override
  Widget build(BuildContext context) {
    final retired = group.retired;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  retired.practice.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                Text(retired.subtitle),
                Text(retiredProgressLabel(retired, year, group.entries)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const StatusPill(label: retiredLabel, tone: PillTone.neutral),
        ],
      ),
    );
  }
}
