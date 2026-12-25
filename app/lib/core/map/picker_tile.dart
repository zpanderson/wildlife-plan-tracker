import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/map/feature_details.dart';
import '../domain/map/map_feature.dart';
import '../domain/map/map_symbol.dart';
import 'feature_badge.dart';
import 'map_providers.dart';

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
