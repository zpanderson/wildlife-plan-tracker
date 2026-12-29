import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_theme.dart';
import '../../../core/app/census_providers.dart';
import '../../../core/data/repositories/map_feature_repository.dart';
import '../../../core/data/watch_providers.dart';
import '../../../core/domain/census/nest_box_check.dart';
import '../../../core/domain/census/nest_box_rules.dart';
import '../../../core/domain/census/nest_box_texts.dart';
import '../../../core/domain/census/species_list.dart';
import '../entry_providers.dart';

/// A property's boxes with what was found in them, as a round's form, its
/// Entry screen and the box screen read them (S17-5, S17-6).
final class PropertyBoxes {
  PropertyBoxes({
    required Iterable<StoredMapFeature> features,
    required this.targets,
    required this.checks,
    required this.species,
  }) : _features = {for (final feature in features) feature.id: feature};

  /// The property's features, deleted ones too.
  final Map<String, StoredMapFeature> _features;

  /// What each box is for, by feature id, where it was chosen.
  final Map<String, String> targets;

  /// Every live check on the property.
  final List<BoxCheck> checks;
  final PropertySpeciesList species;

  /// What round [entryId] found, by box; empty for a round not saved yet.
  Map<String, BoxCheck> checksOf(String? entryId) => {
    for (final check in checks)
      if (check.entryId == entryId) check.featureId: check,
  };

  /// Feature [id] as a box, a deleted one included; null for another place.
  NestBox? box(String id) {
    final info = _features[id]?.info;
    if (info == null || !boxTypes.contains(info.type)) return null;
    return NestBox(
      id: id,
      name: info.name,
      type: info.type,
      storedTarget: targets[id],
    );
  }

  /// The boxes of round [entryId] (null: not saved yet) on [date], whose
  /// entry names the places [featureIds]. A box deleted since is one of
  /// them only with a finding.
  RoundBoxes roundOf({
    required String? entryId,
    required DateTime date,
    required Iterable<String> featureIds,
  }) {
    final checked = checksOf(entryId).keys.toSet();
    return RoundBoxes(
      linked: [
        for (final id in {...featureIds, ...checked})
          if (_features[id]?.deletedAt == null || checked.contains(id))
            ?box(id),
      ],
      onMap: boxesOn(
        [
          for (final feature in _features.values)
            if (feature.deletedAt == null) feature.info,
        ],
        date,
        targets: targets,
      ),
      checked: checked,
    );
  }
}

/// The boxes of the property with this id. An error when any part of them
/// can't be read.
final propertyBoxesProvider = Provider.autoDispose
    .family<AsyncValue<PropertyBoxes>, String>((ref, propertyId) {
      final features = ref.watch(propertyMapFeaturesProvider(propertyId));
      final targets = ref.watch(targetSpeciesProvider(propertyId));
      final checks = ref.watch(boxChecksProvider(propertyId));
      final species = ref.watch(propertySpeciesListProvider(propertyId));
      final parts = <AsyncValue<Object>>[features, targets, checks, species];
      for (final part in parts) {
        if (part case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (parts.any((part) => !part.hasValue)) return const AsyncLoading();
      return AsyncData(
        PropertyBoxes(
          features: features.requireValue,
          targets: targets.requireValue,
          checks: checks.requireValue,
          species: species.requireValue,
        ),
      );
    });

/// One box of a round: its name, what it is for, and what was found in it
/// or "Not checked". With [onTap] it opens the box.
class RoundBoxRow extends StatelessWidget {
  const RoundBoxRow({
    super.key,
    required this.box,
    required this.check,
    required this.species,
    this.onTap,
  });

  final NestBox box;

  /// The round's check of it; null for not checked.
  final BoxCheck? check;
  final PropertySpeciesList species;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final check = this.check;
    return ListTile(
      key: ValueKey('round-box-${box.id}'),
      contentPadding: EdgeInsets.zero,
      minTileHeight: AppSpace.primaryAction,
      title: Text(box.name, style: theme.rowTitleText),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (box.targetKey case final key?)
            Text(
              boxForLine(species.info(key).name),
              style: theme.secondaryText,
            ),
          Text(
            check == null
                ? boxNotCheckedLabel
                : boxFindingText(check.finding, species),
            key: ValueKey('round-box-finding-${box.id}'),
            style: check == null
                ? theme.secondaryText
                : theme.textTheme.bodyMedium,
          ),
        ],
      ),
      trailing: onTap == null
          ? null
          : Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
      onTap: onTap,
    );
  }
}

/// "Check boxes", full width.
class CheckBoxesButton extends StatelessWidget {
  const CheckBoxesButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    key: const ValueKey('nest-box-check-boxes'),
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(AppSpace.primaryAction),
    ),
    onPressed: onPressed,
    icon: const Icon(Icons.checklist),
    label: const Text(BoxCheckTexts.checkBoxes),
  );
}
