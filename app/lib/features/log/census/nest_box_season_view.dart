import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_theme.dart';
import '../../../core/app/census_providers.dart';
import '../../../core/domain/census/herd_texts.dart' show noFigureCell;
import '../../../core/domain/census/nest_box_rules.dart';
import '../../../core/domain/census/nest_box_texts.dart';
import 'herd_figures_view.dart' show HerdBlock, herdLine, herdSubheading;

/// The season on a nest box round's Entry screen, under the round's boxes
/// (S17-7; D81; nest box design 5.7): the figures of the calendar year of
/// [date], with the year before's beside them when it had a check, then a
/// line for each species. It shows what [nestBoxSeasonProvider] gives.
/// Nothing shows while that loads, when it can't be read, or when the year
/// has no check.
class NestBoxSeasonView extends ConsumerWidget {
  const NestBoxSeasonView({
    super.key,
    required this.propertyId,
    required this.date,
  });

  final String propertyId;

  /// The round's date.
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NestBoxSeason? of(int year) =>
        ref.watch(nestBoxSeasonProvider((propertyId: propertyId, year: year)));
    final season = of(date.year);
    final before = of(date.year - 1);
    final species = ref.watch(propertySpeciesListProvider(propertyId)).value;
    if (season == null || season.checks == 0 || species == null) {
      return const SizedBox.shrink();
    }
    return HerdBlock(
      key: const ValueKey('nest-box-season'),
      heading: '${date.year} season',
      children: [
        _Figures(
          season: season,
          before: before != null && before.checks > 0 ? before : null,
        ),
        for (final found in season.bySpecies) ...[
          herdSubheading(context, switch (found.speciesKey) {
            final key? => species.info(key).name,
            null => speciesNotSureLabel,
          }),
          herdLine(
            context,
            speciesYearLine(found),
            key: ValueKey('nest-box-species-${found.speciesKey}'),
          ),
        ],
      ],
    );
  }
}

/// `nestBoxSeasonFigures` as a table: a row a figure, a column a year.
class _Figures extends StatelessWidget {
  const _Figures({required this.season, required this.before});

  final NestBoxSeason season;
  final NestBoxSeason? before;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final earlier = switch (before) {
      final before? => {
        for (final (:label, :value) in nestBoxSeasonFigures(before))
          label: value,
      },
      null => null,
    };
    Widget cell(String text, TextStyle? style, {Key? key}) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
      child: Text(text, key: key, style: style),
    );
    return Table(
      columnWidths: const {0: FlexColumnWidth(2)},
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            cell('${season.year}', theme.labelText),
            if (before case final before?)
              cell('${before.year}', theme.labelText),
          ],
        ),
        for (final (:label, :value) in nestBoxSeasonFigures(season))
          TableRow(
            children: [
              cell(label, theme.secondaryText),
              cell(value, theme.bodyText, key: ValueKey('nest-box-$label')),
              if (earlier != null)
                cell(
                  earlier[label] ?? noFigureCell,
                  theme.bodyText,
                  key: ValueKey('nest-box-before-$label'),
                ),
            ],
          ),
      ],
    );
  }
}
