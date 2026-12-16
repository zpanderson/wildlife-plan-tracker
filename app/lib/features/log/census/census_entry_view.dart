import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/census_providers.dart';
import '../../../core/domain/advice.dart';
import '../../../core/domain/census/census_advice.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_line.dart';
import '../../../core/domain/census/census_texts.dart';
import '../../../core/domain/census/harvest.dart';
import '../../../core/domain/census/observation.dart';
import '../../../core/domain/census/species_list.dart';
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/entry_texts.dart';
import 'census_parts.dart';

/// The census part of the Entry screen (S07-7 AC8; design 6.1, "Entries"),
/// under the entry's fields: the kind's heading ("Other survey"), the
/// survey's name, and its counts, one line a species ("White-tailed deer:
/// 14 bucks, 36 does, 22 fawns, 18 unidentified (90)"), or "Nothing
/// counted"; for a harvest record, its lines and advice (S07-11 AC8, AC9).
/// A plain entry shows nothing.
/// S07-8 to S07-12 add each kind's own lines: a kind in
/// `censusEntryViews` shows its own part instead (a count's, S07-8 AC7).
class CensusEntryView extends ConsumerWidget {
  const CensusEntryView({
    super.key,
    required this.entryId,
    required this.propertyId,
  });

  final String entryId;
  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final census = ref.watch(entryCensusProvider(entryId));
    if (census.hasError) {
      return const _Part(lines: [EntryTexts.loadFailed]);
    }
    final record = census.value;
    final kind = record?.kind;
    if (record == null || kind == null) return const SizedBox.shrink();
    // A kind with a part of its own (S07-8 AC7: a count's).
    if (censusEntryViews[kind] case final view?) {
      return view(entryId: entryId, propertyId: propertyId);
    }
    final species = ref.watch(propertySpeciesListProvider(propertyId));
    if (species.hasError) {
      return _Part(
        heading: censusKindLabel(kind),
        lines: const [SpeciesTexts.loadFailed],
      );
    }
    final list = species.value;
    if (list == null) {
      return _Part(heading: censusKindLabel(kind), lines: const []);
    }
    final harvest = record.harvest;
    if (kind == CensusKind.harvest && harvest != null) {
      // S07-11 AC8, AC9: the record's lines, then TPWD's advice on a deer
      // without its age, weight or antler data.
      final species = list.info(harvest.speciesKey);
      return _Part(
        heading: censusKindLabel(kind),
        lines: harvestRecordLines(harvest, species),
        advice: harvestDataAdvice(
          group: species.group,
          sex: harvest.sex,
          ageYears: harvest.ageYears,
          weightLb: harvest.weightLb,
          measures: harvest.measurements.numbers,
        ),
      );
    }
    final counts = surveyCountLines(
      record.totals,
      list.catalog,
      custom: list.rows,
    );
    return _Part(
      heading: censusKindLabel(kind),
      name: record.survey?.methodName,
      lines: [
        // S07-10 AC4: an observation's place, before its counts.
        if (kind == CensusKind.observation)
          ?observedFromLine(record.survey?.observedFrom),
        ...counts.isEmpty ? const [nothingCountedText] : counts,
      ],
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({this.heading, this.name, required this.lines, this.advice});

  final String? heading;
  final String? name;
  final List<String> lines;

  /// Advice under the lines (S07-11 AC9).
  final Advice? advice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = this.heading;
    final name = this.name;
    return Padding(
      key: const ValueKey('entry-census'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (heading != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                heading,
                key: const ValueKey('entry-census-heading'),
                style: theme.textTheme.titleMedium,
              ),
            ),
          if (name != null && name.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                key: const ValueKey('entry-census-name'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    CensusTexts.surveyName,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(name, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          for (final (i, line) in lines.indexed)
            Text(
              line,
              key: ValueKey('entry-census-line-$i'),
              style: theme.textTheme.bodyLarge,
            ),
          if (advice case final advice?)
            Padding(
              key: const ValueKey('entry-census-advice'),
              padding: const EdgeInsets.only(top: 8),
              child: AdviceView(advice),
            ),
        ],
      ),
    );
  }
}
