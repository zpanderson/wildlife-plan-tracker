import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/domain/agenda.dart';
import '../../core/domain/schedule.dart';
import '../log/entries_screen.dart';
import '../plan/year_providers.dart';
import '../schedule/schedule_widgets.dart';

/// Home's "Recent entries" heading (S02-18 AC11).
const recentEntriesTitle = 'Recent entries';

/// Home's button under "Recent entries" (S02-18 AC11).
const seeAllEntriesLabel = 'See all entries';

/// "Scheduled in December" (S02-18 AC8): up to [maxScheduledOnHome] of
/// [items] (`scheduledThisMonth`) as agenda rows that open the log form,
/// or "Nothing left to do this month.", then "See all in agenda".
class ScheduledSection extends StatelessWidget {
  const ScheduledSection({super.key, required this.month, required this.items});

  /// This month, 1–12.
  final int month;
  final List<AgendaItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScheduleSectionTitle(scheduledInTitle(month)),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(nothingLeftThisMonthMessage),
          )
        else
          ScheduleCard(
            children: [
              for (final item in items.take(maxScheduledOnHome))
                AgendaRow(
                  key: ValueKey('scheduled-${item.practice.practiceKey}'),
                  item: item,
                  onTap: () =>
                      logPracticeToday(context, item.practice.practiceKey),
                ),
            ],
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => context.push(AppRoutes.schedule),
            child: const Text(seeAllInAgendaLabel),
          ),
        ),
      ],
    );
  }
}

/// "Overdue practices" (S02-18 AC9): every one of [items], each opening the
/// log form. Home leaves the section out when there are none.
class OverdueSection extends StatelessWidget {
  const OverdueSection({super.key, required this.items});

  final List<OverduePractice> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const ScheduleSectionTitle(overduePracticesTitle),
        ScheduleCard(
          children: [
            for (final item in items)
              OverdueRow(
                key: ValueKey('overdue-${item.practice.practiceKey}'),
                overdue: item,
                onTap: () =>
                    logPracticeToday(context, item.practice.practiceKey),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Recent entries" (S02-18 AC11): the first [maxRecentEntries] of the
/// year's Entries rows, from the stream Home already watches (NFR-3), and
/// "See all entries". Each row opens its Entry screen (S02-14). Nothing
/// shows while there are no entries.
class RecentEntriesSection extends ConsumerWidget {
  const RecentEntriesSection({
    super.key,
    required this.propertyId,
    required this.year,
  });

  final String propertyId;
  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref
        .watch(entryRowsProvider((propertyId: propertyId, year: year)))
        .value;
    if (rows == null || rows.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('recent-entries'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const ScheduleSectionTitle(recentEntriesTitle),
        ScheduleCard(
          children: [
            for (final row in rows.take(maxRecentEntries))
              EntryTile(
                row: row,
                onTap: () => context.push(AppRoutes.entry(row.entry.id)),
              ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => context.go(AppRoutes.entries),
            child: const Text(seeAllEntriesLabel),
          ),
        ),
      ],
    );
  }
}
