import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/report_providers.dart';
import '../../core/data/repositories/report_repository.dart';
import '../../core/domain/report/built_report_texts.dart';
import '../../core/widgets/destructive.dart';

/// "Built reports" (S06-13 AC4 to AC6; RPT-5; design 6.1, 6.8): each PDF
/// built for the year, the latest first, with its date, plan version, app
/// version, pages and size, and "Open", "Share" and "Delete"; "No PDF
/// built for 2026 yet." when there is none. S06-14 adds "Mark as filed";
/// a filed report shows "Filed Jan 15, 2027" under its details and "Not
/// filed" in its place. What the buttons do is the screen's ([onOpen],
/// [onShare], [onDelete], [onMarkFiled], [onNotFiled]), so its route
/// checks every late answer in one place (D48).
///
/// Until the list's first read arrives it shows nothing (S06-22 AC4); a
/// failed read shows "The built reports couldn't be loaded." until a read
/// succeeds (S06-22 AC3). The report screen keeps the list's provider
/// alive while it is open, so the list drawn again after scrolling back is
/// there in its first frame (S06-22 AC2).
class BuiltReportsList extends ConsumerWidget {
  const BuiltReportsList({
    super.key,
    required this.propertyId,
    required this.year,
    required this.onOpen,
    required this.onShare,
    required this.onDelete,
    required this.onMarkFiled,
    required this.onNotFiled,
  });

  final String propertyId;
  final int year;
  final ValueChanged<StoredReport> onOpen;
  final ValueChanged<StoredReport> onShare;
  final ValueChanged<StoredReport> onDelete;
  final ValueChanged<StoredReport> onMarkFiled;
  final ValueChanged<StoredReport> onNotFiled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final read = ref.watch(
      builtReportsProvider((propertyId: propertyId, year: year)),
    );
    final theme = Theme.of(context);
    if (read.hasError) {
      return Padding(
        key: const ValueKey('built-reports-failed'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          builtReportsLoadFailedMessage,
          style: theme.textTheme.bodyMedium,
        ),
      );
    }
    final listed = read.value;
    if (listed == null) return const SizedBox.shrink();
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
            onMarkFiled: () => onMarkFiled(item.report),
            onNotFiled: () => onNotFiled(item.report),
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
    required this.onMarkFiled,
    required this.onNotFiled,
  });

  final ListedReport item;
  final VoidCallback onOpen;
  final VoidCallback onShare;
  final VoidCallback onDelete;
  final VoidCallback onMarkFiled;
  final VoidCallback onNotFiled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = item.report.row;
    final filedOn = item.report.filedOn;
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
          if (filedOn != null) ...[
            const SizedBox(height: 2),
            Text(
              filedOnText(filedOn),
              key: ValueKey('built-report-filed-${row.id}'),
              style: theme.textTheme.bodyMedium,
            ),
          ],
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
                style: destructiveTextStyle(context),
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text(deleteLabel),
              ),
              if (filedOn == null)
                TextButton.icon(
                  onPressed: onMarkFiled,
                  icon: const Icon(Icons.event_available_outlined),
                  label: const Text(markAsFiledLabel),
                )
              else
                TextButton.icon(
                  onPressed: onNotFiled,
                  icon: const Icon(Icons.event_busy_outlined),
                  label: const Text(notFiledLabel),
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
          style: destructiveTextStyle(context),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(DeletePdfTexts.delete),
        ),
      ],
    ),
  );
  return delete ?? false;
}

/// "Mark as filed"'s date picker (S06-14 AC1): Flutter's date picker
/// titled "Filed on", opened on [today] (the phone's local date, D2), with
/// no day after it. Its first day is the local date the report was built,
/// [builtOn] (a report can't be filed before it exists), or [today] if
/// that is later. Returns the day picked as a date-only UTC value (a work
/// date), or null when canceled.
///
/// The picker keeps its dialog in a `SafeArea`, so it needs no row on
/// S04-43's guard list (as "Change date").
Future<DateTime?> pickFiledOn(
  BuildContext context, {
  required DateTime builtOn,
  required DateTime today,
}) async {
  final last = DateTime(today.year, today.month, today.day);
  var first = DateTime(builtOn.year, builtOn.month, builtOn.day);
  if (first.isAfter(last)) first = last;
  final picked = await showDatePicker(
    context: context,
    initialDate: last,
    firstDate: first,
    lastDate: last,
    helpText: filedOnTitle,
  );
  return picked == null
      ? null
      : DateTime.utc(picked.year, picked.month, picked.day);
}
