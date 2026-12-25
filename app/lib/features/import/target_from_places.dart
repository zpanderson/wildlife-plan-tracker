import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/today.dart';
import '../../core/catalog/catalog.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/map/target_suggestion.dart';
import '../../core/domain/number_input.dart';
import '../../core/domain/practice_unit.dart';
import '../../core/widgets/advice_view.dart';

/// Under the practice editor's "Target amount" (S15-8, D105): what the
/// places [placeIds] measure. With no target, a button that fills it in;
/// with another one, the difference as advice, which blocks nothing. No
/// number changes without a tap. Nothing shows while the map or the catalog
/// loads, or when the map has nothing to say.
class TargetFromPlaces extends ConsumerWidget {
  const TargetFromPlaces({
    super.key,
    required this.propertyId,
    required this.placeIds,
    required this.catalogKey,
    required this.unit,
    required this.target,
    required this.onUse,
  });

  final String propertyId;

  /// The places chosen for the practice, saved or not.
  final Set<String> placeIds;

  final String? catalogKey;
  final PracticeUnit? unit;

  /// The target's field, read as it is typed.
  final TextEditingController target;

  /// The button was tapped: this amount is the target now.
  final ValueChanged<double> onUse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (placeIds.isEmpty) return const SizedBox.shrink();
    final today = ref.watch(todayProvider);
    final catalog = ref.watch(catalogProvider).value;
    final live = ref.watch(livePlacesProvider(propertyId)).value;
    if (catalog == null || live == null) return const SizedBox.shrink();
    final key = catalogKey;
    final chosen = [
      for (final place in live)
        if (placeIds.contains(place.id)) place,
    ];
    return ValueListenableBuilder(
      valueListenable: target,
      builder: (context, typed, _) {
        final amount = readPositiveNumber(typed.text);
        final says = amount.error != null
            ? null
            : suggestTarget(
                places: placesFor(
                  key == null ? null : catalog.byKey(key),
                  unit,
                ),
                unit: unit,
                chosen: chosen,
                today: today,
                target: amount.value,
                countWord: catalog.countWordOf(key),
              );
        if (says == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (says.offer case final offer?)
                OutlinedButton(
                  key: const ValueKey('target-use-map'),
                  onPressed: () => onUse(says.amount!),
                  child: Text(offer),
                ),
              if (says.advice case final advice?)
                AdviceView(
                  Advice.note(advice),
                  key: const ValueKey('target-map-advice'),
                ),
            ],
          ),
        );
      },
    );
  }
}
