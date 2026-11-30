import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/domain/entry_list.dart';
import '../../core/domain/retired_practices.dart';
import '../plan/status_pill.dart';
import '../plan/year_button.dart';
import '../plan/year_providers.dart';
import '../properties/add_property_prompt.dart';
import '../properties/current_property.dart';
import 'entry_screen.dart';
import 'log_work_fab.dart';

/// Entries tab: the current property's entries for the shown year (S01-11
/// AC12–AC14), newest first, with the year button and "Log work" once the
/// property has a plan.
class EntriesScreen extends ConsumerWidget {
  const EntriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentPropertyProvider);
    if (current.hasValue) {
      final property = current.value;
      if (property != null) return _PropertyEntries(property: property);
      return Scaffold(
        appBar: AppBar(title: const Text('Entries')),
        body: const AddPropertyPrompt(message: 'Add a property to get started'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Entries')),
      body: Center(
        child: current.hasError
            ? const Text("Your properties couldn't be loaded.")
            : const CircularProgressIndicator(),
      ),
    );
  }
}

class _PropertyEntries extends ConsumerWidget {
  const _PropertyEntries({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasPlan = ref.watch(hasActivePlanProvider(property.id));
    final year = ref.watch(shownYearProvider);
    final rows = ref.watch(
      entryRowsProvider((propertyId: property.id, year: year)),
    );
    final Widget body;
    if (rows.hasError) {
      body = const _Centered("Your entries couldn't be loaded.");
    } else if (!rows.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else if (rows.requireValue.isEmpty) {
      body = _Centered('No work logged in $year yet.');
    } else {
      final list = rows.requireValue;
      body = ListView.separated(
        // Room below the last row for the "Log work" button.
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        itemCount: list.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, indent: 16, endIndent: 16),
        itemBuilder: (_, index) => EntryTile(row: list[index]),
      );
    }
    // Its own messenger, so "Entry saved" shows in this Scaffold, above
    // the "Log work" button.
    return ScaffoldMessenger(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Entries'),
          actions: [if (hasPlan) const YearButton()],
        ),
        floatingActionButton: hasPlan ? const LogWorkFab() : null,
        body: body,
      ),
    );
  }
}

/// One entry: date or range, practice (or "What was done"), activity, the
/// amount with its unit, and the "Unplanned", "Outside plan years" and
/// "Late" chips. Tapping it opens the Entry screen (S02-14 AC1), from the
/// Entries tab and from Home's "Recent entries" (S02-18 AC11), with "Undo"
/// after a delete.
class EntryTile extends ConsumerWidget {
  const EntryTile({super.key, required this.row});

  final EntryRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final amount = row.amountLabel;
    return InkWell(
      key: ValueKey('entry-${row.entry.id}'),
      onTap: () => openEntry(context, ref, row.entry.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.dateLabel, style: secondary),
                  Text(row.title, style: theme.textTheme.bodyLarge),
                  Text(row.activity.label, style: secondary),
                  if (row.isUnplanned ||
                      row.isOutsidePlanYears ||
                      row.isRetired ||
                      row.isLate)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (row.isUnplanned)
                            const StatusPill(
                              label: 'Unplanned',
                              tone: PillTone.caution,
                            ),
                          // S02-19 AC18: a practice of the plan, in a year
                          // the plan doesn't include it.
                          if (row.isOutsidePlanYears)
                            const StatusPill(
                              label: 'Outside plan years',
                              tone: PillTone.caution,
                            ),
                          // S02-16 AC8: work for a practice a mid-year
                          // version dropped.
                          if (row.isRetired)
                            const StatusPill(
                              label: retiredLabel,
                              tone: PillTone.neutral,
                            ),
                          if (row.isLate)
                            const StatusPill(
                              label: 'Late',
                              tone: PillTone.caution,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (amount != null) ...[
              const SizedBox(width: 12),
              // A long amount ("123,456.78 gallons") wraps instead of pushing
              // the row past the screen edge.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  amount,
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}
