import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_routes.dart';
import '../app/census_providers.dart';
import '../data/entry_service.dart' show EntryService;
import '../data/providers.dart';
import '../data/repositories/log_entry_repository.dart';
import '../domain/activity.dart';
import '../domain/census/tally.dart' show TallyTexts;
import '../domain/entry_list.dart';
import '../domain/retired_practices.dart';
import 'entry_texts.dart';
import 'status_pill.dart';

/// Opens the Entry screen of [entryId] (S02-14 AC1) from Entries, or from
/// Home's "Recent entries" (S02-18). When the entry is deleted there, it
/// shows "Entry deleted" with "Undo" in this screen's [ScaffoldMessenger]
/// (AC10).
Future<void> openEntry(
  BuildContext context,
  WidgetRef ref,
  String entryId,
) async {
  final messenger = ScaffoldMessenger.of(context);
  // The entry and what was deleted with it (S03-16 AC13, D3).
  final entries = ref.read(entryServiceProvider);
  final result = await context.push<Object?>(AppRoutes.entry(entryId));
  offerUndoOfDelete(messenger, entries, result);
}

/// After the Entry screen closed with [result]: when it deleted the entry
/// (an [EntryDeletion]), "Entry deleted" with "Undo" in [messenger]
/// (S02-14 AC10). [openEntry] offers it, and so does the tally's "Finish",
/// whose Entry screen `openEntry` didn't open (S07-9 AC9).
void offerUndoOfDelete(
  ScaffoldMessengerState messenger,
  EntryService entries,
  Object? result,
) {
  if (result is! EntryDeletion || !messenger.mounted) return;
  messenger.showSnackBar(
    SnackBar(
      content: const Text(EntryTexts.deleted),
      // Gone after the usual time, like "Entry saved".
      persist: false,
      action: SnackBarAction(
        label: EntryTexts.undo,
        onPressed: () async {
          try {
            await entries.restore(result);
          } on Exception {
            messenger.showSnackBar(
              const SnackBar(content: Text(EntryTexts.notRestored)),
            );
          }
        },
      ),
    ),
  );
}

/// One entry: date or range, practice (or "What was done"), activity, a
/// census entry's line (S07-7 AC10), the amount with its unit, and the
/// "Unplanned", "Outside plan years" and "Late" chips. Tapping it opens the Entry screen (S02-14 AC1), from the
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
    // S07-9 AC13: the count in progress on this phone.
    final inProgress =
        row.entry.activity == Activity.census &&
        ref.watch(countInProgressProvider).value?.entryId == row.entry.id;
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
                  // S07-7 AC10: a census entry's counts or harvest.
                  if (row.censusLine case final line?)
                    Text(
                      line,
                      key: ValueKey('entry-census-${row.entry.id}'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (inProgress ||
                      row.isUnplanned ||
                      row.isOutsidePlanYears ||
                      row.isRetired ||
                      row.isLate)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (inProgress)
                            StatusPill(
                              key: ValueKey(
                                'entry-in-progress-${row.entry.id}',
                              ),
                              label: TallyTexts.inProgress,
                              tone: PillTone.progress,
                            ),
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
