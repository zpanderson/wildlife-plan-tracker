import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/report_providers.dart';
import '../../core/catalog/form_file_provider.dart';
import '../../core/domain/details/work_details.dart';
import '../../core/domain/report/form_values.dart';
import '../../core/domain/report/report_review.dart' show setupCount;
import '../../core/domain/report/setup_lines.dart';

/// "About your food plots in 2026 · 1 of 3 answered" (S11-1; log details
/// design 6.7): one row for the year's standing setup of a practice whose
/// [set] has some, which opens the item's editor for [year], the entry's.
/// Nothing for a practice with none, or when the form's file can't be read.
///
/// The count is the review's: a line is answered when it has an answer or
/// the app fills it in from the log. It reads the year's report, so it is
/// right again after the editor saves.
class SetupRow extends ConsumerWidget {
  const SetupRow({
    super.key,
    required this.propertyId,
    required this.year,
    required this.set,
  });

  final String propertyId;
  final int year;
  final DetailSet? set;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final set = this.set;
    final about = set?.about;
    if (set == null || about == null || set.yearFirst.isEmpty) {
      return const SizedBox.shrink();
    }
    final form = ref.watch(formDefinitionProvider).value;
    final item = form == null ? null : setupItemOf(form, set);
    if (item == null) return const SizedBox.shrink();
    final report = ref
        .watch(yearReportProvider((propertyId: propertyId, year: year)))
        .value;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.l),
      child: Card.outlined(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: const ValueKey('setup-row'),
          minTileHeight: 56,
          title: Text(
            setupRowText(
              about,
              year,
              report == null
                  ? null
                  : setupCount(report.filledForm, setupLinesOf(item, [set])),
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => unawaited(
            context.push<Object?>(
              AppRoutes.reportItem(propertyId, year, item.key),
            ),
          ),
        ),
      ),
    );
  }
}
