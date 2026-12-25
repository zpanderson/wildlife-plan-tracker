import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_routes.dart';
import '../app/app_theme.dart';
import '../app/today.dart';
import '../catalog/catalog.dart';
import '../catalog/catalog_provider.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/watch_providers.dart';
import '../domain/map/map_feature.dart' show MapFeatureInfo;
import '../domain/map/practice_on_map.dart';
import '../domain/practice_unit.dart';
import '../domain/write_refusal.dart';

/// The words of a practice's places (S15-7, S15-9).
abstract final class PracticePlacesTexts {
  static const places = 'Places';
  static const saveFailed = "The places couldn't be saved.";
}

/// [catalog]'s view of a practice and its places [chosenIds] on the map as it
/// is [today].
PracticeOnMap practiceOnMap(
  Catalog catalog, {
  required String? catalogKey,
  required PracticeUnit? unit,
  required double? target,
  required Set<String> chosenIds,
  required Iterable<MapFeatureInfo> live,
  required DateTime today,
}) {
  final entry = catalogKey == null ? null : catalog.byKey(catalogKey);
  return PracticeOnMap(
    places: placesFor(entry, unit),
    ownTypes: entry != null,
    unit: unit,
    target: target,
    countWord: entry?.countWord,
    chosenIds: chosenIds,
    live: live,
    today: today,
  );
}

/// "Places" of a practice in a plan or a draft (S15-7, S15-9): what is
/// chosen, which a tap changes in "Choose places", and "Use all 6". Both are
/// saved at once: they are the map's, and make no plan version (D102, D103).
/// With [planWords], they stand where no place is chosen (4.3).
class PracticePlacesRow extends ConsumerStatefulWidget {
  const PracticePlacesRow({
    super.key,
    required this.propertyId,
    required this.practice,
    this.planWords = false,
  });

  final String propertyId;
  final PlannedPractice practice;
  final bool planWords;

  @override
  ConsumerState<PracticePlacesRow> createState() => _PracticePlacesRowState();
}

class _PracticePlacesRowState extends ConsumerState<PracticePlacesRow> {
  var _busy = false;

  /// Makes the places the ones [choose] gives; null changes nothing. They are
  /// written even if this row has gone meanwhile.
  Future<void> _set(Future<Set<String>?> Function() choose) async {
    if (_busy) return;
    _busy = true;
    final uses = ref.read(featurePracticeRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final propertyId = widget.propertyId;
    final practiceKey = widget.practice.practiceKey;
    try {
      final ids = await choose();
      if (ids == null) return;
      if (!await writeSucceeded(
        () => uses.setPlaces(propertyId, practiceKey, ids),
      )) {
        messenger.showSnackBar(
          const SnackBar(content: Text(PracticePlacesTexts.saveFailed)),
        );
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final practice = widget.practice;
    final uses = ref.watch(placeUsesProvider(widget.propertyId)).value;
    final live = ref.watch(livePlacesProvider(widget.propertyId)).value;
    final catalog = ref.watch(catalogProvider).value;
    if (uses == null || live == null || catalog == null) {
      return const PlacesRow(value: '');
    }
    final chosen = uses.placesOf(practice.practiceKey);
    final onMap = practiceOnMap(
      catalog,
      catalogKey: practice.catalogKey,
      unit: practice.unit,
      target: practice.targetAmount,
      chosenIds: chosen,
      live: live,
      today: ref.watch(todayProvider),
    );
    final words = widget.planWords && onMap.chosen.isEmpty
        ? practice.location
        : null;
    return PlacesRow(
      value: words ?? onMap.text,
      onTap: () => _set(
        () => context.push<Set<String>>(
          AppRoutes.choosePlaces(
            widget.propertyId,
            practice: practice.description,
            catalogKey: practice.catalogKey,
            unit: practice.unit,
            target: practice.targetAmount,
            planWords: practice.location,
            chosen: chosen,
          ),
        ),
      ),
      useAll: words == null ? onMap.useAllLabel : null,
      onUseAll: () => _set(
        () async => {...chosen, for (final place in onMap.useAll) place.id},
      ),
    );
  }
}

/// A row that opens "Choose places": the label, the [value], and a chevron or
/// the button [useAll]. In a narrow space or with large text they stack.
class PlacesRow extends StatelessWidget {
  const PlacesRow({
    super.key,
    this.label = PracticePlacesTexts.places,
    this.labelWidth = 64,
    required this.value,
    this.detail,
    this.onTap,
    this.useAll,
    this.onUseAll,
  });

  final String label;

  /// The label's width beside the value.
  final double labelWidth;
  final String value;

  /// A second line under the value: the editor's names.
  final String? detail;

  /// Null while it loads.
  final VoidCallback? onTap;
  final String? useAll;
  final VoidCallback? onUseAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, space) {
        final stacked =
            space.maxWidth < 330 ||
            MediaQuery.textScalerOf(context).scale(10) > 13;
        final name = Text(label, style: theme.labelText);
        final values = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value),
            if (detail case final detail?)
              Text(detail, style: theme.secondaryText),
          ],
        );
        const chevron = Icon(Icons.chevron_right);
        final button = switch (useAll) {
          final text? => OutlinedButton(
            key: const ValueKey('places-use-all'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
            ),
            onPressed: onUseAll,
            child: Text(text),
          ),
          null => null,
        };
        final row = MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              key: const ValueKey('practice-places'),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpace.minTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                  child: Row(
                    children: [
                      if (!stacked) SizedBox(width: labelWidth, child: name),
                      Expanded(
                        child: stacked
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [name, values],
                              )
                            : values,
                      ),
                      if (stacked || button == null) chevron,
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        if (button == null) return row;
        return stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [row, button],
              )
            : Row(
                children: [
                  Expanded(child: row),
                  const SizedBox(width: AppSpace.s),
                  button,
                ],
              );
      },
    );
  }
}
