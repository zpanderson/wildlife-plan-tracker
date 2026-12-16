import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/current_property.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/database.dart';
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
