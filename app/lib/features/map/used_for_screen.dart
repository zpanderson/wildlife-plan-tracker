import 'package:material_ui/material_ui.dart';

import '../../core/domain/activity.dart';
import '../../core/domain/map/map_symbol.dart';
import '../../core/domain/map/place_uses.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/system_bar.dart';
import 'legend_card.dart' show ActivitySwatch;

/// The texts of "Used for" (S15-5): the form's field and its list.
abstract final class UsedForTexts {
  static const title = 'Used for';
  static const none = 'No practice';
  static const otherPractices = 'Other practices';
  static const notInPlan = "Not in this year's plan";
  static const noPlan = "This year's plan has no practices yet.";
  static const done = 'Done';

  /// The sheet's line: "Used for Warm-season food plots, Burning".
  static String line(String practices) => 'Used for $practices';
}

/// Opens "Used for" with [chosen] ticked (S15-5; plan-places.md 2). Returns
/// the new choice on "Done", or null when it was closed without; the form
/// writes it only on Save.
Future<Set<String>?> chooseUsedFor(
  BuildContext context, {
  required UsedForChoices choices,
  required SymbolChoices symbols,
  required Set<String> chosen,
}) => Navigator.of(context).push<Set<String>>(
  MaterialPageRoute(
    builder: (_) =>
        UsedForScreen(choices: choices, symbols: symbols, chosen: chosen),
  ),
);

/// The practices a place can be used for, each with a checkbox (S15-5):
/// those that pick its type, the plan's others, then those it is used for
/// that this year's plan doesn't have, listed until "Done" once unticked.
class UsedForScreen extends StatefulWidget {
  const UsedForScreen({
    super.key,
    required this.choices,
    required this.symbols,
    required this.chosen,
  });

  final UsedForChoices choices;

  /// The property's own icons (S04-9).
  final SymbolChoices symbols;

  /// The practices ticked when it opens.
  final Set<String> chosen;

  @override
  State<UsedForScreen> createState() => _UsedForScreenState();
}

class _UsedForScreenState extends State<UsedForScreen> {
  late final Set<String> _chosen = {...widget.chosen};

  @override
  Widget build(BuildContext context) {
    final (:picking, :others, :notInPlan) = widget.choices;
    return Scaffold(
      appBar: AppBar(title: const Text(UsedForTexts.title)),
      bottomNavigationBar: BottomActionBar(
        label: UsedForTexts.done,
        buttonKey: const ValueKey('used-for-done'),
        onPressed: () => Navigator.of(context).pop({..._chosen}),
      ),
      body: ListView(
        padding: padAboveSystemBar(
          context,
          const EdgeInsets.symmetric(vertical: 8),
        ),
        children: [
          if (picking.isEmpty && others.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(UsedForTexts.noPlan),
            ),
          for (final practice in picking)
            _tile(
              practice.practiceKey,
              practice.description,
              activity: practice.activity,
            ),
          if (others.isNotEmpty) ...[
            if (picking.isNotEmpty) _heading(UsedForTexts.otherPractices),
            for (final practice in others)
              _tile(
                practice.practiceKey,
                practice.description,
                activity: practice.activity,
              ),
          ],
          if (notInPlan.isNotEmpty) ...[
            _heading(UsedForTexts.notInPlan),
            for (final use in notInPlan)
              _tile(use.practiceKey, use.description),
          ],
        ],
      ),
    );
  }

  Widget _heading(String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _tile(String key, String description, {Activity? activity}) =>
      CheckboxListTile(
        key: ValueKey('used-for-$key'),
        minTileHeight: 56,
        value: _chosen.contains(key),
        onChanged: (on) => setState(
          () => on ?? false ? _chosen.add(key) : _chosen.remove(key),
        ),
        secondary: activity == null
            ? null
            : ActivitySwatch(
                activity: activity,
                picture: widget.symbols.pictureFor(activitySymbol(activity)),
                size: 24,
              ),
        title: Text(description),
        subtitle: activity == null ? null : Text(activity.label),
      );
}
