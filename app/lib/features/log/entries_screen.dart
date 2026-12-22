import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/app/current_property.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/entry_list.dart';
import '../../core/widgets/add_property_prompt.dart';
import '../../core/widgets/count_banner.dart';
import '../../core/widgets/entry_tile.dart';
import '../../core/widgets/log_work_fab.dart';
import '../../core/widgets/year_button.dart';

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
      // Month headers, then the month's entries (S09-5, E1), each with its
      // photo and receipt marks.
      final photos =
          ref.watch(entryPhotoCountsProvider(property.id)).value ?? const {};
      final documents =
          ref.watch(entryDocumentCountsProvider(property.id)).value ?? const {};
      final items = <Widget>[
        for (final month in entryMonths(rows.requireValue)) ...[
          _MonthHeader(month.title),
          for (final (i, row) in month.rows.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            EntryTile(
              row: row,
              photos: photos[row.entry.id] ?? 0,
              documents: documents[row.entry.id] ?? 0,
            ),
          ],
        ],
      ];
      body = ListView.builder(
        // Room below the last row for the "Log work" button.
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        itemCount: items.length,
        itemBuilder: (_, index) => items[index],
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
        // S07-9 AC11 (O82): a count in progress on this phone, at the top,
        // in this Scaffold beside "Log work".
        body: Column(
          children: [
            const CountBanner(),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// A month's header on the Entries list (S09-5): "August 2026".
class _MonthHeader extends StatelessWidget {
  const _MonthHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    key: ValueKey('entries-month-$title'),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).sectionText),
    ),
  );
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
