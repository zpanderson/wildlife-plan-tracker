import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/domain/property_input.dart';
import '../plan/advice_view.dart';

/// The key of the minimum acreage text, the helper's or the note's.
const acreageNoticeKey = ValueKey('acreage-notice');

/// The minimum acreage text under Wildlife acres (S02-8) as a widget for an
/// `InputDecoration.helper`, or null (none, or the data isn't loaded):
/// - the helper (the range alone), in the helper style;
/// - the note, as sourced advice citing 96-354 (S02-19 AC8): the info icon
///   and the text in the helper style (`onSurfaceVariant`), never the
///   caution style or the error color, then "Source: <title>". It wraps in
///   full and asks nothing.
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
  if (notice == null) return null;
  final advice = notice.advice;
  if (advice != null) return AdviceView(advice, textKey: acreageNoticeKey);
  return Builder(
    builder: (context) {
      final theme = Theme.of(context);
      return Text(
        notice.text,
        key: acreageNoticeKey,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        softWrap: true,
      );
    },
  );
}
