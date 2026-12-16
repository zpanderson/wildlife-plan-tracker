import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/census_providers.dart';
import '../../../core/domain/census/census_advice.dart' show smallAcreagesNote;
import '../../../core/domain/census/herd_figures.dart' show censusYearOf;
import '../../../core/domain/census/herd_texts.dart';
import '../../../core/widgets/advice_view.dart';
import 'herd_figures_view.dart';

/// The season's herd figures on a spotlight count's Entry screen, under
/// the count's own (S07-12 AC2; CEN-4, D60, O77; design 6.1, "The herd
/// figures"): "2026 season · 3 counts · 23.10 miles" for the calendar year
/// of the count's date; for each deer species counted that year (or the
/// main species) the pooled acres per deer ("from 1 of 2 counts" when only
/// some counts have acres), bucks to does and fawns per doe, "With
/// daylight observations: …" when the year has observations, last year's
/// line when it had spotlight counts, and TPWD's note beside each acres
/// per deer figure; then the season's advice (design 6.6), without the
/// advice on two counts of one route that the count's part already shows.
///
/// It shows what [censusSeasonProvider] gives and works nothing out.
/// Nothing shows while it loads, or when it can't be read (the count's
/// own block says so).
class SeasonView extends ConsumerWidget {
  const SeasonView({
    super.key,
    required this.entryId,
    required this.propertyId,
    required this.date,
  });

  final String entryId;
  final String propertyId;

  /// The count's date: its season is that calendar year (O77).
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final season = ref
        .watch(
          censusSeasonProvider((
            propertyId: propertyId,
            year: censusYearOf(date),
          )),
        )
        .value;
    if (season == null || season.run(entryId) == null) {
      return const SizedBox.shrink();
    }
    final advice = season.adviceBeside(entryId);
    return HerdBlock(
      key: const ValueKey('season-figures'),
      heading: seasonHeading(season),
      headingKey: const ValueKey('season-heading'),
      children: [
        for (final shown in season.species) ...[
          herdSubheading(
            context,
            shown.species.name,
            key: ValueKey('season-species-${shown.species.key}'),
          ),
          herdLine(
            context,
            acresPerDeerLine(shown.figures.spotlight),
            key: ValueKey('season-acres-per-deer-${shown.species.key}'),
          ),
          if (shown.figures.spotlight.acresPerDeer.isPresent)
            AdviceView(
              smallAcreagesNote,
              key: ValueKey('season-note-${shown.species.key}'),
            ),
          herdLine(
            context,
            bucksToDoesLine(shown.figures.spotlight.ratios, shown.species),
            key: ValueKey('season-bucks-to-does-${shown.species.key}'),
          ),
          herdLine(
            context,
            fawnsPerDoeLine(shown.figures.spotlight.ratios),
            key: ValueKey('season-fawns-per-doe-${shown.species.key}'),
          ),
          if (shown.figures.withDaylight case final daylight?)
            herdLine(
              context,
              daylightLine(daylight, shown.species),
              key: ValueKey('season-daylight-${shown.species.key}'),
            ),
          if (shown.lastYear case final lastYear?) ...[
            herdLine(
              context,
              lastYearLine(season.year - 1, season.lastYearRuns, lastYear),
              key: ValueKey('season-last-year-${shown.species.key}'),
            ),
            if (lastYear.acresPerDeer.isPresent)
              AdviceView(
                smallAcreagesNote,
                key: ValueKey('season-last-year-note-${shown.species.key}'),
              ),
          ],
        ],
        if (advice.isNotEmpty)
          Padding(
            key: const ValueKey('season-advice'),
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final a in advice) AdviceView(a)],
            ),
          ),
      ],
    );
  }
}
