import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_theme.dart';
import '../../../core/app/census_providers.dart';
import '../../../core/domain/census/census_advice.dart' show smallAcreagesNote;
import '../../../core/domain/census/herd_figures.dart' show censusYearOf;
import '../../../core/domain/census/census_season.dart';
import '../../../core/domain/census/herd_figures.dart' show HerdFigures;
import '../../../core/domain/census/herd_texts.dart';
import '../../../core/domain/census/species.dart' show SpeciesInfo;
import '../../../core/widgets/advice_view.dart';

/// A spotlight count's own herd figures on its Entry screen, under its
/// counts (S07-12 AC1; CEN-4; design 6.1, "The herd figures"): "Herd
/// figures", the route line ("North Loop · 7.70 miles · 420.00 visible
/// acres") and where its acres come from, then for each deer species it
/// counted (or the main species) acres per deer, bucks to does and fawns
/// per doe, each absent one with its reason, and TPWD's note on small
/// acreages beside an acres per deer figure.
///
/// It shows what the season's provider ([censusSeasonProvider], the
/// count's calendar year) gives for the count, and works nothing out.
/// Nothing shows while it loads; "The herd figures couldn't be loaded."
/// when it can't be read.
class HerdFiguresView extends ConsumerWidget {
  const HerdFiguresView({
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
    final season = ref.watch(
      censusSeasonProvider((propertyId: propertyId, year: censusYearOf(date))),
    );
    if (season.hasError) {
      return HerdBlock(
        key: const ValueKey('herd-figures'),
        heading: HerdTexts.heading,
        headingKey: const ValueKey('herd-heading'),
        children: [herdLine(context, HerdTexts.loadFailed)],
      );
    }
    final value = season.value;
    final run = value?.run(entryId);
    if (value == null || run == null) return const SizedBox.shrink();
    final source = acresSourceLine(run.acres);
    return HerdBlock(
      key: const ValueKey('herd-figures'),
      heading: HerdTexts.heading,
      headingKey: const ValueKey('herd-heading'),
      children: [
        herdLine(
          context,
          // S09-6 (E2): "No visible acres" is said once, at the top.
          herdRouteLineOnEntry(run),
          key: const ValueKey('herd-route'),
        ),
        if (source != null)
          herdLine(context, source, key: const ValueKey('herd-acres-source')),
        // The season the table's column is for (QA round 1): "2026 season ·
        // 2 counts · 3.69 miles".
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            seasonHeading(value),
            key: const ValueKey('season-heading'),
            style: Theme.of(context).secondaryText,
          ),
        ),
        for (final species in _speciesOf(value, entryId)) ...[
          herdSubheading(
            context,
            species.species.name,
            key: ValueKey('herd-species-${species.species.key}'),
          ),
          _HerdTable(year: value.year, figures: species),
          // TPWD's note on small acreages, once beside the table.
          if (species.count?.acresPerDeer.isPresent ?? false)
            AdviceView(
              smallAcreagesNote,
              key: ValueKey('herd-note-${species.species.key}'),
            )
          else if (species.season?.acresPerDeer.isPresent ?? false)
            AdviceView(
              smallAcreagesNote,
              key: ValueKey('season-note-${species.species.key}'),
            ),
        ],
      ],
    );
  }
}

/// A species' figures in the count and in its season (S09-6); either may
/// be missing.
typedef _SpeciesFigures = ({
  SpeciesInfo species,
  HerdFigures? count,
  HerdFigures? season,
});

/// The deer species of the count, then the season's others (S09-6).
List<_SpeciesFigures> _speciesOf(CensusSeason season, String entryId) {
  final own = season.runFigures(entryId);
  final seasonByKey = {
    for (final shown in season.species) shown.species.key: shown,
  };
  return [
    for (final (:species, :figures) in own)
      (
        species: species,
        count: figures,
        season: seasonByKey[species.key]?.figures.spotlight,
      ),
    for (final shown in season.species)
      if (!own.any((o) => o.species.key == shown.species.key))
        (species: shown.species, count: null, season: shown.figures.spotlight),
  ];
}

/// The figures as a small table (S09-6, E2): acres per deer, bucks to
/// does and fawns per doe, for this count and for its season.
class _HerdTable extends StatelessWidget {
  const _HerdTable({required this.year, required this.figures});

  final int year;
  final _SpeciesFigures figures;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final key = figures.species.key;
    final count = figures.count;
    final season = figures.season;
    // A cell: its value, and under it a smaller line when there is one
    // (the counts under a ratio, QA round 1).
    Widget valueCell(
      String column,
      String id,
      HerdFigures? figures,
      String Function(HerdFigures f) value,
      String? Function(HerdFigures f)? under,
    ) {
      final small = figures == null ? null : under?.call(figures);
      return _cell(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              figures == null ? noFigureCell : value(figures),
              key: ValueKey('$column-$id-$key'),
              style: theme.bodyText,
            ),
            if (small != null)
              Text(
                small,
                key: ValueKey('$column-$id-counts-$key'),
                style: theme.secondaryText,
              ),
          ],
        ),
      );
    }

    TableRow row(
      String label,
      String id,
      String Function(HerdFigures f) value, [
      String? Function(HerdFigures f)? under,
    ]) => TableRow(
      children: [
        _cell(Text(label, style: theme.secondaryText)),
        valueCell('herd', id, count, value, under),
        valueCell('season', id, season, value, under),
      ],
    );
    return Table(
      key: ValueKey('herd-table-$key'),
      columnWidths: const {
        0: FlexColumnWidth(1),
        1: FlexColumnWidth(1.2),
        2: FlexColumnWidth(1.2),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            _cell(Text(thisCountColumnTitle, style: theme.labelText)),
            _cell(
              Text(
                seasonColumnTitle(year),
                key: ValueKey('herd-season-column-$key'),
                style: theme.labelText,
              ),
            ),
          ],
        ),
        row(HerdTexts.acresPerDeer, 'acres-per-deer', acresPerDeerCell),
        row(
          HerdTexts.bucksToDoes,
          'bucks-to-does',
          (f) => bucksToDoesCell(f.ratios, figures.species),
          (f) => bucksAndDoesLine(f.ratios, figures.species),
        ),
        row(
          HerdTexts.fawnsPerDoe,
          'fawns-per-doe',
          (f) => fawnsPerDoeCell(f.ratios),
        ),
      ],
    );
  }

  Widget _cell(Widget child) =>
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 8, 4), child: child);
}

/// A block of the herd figures: its heading, then its lines.
class HerdBlock extends StatelessWidget {
  const HerdBlock({
    super.key,
    required this.heading,
    required this.children,
    this.headingKey,
  });

  final String heading;
  final List<Widget> children;

  /// The heading's key, for finding it in tests.
  final Key? headingKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            heading,
            key: headingKey,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        ...children,
      ],
    ),
  );
}

/// A species' name over its figures: "White-tailed deer"; [key] is its
/// text's.
Widget herdSubheading(BuildContext context, String text, {Key? key}) => Padding(
  padding: const EdgeInsets.only(top: 8, bottom: 2),
  child: Text(text, key: key, style: Theme.of(context).textTheme.titleSmall),
);

/// A line of the herd figures, in the body's large style.
Text herdLine(BuildContext context, String text, {Key? key}) =>
    Text(text, key: key, style: Theme.of(context).textTheme.bodyLarge);
