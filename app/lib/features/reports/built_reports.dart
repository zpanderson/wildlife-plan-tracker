import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/report_providers.dart';
import '../../core/data/repositories/report_repository.dart';
import '../../core/domain/report/built_report_texts.dart';

/// "Built reports" (S06-13 AC4 to AC6; RPT-5; design 6.1, 6.8): each PDF
/// built for the year, the latest first, with its date, plan version, app
/// version, pages and size, and "Open", "Share" and "Delete"; "No PDF
/// built for 2026 yet." when there is none. What the buttons do is the
/// screen's ([onOpen], [onShare], [onDelete]), so its route checks every
/// late answer in one place (D48).
class BuiltReportsList extends ConsumerWidget {
  const BuiltReportsList({
    super.key,
    required this.propertyId,
    required this.year,
    required this.onOpen,
    required this.onShare,
    required this.onDelete,
  });

  final String propertyId;
  final int year;
  final ValueChanged<StoredReport> onOpen;
  final ValueChanged<StoredReport> onShare;
  final ValueChanged<StoredReport> onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listed = ref
        .watch(builtReportsProvider((propertyId: propertyId, year: year)))
        .value;
    if (listed == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    if (listed.isEmpty) {
      return Padding(
        key: const ValueKey('built-reports-none'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(noPdfBuiltText(year), style: theme.textTheme.bodyMedium),
      );
    }
    return Column(
      key: const ValueKey('built-reports'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in listed)
          _BuiltReportRow(
            item: item,
            onOpen: () => onOpen(item.report),
            onShare: () => onShare(item.report),
            onDelete: () => onDelete(item.report),
          ),
      ],
    );
  }
}

class _BuiltReportRow extends StatelessWidget {
  const _BuiltReportRow({
    required this.item,
    required this.onOpen,
    required this.onShare,
    required this.onDelete,
  });

  final ListedReport item;
  final VoidCallback onOpen;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = item.report.row;
    return Padding(
      key: ValueKey('built-report-${row.id}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            builtOnText(row.createdAt.toLocal()),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 2),
          Text(
            builtReportDetails(
              planVersion: row.planVersionId == null
                  ? null
                  : item.planVersionNumber,
              appVersion: row.appVersion,
              pages: row.pageCount,
              bytes: row.sizeBytes,
            ),
            style: theme.textTheme.bodySmall,
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new),
                label: const Text(openLabel),
              ),
              TextButton.icon(
                onPressed: onShare,
                icon: const Icon(Icons.share_outlined),
                label: const Text(shareLabel),
              ),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text(deleteLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Delete this PDF?" (S06-13 AC6) for a report built on the local date
/// [builtOn]: true for "Delete"; "Cancel", system back and a tap outside
/// are false.
Future<bool> askDeletePdf(BuildContext context, DateTime builtOn) async {
  final delete = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text(DeletePdfTexts.title),
      content: Text(DeletePdfTexts.text(builtOn)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(DeletePdfTexts.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(DeletePdfTexts.delete),
        ),
      ],
    ),
  );
  return delete ?? false;
}
