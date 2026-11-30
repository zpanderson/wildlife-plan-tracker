import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/domain/property_input.dart';

/// The minimum acreage text under Wildlife acres (S02-8): the helper (the
/// range alone), or the note, with `Icons.info_outline`. Both are in the
/// field's helper style (`onSurfaceVariant`), never the caution style or
/// the error color, and wrap in full. Nothing in it can be tapped.
class AcreageNoticeView extends StatelessWidget {
  const AcreageNoticeView(this.notice, {super.key});

  final AcreageNotice notice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final text = Text(
      notice.text,
      key: const ValueKey('acreage-notice'),
      style: theme.textTheme.bodySmall?.copyWith(color: color),
      softWrap: true,
    );
    if (notice.kind == AcreageNoticeKind.helper) return text;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: text),
        ],
      ),
    );
  }
}

/// The notice for [wildlifeAcres] and [ecoregionKey] as a widget for an
/// `InputDecoration.helper`, or null (none, or the data isn't loaded).
Widget? acreageNoticeFor(
  WidgetRef ref, {
  required String wildlifeAcres,
  required String? ecoregionKey,
}) {
  final data = ref.watch(ecoregionDataProvider).value;
  if (data == null) return null;
  final notice = minimumAcreageNotice(
    wildlifeAcres: wildlifeAcres,
    ecoregionKey: ecoregionKey,
    data: data,
  );
  return notice == null ? null : AcreageNoticeView(notice);
}
