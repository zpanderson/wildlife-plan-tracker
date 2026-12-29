import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/map/picked_places.dart';
import '../../core/widgets/advice_view.dart';

/// The places a practice picks, in the amount's place on Log work and Edit
/// entry (S12-2; docs/design/map-work.md 1.2 and 4.1): "Boxes: 12 of 14
/// chosen", the amount they give and "Type a number instead". With a typed
/// number, or no place there to pick, [amountField] shows, with the way back
/// to the map. Nothing here is required, and nothing blocks (D92).
class PlacesField extends StatelessWidget {
  const PlacesField({
    super.key,
    required this.words,
    required this.chosen,
    required this.offered,
    this.onMap = true,
    required this.names,
    required this.onChoose,
    required this.decoration,
    this.advice = const [],
    required this.addPlace,
    this.added = const [],
    this.follows = false,
    this.amount,
    this.mapAmount = const PlacesAmount(),
    this.warning,
    this.amountField,
    this.onTypeNumber,
    this.onUseMap,
  });

  final PlaceWords words;

  /// How many of the practice's places are ticked, of how many there are on
  /// the entry's date.
  final int chosen;
  final int offered;

  /// Whether any place of the practice's types is on the map, on any date.
  final bool onMap;

  /// The ticked places by name, "Box 1, Box 2 and 10 more"; null for none.
  final String? names;
  final VoidCallback onChoose;

  /// The row's box, as the form's other fields have it.
  final InputDecoration decoration;

  /// For each place that wasn't on the map that day.
  final List<Advice> advice;

  /// "Add a box here" (S12-3) or "Draw a food plot" (S15-2), shown while
  /// none is on the map.
  final Widget addPlace;

  /// The names of the places added from this form: they are saved whatever
  /// becomes of the entry.
  final List<String> added;

  /// Whether the amount is the places' ([amount]), so no field shows.
  final bool follows;
  final double? amount;

  /// What the map makes of the places now.
  final PlacesAmount mapAmount;

  /// The warning about the amount, while its field doesn't show it.
  final Widget? warning;

  /// The amount's field; null when the form puts it elsewhere.
  final Widget? amountField;
  final VoidCallback? onTypeNumber;
  final ValueChanged<double>? onUseMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final measures = words.places.measure != null;
    final names = this.names;
    final amount = this.amount;
    final PlacesAmount(amount: mapAmount, :measured, :offPlan, :unmeasured) =
        this.mapAmount;
    // An entry opens with the amount it was saved with, which may be the
    // map's own where the plan's would stand for it now (S16-1).
    final isPlans = measured != null && amount == mapAmount;
    Widget line(Widget child) => Padding(
      padding: const EdgeInsets.fromLTRB(12, AppSpace.xs, 12, 0),
      child: child,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const ValueKey('places-row'),
          onTap: onChoose,
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            decoration: decoration.copyWith(
              labelText: words.rowLabel,
              suffixIcon: const Icon(Icons.chevron_right),
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            child: Column(
              key: const ValueKey('places-chosen'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  words.chosenText(
                    chosen: chosen,
                    offered: offered,
                    some: onMap,
                  ),
                ),
                if (names != null) Text(names, style: theme.secondaryText),
              ],
            ),
          ),
        ),
        for (final a in advice) line(AdviceView(a)),
        if (!onMap) addPlace,
        if (unmeasured.isNotEmpty)
          line(
            Text(
              PlaceWords.cantMeasure(unmeasured),
              style: theme.secondaryText,
            ),
          ),
        if (follows && amount != null)
          line(
            Text(
              isPlans ? words.fromYourPlan(amount) : words.fromTheMap(amount),
              key: const ValueKey('places-amount'),
              style: theme.labelText,
            ),
          ),
        if (follows && isPlans)
          line(
            Text(
              words.theMapMeasures(measured),
              key: const ValueKey('places-measured'),
              style: theme.secondaryText,
            ),
          ),
        if (follows && offPlan != null)
          line(
            AdviceView(
              Advice.note(
                words.planAndPlaces(offPlan.target, offPlan.measured),
              ),
              key: const ValueKey('places-off-plan'),
            ),
          ),
        if (added.isNotEmpty)
          line(
            Text(
              PlaceWords.added(added),
              key: const ValueKey('places-added'),
              style: theme.secondaryText,
            ),
          ),
        if (follows)
          ?switch (warning) {
            final warning? => line(warning),
            null => null,
          },
        if (follows)
          _link(
            PlaceWords.typeNumber,
            const ValueKey('places-type-number'),
            onTypeNumber,
          ),
        if (measures && !follows) ...[
          const SizedBox(height: AppSpace.l),
          ?amountField,
          if (mapAmount != null)
            _link(
              measured == null
                  ? words.useTheMap(mapAmount)
                  : words.useYourPlan(mapAmount),
              const ValueKey('places-use-map'),
              () => onUseMap?.call(mapAmount),
            ),
        ],
      ],
    );
  }

  static Widget _link(String text, Key key, VoidCallback? onPressed) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      key: key,
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
      ),
      onPressed: onPressed,
      child: Text(text),
    ),
  );
}
