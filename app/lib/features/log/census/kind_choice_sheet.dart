import 'package:material_ui/material_ui.dart';

import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_texts.dart';

/// Opens the choice "Add counts or a harvest record" offers (S07-7 AC4;
/// design 6.1, rule 2): [kinds], the kinds built, with "Cancel". The kind
/// chosen, or null.
Future<CensusKind?> showKindChoice(
  BuildContext context, {
  required List<CensusKind> kinds,
}) => showModalBottomSheet<CensusKind>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => KindChoiceSheet(kinds: kinds),
);

/// The choice's sheet: its title, one row a kind, and "Cancel".
class KindChoiceSheet extends StatelessWidget {
  const KindChoiceSheet({super.key, required this.kinds});

  final List<CensusKind> kinds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          key: const ValueKey('census-kind-choice'),
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 8),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                CensusTexts.addRow,
                style: theme.textTheme.titleLarge,
              ),
            ),
            for (final kind in kinds)
              ListTile(
                key: ValueKey('census-kind-${kind.name}'),
                minTileHeight: 56,
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(censusKindLabel(kind)),
                onTap: () => Navigator.of(context).pop(kind),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(CensusTexts.cancel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
