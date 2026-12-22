import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/report_providers.dart';
import '../../core/catalog/form_file_provider.dart';
import '../../core/domain/about_texts.dart' show annualReportFormFailedMessage;
import '../../core/domain/report/form_values.dart';
import '../../core/domain/report/report_review.dart';
import '../../core/widgets/system_bar.dart';
import 'report_screen.dart' show reportLoadFailedMessage;

/// "Missing details" (S10-6; log details design 6.8; D88), which "Add
/// details" on the report screen opens: the entries of property
/// [propertyId]'s [year] with a question to answer, practice by practice,
/// each opening Edit entry; then the items with lines about the year's
/// setup to fill in, each opening its editor. It reads the year's report,
/// so a saved answer takes its row away. It stops nothing: the PDF can be
/// built with everything on it.
class MissingDetailsScreen extends ConsumerWidget {
  const MissingDetailsScreen({
    super.key,
    required this.propertyId,
    required this.year,
  });

  final String propertyId;
  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(
      yearReportProvider((propertyId: propertyId, year: year)),
    );
    return Scaffold(
      appBar: AppBar(title: const Text(missingDetailsTitle)),
      body: switch (report) {
        AsyncValue(hasError: true) => _Message(
          ref.watch(formDefinitionProvider).hasError
              ? annualReportFormFailedMessage
              : reportLoadFailedMessage,
        ),
        AsyncValue(value: final loaded?) => _list(context, loaded.filledForm),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _list(BuildContext context, FilledForm filled) {
    final entries = filled.entriesToFinish;
    final items = [
      for (final item in filled.items)
        if (item.missing.any((line) => line.isSetup)) item,
    ];
    if (entries.isEmpty && items.isEmpty) {
      return const _Message(nothingMissingText);
    }
    final router = GoRouter.of(context);
    return ListView(
      key: const ValueKey('missing-details'),
      padding: padAboveSystemBar(
        context,
        const EdgeInsets.symmetric(vertical: 8),
      ),
      children: [
        if (entries.isNotEmpty)
          const _Heading(entriesToFinishTitle, entriesToFinishLine),
        for (final item in entries)
          _Row(
            key: ValueKey('missing-entry-${item.entry.id}'),
            title: entryToFinishText(item),
            subtitle: questionsToAnswerText(item),
            onTap: () => router.push(AppRoutes.editEntry(item.entry.id)),
          ),
        if (items.isNotEmpty) const _Heading(setupLinesTitle, setupLinesLine),
        for (final item in items)
          _Row(
            key: ValueKey('missing-item-${item.item.key}'),
            title: bareLabel(item.item.title),
            subtitle: setupLinesText(item),
            onTap: () => router.push(
              AppRoutes.reportItem(propertyId, year, item.item.key),
            ),
          ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.line);

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          Text(line, style: theme.secondaryText),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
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
