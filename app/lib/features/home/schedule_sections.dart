import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/agenda.dart';
import '../../core/widgets/entry_tile.dart';
import '../../core/widgets/schedule_widgets.dart';

/// Home's "Recent entries" heading (S02-18 AC11).
const recentEntriesTitle = 'Recent entries';

/// Home's button under "Recent entries" (S02-18 AC11).
const seeAllEntriesLabel = 'See all entries';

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
    // The entries' photo and receipt marks (S09-5).
    final photos =
        ref.watch(entryPhotoCountsProvider(propertyId)).value ?? const {};
    final documents =
        ref.watch(entryDocumentCountsProvider(propertyId)).value ?? const {};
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
                photos: photos[row.entry.id] ?? 0,
                documents: documents[row.entry.id] ?? 0,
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
