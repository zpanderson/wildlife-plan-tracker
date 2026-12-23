import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/entries_off_map_provider.dart';
import '../../core/app/report_providers.dart';
import '../../core/domain/report/entries_off_map.dart';
import '../../core/widgets/system_bar.dart';
import 'report_screen.dart' show reportLoadFailedMessage;

/// "Choose places" (S13-5; map-work.md 4.1), which the button of that name
/// on the report screen opens: the entries of property [propertyId]'s [year]
/// whose work the map measures and that name no place, by date, each opening
/// Edit entry. A place picked there takes its row away. It stops nothing.
class EntriesOffMapScreen extends ConsumerWidget {
  const EntriesOffMapScreen({
    super.key,
    required this.propertyId,
    required this.year,
  });

  final String propertyId;
  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (propertyId: propertyId, year: year);
    final failed = ref.watch(yearReportProvider(key)).hasError;
    final entries = ref.watch(entriesOffMapProvider(key));
    return Scaffold(
      appBar: AppBar(title: const Text(choosePlacesLabel)),
      body: failed
          ? const _Message(reportLoadFailedMessage)
          : switch (entries) {
              null => const Center(child: CircularProgressIndicator()),
              [] => const _Message(noEntriesOffMapText),
              _ => _list(context, entries),
            },
    );
  }

  Widget _list(BuildContext context, List<EntryOffMap> entries) {
    final router = GoRouter.of(context);
    return ListView.builder(
      key: const ValueKey('entries-off-map'),
      padding: padAboveSystemBar(
        context,
        const EdgeInsets.symmetric(vertical: 8),
      ),
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              entriesOffMapLine,
              style: Theme.of(context).secondaryText,
            ),
          );
        }
        final item = entries[index - 1];
        return ListTile(
          key: ValueKey('entry-off-map-${item.entry.id}'),
          title: Text(item.text),
          subtitle: Text(item.toChoose),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => router.push(AppRoutes.editEntry(item.entry.id)),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
