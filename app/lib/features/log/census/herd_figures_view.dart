import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/census_providers.dart';
import '../../../core/domain/census/census_advice.dart' show smallAcreagesNote;
import '../../../core/domain/census/herd_figures.dart' show censusYearOf;
import '../../../core/domain/census/herd_texts.dart';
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
          herdRouteLine(run),
          key: const ValueKey('herd-route'),
        ),
        if (source != null)
          herdLine(context, source, key: const ValueKey('herd-acres-source')),
        for (final (:species, :figures) in value.runFigures(entryId)) ...[
          herdSubheading(
            context,
            species.name,
            key: ValueKey('herd-species-${species.key}'),
          ),
          herdLine(
            context,
            acresPerDeerLine(figures),
            key: ValueKey('herd-acres-per-deer-${species.key}'),
          ),
          if (figures.acresPerDeer.isPresent)
            AdviceView(
              smallAcreagesNote,
              key: ValueKey('herd-note-${species.key}'),
            ),
          herdLine(
            context,
            bucksToDoesLine(figures.ratios, species),
            key: ValueKey('herd-bucks-to-does-${species.key}'),
          ),
          herdLine(
            context,
            fawnsPerDoeLine(figures.ratios),
            key: ValueKey('herd-fawns-per-doe-${species.key}'),
          ),
        ],
      ],
    );
  }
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
