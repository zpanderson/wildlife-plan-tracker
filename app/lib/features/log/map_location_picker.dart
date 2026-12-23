import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_symbol.dart';
import '../../core/map/feature_badge.dart';
import '../../core/map/map_providers.dart';
import '../../core/widgets/system_bar.dart';
import 'entry_providers.dart';

/// The texts of an entry's "Location on map" (S03-10 AC8, AC9).
abstract final class LocationOnMapTexts {
  /// The entry form's field, and the Entry screen's line.
  static const field = 'Location on map';

  /// The field with no feature chosen.
  static const none = 'None';

  /// The Entry screen's line: "Location on map: Feeder 4".
  static String line(String features) => '$field: $features';

  /// The picker (AC8).
  static const pickerTitle = 'Choose locations on the map';
  static const otherFeatures = 'Other features';

  /// The group of features not on the map on the entry's date (S05-7
  /// AC2).
  static const notThere = 'Not there on that date';
  static const deleted = 'Deleted';
  static const clearAll = 'Clear all';
  static const done = 'Done';
  static const empty =
      'There are no features on the map yet. Add them on the Map tab.';
  static const loadFailed = "The map's features couldn't be loaded.";

  /// The Entry screen's sheet for several features (AC9).
  static const placesTitle = 'Places on the map';
}

/// Opens "Choose locations on the map" for an entry of property
/// [propertyId] under [activity] dated [date], with [chosen] checked
/// (S03-10 AC8, S05-7 AC2). Returns the new choice on "Done", or null when
/// it was closed without.
///
/// The form keeps the choice in memory and writes it only on Save.
Future<Set<String>?> chooseMapLocations(
  BuildContext context, {
  required String propertyId,
  required Activity activity,
  required DateTime date,
  required Set<String> chosen,
}) => Navigator.of(context).push<Set<String>>(
  MaterialPageRoute(
    builder: (_) => MapLocationPickerScreen(
      propertyId: propertyId,
      activity: activity,
      date: date,
      chosen: chosen,
    ),
  ),
);

/// "Choose locations on the map" (S03-10 AC8, O9, S05-7 AC2): the
/// property's features there on the entry's date, under the entry's
/// activity, then "Other features"; then those not there that day under
/// "Not there on that date", still choosable; then the deleted features the
/// entry is linked to under "Deleted". Each is a checkbox.
class MapLocationPickerScreen extends ConsumerStatefulWidget {
  const MapLocationPickerScreen({
    super.key,
    required this.propertyId,
    required this.activity,
    required this.date,
    required this.chosen,
  });

  final String propertyId;

  /// The entry's activity: its features are listed first.
  final Activity activity;

  /// The entry's start date: the features there that day come first.
  final DateTime date;

  /// The features checked when it opens.
  final Set<String> chosen;

  @override
  ConsumerState<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState
    extends ConsumerState<MapLocationPickerScreen> {
  late final Set<String> _chosen = {...widget.chosen};

  void _toggle(String id, bool? checked) => setState(() {
    if (checked ?? false) {
      _chosen.add(id);
    } else {
      _chosen.remove(id);
    }
  });

  @override
  Widget build(BuildContext context) {
    final features = ref.watch(propertyMapFeaturesProvider(widget.propertyId));
    final Widget body;
    if (features.hasError) {
      body = const PickerMessage(LocationOnMapTexts.loadFailed);
    } else if (!features.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = _list(features.requireValue);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text(LocationOnMapTexts.pickerTitle),
        actions: [
          TextButton(
            onPressed: () => setState(_chosen.clear),
            child: const Text(LocationOnMapTexts.clearAll),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop({..._chosen}),
            child: const Text(LocationOnMapTexts.done),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _list(List<StoredMapFeature> features) {
    // A deleted feature is listed only when the entry is linked to it, and
    // stays listed when unchecked, until "Done".
    final groups = pickerGroups(
      activity: widget.activity,
      date: widget.date,
      live: [
        for (final f in features)
          if (f.deletedAt == null) f.info,
      ],
      deletedLinked: [
        for (final f in features)
          if (f.deletedAt != null && widget.chosen.contains(f.id)) f.info,
      ],
    );
    if (groups.under.isEmpty &&
        groups.other.isEmpty &&
        groups.notThere.isEmpty &&
        groups.deleted.isEmpty) {
      return const PickerMessage(LocationOnMapTexts.empty);
    }
    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
      children: [
        ..._group('under', widget.activity.label, groups.under),
        ..._group('other', LocationOnMapTexts.otherFeatures, groups.other),
        ..._group('not-there', LocationOnMapTexts.notThere, groups.notThere),
        ..._group(
          'deleted',
          LocationOnMapTexts.deleted,
          groups.deleted,
          deleted: true,
        ),
      ],
    );
  }

  List<Widget> _group(
    String key,
    String title,
    List<MapFeatureInfo> features, {
    bool deleted = false,
  }) {
    if (features.isEmpty) return const [];
    return [
      PickerHeading(title, key: ValueKey('picker-group-$key')),
      for (final feature in features)
        PickerTile(
          propertyId: widget.propertyId,
          feature: feature,
          deleted: deleted,
          chosen: _chosen.contains(feature.id),
          onChanged: (checked) => _toggle(feature.id, checked),
        ),
    ];
  }
}

/// The heading of a group in a list of features to tick.
class PickerHeading extends StatelessWidget {
  const PickerHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// A feature to tick, with its icon and name, and [detail] under it.
class PickerTile extends ConsumerWidget {
  const PickerTile({
    super.key,
    required this.propertyId,
    required this.feature,
    required this.chosen,
    required this.onChanged,
    this.deleted = false,
    this.detail,
  });

  final String propertyId;
  final MapFeatureInfo feature;
  final bool deleted;
  final bool chosen;
  final ValueChanged<bool?> onChanged;
  final String? detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The property's own icons (S04-9); the defaults while they load.
    final choices = ref.watch(symbolChoicesOrDefaultsProvider(propertyId));
    final detail = this.detail;
    return CheckboxListTile(
      key: ValueKey('picker-feature-${feature.id}'),
      minTileHeight: 56,
      value: chosen,
      onChanged: onChanged,
      secondary: FeatureBadge(
        picture: choices.pictureFor(
          featureSymbol(feature.type, feature.activity),
        ),
        activity: feature.activity,
      ),
      title: Text(featureNameWithState(feature.name, deleted: deleted)),
      subtitle: detail == null ? null : Text(detail),
    );
  }
}

/// The one message of a list with nothing to tick.
class PickerMessage extends StatelessWidget {
  const PickerMessage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
