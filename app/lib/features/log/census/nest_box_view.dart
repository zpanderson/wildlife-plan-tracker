import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_routes.dart';
import '../../../core/app/app_theme.dart';
import '../../../core/domain/census/nest_box_texts.dart';
import '../../../core/widgets/entry_texts.dart';
import '../entry_providers.dart';
import 'nest_box_season_view.dart';
import 'property_boxes.dart';

/// A nest box check's part of the Entry screen (S17-5; nest box design
/// 5.5): the round's line, "Check boxes" to go on, and its boxes with what
/// was found in each; tapping one opens it on the box screen.
class NestBoxCheckView extends ConsumerWidget {
  const NestBoxCheckView({
    super.key,
    required this.entryId,
    required this.propertyId,
  });

  final String entryId;
  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(entryProvider(entryId));
    final linked = ref.watch(entryLinkedFeaturesProvider(entryId));
    final read = ref.watch(propertyBoxesProvider(propertyId));
    final row = entry.value;
    final places = linked.value;
    final boxes = read.value;
    return Padding(
      key: const ValueKey('entry-census'),
      padding: const EdgeInsets.only(bottom: AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            nestBoxCheckLabel,
            key: const ValueKey('entry-census-heading'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.xs),
          if (entry.hasError || linked.hasError || read.hasError)
            const Text(EntryTexts.loadFailed)
          else if (row != null && places != null && boxes != null)
            ..._round(context, boxes, row.startDate, [
              for (final place in places) place.id,
            ]),
          if (row != null)
            NestBoxSeasonView(propertyId: propertyId, date: row.startDate),
        ],
      ),
    );
  }

  List<Widget> _round(
    BuildContext context,
    PropertyBoxes boxes,
    DateTime date,
    List<String> featureIds,
  ) {
    final theme = Theme.of(context);
    final checks = boxes.checksOf(entryId);
    final round = boxes.roundOf(
      entryId: entryId,
      date: date,
      featureIds: featureIds,
    );
    return [
      Text(
        nestBoxRoundLine(checks.values, boxes.species),
        key: const ValueKey('nest-box-round-line'),
        style: theme.textTheme.bodyLarge,
      ),
      if (round.others > 0)
        Text(
          BoxCheckTexts.othersNotChecked(round.others),
          key: const ValueKey('nest-box-others'),
          style: theme.secondaryText,
        ),
      const SizedBox(height: AppSpace.s),
      CheckBoxesButton(onPressed: () => _open(context)),
      for (final box in round.listed)
        RoundBoxRow(
          box: box,
          check: checks[box.id],
          species: boxes.species,
          onTap: () => _open(context, box: box.id),
        ),
    ];
  }

  void _open(BuildContext context, {String? box}) =>
      unawaited(context.push<void>(AppRoutes.checkBoxes(entryId, box: box)));
}
