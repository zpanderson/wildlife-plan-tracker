import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/year_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/formatting.dart' show formatDate;
import '../../core/domain/map/feature_details.dart' show noActivityLabel;
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/map_symbol.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import '../../core/map/map_symbol_icon.dart';
import '../../core/map/saved_imagery_section.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/sheet_messenger.dart';
import 'legend_card.dart';
import 'map_data.dart' show saveMapFilter;
import 'map_layers_sheet.dart' show MapLayersSwitches, MapLayersTexts;

/// The map filters' texts (S03-13 AC1, AC2, AC5; S04-31 AC3).
abstract final class MapFilterTexts {
  /// The map's "Layers" button's tooltip, and the sheet's title (S09-1,
  /// M4: the filters are in "Layers" with the legend, the switches and
  /// saved imagery; they were the AppBar's "Filters").
  static const action = MapLayersTexts.title;
  static const title = MapLayersTexts.title;
  static const activities = 'Activities';
  static const featureTypes = 'Feature types';
  static const points = 'Points';
  static const lines = 'Lines';
  static const areas = 'Areas';
  static const year = 'Year';
  static const anyYear = 'Any year';

  /// Under "Year" (S05-3 AC2; it replaced "Shows only features with work
  /// logged that year.").
  static const yearHelper = 'Shows where things were that year.';

  /// The switch under "Year" (S05-2 AC9, S05-3 AC2).
  static const onlyWithWork = 'Only features with work logged';
  static const showEverything = 'Show everything';

  /// The past year's card over the map, with [showToday] (S05-3 AC5).
  static String showingYearMap(int year) => 'Showing the $year map';
  static const showToday = 'Show today';

  /// The card over the map on a date (S05-12 AC3): "Showing the map on Feb
  /// 3, 2023", with [showToday], or [showYear] when a year is chosen.
  static String showingMapOn(DateTime date) =>
      'Showing the map on ${formatDate(date)}';

  /// The date card's button when [year] is chosen in "Filters": "Show
  /// 2024" (S05-12 AC3).
  static String showYear(int year) => 'Show $year';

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
/// behind the sheet follows it. A save refused once the sheet has closed
/// says so through [onMessage], the Map tab's messenger (S04-35 AC15).
Future<void> showMapFiltersSheet(
  BuildContext context, {
  required String propertyId,
  required MapFilter filter,
  required SymbolChoices choices,
  ValueChanged<String>? onMessage,
  Future<bool>? Function(MapFilter filter)? askBefore,
  VoidCallback? onLegend,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => MapFiltersSheet(
    propertyId: propertyId,
    initial: filter,
    choices: choices,
    onMessage: onMessage,
    askBefore: askBefore,
    onLegend: onLegend,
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
    this.onMessage,
    this.askBefore,
    this.onLegend,
  });

  final String propertyId;
  final MapFilter initial;

  /// The property's icon choices, for the chips' pictures (S04-6 AC6).
  final SymbolChoices choices;

  /// Where a failure shows once the sheet has closed: the Map tab's
  /// messenger (S04-35 AC15), else the nearest messenger.
  final ValueChanged<String>? onMessage;

  /// The Map tab's question before a filter changes the view shown (D43,
  /// S05-20 AC9): given the filter a chip would save, null when it asks
  /// nothing (the view stays, AC10, or no tool holds unsaved work), else
  /// true for "Discard" and false for "Keep editing", which leaves the
  /// chips and the saved filter as they were.
  final Future<bool>? Function(MapFilter filter)? askBefore;

  /// "Legend" (S09-1, M4): the sheet closes and this shows the legend over
  /// the map. None (a tool's bar is up): the row is disabled.
  final VoidCallback? onLegend;

  @override
  ConsumerState<MapFiltersSheet> createState() => _MapFiltersSheetState();
}

class _MapFiltersSheetState extends ConsumerState<MapFiltersSheet>
    with SheetAsking<MapFiltersSheet> {
  late MapFilter _filter = widget.initial;

  /// The sheet's own messenger, so a filter that can't be saved says so
  /// over the sheet, where it can be read (S04-34 AC6, AC7).
  final _sheetMessenger = GlobalKey<SheetMessengerState>();

  /// The filter last known to be stored: the one the sheet opened with,
  /// replaced by each save that succeeds (S04-35 AC15).
  late MapFilter _stored = widget.initial;

  /// How many taps have been made, so a save's end knows whether a tap
  /// came since its own.
  var _taps = 0;

  /// Whether the last tap's save was refused, so the chips show [_stored].
  var _lastRefused = false;

  /// Where a failure shows once the sheet has closed: [onMessage], else
  /// the nearest messenger. Read before an await, as a messenger is.
  ValueChanged<String> _elsewhere() {
    if (widget.onMessage case final show?) return show;
    final messenger = ScaffoldMessenger.maybeOf(context);
    return (message) =>
        messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  /// Shows [filter] and saves it for the property (S03-7 AC7). Kept here
  /// too, so quick taps build on each other rather than on a stored value
  /// that hasn't come back yet.
  ///
  /// When it can't be saved, "The change couldn't be saved." shows over
  /// the sheet, or in the Map tab once the sheet has closed, and the stored
  /// filter and the map stay as they were (S04-34 AC6). Unless another tap
  /// has come since (its own save decides then), the chips go back to the
  /// filter last known to be stored, never to one that was never stored,
  /// whichever of two refused saves ends first (S04-35 AC15).
  ///
  /// A filter that changes the view shown asks the Map tab first
  /// ([MapFiltersSheet.askBefore]; S05-20 AC9): it is shown and saved only
  /// after "Discard".
  void _set(MapFilter filter) {
    if (filter == _filter) return;
    final asking = widget.askBefore?.call(filter);
    if (asking == null) return _apply(filter);
    final asked = ask();
    unawaited(() async {
      final discard = await asking;
      if (!asked.still || !discard) return;
      _apply(filter);
    }());
  }

  /// Shows [filter] and saves it ([_set]).
  void _apply(MapFilter filter) {
    if (filter == _filter) return;
    final tap = ++_taps;
    _lastRefused = false;
    setState(() => _filter = filter);
    final elsewhere = _elsewhere();
    final asked = ask();
    unawaited(() async {
      final saved = await saveMapFilter(ref, widget.propertyId, filter);
      if (!asked.still) {
        // The sheet has closed: its chips are gone, and a refusal says so
        // in the Map tab (S04-35 AC15).
        if (!saved) elsewhere(photoChangeFailedMessage);
        return;
      }
      if (saved) {
        _stored = filter;
        // The last tap was refused: the chips follow what is stored.
        if (_lastRefused) setState(() => _filter = _stored);
        return;
      }
      if (tap == _taps) {
        _lastRefused = true;
        setState(() => _filter = _stored);
      }
      if (!(_sheetMessenger.currentState?.show(photoChangeFailedMessage) ??
          false)) {
        elsewhere(photoChangeFailedMessage);
      }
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
            child: Semantics(
              header: true,
              child: Text(
                MapFilterTexts.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.onSurface,
                ),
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
          // "Only features with work logged" (S05-3 AC2): on, a year shows
          // only features with work logged in it (MAP-9); off, everything
          // that was there that year. With "Any year" it narrows nothing,
          // so it is disabled and shows its saved value, which is kept.
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _OnlyWithWork(
              value: filter.onlyWithWork,
              onChanged: filter.year == null
                  ? null
                  : (on) => _set(filter.withOnlyWithWork(on)),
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
          // S09-1 (M4, R2): what the app bar's "Legend" and the "Map
          // layers" sheet held, and saving this property's imagery, which
          // was on Property details.
          heading(MapLayersTexts.onTheMap),
          ListTile(
            key: const ValueKey('map-open-legend'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            leading: const Icon(Icons.legend_toggle),
            title: const Text(MapLayersTexts.legend),
            subtitle: const Text(MapLayersTexts.legendNote),
            trailing: const Icon(Icons.chevron_right),
            enabled: widget.onLegend != null,
            onTap: switch (widget.onLegend) {
              final onLegend? => () {
                Navigator.of(context).pop();
                onLegend();
              },
              null => null,
            },
          ),
          MapLayersSwitches(
            overview: false,
            onFailed: (message) => _sheetMessenger.currentState?.show(message),
          ),
          const SizedBox(height: 8),
          SavedImagerySection(inset: 24, propertyId: widget.propertyId),
        ],
      ),
    );
  }
}

/// "Only features with work logged" and its switch (S05-3 AC2): one row,
/// as tall as the switch's 48 dp target, turned by a tap anywhere on it;
/// disabled (no [onChanged]) while "Any year" is chosen, showing [value].
class _OnlyWithWork extends StatelessWidget {
  const _OnlyWithWork({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onChanged = this.onChanged;
    final colors = theme.colorScheme;
    return MergeSemantics(
      child: InkWell(
        key: const ValueKey('filter-only-with-work'),
        onTap: onChanged == null ? null : () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    MapFilterTexts.onlyWithWork,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: onChanged == null
                          ? colors.onSurface.withValues(alpha: 0.38)
                          : colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
