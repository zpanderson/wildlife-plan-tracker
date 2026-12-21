import 'package:material_ui/material_ui.dart';

import '../domain/census/species_list.dart';

/// A group's heading in the picker's "More species" and the "Species"
/// screen's "Not shown" (S07-30 AC2): the group's name and its count, a
/// 56 dp row that opens and closes the group's species.
class SpeciesGroupHeading extends StatelessWidget {
  const SpeciesGroupHeading({
    super.key,
    required this.section,
    required this.open,
    required this.onTap,
    this.indent = 16,
  });

  final SpeciesSection section;

  /// Whether the group's species show.
  final bool open;

  final VoidCallback onTap;

  /// The row's start padding.
  final double indent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = section.group.name;
    final count = section.species.length;
    return Semantics(
      expanded: open,
      child: ListTile(
        minTileHeight: 56,
        contentPadding: EdgeInsetsDirectional.only(start: indent, end: 24),
        title: Text(name),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              semanticsLabel: SpeciesTexts.speciesCount(count),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(width: 8),
            Icon(open ? Icons.expand_less : Icons.expand_more),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
