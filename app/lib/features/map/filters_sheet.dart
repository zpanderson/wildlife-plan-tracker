import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/year_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/map/feature_details.dart' show noActivityLabel;
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/map_symbol.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import '../../core/map/map_symbol_icon.dart';
import '../../core/widgets/sheet_messenger.dart';
import 'legend_card.dart';
import 'map_data.dart' show saveMapFilter;

/// The map filters' texts (S03-13 AC1, AC2, AC5; S04-31 AC3).
abstract final class MapFilterTexts {
  /// The AppBar action's tooltip, and the sheet's title.
  static const action = 'Filters';
  static const title = 'Filters';
  static const activities = 'Activities';
  static const featureTypes = 'Feature types';
  static const points = 'Points';
  static const lines = 'Lines';
  static const areas = 'Areas';
  static const year = 'Year';
  static const anyYear = 'Any year';
  static const yearHelper = 'Shows only features with work logged that year.';
  static const showEverything = 'Show everything';

  /// The bar over the map: "Showing 8 of 12 features".
  static String showing(int shown, int total) =>
      'Showing ${_count.format(shown)} of ${_count.format(total)} '
      '${total == 1 ? 'feature' : 'features'}';
  static const clear = 'Clear';

  /// S03-9 AC6's snackbar when the filters hide the new feature.
  static String addedButHidden(String name) =>
      '$name added. Your filters hide it.';
  static const show = 'Show';

  /// A feature's sheet when the filters hide it, with [show] (S04-31 AC3).
  static const hidesFeature = 'Your filters hide this feature.';

  static final _count = NumberFormat('#,##0', 'en_US');
}

/// The sheet's heading of [kind]'s types.
String _kindHeading(GeometryKind kind) => switch (kind) {
  GeometryKind.point => MapFilterTexts.points,
  GeometryKind.line => MapFilterTexts.lines,
  GeometryKind.area => MapFilterTexts.areas,
};

/// Shows the "Filters" sheet for property [propertyId], starting from
/// [filter] (S03-13 AC1), with the property's icon [choices] (S04-6 AC6).
/// Each change is saved for the property on this phone at once, so the map
/// behind the sheet follows it.
Future<void> showMapFiltersSheet(
  BuildContext context, {
  required String propertyId,
  required MapFilter filter,
  required SymbolChoices choices,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => MapFiltersSheet(
    propertyId: propertyId,
    initial: filter,
    choices: choices,
  ),
);

/// The sheet's content: activities, feature types by kind, the year, and
/// "Show everything".
class MapFiltersSheet extends ConsumerStatefulWidget {
  const MapFiltersSheet({
    super.key,
    required this.propertyId,
    required this.initial,
    required this.choices,
  });

  final String propertyId;
  final MapFilter initial;

  /// The property's icon choices, for the chips' pictures (S04-6 AC6).
  final SymbolChoices choices;

  @override
  ConsumerState<MapFiltersSheet> createState() => _MapFiltersSheetState();
}

class _MapFiltersSheetState extends ConsumerState<MapFiltersSheet> {
  late MapFilter _filter = widget.initial;

  /// The sheet's own messenger, so a filter that can't be saved says so
  /// over the sheet, where it can be read (S04-34 AC6, AC7).
  final _sheetMessenger = GlobalKey<SheetMessengerState>();

  /// Shows [filter] and saves it for the property (S03-7 AC7). Kept here
  /// too, so quick taps build on each other rather than on a stored value
  /// that hasn't come back yet.
  ///
  /// When it can't be saved, "The change couldn't be saved." shows over
  /// the sheet, the stored filter and the map stay as they were, and the
  /// chips go back to what they showed before the tap, unless another tap
  /// has come since (its own save decides then) (S04-34 AC6).
  void _set(MapFilter filter) {
    if (filter == _filter) return;
    final before = _filter;
    setState(() => _filter = filter);
    unawaited(() async {
      if (await saveMapFilter(ref, widget.propertyId, filter)) return;
      if (!mounted) return;
      if (_filter == filter) setState(() => _filter = before);
      _sheetMessenger.currentState?.show(photoChangeFailedMessage);
    }());
  }

  @override
  Widget build(BuildContext context) =>
      SheetMessenger(key: _sheetMessenger, child: _content(context));

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filter = _filter;
    final selectable = ref.watch(selectableYearsProvider) ?? const <int>[];
    final stored = filter.year;
    // A year saved earlier that the list no longer offers still shows, so
    // it can be changed.
    final years = [
      ...selectable,
      if (stored != null && !selectable.contains(stored)) stored,
    ]..sort((a, b) => b.compareTo(a));

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleMedium?.copyWith(color: colors.onSurface),
        ),
      ),
    );
    Widget subheading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );
    Widget chips(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Wrap(spacing: 8, runSpacing: 0, children: children),
    );
    Widget label(Widget leading, String text) => Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: leading,
            ),
          ),
          TextSpan(text: text),
        ],
      ),
    );
    Widget activityChip(Activity? activity) => FilterChip(
      key: ValueKey('filter-activity-${activity?.name ?? 'none'}'),
      label: label(
        ActivitySwatch(
          activity: activity,
          picture: widget.choices.pictureFor(activitySymbol(activity)),
          size: 24,
        ),
        activity?.label ?? noActivityLabel,
      ),
      selected: filter.showsActivity(activity),
      onSelected: (shown) => _set(filter.withActivity(activity, shown: shown)),
    );
    Widget typeChip(MapFeatureType type) => FilterChip(
      key: ValueKey('filter-type-${type.name}'),
      // An "Other" type shows the "No activity" picture here: no feature
      // is behind a chip (Q173).
      label: label(
        MapSymbolIcon(
          widget.choices.pictureFor(featureSymbol(type, null)),
          size: 18,
        ),
        type.label,
      ),
      selected: filter.showsType(type),
      onSelected: (shown) => _set(filter.withType(type, shown: shown)),
    );
    Widget yearChip(int? year) => ChoiceChip(
      key: ValueKey('filter-year-${year ?? 'any'}'),
      label: Text(year?.toString() ?? MapFilterTexts.anyYear),
      selected: filter.year == year,
      onSelected: (_) => _set(filter.withYear(year)),
    );

    return SingleChildScrollView(
      key: const ValueKey('map-filters-sheet'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
            child: Text(
              MapFilterTexts.title,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
          heading(MapFilterTexts.activities),
          chips([
            for (final activity in Activity.values) activityChip(activity),
            activityChip(null),
          ]),
          heading(MapFilterTexts.featureTypes),
          for (final kind in GeometryKind.values) ...[
            subheading(_kindHeading(kind)),
            chips([
              for (final type in MapFeatureType.values)
                if (type.kind == kind) typeChip(type),
            ]),
          ],
          heading(MapFilterTexts.year),
          chips([yearChip(null), for (final year in years) yearChip(year)]),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            child: Text(
              MapFilterTexts.yearHelper,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton(
                onPressed: () => _set(MapFilter.none()),
                child: const Text(MapFilterTexts.showEverything),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
